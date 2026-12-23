# Egyptian legal references

`articles.json` contains 587 provisions: the contract-related ranges 89–178,
203–232, 505–537, 558–635, 646–673, and 699–717 plus Article 5 of the Egyptian
Civil Code (Law 131/1948); all 298 articles of Labor Law 14/2025; and all 10
articles of older-rent Law 164/2025. The texts link to official Egyptian
government PDFs. The corpus is still not a complete Egyptian law database or
legal advice: older-rent laws 49/1977 and 136/1981 are not included, and current
rent rules, companies, intellectual property, executive regulations, and other
statutes remain outside the corpus. Check later amendments against the Official
Gazette before relying on an article for a real decision.

The SQL seed migrations insert these article texts and source metadata into
`public.legal_articles`. Gemini embeddings are generated lazily by the
`ask-contract` function; it fills up to 16 missing vectors per question to keep
question latency bounded. Full-text search can retrieve legal records while
their vectors are pending. Run `python supabase/scripts/ingest_articles.py`
with server-side credentials to precompute all vectors. Questions use semantic
and Arabic/English full-text search with reciprocal-rank fusion alongside the
user's contract passages.

To re-embed or refresh reviewed records manually:

1. Copy `supabase/.env.example` to `supabase/.env`.
2. Add the project URL, server-only service-role key, and Gemini API key locally.
   Never put the service-role key in Flutter or commit `supabase/.env`.
3. Run `python supabase/scripts/ingest_articles.py`.

The ingestion script uses the same 768-dimensional Gemini embedding model as
the Edge Functions. `gold.json` and `scripts/eval_retrieval.py` provide a
retrieval recall@5 check after vectors are available.

The gold set has 33 query-to-article examples for core legal topics across the
corpus; it does not evaluate every provision individually. Run
`python supabase/scripts/eval_retrieval.py --validate-only` to check that every
expected reference exists in the local corpus. A live
Recall@5 run still requires the private values in `supabase/.env` and access to
the deployed Supabase project.

Backend rule tests are in `supabase/functions/ingest-contract/risk_rules_test.ts`.
Run them locally with `deno test supabase/functions/ingest-contract/risk_rules_test.ts`.
