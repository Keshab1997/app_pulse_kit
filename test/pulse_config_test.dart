import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PulseConfig & UpdateConfig', () {
    test('round-trips full JSON cleanly', () {
      final json = <String, dynamic>{
        'schemaVersion': 1,
        'update': <String, dynamic>{
          'latestVersion': '2.1.0',
          'latestBuildNumber': 21,
          'minSupportedVersion': '1.5.0',
          'minSupportedBuildNumber': 15,
          'androidUrl': 'https://play.google.com/store/apps/details?id=a.b',
          'iosUrl': 'https://apps.apple.com/app/id123',
          'title': 'Update ready',
          'message': 'Faster & cleaner',
          'whatsNew': <String>['Faster startup', 'Bangla support'],
        },
        'maintenance': <String, dynamic>{
          'enabled': true,
          'title': 'Maintenance',
          'message': 'Back in 10m',
          'estimatedEndAt': '2026-11-27T18:00:00Z',
          'supportUrl': 'https://example.com/help',
          'allowRetry': true,
        },
        'notices': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'n1',
            'title': 'Hello',
            'message': 'World',
            'severity': 'warning',
            'dismissible': true,
            'actionLabel': 'Open',
            'actionUrl': 'https://example.com',
            'minVersion': '1.0.0',
          },
        ],
        'flags': <String, dynamic>{
          'enable_ai': true,
          'daily_limit': 10,
        },
      };

      final parsed = PulseConfig.fromJson(json);
      final encoded = parsed.toJson();
      final reparsed = PulseConfig.fromJson(encoded);

      expect(reparsed, equals(parsed));
      expect(parsed.update.whatsNew, <String>['Faster startup', 'Bangla support']);
      expect(parsed.maintenance.enabled, isTrue);
      expect(parsed.notices.single.severity, PulseNoticeSeverity.warning);
      expect(parsed.flags['daily_limit'], 10);
    });

    test('UpdateConfig.evaluate distinguishes force, soft, and none', () {
      const cfg = UpdateConfig(
        minSupportedVersion: '1.2.0',
        minSupportedBuildNumber: 12,
        latestVersion: '1.5.0',
        latestBuildNumber: 15,
      );

      expect(
        cfg.evaluate(AppVersion.parse('1.1.9'), currentBuildNumber: 13),
        UpdateStatus.forceUpdate,
      );
      expect(
        cfg.evaluate(AppVersion.parse('1.2.0'), currentBuildNumber: 11),
        UpdateStatus.forceUpdate,
      );
      expect(
        cfg.evaluate(AppVersion.parse('1.4.0'), currentBuildNumber: 14),
        UpdateStatus.softUpdate,
      );
      expect(
        cfg.evaluate(AppVersion.parse('1.5.0'), currentBuildNumber: 14),
        UpdateStatus.softUpdate,
      );
      expect(
        cfg.evaluate(AppVersion.parse('1.5.0'), currentBuildNumber: 15),
        UpdateStatus.none,
      );
      expect(
        cfg.evaluate(AppVersion.parse('2.0.0'), currentBuildNumber: 20),
        UpdateStatus.none,
      );
    });

    test('UpdateConfig.resolvedStoreUrl picks platform-specific URL', () {
      const cfg = UpdateConfig(
        storeUrl: 'https://generic.example.com',
        androidUrl: 'https://play.google.com/app',
        iosUrl: 'https://apps.apple.com/app',
      );
      expect(
        cfg.resolvedStoreUrl(platform: TargetPlatform.android),
        'https://play.google.com/app',
      );
      expect(
        cfg.resolvedStoreUrl(platform: TargetPlatform.iOS),
        'https://apps.apple.com/app',
      );
      expect(
        cfg.resolvedStoreUrl(platform: TargetPlatform.linux),
        'https://generic.example.com',
      );
    });

    test('PulseNotice.isActiveAt filters by time window and app version', () {
      final notice = PulseNotice(
        id: 'promo',
        title: 'Promo',
        message: 'Limited offer',
        startsAt: DateTime.utc(2026, 11, 1),
        expiresAt: DateTime.utc(2026, 11, 30),
        minVersion: '1.2.0',
        maxVersion: '1.9.0',
      );

      final inside = DateTime.utc(2026, 11, 15);
      final before = DateTime.utc(2026, 10, 31);
      final after = DateTime.utc(2026, 12, 1);

      expect(
        notice.isActiveAt(inside, appVersion: AppVersion.parse('1.5.0')),
        isTrue,
      );
      expect(
        notice.isActiveAt(before, appVersion: AppVersion.parse('1.5.0')),
        isFalse,
      );
      expect(
        notice.isActiveAt(after, appVersion: AppVersion.parse('1.5.0')),
        isFalse,
      );
      expect(
        notice.isActiveAt(inside, appVersion: AppVersion.parse('1.0.0')),
        isFalse,
      );
      expect(
        notice.isActiveAt(inside, appVersion: AppVersion.parse('2.0.0')),
        isFalse,
      );
    });
  });
}
