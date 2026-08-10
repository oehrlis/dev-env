#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# DevEnv - Repository Operator
# ------------------------------------------------------------------------------
# Name.......: repo-shellcheck-fix.sh
# Author.....: Stefan Oehrli (oes) stefan.oehrli@oradba.ch
# Editor.....: Stefan Oehrli
# Date.......: 2026.02.09
# Revision...: 0.1.0
# Purpose....: Run shfmt + shellcheck on a target repo (safe, branch-first).
# Notes......: Formats files with shfmt and reports ShellCheck findings.
# Reference..: -
# License....: Apache License Version 2.0, January 2004 as shown
#              at http://www.apache.org/licenses/
# ------------------------------------------------------------------------------

set -euo pipefail

# -- Default Values ------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEVENV_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)" # reserved for future use

DEFAULT_SHFMT_FLAGS="-w -i 4 -ci -bn"
DEFAULT_SHELLCHECK_FLAGS=""

repo=""
branch=""
create_branch=1
do_commit=0
dry_run=0

# If set, only operate on these (space-separated) relative paths.
paths=""

# -- Functions -----------------------------------------------------------------
usage() {
    cat <<'EOF'
Usage:
  repo-shellcheck-fix.sh -r <repo_path> [options]

Options:
  -r <repo_path>     Target git repository path (must contain .git)
  -b <branch_name>   Branch name to create/switch to (default: auto-generated)
  --no-branch        Do not create/switch branches (operate on current branch)
  --commit           Commit formatting changes (shfmt) if any
  --dry-run          Show what would change; do not modify files or commit
  --paths "<p...>"   Space-separated relative paths to check/format
                     Example: --paths "bin/foo.sh lib/common.sh"

Tooling:
  - Requires: shfmt, shellcheck
  - Uses: git

Examples:
  repo-shellcheck-fix.sh -r ~/code/oradba
  repo-shellcheck-fix.sh -r ~/code/oradba --commit
  repo-shellcheck-fix.sh -r ~/code/oradba -b fix/shellcheck --commit
  repo-shellcheck-fix.sh -r ~/code/oradba --paths "bin/*.sh lib/*.sh"

EOF
}

log() { printf '%s\n' "$*" >&2; }

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

need_dir() {
    [[ -d "$1" ]] || die "Directory not found: $1"
}

is_git_repo() {
    [[ -d "$1/.git" ]]
}

timestamp_branch() {
    # YYYYMMDD-HHMMSS
    date +%Y%m%d-%H%M%S
}

auto_branch_name() {
    printf 'chore/shellcheck-%s\n' "$(timestamp_branch)"
}

git_clean_check() {
    local repo_root="$1"
    (cd "${repo_root}" && git diff --quiet && git diff --cached --quiet) \
        || die "Working tree not clean. Commit/stash before running."
}

select_files() {
    # Prints NUL-separated file list to stdout (for safe xargs -0).
    local repo_root="$1"

    cd "${repo_root}"

    if [[ -n "${paths}" ]]; then
        # Expand globs via shell in repo context.
        # shellcheck disable=SC2086
        for p in ${paths}; do
            # Use git ls-files to stay within repo files where possible.
            # If user passes a glob, we use compgen to expand it.
            while IFS= read -r f; do
                [[ -f "${f}" ]] && printf '%s\0' "${f}"
            done < <(compgen -G "${p}" || true)
        done
        return 0
    fi

    # Default: tracked .sh/.bash files + tracked files with bash shebang.
    # 1) Extensions
    git ls-files -z -- '*.sh' '*.bash' \
        || true

    # 2) Shebang-based (tracked files only, excluding binary)
    # We avoid scanning the whole repo; only tracked files.
    # Detect: #!/usr/bin/env bash OR #!/bin/bash OR #!/usr/bin/bash
    while IFS= read -r -d '' f; do
        if [[ -f "${f}" ]]; then
            if head -n 1 "${f}" | grep -Eq '^#!.*\bbash\b'; then
                printf '%s\0' "${f}"
            fi
        fi
    done < <(git ls-files -z)
}

run_shfmt() {
    local repo_root="$1"
    local tmp_list
    tmp_list="$(mktemp)"

    # Build unique file list (one per line) from NUL-separated stream.
    tr '\0' '\n' < <(select_files "${repo_root}") | awk 'NF' | sort -u > "${tmp_list}"

    if [[ ! -s "${tmp_list}" ]]; then
        rm -f "${tmp_list}"
        die "No matching files found."
    fi

    log "shfmt: formatting $(wc -l < "${tmp_list}" | tr -d ' ') file(s)"
    if [[ "${dry_run}" -eq 1 ]]; then
        log "DRY-RUN: would run: shfmt ${DEFAULT_SHFMT_FLAGS} <files...>"
        rm -f "${tmp_list}"
        return 0
    fi

    # Use xargs for long arg lists.
    xargs -n 50 shfmt ${DEFAULT_SHFMT_FLAGS} < "${tmp_list}"

    rm -f "${tmp_list}"
}

run_shellcheck() {
    local repo_root="$1"
    local tmp_list
    tmp_list="$(mktemp)"

    tr '\0' '\n' < <(select_files "${repo_root}") | awk 'NF' | sort -u > "${tmp_list}"

    if [[ ! -s "${tmp_list}" ]]; then
        rm -f "${tmp_list}"
        die "No matching files found."
    fi

    log "shellcheck: checking $(wc -l < "${tmp_list}" | tr -d ' ') file(s)"
    # shellcheck does not support NUL list directly; use xargs.
    # We want shellcheck to return non-zero if issues exist.
    local rc=0
    # shellcheck disable=SC2086
    xargs -n 50 shellcheck ${DEFAULT_SHELLCHECK_FLAGS} < "${tmp_list}" || rc=$?

    rm -f "${tmp_list}"
    return "${rc}"
}

maybe_checkout_branch() {
    local repo_root="$1"

    if [[ "${create_branch}" -ne 1 ]]; then
        log "Branching disabled (--no-branch)."
        return 0
    fi

    if [[ -z "${branch}" ]]; then
        branch="$(auto_branch_name)"
    fi

    log "Using branch: ${branch}"
    (cd "${repo_root}" && git checkout -b "${branch}" >/dev/null 2>&1) \
        || (cd "${repo_root}" && git checkout "${branch}" >/dev/null 2>&1) \
        || die "Failed to create/switch to branch: ${branch}"
}

maybe_commit() {
    local repo_root="$1"

    if [[ "${do_commit}" -ne 1 ]]; then
        return 0
    fi

    if [[ "${dry_run}" -eq 1 ]]; then
        log "DRY-RUN: would commit formatting changes."
        return 0
    fi

    cd "${repo_root}"

    if git diff --quiet; then
        log "No changes to commit."
        return 0
    fi

    git add -A
    git commit -m "chore: apply shfmt formatting" >/dev/null 2>&1 \
        || die "git commit failed"
    log "Committed formatting changes."
}

# -- Parse Parameters ----------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        -r) repo="${2:-}"; shift 2 ;;
        -b) branch="${2:-}"; shift 2 ;;
        --no-branch) create_branch=0; shift ;;
        --commit) do_commit=1; shift ;;
        --dry-run) dry_run=1; shift ;;
        --paths) paths="${2:-}"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1 (use -h for help)" ;;
    esac
done

# -- Main Script Logic ---------------------------------------------------------
[[ -n "${repo}" ]] || die "Missing -r <repo_path>"
need_dir "${repo}"
is_git_repo "${repo}" || die "Not a git repo (missing .git): ${repo}"

need_cmd git
need_cmd shfmt
need_cmd shellcheck

# Strong safety default: require clean tree before formatting.
git_clean_check "${repo}"

maybe_checkout_branch "${repo}"

# Show initial status
if [[ "${dry_run}" -eq 1 ]]; then
    log "DRY-RUN enabled: no files will be modified."
fi

# Run formatting
run_shfmt "${repo}"

# Show changes after shfmt
if [[ "${dry_run}" -ne 1 ]]; then
    (cd "${repo}" && git --no-pager diff --stat) >&2 || true
fi

# Commit formatting if requested
maybe_commit "${repo}"

# Run ShellCheck (returns non-zero if issues found)
if run_shellcheck "${repo}"; then
    log "ShellCheck: OK (no issues)."
    exit 0
fi

log "ShellCheck: issues found. Review output above."
log "Tip: Fix issues iteratively; rerun this operator."
exit 1