enum SimpleMathType { hideFirst, hideSecond, hideSum }

class SimpleMath {
  final int first;
  final int second;
  final SimpleMathType type;

  SimpleMath({
    required this.first,
    required this.second,
    required this.type,
  });

  int get sum => first + second;

  String toDisplayString(int index) {
    final a = type == SimpleMathType.hideFirst ? '___' : '$first';
    final b = type == SimpleMathType.hideSecond ? '___' : '$second';
    final s = type == SimpleMathType.hideSum ? '___' : '$sum';
    return '$index)  $a + $b = $s';
  }
}
