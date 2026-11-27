import 'dart:convert';

import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AppPulseController', () {
    test('loads remote config, caches it, and honors cache TTL', () async {
      var now = DateTime.utc(2026, 11, 27, 10, 0);
      var fetchCount = 0;

      final source = CallbackPulseSource(() async {
        fetchCount++;
        return <String, dynamic>{
          'flags': <String, dynamic>{
            'enable_ai': true,
            'limit': 7,
            'rate': 1.5,
            'label': 'Pro',
          },
        };
      });

      final storage = InMemoryPulseStorage();
      final ctrl1 = AppPulseController(
        source: source,
        storage: storage,
        cacheTtl: const Duration(minutes: 15),
        appVersion: '1.0.0',
        buildNumber: 1,
        clock: () => now,
      );

      await ctrl1.init();
      expect(fetchCount, 1);
      expect(ctrl1.fromCache, isFalse);
      expect(ctrl1.isEnabled('enable_ai'), isTrue);
      expect(ctrl1.getInt('limit'), 7);
      expect(ctrl1.getDouble('rate'), 1.5);
      expect(ctrl1.getString('label'), 'Pro');
      ctrl1.dispose();

      // Within TTL: second controller uses cache without hitting network.
      now = now.add(const Duration(minutes: 5));
      final ctrl2 = AppPulseController(
        source: source,
        storage: storage,
        cacheTtl: const Duration(minutes: 15),
        appVersion: '1.0.0',
        buildNumber: 1,
        clock: () => now,
      );
      await ctrl2.init();
      expect(fetchCount, 1);
      expect(ctrl2.fromCache, isTrue);
      expect(ctrl2.isEnabled('enable_ai'), isTrue);
      ctrl2.dispose();

      // Past TTL: fetches fresh config again.
      now = now.add(const Duration(minutes: 20));
      final ctrl3 = AppPulseController(
        source: source,
        storage: storage,
        cacheTtl: const Duration(minutes: 15),
        appVersion: '1.0.0',
        buildNumber: 1,
        clock: () => now,
      );
      await ctrl3.init();
      expect(fetchCount, 2);
      expect(ctrl3.fromCache, isFalse);
      ctrl3.dispose();
    });

    test('falls back gracefully to fallbackConfig when network fails',
        () async {
      final source = MemoryPulseSource(
        PulseConfig.empty,
        error: const PulseSourceException('Offline'),
      );
      const fallback = PulseConfig(
        flags: <String, dynamic>{'offline_mode': true},
      );
      final ctrl = AppPulseController(
        source: source,
        storage: InMemoryPulseStorage(),
        fallbackConfig: fallback,
        appVersion: '1.0.0',
      );

      await ctrl.init();
      expect(ctrl.isInitialized, isTrue);
      expect(ctrl.lastError, isA<PulseSourceException>());
      expect(ctrl.isEnabled('offline_mode'), isTrue);
      ctrl.dispose();
    });

    test('soft update snooze respects cooldown and resets on newer version',
        () async {
      var now = DateTime.utc(2026, 11, 27, 10, 0);
      final source = MemoryPulseSource(
        const PulseConfig(
          update: UpdateConfig(latestVersion: '1.2.0'),
        ),
      );
      final ctrl = AppPulseController(
        source: source,
        storage: InMemoryPulseStorage(),
        softUpdateCooldown: const Duration(hours: 24),
        appVersion: '1.0.0',
        clock: () => now,
      );

      await ctrl.init();
      expect(ctrl.updateStatus, UpdateStatus.softUpdate);
      expect(ctrl.shouldShowSoftUpdate, isTrue);

      await ctrl.snoozeSoftUpdate();
      expect(ctrl.shouldShowSoftUpdate, isFalse);

      // 12h later -> still snoozed.
      now = now.add(const Duration(hours: 12));
      expect(ctrl.shouldShowSoftUpdate, isFalse);

      // 25h later -> cooldown expired.
      now = now.add(const Duration(hours: 13));
      expect(ctrl.shouldShowSoftUpdate, isTrue);

      // Snooze again, then remote ships 1.3.0 -> immediately re-prompts.
      await ctrl.snoozeSoftUpdate();
      expect(ctrl.shouldShowSoftUpdate, isFalse);
      source.config = const PulseConfig(
        update: UpdateConfig(latestVersion: '1.3.0'),
      );
      await ctrl.refresh();
      expect(ctrl.shouldShowSoftUpdate, isTrue);
      ctrl.dispose();
    });

    test('sorts notices by severity and persists dismissals', () async {
      final source = MemoryPulseSource(
        const PulseConfig(
          notices: <PulseNotice>[
            PulseNotice(
              id: 'info-1',
              title: 'Tip',
              message: 'Low priority',
              severity: PulseNoticeSeverity.info,
            ),
            PulseNotice(
              id: 'crit-1',
              title: 'Alert',
              message: 'High priority',
              severity: PulseNoticeSeverity.critical,
            ),
          ],
        ),
      );

      final ctrl = AppPulseController(
        source: source,
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      expect(ctrl.primaryNotice?.id, 'crit-1');
      await ctrl.dismissNotice('crit-1');
      expect(ctrl.primaryNotice?.id, 'info-1');
      await ctrl.dismissNotice('info-1');
      expect(ctrl.primaryNotice, isNull);

      await ctrl.resetLocalState();
      expect(ctrl.primaryNotice?.id, 'crit-1');
      ctrl.dispose();
    });

    test('debug overrides take precedence over remote flags', () async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            flags: <String, dynamic>{'beta_ui': false},
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();
      expect(ctrl.isEnabled('beta_ui'), isFalse);

      ctrl.setDebugOverride('beta_ui', true);
      expect(ctrl.isEnabled('beta_ui'), isTrue);

      ctrl.clearDebugOverrides();
      expect(ctrl.isEnabled('beta_ui'), isFalse);
      ctrl.dispose();
    });

    test('HttpJsonPulseSource fetches and parses remote JSON', () async {
      final mockClient = MockClient((http.Request request) async {
        expect(request.url.host, 'example.com');
        expect(request.url.queryParameters.containsKey('_ts'), isTrue);
        return http.Response(
          jsonEncode(<String, dynamic>{
            'update': <String, dynamic>{'latestVersion': '2.0.0'},
            'flags': <String, dynamic>{'dark_pro': true},
          }),
          200,
        );
      });

      final source = HttpJsonPulseSource(
        'https://example.com/pulse.json',
        client: mockClient,
      );
      final config = await source.fetch();
      expect(config.update.latestVersion, '2.0.0');
      expect(config.flags['dark_pro'], isTrue);
    });
  });
}
