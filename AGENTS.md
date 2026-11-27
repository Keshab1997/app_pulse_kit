# AGENTS.md — `app_pulse_kit`

## Package Overview
`app_pulse_kit` is a lightweight, zero-backend-lock-in Flutter package providing:
1. Soft & Force remote updates (SemVer + build number)
2. Emergency Maintenance mode screen
3. Scheduled & version-targeted in-app announcement banners
4. Typed remote feature flags & kill-switches + debug inspector sheet

## Check Policy
| Change | Check |
|---|---|
| Anything | `python3 tool/preflight.py` |
| Single Dart edit | `flutter test test/<name>_test.dart` |
| Public API / shared surface | `flutter analyze --fatal-infos` + `flutter test` |

## Package Guardrails
- Keep dependencies minimal and wide-ranged so every host app can install cleanly without version conflicts.
- Do **not** add `cloud_firestore` or `firebase_core` as hard dependencies — Firestore/Remote Config apps plug in via `CallbackPulseSource`.
- Keep `deprecated_member_use: ignore` in `analysis_options.yaml` until host apps migrate off `package:flutter/material.dart`.
- Never throw unhandled exceptions from `AppPulseController.init()` or `refresh()` — always degrade gracefully to cache or `fallbackConfig`.
