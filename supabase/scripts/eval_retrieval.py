#!/usr/bin/env python3
"""Measure legal-source recall@5 using the deployed hybrid search RPC."""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

SUPABASE_DIR = Path(__file__).resolve().parents[1]
ENV_FILE = SUPABASE_DIR / ".env"
VECTOR_DIMENSIONS = 768


def load_env_file(path: Path) -> None:
    if not path.exists():
        return
    for raw_line in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


def post_json(url: str, payload: Any, headers: dict[str, str]) -> Any:
    request = urllib.request.Request(
        url,
        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
        headers={"Content-Type": "application/json", **headers},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            return json.loads(response.read())
    except urllib.error.HTTPError as error:
        details = error.read().decode("utf-8", errors="replace")[:1000]
        raise RuntimeError(f"HTTP {error.code}: {details}") from error


def embed_query(query: str, api_key: str, model: str) -> list[float]:
    result = post_json(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:embedContent",
        {
            "content": {"parts": [{"text": f"task: question answering | query: {query}"}]},
            "outputDimensionality": VECTOR_DIMENSIONS,
        },
        {"x-goog-api-key": api_key},
    )
    values = result.get("embedding", {}).get("values", [])
    if len(values) != VECTOR_DIMENSIONS:
        raise RuntimeError("Gemini returned an invalid query embedding.")
    return values


def main() -> int:
    load_env_file(ENV_FILE)
    supabase_url = os.environ.get("SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")
    model = os.environ.get("GEMINI_EMBEDDING_MODEL", "gemini-embedding-2")
    gold_path = Path(sys.argv[1]) if len(sys.argv) > 1 else SUPABASE_DIR / "data" / "gold.json"
    if not supabase_url or not service_key or not gemini_key:
        print("Configure the private keys in supabase/.env first.", file=sys.stderr)
        return 2

    cases = json.loads(gold_path.read_text(encoding="utf-8-sig"))
    if not isinstance(cases, list) or not cases:
        print("The gold file must contain at least one retrieval case.", file=sys.stderr)
        return 2

    headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Content-Profile": "public",
    }
    hits = 0
    for index, case in enumerate(cases, start=1):
        query = case["query"]
        vector = embed_query(query, gemini_key, model)
        results = post_json(
            f"{supabase_url}/rest/v1/rpc/hybrid_search_contract_sources",
            {
                "p_user_id": None,
                "p_contract_id": None,
                "p_query_text": query,
                "p_query_embedding": "[" + ",".join(format(value, ".9g") for value in vector) + "]",
                "p_jurisdiction": "EG",
                "p_match_count": 5,
            },
            headers,
        )
        top_laws = [item for item in (results or []) if item.get("source_type") == "law"][:5]
        expected = {
            (str(item["law_number"]), str(item["article_number"]))
            for item in case["expected"]
        }
        retrieved = {
            (str(item.get("law_number")), str(item.get("article_number")))
            for item in top_laws
        }
        found = bool(expected & retrieved)
        hits += int(found)
        print(f"{index}. {'HIT' if found else 'MISS'}: {query}")
        if not found:
            actual = ", ".join(
                f"{item.get('law_number')} المادة {item.get('article_number')}"
                for item in top_laws
            )
            print(f"   Retrieved: {actual or '(no legal sources)'}")

    recall_at_5 = hits / len(cases)
    print(f"Recall@5: {hits}/{len(cases)} = {recall_at_5:.3f}")
    return 0 if hits == len(cases) else 1


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, KeyError) as error:
        print(f"Retrieval evaluation failed: {error}", file=sys.stderr)
        raise SystemExit(1)
