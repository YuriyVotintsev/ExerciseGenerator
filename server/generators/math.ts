import { MM, type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';

const PROPISI_CAPHEIGHT = 638;
const MATH_CELL = 5 * MM;

export type MathOperation = 'addition' | 'subtraction';
export type SimpleMathType = 'hideFirst' | 'hideSecond' | 'hideResult';

export interface SimpleMath {
  first: number;
  second: number;
  operation: MathOperation;
  type: SimpleMathType;
}

export function getResult(ex: SimpleMath): number {
  return ex.operation === 'addition' ? ex.first + ex.second : ex.first - ex.second;
}

export function toDisplayString(ex: SimpleMath, index: number): string {
  const op = ex.operation === 'addition' ? '+' : '\u2212';
  const a = ex.type === 'hideFirst' ? '___' : String(ex.first);
  const b = ex.type === 'hideSecond' ? '___' : String(ex.second);
  const r = ex.type === 'hideResult' ? '___' : String(getResult(ex));
  return `${index})  ${a} ${op} ${b} = ${r}`;
}

export function toCellTokens(ex: SimpleMath, index: number): string[] {
  const op = ex.operation === 'addition' ? '+' : '-';
  const a = ex.type === 'hideFirst' ? [''] : [...String(ex.first)];
  const b = ex.type === 'hideSecond' ? [''] : [...String(ex.second)];
  const r = ex.type === 'hideResult' ? [''] : [...String(getResult(ex))];

  const cells: string[] = [];
  for (const ch of String(index)) cells.push(ch);
  cells.push(')');
  cells.push('');
  cells.push(...a);
  cells.push('');
  cells.push(op);
  cells.push('');
  cells.push(...b);
  cells.push('');
  cells.push('=');
  cells.push('');
  cells.push(...r);
  return cells;
}

export function generateMath(opts: {
  firstMin: number;
  firstMax: number;
  secondMin: number;
  secondMax: number;
  types: SimpleMathType[];
  operations: MathOperation[];
  allowNegative: boolean;
  count: number;
}): SimpleMath[] {
  return Array.from({ length: opts.count }, () => {
    let a = opts.firstMin + Math.floor(Math.random() * (opts.firstMax - opts.firstMin + 1));
    let b = opts.secondMin + Math.floor(Math.random() * (opts.secondMax - opts.secondMin + 1));
    const op = opts.operations[Math.floor(Math.random() * opts.operations.length)];
    if (op === 'subtraction' && !opts.allowNegative && a < b) {
      [a, b] = [b, a];
    }
    const type = opts.types[Math.floor(Math.random() * opts.types.length)];
    return { first: a, second: b, operation: op, type };
  });
}

export const math: GeneratorDefinition = {
  id: 'math',

  generate(body: any, _settings: Record<string, any>): GeneratorSection {
    const m = body.math;
    const exercises = generateMath({
      firstMin: m.firstMin,
      firstMax: m.firstMax,
      secondMin: m.secondMin,
      secondMax: m.secondMax,
      types: m.types as SimpleMathType[],
      operations: m.operations as MathOperation[],
      allowNegative: m.allowNegative ?? false,
      count: m.count,
    });

    const ops = m.operations as MathOperation[];
    const title =
      ops.length === 2
        ? 'Сложение и вычитание'
        : ops.includes('addition')
          ? 'Сложение'
          : 'Вычитание';

    const scale = (m.scale ?? 100) / 100;

    return {
      title,
      render(ctx: PdfContext) {
        const { doc, margin, contentWidth, bottomLimit } = ctx;
        const pageWidth = ctx.pageWidth;

        doc.moveDown(0.5);

        const cell = MATH_CELL * scale;
        const mathFs = cell * 1000 / PROPISI_CAPHEIGHT;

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
      },
    };
  },
};
