# `app_pulse_kit`

Drop-in Flutter package for **remote app updates (soft & force)**, **maintenance mode**, **scheduled in-app notice banners**, and **feature flags / kill-switches** — with **zero server cost**, offline-first caching, Material 3 Light/Dark UI, and built-in **English & Bengali (বাংলা)** copy.

---

## Why `app_pulse_kit`?

- **Zero backend lock-in**: Host a single JSON file on GitHub Raw / GitHub Pages / Cloudflare for free — or connect Firestore / Firebase Remote Config / Supabase in 3 lines with `CallbackPulseSource`.
- **Offline-first & crash-proof**: Caches the last valid config in `SharedPreferences` with configurable TTL. Never blocks or throws on offline launch.
- **Smart update logic**: Compares both SemVer (`1.2.3`) and Android/iOS build numbers (`versionCode`). Soft updates auto-snooze for 24h on *Later* and automatically re-prompt if an even newer version ships.
- **Scheduled & targeted notices**: Show `info`, `success`, `warning`, or `critical` banners within a date window (`startsAt` / `expiresAt`) and specific app version ranges (`minVersion` / `maxVersion`). Dismissals persist locally.
- **Built-in EN & বাংলা UI**: Pass `PulseStrings.en()` or `PulseStrings.bn()` (or supply your own).
- **QA Inspector included**: Open `PulseDebugSheet.show(context)` in debug builds to inspect live state, force refresh, reset snoozes, or toggle feature flags locally.

---

## Installation

Add directly from GitHub in your app's `pubspec.yaml`:

```yaml
dependencies:
  app_pulse_kit:
    git:
      url: https://github.com/Keshab1997/app_pulse_kit.git
```

---

## Quick Start (3 Steps)

### 1. Host a JSON config file (Zero-cost)

Copy [`config/pulse_config.example.json`](config/pulse_config.example.json) into any repo (or GitHub Gist / Pages):

```json
{
  "schemaVersion": 1,
  "update": {
    "latestVersion": "1.2.0",
    "latestBuildNumber": 12,
    "minSupportedVersion": "1.0.0",
    "androidUrl": "https://play.google.com/store/apps/details?id=com.example.myapp",
    "whatsNew": [
      "Faster offline startup",
      "Bug fixes and polish"
    ]
  },
  "maintenance": {
    "enabled": false,
    "title": "Scheduled Maintenance",
    "message": "We will be right back in a few minutes."
  },
  "notices": [
    {
      "id": "backup-tip-1",
      "title": "New Backup Feature",
      "message": "Save a copy of your data anytime from Settings.",
      "severity": "info",
      "dismissible": true
    }
  ],
  "flags": {
    "enable_ai_scan": true,
    "show_ads": true,
    "free_daily_limit": 5
  }
}
```

### 2. Initialize once in `main()`

```dart
import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppPulse.init(
    configUrl:
        'https://raw.githubusercontent.com/Keshab1997/my-app/main/pulse.json',
  );

  runApp(const MyApp());
}
```

### 3. Drop in the widgets

```dart
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: AppPulseGate(
        // Use PulseStrings.bn() for Bengali apps!
        strings: const PulseStrings.en(),
        child: const HomeScreen(),
      ),
    );
  }
}
```

Inside `HomeScreen`:

```dart
Column(
  children: [
    // Automatically hides when there are no active undismissed notices
    const PulseNoticeBanner(),

    // Reactive remote feature flag / kill-switch
    PulseFeatureBuilder.toggle(
      flag: 'enable_ai_scan',
      enabledChild: const AiScanCard(),
    ),
  ],
)
```

Read typed flags anywhere in Dart:

```dart
final showAds = AppPulse.instance.isEnabled('show_ads', defaultValue: true);
final dailyLimit = AppPulse.instance.getInt('free_daily_limit', defaultValue: 5);
final promo = AppPulse.instance.getString('promo_banner_code');
```

---

## Using Firestore / Firebase Remote Config (Optional)

`app_pulse_kit` has **zero Firebase dependencies** by design, so offline apps stay lean. If your app already uses Firestore, plug it in with `CallbackPulseSource`:

```dart
await AppPulse.init(
  source: CallbackPulseSource(() async {
    final snap = await FirebaseFirestore.instance.doc('config/app_pulse').get();
    return snap.data() ?? <String, dynamic>{};
  }),
);
```

---

## Built-in QA / Debug Inspector

Trigger from a debug menu or long-press on your app version in Settings:

```dart
PulseDebugSheet.show(context);
```

---

## License

MIT © Keshab Sarkar
