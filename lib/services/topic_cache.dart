import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TopicCache {
  static const _prefsKey = 'topicCache';
  static const _refreshInterval = Duration(days: 7);

  List<String> _topics = [];
  DateTime? _generatedAt;
  final _random = Random();

  bool get hasTopics => _topics.isNotEmpty;
  List<String> get topics => List.unmodifiable(_topics);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_prefsKey);
    if (json == null) return;
    final data = jsonDecode(json) as Map<String, dynamic>;
    _topics = List<String>.from(data['topics'] as List);
    _generatedAt = DateTime.parse(data['generatedAt'] as String);
  }

  bool get _needsRefresh =>
      _generatedAt == null ||
      DateTime.now().difference(_generatedAt!) >= _refreshInterval;

  Future<void> ensureTopics({required String apiKey}) async {
    if (!_needsRefresh && _topics.isNotEmpty) return;
    await _fetchTopics(apiKey: apiKey);
  }

  Future<void> regenerateTopics({required String apiKey}) async {
    await _fetchTopics(apiKey: apiKey);
  }

  Future<void> _fetchTopics({required String apiKey}) async {
    final response = await http.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': 'claude-haiku-4-5-20251001',
        'max_tokens': 8192,
        'temperature': 1.0,
        'system':
            'Ты генератор сюжетов для коротких текстов для чтения детьми 1 класса (6-7 лет, русский язык).\n\n'
            'Правила для сюжетов:\n'
            '- Каждый сюжет — одно предложение\n'
            '- Конкретная ситуация с деталями, не абстракция\n'
            '- Простые слова понятные ребёнку\n'
            '- Никакого насилия, страхов, опасностей\n'
            '- Разнообразие: дети, животные, семья, природа, школа, фантазия, профессии, транспорт, еда, праздники, погода, игры, путешествия\n\n',
        'messages': [
          {
            'role': 'user',
            'content':
                'Сгенерируй 50 уникальных сюжетов для детских текстов. Нумеруй каждый. Не повторяйся. Каждый сюжет должен отличаться от остальных персонажами, местом и действием.',
          },
        ],
      }),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      final message = body['error']?['message'] ?? response.body;
      throw Exception('Ошибка API (${ response.statusCode}): $message');
    }

    final body = jsonDecode(response.body);
    final text = (body['content'] as List).first['text'] as String;

    final numberedLine = RegExp(r'^\d+\.\s*');
    final allTopics = text
        .split('\n')
        .map((line) => line.replaceFirst(numberedLine, '').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    _topics = allTopics.length > 10 ? allTopics.sublist(10) : allTopics;
    _generatedAt = DateTime.now();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'topics': _topics,
        'generatedAt': _generatedAt!.toIso8601String(),
      }),
    );
  }

  String getRandomTopic() {
    assert(_topics.isNotEmpty);
    return _topics[_random.nextInt(_topics.length)];
  }
}
