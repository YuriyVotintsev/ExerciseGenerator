import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class PdfPreviewScreen extends StatefulWidget {
  final Future<Uint8List> Function() buildPdf;

  const PdfPreviewScreen({super.key, required this.buildPdf});

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  late final Future<Uint8List> _pdfFuture = widget.buildPdf();
  double _lastGoodMaxWidth = 400;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Предпросмотр'),
      ),
      body: FutureBuilder<Uint8List>(
        future: _pdfFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Ошибка генерации PDF:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final pdfBytes = snapshot.data!;

          return LayoutBuilder(
            builder: (context, constraints) {
              const a4Ratio = 210 / 297;
              const pageMargin = 8.0 * 2;
              final maxWidth =
                  (constraints.maxHeight - pageMargin) * a4Ratio;
              final tooSmall = maxWidth < 100;
              final effectiveMaxWidth =
                  tooSmall ? _lastGoodMaxWidth : maxWidth;

              if (!tooSmall && maxWidth != _lastGoodMaxWidth) {
                SchedulerBinding.instance.addPostFrameCallback((_) {
                  _lastGoodMaxWidth = maxWidth;
                });
              }

              return Visibility(
                visible: !tooSmall,
                maintainState: true,
                maintainSize: false,
                maintainAnimation: true,
                child: PdfPreview(
                  build: (_) async => pdfBytes,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  pdfFileName: 'Сложение.pdf',
                  initialPageFormat: PdfPageFormat.a4,
                  maxPageWidth: effectiveMaxWidth,
                  shouldRepaint: false,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
