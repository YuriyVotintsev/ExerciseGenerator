import PDFDocument from 'pdfkit';
import { join } from 'path';
import { type SimpleMath, toDisplayString } from './math-generator';

const FONTS_DIR = join(process.cwd(), 'fonts');

const MM = 72 / 25.4;
const PROPISI_STAN = 4 * MM;
const PROPISI_GAP = 8 * MM;
const PROPISI_SLANT_DEG = 65;
const PROPISI_SLANT_SPACING = 27 * MM;
const PROPISI_XHEIGHT = 327;

export interface PropisiEntry {
  text: string;
  gray: boolean;
}

export interface StudentSections {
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
    scale: number;
    slantAngle: number;
    shear: number;
  };
}

export interface PdfRequest {
  studentSections: Record<string, StudentSections>;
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

  function drawPropisiGrid(
    startY: number, numRows: number,
    stan: number, gap: number, slantSpacing: number, slantDeg: number,
  ) {
    const row = stan + gap;
    const gridBottom = startY + (numRows - 1) * row + stan;
    const slantTop = startY - gap;
    const slantBottom = gridBottom + gap;

    doc.save();
    doc.lineWidth(0.5).strokeColor('#999999');
    for (let i = 0; i < numRows; i++) {
      const y = startY + i * row;
      doc.moveTo(margin, y).lineTo(pageWidth - margin, y)
         .moveTo(margin, y + stan).lineTo(pageWidth - margin, y + stan);
    }
    doc.stroke();

    doc.save();
    doc.rect(margin, slantTop, contentWidth, slantBottom - slantTop).clip();
    const tanA = Math.tan((slantDeg * Math.PI) / 180);
    const h = slantBottom - slantTop;
    const dx = h / tanA;
    doc.lineWidth(0.3).strokeColor('#BBBBBB');
    for (let x = margin - dx; x <= pageWidth - margin; x += slantSpacing) {
      doc.moveTo(x, slantBottom).lineTo(x + dx, slantTop);
    }
    doc.stroke();
    doc.restore();
    doc.restore();
  }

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

    if (sections.math) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(sections.math.title, margin);
      doc.moveDown(0.5);

      const exercises = sections.math.exercises;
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

    if (sections.reading) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(sections.reading.title, margin);
      doc.moveDown(0.5);
      doc.font('Roboto').fontSize(req.fontSize).text(sections.reading.text, margin, doc.y, {
        width: contentWidth,
      });
      doc.moveDown(1.5);
    }

    if (sections.propisi) {
      ensureSpace(50);
      doc.font('Roboto-Bold').fontSize(24).text(sections.propisi.title, margin);
      doc.moveDown(0.5);

      const scale = sections.propisi.scale / 100;
      const stan = PROPISI_STAN * scale;
      const gap = PROPISI_GAP * scale;
      const row = stan + gap;
      const slantSpacing = PROPISI_SLANT_SPACING * scale;
      const slantDeg = sections.propisi.slantAngle;
      const fs = stan * 1000 / PROPISI_XHEIGHT;
      const shearX = -Math.tan(sections.propisi.shear * Math.PI / 180);

      function drawText(text: string, tx: number, ty: number) {
        if (shearX !== 0) {
          doc.save();
          doc.translate(tx, ty);
          doc.transform(1, 0, shearX, 1, 0, 0);
          doc.text(text, 0, 0, { lineBreak: false });
          doc.restore();
        } else {
          doc.text(text, tx, ty, { lineBreak: false });
        }
      }

      const allEntries = sections.propisi.entries;
      let idx = 0;

      while (idx < allEntries.length) {
        if (doc.y + stan > bottomLimit) {
          doc.addPage();
          doc.y = margin;
        }

        const availableSpace = bottomLimit - doc.y;
        const maxRows = Math.max(1, Math.floor((availableSpace + gap) / row));
        const rowsOnPage = Math.min(allEntries.length - idx, maxRows);

        drawPropisiGrid(doc.y, rowsOnPage, stan, gap, slantSpacing, slantDeg);

        for (let r = 0; r < rowsOnPage; r++) {
          const entry = allEntries[idx + r];
          const y = doc.y;

          if (entry.gray) {
            doc.font('Propisi').fontSize(fs);
            const wordWidth = doc.widthOfString(entry.text);
            const spaceWidth = doc.widthOfString(' ');
            if (wordWidth > 0) {
              const totalRepeats = Math.max(
                1,
                Math.floor(contentWidth / (wordWidth + spaceWidth)),
              );
              let x = margin;

              for (let rep = 0; rep < totalRepeats && x + wordWidth <= pageWidth - margin; rep++) {
                const t = totalRepeats > 1 ? rep / (totalRepeats - 1) : 0;
                const gray = Math.round(180 + 55 * t);
                const hex = gray.toString(16).padStart(2, '0');
                doc.fillColor(`#${hex}${hex}${hex}`);
                drawText(entry.text, x, y + stan);
                x += wordWidth + spaceWidth;
              }
              doc.fillColor('#000000');
            }
          } else {
            doc.font('Propisi').fontSize(fs).fillColor('#000000');
            drawText(entry.text, margin, y + stan);
          }

          doc.x = margin;
          doc.y = y + row;
        }

        idx += rowsOnPage;
        if (idx < allEntries.length) {
          doc.addPage();
          doc.y = margin;
        }
      }
      doc.moveDown(1.5);
    }
  }

  doc.end();

  return new Promise<Buffer>((resolve) => {
    doc.on('end', () => resolve(Buffer.concat(chunks)));
  });
}
