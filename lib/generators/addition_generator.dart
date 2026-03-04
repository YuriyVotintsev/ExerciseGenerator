import 'dart:math';

import '../models/simple_math.dart';

class AdditionGenerator {
  final Random _random = Random();

  List<SimpleMath> generate({
    required int firstMin,
    required int firstMax,
    required int secondMin,
    required int secondMax,
    required Set<SimpleMathType> types,
    required int count,
  }) {
    final typeList = types.toList();
    return List.generate(count, (_) {
      final a = firstMin + _random.nextInt(firstMax - firstMin + 1);
      final b = secondMin + _random.nextInt(secondMax - secondMin + 1);
      final type = typeList[_random.nextInt(typeList.length)];
      return SimpleMath(first: a, second: b, type: type);
    });
  }
}
