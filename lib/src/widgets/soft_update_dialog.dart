import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_version.dart';
import '../models/pulse_strings.dart';
import '../models/update_config.dart';
import 'url_helper.dart';

/// Material 3 dialog prompting the user about an optional (soft) app update.
class SoftUpdateDialog extends StatelessWidget {
  const SoftUpdateDialog({
    super.key,
    required this.config,
    required this.currentVersion,
    this.strings = const PulseStrings.en(),
    this.onLater,
    this.onUpdate,
    this.onOpenUrl,
  });

  final UpdateConfig config;
  final AppVersion currentVersion;
  final PulseStrings strings;
  final VoidCallback? onLater;
  final VoidCallback? onUpdate;
  final PulseUrlHandler? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = config.title ?? strings.softUpdateTitle;
    final message = config.message ?? strings.softUpdateMessage;
    final storeUrl = config.resolvedStoreUrl();

    return AlertDialog(
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.rocket_launch_rounded,
          color: colors.onPrimaryContainer,
        ),
      ),
      title: Text(
        title,
        textAlign: TextAlign.center,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (config.latestVersion != null) ...<Widget>[
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'v$currentVersion -> v${config.latestVersion}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
              if (config.whatsNew.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  strings.whatsNewHeading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final String item in config.whatsNew)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: <Widget>[
        TextButton(
          onPressed: () {
            onLater?.call();
            Navigator.of(context).pop(false);
          },
          child: Text(strings.laterButton),
        ),
        FilledButton(
          onPressed: () {
            onUpdate?.call();
            if (storeUrl != null) {
              unawaited(launchPulseUrl(storeUrl, onLaunchUrl: onOpenUrl));
            }
            Navigator.of(context).pop(true);
          },
          child: Text(strings.updateNowButton),
        ),
      ],
    );
  }
}

/// Shows [SoftUpdateDialog] and returns `true` if the user tapped Update,
/// `false` if tapped Later, or `null` if dismissed externally.
Future<bool?> showSoftUpdateDialog(
  BuildContext context, {
  required UpdateConfig config,
  required AppVersion currentVersion,
  PulseStrings strings = const PulseStrings.en(),
  VoidCallback? onLater,
  VoidCallback? onUpdate,
  PulseUrlHandler? onOpenUrl,
}) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return SoftUpdateDialog(
        config: config,
        currentVersion: currentVersion,
        strings: strings,
        onLater: onLater,
        onUpdate: onUpdate,
        onOpenUrl: onOpenUrl,
      );
    },
  );
}
