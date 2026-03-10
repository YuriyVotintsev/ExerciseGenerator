import { type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';
import { MATH_CELL, drawCellGrid, drawCharInCell, cellFontSize, highlightCell } from '../grid';

export interface SignExercise {
  a: number;
  b: number;
  operation: '+' | '-';
  result: number;
}

function randInt(min: number, max: number): number {
  return min + Math.floor(Math.random() * (max - min + 1));
}

export function generateSignExercises(opts: {
  min: number;
  max: number;
  allowNegative: boolean;
  count: number;
}): SignExercise[] {
  const ops: ('+' | '-')[] = ['+', '-'];
  return Array.from({ length: opts.count }, (_, i) => {
    const operation = ops[i % 2];
    let a = randInt(opts.min, opts.max);
    let b = randInt(opts.min, opts.max);
    if (operation === '-' && !opts.allowNegative && a < b) {
      [a, b] = [b, a];
    }
    const result = operation === '+' ? a + b : a - b;
    return { a, b, operation, result };
  });
}

export function toCellTokens(ex: SignExercise, index: number): string[] {
  const cells: string[] = [];
  for (const ch of String(index)) cells.push(ch);
  cells.push(')');
  cells.push('');
  cells.push(...String(ex.a).split(''));
  cells.push('');
  cells.push('?');
  cells.push('');
  cells.push(...String(ex.b).split(''));
  cells.push('');
  cells.push('=');
  cells.push('');
  cells.push(...String(ex.result).split(''));
  return cells;
}

export const sign: GeneratorDefinition = {
  id: 'sign',

  generate(body: any, _settings: Record<string, any>): GeneratorSection {
    const m = body.sign;
    const exercises = generateSignExercises({
      min: m.min,
      max: m.max,
      allowNegative: m.allowNegative ?? false,
      count: m.count,
    });

    const scale = (m.scale ?? 100) / 100;

    return {
      title: 'Вставь знак',
      render(ctx: PdfContext) {
        const { doc, margin, contentWidth, bottomLimit } = ctx;

        doc.moveDown(0.5);

        const cell = MATH_CELL * scale;
        const fs = cellFontSize(cell);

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

          drawCellGrid(doc, startX, gridStartY, gridRows, totalCols, cell);

          doc.font('Propisi').fontSize(fs).fillColor('#000000');
          for (let r = 0; r < exOnPage; r++) {
            const rowY = gridStartY + (pad + r * 2) * cell;

            const left = leftTokens[rowIdx + r];
            for (let c = 0; c < left.length; c++) {
              const tok = left[c];
              const cx = startX + (pad + c) * cell;
              if (tok === '?') {
                highlightCell(doc, cx, rowY, cell);
              } else if (tok) {
                drawCharInCell(doc, tok, cx, rowY, cell);
              }
            }

            if (rowIdx + r < rightTokens.length) {
              const right = rightTokens[rowIdx + r];
              const colOff = pad + maxLeftCells + gapCells;
              for (let c = 0; c < right.length; c++) {
                const tok = right[c];
                const cx = startX + (colOff + c) * cell;
                if (tok === '?') {
                  highlightCell(doc, cx, rowY, cell);
                } else if (tok) {
                  drawCharInCell(doc, tok, cx, rowY, cell);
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
