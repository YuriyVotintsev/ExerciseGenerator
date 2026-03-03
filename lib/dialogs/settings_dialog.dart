import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef SettingsResult = ({List<String> students, double fontSize});

Future<String?> _showAddStudentDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Новый ученик'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Имя ученика'),
        onSubmitted: (value) {
          final name = value.trim();
          if (name.isNotEmpty) Navigator.of(ctx).pop(name);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Отмена'),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) Navigator.of(ctx).pop(name);
          },
          child: const Text('Добавить'),
        ),
      ],
    ),
  );
}

Future<SettingsResult?> showSettingsDialog(
  BuildContext context, {
  required List<String> students,
  required double fontSize,
}) {
  final fontSizeController = TextEditingController(text: fontSize.toString());
  final editedStudents = List<String>.from(students);

  return showDialog<SettingsResult>(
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
                        controller: fontSizeController,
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
                for (var i = 0; i < editedStudents.length; i++)
                  Row(
                    children: [
                      Expanded(child: Text(editedStudents[i])),
                      IconButton(
                        icon: const Icon(Icons.remove, size: 20),
                        onPressed: () {
                          setDialogState(() => editedStudents.removeAt(i));
                        },
                      ),
                    ],
                  ),
                TextButton.icon(
                  onPressed: () async {
                    final name = await _showAddStudentDialog(dialogContext);
                    if (name != null && !editedStudents.contains(name)) {
                      setDialogState(() => editedStudents.add(name));
                    }
                  },
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Добавить'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              final fs =
                  double.tryParse(fontSizeController.text) ?? fontSize;
              Navigator.of(dialogContext).pop(
                (students: editedStudents, fontSize: fs),
              );
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}
