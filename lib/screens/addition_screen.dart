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
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final fontSize = double.tryParse(_fontSizeController.text);
    if (fontSize != null) {
      await prefs.setDouble('fontSize', fontSize);
    }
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Настройки'),
        content: Row(
          mainAxisSize: MainAxisSize.min,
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
        actions: [
          TextButton(
            onPressed: () {
              _saveSettings();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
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

    final exercises = AdditionGenerator().generate(
      firstMin: int.parse(_firstMin.text),
      firstMax: int.parse(_firstMax.text),
      secondMin: int.parse(_secondMin.text),
      secondMax: int.parse(_secondMax.text),
      types: _selectedTypes,
      count: int.parse(_countController.text),
    );

    final fontSize = double.tryParse(_fontSizeController.text) ?? 16;
    final pdfGen = PdfGenerator();

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          buildPdf: () => pdfGen.generate(exercises, fontSize: fontSize),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сложение — настройки'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NumberRangeInput(
              label: 'Первое слагаемое:',
              minController: _firstMin,
              maxController: _firstMax,
            ),
            const SizedBox(height: 16),
            NumberRangeInput(
              label: 'Второе слагаемое:',
              minController: _secondMin,
              maxController: _secondMax,
            ),
            const SizedBox(height: 24),
            const Text(
              'Типы заданий:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            ExerciseTypeCheckboxes(
              selected: _selectedTypes,
              onChanged: (types) => setState(() => _selectedTypes = types),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Количество заданий: '),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Center(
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
