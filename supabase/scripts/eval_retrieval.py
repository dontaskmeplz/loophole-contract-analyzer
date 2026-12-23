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
    arguments = [argument for argument in sys.argv[1:] if argument != "--validate-only"]
    validate_only = "--validate-only" in sys.argv[1:]
    if any(argument.startswith("-") for argument in arguments):
        print("Usage: eval_retrieval.py [gold.json] [--validate-only]", file=sys.stderr)
        return 2

    gold_path = Path(arguments[0]) if arguments else SUPABASE_DIR / "data" / "gold.json"
    try:
        cases = json.loads(gold_path.read_text(encoding="utf-8-sig"))
        articles = json.loads(
            (SUPABASE_DIR / "data" / "articles.json").read_text(encoding="utf-8-sig")
        )
    except (OSError, ValueError) as error:
        print(f"Could not read the legal corpus or gold set: {error}", file=sys.stderr)
        return 2
    if not isinstance(cases, list) or not cases:
        print("The gold file must contain at least one retrieval case.", file=sys.stderr)
        return 2
    if not isinstance(articles, list) or not articles:
        print("articles.json must contain a non-empty legal corpus.", file=sys.stderr)
        return 2

    corpus_keys: set[tuple[str, str]] = set()
    source_keys: set[str] = set()
    for article in articles:
        source_key = article.get("source_key")
        key = (str(article.get("law_number", "")), str(article.get("article_number", "")))
        if not source_key or not all(key):
            print("Every legal article needs a source_key, law number, and article number.", file=sys.stderr)
            return 2
        if source_key in source_keys or key in corpus_keys:
            print(f"Duplicate legal article reference: {key[0]} article {key[1]}.", file=sys.stderr)
            return 2
        source_keys.add(source_key)
        corpus_keys.add(key)

    expected_keys: set[tuple[str, str]] = set()
    for index, case in enumerate(cases, start=1):
        if not isinstance(case, dict) or not isinstance(case.get("query"), str) or not case["query"].strip():
            print(f"Gold case {index} needs a non-empty query.", file=sys.stderr)
            return 2
        expected = case.get("expected")
        if not isinstance(expected, list) or not expected:
            print(f"Gold case {index} needs at least one expected article.", file=sys.stderr)
            return 2
        for item in expected:
            if not isinstance(item, dict) or not item.get("law_number") or not item.get("article_number"):
                print(f"Gold case {index} contains an invalid expected article.", file=sys.stderr)
                return 2
            key = (str(item["law_number"]), str(item["article_number"]))
            if key not in corpus_keys:
                print(
                    f"Gold case {index} references an article absent from articles.json: "
                    f"{key[0]} article {key[1]}.",
                    file=sys.stderr,
                )
                return 2
            expected_keys.add(key)

    print(
        f"Gold set valid: {len(cases)} queries, {len(expected_keys)} distinct expected articles, "
        f"{len(articles)} corpus articles."
    )
    if validate_only:
        return 0

    supabase_url = os.environ.get("SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    gemini_key = os.environ.get("GEMINI_API_KEY", "")
    model = os.environ.get("GEMINI_EMBEDDING_MODEL", "gemini-embedding-2")
    if not supabase_url or not service_key or not gemini_key:
        print("Configure the private keys in supabase/.env first.", file=sys.stderr)
        return 2

    headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Content-Profile": "public",
    }
    hits = 0
    total_expected = 0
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
        matched = expected & retrieved
        hits += len(matched)
        total_expected += len(expected)
        complete = expected <= retrieved
        print(f"{index}. {'HIT' if complete else 'MISS'} ({len(matched)}/{len(expected)}): {query}")
        if not complete:
            actual = ", ".join(
                f"{item.get('law_number')} المادة {item.get('article_number')}"
                for item in top_laws
            )
            print(f"   Retrieved: {actual or '(no legal sources)'}")

    recall_at_5 = hits / total_expected
    print(f"Recall@5: {hits}/{total_expected} expected articles = {recall_at_5:.3f}")
    return 0 if hits == total_expected else 1


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, KeyError) as error:
        print(f"Retrieval evaluation failed: {error}", file=sys.stderr)
        raise SystemExit(1)
