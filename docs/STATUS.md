---
title: GeminiMCP status
date: 2026-12-21
status: active
tags: [status]
---

# Status

> Where the project stands today.
> Design lives in [ARCHITECTURE.md](ARCHITECTURE.md); unresolved work in [OPEN_ITEMS.md](OPEN_ITEMS.md).

## Toolchain

- Go: `go` directive 1.27.0; installed `go1.27.5 darwin/arm64` — aligned
  (bumped from 1.26.0 on 2026-12-19 during the scaffold-init finish, with
  `go fix ./...` modernization).
- golangci-lint 2.16.0, config `.golangci.yml` (scaffold baseline, now tracked).
- go-task 3.55.0; the gate is `task check` (fmt:check, vet, lint:ci, test:short).
- markdownlint-cli2 v0.25.0 with the canonical `.markdownlint.yaml` baseline
  (now tracked) plus the dialogue-paragraph rule under `tools/markdownlint/`.
- codanna index rebuilt 2026-12-19 with the scaffold `.codannaignore`
  (JavaScript parser stays disabled; `tools/markdownlint/` is excluded).

## Health

- `task check` passes as of 2026-12-21 (deepseek-flash switch).
- `task lint:md` green as of 2026-12-21.
- Released: v1.1.0 on GitHub (`chew-z/GeminiMCP`). Production deployment
  serves HTTP transport on `karma.rrj.pl` behind nginx
  (configs kept locally in `docs/nginx/`, gitignored). Verified live and
  auth-enforcing 2026-12-21; redeployed 2026-12-21 to `deepseek-flash`
  (generation and prequalify), confirmed by the startup log.
- No database: `POSTGRES.md` skeleton deleted 2026-12-19 (confirmed no
  database use in code or `go.mod`).
- `AGENTS.md` stays declined (removed in `9661cbb`, still ignored); the
  `CLAUDE.md` map no longer references it.
- `mcp-grade` stays `.claude/`-only and `gemini-api` stays mirrored in both
  skill folders, by decision 2026-12-19; the scaffold's step-9 symmetry
  check is knowingly unmet for `mcp-grade`.

## Recent changes

- 2026-12-21: dependency update — mcp-go v0.56.0 → v1.10.0 (test helper moved
  to `server/servertest`; default CORS Allow-Headers now includes
  MCP-Protocol-Version, assertion extended and stale note resolved),
  openai-go/v3 v3.43.0 → v3.111.0, jwt/v5 v5.4.0; `go` directive unchanged at
  1.27.0. `task check` green.
- 2026-12-21: DeepSeek generation and prequalify switched from the stale
  versioned `deepseek-v4-flash` id to the rolling `deepseek-flash` alias
  (serves V4.1-Flash-1214); `deepseek-v4-pro` stays allowed (`1f7b31b`).
  Production liveness, JWT auth, and serving model confirmed via MCP probe;
  docs swept for consistency. Production redeployed same day.
- 2026-12-19: scaffold re-init (`--refresh`, rev `33f3480`) and init-finish
  session: Go 1.27 bump + `go fix`, gate findings fixed, `Taskfile.yml`
  merged (binary `mcp-gemini`; kept `run`/`run-http`/`release`), `.gitignore`
  switched to trackable rules/gate config, role docs filled, entry-file map
  rewritten; rules and skills reviewed — the three proposed path-scoped
  rules (release, provider-allowlist, timeout-coupling) were declined on
  2026-12-19, and old docs (`docs/ARCHITECTURE OVERVIEW.md`,
  `CLAUDE.old.md`) were trashed after their content was merged into the
  role docs.
- 2026-08-16: DeepSeek migrated to the Responses API; server-provided retry
  backoff hints; reasoning-effort floor `low` instead of `none`; live
  coverage for forced thinking and session-cache audit; startup logging of
  provider/model config (v1.1.0).
