import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dialogs/date_dialog.dart';
import '../dialogs/settings_dialog.dart';
import '../generators/simple_math_generator.dart';
import '../models/pdf_section.dart';
import '../models/simple_math.dart';
import '../services/claude_service.dart';
import '../services/pdf_generator.dart';
import '../services/topic_cache.dart';
import '../widgets/simple_math_type_checkboxes.dart';
import '../widgets/number_range_input.dart';
import 'pdf_preview_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _additionEnabled = true;
  bool _readingEnabled = false;
  bool _propisiEnabled = false;

  final _propisiTextController = TextEditingController();
  final _propisiFontSizeController = TextEditingController(text: '32');

  final _firstMin = TextEditingController(text: '1');
  final _firstMax = TextEditingController(text: '9');
  final _secondMin = TextEditingController(text: '1');
  final _secondMax = TextEditingController(text: '9');
  final _countController = TextEditingController(text: '20');
  Set<SimpleMathType> _selectedTypes = Set.from(SimpleMathType.values);
  Set<MathOperation> _selectedOperations = {MathOperation.addition};
  bool _allowNegative = false;

  final _sentenceCountController = TextEditingController(text: '5');

  List<String> _students = [];
  double _fontSize = 16;
  String _apiKey = '';
  bool _isGenerating = false;

  final _topicCache = TopicCache();
  bool _isLoadingTopics = false;
  String? _topicError;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _fontSize = prefs.getDouble('fontSize') ?? 16;
      _students = prefs.getStringList('students') ?? [];
      _apiKey = prefs.getString('apiKey') ?? '';
      _propisiTextController.text = prefs.getString('propisiText') ?? '';
      _propisiFontSizeController.text = prefs.getString('propisiFontSize') ?? '32';
    });
    await _topicCache.load();
    if (mounted) setState(() {});
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontSize', _fontSize);
    await prefs.setStringList('students', _students);
    await prefs.setString('apiKey', _apiKey);
    await prefs.setString('propisiText', _propisiTextController.text);
    await prefs.setString('propisiFontSize', _propisiFontSizeController.text);
  }

  @override
  void dispose() {
    _firstMin.dispose();
    _firstMax.dispose();
    _secondMin.dispose();
    _secondMax.dispose();
    _countController.dispose();
    _sentenceCountController.dispose();
    _propisiTextController.dispose();
    _propisiFontSizeController.dispose();
    super.dispose();
  }

  Future<void> _ensureTopics() async {
    if (_topicCache.hasTopics || _apiKey.isEmpty) return;
    setState(() {
      _isLoadingTopics = true;
      _topicError = null;
    });
    try {
      await _topicCache.ensureTopics(apiKey: _apiKey);
    } catch (e) {
      _topicError = 'Не удалось сгенерировать темы. Перегенерируйте в настройках.';
    } finally {
      if (mounted) setState(() => _isLoadingTopics = false);
    }
  }

  String? _validate() {
    if (!_additionEnabled && !_readingEnabled && !_propisiEnabled) {
      return 'Выберите хотя бы один генератор';
    }
    if (_additionEnabled) {
      final fMin = int.tryParse(_firstMin.text);
      final fMax = int.tryParse(_firstMax.text);
      final sMin = int.tryParse(_secondMin.text);
      final sMax = int.tryParse(_secondMax.text);
      final count = int.tryParse(_countController.text);
      if (fMin == null || fMax == null || sMin == null || sMax == null) {
        return 'Все поля диапазонов должны быть заполнены';
      }
      if (fMin > fMax) return 'Мин. первого числа не может быть больше макс.';
      if (sMin > sMax) return 'Мин. второго числа не может быть больше макс.';
      if (_selectedTypes.isEmpty) return 'Выберите хотя бы один тип задания';
      if (_selectedOperations.isEmpty) return 'Выберите хотя бы одну операцию';
      if (count == null || count < 1 || count > 100) {
        return 'Количество заданий должно быть от 1 до 100';
      }
    }
    if (_readingEnabled) {
      if (_apiKey.isEmpty) {
        return 'Укажите API ключ Claude в настройках';
      }
      if (!_topicCache.hasTopics) {
        return 'Темы для чтения не загружены';
      }
      final sentenceCount = int.tryParse(_sentenceCountController.text);
      if (sentenceCount == null || sentenceCount < 1 || sentenceCount > 20) {
        return 'Количество предложений должно быть от 1 до 20';
      }
    }
    if (_propisiEnabled) {
      final hasLines = _propisiTextController.text
          .split('\n')
          .any((l) => l.trim().isNotEmpty);
      if (!hasLines) {
        return 'Введите хотя бы одну строку для прописей';
      }
      final fs = double.tryParse(_propisiFontSizeController.text);
      if (fs == null || fs < 8 || fs > 100) {
        return 'Размер шрифта прописей должен быть от 8 до 100';
      }
    }
    return null;
  }

  Future<void> _showSettings() async {
    final result = await showSettingsDialog(
      context,
      students: _students,
      fontSize: _fontSize,
      apiKey: _apiKey,
      topicCache: _topicCache,
    );
    if (result == null) return;
    setState(() {
      _students = result.students;
      _fontSize = result.fontSize;
      _apiKey = result.apiKey;
    });
    _saveSettings();
  }

  Future<void> _generate() async {
    final error = _validate();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    final date = await pickExerciseDate(context);
    if (date == null || !mounted) return;

    setState(() => _isGenerating = true);

    try {
      final names = _students.isEmpty ? [''] : _students;
      final studentSections = <String, List<PdfSection>>{};

      for (final name in names) {
        final sections = <PdfSection>[];

        if (_additionEnabled) {
          final generator = SimpleMathGenerator();
          final exercises = generator.generate(
            firstMin: int.parse(_firstMin.text),
            firstMax: int.parse(_firstMax.text),
            secondMin: int.parse(_secondMin.text),
            secondMax: int.parse(_secondMax.text),
            types: _selectedTypes,
            operations: _selectedOperations,
            allowNegative: _allowNegative,
            count: int.parse(_countController.text),
          );
          final sectionTitle = _selectedOperations.length == 2
              ? 'Сложение и вычитание'
              : _selectedOperations.contains(MathOperation.addition)
                  ? 'Сложение'
                  : 'Вычитание';
          sections.add(SimpleMathSection(
            title: sectionTitle,
            exercises: exercises,
          ));
        }

        if (_readingEnabled) {
          final claude = ClaudeService(apiKey: _apiKey);
          final sentenceCount = int.parse(_sentenceCountController.text);
          final topic = _topicCache.getRandomTopic();
          final text = await claude.generateReadingText(
            sentenceCount: sentenceCount,
            topic: topic,
          );
          sections.add(ReadingSection(
            title: 'Чтение',
            text: text,
          ));
        }

        if (_propisiEnabled) {
          final entries = _propisiTextController.text
              .split('\n')
              .where((l) => l.trim().isNotEmpty)
              .map((l) {
            final trimmed = l.trim();
            final dashed = trimmed.endsWith('...');
            final text = dashed
                ? trimmed.substring(0, trimmed.length - 3).trim()
                : trimmed;
            return PropisiEntry(text: text, dashed: dashed);
          }).toList();
          sections.add(PropisiSection(
            title: 'Прописи',
            entries: entries,
            fontSize: double.parse(_propisiFontSizeController.text),
          ));
        }

        studentSections[name] = sections;
      }

      if (!mounted) return;
      _saveSettings();

      final pdfGen = PdfGenerator();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PdfPreviewScreen(
            buildPdf: () => pdfGen.generate(
              studentSections,
              fontSize: _fontSize,
              date: date,
            ),
          ),
        ),
      );
    } on ClaudeApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка API: ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Widget _buildReadingContent(TextTheme textTheme) {
    if (_apiKey.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Text(
          'Укажите API ключ в настройках',
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      );
    }

    if (_isLoadingTopics) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Загрузка тем...'),
          ],
        ),
      );
    }

    if (_topicError != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Text(
          _topicError!,
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      );
    }

    if (!_topicCache.hasTopics) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Text(
          'Темы для чтения ещё не сгенерированы',
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        children: [
          Text('Количество предложений:', style: textTheme.bodyLarge),
          const SizedBox(width: 16),
          SizedBox(
            width: 80,
            child: TextField(
              controller: _sentenceCountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Генератор заданий'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  color: colorScheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      CheckboxListTile(
                        title: Text('Арифметика', style: textTheme.titleMedium),
                        value: _additionEnabled,
                        onChanged: (v) =>
                            setState(() => _additionEnabled = v ?? false),
                      ),
                      if (_additionEnabled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Операции', style: textTheme.titleSmall),
                              CheckboxListTile(
                                title: const Text('Сложение (+)'),
                                value: _selectedOperations.contains(MathOperation.addition),
                                onChanged: (checked) {
                                  final updated = Set<MathOperation>.from(_selectedOperations);
                                  if (checked == true) {
                                    updated.add(MathOperation.addition);
                                  } else {
                                    updated.remove(MathOperation.addition);
                                  }
                                  setState(() => _selectedOperations = updated);
                                },
                                controlAffinity: ListTileControlAffinity.leading,
                                dense: true,
                              ),
                              CheckboxListTile(
                                title: const Text('Вычитание (−)'),
                                value: _selectedOperations.contains(MathOperation.subtraction),
                                onChanged: (checked) {
                                  final updated = Set<MathOperation>.from(_selectedOperations);
                                  if (checked == true) {
                                    updated.add(MathOperation.subtraction);
                                  } else {
                                    updated.remove(MathOperation.subtraction);
                                  }
                                  setState(() => _selectedOperations = updated);
                                },
                                controlAffinity: ListTileControlAffinity.leading,
                                dense: true,
                              ),
                              if (_selectedOperations.contains(MathOperation.subtraction))
                                CheckboxListTile(
                                  title: const Text('Разрешить отрицательные числа'),
                                  value: _allowNegative,
                                  onChanged: (v) => setState(() => _allowNegative = v ?? false),
                                  controlAffinity: ListTileControlAffinity.leading,
                                  dense: true,
                                ),
                              const Divider(),
                              NumberRangeInput(
                                label: 'Первое число:',
                                minController: _firstMin,
                                maxController: _firstMax,
                              ),
                              const SizedBox(height: 8),
                              NumberRangeInput(
                                label: 'Второе число:',
                                minController: _secondMin,
                                maxController: _secondMax,
                              ),
                              const Divider(),
                              Text('Типы заданий',
                                  style: textTheme.titleSmall),
                              SimpleMathTypeCheckboxes(
                                selected: _selectedTypes,
                                onChanged: (types) =>
                                    setState(() => _selectedTypes = types),
                              ),
                              const Divider(),
                              Row(
                                children: [
                                  Text('Количество заданий:',
                                      style: textTheme.bodyLarge),
                                  const SizedBox(width: 16),
                                  SizedBox(
                                    width: 80,
                                    child: TextField(
                                      controller: _countController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: colorScheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      CheckboxListTile(
                        title: Text('Чтение', style: textTheme.titleMedium),
                        value: _readingEnabled,
                        onChanged: (v) {
                          setState(() => _readingEnabled = v ?? false);
                          if (_readingEnabled) _ensureTopics();
                        },
                      ),
                      if (_readingEnabled) _buildReadingContent(textTheme),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: colorScheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      CheckboxListTile(
                        title: Text('Прописи', style: textTheme.titleMedium),
                        value: _propisiEnabled,
                        onChanged: (v) =>
                            setState(() => _propisiEnabled = v ?? false),
                      ),
                      if (_propisiEnabled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _propisiTextController,
                                maxLines: 5,
                                decoration: const InputDecoration(
                                  hintText: 'По одному слову/букве на строку\nДобавьте ... для пунктирного режима',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text('Размер шрифта:', style: textTheme.bodyLarge),
                                  const SizedBox(width: 16),
                                  SizedBox(
                                    width: 80,
                                    child: TextField(
                                      controller: _propisiFontSizeController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isGenerating ? null : _generate,
                    icon: const Icon(Icons.print),
                    label: const Text('Сгенерировать'),
                  ),
                ),
              ],
            ),
          ),
          if (_isGenerating)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
