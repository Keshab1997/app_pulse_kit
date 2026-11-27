import 'package:flutter/foundation.dart';

/// Remote maintenance mode state.
@immutable
class MaintenanceConfig {
  const MaintenanceConfig({
    this.enabled = false,
    this.title,
    this.message,
    this.estimatedEndAt,
    this.supportUrl,
    this.allowRetry = true,
  });

  final bool enabled;
  final String? title;
  final String? message;
  final DateTime? estimatedEndAt;
  final String? supportUrl;
  final bool allowRetry;

  static const MaintenanceConfig disabled = MaintenanceConfig();

  factory MaintenanceConfig.fromJson(Map<String, dynamic> json) {
    return MaintenanceConfig(
      enabled: json['enabled'] == true,
      title: _cleanString(json['title']),
      message: _cleanString(json['message']),
      estimatedEndAt: _parseDate(json['estimatedEndAt']),
      supportUrl: _cleanString(json['supportUrl']),
      allowRetry: json['allowRetry'] != false,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'enabled': enabled,
      if (title != null) 'title': title,
      if (message != null) 'message': message,
      if (estimatedEndAt != null)
        'estimatedEndAt': estimatedEndAt!.toUtc().toIso8601String(),
      if (supportUrl != null) 'supportUrl': supportUrl,
      'allowRetry': allowRetry,
    };
  }

  MaintenanceConfig copyWith({
    bool? enabled,
    String? title,
    String? message,
    DateTime? estimatedEndAt,
    String? supportUrl,
    bool? allowRetry,
  }) {
    return MaintenanceConfig(
      enabled: enabled ?? this.enabled,
      title: title ?? this.title,
      message: message ?? this.message,
      estimatedEndAt: estimatedEndAt ?? this.estimatedEndAt,
      supportUrl: supportUrl ?? this.supportUrl,
      allowRetry: allowRetry ?? this.allowRetry,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MaintenanceConfig &&
            enabled == other.enabled &&
            title == other.title &&
            message == other.message &&
            estimatedEndAt == other.estimatedEndAt &&
            supportUrl == other.supportUrl &&
            allowRetry == other.allowRetry;
  }

  @override
  int get hashCode =>
      Object.hash(enabled, title, message, estimatedEndAt, supportUrl, allowRetry);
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
