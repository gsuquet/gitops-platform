# shellcheck shell=bash

if [ -t 2 ] && [ -z "${NO_COLOR:-}" ]; then
  _red=$'\033[0;31m' _green=$'\033[0;32m' _reset=$'\033[0m'
else
  _red='' _green='' _reset=''
fi

log_info() { printf '%s[INFO]%s %s\n' "$_green" "$_reset" "$*" >&2; }
log_error() { printf '%s[ERROR]%s %s\n' "$_red" "$_reset" "$*" >&2; }

fail() {
  log_error "$*"
  exit 1
}

require() {
  local cmd
  for cmd in "$@"; do
    command -v "$cmd" > /dev/null 2>&1 || fail "$cmd is not installed. Run 'mise install' (versions are pinned in .mise/config.toml)."
  done
}

is_a_component_folder() {
  [[ "$1" =~ ^clusters/[^/]+/[^/]+$ ]]
}

is_a_component_file() {
  [[ "$1" =~ ^clusters/[^/]+/[^/]+/. && ! "$1" =~ [[:cntrl:]] ]]
}

path_from_the_caller_directory() {
  case "$1" in
    /*) printf '%s\n' "$1" ;;
    *) printf '%s\n' "${MISE_ORIGINAL_CWD:-$PWD}/$1" ;;
  esac
}
