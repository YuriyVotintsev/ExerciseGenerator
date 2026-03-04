import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/pdf_section.dart';
import 'ttf_centerline.dart';

class _DashedText extends pw.Widget {
  _DashedText({
    required this.text,
    required this.extractor,
    this.fontSize = 28,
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
    final paths = extractor.textCenterlines(
      text, fontSize, box!.x, box!.y + fontSize * 0.15,
    );
    final canvas = context.canvas;
    canvas
      ..saveContext()
      ..setLineWidth(0.8)
      ..setLineDashPattern([2, 2])
      ..setStrokeColor(PdfColors.grey700);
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

class PdfGenerator {
  static pw.Font? _regular;
  static pw.Font? _bold;
  static TtfCenterlineExtractor? _centerlineExtractor;

  static Future<(pw.Font, pw.Font, TtfCenterlineExtractor)>
      _loadFonts() async {
    _regular ??= await PdfGoogleFonts.robotoRegular();
    _bold ??= await PdfGoogleFonts.robotoBold();
    _centerlineExtractor ??= TtfCenterlineExtractor(
      await rootBundle.load('assets/fonts/Propisi.ttf'),
    );
    return (_regular!, _bold!, _centerlineExtractor!);
  }

  Future<Uint8List> generate(
    Map<String, List<PdfSection>> studentSections, {
    double fontSize = 16,
    String date = '',
  }) async {
    final (regular, bold, propisi) = await _loadFonts();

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
              }

              widgets.add(pw.SizedBox(height: 24));
            }

            widgets.add(
              _DashedText(
                text: name.isNotEmpty
                    ? 'Меня зовут $name'
                    : 'Меня зовут __________',
                extractor: propisi,
              ),
            );

            return widgets;
          },
        ),
      );
    }

    return doc.save();
  }
}
