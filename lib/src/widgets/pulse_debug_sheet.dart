import 'dart:async';

import 'package:flutter/material.dart';

import '../controller/app_pulse_controller.dart';

/// Developer / QA inspector bottom sheet for inspecting live `app_pulse_kit`
/// state, forcing a refresh, resetting local snoozes/dismissals, and toggling
/// boolean feature flags locally without modifying remote JSON.
class PulseDebugSheet extends StatelessWidget {
  const PulseDebugSheet({
    super.key,
    this.controller,
  });

  final AppPulseController? controller;

  /// Opens [PulseDebugSheet] as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    AppPulseController? controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext _) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (BuildContext _, ScrollController scrollController) {
          return _PulseDebugSheetBody(
            controller: controller,
            scrollController: scrollController,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _PulseDebugSheetBody(
      controller: controller,
      scrollController: ScrollController(),
    );
  }
}

class _PulseDebugSheetBody extends StatelessWidget {
  const _PulseDebugSheetBody({
    required this.controller,
    required this.scrollController,
  });

  final AppPulseController? controller;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final resolved =
        controller ?? (AppPulse.isConfigured ? AppPulse.instance : null);
    if (resolved == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('AppPulseController is not initialized.'),
        ),
      );
    }

    return ListenableBuilder(
      listenable: resolved,
      builder: (BuildContext context, Widget? _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final flags = resolved.config.flags;

        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.monitor_heart_rounded, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AppPulse Inspector',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh now',
                  onPressed: resolved.isLoading
                      ? null
                      : () {
                          unawaited(resolved.refresh());
                        },
                  icon: resolved.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoCard(
              children: <Widget>[
                _KeyValueRow(
                  label: 'Installed version',
                  value:
                      'v${resolved.currentVersion} (build ${resolved.currentBuildNumber ?? '-'})',
                ),
                _KeyValueRow(
                  label: 'Update status',
                  value: resolved.updateStatus.name,
                ),
                _KeyValueRow(
                  label: 'Maintenance',
                  value: resolved.isUnderMaintenance ? 'ENABLED' : 'off',
                ),
                _KeyValueRow(
                  label: 'Source state',
                  value: resolved.fromCache ? 'cached' : 'live',
                ),
                _KeyValueRow(
                  label: 'Active notices',
                  value: '${resolved.activeNotices.length}',
                ),
                if (resolved.lastError != null)
                  _KeyValueRow(
                    label: 'Last error',
                    value: resolved.lastError.toString(),
                    isError: true,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Feature Flags (${flags.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (flags.isEmpty)
              Text(
                'No remote flags defined.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              )
            else
              for (final MapEntry<String, dynamic> entry in flags.entries)
                _FlagTile(
                  flagKey: entry.key,
                  remoteValue: entry.value,
                  controller: resolved,
                ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.tonalIcon(
                  onPressed: () {
                    unawaited(resolved.refresh());
                  },
                  icon: const Icon(Icons.cloud_download_rounded, size: 18),
                  label: const Text('Force refresh'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    unawaited(resolved.resetLocalState());
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset cache & snooze'),
                ),
                if (resolved.debugOverrides.isNotEmpty)
                  TextButton(
                    onPressed: resolved.clearDebugOverrides,
                    child: const Text('Clear overrides'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _FlagTile extends StatelessWidget {
  const _FlagTile({
    required this.flagKey,
    required this.remoteValue,
    required this.controller,
  });

  final String flagKey;
  final Object? remoteValue;
  final AppPulseController controller;

  @override
  Widget build(BuildContext context) {
    final isOverridden = controller.debugOverrides.containsKey(flagKey);
    final effective = controller.rawFlag(flagKey);
    if (remoteValue is bool || effective is bool) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(flagKey),
        subtitle: Text(
          isOverridden ? 'Local override (remote: $remoteValue)' : 'Remote',
        ),
        value: controller.isEnabled(flagKey),
        onChanged: (bool next) {
          controller.setDebugOverride(flagKey, next);
        },
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(flagKey),
      subtitle: Text('$effective'),
      trailing: isOverridden ? const Chip(label: Text('override')) : null,
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: children,
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.isError = false,
  });

  final String label;
  final String value;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: isError ? colors.error : colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
