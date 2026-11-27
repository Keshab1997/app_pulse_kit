import 'package:flutter/foundation.dart';

/// Parsed semantic version with optional pre-release tag and numeric build
/// number (e.g., `1.2.3`, `1.2.3+45`, `2.0.0-beta.1+10`).
@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease,
    this.buildNumber,
  });

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;
  final int? buildNumber;

  /// Parses a version string like `1.2.3`, `v1.2.3`, `1.2`, or `1.2.3+42`.
  ///
  /// Returns `null` if [raw] cannot be parsed as a valid numeric version.
  static AppVersion? tryParse(String? raw, {int? buildNumberOverride}) {
    if (raw == null) return null;
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('v') || trimmed.startsWith('V')) {
      trimmed = trimmed.substring(1);
    }

    int? parsedBuild = buildNumberOverride;
    final plusIndex = trimmed.indexOf('+');
    if (plusIndex != -1) {
      final buildPart = trimmed.substring(plusIndex + 1).trim();
      trimmed = trimmed.substring(0, plusIndex);
      if (parsedBuild == null && buildPart.isNotEmpty) {
        parsedBuild = int.tryParse(buildPart);
      }
    }

    String? pre;
    final dashIndex = trimmed.indexOf('-');
    if (dashIndex != -1) {
      final prePart = trimmed.substring(dashIndex + 1).trim();
      trimmed = trimmed.substring(0, dashIndex);
      if (prePart.isNotEmpty) {
        pre = prePart;
      }
    }

    final parts = trimmed.split('.');
    if (parts.isEmpty || parts.length > 3) return null;

    final major = int.tryParse(parts[0]);
    final minor = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    final patch = parts.length > 2 ? int.tryParse(parts[2]) : 0;

    if (major == null || minor == null || patch == null) return null;
    if (major < 0 || minor < 0 || patch < 0) return null;

    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      preRelease: pre,
      buildNumber: parsedBuild,
    );
  }

  /// Parses [raw] or throws a [FormatException].
  factory AppVersion.parse(String raw, {int? buildNumberOverride}) {
    final parsed = tryParse(raw, buildNumberOverride: buildNumberOverride);
    if (parsed == null) {
      throw FormatException('Invalid AppVersion string: "$raw"');
    }
    return parsed;
  }

  /// Compares version precedence according to SemVer (major -> minor -> patch ->
  /// pre-release). Build numbers are deliberately ignored by SemVer precedence
  /// and checked explicitly via [compareWithBuild].
  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    // A normal release has higher precedence than a pre-release (1.0.0 > 1.0.0-beta).
    final aPre = preRelease;
    final bPre = other.preRelease;
    if (aPre == null && bPre == null) return 0;
    if (aPre == null) return 1;
    if (bPre == null) return -1;

    final aIds = aPre.split('.');
    final bIds = bPre.split('.');
    final len = aIds.length < bIds.length ? aIds.length : bIds.length;
    for (var i = 0; i < len; i++) {
      final aNum = int.tryParse(aIds[i]);
      final bNum = int.tryParse(bIds[i]);
      if (aNum != null && bNum != null) {
        if (aNum != bNum) return aNum.compareTo(bNum);
      } else if (aNum != null) {
        // Numeric identifiers have lower precedence than non-numeric.
        return -1;
      } else if (bNum != null) {
        return 1;
      } else {
        final cmp = aIds[i].compareTo(bIds[i]);
        if (cmp != 0) return cmp;
      }
    }
    return aIds.length.compareTo(bIds.length);
  }

  /// Compares semantic version first, then falls back to [buildNumber] when
  /// both versions have equal SemVer and both carry a build number.
  int compareWithBuild(AppVersion other) {
    final semverCmp = compareTo(other);
    if (semverCmp != 0) return semverCmp;
    if (buildNumber != null && other.buildNumber != null) {
      return buildNumber!.compareTo(other.buildNumber!);
    }
    return 0;
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;
  bool operator <=(AppVersion other) => compareTo(other) <= 0;
  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator >=(AppVersion other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppVersion &&
            major == other.major &&
            minor == other.minor &&
            patch == other.patch &&
            preRelease == other.preRelease &&
            buildNumber == other.buildNumber;
  }

  @override
  int get hashCode =>
      Object.hash(major, minor, patch, preRelease, buildNumber);

  @override
  String toString() {
    final base = '$major.$minor.$patch';
    final withPre = preRelease != null ? '$base-$preRelease' : base;
    return buildNumber != null ? '$withPre+$buildNumber' : withPre;
  }
}
