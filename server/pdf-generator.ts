import PDFDocument from 'pdfkit';
import { join } from 'path';
import { type SimpleMath, toCellTokens } from './math-generator';

const FONTS_DIR = join(process.cwd(), 'fonts');

const MM = 72 / 25.4;
const PROPISI_STAN = 4 * MM;
const PROPISI_GAP = 8 * MM;
const PROPISI_SLANT_DEG = 65;
const PROPISI_SLANT_SPACING = 27 * MM;
const PROPISI_XHEIGHT = 327;
const PROPISI_CAPHEIGHT = 638;
const MATH_CELL = 5 * MM;

export interface PropisiEntry {
  text: string;
  gray: boolean;
}

export interface StudentSections {
  math?: {
    title: string;
    exercises: SimpleMath[];
    scale: number;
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

      const mathScale = (sections.math.scale ?? 100) / 100;
      const cell = MATH_CELL * mathScale;
      const mathFs = cell * 1000 / PROPISI_CAPHEIGHT;

      const exercises = sections.math.exercises;
      const halfCount = Math.ceil(exercises.length / 2);
      const hasRightCol = exercises.length > halfCount;

      const leftTokens: string[][] = [];
      const rightTokens: string[][] = [];
      for (let i = 0; i < halfCount; i++) {
        leftTokens.push(toCellTokens(exercises[i], i + 1));
      }
      for (let i = halfCount; i < exercises.length; i++) {
        rightTokens.push(toCellTokens(exercises[i], i + 1));
      }

      const maxLeftCells = Math.max(...leftTokens.map(t => t.length));
      const maxRightCells = rightTokens.length > 0 ? Math.max(...rightTokens.map(t => t.length)) : 0;
      const gapCells = hasRightCol ? 3 : 0;
      const pad = 1;
      const contentCols = maxLeftCells + gapCells + maxRightCells;
      const totalCols = 2 * pad + contentCols;

      const gridWidth = totalCols * cell;
      const startX = gridWidth <= contentWidth
        ? margin + (contentWidth - gridWidth) / 2
        : margin;

      function drawMathGrid(
        gx: number, gy: number, rows: number, cols: number, sz: number,
      ) {
        doc.save();
        doc.lineWidth(0.5).strokeColor('#CCCCCC');
        for (let r = 0; r <= rows; r++) {
          const ly = gy + r * sz;
          doc.moveTo(gx, ly).lineTo(gx + cols * sz, ly);
        }
        for (let c = 0; c <= cols; c++) {
          const lx = gx + c * sz;
          doc.moveTo(lx, gy).lineTo(lx, gy + rows * sz);
        }
        doc.stroke();
        doc.restore();
      }

      let rowIdx = 0;
      while (rowIdx < halfCount) {
        if (doc.y + cell > bottomLimit) {
          doc.addPage();
          doc.y = margin;
        }

        const availableSpace = bottomLimit - doc.y;
        const availCellRows = Math.floor(availableSpace / cell);
        const maxEx = Math.max(1, Math.floor((availCellRows - 2 * pad + 1) / 2));
        const exOnPage = Math.min(halfCount - rowIdx, maxEx);
        const gridRows = 2 * pad + 2 * exOnPage - 1;
        const gridStartY = doc.y;

        drawMathGrid(startX, gridStartY, gridRows, totalCols, cell);

        function drawMathChar(ch: string, cellX: number, cellY: number) {
          if (ch === '-') {
            const midY = cellY + cell / 2;
            const dashW = cell * 0.5;
            const midX = cellX + cell / 2;
            doc.save();
            doc.lineWidth(cell * 0.08).strokeColor('#000000');
            doc.moveTo(midX - dashW / 2, midY).lineTo(midX + dashW / 2, midY).stroke();
            doc.restore();
          } else {
            const charW = doc.widthOfString(ch);
            const cx = cellX + (cell - charW) / 2;
            doc.text(ch, cx, cellY + cell, { lineBreak: false });
          }
        }

        doc.font('Propisi').fontSize(mathFs).fillColor('#000000');
        for (let r = 0; r < exOnPage; r++) {
          const rowY = gridStartY + (pad + r * 2) * cell;

          const left = leftTokens[rowIdx + r];
          for (let c = 0; c < left.length; c++) {
            if (left[c]) {
              drawMathChar(left[c], startX + (pad + c) * cell, rowY);
            }
          }

          if (rowIdx + r < rightTokens.length) {
            const right = rightTokens[rowIdx + r];
            const colOff = pad + maxLeftCells + gapCells;
            for (let c = 0; c < right.length; c++) {
              if (right[c]) {
                drawMathChar(right[c], startX + (colOff + c) * cell, rowY);
              }
            }
          }
        }

        doc.x = margin;
        doc.y = gridStartY + gridRows * cell;

        rowIdx += exOnPage;
        if (rowIdx < halfCount) {
          doc.addPage();
          doc.y = margin;
        }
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
