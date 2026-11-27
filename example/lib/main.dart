import 'dart:async';

import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter/material.dart';

/// Interactive playground demonstrating all `app_pulse_kit` states:
/// normal home + notice banner + feature flags, soft update dialog, force
/// update screen, maintenance screen, EN/BN language switch, and inspector sheet.
void main() {
  runApp(const AppPulseExampleApp());
}

class AppPulseExampleApp extends StatefulWidget {
  const AppPulseExampleApp({super.key});

  @override
  State<AppPulseExampleApp> createState() => _AppPulseExampleAppState();
}

class _AppPulseExampleAppState extends State<AppPulseExampleApp> {
  late final MemoryPulseSource _source;
  late final AppPulseController _controller;
  bool _bangla = false;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _source = MemoryPulseSource(_normalConfig());
    _controller = AppPulseController(
      source: _source,
      storage: InMemoryPulseStorage(),
      appVersion: '1.0.0',
      buildNumber: 10,
    );
    unawaited(_controller.init());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  PulseConfig _normalConfig() => const PulseConfig(
        notices: <PulseNotice>[
          PulseNotice(
            id: 'demo-notice-1',
            title: 'Festival Backup Reminder',
            message: 'Export a local copy of your khata anytime from Settings.',
            severity: PulseNoticeSeverity.info,
            actionLabel: 'View Guide',
            actionUrl: 'https://github.com/Keshab1997/app_pulse_kit',
          ),
        ],
        flags: <String, dynamic>{
          'enable_ai_scan': true,
          'show_ads': false,
          'free_daily_limit': 5,
        },
      );

  Future<void> _applyScenario(PulseConfig config) async {
    _source.config = config;
    await _controller.resetLocalState();
    await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final strings = _bangla ? const PulseStrings.bn() : const PulseStrings.en();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: AppPulseGate(
        controller: _controller,
        strings: strings,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('app_pulse_kit Demo'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Toggle EN / বাংলা',
                onPressed: () => setState(() => _bangla = !_bangla),
                icon: Text(
                  _bangla ? 'BN' : 'EN',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Toggle Theme',
                onPressed: () => setState(() => _dark = !_dark),
                icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode),
              ),
              IconButton(
                tooltip: 'Open Inspector',
                onPressed: () {
                  unawaited(
                    PulseDebugSheet.show(context, controller: _controller),
                  );
                },
                icon: const Icon(Icons.monitor_heart_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: <Widget>[
              PulseNoticeBanner(controller: _controller, strings: strings),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Feature Flags (Live)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    PulseFeatureBuilder(
                      controller: _controller,
                      flag: 'enable_ai_scan',
                      builder: (BuildContext _, bool enabled) => ListTile(
                        tileColor:
                            Theme.of(context).colorScheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: Icon(
                          enabled ? Icons.auto_awesome : Icons.block_rounded,
                        ),
                        title: const Text('enable_ai_scan'),
                        trailing: Chip(label: Text(enabled ? 'ON' : 'OFF')),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Test Scenarios',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: () => unawaited(_applyScenario(_normalConfig())),
                      child: const Text('1. Normal + Notice Banner'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => unawaited(
                        _applyScenario(
                          const PulseConfig(
                            update: UpdateConfig(
                              latestVersion: '1.3.0',
                              storeUrl: 'https://play.google.com',
                              whatsNew: <String>[
                                'Faster offline startup',
                                'New Bangla UI strings',
                              ],
                            ),
                          ),
                        ),
                      ),
                      child: const Text('2. Trigger Soft Update Dialog'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => unawaited(
                        _applyScenario(
                          const PulseConfig(
                            update: UpdateConfig(
                              minSupportedVersion: '2.0.0',
                              latestVersion: '2.1.0',
                              storeUrl: 'https://play.google.com',
                              whatsNew: <String>[
                                'Required security & sync upgrade',
                              ],
                            ),
                          ),
                        ),
                      ),
                      child: const Text('3. Trigger Force Update Screen'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => unawaited(
                        _applyScenario(
                          PulseConfig(
                            maintenance: MaintenanceConfig(
                              enabled: true,
                              estimatedEndAt:
                                  DateTime.now().add(const Duration(hours: 1)),
                              supportUrl: 'https://github.com/Keshab1997',
                            ),
                          ),
                        ),
                      ),
                      child: const Text('4. Trigger Maintenance Screen'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
