import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/exercise.dart';

class PdfGenerator {
  Future<Uint8List> generate(
    List<Exercise> exercises, {
    double fontSize = 16,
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

    final halfCount = (exercises.length + 1) ~/ 2;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 20),
            child: pw.Text('Сложение', style: headerStyle),
          ),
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
                      exercises[rightIndex].toDisplayString(rightIndex + 1),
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

    return doc.save();
  }
}
