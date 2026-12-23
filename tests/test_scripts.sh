#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> Syntax check scripts & JSON templates"
bash -n "${ROOT_DIR}/scripts/setup-claude-code.sh"
bash -n "${ROOT_DIR}/scripts/setup-codex.sh"
bash -n "${ROOT_DIR}/scripts/verify-setup.sh"
python3 -m json.tool "${ROOT_DIR}/templates/claude-code.settings.json" >/dev/null

TMPDIR_TEST="$(mktemp -d)"
trap 'rm -rf "${TMPDIR_TEST}"' EXIT

echo "==> Test 1: Non-destructive merge, backup, and /v1 stripping in setup-claude-code.sh"
SETTINGS="${TMPDIR_TEST}/settings.json"
printf '{"permissions":{"allow":["Bash"]},"env":{"KEEP_ME":"yes"}}\n' > "${SETTINGS}"

"${ROOT_DIR}/scripts/setup-claude-code.sh" \
  --base-url "https://api.example.invalid/v1/" \
  --api-key "sk-ThinkAPI_secret9999" \
  --settings-path "${SETTINGS}"

python3 - "${SETTINGS}" <<'PY'
import json, sys
from pathlib import Path
p = Path(sys.argv[1])
data = json.loads(p.read_text(encoding="utf-8"))
assert data["permissions"]["allow"] == ["Bash"], data
assert data["env"]["KEEP_ME"] == "yes", data
assert data["env"]["ANTHROPIC_BASE_URL"] == "https://api.example.invalid", data
assert data["env"]["ANTHROPIC_AUTH_TOKEN"] == "sk-ThinkAPI_secret9999", data
backups = list(p.parent.glob("settings.json.*.bak"))
assert len(backups) == 1, backups
print("Merge + backup + URL normalization OK")
PY

echo "==> Test 2: Dry-run masks API key"
DRY_OUT=$("${ROOT_DIR}/scripts/setup-claude-code.sh" \
  --base-url "https://api.example.invalid" \
  --api-key "sk-ThinkAPI_secret9999" \
  --settings-path "${SETTINGS}" \
  --dry-run)
if [[ "${DRY_OUT}" == *"sk-ThinkAPI_secret9999"* ]]; then
  echo "FAIL: dry-run leaked raw API key" >&2
  exit 1
fi
echo "Dry-run masking OK"

echo "==> Test 3: setup-codex.sh ensures /v1 suffix"
CODEX_OUT=$("${ROOT_DIR}/scripts/setup-codex.sh" --base-url "https://api.example.invalid" --model "gpt-5.2")
[[ "${CODEX_OUT}" == *'base_url = "https://api.example.invalid/v1"'* ]]
echo "Codex snippet OK"

echo "==> Test 4: verify-setup.sh live probe against local mock server"
python3 - "${ROOT_DIR}/scripts/verify-setup.sh" "${TMPDIR_TEST}/live-settings.json" <<'PY'
import json, subprocess, sys, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

script, settings_file = sys.argv[1], Path(sys.argv[2])

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args): return
    def do_GET(self):
        if self.headers.get("Authorization") == "Bearer sk-ThinkAPI_live1234" and self.path in ("/v1/usage", "/v1/models"):
            body = b'{"ok":true}'
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(401)
            self.end_headers()

srv = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
t = threading.Thread(target=srv.serve_forever, daemon=True)
t.start()
try:
    settings_file.write_text(json.dumps({
        "env": {
            "ANTHROPIC_BASE_URL": f"http://127.0.0.1:{srv.server_port}",
            "ANTHROPIC_AUTH_TOKEN": "sk-ThinkAPI_live1234",
        }
    }), encoding="utf-8")
    res = subprocess.run([script, "--claude-settings", str(settings_file), "--live"], capture_output=True, text=True)
    assert res.returncode == 0, res.stdout + res.stderr
    assert "sk-ThinkAPI_live1234" not in res.stdout
    print("verify-setup.sh live probe OK")
finally:
    srv.shutdown()
    srv.server_close()
PY

echo "ALL TESTS PASSED!"
