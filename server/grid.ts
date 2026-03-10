import { MM } from './generator-types';

export const MATH_CELL = 5 * MM;
export const PROPISI_CAPHEIGHT = 638;

export function cellFontSize(cellSize: number): number {
  return cellSize * 1000 / PROPISI_CAPHEIGHT;
}

export function drawCellGrid(
  doc: any, gx: number, gy: number, rows: number, cols: number, cellSize: number,
) {
  doc.save();
  doc.lineWidth(0.5).strokeColor('#CCCCCC');
  for (let r = 0; r <= rows; r++) {
    const ly = gy + r * cellSize;
    doc.moveTo(gx, ly).lineTo(gx + cols * cellSize, ly);
  }
  for (let c = 0; c <= cols; c++) {
    const lx = gx + c * cellSize;
    doc.moveTo(lx, gy).lineTo(lx, gy + rows * cellSize);
  }
  doc.stroke();
  doc.restore();
}

export function drawCharInCell(
  doc: any, ch: string, cellX: number, cellY: number, cellSize: number,
) {
  if (ch === '-') {
    const midY = cellY + cellSize / 2;
    const dashW = cellSize * 0.5;
    const midX = cellX + cellSize / 2;
    doc.save();
    doc.lineWidth(cellSize * 0.08).strokeColor('#000000');
    doc.moveTo(midX - dashW / 2, midY).lineTo(midX + dashW / 2, midY).stroke();
    doc.restore();
  } else {
    const charW = doc.widthOfString(ch);
    const cx = cellX + (cellSize - charW) / 2;
    doc.text(ch, cx, cellY + cellSize, { lineBreak: false });
  }
}

export function highlightCell(
  doc: any, cellX: number, cellY: number, cellSize: number,
) {
  doc.save();
  doc.strokeColor('#000000');
  doc.rect(cellX, cellY, cellSize, cellSize).stroke();
  doc.restore();
}
