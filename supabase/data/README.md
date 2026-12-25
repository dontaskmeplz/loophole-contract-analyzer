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
`public.legal_articles`. The `ask-contract` function does not generate legal
embeddings during a question. Precompute or refresh them with
`python supabase/scripts/ingest_articles.py` using server-side credentials.
Questions use semantic and Arabic/English full-text search with reciprocal-rank
fusion alongside the user's contract passages.

To re-embed or refresh reviewed records manually:

1. Copy `supabase/.env.example` to `supabase/.env`.
2. Add the project URL, server-only service-role key, and Gemini API key locally.
   Never put the service-role key in Flutter or commit `supabase/.env`.
3. Run `python supabase/scripts/ingest_articles.py`.

The ingestion script uses the same 768-dimensional Gemini embedding model as
the Edge Functions. `gold.json` and `scripts/eval_retrieval.py` provide a
retrieval recall@5 check after vectors are available.

The gold set has 33 query-to-article examples for core legal topics across the
corpus (21 Civil Code, 5 Labor Law, and 7 older-rent cases); it does not
evaluate every provision individually. Run
`python supabase/scripts/eval_retrieval.py supabase/data/gold.json --validate-only`
to check that every expected reference exists in the local corpus. A live
Recall@5 result has not been recorded. Run
`python supabase/scripts/eval_retrieval.py supabase/data/gold.json` after the
search migration and embeddings are deployed; this requires the private values
in `supabase/.env` and access to the deployed Supabase project.

Backend rule tests are in `supabase/functions/ingest-contract/risk_rules_test.ts`.
Run them locally with `deno test supabase/functions/ingest-contract/risk_rules_test.ts`.
