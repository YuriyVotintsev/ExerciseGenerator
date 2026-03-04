import 'dart:convert';

import 'package:http/http.dart' as http;

class ClaudeApiException implements Exception {
  final int statusCode;
  final String message;
  ClaudeApiException(this.statusCode, this.message);

  @override
  String toString() => 'ClaudeApiException($statusCode): $message';
}

class ClaudeService {
  final String apiKey;

  ClaudeService({required this.apiKey});

  Future<String> generateReadingText({
    required int sentenceCount,
    required String topic,
  }) async {
    final response = await http.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': 'claude-haiku-4-5-20251001',
        'max_tokens': 300,
        'temperature': 0.7,
        'system':
            'Ты генератор текстов для чтения детьми 1 класса (6-7 лет, русский язык).\n\n'
            'Правила:\n'
            '- $sentenceCount коротких предложений\n'
            '- Никаких сложных или редких слов\n'
            '- Предложения по 3-6 слов\n'
            '- Один абзац, отсутствуют переносы строк, все в одну строчку\n'
            '- Отвечай ТОЛЬКО текстом для чтения, без заголовков, пояснений и markdown',
        'messages': [
          {
            'role': 'user',
            'content': 'Напиши текст для чтения по сюжету: $topic',
          },
        ],
      }),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      final message = body['error']?['message'] ?? response.body;
      throw ClaudeApiException(response.statusCode, message.toString());
    }

    final body = jsonDecode(response.body);
    return (body['content'] as List).first['text'] as String;
  }
}
