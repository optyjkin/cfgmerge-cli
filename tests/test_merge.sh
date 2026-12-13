#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

fail() {
  printf 'not ok: %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  local file=$1
  local needle=$2
  grep -Fq -- "$needle" "$file" || fail "expected '$needle' in $file"
}

cat >"$tmp_dir/base.json" <<'JSON'
{
  "archive": {
    "retain_days": 30,
    "paths": ["/var/log/app"]
  },
  "format": "json"
}
JSON

cat >"$tmp_dir/overlay.json" <<'JSON'
{
  "archive": {
    "retain_days": 90,
    "paths": ["/var/log/worker"]
  },
  "format": "jsonl"
}
JSON

"$repo_root/bin/cfgmerge" "$tmp_dir/base.json" "$tmp_dir/overlay.json" >"$tmp_dir/replace.json"
assert_contains "$tmp_dir/replace.json" '"retain_days": 90'
assert_contains "$tmp_dir/replace.json" '"/var/log/worker"'
if grep -Fq '"/var/log/app"' "$tmp_dir/replace.json"; then
  fail "replace mode kept the base array"
fi

"$repo_root/bin/cfgmerge" --array-mode append "$tmp_dir/base.json" "$tmp_dir/overlay.json" >"$tmp_dir/append.json"
assert_contains "$tmp_dir/append.json" '"/var/log/app"'
assert_contains "$tmp_dir/append.json" '"/var/log/worker"'

"$repo_root/bin/cfgmerge" --array-mode unique --out "$tmp_dir/unique.json" "$tmp_dir/base.json" "$tmp_dir/overlay.json"
assert_contains "$tmp_dir/unique.json" '"/var/log/app"'

cat >"$tmp_dir/dupes.json" <<'JSON'
{"archive":{"paths":["/var/log/app","/var/log/app"]}}
JSON
"$repo_root/bin/cfgmerge" --array-mode unique "$tmp_dir/base.json" "$tmp_dir/dupes.json" >"$tmp_dir/unique2.json"
if [ "$(grep -c '"/var/log/app"' "$tmp_dir/unique2.json")" -ne 1 ]; then
  fail "unique mode should drop duplicate array entries"
fi

cat >"$tmp_dir/broken.json" <<'JSON'
{"archive": [}
JSON
if "$repo_root/bin/cfgmerge" "$tmp_dir/broken.json" >/dev/null 2>"$tmp_dir/error.txt"; then
  fail "invalid JSON should exit non-zero"
fi
assert_contains "$tmp_dir/error.txt" 'invalid JSON'

printf 'ok: cfgmerge tests passed\n'
