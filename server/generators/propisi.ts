import { MM, type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';

const PROPISI_STAN = 4 * MM;
const PROPISI_GAP = 8 * MM;
const PROPISI_SLANT_SPACING = 27 * MM;
const PROPISI_XHEIGHT = 327;

export interface PropisiEntry {
  text: string;
  gray: boolean;
}

export const propisi: GeneratorDefinition = {
  id: 'propisi',

  generate(body: any, _settings: Record<string, any>): GeneratorSection {
    const p = body.propisi;
    const lines: string[] = p.text
      .split('\n')
      .filter((l: string) => l.trim().length > 0);
    const entries: PropisiEntry[] = lines.map((l: string) => {
      const trimmed = l.trim();
      const isGray = trimmed.endsWith('...');
      const text = isGray ? trimmed.slice(0, -3).trim() : trimmed;
      return { text, gray: isGray };
    });

    const scale = (p.scale ?? 100) / 100;
    const slantAngle = p.slantAngle ?? 65;
    const shear = p.shear ?? 0;

    return {
      title: 'Прописи',
      render(ctx: PdfContext) {
        const { doc, margin, contentWidth, bottomLimit, pageWidth } = ctx;

        doc.moveDown(0.5);

        const stan = PROPISI_STAN * scale;
        const gap = PROPISI_GAP * scale;
        const row = stan + gap;
        const slantSpacing = PROPISI_SLANT_SPACING * scale;
        const slantDeg = slantAngle;
        const fs = stan * 1000 / PROPISI_XHEIGHT;
        const shearX = -Math.tan(shear * Math.PI / 180);

        function drawPropisiGrid(
          startY: number, numRows: number,
          gridStan: number, gridGap: number, gridSlantSpacing: number, gridSlantDeg: number,
        ) {
          const gridRow = gridStan + gridGap;
          const gridBottom = startY + (numRows - 1) * gridRow + gridStan;
          const slantTop = startY - gridGap;
          const slantBottom = gridBottom + gridGap;

          doc.save();
          doc.lineWidth(0.5).strokeColor('#999999');
          for (let i = 0; i < numRows; i++) {
            const y = startY + i * gridRow;
            doc.moveTo(margin, y).lineTo(pageWidth - margin, y)
               .moveTo(margin, y + gridStan).lineTo(pageWidth - margin, y + gridStan);
          }
          doc.stroke();

          doc.save();
          doc.rect(margin, slantTop, contentWidth, slantBottom - slantTop).clip();
          const tanA = Math.tan((gridSlantDeg * Math.PI) / 180);
          const h = slantBottom - slantTop;
          const dx = h / tanA;
          doc.lineWidth(0.3).strokeColor('#BBBBBB');
          for (let x = margin - dx; x <= pageWidth - margin; x += gridSlantSpacing) {
            doc.moveTo(x, slantBottom).lineTo(x + dx, slantTop);
          }
          doc.stroke();
          doc.restore();
          doc.restore();
        }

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

        let idx = 0;

        while (idx < entries.length) {
          if (doc.y + stan > bottomLimit) {
            doc.addPage();
            doc.y = margin;
          }

          const availableSpace = bottomLimit - doc.y;
          const maxRows = Math.max(1, Math.floor((availableSpace + gap) / row));
          const rowsOnPage = Math.min(entries.length - idx, maxRows);

          drawPropisiGrid(doc.y, rowsOnPage, stan, gap, slantSpacing, slantDeg);

          for (let r = 0; r < rowsOnPage; r++) {
            const entry = entries[idx + r];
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
          if (idx < entries.length) {
            doc.addPage();
            doc.y = margin;
          }
        }
        doc.moveDown(1.5);
      },
    };
  },
};
