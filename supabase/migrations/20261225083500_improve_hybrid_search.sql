-- Improve hybrid search for Arabic/English natural-language questions:
-- 1. Normalize Arabic orthography (alef variants, ya/alef maqsura, ta marbuta,
--    diacritics/tatweel) in generated tsvectors and search queries.
-- 2. Replace strict AND-only plainto_tsquery with an OR-based stopword-filtered
--    tsquery that also strips the Arabic definite prefix "ال" on longer tokens.
-- 3. Balance contract chunks and legal articles within p_match_count when a
--    contract is provided, while keeping legal-only retrieval intact when
--    p_contract_id is null (used by eval_retrieval.py).
begin;

create or replace function public.normalize_arabic_search_text(p_text text)
returns text
language sql
immutable
parallel safe
set search_path = ''
as $$
  select pg_catalog.btrim(
    pg_catalog.regexp_replace(
      pg_catalog.regexp_replace(
        pg_catalog.translate(
          pg_catalog.regexp_replace(
            pg_catalog.lower(coalesce(p_text, '')),
            E'[\u064b-\u065f\u0670\u0640]',
            '',
            'g'
          ),
          'أإآىةؤئ',
          'ااايهوي'
        ),
        E'[^a-z0-9\u0621-\u064a]+',
        ' ',
        'g'
      ),
      '\s+',
      ' ',
      'g'
    )
  );
$$;

revoke all on function public.normalize_arabic_search_text(text)
  from public, anon, authenticated;
grant execute on function public.normalize_arabic_search_text(text)
  to service_role;

drop index if exists public.contract_chunks_search_vector_idx;
alter table public.contract_chunks drop column if exists search_vector;
alter table public.contract_chunks
  add column search_vector tsvector
  generated always as (
    pg_catalog.to_tsvector(
      'simple'::pg_catalog.regconfig,
      public.normalize_arabic_search_text(content)
    )
  ) stored;
create index contract_chunks_search_vector_idx
  on public.contract_chunks using gin (search_vector);

drop index if exists public.legal_articles_search_vector_idx;
alter table public.legal_articles drop column if exists search_vector;
alter table public.legal_articles
  add column search_vector tsvector
  generated always as (
    pg_catalog.to_tsvector(
      'simple'::pg_catalog.regconfig,
      public.normalize_arabic_search_text(
        coalesce(law_title, '') || ' ' ||
        coalesce(law_number, '') || ' ' ||
        coalesce(article_number, '') || ' ' ||
        coalesce(heading, '') || ' ' ||
        coalesce(body, '')
      )
    )
  ) stored;
create index legal_articles_search_vector_idx
  on public.legal_articles using gin (search_vector);

create or replace function public.hybrid_search_contract_sources(
  p_user_id uuid,
  p_contract_id uuid,
  p_query_text text,
  p_query_embedding extensions.vector(768),
  p_jurisdiction text default 'EG',
  p_match_count integer default 8
)
returns table (
  source_id uuid,
  source_type text,
  source_title text,
  law_number text,
  article_number text,
  official_source_url text,
  content text,
  page_number integer,
  clause_reference text,
  rrf_score double precision
)
language sql
stable
security invoker
set search_path = ''
as $$
  with params as (
    select least(greatest(coalesce(p_match_count, 8), 1), 20) as match_limit
  ),
  raw_tokens as (
    select token
    from pg_catalog.regexp_split_to_table(
      public.normalize_arabic_search_text(p_query_text),
      '\s+'
    ) as token
    where pg_catalog.length(token) >= 2
      and token not in (
        'هل', 'ما', 'هو', 'هي', 'في', 'من', 'علي', 'الي', 'عن', 'او', 'ان',
        'لا', 'لم', 'لن', 'ايه', 'اللي', 'الذي', 'التي', 'كيف', 'متي', 'كم',
        'لماذا', 'مع', 'بين', 'هذا', 'هذه', 'ذلك', 'تلك', 'كل', 'قد', 'كان',
        'يكون', 'عند', 'اذا', 'لو', 'بسبب', 'غير', 'اقدر', 'ممكن', 'يحق',
        'the', 'is', 'are', 'a', 'an', 'of', 'to', 'in', 'on', 'for', 'can',
        'do', 'does', 'what', 'how', 'when', 'if', 'my', 'me', 'it', 'this',
        'that', 'with', 'or', 'and', 'be', 'there', 'any', 'have', 'has'
      )
    limit 12
  ),
  expanded_tokens as (
    select distinct expanded
    from raw_tokens
    cross join lateral (
      select raw_tokens.token as expanded
      union all
      select pg_catalog.regexp_replace(raw_tokens.token, '^ال', '')
      where raw_tokens.token like 'ال%'
        and pg_catalog.length(raw_tokens.token) >= 5
    ) as variants
    where pg_catalog.length(expanded) >= 2
  ),
  query_terms as (
    select case
      when count(*) > 0 then pg_catalog.to_tsquery(
        'simple'::pg_catalog.regconfig,
        pg_catalog.string_agg(expanded, ' | ')
      )
      else null::pg_catalog.tsquery
    end as terms
    from expanded_tokens
  ),
  contract_semantic_candidates as (
    select
      chunk.id as source_id,
      contract.title as source_title,
      chunk.content,
      chunk.page_number,
      chunk.clause_reference,
      row_number() over (
        order by chunk.embedding OPERATOR(extensions.<=>) p_query_embedding
      ) as retrieval_rank
    from public.contract_chunks as chunk
    join public.contracts as contract on contract.id = chunk.contract_id
    cross join params
    where p_contract_id is not null
      and contract.user_id = p_user_id
      and chunk.contract_id = p_contract_id
    order by chunk.embedding OPERATOR(extensions.<=>) p_query_embedding
    limit (select match_limit from params)
  ),
  contract_lexical_candidates as (
    select
      chunk.id as source_id,
      contract.title as source_title,
      chunk.content,
      chunk.page_number,
      chunk.clause_reference,
      row_number() over (
        order by pg_catalog.ts_rank_cd(chunk.search_vector, query_terms.terms) desc
      ) as retrieval_rank
    from public.contract_chunks as chunk
    join public.contracts as contract on contract.id = chunk.contract_id
    cross join query_terms
    cross join params
    where p_contract_id is not null
      and query_terms.terms is not null
      and contract.user_id = p_user_id
      and chunk.contract_id = p_contract_id
      and chunk.search_vector @@ query_terms.terms
    order by pg_catalog.ts_rank_cd(chunk.search_vector, query_terms.terms) desc
    limit (select match_limit from params)
  ),
  legal_semantic_candidates as (
    select
      article.id as source_id,
      article.law_title as source_title,
      article.law_number,
      article.article_number,
      article.official_source_url,
      article.body as content,
      row_number() over (
        order by article.embedding OPERATOR(extensions.<=>) p_query_embedding
      ) as retrieval_rank
    from public.legal_articles as article
    cross join params
    where article.jurisdiction = coalesce(p_jurisdiction, 'EG')
      and article.is_current
      and article.embedding is not null
    order by article.embedding OPERATOR(extensions.<=>) p_query_embedding
    limit (select match_limit from params)
  ),
  legal_lexical_candidates as (
    select
      article.id as source_id,
      article.law_title as source_title,
      article.law_number,
      article.article_number,
      article.official_source_url,
      article.body as content,
      row_number() over (
        order by pg_catalog.ts_rank_cd(article.search_vector, query_terms.terms) desc
      ) as retrieval_rank
    from public.legal_articles as article
    cross join query_terms
    cross join params
    where query_terms.terms is not null
      and article.jurisdiction = coalesce(p_jurisdiction, 'EG')
      and article.is_current
      and article.search_vector @@ query_terms.terms
    order by pg_catalog.ts_rank_cd(article.search_vector, query_terms.terms) desc
    limit (select match_limit from params)
  ),
  ranked_candidates as (
    select
      source_id, 'contract'::text as source_type, source_title,
      null::text as law_number, null::text as article_number,
      null::text as official_source_url, content, page_number,
      clause_reference, retrieval_rank
    from contract_semantic_candidates
    union all
    select
      source_id, 'contract'::text, source_title,
      null::text, null::text, null::text, content, page_number,
      clause_reference, retrieval_rank
    from contract_lexical_candidates
    union all
    select
      source_id, 'law'::text, source_title, law_number, article_number,
      official_source_url, content, null::integer, null::text, retrieval_rank
    from legal_semantic_candidates
    union all
    select
      source_id, 'law'::text, source_title, law_number, article_number,
      official_source_url, content, null::integer, null::text, retrieval_rank
    from legal_lexical_candidates
  ),
  source_rows as (
    select distinct on (source_type, source_id)
      source_id, source_type, source_title, law_number, article_number,
      official_source_url, content, page_number, clause_reference
    from ranked_candidates
    order by source_type, source_id, retrieval_rank
  ),
  fused_scores as (
    select
      source_type,
      source_id,
      sum(1.0 / (60.0 + retrieval_rank::double precision)) as rrf_score
    from ranked_candidates
    group by source_type, source_id
  ),
  scored as (
    select
      source_rows.source_id,
      source_rows.source_type,
      source_rows.source_title,
      source_rows.law_number,
      source_rows.article_number,
      source_rows.official_source_url,
      source_rows.content,
      source_rows.page_number,
      source_rows.clause_reference,
      fused_scores.rrf_score,
      row_number() over (
        partition by source_rows.source_type
        order by fused_scores.rrf_score desc
      ) as type_rank
    from fused_scores
    join source_rows using (source_type, source_id)
  ),
  prioritized as (
    select
      scored.*,
      case
        when p_contract_id is null then 1
        when scored.source_type = 'contract'
          and scored.type_rank <= pg_catalog.ceil((select match_limit from params)::numeric / 2.0)::integer then 1
        when scored.source_type = 'law'
          and scored.type_rank <= pg_catalog.floor((select match_limit from params)::numeric / 2.0)::integer then 1
        else 2
      end as priority_bucket
    from scored
  )
  select
    prioritized.source_id,
    prioritized.source_type,
    prioritized.source_title,
    prioritized.law_number,
    prioritized.article_number,
    prioritized.official_source_url,
    prioritized.content,
    prioritized.page_number,
    prioritized.clause_reference,
    prioritized.rrf_score
  from prioritized
  order by prioritized.priority_bucket asc, prioritized.rrf_score desc
  limit (select match_limit from params);
$$;

revoke all on function public.hybrid_search_contract_sources(
  uuid, uuid, text, extensions.vector, text, integer
) from public, anon, authenticated;
grant execute on function public.hybrid_search_contract_sources(
  uuid, uuid, text, extensions.vector, text, integer
) to service_role;

commit;
