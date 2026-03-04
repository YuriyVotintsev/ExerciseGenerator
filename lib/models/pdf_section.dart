import 'simple_math.dart';

sealed class PdfSection {
  String get title;
}

class SimpleMathSection extends PdfSection {
  @override
  final String title;
  final List<SimpleMath> exercises;
  SimpleMathSection({required this.title, required this.exercises});
}

class ReadingSection extends PdfSection {
  @override
  final String title;
  final String text;
  ReadingSection({required this.title, required this.text});
}

class PropisiEntry {
  final String text;
  final bool dashed;
  PropisiEntry({required this.text, required this.dashed});
}

class PropisiSection extends PdfSection {
  @override
  final String title;
  final List<PropisiEntry> entries;
  final double fontSize;
  PropisiSection({required this.title, required this.entries, required this.fontSize});
}
