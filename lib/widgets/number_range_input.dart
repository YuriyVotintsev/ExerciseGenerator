import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NumberRangeInput extends StatelessWidget {
  final String label;
  final TextEditingController minController;
  final TextEditingController maxController;

  const NumberRangeInput({
    super.key,
    required this.label,
    required this.minController,
    required this.maxController,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 180, child: Text(label)),
        SizedBox(
          width: 80,
          child: TextField(
            controller: minController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'мин'),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('–'),
        ),
        SizedBox(
          width: 80,
          child: TextField(
            controller: maxController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'макс'),
          ),
        ),
      ],
    );
  }
}
