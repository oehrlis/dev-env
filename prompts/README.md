# Prompts

This directory contains **instruction documents** for the local AI assistant
used in this development environment.

The prompts are **project-agnostic** and designed to work with local LLMs
(e.g. via Ollama + VS Code extensions).

## Files

### `system.md`

**Always-on rules** (highest priority).

This file defines:

- safety guardrails (no sudo, no destructive ops without confirmation)
- coding standards (Bash, SQL/PLSQL, portability)
- testing, linting, and release expectations
- documentation and diagram rules

It should be injected as a **system prompt** on every interaction.
Rules in this file must not be violated unless explicitly instructed.

### `reference.md`

**Extended guidance and patterns**.

This file contains:

- coding patterns and examples
- architectural conventions
- workflow templates (testing, releases, docs)
- best practices and anti-patterns

It is used as **reference context** when needed, but not necessarily injected
on every request.

## Usage

Typical usage patterns:

- VS Code assistants (e.g. Continue) automatically inject `system.md`
- `reference.md` is retrieved selectively for complex tasks
- operator scripts may include either file when generating context

## Design Principles

- Keep `system.md` **short, strict, and stable**
- Keep `reference.md` **descriptive and extensible**
- Prefer explicit rules over implicit assumptions
- Update prompts deliberately — they are part of your toolchain
