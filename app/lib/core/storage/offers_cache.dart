import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OffersCache {
  static const String _key = 'offers_cache_v1';
  static const int _maxQueries = 5;

  final SharedPreferences _preferences;

  const OffersCache(this._preferences);

  Future<List<Map<String, dynamic>>> read(String query) async {
    final raw = _preferences.getString(_key);
    if (raw == null) {
      return const <Map<String, dynamic>>[];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return const <Map<String, dynamic>>[];
    }
    final entries = decoded[_normalize(query)];
    if (entries is! List) {
      return const <Map<String, dynamic>>[];
    }
    return entries
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  Future<void> write(String query, List<Map<String, dynamic>> offers) async {
    final raw = _preferences.getString(_key);
    Map<String, dynamic> decoded;
    if (raw == null) {
      decoded = <String, dynamic>{};
    } else {
      final parsed = jsonDecode(raw);
      decoded = parsed is Map<String, dynamic> ? parsed : <String, dynamic>{};
    }
    decoded[_normalize(query)] = offers;
    final ordered = <String, dynamic>{
      _normalize(query): offers,
      for (final entry in decoded.entries.where(
        (entry) => entry.key != _normalize(query),
      ))
        entry.key: entry.value,
    };
    final trimmed = <String, dynamic>{
      for (final entry in ordered.entries.take(_maxQueries))
        entry.key: entry.value,
    };
    await _preferences.setString(_key, jsonEncode(trimmed));
  }

  Future<void> clear() => _preferences.remove(_key);

  String _normalize(String query) => query.trim().toLowerCase();
}
