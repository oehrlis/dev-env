# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- New repository operator script `operators/repo-new-bash-script.sh` to create
  Bash scripts from templates with placeholder rendering and skeleton content.
- New reusable file header templates:
  `templates/bash/header.sh`, `templates/bash/function_comment.txt`,
  `templates/config/header.conf`, and `templates/sql/header.sql`.
- New prompt quality checklist in `prompts/LINT_CHECKLIST.md`.
- `.gitignore` entry for `.DS_Store` files.

### Changed

- Expanded `prompts/system.md` with required file-header and comment-style rules
  for Bash, SQL, and config files.

## [0.1.0] - 2026-02-09

### Added

- Initial `CHANGELOG.md`.

### Changed

- Updated prompt documentation and references.
