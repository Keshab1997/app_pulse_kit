import 'package:flutter/foundation.dart';

/// User-facing strings used by the built-in `app_pulse_kit` UI components.
///
/// Includes ready-made [PulseStrings.en] (English) and [PulseStrings.bn]
/// (Bengali / বাংলা) presets, or construct your own for any language.
@immutable
class PulseStrings {
  const PulseStrings({
    required this.softUpdateTitle,
    required this.softUpdateMessage,
    required this.forceUpdateTitle,
    required this.forceUpdateMessage,
    required this.whatsNewHeading,
    required this.updateNowButton,
    required this.laterButton,
    required this.maintenanceTitle,
    required this.maintenanceMessage,
    required this.retryButton,
    required this.checkingLabel,
    required this.supportButton,
    required this.estimatedBackPrefix,
    required this.currentVersionPrefix,
    required this.latestVersionPrefix,
    required this.dismissTooltip,
  });

  final String softUpdateTitle;
  final String softUpdateMessage;
  final String forceUpdateTitle;
  final String forceUpdateMessage;
  final String whatsNewHeading;
  final String updateNowButton;
  final String laterButton;
  final String maintenanceTitle;
  final String maintenanceMessage;
  final String retryButton;
  final String checkingLabel;
  final String supportButton;
  final String estimatedBackPrefix;
  final String currentVersionPrefix;
  final String latestVersionPrefix;
  final String dismissTooltip;

  /// Default English copy.
  const PulseStrings.en()
      : softUpdateTitle = 'Update available',
        softUpdateMessage =
            'A newer version of this app is ready with improvements and fixes.',
        forceUpdateTitle = 'Update required',
        forceUpdateMessage =
            'This version is no longer supported. Please update to continue using the app.',
        whatsNewHeading = "What's new",
        updateNowButton = 'Update now',
        laterButton = 'Later',
        maintenanceTitle = 'Under maintenance',
        maintenanceMessage =
            'We are making quick improvements behind the scenes. Please check back shortly.',
        retryButton = 'Check again',
        checkingLabel = 'Checking...',
        supportButton = 'Contact support',
        estimatedBackPrefix = 'Estimated back:',
        currentVersionPrefix = 'Current',
        latestVersionPrefix = 'Latest',
        dismissTooltip = 'Dismiss';

  /// Built-in Bengali (বাংলা) copy for Indian / Bangladeshi apps.
  const PulseStrings.bn()
      : softUpdateTitle = 'নতুন আপডেট এসেছে',
        softUpdateMessage =
            'অ্যাপটির নতুন ভার্সন এখন উপলব্ধ। আরও ভালো অভিজ্ঞতার জন্য আপডেট করুন।',
        forceUpdateTitle = 'আপডেট করা জরুরি',
        forceUpdateMessage =
            'এই ভার্সনটি আর সাপোর্ট করে না। অ্যাপটি ব্যবহার চালিয়ে যেতে দয়া করে আপডেট করুন।',
        whatsNewHeading = 'নতুন কী থাকছে',
        updateNowButton = 'এখনই আপডেট করুন',
        laterButton = 'পরে করব',
        maintenanceTitle = 'রক্ষণাবেক্ষণ চলছে',
        maintenanceMessage =
            'আমরা অ্যাপটি আরও উন্নত করছি। অনুগ্রহ করে কিছুক্ষণ পর আবার চেষ্টা করুন।',
        retryButton = 'আবার দেখুন',
        checkingLabel = 'চেক করা হচ্ছে...',
        supportButton = 'সাহায্য নিন',
        estimatedBackPrefix = 'সম্ভাব্য সময়:',
        currentVersionPrefix = 'বর্তমান',
        latestVersionPrefix = 'নতুন',
        dismissTooltip = 'বন্ধ করুন';
}
