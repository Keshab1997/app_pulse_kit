import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pulse_config.dart';

/// Cached config snapshot stored locally for instant startup & offline support.
class CachedPulseEntry {
  const CachedPulseEntry({
    required this.config,
    required this.fetchedAt,
  });

  final PulseConfig config;
  final DateTime fetchedAt;
}

/// Record of when a user snoozed a soft update prompt.
class SoftUpdateSnooze {
  const SoftUpdateSnooze({
    required this.releaseKey,
    required this.snoozedAt,
  });

  final String releaseKey;
  final DateTime snoozedAt;
}

/// Persistence contract for caching config, snoozes, and dismissed notices.
abstract class PulseStorage {
  Future<CachedPulseEntry?> readCachedConfig();
  Future<void> writeCachedConfig(PulseConfig config, DateTime fetchedAt);
  Future<void> clearCachedConfig();

  Future<Set<String>> readDismissedNoticeIds();
  Future<void> addDismissedNoticeId(String id);
  Future<void> clearDismissedNoticeIds();

  Future<SoftUpdateSnooze?> readSoftUpdateSnooze();
  Future<void> writeSoftUpdateSnooze(SoftUpdateSnooze snooze);
  Future<void> clearSoftUpdateSnooze();
}

/// Default persistent storage backed by [SharedPreferences].
class SharedPrefsPulseStorage implements PulseStorage {
  SharedPrefsPulseStorage({
    this.keyPrefix = 'app_pulse_kit',
    SharedPreferences? preferences,
  }) : _prefs = preferences;

  final String keyPrefix;
  SharedPreferences? _prefs;

  String get _configKey => '${keyPrefix}_cached_config';
  String get _fetchedAtKey => '${keyPrefix}_fetched_at_ms';
  String get _dismissedKey => '${keyPrefix}_dismissed_notices';
  String get _snoozeKeyKey => '${keyPrefix}_snooze_release_key';
  String get _snoozeAtKey => '${keyPrefix}_snooze_at_ms';

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<CachedPulseEntry?> readCachedConfig() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_configKey);
    final ms = prefs.getInt(_fetchedAtKey);
    if (raw == null || ms == null) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return CachedPulseEntry(
        config: PulseConfig.fromJson(Map<String, dynamic>.from(decoded)),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeCachedConfig(PulseConfig config, DateTime fetchedAt) async {
    final prefs = await _getPrefs();
    await prefs.setString(_configKey, jsonEncode(config.toJson()));
    await prefs.setInt(_fetchedAtKey, fetchedAt.toUtc().millisecondsSinceEpoch);
  }

  @override
  Future<void> clearCachedConfig() async {
    final prefs = await _getPrefs();
    await prefs.remove(_configKey);
    await prefs.remove(_fetchedAtKey);
  }

  @override
  Future<Set<String>> readDismissedNoticeIds() async {
    final prefs = await _getPrefs();
    final list = prefs.getStringList(_dismissedKey);
    return list == null ? <String>{} : list.toSet();
  }

  @override
  Future<void> addDismissedNoticeId(String id) async {
    final prefs = await _getPrefs();
    final current = (prefs.getStringList(_dismissedKey) ?? <String>[]).toSet();
    current.add(id);
    await prefs.setStringList(_dismissedKey, current.toList(growable: false));
  }

  @override
  Future<void> clearDismissedNoticeIds() async {
    final prefs = await _getPrefs();
    await prefs.remove(_dismissedKey);
  }

  @override
  Future<SoftUpdateSnooze?> readSoftUpdateSnooze() async {
    final prefs = await _getPrefs();
    final releaseKey = prefs.getString(_snoozeKeyKey);
    final ms = prefs.getInt(_snoozeAtKey);
    if (releaseKey == null || ms == null) return null;
    return SoftUpdateSnooze(
      releaseKey: releaseKey,
      snoozedAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
    );
  }

  @override
  Future<void> writeSoftUpdateSnooze(SoftUpdateSnooze snooze) async {
    final prefs = await _getPrefs();
    await prefs.setString(_snoozeKeyKey, snooze.releaseKey);
    await prefs.setInt(
      _snoozeAtKey,
      snooze.snoozedAt.toUtc().millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> clearSoftUpdateSnooze() async {
    final prefs = await _getPrefs();
    await prefs.remove(_snoozeKeyKey);
    await prefs.remove(_snoozeAtKey);
  }
}

/// Ephemeral in-memory storage ideal for unit tests and stateless demos.
class InMemoryPulseStorage implements PulseStorage {
  CachedPulseEntry? _cached;
  final Set<String> _dismissed = <String>{};
  SoftUpdateSnooze? _snooze;

  @override
  Future<CachedPulseEntry?> readCachedConfig() async => _cached;

  @override
  Future<void> writeCachedConfig(PulseConfig config, DateTime fetchedAt) async {
    _cached = CachedPulseEntry(config: config, fetchedAt: fetchedAt.toUtc());
  }

  @override
  Future<void> clearCachedConfig() async {
    _cached = null;
  }

  @override
  Future<Set<String>> readDismissedNoticeIds() async => Set<String>.from(_dismissed);

  @override
  Future<void> addDismissedNoticeId(String id) async {
    _dismissed.add(id);
  }

  @override
  Future<void> clearDismissedNoticeIds() async {
    _dismissed.clear();
  }

  @override
  Future<SoftUpdateSnooze?> readSoftUpdateSnooze() async => _snooze;

  @override
  Future<void> writeSoftUpdateSnooze(SoftUpdateSnooze snooze) async {
    _snooze = snooze;
  }

  @override
  Future<void> clearSoftUpdateSnooze() async {
    _snooze = null;
  }
}
