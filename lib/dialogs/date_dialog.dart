import 'package:flutter/material.dart';

String _formatDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d.$m.${date.year}';
}

Future<String?> pickExerciseDate(BuildContext context) {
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
