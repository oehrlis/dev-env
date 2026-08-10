#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# DevEnv - Repository Operator
# ------------------------------------------------------------------------------
# Name.......: repo-new-bash-script.sh
# Author.....: Stefan Oehrli (oes) stefan.oehrli@oradba.ch
# Editor.....: Stefan Oehrli
# Date.......: 2026.02.09
# Revision...: 0.1.0
# Purpose....: Create a new Bash script in a target repo from header template.
# Notes......: Fills placeholders and appends a minimal script skeleton.
# Reference..: -
# License....: Apache License Version 2.0, January 2004 as shown
#              at http://www.apache.org/licenses/
# ------------------------------------------------------------------------------

set -euo pipefail

# -- Default Values ------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEVENV_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

TEMPLATE_HEADER="${DEVENV_ROOT}/templates/bash/header.sh"

DEFAULT_NOTES="-"
DEFAULT_REVISION="0.0.0"
VERSION_FILE_NAME="VERSION"

# -- Functions -----------------------------------------------------------------
usage() {
    cat <<'EOF'
Usage:
  repo-new-bash-script.sh -r <repo_path> -p <relative_script_path> -u <purpose>
                          [-n <notes>] [-v <revision>] [--force]

Options:
  -r  Target git repository path (must contain .git)
  -p  Relative path to new script inside repo (e.g. scripts/foo.sh)
  -u  Purpose text (required)
  -n  Notes text (optional; default: "-")
  -v  Revision (optional; default: read from <repo>/VERSION or "0.0.0")
  --force  Overwrite if file exists

Examples:
  repo-new-bash-script.sh -r ~/code/oradba -p bin/new_tool.sh \
    -u "Manage listener status" -n "Initial version" -v 0.19.10

EOF
}

log() { printf '%s\n' "$*" >&2; }

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

need_file() {
    local f="$1"
    [[ -f "${f}" ]] || die "File not found: ${f}"
}

need_dir() {
    local d="$1"
    [[ -d "${d}" ]] || die "Directory not found: ${d}"
}

is_git_repo() {
    [[ -d "$1/.git" ]]
}

today_yyyymmdd_dots() {
    date +%Y.%m.%d
}

get_repo_revision() {
    local repo_root="$1"
    local vfile="${repo_root%/}/${VERSION_FILE_NAME}"
    local v

    if [[ -f "${vfile}" ]]; then
        v="$(tr -d ' \t\r\n' < "${vfile}")"
        [[ -n "${v}" ]] && { printf '%s\n' "${v}"; return 0; }
    fi

    printf '%s\n' "${DEFAULT_REVISION}"
}

# Safe placeholder replacement (macOS/BSD sed compatible; no sed -i).
render_template() {
    local in_file="$1"
    local out_file="$2"
    local script_name="$3"
    local purpose="$4"
    local notes="$5"
    local date_str="$6"
    local revision="$7"

    local tmp
    tmp="$(mktemp)"

    # Escape replacement strings for sed.
    # We escape: backslash, ampersand, and delimiter '|'
    local esc_script_name esc_purpose esc_notes esc_date esc_revision
    esc_script_name="$(printf '%s' "${script_name}" | sed 's/[\\&|]/\\&/g')"
    esc_purpose="$(printf '%s' "${purpose}" | sed 's/[\\&|]/\\&/g')"
    esc_notes="$(printf '%s' "${notes}" | sed 's/[\\&|]/\\&/g')"
    esc_date="$(printf '%s' "${date_str}" | sed 's/[\\&|]/\\&/g')"
    esc_revision="$(printf '%s' "${revision}" | sed 's/[\\&|]/\\&/g')"

    sed \
        -e "s|__SCRIPT_NAME__|${esc_script_name}|g" \
        -e "s|__PURPOSE__|${esc_purpose}|g" \
        -e "s|__NOTES__|${esc_notes}|g" \
        -e "s|__DATE__|${esc_date}|g" \
        -e "s|__REVISION__|${esc_revision}|g" \
        "${in_file}" > "${tmp}"

    cat "${tmp}" > "${out_file}"
    rm -f "${tmp}"
}

append_skeleton() {
    local out_file="$1"

    cat >> "${out_file}" <<'EOF'

# -- Default Values ------------------------------------------------------------
VERBOSE=0

# -- Functions -----------------------------------------------------------------
usage() {
    cat <<'USAGE'
Usage:
  SCRIPT [options]

Options:
  -v            Verbose output
  -h            Show help
USAGE
}

log_debug() {
    [[ "${VERBOSE}" -eq 1 ]] && printf 'DEBUG: %s\n' "$*" >&2
}

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

# -- Parse Parameters ----------------------------------------------------------
while getopts ":vh" opt; do
    case "${opt}" in
        v) VERBOSE=1 ;;
        h) usage; exit 0 ;;
        *) usage; exit 2 ;;
    esac
done
shift $((OPTIND - 1))

# -- Main Script Logic ---------------------------------------------------------
log_debug "Starting"
# TODO: implement
log_debug "Done"

EOF
}

# -- Parse Parameters ----------------------------------------------------------
repo=""
relpath=""
purpose=""
notes="${DEFAULT_NOTES}"
revision="${DEFAULT_REVISION}"
force=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        -r) repo="${2:-}"; shift 2 ;;
        -p) relpath="${2:-}"; shift 2 ;;
        -u) purpose="${2:-}"; shift 2 ;;
        -n) notes="${2:-}"; shift 2 ;;
        -v) revision="${2:-}"; shift 2 ;;
        --force) force=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1 (use -h for help)" ;;
    esac
done

# -- Main Script Logic ---------------------------------------------------------
[[ -n "${repo}" ]] || die "Missing -r <repo_path>"
[[ -n "${relpath}" ]] || die "Missing -p <relative_script_path>"
[[ -n "${purpose}" ]] || die "Missing -u <purpose>"

need_dir "${repo}"
is_git_repo "${repo}" || die "Not a git repo (missing .git): ${repo}"

need_file "${TEMPLATE_HEADER}"

# If revision was not explicitly provided, try to read it from <repo>/VERSION.
if [[ "${revision}" == "${DEFAULT_REVISION}" ]]; then
    revision="$(get_repo_revision "${repo}")"
fi

log "Using revision: ${revision}"

# Normalize relpath (no leading slash)
relpath="${relpath#/}"

out="${repo%/}/${relpath}"
out_dir="$(dirname "${out}")"
need_dir "${repo}"
mkdir -p "${out_dir}"

if [[ -f "${out}" && "${force}" -ne 1 ]]; then
    die "File exists: ${out} (use --force to overwrite)"
fi

script_name="$(basename "${out}")"
date_str="$(today_yyyymmdd_dots)"

log "Creating: ${out}"
render_template "${TEMPLATE_HEADER}" "${out}" "${script_name}" \
    "${purpose}" "${notes}" "${date_str}" "${revision}"

append_skeleton "${out}"

chmod +x "${out}"

log "Done."
log "Next:"
log "  shellcheck \"${out}\""
log "  shfmt -w -i 4 -ci -bn \"${out}\""

# -- End of file ---------------------------------------------------------------