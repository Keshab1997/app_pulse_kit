import 'package:flutter/foundation.dart';

import 'app_version.dart';

/// Visual severity of an in-app announcement banner.
enum PulseNoticeSeverity {
  info,
  success,
  warning,
  critical;

  static PulseNoticeSeverity fromString(Object? value) {
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'success':
          return PulseNoticeSeverity.success;
        case 'warning':
        case 'warn':
          return PulseNoticeSeverity.warning;
        case 'critical':
        case 'error':
        case 'danger':
          return PulseNoticeSeverity.critical;
        default:
          return PulseNoticeSeverity.info;
      }
    }
    return PulseNoticeSeverity.info;
  }
}

/// A remote in-app announcement banner with optional schedule and version
/// targeting.
@immutable
class PulseNotice {
  const PulseNotice({
    required this.id,
    required this.title,
    required this.message,
    this.severity = PulseNoticeSeverity.info,
    this.dismissible = true,
    this.actionLabel,
    this.actionUrl,
    this.startsAt,
    this.expiresAt,
    this.minVersion,
    this.maxVersion,
  });

  final String id;
  final String title;
  final String message;
  final PulseNoticeSeverity severity;
  final bool dismissible;
  final String? actionLabel;
  final String? actionUrl;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final String? minVersion;
  final String? maxVersion;

  factory PulseNotice.fromJson(Map<String, dynamic> json) {
    final id = (json['id']?.toString() ?? '').trim();
    final title = (json['title']?.toString() ?? '').trim();
    final message = (json['message']?.toString() ?? '').trim();
    return PulseNotice(
      id: id.isNotEmpty ? id : 'notice_${title.hashCode}',
      title: title,
      message: message,
      severity: PulseNoticeSeverity.fromString(json['severity']),
      dismissible: json['dismissible'] != false,
      actionLabel: _cleanString(json['actionLabel']),
      actionUrl: _cleanString(json['actionUrl']),
      startsAt: _parseDate(json['startsAt']),
      expiresAt: _parseDate(json['expiresAt']),
      minVersion: _cleanString(json['minVersion']),
      maxVersion: _cleanString(json['maxVersion']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'message': message,
      'severity': severity.name,
      'dismissible': dismissible,
      if (actionLabel != null) 'actionLabel': actionLabel,
      if (actionUrl != null) 'actionUrl': actionUrl,
      if (startsAt != null) 'startsAt': startsAt!.toUtc().toIso8601String(),
      if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
      if (minVersion != null) 'minVersion': minVersion,
      if (maxVersion != null) 'maxVersion': maxVersion,
    };
  }

  /// Returns whether this notice should be displayed at [now] for [appVersion].
  bool isActiveAt(DateTime now, {AppVersion? appVersion}) {
    if (title.isEmpty && message.isEmpty) return false;
    final utcNow = now.toUtc();
    if (startsAt != null && utcNow.isBefore(startsAt!.toUtc())) {
      return false;
    }
    if (expiresAt != null && utcNow.isAfter(expiresAt!.toUtc())) {
      return false;
    }
    if (appVersion != null) {
      final minV = AppVersion.tryParse(minVersion);
      if (minV != null && appVersion.compareTo(minV) < 0) return false;
      final maxV = AppVersion.tryParse(maxVersion);
      if (maxV != null && appVersion.compareTo(maxV) > 0) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PulseNotice &&
            id == other.id &&
            title == other.title &&
            message == other.message &&
            severity == other.severity &&
            dismissible == other.dismissible &&
            actionLabel == other.actionLabel &&
            actionUrl == other.actionUrl &&
            startsAt == other.startsAt &&
            expiresAt == other.expiresAt &&
            minVersion == other.minVersion &&
            maxVersion == other.maxVersion;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        message,
        severity,
        dismissible,
        actionLabel,
        actionUrl,
        startsAt,
        expiresAt,
        minVersion,
        maxVersion,
      );
}

String? _cleanString(Object? value) {
  if (value is String) {
    final t = value.trim();
    return t.isEmpty ? null : t;
  }
  return null;
}

DateTime? _parseDate(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}
