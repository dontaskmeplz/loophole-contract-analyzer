create schema if not exists extensions;
create extension if not exists vector with schema extensions;

create table if not exists public.contracts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 200),
  category text not null default 'other'
    check (category in ('employment', 'rental', 'freelance', 'nda', 'partnership', 'other')),
  source_type text not null
    check (source_type in ('file', 'pasted_text')),
  analysis_language text not null default 'en'
    check (analysis_language in ('ar', 'en')),
  storage_path text not null,
  original_filename text,
  mime_type text,
  status text not null default 'uploaded'
    check (status in ('uploaded', 'queued', 'processing', 'ready', 'failed')),
  risk_score smallint check (risk_score between 0 and 100),
  analysis jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint contracts_source_metadata_check check (
    (source_type = 'file' and original_filename is not null and mime_type is not null)
    or (
      source_type = 'pasted_text'
      and original_filename is null
      and mime_type = 'text/plain'
    )
  ),
  constraint contracts_storage_owner_path_check check (
    split_part(storage_path, '/', 1) = user_id::text
  )
);

create index if not exists contracts_user_created_at_idx
  on public.contracts (user_id, created_at desc);

alter table public.contracts enable row level security;

revoke all on table public.contracts from anon, authenticated;
grant select on table public.contracts to authenticated;
grant insert (
  id,
  title,
  category,
  source_type,
  analysis_language,
  storage_path,
  original_filename,
  mime_type
) on table public.contracts to authenticated;
grant update (title, category) on table public.contracts to authenticated;

create policy "Users can read their own contracts"
  on public.contracts for select to authenticated
  using (user_id = (select auth.uid()));

create policy "Users can create their own contracts"
  on public.contracts for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "Users can rename or recategorize their own contracts"
  on public.contracts for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke all on function public.set_updated_at() from public, anon, authenticated;

create trigger set_contracts_updated_at
  before update on public.contracts
  for each row execute function public.set_updated_at();

create table if not exists public.contract_chunks (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.contracts (id) on delete cascade,
  chunk_index integer not null check (chunk_index >= 0),
  content text not null check (length(btrim(content)) > 0),
  embedding extensions.vector(768) not null,
  page_number integer check (page_number is null or page_number > 0),
  clause_reference text,
  created_at timestamptz not null default now(),
  unique (contract_id, chunk_index)
);

create index if not exists contract_chunks_contract_id_idx
  on public.contract_chunks (contract_id, chunk_index);

create index if not exists contract_chunks_embedding_hnsw_idx
  on public.contract_chunks using hnsw (embedding extensions.vector_cosine_ops);

alter table public.contract_chunks enable row level security;
revoke all on table public.contract_chunks from anon, authenticated;
grant select, insert, update, delete on table public.contract_chunks to service_role;

create or replace function public.match_contract_chunks(
  p_user_id uuid,
  p_contract_id uuid,
  p_query_embedding extensions.vector(768),
  p_match_count integer default 6
)
returns table (
  chunk_id uuid,
  chunk_index integer,
  content text,
  page_number integer,
  clause_reference text,
  similarity double precision
)
language sql
stable
security invoker
set search_path = ''
as $$
  select
    chunk.id as chunk_id,
    chunk.chunk_index,
    chunk.content,
    chunk.page_number,
    chunk.clause_reference,
    1 - (chunk.embedding OPERATOR(extensions.<=>) p_query_embedding) as similarity
  from public.contract_chunks as chunk
  join public.contracts as contract on contract.id = chunk.contract_id
  where contract.user_id = p_user_id
    and chunk.contract_id = p_contract_id
  order by chunk.embedding OPERATOR(extensions.<=>) p_query_embedding
  limit least(greatest(coalesce(p_match_count, 6), 1), 12);
$$;

revoke all on function public.match_contract_chunks(uuid, uuid, extensions.vector, integer)
  from public, anon, authenticated;
grant execute on function public.match_contract_chunks(uuid, uuid, extensions.vector, integer)
  to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'contracts',
  'contracts',
  false,
  26214400,
  array[
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'text/plain',
    'text/markdown',
    'image/png',
    'image/jpeg',
    'image/webp'
  ]::text[]
)
on conflict (id) do update
set name = excluded.name,
    public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "Users can upload contracts into their own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'contracts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Users can read contracts from their own folder"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'contracts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Users can update contracts in their own folder"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'contracts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'contracts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Users can delete contracts from their own folder"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'contracts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
