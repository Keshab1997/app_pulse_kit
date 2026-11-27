import 'package:url_launcher/url_launcher.dart';

/// Optional custom URL opener callback (e.g. for testing or custom in-app routing).
typedef PulseUrlHandler = Future<void> Function(String url);

/// Launches [url] externally via `url_launcher`, failing silently if invalid.
Future<bool> launchPulseUrl(
  String? url, {
  PulseUrlHandler? onLaunchUrl,
}) async {
  if (url == null || url.trim().isEmpty) return false;
  final trimmed = url.trim();
  if (onLaunchUrl != null) {
    await onLaunchUrl(trimmed);
    return true;
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
