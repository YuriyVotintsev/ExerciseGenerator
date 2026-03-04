import 'package:flutter/material.dart';

import '../models/simple_math.dart';

class SimpleMathTypeCheckboxes extends StatelessWidget {
  final Set<SimpleMathType> selected;
  final ValueChanged<Set<SimpleMathType>> onChanged;

  const SimpleMathTypeCheckboxes({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const _labels = {
    SimpleMathType.hideFirst: 'Скрыть первое слагаемое (___ + b = c)',
    SimpleMathType.hideSecond: 'Скрыть второе слагаемое (a + ___ = c)',
    SimpleMathType.hideSum: 'Скрыть сумму (a + b = ___)',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: SimpleMathType.values.map((type) {
        return CheckboxListTile(
          title: Text(_labels[type]!),
          value: selected.contains(type),
          onChanged: (checked) {
            final updated = Set<SimpleMathType>.from(selected);
            if (checked == true) {
              updated.add(type);
            } else {
              updated.remove(type);
            }
            onChanged(updated);
          },
          controlAffinity: ListTileControlAffinity.leading,
          dense: true,
        );
      }).toList(),
    );
  }
}
