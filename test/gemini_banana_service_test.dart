import 'dart:convert';
import 'dart:typed_data';

import 'package:banana_ai/src/services/gemini_banana_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('parses list-shaped Gemini content and insight JSON', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': [
                {
                  'text': jsonEncode([
                    {
                      'variety': 'Pisang Shaba',
                      'reason': 'Broad, curved fingers.',
                      'ripeness': 'Ripe',
                      'storageTip': 'Keep in a cool, dry place.',
                    },
                  ]),
                },
              ],
            },
          ],
        }),
        200,
      );
    });
    final service = GeminiBananaService(client: client, apiKey: 'test-key');
    addTearDown(service.close);

    final insight = await service.analyzeImage(
      Uint8List.fromList([0xFF, 0xD8, 0xFF]),
      identifySpecies: true,
    );

    expect(insight?.suggestedVariety, 'Pisang Shaba');
    expect(insight?.ripeness, 'Ripe');
    expect(insight?.storageTip, 'Keep in a cool, dry place.');
  });
}
