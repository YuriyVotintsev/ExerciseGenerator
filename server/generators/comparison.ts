import { type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';
import { MATH_CELL, drawCellGrid, drawCharInCell, cellFontSize, highlightCell } from '../grid';

export type ComparisonSideType = 'number' | 'sum' | 'difference';

export interface ComparisonSide {
  type: ComparisonSideType;
  a: number;
  b?: number;
}

export interface ComparisonExercise {
  left: ComparisonSide;
  right: ComparisonSide;
  answer: '<' | '>' | '=';
}

function sideValue(side: ComparisonSide): number {
  if (side.type === 'sum') return side.a + side.b!;
  if (side.type === 'difference') return side.a - side.b!;
  return side.a;
}

function randInt(min: number, max: number): number {
  return min + Math.floor(Math.random() * (max - min + 1));
}

function pickRandom<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

function generateSide(
  type: ComparisonSideType, min: number, max: number, allowNegative: boolean,
): ComparisonSide {
  if (type === 'number') {
    return { type, a: randInt(min, max) };
  }
  let a = randInt(min, max);
  let b = randInt(min, max);
  if (type === 'difference' && !allowNegative && a < b) {
    [a, b] = [b, a];
  }
  return { type, a, b };
}

function generateSideWithValue(
  type: ComparisonSideType, target: number, min: number, max: number, allowNegative: boolean,
): ComparisonSide | null {
  if (type === 'number') {
    if (target >= min && target <= max) return { type, a: target };
    return null;
  }
  if (type === 'sum') {
    const bMin = Math.max(min, target - max);
    const bMax = Math.min(max, target - min);
    if (bMin > bMax) return null;
    const b = randInt(bMin, bMax);
    return { type, a: target - b, b };
  }
  // difference: a - b = target → a = target + b
  const bMin = Math.max(min, min - target);
  const bMax = Math.min(max, max - target);
  if (bMin > bMax) return null;
  const b = randInt(bMin, bMax);
  const a = target + b;
  if (a < min || a > max) return null;
  if (!allowNegative && a < b) return null;
  return { type, a, b };
}

export function generateComparisons(opts: {
  leftTypes: ComparisonSideType[];
  rightTypes: ComparisonSideType[];
  min: number;
  max: number;
  allowNegative: boolean;
  count: number;
}): ComparisonExercise[] {
  const results: ComparisonExercise[] = [];
  const answers: ('<' | '>' | '=')[] = ['<', '>', '='];

  for (let i = 0; i < opts.count; i++) {
    const targetAnswer = answers[i % 3];
    const leftType = pickRandom(opts.leftTypes);
    const rightType = pickRandom(opts.rightTypes);

    const left = generateSide(leftType, opts.min, opts.max, opts.allowNegative);
    const leftVal = sideValue(left);

    const maxDelta = Math.max(1, Math.ceil((opts.max - opts.min) / 3));

    let right: ComparisonSide | null = null;
    if (targetAnswer === '=') {
      right = generateSideWithValue(rightType, leftVal, opts.min, opts.max, opts.allowNegative);
    } else {
      const sign = targetAnswer === '<' ? 1 : -1;
      for (let d = 1; d <= maxDelta && !right; d++) {
        right = generateSideWithValue(rightType, leftVal + sign * d, opts.min, opts.max, opts.allowNegative);
      }
    }
    if (!right) {
      right = generateSide(rightType, opts.min, opts.max, opts.allowNegative);
    }

    const lv = sideValue(left);
    const rv = sideValue(right);
    const answer: '<' | '>' | '=' = lv < rv ? '<' : lv > rv ? '>' : '=';
    results.push({ left, right, answer });
  }

  return results;
}

function sideTokens(side: ComparisonSide): string[] {
  if (side.type === 'number') return [...String(side.a)];
  const op = side.type === 'sum' ? '+' : '-';
  return [...String(side.a), '', op, '', ...String(side.b!)];
}

export function toCellTokens(ex: ComparisonExercise, index: number): string[] {
  const cells: string[] = [];
  for (const ch of String(index)) cells.push(ch);
  cells.push(')');
  cells.push('');
  cells.push(...sideTokens(ex.left));
  cells.push('');
  cells.push('?');
  cells.push('');
  cells.push(...sideTokens(ex.right));
  return cells;
}

export const comparison: GeneratorDefinition = {
  id: 'comparison',

  generate(body: any, _settings: Record<string, any>): GeneratorSection {
    const m = body.comparison;
    const exercises = generateComparisons({
      leftTypes: m.leftTypes as ComparisonSideType[],
      rightTypes: m.rightTypes as ComparisonSideType[],
      min: m.min,
      max: m.max,
      allowNegative: m.allowNegative ?? false,
      count: m.count,
    });

    const scale = (m.scale ?? 100) / 100;

    return {
      title: 'Сравнение',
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
