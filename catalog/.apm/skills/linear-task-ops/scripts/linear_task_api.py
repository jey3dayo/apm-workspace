from __future__ import annotations

import json
import os
from typing import Any, Dict, Optional
from urllib.error import HTTPError
from urllib.request import Request, urlopen


LINEAR_API_URL = "https://api.linear.app/graphql"

_cached_token: Optional[str] = None


def load_token() -> str:
    global _cached_token
    if _cached_token is not None:
        return _cached_token

    token = os.getenv("LINEAR_API_KEY") or os.getenv("LINEAR_TOKEN")
    if token:
        _cached_token = token.strip()
        return _cached_token

    env_file = os.getenv("LINEAR_ENV_FILE", ".env")
    if os.path.exists(env_file):
        with open(env_file, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                if k.strip() in {"LINEAR_API_KEY", "LINEAR_TOKEN"}:
                    _cached_token = v.strip().strip('"').strip("'")
                    return _cached_token

    raise SystemExit("LINEAR_API_KEY (or LINEAR_TOKEN) is not set.")


def gql(query: str, variables: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
    payload = json.dumps({"query": query, "variables": variables or {}}).encode("utf-8")
    token = load_token()
    req = Request(
        LINEAR_API_URL,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "Authorization": token,
        },
        method="POST",
    )
    try:
        with urlopen(req, timeout=30) as res:
            body = res.read().decode("utf-8")
    except HTTPError as e:
        detail = e.read().decode("utf-8", errors="replace")
        raise SystemExit(f"Linear API error: {e.code} {e.reason}\n{detail}")

    data = json.loads(body)
    if data.get("errors"):
        raise SystemExit(
            f"GraphQL errors: {json.dumps(data['errors'], ensure_ascii=False)}"
        )
    return data["data"]
