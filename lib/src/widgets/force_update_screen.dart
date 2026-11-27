import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_version.dart';
import '../models/pulse_strings.dart';
import '../models/update_config.dart';
import 'url_helper.dart';

/// Full-screen blocking UI displayed when the installed version is below
/// [UpdateConfig.minSupportedVersion] or [UpdateConfig.minSupportedBuildNumber].
class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({
    super.key,
    required this.config,
    required this.currentVersion,
    this.strings = const PulseStrings.en(),
    this.onOpenUrl,
  });

  final UpdateConfig config;
  final AppVersion currentVersion;
  final PulseStrings strings;
  final PulseUrlHandler? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = config.title ?? strings.forceUpdateTitle;
    final message = config.message ?? strings.forceUpdateMessage;
    final storeUrl = config.resolvedStoreUrl();

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        size: 40,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    if (config.latestVersion != null) ...<Widget>[
                      const SizedBox(height: 16),
                      _VersionComparisonPill(
                        currentLabel:
                            '${strings.currentVersionPrefix} v$currentVersion',
                        latestLabel:
                            '${strings.latestVersionPrefix} v${config.latestVersion}',
                      ),
                    ],
                    if (config.whatsNew.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              strings.whatsNewHeading,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final String item in config.whatsNew)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 16,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(height: 1.4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: storeUrl == null
                            ? null
                            : () {
                                unawaited(
                                  launchPulseUrl(
                                    storeUrl,
                                    onLaunchUrl: onOpenUrl,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.download_rounded),
                        label: Text(strings.updateNowButton),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionComparisonPill extends StatelessWidget {
  const _VersionComparisonPill({
    required this.currentLabel,
    required this.latestLabel,
  });

  final String currentLabel;
  final String latestLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: <Widget>[
          Text(
            currentLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            size: 14,
            color: colors.primary,
          ),
          Text(
            latestLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
