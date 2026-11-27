import 'package:flutter/foundation.dart';

import 'maintenance_config.dart';
import 'pulse_notice.dart';
import 'update_config.dart';

/// Root remote configuration snapshot consumed by [AppPulseController].
@immutable
class PulseConfig {
  const PulseConfig({
    this.schemaVersion = 1,
    this.update = UpdateConfig.empty,
    this.maintenance = MaintenanceConfig.disabled,
    this.notices = const <PulseNotice>[],
    this.flags = const <String, dynamic>{},
  });

  final int schemaVersion;
  final UpdateConfig update;
  final MaintenanceConfig maintenance;
  final List<PulseNotice> notices;
  final Map<String, dynamic> flags;

  static const PulseConfig empty = PulseConfig();

  factory PulseConfig.fromJson(Map<String, dynamic> json) {
    final rawSchema = json['schemaVersion'];
    final schemaVersion = rawSchema is num ? rawSchema.toInt() : 1;

    final rawUpdate = json['update'];
    final update = rawUpdate is Map<String, dynamic>
        ? UpdateConfig.fromJson(rawUpdate)
        : rawUpdate is Map
            ? UpdateConfig.fromJson(Map<String, dynamic>.from(rawUpdate))
            : UpdateConfig.empty;

    final rawMaintenance = json['maintenance'];
    final maintenance = rawMaintenance is Map<String, dynamic>
        ? MaintenanceConfig.fromJson(rawMaintenance)
        : rawMaintenance is Map
            ? MaintenanceConfig.fromJson(
                Map<String, dynamic>.from(rawMaintenance),
              )
            : MaintenanceConfig.disabled;

    final rawNotices = json['notices'];
    final notices = <PulseNotice>[];
    if (rawNotices is List) {
      for (final Object? item in rawNotices) {
        if (item is Map<String, dynamic>) {
          notices.add(PulseNotice.fromJson(item));
        } else if (item is Map) {
          notices.add(PulseNotice.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawFlags = json['flags'];
    final flags = rawFlags is Map
        ? Map<String, dynamic>.unmodifiable(Map<String, dynamic>.from(rawFlags))
        : const <String, dynamic>{};

    return PulseConfig(
      schemaVersion: schemaVersion,
      update: update,
      maintenance: maintenance,
      notices: List<PulseNotice>.unmodifiable(notices),
      flags: flags,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'update': update.toJson(),
      'maintenance': maintenance.toJson(),
      'notices': notices.map((PulseNotice n) => n.toJson()).toList(),
      'flags': flags,
    };
  }

  PulseConfig copyWith({
    int? schemaVersion,
    UpdateConfig? update,
    MaintenanceConfig? maintenance,
    List<PulseNotice>? notices,
    Map<String, dynamic>? flags,
  }) {
    return PulseConfig(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      update: update ?? this.update,
      maintenance: maintenance ?? this.maintenance,
      notices: notices ?? this.notices,
      flags: flags ?? this.flags,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PulseConfig &&
            schemaVersion == other.schemaVersion &&
            update == other.update &&
            maintenance == other.maintenance &&
            listEquals(notices, other.notices) &&
            mapEquals(flags, other.flags);
  }

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        update,
        maintenance,
        Object.hashAll(notices),
        Object.hashAllUnordered(flags.entries),
      );
}
