create or replace function public.set_legal_article_embeddings(p_embeddings jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  updated_count integer;
begin
  update public.legal_articles as article
  set embedding = input.embedding::extensions.vector(768),
      updated_at = pg_catalog.now()
  from pg_catalog.jsonb_to_recordset(p_embeddings) as input(id uuid, embedding text)
  where article.id = input.id
    and article.jurisdiction = 'EG'
    and article.embedding is null;

  get diagnostics updated_count = row_count;
  return updated_count;
end;
$$;

revoke all on function public.set_legal_article_embeddings(jsonb)
  from public, anon, authenticated;
grant execute on function public.set_legal_article_embeddings(jsonb)
  to service_role;
