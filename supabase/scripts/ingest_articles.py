#!/usr/bin/env python3
"""Embed the reviewed Egyptian statute articles and upsert them to Supabase."""

from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

SUPABASE_DIR = Path(__file__).resolve().parents[1]
ENV_FILE = SUPABASE_DIR / ".env"
ARTICLES_FILE = SUPABASE_DIR / "data" / "articles.json"
VECTOR_DIMENSIONS = 768
EMBEDDING_BATCH_SIZE = 8
EMBEDDING_BATCH_DELAY_SECONDS = 10


def load_env_file(path: Path) -> None:
    if not path.exists():
        return
    for raw_line in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        value = value.strip().strip('"').strip("'")
        os.environ.setdefault(key.strip(), value)


def request_json(
    url: str,
    payload: Any,
    headers: dict[str, str],
) -> Any:
    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json", **headers},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            data = response.read()
            return json.loads(data) if data else None
    except urllib.error.HTTPError as error:
        details = error.read().decode("utf-8", errors="replace")[:1000]
        raise RuntimeError(f"HTTP {error.code}: {details}") from error


def vector_text(values: list[float]) -> str:
    return "[" + ",".join(format(value, ".9g") for value in values) + "]"


def main() -> int:
    load_env_file(ENV_FILE)
    supabase_url = os.environ.get("SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")
    model = os.environ.get("GEMINI_EMBEDDING_MODEL", "gemini-embedding-2")
    if not supabase_url or not service_key or not gemini_key:
        print(
            "Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, and GEMINI_API_KEY in supabase/.env.",
            file=sys.stderr,
        )
        return 2

    articles = json.loads(ARTICLES_FILE.read_text(encoding="utf-8-sig"))
    if not isinstance(articles, list) or not articles:
        print("supabase/data/articles.json must contain a non-empty JSON array.", file=sys.stderr)
        return 2

    now = datetime.now(timezone.utc).isoformat()
    headers = {"x-goog-api-key": gemini_key}
    supabase_headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Prefer": "resolution=merge-duplicates,return=minimal",
        "Content-Profile": "public",
    }

    for offset in range(0, len(articles), EMBEDDING_BATCH_SIZE):
        batch = articles[offset : offset + EMBEDDING_BATCH_SIZE]
        embed_payload = {
            "requests": [
                {
                    "model": f"models/{model}",
                    "content": {
                        "parts": [
                            {
                                "text": (
                                    f"law: {item['law_title']} {item['law_number']} | "
                                    f"article: {item['article_number']} {item.get('heading', '')} | "
                                    f"{item['body']}"
                                )
                            }
                        ]
                    },
                    "outputDimensionality": VECTOR_DIMENSIONS,
                }
                for item in batch
            ]
        }
        embedded = request_json(
            f"https://generativelanguage.googleapis.com/v1beta/models/{model}:batchEmbedContents",
            embed_payload,
            headers,
        )
        vectors = [item.get("values", []) for item in (embedded or {}).get("embeddings", [])]
        if len(vectors) != len(batch):
            raise RuntimeError("Gemini returned a different number of article embeddings.")
        rows = []
        for article, vector in zip(batch, vectors, strict=True):
            if len(vector) != VECTOR_DIMENSIONS or not all(
                isinstance(value, (int, float)) for value in vector
            ):
                raise RuntimeError(
                    f"Gemini returned an invalid embedding for {article['source_key']}."
                )
            rows.append(
                {
                    "source_key": article["source_key"],
                    "jurisdiction": article["jurisdiction"],
                    "law_key": article["law_key"],
                    "law_title": article["law_title"],
                    "law_number": article["law_number"],
                    "article_number": article["article_number"],
                    "heading": article.get("heading"),
                    "body": article["body"],
                    "official_source_url": article["official_source_url"],
                    "source_date": article.get("source_date"),
                    "verified_on": article["verified_on"],
                    "is_current": True,
                    "embedding": vector_text(vector),
                    "updated_at": now,
                }
            )
        request_json(
            f"{supabase_url}/rest/v1/legal_articles?on_conflict=source_key",
            rows,
            supabase_headers,
        )
        print(f"Upserted {offset + len(batch)} of {len(articles)} legal articles.")
        if offset + len(batch) < len(articles):
            time.sleep(EMBEDDING_BATCH_DELAY_SECONDS)

    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, KeyError) as error:
        print(f"Legal article ingestion failed: {error}", file=sys.stderr)
        raise SystemExit(1)
