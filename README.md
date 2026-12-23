# claude-code-codex-setup

> **AI 编程工具一键接入中转站脚本与配置模板** —— 面向 **[ThinkAPI](https://thinkapi.ai/zh)** 与兼容网关，安全、无损配置 **Claude Code**、**OpenAI Codex**、**CC Switch**、**TRAE / TRAE CN**、**Qoder** 与 **WorkBuddy**。

<p>
  <a href="https://thinkapi.ai/auth/register"><img src="https://img.shields.io/badge/ThinkAPI-%E7%AB%8B%E5%8D%B3%E6%B3%A8%E5%86%8C-315cf5?style=flat-square" alt="立即注册 ThinkAPI" /></a>
  <a href="https://thinkapi.ai/zh/docs/clients"><img src="https://img.shields.io/badge/Docs-%E5%AE%A2%E6%88%B7%E7%AB%AF%E6%8E%A5%E5%85%A5%E6%80%BB%E8%A7%88-1e293b?style=flat-square" alt="客户端接入总览" /></a>
  <a href="https://thinkapi.ai/zh/status"><img src="https://img.shields.io/badge/Status-24h%20%E5%AE%9E%E6%97%B6%E7%8A%B6%E6%80%81-10b981?style=flat-square" alt="24h 服务状态" /></a>
  <img src="https://img.shields.io/badge/License-MIT-64748b?style=flat-square" alt="MIT License" />
</p>

**简体中文** · [English](./README.en.md) · [ThinkAPI 主页](https://github.com/thinkapi-ai) · [CLI 诊断工具 `thinkapi-cli`](https://github.com/thinkapi-ai/thinkapi-cli) · [多语言 SDK 示例](https://github.com/thinkapi-ai/ai-api-sdk-examples)

---

## 为什么需要这个仓库？

给 **Claude Code**、**Codex**、**TRAE**、**Qoder** 配 API 中转站时，最常见的两个坑：
1. **Base URL 末尾 `/v1` 填错** — Claude Code（Anthropic 协议）和原生 Gemini 客户端需要填**根地址（不能加 `/v1`）**，而 Codex / TRAE / Qoder（OpenAI 兼容协议）需要填 **`<根地址>/v1`**。
2. **手改 `~/.claude/settings.json` 破坏原有配置或语法报错** — 本仓库脚本会在修改前**自动备份**，仅合并 `ANTHROPIC_BASE_URL` 和 `ANTHROPIC_AUTH_TOKEN`，保留你原有的权限与插件设置，并支持 `--dry-run` 预览与 `--verify` 连通性检查。

---

## 快速开始

先在 [ThinkAPI 工作台 → API 密钥](https://thinkapi.ai/app/keys) 创建密钥（`sk-ThinkAPI_…`）并复制账号专属的 **API 连接地址**。

```bash
git clone https://github.com/thinkapi-ai/claude-code-codex-setup.git
cd claude-code-codex-setup
```

### 1. 一键无损配置 Claude Code（CLI / VS Code / JetBrains / Claude Desktop）

```bash
# 先预览（不会修改文件，密钥自动脱敏）
./scripts/setup-claude-code.sh \
  --base-url "<你的-thinkapi-根地址>" \
  --api-key "sk-ThinkAPI_xxxxxxxx" \
  --dry-run

# 正式写入（自动备份旧 settings.json、自动去掉误填的 /v1、并验证 /v1/usage）
./scripts/setup-claude-code.sh \
  --base-url "<你的-thinkapi-根地址>" \
  --api-key "sk-ThinkAPI_xxxxxxxx" \
  --verify
```

> 官方完整图文文档：[Claude Code 接入指南](https://thinkapi.ai/zh/docs/claude-code) · 多账号/分组切换：[CC Switch 指南](https://thinkapi.ai/zh/docs/cc-switch)

### 2. 生成 OpenAI Codex 配置片段

```bash
./scripts/setup-codex.sh \
  --base-url "<你的-thinkapi-根地址>" \
  --model "<model-id>"
```

脚本会自动确保 `base_url` 末尾带上 `/v1`。可将输出写入 `~/.codex/config.toml` 并导出 `THINKAPI_API_KEY`，详情见 [官方 Codex 教程](https://thinkapi.ai/zh/docs/codex)。

### 3. 一键体检本地配置与连通性

```bash
./scripts/verify-setup.sh --live
```

自动检查 `~/.claude/settings.json`、`THINKAPI_API_ROOT`、`OPENAI_BASE_URL` 末尾 `/v1` 规则，并探测免费的 `/v1/usage` 与 `/v1/models` 接口。

---

## 各工具 Base URL 速查表与官方教程

| 客户端 / AI IDE | 协议类型 | Base URL 规则 | 模板 / 官方教程 |
| :--- | :--- | :--- | :--- |
| **Claude Code** | Anthropic Messages | `<API_ROOT>`（**不加 `/v1`**） | [模板](./templates/claude-code.settings.json) · [官方教程](https://thinkapi.ai/zh/docs/claude-code) |
| **OpenAI Codex** | OpenAI Responses | `<API_ROOT>/v1` | [模板](./templates/codex.config.toml) · [官方教程](https://thinkapi.ai/zh/docs/codex) |
| **CC Switch** | 多配置统一管理 | 按对应客户端自动管理 | [官方教程](https://thinkapi.ai/zh/docs/cc-switch) |
| **TRAE / TRAE CN** | OpenAI 兼容 | `<API_ROOT>/v1` | [环境变量模板](./templates/openai-compatible.env.example) · [官方教程](https://thinkapi.ai/zh/docs/trae) |
| **Qoder** | OpenAI 兼容 | `<API_ROOT>/v1` | [环境变量模板](./templates/openai-compatible.env.example) · [官方教程](https://thinkapi.ai/zh/docs/qoder) |
| **WorkBuddy** | 原生 / OpenAI 兼容 | 参考文档 | [官方教程](https://thinkapi.ai/zh/docs/workbuddy) |
| **OpenClaw / OpenCode** | Anthropic / OpenAI Responses | 按协议区分是否带 `/v1` | [OpenClaw](https://thinkapi.ai/zh/guides/openclaw) · [OpenCode](https://thinkapi.ai/zh/guides/opencode) |
| **Cursor / Cline / Roo Code** | Anthropic / OpenAI 兼容 | Anthropic 不加 `/v1`，OpenAI 加 `/v1` | [Cursor](https://thinkapi.ai/zh/guides/cursor) · [Cline / Roo Code](https://thinkapi.ai/zh/guides/cline) |
| **Gemini CLI / Cherry Studio** | Gemini 原生 / 多协议 | Gemini 不加 `/v1` | [Gemini CLI](https://thinkapi.ai/zh/guides/gemini-cli) · [Cherry Studio](https://thinkapi.ai/zh/guides/cherry-studio) |

---

## 运行测试

```bash
./tests/test_scripts.sh
```

---

## 相关入口

- **公开模型目录与价格（免登录）**：[thinkapi.ai/zh/pricing](https://thinkapi.ai/zh/pricing) · [AI 编程工具统一接入方案](https://thinkapi.ai/zh/solutions/coding-agents)
- **高频报错排查**：[Claude Code 401/403/404/429 与缓存失效排查清单](https://thinkapi.ai/zh/guides/claude-code-429-401-troubleshooting) · [故障排查文档](https://thinkapi.ai/zh/docs/troubleshooting)
- **立即注册 & 实时状态**：[thinkapi.ai/auth/register](https://thinkapi.ai/auth/register) · [24h 服务状态](https://thinkapi.ai/zh/status) · [合作返利计划](https://thinkapi.ai/zh/partners)
- **AI 机读索引 & 支持**：[`llms.txt`](https://thinkapi.ai/llms.txt) · [提交工单](https://thinkapi.ai/app/tickets?new=1) · QQ 交流群 `1121735697` · 邮箱 `support@thinkapi.ai`
