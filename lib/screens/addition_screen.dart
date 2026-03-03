import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dialogs/date_dialog.dart';
import '../dialogs/settings_dialog.dart';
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
  Set<ExerciseType> _selectedTypes = Set.from(ExerciseType.values);
  List<String> _students = [];
  double _fontSize = 16;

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
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fontSize', _fontSize);
    await prefs.setStringList('students', _students);
  }

  @override
  void dispose() {
    _firstMin.dispose();
    _firstMax.dispose();
    _secondMin.dispose();
    _secondMax.dispose();
    _countController.dispose();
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

  Future<void> _showSettings() async {
    final result = await showSettingsDialog(
      context,
      students: _students,
      fontSize: _fontSize,
    );
    if (result == null) return;
    setState(() {
      _students = result.students;
      _fontSize = result.fontSize;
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

    final pdfGen = PdfGenerator();

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          buildPdf: () => pdfGen.generate(
            studentExercises,
            fontSize: _fontSize,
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
