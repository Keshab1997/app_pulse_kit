import 'dart:async';

import 'package:flutter/material.dart';

import '../controller/app_pulse_controller.dart';
import '../models/pulse_notice.dart';
import '../models/pulse_strings.dart';
import '../pulse_status_tokens.dart';
import 'url_helper.dart';

/// Custom builder for rendering a [PulseNotice].
typedef PulseNoticeBuilder = Widget Function(
  BuildContext context,
  PulseNotice notice,
  VoidCallback onDismiss,
);

/// Drop-in announcement banner that listens to [AppPulseController] and renders
/// the highest-priority active undismissed [PulseNotice].
///
/// Renders `SizedBox.shrink()` when there are no active notices.
class PulseNoticeBanner extends StatelessWidget {
  const PulseNoticeBanner({
    super.key,
    this.controller,
    this.strings = const PulseStrings.en(),
    this.margin = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.onOpenUrl,
    this.builder,
  });

  /// Controller to observe. Defaults to [AppPulse.instance] when omitted.
  final AppPulseController? controller;
  final PulseStrings strings;
  final EdgeInsetsGeometry margin;
  final PulseUrlHandler? onOpenUrl;
  final PulseNoticeBuilder? builder;

  @override
  Widget build(BuildContext context) {
    final resolved =
        controller ?? (AppPulse.isConfigured ? AppPulse.instance : null);
    if (resolved == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: resolved,
      builder: (BuildContext context, Widget? _) {
        final notice = resolved.primaryNotice;
        if (notice == null) return const SizedBox.shrink();

        void dismiss() {
          unawaited(resolved.dismissNotice(notice.id));
        }

        if (builder != null) {
          return builder!(context, notice, dismiss);
        }

        return Padding(
          padding: margin,
          child: _DefaultNoticeCard(
            notice: notice,
            strings: strings,
            onDismiss: notice.dismissible ? dismiss : null,
            onOpenUrl: onOpenUrl,
          ),
        );
      },
    );
  }
}

class _DefaultNoticeCard extends StatelessWidget {
  const _DefaultNoticeCard({
    required this.notice,
    required this.strings,
    required this.onDismiss,
    required this.onOpenUrl,
  });

  final PulseNotice notice;
  final PulseStrings strings;
  final VoidCallback? onDismiss;
  final PulseUrlHandler? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _NoticePalette.forSeverity(theme.colorScheme, notice.severity);

    return Material(
      color: style.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: style.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(style.icon, color: style.accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (notice.title.isNotEmpty)
                    Text(
                      notice.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: style.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (notice.message.isNotEmpty) ...<Widget>[
                    if (notice.title.isNotEmpty) const SizedBox(height: 2),
                    Text(
                      notice.message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: style.foreground.withValues(alpha: 0.88),
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (notice.actionLabel != null &&
                      notice.actionUrl != null) ...<Widget>[
                    const SizedBox(height: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: style.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        unawaited(
                          launchPulseUrl(
                            notice.actionUrl,
                            onLaunchUrl: onOpenUrl,
                          ),
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            notice.actionLabel!,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.open_in_new_rounded, size: 14),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: strings.dismissTooltip,
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: style.foreground.withValues(alpha: 0.72),
                ),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticePalette {
  const _NoticePalette({
    required this.background,
    required this.border,
    required this.foreground,
    required this.accent,
    required this.icon,
  });

  final Color background;
  final Color border;
  final Color foreground;
  final Color accent;
  final IconData icon;

  static _NoticePalette forSeverity(
    ColorScheme colors,
    PulseNoticeSeverity severity,
  ) {
    final isDark = colors.brightness == Brightness.dark;
    switch (severity) {
      case PulseNoticeSeverity.info:
        return _NoticePalette(
          background: colors.primaryContainer.withValues(alpha: isDark ? 0.45 : 0.7),
          border: colors.primary.withValues(alpha: 0.35),
          foreground: colors.onPrimaryContainer,
          accent: colors.primary,
          icon: Icons.campaign_rounded,
        );
      case PulseNoticeSeverity.success:
        final green = PulseStatusTokens.success(colors.brightness);
        return _NoticePalette(
          background: green.withValues(alpha: isDark ? 0.16 : 0.11),
          border: green.withValues(alpha: 0.35),
          foreground: colors.onSurface,
          accent: green,
          icon: Icons.check_circle_rounded,
        );
      case PulseNoticeSeverity.warning:
        final amber = PulseStatusTokens.warning(colors.brightness);
        return _NoticePalette(
          background: amber.withValues(alpha: isDark ? 0.18 : 0.12),
          border: amber.withValues(alpha: 0.4),
          foreground: colors.onSurface,
          accent: amber,
          icon: Icons.warning_amber_rounded,
        );
      case PulseNoticeSeverity.critical:
        return _NoticePalette(
          background: colors.errorContainer.withValues(alpha: isDark ? 0.55 : 0.85),
          border: colors.error.withValues(alpha: 0.45),
          foreground: colors.onErrorContainer,
          accent: colors.error,
          icon: Icons.error_rounded,
        );
    }
  }
}
