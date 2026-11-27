# Changelog

## 0.1.0 - 2026-11-27

Initial release of `app_pulse_kit`:

- **Remote Updates**: SemVer + build number comparison for both soft updates (with snooze cooldown) and blocking force updates, plus release notes and platform-aware store URLs.
- **Maintenance Mode**: Blocking maintenance screen with optional ETA, support link, and live retry button.
- **Scheduled In-App Notices**: Dismissible announcement banners with severity styling (`info`, `success`, `warning`, `critical`), active date windows (`startsAt` / `expiresAt`), app-version targeting, and persistent dismissal state.
- **Feature Flags & Kill-Switches**: Typed getters (`isEnabled`, `getString`, `getInt`, `getDouble`, `getJson`), reactive `PulseFeatureBuilder`, and local debug overrides.
- **Zero-Cost Sources**: Built-in `HttpJsonPulseSource` (works with GitHub raw/Pages or any HTTPS JSON), `CallbackPulseSource` (plug Firestore/Remote Config in 3 lines), and `MemoryPulseSource`.
- **Offline-First Cache**: `SharedPrefsPulseStorage` with configurable TTL and graceful offline fallback.
- **Built-in Localization & Inspector**: Ready-made English (`PulseStrings.en()`) and Bengali (`PulseStrings.bn()`) UI copy, Material 3 Light/Dark support, and `PulseDebugSheet`.
