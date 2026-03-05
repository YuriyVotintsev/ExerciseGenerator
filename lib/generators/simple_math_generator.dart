import 'dart:math';

import '../models/simple_math.dart';

class SimpleMathGenerator {
  final Random _random = Random();

  List<SimpleMath> generate({
    required int firstMin,
    required int firstMax,
    required int secondMin,
    required int secondMax,
    required Set<SimpleMathType> types,
    required Set<MathOperation> operations,
    required int count,
    bool allowNegative = false,
  }) {
    final typeList = types.toList();
    final opList = operations.toList();
    return List.generate(count, (_) {
      var a = firstMin + _random.nextInt(firstMax - firstMin + 1);
      var b = secondMin + _random.nextInt(secondMax - secondMin + 1);
      final op = opList[_random.nextInt(opList.length)];
      if (op == MathOperation.subtraction && !allowNegative && a < b) {
        final temp = a;
        a = b;
        b = temp;
      }
      final type = typeList[_random.nextInt(typeList.length)];
      return SimpleMath(first: a, second: b, operation: op, type: type);
    });
  }
}
