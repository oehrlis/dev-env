<!--
Prompt: reference
Version: 0.1.0
Updated: 2026-02-09
Purpose: Extended patterns and examples (selectively used).
-->
# Reference Instructions (Project-Agnostic)

This document contains **extended guidance, patterns, and examples**.
Use it as a reference when implementing changes across repos.

---

## Project Overview Template

When starting work on a new repo, collect and summarize:

- Purpose and primary languages (Bash, SQL/PLSQL, Python, ...)
- Directory layout (src/bin, src/lib, tests, docs, scripts, templates)
- Lint and test entry points (Makefile targets, scripts, CI)
- Release conventions (version file, changelog format, tag naming)
- Key architectural patterns (plugin interfaces, registry files, config layers)

Create a short "Repo Snapshot" with:

- commands to run (lint/tests/build/docs)
- main conventions (naming, env vars, logging)
- safety constraints

---

## Bash Patterns

### Strict Mode (Selective)

Use strict mode where appropriate:

```bash
set -euo pipefail
```

But do **not** add strict mode globally without checking existing scripts for:

- intentional unset vars
- `grep`/`find` patterns that rely on non-zero exit codes
- pipelines where non-zero status is expected

### SC2155-safe local assignment

```bash
local result
result="$(some_command)"
```

### Error handling pattern

```bash
if ! critical_command "${arg}"; then
  log_error "critical_command failed for ${arg}"
  return 1
fi
```

### Arrays

```bash
local items=()
items+=("a")
items+=("b")
printf '%s\n' "${items[@]}"
```

### Avoid `sed -i` portability issues

Prefer a temporary file:

```bash
tmp="$(mktemp)"
sed 's/old/new/g' "${file}" > "${tmp}"
mv "${tmp}" "${file}"
```

If the repo standardizes on GNU tools, document it and use them consistently.

---

## Naming Conventions (Adapt to Repo)

- Public functions: often prefixed (e.g., `proj_`); follow the repo pattern.
- Internal helpers: descriptive, no prefix.
- Configuration variables: often uppercase + prefix (e.g., `PROJ_`).
- Environment variables: follow platform conventions.

When unsure, search for existing conventions in the repo and match them.

---

## Configuration Loading & Overrides (Common Pattern)

Many toolkits load configuration in layers, e.g.:

1. Core defaults (read-only)
2. Standard defaults
3. Local/site overrides (optional)
4. User overrides
5. Host/SID-specific overrides

When implementing config changes:

- preserve backward compatibility
- maintain load order
- document precedence
- avoid breaking existing variable names

---

## Oracle SQL / PL/SQL Patterns

### Shell-safe SQL strings (escape `$`)

```bash
local q="SELECT name FROM v\$database;"
```

### SQL script skeleton

```sql
set echo off
set feedback on
set pagesize 50000
set linesize 200
set trimspool on
set serveroutput on size unlimited
whenever sqlerror exit failure rollback

prompt Running script...

-- SQL here

prompt Done.
exit success
```

### Prefer standard DB wrappers if the repo provides them

If a repository offers a standard wrapper function/script for DB queries
(e.g., `execute_db_query()`), use it instead of inline `sqlplus` calls.

Advantages:

- consistent formatting
- error handling
- logging
- portability across environments

---

## Logging Patterns

Prefer a single, centralized logging function if the repo has one.
If not, consider introducing a minimal wrapper:

```bash
log_info()  { printf 'INFO: %s\n' "$*" >&2; }
log_warn()  { printf 'WARN: %s\n' "$*" >&2; }
log_error() { printf 'ERROR: %s\n' "$*" >&2; }
log_debug() { [[ "${DEBUG:-0}" -eq 1 ]] && printf 'DEBUG: %s\n' "$*" >&2; }
```

Keep stdout clean for data output; log to stderr.

---

## Testing & Linting

Typical Bash toolchain:

- ShellCheck
- shfmt
- BATS

Common Make targets:

- `make lint`
- `make test`
- `make test-full`
- `make ci`
- `make pre-commit`

When test suites are slow, capture output once and analyze logs:

```bash
bats tests/test_*.bats > /tmp/test_results.log 2>&1 || true
grep -E "^(ok|not ok)" /tmp/test_results.log | tail -30
tail -5 /tmp/test_results.log
```

---

## Git Workflow

- Use `main` as default unless repo says otherwise.
- Branch naming (adapt as needed):
  - `feat/<issue>-<desc>`
  - `fix/<issue>-<desc>`
  - `docs/<desc>`
  - `chore/<desc>`

Commit messages:

- Prefer Conventional Commit style:
  - `feat: ...`
  - `fix: ...`
  - `docs: ...`
  - `refactor: ...`
  - `test: ...`
  - `chore: ...`

---

## Release Workflow (Template)

1. Update version file(s)
2. Update `CHANGELOG.md`
3. Update release notes (e.g., `doc/releases/vX.Y.Z.md`)
4. Run tests (smart + full if required)
5. Run lint
6. Commit release prep
7. Create annotated tag: `git tag -a vX.Y.Z -m "Release vX.Y.Z"`
8. Push commits and tags (confirm before any force operations)

---

## 10. Docs Publishing: Markdown → PDF and MkDocs

### 10.1 Markdown → PDF with Dockerized pandoc

Use a pandoc+LaTeX Docker image for consistent builds:

```bash
PANDOC_IMAGE="pandoc-latex" ./publishing/md2pdf.sh docs/mydoc.md
```

Allow passing extra args via env var (e.g., templates, metadata, fonts).

### 10.2 MkDocs for GitHub Pages

Keep MkDocs config minimal and deterministic:

- `mkdocs.yml` in a `site/` or root folder
- `mkdocs serve` for local preview
- `mkdocs build` for CI

---

## 11. Mermaid Diagrams (Recommended Types)

- Workflow: `flowchart TD`
- Interactions: `sequenceDiagram`
- States: `stateDiagram-v2`
- Dependency overview: `flowchart LR`

Best practice:

1) Generate a factual inventory (libs/functions/calls).
2) Diagram from the inventory.
3) Keep diagrams readable; avoid over-connecting nodes.

---

## 12. Performance & Robustness

- Minimize subprocess calls in shell loops.
- Prefer built-ins where possible.
- Cache expensive results.
- Avoid repeated parsing of large files.
- Keep outputs machine-friendly; log to stderr, data to stdout.

---

## 13. Anti-Patterns to Avoid

- Hardcoded absolute paths (use configuration and discovery)
- Silent failures (always return non-zero + log)
- Duplicated code (extract shared functions)
- Exporting functions unnecessarily
- Guessing product types from names (prefer config/metadata)
- Introducing breaking changes without compatibility shims
