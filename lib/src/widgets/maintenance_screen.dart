import 'dart:async';

import 'package:flutter/material.dart';

import '../models/maintenance_config.dart';
import '../models/pulse_strings.dart';
import 'url_helper.dart';

/// Full-screen blocking UI displayed when [MaintenanceConfig.enabled] is true.
class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({
    super.key,
    required this.config,
    this.strings = const PulseStrings.en(),
    this.isRetrying = false,
    this.onRetry,
    this.onOpenUrl,
  });

  final MaintenanceConfig config;
  final PulseStrings strings;
  final bool isRetrying;
  final VoidCallback? onRetry;
  final PulseUrlHandler? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = config.title ?? strings.maintenanceTitle;
    final message = config.message ?? strings.maintenanceMessage;
    final eta = config.estimatedEndAt;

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
                        Icons.handyman_rounded,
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
                    if (eta != null) ...<Widget>[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.schedule_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${strings.estimatedBackPrefix} ${_formatLocalEta(eta)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    if (config.allowRetry && onRetry != null)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: isRetrying ? null : onRetry,
                          icon: isRetrying
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.onPrimary,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded),
                          label: Text(
                            isRetrying
                                ? strings.checkingLabel
                                : strings.retryButton,
                          ),
                        ),
                      ),
                    if (config.supportUrl != null) ...<Widget>[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          unawaited(
                            launchPulseUrl(
                              config.supportUrl,
                              onLaunchUrl: onOpenUrl,
                            ),
                          );
                        },
                        icon: const Icon(Icons.support_agent_rounded, size: 18),
                        label: Text(strings.supportButton),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatLocalEta(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$dd/$mo $hh:$mm';
  }
}
