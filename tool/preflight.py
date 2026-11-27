#!/usr/bin/env python3
"""Fast (~1s) preflight checks for app_pulse_kit."""
from __future__ import annotations

import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

FORBIDDEN_SUFFIXES = (".jks", ".keystore")
FORBIDDEN_NAMES = {"key.properties", "google-services.json", ".env"}


def main() -> int:
    errors: list[str] = []

    # 1. Required files
    for rel in (
        "pubspec.yaml",
        "analysis_options.yaml",
        "lib/app_pulse_kit.dart",
        "config/pulse_config.example.json",
        "README.md",
        "LICENSE",
    ):
        if not (ROOT / rel).is_file():
            errors.append(f"Missing required file: {rel}")

    # 2. Validate example JSON config
    example_json = ROOT / "config/pulse_config.example.json"
    if example_json.is_file():
        try:
            data = json.loads(example_json.read_text(encoding="utf-8"))
            if not isinstance(data, dict):
                errors.append("config/pulse_config.example.json must be a JSON object")
            for key in ("schemaVersion", "update", "maintenance", "notices", "flags"):
                if key not in data:
                    errors.append(f"Example JSON missing key: {key}")
        except Exception as exc:
            errors.append(f"Invalid JSON in config/pulse_config.example.json: {exc}")

    # 3. Secret guard
    for path in ROOT.rglob("*"):
        if ".git" in path.parts or ".dart_tool" in path.parts:
            continue
        if path.is_file():
            if path.name in FORBIDDEN_NAMES or path.suffix in FORBIDDEN_SUFFIXES:
                errors.append(f"Forbidden secret file found: {path.relative_to(ROOT)}")

    if errors:
        for err in errors:
            print(f"[FAIL] {err}", file=sys.stderr)
        return 1

    print("[OK] app_pulse_kit preflight passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
