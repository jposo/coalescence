import 'dart:convert';
import 'package:http/http.dart' as http;

const defaultModel = 'gemini-3.5-flash-lite';

Future<List<String>> generateWords(
  String category,
  String apiKey,
  String model,
) async {
  final response = await http
      .post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
        ),
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [
              {
                'text':
                    'Generate about 50 distinct words or short phrases for the given category, for a heads-up charades game. If the category has fewer, give as many as exist.',
              },
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': category},
              ],
            },
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'responseSchema': {
              'type': 'ARRAY',
              'items': {'type': 'STRING'},
            },
          },
        }),
      )
      .timeout(const Duration(seconds: 45));

  if (response.statusCode != 200) {
    throw Exception('Gemini error ${response.statusCode}');
  }
  final data = jsonDecode(utf8.decode(response.bodyBytes));
  final parts = data['candidates'][0]['content']['parts'] as List;
  final text = parts.map((p) => p['text'] ?? '').join();
  return (jsonDecode(text) as List)
      .map((e) => e.toString().trim())
      .where((w) => w.isNotEmpty)
      .toList();
}
