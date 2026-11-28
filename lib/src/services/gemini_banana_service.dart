// Calls Gemini directly for an optional species second opinion and visual
// ripeness/storage guidance. The API key is supplied at build/run time.
import 'dart:convert';

import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/banana_variety.dart';

class GeminiBananaService {
  GeminiBananaService({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  static const _model = 'gemini-3.5-flash-lite';
  final String _apiKey;
  final http.Client _client;

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<GeminiScanInsight?> analyzeImage(
    Uint8List imageBytes, {
    required bool identifySpecies,
  }) async {
    if (!isConfigured) return null;

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$_model:generateContent',
    );
    final prompt =
        '''Look at this banana photo for a Malaysian banana identification app.
${identifySpecies ? 'Choose one exact supported label only if the visual evidence is adequate: Cavendish, Pisang Mas, Pisang Raja Udang, Pisang Shaba, Pisang Tanduk. Otherwise set variety to null.' : 'Do not identify the species; set variety to null.'}
Estimate visible ripeness conservatively, or say Uncertain if the photo does not show it clearly. Give one short practical storage tip. Do not claim exact measurements or certainty.
Return only JSON with keys: variety (string or null), reason (short string), ripeness (short string), storageTip (short string).''';

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {
                    'inline_data': {
                      'mime_type': _mimeType(imageBytes),
                      'data': base64Encode(imageBytes),
                    },
                  },
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'responseMimeType': 'application/json',
              'temperature': 0.2,
              'maxOutputTokens': 180,
            },
          }),
        )
        .timeout(const Duration(seconds: 40));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      var detail = '';
      try {
        final errorBody = _stringMap(jsonDecode(response.body));
        final apiError = _stringMap(errorBody?['error']);
        final message = apiError?['message'];
        detail = message is String ? message.trim() : '';
      } on FormatException {
        detail = '';
      }
      throw GeminiRequestException(
        'Gemini request failed (${response.statusCode})'
        '${detail.isEmpty ? '.' : ': $detail'}',
      );
    }

    final decoded = _stringMap(jsonDecode(response.body));
    if (decoded == null) {
      throw const GeminiRequestException(
        'Gemini returned an invalid response.',
      );
    }

    final text = _responseText(decoded);
    if (text == null || text.isEmpty) {
      throw const GeminiRequestException('Gemini returned an empty response.');
    }

    final result = _parseInsightJson(text);
    final rawVariety = result['variety'];
    return GeminiScanInsight(
      suggestedVariety: rawVariety is String ? rawVariety.trim() : null,
      reason: _stringValue(result['reason']),
      ripeness: _stringValue(result['ripeness'], fallback: 'Uncertain'),
      storageTip: _stringValue(result['storageTip']),
    );
  }

  String? _responseText(Map<String, dynamic> response) {
    final candidates = response['candidates'];
    if (candidates is! List) return null;

    for (final candidate in candidates) {
      final candidateMap = _stringMap(candidate);
      final content = candidateMap?['content'];
      final contentMap = _stringMap(content);
      final parts = contentMap?['parts'] ?? content;
      if (parts is! List) continue;

      final text =
          parts
              .map((part) => _stringMap(part)?['text'])
              .whereType<String>()
              .join()
              .trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  Map<String, dynamic> _parseInsightJson(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const GeminiRequestException('Gemini returned unreadable JSON.');
    }

    final object = _stringMap(decoded);
    if (object != null) return object;

    if (decoded is List) {
      for (final item in decoded) {
        final object = _stringMap(item);
        if (object != null) return object;
      }
    }

    throw const GeminiRequestException(
      'Gemini returned data in an unexpected format.',
    );
  }

  Map<String, dynamic>? _stringMap(Object? value) {
    if (value is! Map) return null;
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  String _stringValue(Object? value, {String fallback = ''}) {
    return value is String ? value.trim() : fallback;
  }

  String _mimeType(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    throw const GeminiRequestException('Unsupported image format.');
  }

  void close() => _client.close();
}

class GeminiRequestException implements Exception {
  const GeminiRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}
