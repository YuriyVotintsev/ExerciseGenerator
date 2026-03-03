import 'package:flutter/material.dart';

import '../models/exercise.dart';

class ExerciseTypeCheckboxes extends StatelessWidget {
  final Set<ExerciseType> selected;
  final ValueChanged<Set<ExerciseType>> onChanged;

  const ExerciseTypeCheckboxes({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const _labels = {
    ExerciseType.hideFirst: 'Скрыть первое слагаемое (___ + b = c)',
    ExerciseType.hideSecond: 'Скрыть второе слагаемое (a + ___ = c)',
    ExerciseType.hideSum: 'Скрыть сумму (a + b = ___)',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: ExerciseType.values.map((type) {
        return CheckboxListTile(
          title: Text(_labels[type]!),
          value: selected.contains(type),
          onChanged: (checked) {
            final updated = Set<ExerciseType>.from(selected);
            if (checked == true) {
              updated.add(type);
            } else {
              updated.remove(type);
            }
            onChanged(updated);
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
      }).toList(),
    );
  }
}
