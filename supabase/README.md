# Supabase setup

Project: `nzcfvoacskjmxpsmfjnp` (`https://nzcfvoacskjmxpsmfjnp.supabase.co`).

The private `contracts` bucket, owner-scoped `contracts` table, 768-dimensional
`contract_chunks` table, hybrid contract/legal search RPC, Egyptian legal
article table, and RLS policies are deployed. The `ingest-contract` and
`ask-contract` Edge Functions require an authenticated user.

`ingest-contract` extracts document text, detects clause headings, and applies
10 conservative risk rules for patterns such as unilateral changes, uncapped
liability, and one-sided termination. `ask-contract` combines semantic and
full-text retrieval over contract passages and selected Egyptian legal
articles, then validates that returned citations belong to retrieved sources.
The legal corpus and its current limitations are documented in
[`data/README.md`](data/README.md). Legal article vectors are precomputed with
`scripts/ingest_articles.py`; the deployed corpus currently has vectors for all
587 articles. The deployed search scored **Recall@5 33/33 (1.000, 100%)** on
the 33-case gold set on 2026-12-25. This measures that sample only.

## Client key

The Flutter app includes the project's Supabase **publishable** key, which is
intended for client apps. RLS policies restrict what the app can access. Never
put a Supabase secret/service-role key or a Gemini API key in Flutter source or
the APK. A different publishable key can override the built-in default with
`--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.

## Gemini key

Add `GEMINI_API_KEY` under Supabase Dashboard → Edge Functions → Secrets. The
functions default to `gemini-3.5-flash-lite` and `gemini-embedding-2`.
Optional Edge Function environment variables are `GEMINI_CHAT_MODEL`,
`GEMINI_ANALYSIS_MODEL`, `GEMINI_EXTRACT_MODEL`, and
`GEMINI_EMBEDDING_MODEL`. Gemini credentials stay on the server.

## Android build

```powershell
C:\flutter\bin\flutter.bat build apk --release --target-platform android-arm64
```

For email confirmation, add `loophole://auth-callback/` to the Supabase Auth
Redirect URLs list. The callback is registered in the Android manifest.
