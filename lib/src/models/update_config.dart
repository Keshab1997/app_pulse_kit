import 'package:flutter/foundation.dart';

import 'app_version.dart';

/// Result of comparing the installed app version against [UpdateConfig].
enum UpdateStatus {
  /// App is up to date (or no remote version requirements are configured).
  none,

  /// A newer version is available, but the user may continue using the app.
  softUpdate,

  /// Installed version is below the minimum supported version; user must update.
  forceUpdate,
}

/// Remote version policy and release metadata.
@immutable
class UpdateConfig {
  const UpdateConfig({
    this.latestVersion,
    this.latestBuildNumber,
    this.minSupportedVersion,
    this.minSupportedBuildNumber,
    this.storeUrl,
    this.androidUrl,
    this.iosUrl,
    this.title,
    this.message,
    this.whatsNew = const <String>[],
  });

  final String? latestVersion;
  final int? latestBuildNumber;
  final String? minSupportedVersion;
  final int? minSupportedBuildNumber;
  final String? storeUrl;
  final String? androidUrl;
  final String? iosUrl;
  final String? title;
  final String? message;
  final List<String> whatsNew;

  static const UpdateConfig empty = UpdateConfig();

  factory UpdateConfig.fromJson(Map<String, dynamic> json) {
    final rawWhatsNew = json['whatsNew'];
    final whatsNew = rawWhatsNew is List
        ? rawWhatsNew
            .map((Object? item) => item?.toString().trim() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return UpdateConfig(
      latestVersion: _asString(json['latestVersion']),
      latestBuildNumber: _asInt(json['latestBuildNumber']),
      minSupportedVersion: _asString(json['minSupportedVersion']),
      minSupportedBuildNumber: _asInt(json['minSupportedBuildNumber']),
      storeUrl: _asString(json['storeUrl']),
      androidUrl: _asString(json['androidUrl']),
      iosUrl: _asString(json['iosUrl']),
      title: _asString(json['title']),
      message: _asString(json['message']),
      whatsNew: whatsNew,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (latestVersion != null) 'latestVersion': latestVersion,
      if (latestBuildNumber != null) 'latestBuildNumber': latestBuildNumber,
      if (minSupportedVersion != null)
        'minSupportedVersion': minSupportedVersion,
      if (minSupportedBuildNumber != null)
        'minSupportedBuildNumber': minSupportedBuildNumber,
      if (storeUrl != null) 'storeUrl': storeUrl,
      if (androidUrl != null) 'androidUrl': androidUrl,
      if (iosUrl != null) 'iosUrl': iosUrl,
      if (title != null) 'title': title,
      if (message != null) 'message': message,
      if (whatsNew.isNotEmpty) 'whatsNew': whatsNew,
    };
  }

  /// Resolves the best store URL for [platform] (defaults to [defaultTargetPlatform]).
  String? resolvedStoreUrl({TargetPlatform? platform}) {
    final target = platform ?? defaultTargetPlatform;
    switch (target) {
      case TargetPlatform.android:
        return androidUrl ?? storeUrl;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return iosUrl ?? storeUrl;
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        return storeUrl ?? androidUrl ?? iosUrl;
    }
  }

  /// Evaluates whether [currentVersion] requires a force update, soft update,
  /// or no update.
  UpdateStatus evaluate(
    AppVersion currentVersion, {
    int? currentBuildNumber,
  }) {
    final effectiveBuild = currentBuildNumber ?? currentVersion.buildNumber;

    // 1. Force update checks (highest priority).
    final minVer = AppVersion.tryParse(minSupportedVersion);
    if (minVer != null && currentVersion.compareTo(minVer) < 0) {
      return UpdateStatus.forceUpdate;
    }
    if (minSupportedBuildNumber != null &&
        effectiveBuild != null &&
        effectiveBuild < minSupportedBuildNumber!) {
      return UpdateStatus.forceUpdate;
    }

    // 2. Soft update checks.
    final latestVer = AppVersion.tryParse(latestVersion);
    if (latestVer != null) {
      final cmp = currentVersion.compareTo(latestVer);
      if (cmp < 0) {
        return UpdateStatus.softUpdate;
      }
      if (cmp == 0 &&
          latestBuildNumber != null &&
          effectiveBuild != null &&
          effectiveBuild < latestBuildNumber!) {
        return UpdateStatus.softUpdate;
      }
    } else if (latestBuildNumber != null &&
        effectiveBuild != null &&
        effectiveBuild < latestBuildNumber!) {
      return UpdateStatus.softUpdate;
    }

    return UpdateStatus.none;
  }

  /// Identifier representing the currently advertised latest release, used to
  /// automatically expire snoozes when an even newer version is published.
  String get releaseKey {
    final v = latestVersion ?? '';
    final b = latestBuildNumber?.toString() ?? '';
    return '$v+$b';
  }

  UpdateConfig copyWith({
    String? latestVersion,
    int? latestBuildNumber,
    String? minSupportedVersion,
    int? minSupportedBuildNumber,
    String? storeUrl,
    String? androidUrl,
    String? iosUrl,
    String? title,
    String? message,
    List<String>? whatsNew,
  }) {
    return UpdateConfig(
      latestVersion: latestVersion ?? this.latestVersion,
      latestBuildNumber: latestBuildNumber ?? this.latestBuildNumber,
      minSupportedVersion: minSupportedVersion ?? this.minSupportedVersion,
      minSupportedBuildNumber:
          minSupportedBuildNumber ?? this.minSupportedBuildNumber,
      storeUrl: storeUrl ?? this.storeUrl,
      androidUrl: androidUrl ?? this.androidUrl,
      iosUrl: iosUrl ?? this.iosUrl,
      title: title ?? this.title,
      message: message ?? this.message,
      whatsNew: whatsNew ?? this.whatsNew,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UpdateConfig &&
            latestVersion == other.latestVersion &&
            latestBuildNumber == other.latestBuildNumber &&
            minSupportedVersion == other.minSupportedVersion &&
            minSupportedBuildNumber == other.minSupportedBuildNumber &&
            storeUrl == other.storeUrl &&
            androidUrl == other.androidUrl &&
            iosUrl == other.iosUrl &&
            title == other.title &&
            message == other.message &&
            listEquals(whatsNew, other.whatsNew);
  }

  @override
  int get hashCode => Object.hash(
        latestVersion,
        latestBuildNumber,
        minSupportedVersion,
        minSupportedBuildNumber,
        storeUrl,
        androidUrl,
        iosUrl,
        title,
        message,
        Object.hashAll(whatsNew),
      );
}

String? _asString(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}
