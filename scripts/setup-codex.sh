#!/usr/bin/env bash
# Helper to generate OpenAI Codex configuration snippet for ThinkAPI.
# Docs: https://thinkapi.ai/zh/docs/codex

set -euo pipefail

BASE_URL="${THINKAPI_API_ROOT:-}"
MODEL="<model-id>"
PROVIDER_NAME="thinkapi"
WRITE_PATH=""

usage() {
  cat <<'EOF'
Usage: setup-codex.sh --base-url <THINKAPI_ROOT_URL> [options]

Options:
  --base-url URL        ThinkAPI root URL (automatically ensures /v1 suffix for Codex)
  --model MODEL         Default model ID (default: <model-id>)
  --provider-name NAME  Provider identifier in config.toml (default: thinkapi)
  --write PATH          Write snippet to PATH (default: print to stdout only)
  -h, --help            Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-url) BASE_URL="${2:-}"; shift 2 ;;
    --model) MODEL="${2:-}"; shift 2 ;;
    --provider-name) PROVIDER_NAME="${2:-}"; shift 2 ;;
    --write) WRITE_PATH="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -z "${BASE_URL}" ]]; then
  echo "Error: --base-url (or THINKAPI_API_ROOT) is required." >&2
  usage >&2
  exit 2
fi

CLEAN_URL="${BASE_URL%/}"
if [[ "${CLEAN_URL}" != */v1 ]]; then
  OPENAI_URL="${CLEAN_URL}/v1"
else
  OPENAI_URL="${CLEAN_URL}"
fi

SNIPPET=$(cat <<EOF
model_provider = "${PROVIDER_NAME}"
model = "${MODEL}"

[model_providers.${PROVIDER_NAME}]
name = "ThinkAPI"
base_url = "${OPENAI_URL}"
env_key = "THINKAPI_API_KEY"
wire_api = "responses"
EOF
)

if [[ -n "${WRITE_PATH}" ]]; then
  mkdir -p "$(dirname "${WRITE_PATH}")"
  printf '%s\n' "${SNIPPET}" > "${WRITE_PATH}"
  echo "Wrote Codex config snippet to: ${WRITE_PATH}"
else
  printf '%s\n' "${SNIPPET}"
  echo ""
  echo "# Next: export your ThinkAPI key in ~/.zshrc or ~/.bashrc:"
  echo 'export THINKAPI_API_KEY="sk-ThinkAPI_xxxxxxxx"'
fi
