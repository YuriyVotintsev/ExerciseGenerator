import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../generators/addition_generator.dart';
import '../models/exercise.dart';
import '../services/pdf_generator.dart';
import '../widgets/exercise_type_checkboxes.dart';
import 'pdf_preview_screen.dart';
import '../widgets/number_range_input.dart';

class AdditionScreen extends StatefulWidget {
  const AdditionScreen({super.key});

  @override
  State<AdditionScreen> createState() => _AdditionScreenState();
}

class _AdditionScreenState extends State<AdditionScreen> {
  final _firstMin = TextEditingController(text: '1');
  final _firstMax = TextEditingController(text: '9');
  final _secondMin = TextEditingController(text: '1');
  final _secondMax = TextEditingController(text: '9');
  final _countController = TextEditingController(text: '20');
  final _fontSizeController = TextEditingController(text: '16');
  Set<ExerciseType> _selectedTypes = Set.from(ExerciseType.values);
  List<String> _students = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final fontSize = prefs.getDouble('fontSize');
    if (fontSize != null) {
      _fontSizeController.text = fontSize.toString();
    }
    setState(() {
      _students = prefs.getStringList('students') ?? [];
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final fontSize = double.tryParse(_fontSizeController.text);
    if (fontSize != null) {
      await prefs.setDouble('fontSize', fontSize);
    }
    await prefs.setStringList('students', _students);
  }

  @override
  void dispose() {
    _firstMin.dispose();
    _firstMax.dispose();
    _secondMin.dispose();
    _secondMax.dispose();
    _countController.dispose();
    _fontSizeController.dispose();
    super.dispose();
  }

  String? _validate() {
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
    if (count == null || count < 1 || count > 100) {
      return 'Количество заданий должно быть от 1 до 100';
    }
    return null;
  }

  void _showSettings() {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Настройки'),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Размер шрифта (pt): '),
                      SizedBox(
                        width: 80,
                        child: TextField(
                          controller: _fontSizeController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Список учеников:',
                    style: Theme.of(dialogContext).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            hintText: 'Имя ученика',
                            isDense: true,
                          ),
                          onSubmitted: (value) {
                            final name = value.trim();
                            if (name.isNotEmpty) {
                              setDialogState(() => _students.add(name));
                              nameController.clear();
                            }
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final name = nameController.text.trim();
                          if (name.isNotEmpty) {
                            setDialogState(() => _students.add(name));
                            nameController.clear();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _students.length; i++)
                    Row(
                      children: [
                        Expanded(child: Text(_students[i])),
                        IconButton(
                          icon: const Icon(Icons.remove, size: 20),
                          onPressed: () {
                            setDialogState(() => _students.removeAt(i));
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _saveSettings();
                setState(() {});
                Navigator.of(dialogContext).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  Future<String?> _pickDate() async {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));

    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Дата'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, _formatDate(now)),
            child: Text('Сегодня (${_formatDate(now)})'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, _formatDate(tomorrow)),
            child: Text('Завтра (${_formatDate(tomorrow)})'),
          ),
          SimpleDialogOption(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null && context.mounted) {
                Navigator.pop(context, _formatDate(picked));
              }
            },
            child: const Text('Другая дата...'),
          ),
        ],
      ),
    );
  }

  Future<void> _generate() async {
    final error = _validate();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    final date = await _pickDate();
    if (date == null || !mounted) return;

    final generator = AdditionGenerator();
    final firstMin = int.parse(_firstMin.text);
    final firstMax = int.parse(_firstMax.text);
    final secondMin = int.parse(_secondMin.text);
    final secondMax = int.parse(_secondMax.text);
    final count = int.parse(_countController.text);

    final studentExercises = <String, List<Exercise>>{};
    final names = _students.isEmpty ? [''] : _students;
    for (final name in names) {
      studentExercises[name] = generator.generate(
        firstMin: firstMin,
        firstMax: firstMax,
        secondMin: secondMin,
        secondMax: secondMax,
        types: _selectedTypes,
        count: count,
      );
    }

    final fontSize = double.tryParse(_fontSizeController.text) ?? 16;
    final pdfGen = PdfGenerator();

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          buildPdf: () => pdfGen.generate(
            studentExercises,
            fontSize: fontSize,
            date: date,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сложение — настройки'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NumberRangeInput(
                      label: 'Первое слагаемое:',
                      minController: _firstMin,
                      maxController: _firstMax,
                    ),
                    const SizedBox(height: 8),
                    NumberRangeInput(
                      label: 'Второе слагаемое:',
                      minController: _secondMin,
                      maxController: _secondMax,
                    ),
                    const Divider(),
                    Text('Типы заданий', style: textTheme.titleSmall),
                    ExerciseTypeCheckboxes(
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
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.print),
                label: const Text('Сгенерировать'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
