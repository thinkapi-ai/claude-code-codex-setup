#!/usr/bin/env bash
# Safe, non-destructive setup helper for Claude Code (~/.claude/settings.json).
# Docs: https://thinkapi.ai/zh/docs/claude-code

set -euo pipefail

BASE_URL="${THINKAPI_API_ROOT:-}"
API_KEY="${THINKAPI_API_KEY:-}"
SETTINGS_PATH="${HOME}/.claude/settings.json"
DRY_RUN=0
VERIFY=0

usage() {
  cat <<'EOF'
Usage: setup-claude-code.sh --base-url <THINKAPI_ROOT_URL> --api-key <sk-ThinkAPI_...> [options]

Options:
  --base-url URL        ThinkAPI root URL (trailing /v1 is automatically stripped)
  --api-key KEY         ThinkAPI API key (sk-ThinkAPI_...)
  --settings-path PATH  Target settings.json path (default: ~/.claude/settings.json)
  --dry-run             Print resulting JSON without modifying any files
  --verify              Verify connectivity via GET /v1/usage (unbilled)
  -h, --help            Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-url) BASE_URL="${2:-}"; shift 2 ;;
    --api-key) API_KEY="${2:-}"; shift 2 ;;
    --settings-path) SETTINGS_PATH="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --verify) VERIFY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -z "${BASE_URL}" || -z "${API_KEY}" ]]; then
  echo "Error: both --base-url (or THINKAPI_API_ROOT) and --api-key (or THINKAPI_API_KEY) are required." >&2
  usage >&2
  exit 2
fi

# Strip trailing slashes and accidental /v1 or /v1beta (Claude Code appends /v1/messages)
NORMALIZED_URL="${BASE_URL%/}"
for suffix in "/v1beta" "/v1"; do
  if [[ "${NORMALIZED_URL}" == *"${suffix}" ]]; then
    NORMALIZED_URL="${NORMALIZED_URL%"${suffix}"}"
    NORMALIZED_URL="${NORMALIZED_URL%/}"
    echo "Notice: Stripped trailing '${suffix}' — Claude Code expects the root URL without '${suffix}'." >&2
  fi
done

if [[ ! "${NORMALIZED_URL}" =~ ^https?:// ]]; then
  echo "Error: --base-url must start with https:// or http://" >&2
  exit 2
fi

export _THINKAPI_SETTINGS_PATH="${SETTINGS_PATH}"
export _THINKAPI_BASE_URL="${NORMALIZED_URL}"
export _THINKAPI_API_KEY="${API_KEY}"
export _THINKAPI_DRY_RUN="${DRY_RUN}"

python3 - <<'PY'
import json
import os
import shutil
import time
from pathlib import Path

settings_path = Path(os.environ["_THINKAPI_SETTINGS_PATH"]).expanduser()
base_url = os.environ["_THINKAPI_BASE_URL"]
api_key = os.environ["_THINKAPI_API_KEY"]
dry_run = os.environ["_THINKAPI_DRY_RUN"] == "1"

data = {}
if settings_path.exists():
    raw = settings_path.read_text(encoding="utf-8").strip()
    if raw:
        data = json.loads(raw)
        if not isinstance(data, dict):
            raise SystemExit(f"Error: {settings_path} does not contain a JSON object.")

env = data.get("env")
if not isinstance(env, dict):
    env = {}
env["ANTHROPIC_BASE_URL"] = base_url
env["ANTHROPIC_AUTH_TOKEN"] = api_key
data["env"] = env

rendered = json.dumps(data, ensure_ascii=False, indent=2) + "\n"

if dry_run:
    masked = dict(data)
    masked_env = dict(env)
    tok = api_key
    masked_env["ANTHROPIC_AUTH_TOKEN"] = f"{tok[:6]}...{tok[-4:]}" if len(tok) > 8 else "****"
    masked["env"] = masked_env
    print(f"[DRY-RUN] Target: {settings_path}")
    print(json.dumps(masked, ensure_ascii=False, indent=2))
else:
    settings_path.parent.mkdir(parents=True, exist_ok=True)
    if settings_path.exists():
        ts = time.strftime("%Y%m%d-%H%M%S")
        backup_path = settings_path.with_name(f"{settings_path.name}.{ts}.bak")
        shutil.copy2(settings_path, backup_path)
        print(f"Backed up existing settings to: {backup_path}")
    settings_path.write_text(rendered, encoding="utf-8")
    os.chmod(settings_path, 0o600)
    print(f"Updated Claude Code settings: {settings_path}")
    print(f"  ANTHROPIC_BASE_URL = {base_url}")
PY

if [[ "${VERIFY}" -eq 1 ]]; then
  echo "Verifying connectivity via GET ${NORMALIZED_URL}/v1/usage (unbilled)..."
  HTTP_CODE=$(curl -sS -o /tmp/thinkapi_verify_usage.$$ -w "%{http_code}" \
    -H "Authorization: Bearer ${API_KEY}" \
    "${NORMALIZED_URL}/v1/usage")
  BODY=$(cat /tmp/thinkapi_verify_usage.$$)
  rm -f /tmp/thinkapi_verify_usage.$$
  if [[ "${HTTP_CODE}" -ge 200 && "${HTTP_CODE}" -lt 300 ]]; then
    echo "OK (HTTP ${HTTP_CODE}): ${BODY}"
  else
    echo "Verification failed (HTTP ${HTTP_CODE}): ${BODY}" >&2
    exit 1
  fi
fi
