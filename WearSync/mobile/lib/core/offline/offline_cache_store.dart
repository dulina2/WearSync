import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CachedJsonPayload {
  const CachedJsonPayload({
    required this.payload,
    required this.cachedAt,
  });

  final Map<String, dynamic> payload;
  final DateTime cachedAt;
}

class CachedJsonListPayload {
  const CachedJsonListPayload({
    required this.items,
    required this.cachedAt,
  });

  final List<Map<String, dynamic>> items;
  final DateTime cachedAt;
}

/// Returns true for connectivity timeouts, offline sockets, or transient 5xx responses
/// where serving local cache or queueing an offline write is safe.
bool isTransientNetworkError(DioException error) {
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.connectionError) {
    return true;
  }

  final status = error.response?.statusCode;
  if (status == null) {
    return true;
  }

  return status >= 500;
}

/// SharedPreferences-backed JSON cache with UTC timestamps and legacy map support.
class OfflineCacheStore {
  OfflineCacheStore({
    Future<SharedPreferences> Function()? prefsFactory,
  }) : _prefsFactory = prefsFactory ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsFactory;

  Future<void> writeJson(String key, Map<String, dynamic> payload) async {
    try {
      final prefs = await _prefsFactory();
      final envelope = {
        'cachedAt': DateTime.now().toUtc().toIso8601String(),
        'payload': payload,
      };
      await prefs.setString(key, jsonEncode(envelope));
    } catch (_) {
      // Cache persistence errors must remain non-fatal.
    }
  }

  Future<CachedJsonPayload?> readJson(String key) async {
    try {
      final prefs = await _prefsFactory();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final payload = decoded['payload'];
      final cachedAtRaw = decoded['cachedAt']?.toString();
      if (payload is Map<String, dynamic> && cachedAtRaw != null) {
        return CachedJsonPayload(
          payload: payload,
          cachedAt: DateTime.tryParse(cachedAtRaw) ?? DateTime.now().toUtc(),
        );
      }

      // Backward compatibility with legacy un-wrapped cached JSON maps.
      return CachedJsonPayload(
        payload: decoded,
        cachedAt: DateTime.now().toUtc(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeList(String key, List<Map<String, dynamic>> items) async {
    await writeJson(key, {'items': items});
  }

  Future<CachedJsonListPayload?> readList(String key) async {
    final cached = await readJson(key);
    if (cached == null) return null;
    final rawItems = cached.payload['items'];
    if (rawItems is! List<dynamic>) return null;
    return CachedJsonListPayload(
      items: rawItems.whereType<Map<String, dynamic>>().toList(),
      cachedAt: cached.cachedAt,
    );
  }

  Future<void> remove(String key) async {
    try {
      final prefs = await _prefsFactory();
      await prefs.remove(key);
    } catch (_) {
      // Non-fatal.
    }
  }
}
