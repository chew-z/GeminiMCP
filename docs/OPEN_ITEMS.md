---
title: GeminiMCP open items
date: 2026-12-21
status: active
tags: [open-items]
---

# Open items

> Everything still unresolved: verified defects, debt, and decisions waiting on a human.
> Current state lives in [STATUS.md](STATUS.md).
> Resolved items move to docs/retired/ or are deleted; this file lists only what is open.

## Decisions waiting on a human

- **Release versioning** (2026-12-19): `run_release.sh:13` hardcodes
  `new_tag="v1.1.0"` and the `v1.1.0` tag already exists — the next
  `task release` would fail or double-tag. Decide: derive the next version
  from the newest tag, take it as an input, or keep manual edits.

## Defects

- None open.

## Debt

- **Stale mcp-go note** (2026-12-19): `http_server_test.go:391-392` still
  says "mcp-go v0.51 default Allow-Headers does not yet include
  MCP-Protocol-Version", but go.mod is on v0.56.0 — re-check the default
  header list, extend the assertion or refresh the comment.
- **Hardcoded serverInfo version** (2026-12-21): `main.go:28` advertises
  `"1.0.0"` in MCP `initialize` while the release tag is `v1.1.0` — clients
  see the wrong version. Tie it to the release version (see the versioning
  decision above) or bump it on release.
- **Prequalify empty-category fallback** (observed 2026-12-21, production,
  pre-switch binary): flash returned an empty category once
  (`unknown category: ""`); the fallback engaged and the call succeeded.
  Watch whether it recurs on `deepseek-flash`; benign so far.
