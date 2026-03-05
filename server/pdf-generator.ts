import PDFDocument from 'pdfkit';
import { join } from 'path';
import { type SimpleMath, toDisplayString } from './math-generator';

const FONTS_DIR = join(process.cwd(), 'fonts');

export interface PropisiEntry {
  text: string;
  gray: boolean;
}

export interface PdfRequest {
  math?: {
    title: string;
    exercises: SimpleMath[];
  };
  reading?: {
    title: string;
    text: string;
  };
  propisi?: {
    title: string;
    entries: PropisiEntry[];
    fontSize: number;
  };
  students: string[];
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

  const names = req.students.length > 0 ? req.students : [''];
  const margin = 40;
  const pageWidth = 595.28; // A4
  const pageHeight = 841.89;
  const contentWidth = pageWidth - 2 * margin;
  const bottomLimit = pageHeight - margin;

  function ensureSpace(needed: number) {
    if (doc.y + needed > bottomLimit) {
      doc.addPage();
      doc.y = margin;
    }
  }

  for (let si = 0; si < names.length; si++) {
    if (si > 0) doc.addPage();
    const name = names[si];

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

    if (req.math) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(req.math.title, margin);
      doc.moveDown(0.5);

      const exercises = req.math.exercises;
      const halfCount = Math.ceil(exercises.length / 2);
      const lineHeight = req.fontSize * 1.8;

      doc.font('Roboto').fontSize(req.fontSize);
      for (let i = 0; i < halfCount; i++) {
        ensureSpace(lineHeight);
        const y = doc.y;
        const left = toDisplayString(exercises[i], i + 1);
        doc.text(left, margin, y, { width: contentWidth / 2, lineBreak: false });

        const rightIndex = i + halfCount;
        if (rightIndex < exercises.length) {
          const right = toDisplayString(exercises[rightIndex], rightIndex + 1);
          doc.text(right, margin + contentWidth / 2, y, {
            width: contentWidth / 2,
            lineBreak: false,
          });
        }
        doc.x = margin;
        doc.y = y + lineHeight;
      }
      doc.moveDown(1.5);
    }

    if (req.reading) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(req.reading.title, margin);
      doc.moveDown(0.5);
      doc.font('Roboto').fontSize(req.fontSize).text(req.reading.text, margin, doc.y, {
        width: contentWidth,
      });
      doc.moveDown(1.5);
    }

    if (req.propisi) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(req.propisi.title, margin);
      doc.moveDown(0.5);

      const fs = req.propisi.fontSize;
      const lineHeight = fs * 1.5;

      for (const entry of req.propisi.entries) {
        ensureSpace(lineHeight);
        const y = doc.y;

        if (entry.gray) {
          doc.font('Propisi').fontSize(fs);
          const wordWidth = doc.widthOfString(entry.text);
          const spaceWidth = doc.widthOfString(' ');
          if (wordWidth <= 0) continue;

          const totalRepeats = Math.max(
            1,
            Math.floor(contentWidth / (wordWidth + spaceWidth)),
          );
          let x = margin;

          for (let r = 0; r < totalRepeats && x + wordWidth <= pageWidth - margin; r++) {
            const t = totalRepeats > 1 ? r / (totalRepeats - 1) : 0;
            const gray = Math.round(180 + 55 * t);
            const hex = gray.toString(16).padStart(2, '0');
            doc.fillColor(`#${hex}${hex}${hex}`);
            doc.text(entry.text, x, y, { lineBreak: false });
            x += wordWidth + spaceWidth;
          }
          doc.fillColor('#000000');
        } else {
          doc.font('Propisi').fontSize(fs).fillColor('#000000');
          const textWidth = doc.widthOfString(entry.text);
          doc.text(entry.text, margin, y, { lineBreak: false });

          const lineY = y + fs * 0.85;
          doc
            .moveTo(margin + textWidth + 4, lineY)
            .lineTo(pageWidth - margin, lineY)
            .lineWidth(0.5)
            .stroke();
        }

        doc.x = margin;
        doc.y = y + lineHeight;
      }
      doc.moveDown(1.5);
    }
  }

  doc.end();

  return new Promise<Buffer>((resolve) => {
    doc.on('end', () => resolve(Buffer.concat(chunks)));
  });
}
