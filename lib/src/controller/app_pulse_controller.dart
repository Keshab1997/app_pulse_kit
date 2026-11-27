import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/app_version.dart';
import '../models/maintenance_config.dart';
import '../models/pulse_config.dart';
import '../models/pulse_notice.dart';
import '../models/update_config.dart';
import '../sources/pulse_config_source.dart';
import '../storage/pulse_storage.dart';

/// Clock callback for deterministic testing.
typedef PulseClock = DateTime Function();

/// Central state controller for `app_pulse_kit`.
///
/// Manages remote config fetching, offline caching with TTL, update evaluation,
/// soft-update snoozes, scheduled notices, and feature flags with optional
/// local debug overrides.
class AppPulseController extends ChangeNotifier {
  AppPulseController({
    required this.source,
    PulseStorage? storage,
    this.fallbackConfig = PulseConfig.empty,
    this.cacheTtl = const Duration(minutes: 15),
    this.softUpdateCooldown = const Duration(hours: 24),
    String? appVersion,
    int? buildNumber,
    PulseClock? clock,
  })  : storage = storage ?? SharedPrefsPulseStorage(),
        _explicitAppVersion = appVersion,
        _explicitBuildNumber = buildNumber,
        _clock = clock ?? DateTime.now,
        _config = fallbackConfig;

  /// Convenience constructor for zero-cost JSON hosting (GitHub Raw, Pages, etc.).
  factory AppPulseController.fromUrl(
    String configUrl, {
    Map<String, String> headers = const <String, String>{},
    Duration timeout = const Duration(seconds: 8),
    PulseStorage? storage,
    PulseConfig fallbackConfig = PulseConfig.empty,
    Duration cacheTtl = const Duration(minutes: 15),
    Duration softUpdateCooldown = const Duration(hours: 24),
    String? appVersion,
    int? buildNumber,
    PulseClock? clock,
  }) {
    return AppPulseController(
      source: HttpJsonPulseSource(
        configUrl,
        headers: headers,
        timeout: timeout,
      ),
      storage: storage,
      fallbackConfig: fallbackConfig,
      cacheTtl: cacheTtl,
      softUpdateCooldown: softUpdateCooldown,
      appVersion: appVersion,
      buildNumber: buildNumber,
      clock: clock,
    );
  }

  final PulseConfigSource source;
  final PulseStorage storage;
  final PulseConfig fallbackConfig;
  final Duration cacheTtl;
  final Duration softUpdateCooldown;

  final String? _explicitAppVersion;
  final int? _explicitBuildNumber;
  final PulseClock _clock;

  PulseConfig _config;
  AppVersion _currentVersion = const AppVersion(major: 0, minor: 0, patch: 0);
  int? _currentBuildNumber;

  bool _isInitialized = false;
  bool _isLoading = false;
  bool _fromCache = false;
  DateTime? _lastFetchedAt;
  Object? _lastError;

  final Set<String> _dismissedNoticeIds = <String>{};
  SoftUpdateSnooze? _snooze;
  final Map<String, Object?> _debugOverrides = <String, Object?>{};
  bool _disposed = false;

  /// Current active configuration (remote, cached, or [fallbackConfig]).
  PulseConfig get config => _config;

  /// Installed app semantic version.
  AppVersion get currentVersion => _currentVersion;

  /// Installed app build number / Android `versionCode` (if available).
  int? get currentBuildNumber => _currentBuildNumber;

  /// Whether [init] has completed at least once.
  bool get isInitialized => _isInitialized;

  /// Whether a remote fetch is currently in flight.
  bool get isLoading => _isLoading;

  /// Whether the active [config] came from local cache rather than a live fetch.
  bool get fromCache => _fromCache;

  /// Timestamp of the last successful remote fetch (UTC).
  DateTime? get lastFetchedAt => _lastFetchedAt;

  /// Last fetch error, if any (cleared on the next successful fetch).
  Object? get lastError => _lastError;

  /// Current maintenance configuration.
  MaintenanceConfig get maintenance => _config.maintenance;

  /// Whether maintenance mode is currently active.
  bool get isUnderMaintenance => _config.maintenance.enabled;

  /// Current update configuration.
  UpdateConfig get updateConfig => _config.update;

  /// Evaluated update status for the installed app version.
  UpdateStatus get updateStatus => _config.update.evaluate(
        _currentVersion,
        currentBuildNumber: _currentBuildNumber,
      );

  /// Whether a soft update prompt should currently be shown (not snoozed).
  bool get shouldShowSoftUpdate {
    if (isUnderMaintenance) return false;
    if (updateStatus != UpdateStatus.softUpdate) return false;
    final snooze = _snooze;
    if (snooze == null) return true;
    // Automatically re-prompt if an even newer release is advertised.
    if (snooze.releaseKey != _config.update.releaseKey) return true;
    final elapsed = _clock().toUtc().difference(snooze.snoozedAt.toUtc());
    return elapsed >= softUpdateCooldown;
  }

  /// Active, undismissed notices sorted by severity (critical -> info).
  List<PulseNotice> get activeNotices {
    final now = _clock();
    final list = _config.notices.where((PulseNotice notice) {
      if (notice.dismissible && _dismissedNoticeIds.contains(notice.id)) {
        return false;
      }
      return notice.isActiveAt(now, appVersion: _currentVersion);
    }).toList();

    list.sort((PulseNotice a, PulseNotice b) {
      return _severityRank(b.severity).compareTo(_severityRank(a.severity));
    });
    return List<PulseNotice>.unmodifiable(list);
  }

  /// Highest-priority active notice, or `null` if none.
  PulseNotice? get primaryNotice =>
      activeNotices.isEmpty ? null : activeNotices.first;

  /// Read-only view of local debug flag overrides.
  Map<String, Object?> get debugOverrides =>
      Map<String, Object?>.unmodifiable(_debugOverrides);

  /// Initializes version info, restores cached state, and fetches fresh config
  /// when cache is missing or older than [cacheTtl].
  ///
  /// Never throws on network failures — falls back cleanly to cache or
  /// [fallbackConfig] and records the error in [lastError].
  Future<void> init({bool forceFetch = false}) async {
    await _resolveVersionInfo();
    await _restoreLocalState();

    final isCacheFresh = !forceFetch &&
        _lastFetchedAt != null &&
        _clock().toUtc().difference(_lastFetchedAt!.toUtc()) < cacheTtl;

    if (!isCacheFresh) {
      await refresh(silent: true);
    }

    _isInitialized = true;
    _safeNotify();
  }

  /// Fetches fresh config from [source] and updates local cache.
  ///
  /// Returns `true` if the remote fetch succeeded, `false` otherwise.
  Future<bool> refresh({bool silent = false}) async {
    if (_isLoading) return false;
    _isLoading = true;
    if (!silent) _safeNotify();

    try {
      final fetched = await source.fetch();
      final now = _clock().toUtc();
      _config = fetched;
      _lastFetchedAt = now;
      _fromCache = false;
      _lastError = null;
      await storage.writeCachedConfig(fetched, now);
      return true;
    } catch (e) {
      _lastError = e;
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Snoozes the soft update prompt for [softUpdateCooldown].
  Future<void> snoozeSoftUpdate() async {
    final snooze = SoftUpdateSnooze(
      releaseKey: _config.update.releaseKey,
      snoozedAt: _clock().toUtc(),
    );
    _snooze = snooze;
    await storage.writeSoftUpdateSnooze(snooze);
    _safeNotify();
  }

  /// Permanently dismisses a dismissible notice by [id].
  Future<void> dismissNotice(String id) async {
    _dismissedNoticeIds.add(id);
    await storage.addDismissedNoticeId(id);
    _safeNotify();
  }

  /// Returns raw value for feature flag [key], respecting local debug overrides.
  Object? rawFlag(String key) {
    if (_debugOverrides.containsKey(key)) {
      return _debugOverrides[key];
    }
    return _config.flags[key];
  }

  /// Reads a boolean feature flag / kill-switch.
  bool isEnabled(String key, {bool defaultValue = false}) {
    final val = rawFlag(key);
    if (val is bool) return val;
    if (val is num) return val != 0;
    if (val is String) {
      final lower = val.trim().toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes' || lower == 'on') {
        return true;
      }
      if (lower == 'false' || lower == '0' || lower == 'no' || lower == 'off') {
        return false;
      }
    }
    return defaultValue;
  }

  /// Reads a string flag.
  String getString(String key, {String defaultValue = ''}) {
    final val = rawFlag(key);
    if (val == null) return defaultValue;
    return val.toString();
  }

  /// Reads an integer flag.
  int getInt(String key, {int defaultValue = 0}) {
    final val = rawFlag(key);
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim()) ?? defaultValue;
    return defaultValue;
  }

  /// Reads a double flag.
  double getDouble(String key, {double defaultValue = 0.0}) {
    final val = rawFlag(key);
    if (val is double) return val;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val.trim()) ?? defaultValue;
    return defaultValue;
  }

  /// Reads a JSON map flag.
  Map<String, dynamic>? getJson(String key) {
    final val = rawFlag(key);
    if (val is Map<String, dynamic>) return val;
    if (val is Map) return Map<String, dynamic>.from(val);
    return null;
  }

  /// Sets a local in-memory override for flag [key] (useful for QA / debug).
  void setDebugOverride(String key, Object? value) {
    _debugOverrides[key] = value;
    _safeNotify();
  }

  /// Removes a single local flag override.
  void removeDebugOverride(String key) {
    if (_debugOverrides.remove(key) != null) {
      _safeNotify();
    }
  }

  /// Clears all local flag overrides.
  void clearDebugOverrides() {
    if (_debugOverrides.isNotEmpty) {
      _debugOverrides.clear();
      _safeNotify();
    }
  }

  /// Clears cached config, dismissed notices, soft-update snooze, and debug
  /// overrides. Useful for QA testing.
  Future<void> resetLocalState() async {
    _dismissedNoticeIds.clear();
    _snooze = null;
    _debugOverrides.clear();
    _lastFetchedAt = null;
    _fromCache = false;
    await storage.clearCachedConfig();
    await storage.clearDismissedNoticeIds();
    await storage.clearSoftUpdateSnooze();
    _safeNotify();
  }

  Future<void> _resolveVersionInfo() async {
    if (_explicitAppVersion != null) {
      final parsed = AppVersion.tryParse(
        _explicitAppVersion,
        buildNumberOverride: _explicitBuildNumber,
      );
      if (parsed != null) {
        _currentVersion = parsed;
        _currentBuildNumber = _explicitBuildNumber ?? parsed.buildNumber;
        return;
      }
    }

    try {
      final info = await PackageInfo.fromPlatform();
      final parsedBuild =
          _explicitBuildNumber ?? int.tryParse(info.buildNumber.trim());
      final parsed = AppVersion.tryParse(
        info.version,
        buildNumberOverride: parsedBuild,
      );
      if (parsed != null) {
        _currentVersion = parsed;
        _currentBuildNumber = parsedBuild;
      }
    } catch (_) {
      // In widget/unit tests without PackageInfo channel, fall back safely.
      _currentBuildNumber = _explicitBuildNumber;
    }
  }

  Future<void> _restoreLocalState() async {
    try {
      final cached = await storage.readCachedConfig();
      if (cached != null) {
        _config = cached.config;
        _lastFetchedAt = cached.fetchedAt;
        _fromCache = true;
      }
      final dismissed = await storage.readDismissedNoticeIds();
      _dismissedNoticeIds
        ..clear()
        ..addAll(dismissed);
      _snooze = await storage.readSoftUpdateSnooze();
    } catch (_) {
      // Ignore corrupt storage gracefully.
    }
  }

  int _severityRank(PulseNoticeSeverity severity) {
    switch (severity) {
      case PulseNoticeSeverity.critical:
        return 4;
      case PulseNoticeSeverity.warning:
        return 3;
      case PulseNoticeSeverity.success:
        return 2;
      case PulseNoticeSeverity.info:
        return 1;
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Optional singleton convenience wrapper around [AppPulseController] for apps
/// that prefer one-line `AppPulse.init(...)` / `AppPulse.instance` access.
class AppPulse {
  AppPulse._();

  static AppPulseController? _instance;

  /// Active global controller. Throws [StateError] if [init] has not been called.
  static AppPulseController get instance {
    final current = _instance;
    if (current == null) {
      throw StateError(
        'AppPulse has not been initialized. Call AppPulse.init(...) first.',
      );
    }
    return current;
  }

  /// Whether a global controller has been configured.
  static bool get isConfigured => _instance != null;

  /// Initializes the global [AppPulseController] from either [configUrl] or a
  /// custom [source].
  static Future<AppPulseController> init({
    String? configUrl,
    PulseConfigSource? source,
    PulseStorage? storage,
    PulseConfig fallbackConfig = PulseConfig.empty,
    Duration cacheTtl = const Duration(minutes: 15),
    Duration softUpdateCooldown = const Duration(hours: 24),
    String? appVersion,
    int? buildNumber,
    bool forceFetch = false,
  }) async {
    assert(
      configUrl != null || source != null,
      'Provide either configUrl or source to AppPulse.init().',
    );
    final resolvedSource = source ?? HttpJsonPulseSource(configUrl!);
    final controller = AppPulseController(
      source: resolvedSource,
      storage: storage,
      fallbackConfig: fallbackConfig,
      cacheTtl: cacheTtl,
      softUpdateCooldown: softUpdateCooldown,
      appVersion: appVersion,
      buildNumber: buildNumber,
    );
    _instance?.dispose();
    _instance = controller;
    await controller.init(forceFetch: forceFetch);
    return controller;
  }

  /// Replaces the global instance (handy for tests).
  static void setInstance(AppPulseController controller) {
    _instance = controller;
  }

  /// Disposes and clears the global instance.
  static void reset() {
    _instance?.dispose();
    _instance = null;
  }
}
