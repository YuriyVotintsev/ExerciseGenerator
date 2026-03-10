import PDFDocument from 'pdfkit';
import { join } from 'path';
import type { PdfContext, GeneratorSection } from './generator-types';

const FONTS_DIR = join(process.cwd(), 'fonts');

export interface PdfRequest {
  studentSections: Record<string, GeneratorSection[]>;
  fontSize: number;
  date: string;
}

export async function generatePdf(req: PdfRequest): Promise<Buffer> {
  const doc = new PDFDocument({
    size: 'A4',
    margins: { top: 40, bottom: 40, left: 40, right: 40 },
  });

  doc.registerFont('Roboto', join(FONTS_DIR, 'Roboto-Regular.ttf'));
  doc.registerFont('Roboto-Bold', join(FONTS_DIR, 'Roboto-Bold.ttf'));
  doc.registerFont('Propisi', join(FONTS_DIR, 'Propisi.ttf'));

  const chunks: Buffer[] = [];
  doc.on('data', (chunk: Buffer) => chunks.push(chunk));

  const entries = Object.entries(req.studentSections);
  const margin = 40;
  const pageWidth = 595.28;
  const pageHeight = 841.89;
  const contentWidth = pageWidth - 2 * margin;
  const bottomLimit = pageHeight - margin;

  const ctx: PdfContext = {
    doc,
    margin,
    pageWidth,
    pageHeight,
    contentWidth,
    bottomLimit,
    fontsDir: FONTS_DIR,
    ensureSpace(needed: number) {
      if (doc.y + needed > bottomLimit) {
        doc.addPage();
        doc.y = margin;
      }
    },
  };

  for (let si = 0; si < entries.length; si++) {
    if (si > 0) doc.addPage();
    const [name, sections] = entries[si];

    if (name) {
      doc.font('Roboto-Bold').fontSize(18);
      doc.text(name, margin, margin, { width: 200 });
    }
    if (req.date) {
      doc.font('Roboto').fontSize(14);
      doc.text(req.date, pageWidth - margin - 120, margin, {
        width: 120,
        align: 'right',
      });
    }
    doc.x = margin;
    doc.y = margin + 40;

    for (const section of sections) {
      ctx.ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(section.title, margin);
      section.render(ctx);
    }
  }

  doc.end();

  return new Promise<Buffer>((resolve) => {
    doc.on('end', () => resolve(Buffer.concat(chunks)));
  });
}
