# shellcheck shell=bash
# Shared shell helpers for the cfgmerge entrypoint.

cfgmerge_die() {
  printf 'cfgmerge: %s\n' "$*" >&2
  exit 2
}

cfgmerge_usage() {
  cat <<'EOF'
Usage: cfgmerge [options] FILE [FILE ...]

Merge layered JSON configuration files from left to right.

Options:
  --array-mode MODE   replace (default), append, or unique
  --out PATH          write merged JSON to PATH instead of stdout
  --indent N          indentation width (default: 2)
  --compact           emit compact JSON
  --sort-keys         sort object keys
  -h, --help          show this help
  --version           print version

Environment:
  CFGMERGE_PYTHON     Python interpreter (default: python3)
EOF
}

cfgmerge_root() {
  local entry_dir
  entry_dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd)
  (CDPATH= cd -- "$entry_dir/.." && pwd)
}

cfgmerge_entrypoint() {
  local root python_bin
  if [ "$#" -eq 0 ]; then
    cfgmerge_usage >&2
    exit 2
  fi

  case "$1" in
    -h|--help)
      cfgmerge_usage
      exit 0
      ;;
    --version)
      printf 'cfgmerge 0.1.0\n'
      exit 0
      ;;
  esac

  root=$(cfgmerge_root "$0") || cfgmerge_die "cannot resolve install root"
  python_bin=${CFGMERGE_PYTHON:-python3}
  command -v "$python_bin" >/dev/null 2>&1 || cfgmerge_die "python3 is required for JSON parsing"
  exec "$python_bin" "$root/lib/merge.py" "$@"
}
