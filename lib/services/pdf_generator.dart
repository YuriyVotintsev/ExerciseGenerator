import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/pdf_section.dart';
import 'ttf_centerline.dart';

class _SolidPlusRuledLine extends pw.Widget {
  _SolidPlusRuledLine({
    required this.text,
    required this.font,
    required this.extractor,
    required this.fontSize,
  });

  final String text;
  final pw.Font font;
  final TtfCenterlineExtractor extractor;
  final double fontSize;

  @override
  void layout(pw.Context context, pw.BoxConstraints constraints,
      {bool parentUsesSize = false}) {
    box = PdfRect(0, 0, constraints.maxWidth, fontSize * 1.5);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final canvas = context.canvas;
    final textW = extractor.textWidth(text, fontSize);
    final y = box!.y + fontSize * 0.15;

    canvas
      ..saveContext()
      ..setColor(PdfColors.black)
      ..drawString(font.getFont(context), fontSize, text, box!.x, y)
      ..setLineWidth(0.5)
      ..drawLine(box!.x + textW + 4, y, box!.x + box!.width, y)
      ..strokePath()
      ..restoreContext();
  }
}

class _ProgressiveDashedText extends pw.Widget {
  _ProgressiveDashedText({
    required this.text,
    required this.extractor,
    required this.fontSize,
  });

  final String text;
  final TtfCenterlineExtractor extractor;
  final double fontSize;

  @override
  void layout(pw.Context context, pw.BoxConstraints constraints,
      {bool parentUsesSize = false}) {
    box = PdfRect(0, 0, constraints.maxWidth, fontSize * 1.5);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final canvas = context.canvas;
    final wordW = extractor.textWidth(text, fontSize);
    if (wordW <= 0) return;

    final spaceW = extractor.textWidth(' ', fontSize);
    final stepW = wordW + spaceW;
    final repeatCount = (box!.width / stepW).floor().clamp(1, 999);
    final y = box!.y + fontSize * 0.15;

    for (var r = 0; r < repeatCount; r++) {
      final t = repeatCount > 1 ? r / (repeatCount - 1) : 0.0;
      const dashLen = 0.5;
      final gapLen = 1.0 + 5.0 * t;
      final xOffset = box!.x + r * stepW;

      final paths = extractor.textCenterlines(text, fontSize, xOffset, y);
      canvas
        ..saveContext()
        ..setLineWidth(0.8)
        ..setLineDashPattern([dashLen, gapLen])
        ..setStrokeColor(PdfColors.black);
      for (final path in paths) {
        if (path.length < 2) continue;
        canvas.moveTo(path.first.x, path.first.y);
        for (var i = 1; i < path.length; i++) {
          canvas.lineTo(path[i].x, path[i].y);
        }
        canvas.strokePath();
      }
      canvas.restoreContext();
    }
  }
}

class PdfGenerator {
  static pw.Font? _regular;
  static pw.Font? _bold;
  static pw.Font? _propisiFont;
  static TtfCenterlineExtractor? _centerlineExtractor;

  static Future<(pw.Font, pw.Font, pw.Font, TtfCenterlineExtractor)>
      _loadFonts() async {
    _regular ??= await PdfGoogleFonts.robotoRegular();
    _bold ??= await PdfGoogleFonts.robotoBold();
    if (_propisiFont == null) {
      final bytes = await rootBundle.load('assets/fonts/Propisi.ttf');
      _propisiFont = pw.Font.ttf(bytes);
      _centerlineExtractor = TtfCenterlineExtractor(bytes);
    }
    return (_regular!, _bold!, _propisiFont!, _centerlineExtractor!);
  }

  Future<Uint8List> generate(
    Map<String, List<PdfSection>> studentSections, {
    double fontSize = 16,
    String date = '',
  }) async {
    final (regular, bold, propisiFont, propisi) = await _loadFonts();

    final doc = pw.Document();
    final baseStyle = pw.TextStyle(font: regular, fontSize: fontSize);
    final headerStyle = pw.TextStyle(
      font: bold,
      fontSize: 24,
      fontWeight: pw.FontWeight.bold,
    );
    final nameStyle = pw.TextStyle(font: bold, fontSize: 18);
    final dateStyle = pw.TextStyle(font: regular, fontSize: 14);

    for (final entry in studentSections.entries) {
      final name = entry.key;
      final sections = entry.value;

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (context) => pw.Column(
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 120,
                    child: name.isNotEmpty
                        ? pw.Text(name, style: nameStyle)
                        : pw.SizedBox(),
                  ),
                  pw.Expanded(child: pw.SizedBox()),
                  pw.SizedBox(
                    width: 120,
                    child: date.isNotEmpty
                        ? pw.Align(
                            alignment: pw.Alignment.topRight,
                            child: pw.Text(date, style: dateStyle),
                          )
                        : pw.SizedBox(),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
            ],
          ),
          build: (context) {
            final widgets = <pw.Widget>[];

            for (final section in sections) {
              widgets.add(
                pw.Text(section.title, style: headerStyle),
              );
              widgets.add(pw.SizedBox(height: 12));

              switch (section) {
                case SimpleMathSection():
                  final exercises = section.exercises;
                  final halfCount = (exercises.length + 1) ~/ 2;
                  final rows = <pw.TableRow>[];
                  for (var i = 0; i < halfCount; i++) {
                    final rightIndex = i + halfCount;
                    rows.add(
                      pw.TableRow(children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 6),
                          child: pw.Text(
                            exercises[i].toDisplayString(i + 1),
                            style: baseStyle,
                          ),
                        ),
                        if (rightIndex < exercises.length)
                          pw.Padding(
                            padding:
                                const pw.EdgeInsets.symmetric(vertical: 6),
                            child: pw.Text(
                              exercises[rightIndex]
                                  .toDisplayString(rightIndex + 1),
                              style: baseStyle,
                            ),
                          )
                        else
                          pw.SizedBox(),
                      ]),
                    );
                  }
                  widgets.add(
                    pw.Table(
                      columnWidths: {
                        0: const pw.FlexColumnWidth(),
                        1: const pw.FlexColumnWidth(),
                      },
                      children: rows,
                    ),
                  );

                case ReadingSection():
                  widgets.add(pw.Text(section.text, style: baseStyle));

                case PropisiSection():
                  for (final e in section.entries) {
                    if (e.dashed) {
                      widgets.add(_ProgressiveDashedText(
                        text: e.text,
                        extractor: propisi,
                        fontSize: section.fontSize,
                      ));
                    } else {
                      widgets.add(_SolidPlusRuledLine(
                        text: e.text,
                        font: propisiFont,
                        extractor: propisi,
                        fontSize: section.fontSize,
                      ));
                    }
                  }
              }

              widgets.add(pw.SizedBox(height: 24));
            }

            return widgets;
          },
        ),
      );
    }

    return doc.save();
  }
}
