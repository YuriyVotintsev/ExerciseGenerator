enum ExerciseType { hideFirst, hideSecond, hideSum }

class Exercise {
  final int first;
  final int second;
  final int sum;
  final ExerciseType type;

  Exercise({
    required this.first,
    required this.second,
    required this.sum,
    required this.type,
  });

  String toDisplayString(int index) {
    final a = type == ExerciseType.hideFirst ? '___' : '$first';
    final b = type == ExerciseType.hideSecond ? '___' : '$second';
    final s = type == ExerciseType.hideSum ? '___' : '$sum';
    return '$index)  $a + $b = $s';
  }
}
