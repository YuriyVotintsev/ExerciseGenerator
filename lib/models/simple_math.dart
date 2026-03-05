enum MathOperation { addition, subtraction }

enum SimpleMathType { hideFirst, hideSecond, hideResult }

class SimpleMath {
  final int first;
  final int second;
  final MathOperation operation;
  final SimpleMathType type;

  SimpleMath({
    required this.first,
    required this.second,
    required this.operation,
    required this.type,
  });

  int get result {
    switch (operation) {
      case MathOperation.addition:
        return first + second;
      case MathOperation.subtraction:
        return first - second;
    }
  }

  String toDisplayString(int index) {
    final op = operation == MathOperation.addition ? '+' : '−';
    final a = type == SimpleMathType.hideFirst ? '___' : '$first';
    final b = type == SimpleMathType.hideSecond ? '___' : '$second';
    final r = type == SimpleMathType.hideResult ? '___' : '$result';
    return '$index)  $a $op $b = $r';
  }
}
