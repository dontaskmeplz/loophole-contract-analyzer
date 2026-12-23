alter table public.contract_chunks
  add column if not exists search_vector tsvector
  generated always as (
    pg_catalog.to_tsvector('simple'::pg_catalog.regconfig, content)
  ) stored;

create index if not exists contract_chunks_search_vector_idx
  on public.contract_chunks using gin (search_vector);

create table if not exists public.legal_articles (
  id uuid primary key default gen_random_uuid(),
  source_key text not null unique,
  jurisdiction text not null default 'EG',
  law_key text not null,
  law_title text not null,
  law_number text not null,
  article_number text not null,
  heading text,
  body text not null check (length(btrim(body)) > 0),
  official_source_url text not null,
  source_date date,
  verified_on date not null,
  is_current boolean not null default true,
  embedding extensions.vector(768),
  search_vector tsvector generated always as (
    pg_catalog.to_tsvector(
      'simple'::pg_catalog.regconfig,
      coalesce(law_title, '') || ' ' ||
      coalesce(law_number, '') || ' ' ||
      coalesce(article_number, '') || ' ' ||
      coalesce(heading, '') || ' ' ||
      coalesce(body, '')
    )
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists legal_articles_search_vector_idx
  on public.legal_articles using gin (search_vector);
create index if not exists legal_articles_embedding_hnsw_idx
  on public.legal_articles using hnsw (embedding extensions.vector_cosine_ops);

alter table public.legal_articles enable row level security;
revoke all on table public.legal_articles from public, anon, authenticated;
grant select, insert, update, delete on table public.legal_articles to service_role;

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
  with query_terms as (
    select pg_catalog.plainto_tsquery(
      'simple'::pg_catalog.regconfig,
      coalesce(p_query_text, '')
    ) as terms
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
    where contract.user_id = p_user_id
      and chunk.contract_id = p_contract_id
    order by chunk.embedding OPERATOR(extensions.<=>) p_query_embedding
    limit least(greatest(coalesce(p_match_count, 8), 1), 20)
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
    where contract.user_id = p_user_id
      and chunk.contract_id = p_contract_id
      and chunk.search_vector @@ query_terms.terms
    order by pg_catalog.ts_rank_cd(chunk.search_vector, query_terms.terms) desc
    limit least(greatest(coalesce(p_match_count, 8), 1), 20)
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
    where article.jurisdiction = coalesce(p_jurisdiction, 'EG')
      and article.is_current
      and article.embedding is not null
    order by article.embedding OPERATOR(extensions.<=>) p_query_embedding
    limit least(greatest(coalesce(p_match_count, 8), 1), 20)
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
    where article.jurisdiction = coalesce(p_jurisdiction, 'EG')
      and article.is_current
      and article.search_vector @@ query_terms.terms
    order by pg_catalog.ts_rank_cd(article.search_vector, query_terms.terms) desc
    limit least(greatest(coalesce(p_match_count, 8), 1), 20)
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
  )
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
    fused_scores.rrf_score
  from fused_scores
  join source_rows using (source_type, source_id)
  order by fused_scores.rrf_score desc
  limit least(greatest(coalesce(p_match_count, 8), 1), 20);
$$;

revoke all on function public.hybrid_search_contract_sources(
  uuid, uuid, text, extensions.vector, text, integer
) from public, anon, authenticated;
grant execute on function public.hybrid_search_contract_sources(
  uuid, uuid, text, extensions.vector, text, integer
) to service_role;
