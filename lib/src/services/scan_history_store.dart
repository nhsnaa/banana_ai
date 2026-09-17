import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';

class ScanHistoryStore {
  ScanHistoryStore({SharedPreferences? preferences})
      : _preferences = preferences;

  static const String _storageKey = 'banana_ai_scan_history_v2';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> get _prefs async {
    if (_preferences != null) {
      return _preferences!;
    }
    return SharedPreferences.getInstance();
  }

  Future<List<ScanResult>> load() async {
    final prefs = await _prefs;
    if (!prefs.containsKey(_storageKey)) {
      return [];
    }

    final payload = prefs.getStringList(_storageKey) ?? const <String>[];
    return payload.map(_decode).whereType<ScanResult>().toList();
  }

  Future<void> save(List<ScanResult> scans) async {
    final prefs = await _prefs;
    await prefs.setStringList(
      _storageKey,
      scans.map(_encode).toList(),
    );
  }

  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.setStringList(_storageKey, const <String>[]);
  }

  String _encode(ScanResult scan) {
    return jsonEncode({
      'variety': scan.variety.name,
      'confidence': scan.confidence,
      'dateLabel': scan.dateLabel,
      'source': scan.source,
      'verified': scan.verified,
      'imageThumbnailBase64': scan.imageThumbnailBase64,
    });
  }

  ScanResult? _decode(String value) {
    try {
      final decoded = jsonDecode(value) as Map<String, dynamic>;
      final varietyName = decoded['variety'] as String?;
      final variety = bananaVarieties.firstWhere(
        (item) => item.name == varietyName,
        orElse: () => bananaVarieties.first,
      );

      return ScanResult(
        variety: variety,
        confidence: (decoded['confidence'] as num?)?.round() ?? 0,
        dateLabel: decoded['dateLabel'] as String? ?? 'Unknown date',
        source: decoded['source'] as String? ?? 'Unknown source',
        verified: decoded['verified'] as bool? ?? true,
        imageThumbnailBase64: decoded['imageThumbnailBase64'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
