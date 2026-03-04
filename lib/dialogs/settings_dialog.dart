import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/topic_cache.dart';

typedef SettingsResult = ({List<String> students, double fontSize, String apiKey});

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
  required String apiKey,
  required TopicCache topicCache,
}) {
  final fontSizeController = TextEditingController(text: fontSize.toString());
  final apiKeyController = TextEditingController(text: apiKey);
  final editedStudents = List<String>.from(students);
  var isRegenerating = false;

  return showDialog<SettingsResult>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        return AlertDialog(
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
                  const SizedBox(height: 16),
                  TextField(
                    controller: apiKeyController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Claude API ключ',
                      hintText: 'sk-ant-...',
                    ),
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
                  const SizedBox(height: 24),
                  Text(
                    'Темы для чтения:',
                    style: Theme.of(dialogContext).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: isRegenerating
                            ? null
                            : () async {
                                final key = apiKeyController.text.trim();
                                if (key.isEmpty) {
                                  ScaffoldMessenger.of(dialogContext)
                                      .showSnackBar(
                                    const SnackBar(
                                        content: Text('Укажите API ключ')),
                                  );
                                  return;
                                }
                                setDialogState(() => isRegenerating = true);
                                try {
                                  await topicCache.regenerateTopics(
                                      apiKey: key);
                                  if (dialogContext.mounted) {
                                    ScaffoldMessenger.of(dialogContext)
                                        .showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'Загружено тем: ${topicCache.hasTopics ? "✓" : "0"}')),
                                    );
                                  }
                                } catch (e) {
                                  if (dialogContext.mounted) {
                                    ScaffoldMessenger.of(dialogContext)
                                        .showSnackBar(
                                      SnackBar(content: Text('Ошибка: $e')),
                                    );
                                  }
                                } finally {
                                  setDialogState(() => isRegenerating = false);
                                }
                              },
                        icon: isRegenerating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))
                            : const Icon(Icons.refresh, size: 20),
                        label: const Text('Перегенерировать'),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          showDialog(
                            context: dialogContext,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Темы для чтения'),
                              content: SizedBox(
                                width: 400,
                                height: 400,
                                child: topicCache.hasTopics
                                    ? ListView.builder(
                                        itemCount:
                                            topicCache.topics.length,
                                        itemBuilder: (_, i) => Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 2),
                                          child: Text(
                                              '${i + 1}. ${topicCache.topics[i]}'),
                                        ),
                                      )
                                    : const Center(
                                        child: Text(
                                            'Темы ещё не сгенерированы')),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('Закрыть'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.list, size: 20),
                        label: const Text('Просмотреть'),
                      ),
                    ],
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
                  (students: editedStudents, fontSize: fs, apiKey: apiKeyController.text.trim()),
                );
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    ),
  );
}
