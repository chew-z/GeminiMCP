---
title: GeminiMCP architecture
date: 2026-12-19
status: active
tags: [architecture]
---

# GeminiMCP architecture

> How the system is built, as verified against the code.
> Current health lives in [STATUS.md](STATUS.md); unresolved work in [OPEN_ITEMS.md](OPEN_ITEMS.md).

## What the system does

GeminiMCP is a single-binary MCP server (`mcp-gemini`, flat `package main`)
that answers coding and analysis questions through a server-owned LLM provider
— DeepSeek or Qwen, both via the OpenAI-compatible Responses API.
MCP clients provide task intent and repository context; the server decides
thinking effort, token limits, retries and caching, and selects the system
prompt itself (clients cannot inject one).

Surface exposed to clients (`server_handlers.go:32`, `registerPrompts` at
`server_handlers.go:91`):

- the `gemini_ask` tool — question plus optional GitHub context
  (`github_repo` with `github_files` / `github_pr` / `github_commits` /
  `github_diff_base` + `github_diff_head`); repository context is the only
  input surface;
- 10 prompts: 7 coding (`code_review`, `explain_code`, `debug_help`,
  `refactor_suggestions`, `architecture_analysis`, `test_generate`,
  `security_analysis`) and 3 GitHub-workflow shortcuts (`review_pr`,
  `explain_commit`, `compare_refs`) — `prompts.go:11-70`;
- two transports: **HTTP** (JWT-secured, preferred) and **stdio**
  (compatibility fallback for local MCP clients) — `main.go:128`.

A degraded `gemini_ask` registration returns a structured error when provider
setup fails, so the server still starts and reports why
(`server_handlers.go:220`).

## Components

| Component | Responsibility |
| --- | --- |
| `config.go` | Env-driven configuration, validation in `NewConfig` |
| `provider.go` | Provider-neutral types, model allowlists, provider selection |
| `responses_provider.go` | Responses API provider (`responsesProvider`) and response conversion |
| `deepseek_responses_dialect.go` | DeepSeek dialect (reasoning-effort mapping) |
| `qwen_responses_dialect.go` | Qwen dialect (effort mapping, session-cache header) |
| `gemini_ask_handler.go` | Context gathering and generation orchestration |
| `envelope.go` | XML context envelope rendering |
| `prequalify.go` | Server-side system-prompt selection |
| `github_diff.go`, `github_*_handler.go`, `file_handlers.go` | GitHub REST context fetching |
| `auth.go` | JWT middleware for the HTTP transport |
| `http_server.go` | Streamable-HTTP transport wiring |
| `logger.go` | Own `Logger` interface to stderr (not slog) |

## Data flow

1. **Startup** — `NewConfig` validates `PROVIDER`, credentials, endpoint
   settings and the static model allowlist (`config.go:406`, `config.go:425`);
   `NewProvider` builds a `responsesProvider` with the vendor dialect
   (`provider.go:70`, `provider.go:87`); the server registers tool, prompts
   and transport (`main.go:127`).
2. **Request** — `gemini_ask` gathers optional GitHub files, PRs, commits and
   diffs, renders them into the XML envelope
   (`<context>` / `<task>` / `<final_instruction>`, `envelope.go:98-111`;
   attacker-controllable bodies emitted as raw text), runs prequalification
   to pick a category-specific system prompt (`prequalify.go`), then calls
   `Provider.Generate`.
3. **Generation** — the single `responsesProvider` maps the common request to
   the Responses API shape (`input` / `instructions`)
   (`responses_provider.go:56-70`); each vendor dialect owns reasoning-effort
   mapping and cache headers (`responses_provider.go:18-21`); the handler owns
   retries (`retry.go`) and result conversion. Every call is single-turn: the
   full envelope is sent in `input`, no conversation state server-side.

## Provider model allowlist

| Provider | API | Model | Endpoint |
| --- | --- | --- | --- |
| DeepSeek | Responses | `deepseek-v4-pro`, `deepseek-flash` | Defaults to `https://api.deepseek.com` |
| Qwen | Responses | `qwen3.7-max`, `qwen3.7-plus`, `qwen3.8-max` | `PROVIDER_BASE_URL` required |

`provider.go:21` and `provider.go:24` are the source of truth. Qwen accepts a
DashScope-compatible endpoint such as
`https://dashscope-intl.aliyuncs.com/compatible-mode/v1`.

### Effort and caching rules (load-bearing)

- **`qwen3.8-max` is thinking-only**: DashScope rejects effort `none` with a
  400. It accepts `low`/`high`/`xhigh` and defaults to `xhigh` with a
  131072-token thinking budget. The Responses API exposes no thinking-budget
  cap — effort is the only lever — so the dialect serves thinking-forced
  models at `low` on every request (long generations at top effort overran
  multi-minute budgets in production while review-class work ran ~45 s at
  low). Future thinking-forced models go into `thinkingForcedQwenModels`
  (`provider.go:34`).
- **The effort floor is `low`, not `none`**, for both vendors: DeepSeek
  documents only `low`/`high`/`max`, and DashScope rejects `none` for
  thinking-only models. Thinking-disabled requests use minimal thinking, not
  no thinking (`deepseek_responses_dialect.go:12-15`,
  `deepseek_responses_dialect.go:21-26`).
- **Qwen session cache**: the dialect sends `x-dashscope-session-cache:
  enable` (`qwen_responses_dialect.go:42`); it works single-turn — measured
  2026-08-16, a repeated request hit the cache for 5144/5153 input tokens
  with no `previous_response_id` chain. DeepSeek keeps no session chain and
  sends no cache headers, but its API applies automatic server-side prompt
  caching (production log 2026-12-21: `cached_tokens=256` on repeated calls).
- **Prequalification runs on a dedicated cheap model**
  (`prequalifyModelForVendor`, `provider.go:43-45`: `deepseek-flash`,
  `qwen3.7-plus` — same credentials and endpoint). This is load-bearing, not
  just cost hygiene: a prequalify call immediately followed by generation on
  `qwen3.8-max` reliably wedged the generation in production (>300 s until
  gateway 504) while either call alone was fine.

## Data model

No database. State is per-request only; configuration comes from the
environment. Nothing persists between calls except the provider-side session
cache described above.

## Configuration

Required environment (`config.go`): `PROVIDER` (`deepseek` or `qwen`),
`PROVIDER_API_KEY`, `PROVIDER_MODEL` (validated against the allowlist);
`PROVIDER_BASE_URL` for Qwen. `GEMINI_GITHUB_TOKEN` is needed for all
`github_*` parameters and optional for public repos (`config.go:298`).
Copy `.env.example` to `.env` and fill required values; `.env` is gitignored.

Server knobs in `.env.example` cover transport (`GEMINI_ENABLE_HTTP`,
`GEMINI_HTTP_ADDRESS`, `GEMINI_HTTP_PATH`, `GEMINI_HTTP_STATELESS`), auth
(`GEMINI_AUTH_ENABLED`, `GEMINI_AUTH_SECRET_KEY`), CORS
(`GEMINI_HTTP_CORS_ENABLED`, `GEMINI_HTTP_CORS_ORIGINS`), timeouts and retries
(`GEMINI_TIMEOUT`, `GEMINI_HTTP_WRITE_TIMEOUT`, `GEMINI_MAX_RETRIES`,
`GEMINI_INITIAL_BACKOFF`, `GEMINI_MAX_BACKOFF`), GitHub context limits
(`GEMINI_MAX_GITHUB_*`), logging (`GEMINI_LOG_LEVEL`) and generation
(`GEMINI_TEMPERATURE`, `PROVIDER_MAX_TOKENS`).

## Known constraints

- `WriteTimeout` defaults to `GEMINI_TIMEOUT + 60s` (`config.go:318-324`,
  applied at `http_server.go:24`), so long thinking-mode calls can outlive
  the outbound budget and surface as `context.Canceled` — check this coupling
  first when diagnosing cancellations.
- `http.TimeoutHandler` is contraindicated: it buffers writes and breaks MCP
  streaming heartbeats (`GEMINI_HTTP_HEARTBEAT`). Do not propose it for
  timeout handling.
- The code default for `GEMINI_HTTP_CORS_ENABLED` is `true`
  (`config.go:35`); production sets it `false` — the server has no browser
  clients there.
- The server logs to stderr; `logs/Gemini.log` exists only where production
  redirects stderr. Locally, capture stderr when diagnosing runtime behavior.
