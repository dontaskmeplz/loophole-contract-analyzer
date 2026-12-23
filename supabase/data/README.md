# Egyptian legal references

`articles.json` contains a starter corpus of 33 selected provisions:
the Egyptian Civil Code (Law 131/1948), Labor Law (Law 14/2025), and the
2025 amendments for older rental contracts (Law 164/2025). This is not a
complete or legal-advice database. Current-rent rules, companies, intellectual
property, executive regulations, and further provisions still need review and
ingestion. Check amendments against the Official Gazette before relying on any
article for a real decision.

The SQL seed migrations insert these article texts and source metadata into
`public.legal_articles`. Gemini embeddings are generated lazily by the
`ask-contract` function the first time a user asks a question; it fills missing
vectors in batches. Questions use semantic and Arabic/English full-text search
with reciprocal-rank fusion alongside the user's contract passages.

To re-embed or refresh reviewed records manually:

1. Copy `supabase/.env.example` to `supabase/.env`.
2. Add the project URL, server-only service-role key, and Gemini API key locally.
   Never put the service-role key in Flutter or commit `supabase/.env`.
3. Run `python supabase/scripts/ingest_articles.py`.

The ingestion script uses the same 768-dimensional Gemini embedding model as
the Edge Functions. `gold.json` and `scripts/eval_retrieval.py` provide a
retrieval recall@5 check after vectors are available.
