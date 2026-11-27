import 'package:flutter/material.dart';

import '../controller/app_pulse_controller.dart';

/// Builder invoked with the current boolean state of a remote feature flag.
typedef PulseFeatureWidgetBuilder = Widget Function(
  BuildContext context,
  bool enabled,
);

/// Reactive widget that rebuilds whenever a remote feature flag changes (via
/// remote refresh or local debug override).
class PulseFeatureBuilder extends StatelessWidget {
  const PulseFeatureBuilder({
    super.key,
    required this.flag,
    required this.builder,
    this.defaultValue = false,
    this.controller,
  });

  /// Convenience constructor that toggles between [enabledChild] and
  /// [disabledChild] (defaults to `SizedBox.shrink()`).
  PulseFeatureBuilder.toggle({
    super.key,
    required this.flag,
    required Widget enabledChild,
    Widget disabledChild = const SizedBox.shrink(),
    this.defaultValue = false,
    this.controller,
  }) : builder = ((BuildContext _, bool enabled) =>
            enabled ? enabledChild : disabledChild);

  final String flag;
  final bool defaultValue;
  final AppPulseController? controller;
  final PulseFeatureWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final resolved =
        controller ?? (AppPulse.isConfigured ? AppPulse.instance : null);
    if (resolved == null) {
      return builder(context, defaultValue);
    }
    return ListenableBuilder(
      listenable: resolved,
      builder: (BuildContext context, Widget? _) {
        final enabled = resolved.isEnabled(flag, defaultValue: defaultValue);
        return builder(context, enabled);
      },
    );
  }
}
