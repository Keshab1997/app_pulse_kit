import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/pulse_config.dart';

/// Exception thrown when a [PulseConfigSource] fails to load or parse config.
class PulseSourceException implements Exception {
  const PulseSourceException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() {
    final code = statusCode != null ? ' (HTTP $statusCode)' : '';
    return 'PulseSourceException$code: $message';
  }
}

/// Strategy interface for loading [PulseConfig] from any remote or local source.
abstract class PulseConfigSource {
  const PulseConfigSource();

  /// Fetches the latest [PulseConfig].
  Future<PulseConfig> fetch();
}

/// Fetches a JSON [PulseConfig] from any HTTPS endpoint (such as GitHub Raw,
/// GitHub Pages, Cloudflare Workers, or your own API).
class HttpJsonPulseSource extends PulseConfigSource {
  HttpJsonPulseSource(
    this.url, {
    this.headers = const <String, String>{},
    this.timeout = const Duration(seconds: 8),
    this.bustCache = true,
    http.Client? client,
  }) : _client = client;

  final String url;
  final Map<String, String> headers;
  final Duration timeout;

  /// Appends a lightweight timestamp query parameter to avoid stale CDN caches
  /// (useful for `raw.githubusercontent.com` and similar static hosts).
  final bool bustCache;

  final http.Client? _client;

  @override
  Future<PulseConfig> fetch() async {
    final parsedUri = Uri.tryParse(url);
    if (parsedUri == null || !parsedUri.hasScheme) {
      throw PulseSourceException('Invalid config URL: "$url"');
    }

    final uri = bustCache
        ? parsedUri.replace(
            queryParameters: <String, String>{
              ...parsedUri.queryParameters,
              '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          )
        : parsedUri;

    final ownsClient = _client == null;
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(
            uri,
            headers: <String, String>{
              'Accept': 'application/json',
              'Cache-Control': 'no-cache',
              ...headers,
            },
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PulseSourceException(
          'Failed to fetch config from $url',
          statusCode: response.statusCode,
        );
      }

      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const PulseSourceException(
          'Expected top-level JSON object in pulse config',
        );
      }
      return PulseConfig.fromJson(Map<String, dynamic>.from(decoded));
    } on PulseSourceException {
      rethrow;
    } on TimeoutException catch (e) {
      throw PulseSourceException(
        'Timed out after ${timeout.inSeconds}s fetching $url',
        cause: e,
      );
    } on FormatException catch (e) {
      throw PulseSourceException(
        'Invalid JSON returned from $url',
        cause: e,
      );
    } catch (e) {
      throw PulseSourceException('Network error fetching $url: $e', cause: e);
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }
}

/// Adapts any async callback returning a JSON map (for example Firestore,
/// Supabase, or Firebase Remote Config) into a [PulseConfigSource].
///
/// Example with Firestore:
/// ```dart
/// final source = CallbackPulseSource(() async {
///   final snap = await FirebaseFirestore.instance.doc('app/pulse').get();
///   return snap.data() ?? <String, dynamic>{};
/// });
/// ```
class CallbackPulseSource extends PulseConfigSource {
  const CallbackPulseSource(this.loader);

  final Future<Map<String, dynamic>> Function() loader;

  @override
  Future<PulseConfig> fetch() async {
    try {
      final map = await loader();
      return PulseConfig.fromJson(map);
    } catch (e) {
      throw PulseSourceException('Callback source failed: $e', cause: e);
    }
  }
}

/// In-memory [PulseConfigSource] useful for tests, demos, and local previews.
class MemoryPulseSource extends PulseConfigSource {
  MemoryPulseSource(this.config, {this.delay = Duration.zero, this.error});

  PulseConfig config;
  Duration delay;
  Object? error;

  @override
  Future<PulseConfig> fetch() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (error != null) {
      throw error!;
    }
    return config;
  }
}
