# cfgmerge-cli

`cfgmerge` composes layered JSON configuration files. Later files override earlier files; nested objects merge recursively, and arrays use a selected policy. A thin bash entrypoint delegates parsing to a Python standard-library fallback.

## Quick start

```sh
bin/cfgmerge examples/base.json examples/overlay.json
```

Write to a file:

```sh
bin/cfgmerge --out merged.json examples/base.json examples/overlay.json
```

## Flags

| Flag | Default | Description |
| --- | --- | --- |
| `--array-mode MODE` | `replace` | Array policy: `replace`, `append`, or `unique`. |
| `--out PATH` | stdout | Write merged JSON to `PATH`. |
| `--indent N` | `2` | Indentation width for output. |
| `--compact` | off | Emit compact JSON; overrides `--indent`. |
| `--sort-keys` | off | Sort object keys in the emitted document. |
| `-h`, `--help` | - | Show usage and exit. |
| `--version` | - | Print version and exit. |

`CFGMERGE_PYTHON` selects the interpreter; default `python3`.

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Merge completed. |
| `2` | Usage error, unreadable file, invalid JSON, or non-object document. |
| `3` | `python3` is not available. |

## Sample input

`examples/base.json`:

```json
{"archive":{"retain_days":30,"paths":["/var/log/app"]},"format":"json"}
```

`examples/overlay.json`:

```json
{"archive":{"retain_days":90,"paths":["/var/log/worker"]},"format":"jsonl"}
```

Default merge (`--array-mode replace`):

```json
{"archive":{"retain_days":90,"paths":["/var/log/worker"]},"format":"jsonl"}
```

With `--array-mode append`:

```json
{"archive":{"retain_days":90,"paths":["/var/log/app","/var/log/worker"]},"format":"jsonl"}
```

## Tests

```sh
bash tests/test_merge.sh
```

The harness covers nested overrides, array modes, output writes, and invalid-input exit codes.
