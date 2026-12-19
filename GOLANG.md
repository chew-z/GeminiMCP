# GOLANG.md

Go conventions for `GeminiMCP`.
The house rules below hold across projects;
the sections marked TODO belong to this project — fill them in.

## Go version

Go 1.27 — the `go` directive in `go.mod` is the source of truth.
Language features, `encoding/json/v2`, `go fix` modernization and version discipline
live in the `golang-modern` skill; use it rather than restating them here.

## Taskfile

Every Go project has a `Taskfile.yml`; it is the one place commands are defined.

- If the project has none, add one. If it no longer covers the project —
  a new binary, a code-generation step, a deploy or release target — update it
  in the same change.
- Expected tasks: `default` (lists tasks), `build`, `test`, `lint`, `fmt`,
  and `check` — the gate that runs at least fmt/vet, lint and test.
- The gate rule is `quality-gate.md` in the tool's rules folder (`.claude/rules/` or `.qoder/rules/`).

## Build output

All binaries go into `bin/`, which is gitignored.
Build through the Taskfile, or `go build -o bin/<name> <pkg>` — never into the repo root.

## House rules

- Wrap errors with context: `fmt.Errorf("doing X: %w", err)`; match with `errors.Is` / `errors.As`.
- `ctx context.Context` is the first parameter of every function that does I/O.
- Keep `main` thin: exit with `os.Exit` from `main` or a `run()` wrapper;
  never `log.Fatal` or `log.Panic`.
- No `io/ioutil`; use `os.ReadFile`, `os.WriteFile` and friends.
- Files are `snake_case.go`, named by concern (`config.go`, `errors.go`, `logging.go`);
  packages are single lowercase words.
- Layout follows size: a small tool stays a flat `package main` at the root;
  a service with real subsystems uses `cmd/<name>/main.go` plus `internal/<pkg>/`.
- Tests sit beside the code as `*_test.go`: stdlib `testing`, table-driven with `t.Run`,
  `t.Helper()` in helpers, `t.TempDir()` / `t.Setenv()` for state.
  Use testify only where the project already does.
- Lint with `golangci-lint` and format with `gofmt`; both clean before done.

## Stack

- `github.com/mark3labs/mcp-go` — MCP server (stdio + streamable HTTP transports).
- `github.com/openai/openai-go/v3` — Responses API client for both vendors
  (DeepSeek/Qwen dialects, see `responses_provider.go`).
- `github.com/golang-jwt/jwt/v5` — JWT auth for the HTTP transport (`auth.go`).
- `github.com/joho/godotenv` — `.env` loading.
- `github.com/stretchr/testify` — test assertions (`assert`/`require`), used throughout.
- No database, no `slog`: logging is the project's own `Logger` interface
  (`logger.go`), writing to stderr.

Before adding a new dependency, check `go.mod` and prefer the standard library;
run `task tidy` after every dependency change.

## Project conventions

- Single flat `package main` at the repo root; files named by concern
  (`config.go`, `provider.go`, `http_server.go`, `gemini_ask_handler.go`).
- Configuration is environment-variable only, loaded and validated once in
  `NewConfig` (`config.go`): `PROVIDER`, `PROVIDER_API_KEY`, `PROVIDER_MODEL`
  against a static per-vendor allowlist, plus `GEMINI_*` server settings.
  Secrets live in `.env` (gitignored, template in `.env.example`); never echo values.
- JSON payloads use `json:"snake_case"` tags; never expose Go field names.
- The binary is `bin/mcp-gemini` (`task build`); the gate is `task check`
  (fmt:check, vet, lint:ci, test:short).
- Live-provider tests are environment-gated and skipped without credentials;
  unit tests must not hit the network.
