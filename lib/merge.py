"""Layered JSON configuration merger used by bin/cfgmerge."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


class MergeError(Exception):
    """Raised when an input file cannot be merged."""


def load_object(path: str) -> dict[str, Any]:
    try:
        raw = Path(path).read_text(encoding="utf-8")
    except OSError as exc:
        raise MergeError(f"{path}: {exc.strerror or exc}") from exc
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise MergeError(f"{path}: invalid JSON at line {exc.lineno}") from exc
    if not isinstance(data, dict):
        raise MergeError(f"{path}: top-level value must be an object")
    return data


def merge_values(base: Any, overlay: Any, array_mode: str) -> Any:
    if isinstance(base, dict) and isinstance(overlay, dict):
        merged = dict(base)
        for key, value in overlay.items():
            if key in merged:
                merged[key] = merge_values(merged[key], value, array_mode)
            else:
                merged[key] = value
        return merged
    if isinstance(base, list) and isinstance(overlay, list):
        if array_mode == "append":
            return list(base) + list(overlay)
        if array_mode == "unique":
            result: list[Any] = []
            for item in list(base) + list(overlay):
                if item not in result:
                    result.append(item)
            return result
        return list(overlay)
    return overlay


def merge_paths(paths: list[str], array_mode: str) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for path in paths:
        result = merge_values(result, load_object(path), array_mode)
    return result


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="cfgmerge",
        description="Merge layered JSON configuration files from left to right.",
    )
    parser.add_argument("files", nargs="+", metavar="FILE")
    parser.add_argument(
        "--array-mode",
        choices=("replace", "append", "unique"),
        default="replace",
        help="array policy for values present in more than one layer",
    )
    parser.add_argument("--out", metavar="PATH", help="write merged JSON to PATH")
    parser.add_argument("--indent", type=int, default=2, help="indentation width")
    parser.add_argument("--compact", action="store_true", help="emit compact JSON")
    parser.add_argument("--sort-keys", action="store_true", help="sort object keys")
    parser.add_argument("--version", action="version", version="cfgmerge 0.1.0")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if args.indent < 0:
        parser.error("--indent must be >= 0")

    try:
        merged = merge_paths(args.files, args.array_mode)
    except MergeError as exc:
        print(f"cfgmerge: {exc}", file=sys.stderr)
        return 2

    indent = None if args.compact else args.indent
    text = json.dumps(merged, indent=indent, sort_keys=args.sort_keys)

    try:
        if args.out:
            Path(args.out).write_text(text + "\n", encoding="utf-8")
        else:
            print(text)
    except OSError as exc:
        print(f"cfgmerge: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
