import { type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';
import { MATH_CELL, drawCellGrid, drawCharInCell, cellFontSize, highlightCell } from '../grid';

const WORDS = [
  'ноль', 'один', 'два', 'три', 'четыре', 'пять', 'шесть', 'семь',
  'восемь', 'девять', 'десять', 'одиннадцать', 'двенадцать', 'тринадцать',
  'четырнадцать', 'пятнадцать', 'шестнадцать', 'семнадцать', 'восемнадцать',
  'девятнадцать', 'двадцать',
];

export interface NumberWordExercise {
  number: number;
  word: string;
}

function shuffle<T>(arr: T[]): T[] {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

export function generateNumberWordExercises(count: number): NumberWordExercise[] {
  const all = WORDS.map((word, i) => ({ number: i, word }));
  const results: NumberWordExercise[] = [];
  while (results.length < count) {
    const batch = shuffle(all);
    for (const ex of batch) {
      if (results.length >= count) break;
      results.push(ex);
    }
  }
  return results;
}

export function toCellTokens(ex: NumberWordExercise, index: number, wordCells: number): string[] {
  const cells: string[] = [];
  for (const ch of String(index)) cells.push(ch);
  cells.push(')');
  cells.push('');
  cells.push('W:' + ex.word);
  for (let i = 1; i < wordCells; i++) cells.push('');
  cells.push('=');
  cells.push('');
  const digits = ex.number >= 10 ? 2 : 1;
  for (let i = 0; i < digits; i++) cells.push('?');
  return cells;
}

export const numberWords: GeneratorDefinition = {
  id: 'numberWords',

  generate(body: any, _settings: Record<string, any>): GeneratorSection {
    const m = body.numberWords;
    const exercises = generateNumberWordExercises(m.count);
    const scale = (m.scale ?? 100) / 100;

    return {
      title: 'Запиши число',
      render(ctx: PdfContext) {
        const { doc, margin, contentWidth, bottomLimit } = ctx;

        doc.moveDown(0.5);

        const cell = MATH_CELL * scale;
        const fs = cellFontSize(cell);

        doc.font('Propisi').fontSize(fs);

        const halfCount = Math.ceil(exercises.length / 2);
        const hasRightCol = exercises.length > halfCount;

        const leftTokens: string[][] = [];
        const rightTokens: string[][] = [];
        for (let i = 0; i < halfCount; i++) {
          const wc = Math.ceil(doc.widthOfString(exercises[i].word) / cell);
          leftTokens.push(toCellTokens(exercises[i], i + 1, wc));
        }
        for (let i = halfCount; i < exercises.length; i++) {
          const wc = Math.ceil(doc.widthOfString(exercises[i].word) / cell);
          rightTokens.push(toCellTokens(exercises[i], i + 1, wc));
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

          for (let r = 0; r < exOnPage; r++) {
            const rowY = gridStartY + (pad + r * 2) * cell;

            function renderTokens(tokens: string[], colStart: number) {
              for (let c = 0; c < tokens.length; c++) {
                const tok = tokens[c];
                const cx = startX + (colStart + c) * cell;
                if (tok === '?') {
                  highlightCell(doc, cx, rowY, cell);
                } else if (tok.startsWith('W:')) {
                  const word = tok.slice(2);
                  doc.font('Propisi').fontSize(fs).fillColor('#000000');
                  doc.text(word, cx, rowY + cell, { lineBreak: false });
                } else if (tok) {
                  doc.font('Propisi').fontSize(fs).fillColor('#000000');
                  drawCharInCell(doc, tok, cx, rowY, cell);
                }
              }
            }

            renderTokens(leftTokens[rowIdx + r], pad);

            if (rowIdx + r < rightTokens.length) {
              renderTokens(rightTokens[rowIdx + r], pad + maxLeftCells + gapCells);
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
