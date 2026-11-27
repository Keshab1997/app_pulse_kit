import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('app_pulse_kit widgets', () {
    testWidgets('AppPulseGate shows MaintenanceScreen with Bangla strings',
        (WidgetTester tester) async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            maintenance: MaintenanceConfig(enabled: true),
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: AppPulseGate(
            controller: ctrl,
            strings: const PulseStrings.bn(),
            child: const Scaffold(body: Text('HOME')),
          ),
        ),
      );

      expect(find.text('রক্ষণাবেক্ষণ চলছে'), findsOneWidget);
      expect(find.text('HOME'), findsNothing);
      ctrl.dispose();
    });

    testWidgets('AppPulseGate shows ForceUpdateScreen and invokes store URL',
        (WidgetTester tester) async {
      String? launchedUrl;
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            update: UpdateConfig(
              minSupportedVersion: '2.0.0',
              latestVersion: '2.1.0',
              storeUrl: 'https://play.google.com/store/apps/details?id=demo',
              whatsNew: <String>['Major security fix'],
            ),
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: AppPulseGate(
            controller: ctrl,
            onOpenUrl: (String url) async => launchedUrl = url,
            child: const Scaffold(body: Text('HOME')),
          ),
        ),
      );

      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('Major security fix'), findsOneWidget);
      expect(find.text('HOME'), findsNothing);

      await tester.tap(find.text('Update now'));
      await tester.pump();
      expect(
        launchedUrl,
        'https://play.google.com/store/apps/details?id=demo',
      );
      ctrl.dispose();
    });

    testWidgets('AppPulseGate auto-opens SoftUpdateDialog and snoozes on Later',
        (WidgetTester tester) async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            update: UpdateConfig(
              latestVersion: '1.5.0',
              storeUrl: 'https://example.com/app',
            ),
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: AppPulseGate(
            controller: ctrl,
            child: const Scaffold(body: Text('HOME')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('Update available'), findsOneWidget);

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(find.text('Update available'), findsNothing);
      expect(ctrl.shouldShowSoftUpdate, isFalse);
      ctrl.dispose();
    });

    testWidgets('PulseNoticeBanner displays notice and dismisses it',
        (WidgetTester tester) async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            notices: <PulseNotice>[
              PulseNotice(
                id: 'n1',
                title: 'New Quiz Live',
                message: 'Play daily Bangla trivia!',
                severity: PulseNoticeSeverity.success,
              ),
            ],
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PulseNoticeBanner(controller: ctrl),
          ),
        ),
      );

      expect(find.text('New Quiz Live'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('New Quiz Live'), findsNothing);
      ctrl.dispose();
    });

    testWidgets('PulseFeatureBuilder reacts to debug override changes',
        (WidgetTester tester) async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            flags: <String, dynamic>{'ai_scan': false},
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.0.0',
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PulseFeatureBuilder.toggle(
              controller: ctrl,
              flag: 'ai_scan',
              enabledChild: const Text('AI ON'),
              disabledChild: const Text('AI OFF'),
            ),
          ),
        ),
      );

      expect(find.text('AI OFF'), findsOneWidget);
      ctrl.setDebugOverride('ai_scan', true);
      await tester.pump();
      expect(find.text('AI ON'), findsOneWidget);
      ctrl.dispose();
    });

    testWidgets('PulseDebugSheet inspects state and toggles boolean flags',
        (WidgetTester tester) async {
      final ctrl = AppPulseController(
        source: MemoryPulseSource(
          const PulseConfig(
            flags: <String, dynamic>{'beta_banner': false},
          ),
        ),
        storage: InMemoryPulseStorage(),
        appVersion: '1.2.3',
        buildNumber: 12,
      );
      await ctrl.init();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PulseDebugSheet(controller: ctrl),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AppPulse Inspector'), findsOneWidget);
      expect(find.text('beta_banner'), findsOneWidget);
      expect(ctrl.isEnabled('beta_banner'), isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(ctrl.isEnabled('beta_banner'), isTrue);
      ctrl.dispose();
    });
  });
}
