import 'dart:async';

import 'package:flutter/material.dart';

import '../controller/app_pulse_controller.dart';
import '../models/maintenance_config.dart';
import '../models/pulse_strings.dart';
import '../models/update_config.dart';
import 'force_update_screen.dart';
import 'maintenance_screen.dart';
import 'soft_update_dialog.dart';
import 'url_helper.dart';

/// Custom builder for the blocking maintenance UI.
typedef PulseMaintenanceBuilder = Widget Function(
  BuildContext context,
  MaintenanceConfig config,
  VoidCallback onRetry,
);

/// Custom builder for the blocking force-update UI.
typedef PulseForceUpdateBuilder = Widget Function(
  BuildContext context,
  UpdateConfig config,
);

/// Drop-in wrapper widget that automatically enforces:
/// 1. Maintenance mode screen (highest priority)
/// 2. Blocking force-update screen
/// 3. Optional soft-update dialog (shown once per session, respecting snooze cooldown)
///
/// Place it inside your `MaterialApp` around your home screen:
/// ```dart
/// MaterialApp(
///   home: AppPulseGate(
///     child: HomeScreen(),
///   ),
/// )
/// ```
class AppPulseGate extends StatefulWidget {
  const AppPulseGate({
    super.key,
    required this.child,
    this.controller,
    this.strings = const PulseStrings.en(),
    this.showSoftUpdateAutomatically = true,
    this.onOpenUrl,
    this.maintenanceBuilder,
    this.forceUpdateBuilder,
  });

  final Widget child;

  /// Controller to observe. Defaults to [AppPulse.instance] when omitted.
  final AppPulseController? controller;

  /// Localization strings (use [PulseStrings.bn] for Bengali UI).
  final PulseStrings strings;

  /// Whether to automatically open [SoftUpdateDialog] when a soft update is
  /// available and not currently snoozed.
  final bool showSoftUpdateAutomatically;

  /// Optional custom URL launcher callback.
  final PulseUrlHandler? onOpenUrl;

  /// Optional custom maintenance screen builder.
  final PulseMaintenanceBuilder? maintenanceBuilder;

  /// Optional custom force-update screen builder.
  final PulseForceUpdateBuilder? forceUpdateBuilder;

  @override
  State<AppPulseGate> createState() => _AppPulseGateState();
}

class _AppPulseGateState extends State<AppPulseGate> {
  String? _promptedReleaseKey;
  bool _dialogOpen = false;

  AppPulseController? get _controller =>
      widget.controller ?? (AppPulse.isConfigured ? AppPulse.instance : null);

  @override
  void initState() {
    super.initState();
    _controller?.addListener(_handleControllerUpdate);
    _scheduleSoftUpdateCheck();
  }

  @override
  void didUpdateWidget(covariant AppPulseGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCtrl = oldWidget.controller ??
        (AppPulse.isConfigured ? AppPulse.instance : null);
    final newCtrl = _controller;
    if (oldCtrl != newCtrl) {
      oldCtrl?.removeListener(_handleControllerUpdate);
      newCtrl?.addListener(_handleControllerUpdate);
      _promptedReleaseKey = null;
      _scheduleSoftUpdateCheck();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_handleControllerUpdate);
    super.dispose();
  }

  void _handleControllerUpdate() {
    _scheduleSoftUpdateCheck();
  }

  void _scheduleSoftUpdateCheck() {
    if (!widget.showSoftUpdateAutomatically) return;
    final ctrl = _controller;
    if (ctrl == null || !ctrl.shouldShowSoftUpdate) return;
    final key = ctrl.updateConfig.releaseKey;
    if (_dialogOpen || _promptedReleaseKey == key) return;

    _promptedReleaseKey = key;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      final latest = _controller;
      if (latest == null || !latest.shouldShowSoftUpdate || _dialogOpen) return;
      unawaited(_openSoftUpdateDialog(latest));
    });
  }

  Future<void> _openSoftUpdateDialog(AppPulseController ctrl) async {
    _dialogOpen = true;
    try {
      final result = await showSoftUpdateDialog(
        context,
        config: ctrl.updateConfig,
        currentVersion: ctrl.currentVersion,
        strings: widget.strings,
        onOpenUrl: widget.onOpenUrl,
      );
      // Snooze if the user tapped Later (false) or dismissed the dialog (null).
      if (result != true) {
        await ctrl.snoozeSoftUpdate();
      }
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (ctrl == null) return widget.child;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (BuildContext context, Widget? _) {
        // Priority 1: Maintenance mode.
        if (ctrl.isUnderMaintenance) {
          void retry() {
            unawaited(ctrl.refresh());
          }

          if (widget.maintenanceBuilder != null) {
            return widget.maintenanceBuilder!(context, ctrl.maintenance, retry);
          }
          return MaintenanceScreen(
            config: ctrl.maintenance,
            strings: widget.strings,
            isRetrying: ctrl.isLoading,
            onRetry: retry,
            onOpenUrl: widget.onOpenUrl,
          );
        }

        // Priority 2: Blocking force update.
        if (ctrl.updateStatus == UpdateStatus.forceUpdate) {
          if (widget.forceUpdateBuilder != null) {
            return widget.forceUpdateBuilder!(context, ctrl.updateConfig);
          }
          return ForceUpdateScreen(
            config: ctrl.updateConfig,
            currentVersion: ctrl.currentVersion,
            strings: widget.strings,
            onOpenUrl: widget.onOpenUrl,
          );
        }

        // Priority 3: Normal app UI (soft update dialog handled asynchronously).
        return widget.child;
      },
    );
  }
}
