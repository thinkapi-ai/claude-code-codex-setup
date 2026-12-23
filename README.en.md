# claude-code-codex-setup

> **Safe setup scripts & configuration templates** for connecting **Claude Code**, **OpenAI Codex**, **CC Switch**, **TRAE / TRAE CN**, **Qoder**, and **WorkBuddy** to **[ThinkAPI](https://thinkapi.ai/en)** or compatible AI API gateways.

[简体中文](./README.md) · **English** · [ThinkAPI Profile](https://github.com/thinkapi-ai) · [`thinkapi-cli`](https://github.com/thinkapi-ai/thinkapi-cli) · [`ai-api-sdk-examples`](https://github.com/thinkapi-ai/ai-api-sdk-examples)

---

## Highlights

- **Non-destructive Claude Code setup** (`scripts/setup-claude-code.sh`): creates a timestamped backup of `~/.claude/settings.json`, merges only `env.ANTHROPIC_BASE_URL` and `env.ANTHROPIC_AUTH_TOKEN`, strips accidental trailing `/v1`, supports `--dry-run` (masked key) and `--verify` (unbilled `GET /v1/usage`).
- **Codex config generator** (`scripts/setup-codex.sh`): guarantees the `/v1` suffix expected by OpenAI-compatible clients.
- **Setup verifier** (`scripts/verify-setup.sh`): audits local config files, checks URL suffix rules, masks keys, and runs live unbilled probes against `/v1/usage` and `/v1/models`.

## Usage

```bash
git clone https://github.com/thinkapi-ai/claude-code-codex-setup.git
cd claude-code-codex-setup

# 1. Configure Claude Code (with backup + live check)
./scripts/setup-claude-code.sh \
  --base-url "<your-thinkapi-root-url>" \
  --api-key "sk-ThinkAPI_xxxxxxxx" \
  --verify

# 2. Print Codex config.toml snippet
./scripts/setup-codex.sh --base-url "<your-thinkapi-root-url>" --model "<model-id>"

# 3. Verify local setup
./scripts/verify-setup.sh --live
```

## Official Client & Troubleshooting Guides

- **Screenshot Walkthroughs**: [Clients Overview](https://thinkapi.ai/en/docs/clients) · [Claude Code](https://thinkapi.ai/en/docs/claude-code) · [Codex](https://thinkapi.ai/en/docs/codex) · [CC Switch](https://thinkapi.ai/en/docs/cc-switch) · [TRAE](https://thinkapi.ai/en/docs/trae) · [Qoder](https://thinkapi.ai/en/docs/qoder) · [WorkBuddy](https://thinkapi.ai/en/docs/workbuddy)
- **Copy-Ready Tool & Error Guides**: [All Guides](https://thinkapi.ai/en/guides) · [OpenClaw](https://thinkapi.ai/en/guides/openclaw) · [OpenCode](https://thinkapi.ai/en/guides/opencode) · [Cursor](https://thinkapi.ai/en/guides/cursor) · [Cline / Roo Code](https://thinkapi.ai/en/guides/cline) · [Gemini CLI](https://thinkapi.ai/en/guides/gemini-cli) · [Claude Code 401/403/404/429 Troubleshooting](https://thinkapi.ai/en/guides/claude-code-429-401-troubleshooting)
- **Pricing & LLM Index**: [Public Models & Pricing](https://thinkapi.ai/en/pricing) · [AI Coding Agents Solution](https://thinkapi.ai/en/solutions/coding-agents) · [`llms.txt`](https://thinkapi.ai/llms.txt)

## Tests

```bash
./tests/test_scripts.sh
```
