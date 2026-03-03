import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/exercise.dart';

class PdfGenerator {
  Future<Uint8List> generate(
    Map<String, List<Exercise>> studentExercises, {
    double fontSize = 16,
    String date = '',
  }) async {
    final regular = await PdfGoogleFonts.robotoRegular();
    final bold = await PdfGoogleFonts.robotoBold();

    final doc = pw.Document();
    final baseStyle = pw.TextStyle(font: regular, fontSize: fontSize);
    final headerStyle = pw.TextStyle(
      font: bold,
      fontSize: 24,
      fontWeight: pw.FontWeight.bold,
    );
    final nameStyle = pw.TextStyle(font: bold, fontSize: 18);
    final dateStyle = pw.TextStyle(font: regular, fontSize: 14);

    for (final entry in studentExercises.entries) {
      final name = entry.key;
      final exercises = entry.value;
      final halfCount = (exercises.length + 1) ~/ 2;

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
                  pw.Expanded(
                    child: pw.Center(
                      child: pw.Text('Сложение', style: headerStyle),
                    ),
                  ),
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
                      padding: const pw.EdgeInsets.symmetric(vertical: 6),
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
            return [
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(),
                  1: const pw.FlexColumnWidth(),
                },
                children: rows,
              ),
            ];
          },
        ),
      );
    }

    return doc.save();
  }
}
