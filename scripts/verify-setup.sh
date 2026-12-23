#!/usr/bin/env bash
# Inspect local Claude Code / ThinkAPI environment and optionally probe /v1/usage & /v1/models.

set -euo pipefail

CLAUDE_SETTINGS="${HOME}/.claude/settings.json"
LIVE_CHECK=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --claude-settings) CLAUDE_SETTINGS="${2:-}"; shift 2 ;;
    --live) LIVE_CHECK=1; shift ;;
    -h|--help)
      echo "Usage: verify-setup.sh [--claude-settings PATH] [--live]"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

export _CLAUDE_SETTINGS="${CLAUDE_SETTINGS}"
export _LIVE_CHECK="${LIVE_CHECK}"

python3 - <<'PY'
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

def mask(val: str) -> str:
    val = val.strip()
    if len(val) <= 8:
        return "*" * len(val)
    return f"{val[:6]}...{val[-4:]}"

issues = 0
settings_path = Path(os.environ["_CLAUDE_SETTINGS"]).expanduser()
live_check = os.environ["_LIVE_CHECK"] == "1"

probe_root = os.environ.get("THINKAPI_API_ROOT", "").strip().rstrip("/")
probe_key = os.environ.get("THINKAPI_API_KEY", "").strip()

print("=== Claude Code Settings Check ===")
if settings_path.exists():
    data = json.loads(settings_path.read_text(encoding="utf-8"))
    env = data.get("env", {}) if isinstance(data, dict) else {}
    base_url = str(env.get("ANTHROPIC_BASE_URL", "")).strip()
    token = str(env.get("ANTHROPIC_AUTH_TOKEN", "")).strip()
    print(f"File: {settings_path}")
    print(f"  ANTHROPIC_BASE_URL   = {base_url or '<unset>'}")
    print(f"  ANTHROPIC_AUTH_TOKEN = {mask(token) if token else '<unset>'}")
    if base_url.rstrip("/").endswith(("/v1", "/v1beta")):
        print("  [WARN] ANTHROPIC_BASE_URL should NOT end with /v1 or /v1beta for Claude Code!")
        issues += 1
    if not probe_root and base_url:
        probe_root = base_url.rstrip("/")
    if not probe_key and token:
        probe_key = token
else:
    print(f"Not found: {settings_path}")

print("\n=== Shell Environment Check ===")
print(f"  THINKAPI_API_ROOT = {os.environ.get('THINKAPI_API_ROOT', '<unset>')}")
print(f"  THINKAPI_API_KEY  = {mask(os.environ['THINKAPI_API_KEY']) if os.environ.get('THINKAPI_API_KEY') else '<unset>'}")
openai_base = os.environ.get("OPENAI_BASE_URL", "")
print(f"  OPENAI_BASE_URL   = {openai_base or '<unset>'}")
if openai_base and not openai_base.rstrip("/").endswith("/v1"):
    print("  [WARN] OPENAI_BASE_URL usually requires a trailing '/v1' for OpenAI SDKs/Codex/TRAE.")
    issues += 1

if live_check:
    print("\n=== Live Gateway Probe (unbilled) ===")
    if not probe_root or not probe_key:
        print("  [FAIL] Missing API root or key for live check.")
        sys.exit(1)
    for path in ("/v1/usage", "/v1/models"):
        req = urllib.request.Request(
            f"{probe_root}{path}",
            headers={"Authorization": f"Bearer {probe_key}", "User-Agent": "claude-code-codex-setup/0.1"},
        )
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                print(f"  [OK]   GET {path} -> HTTP {resp.status}")
        except urllib.error.HTTPError as exc:
            print(f"  [FAIL] GET {path} -> HTTP {exc.code}")
            issues += 1
        except urllib.error.URLError as exc:
            print(f"  [FAIL] GET {path} -> {exc.reason}")
            issues += 1

sys.exit(1 if issues else 0)
PY
