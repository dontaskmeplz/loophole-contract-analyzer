# Loophole

Flutter app for saving contracts privately, generating an AI summary, and asking grounded questions with citations from the contract.

## Supabase

- The Flutter client uses the project's public publishable key. Never put a Supabase secret/service-role key or Gemini API key in the app.
- Contracts are stored in the private `contracts` Storage bucket and scoped to their owner with RLS.
- `ingest-contract` extracts contract text, creates a concise analysis, embeds text chunks, and saves them in `contract_chunks`.
- The camera flow can capture a contract page by page and uploads the scans together as one PDF for extraction and analysis.
- Contract details can preview the saved PDF or image through a short-lived signed URL from the private Storage bucket.
- `ingest-contract` also splits text into clauses and applies 10 conservative risk-pattern rules. A rule match adds a visible warning; the score floor depends on severity (35 for late fees and automatic renewal, 50 for broad indemnity, and 70 for the more serious rules).
- `ask-contract` combines semantic and full-text search over the user's contract and a starter set of Egyptian legal provisions, then answers from retrieved sources and returns source citations with a confidence level.
- The legal retrieval corpus contains 587 provisions: contract-related ranges from the Egyptian Civil Code, all 298 articles of Labor Law 14/2025, and all 10 articles of older-rent Law 164/2025. It does not include every Egyptian statute or the full texts of the older-rent laws 49/1977 and 136/1981; see [`supabase/data/README.md`](supabase/data/README.md). Generate or refresh legal vectors in batches with `python supabase/scripts/ingest_articles.py` before relying on semantic legal retrieval. The question function does not create vectors on demand.
- `supabase/data/gold.json` has 33 retrieval cases. The deployed hybrid search measured Recall@5 at **33/33 expected articles (1.000, 100%)** on 2026-12-25; all 33 queries retrieved their expected article in the top five. This score describes the gold set, not every possible question. Re-run `python supabase/scripts/eval_retrieval.py supabase/data/gold.json` after changing the corpus or search code. Validate case and corpus references without credentials using `python supabase/scripts/eval_retrieval.py supabase/data/gold.json --validate-only`.
- The latest database migrations add strict per-contract Storage paths, owner-only deletion, and daily AI quotas of 3 analyses and 20 questions per user (UTC day). Failed AI operations return their reserved use; deleting a contract does not.
- Both Edge Functions require an authenticated user. Set `GEMINI_API_KEY` in the Supabase Edge Function secrets page before using AI.
- `GEMINI_EMBEDDING_MODEL` is optional; the functions provide a default.

Dashboard secrets: <https://supabase.com/dashboard/project/nzcfvoacskjmxpsmfjnp/functions/secrets>

Do not commit API keys or `.env` files.

## Android release signing

Release builds no longer use the shared Android debug key. Create a private upload keystore, copy `android/key.properties.example` to `android/key.properties`, and fill in its passwords and alias. Keep both the properties file and keystore private; they are ignored by Git. Until configured, Gradle produces an unsigned release APK that cannot be installed.
