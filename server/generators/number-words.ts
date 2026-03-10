import { type PdfContext, type GeneratorDefinition, type GeneratorSection } from '../generator-types';
import { MATH_CELL, drawCellGrid, cellFontSize, highlightCell } from '../grid';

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
        const answerCells = 2;
        const rowHeight = cell * 2;

        const halfCount = Math.ceil(exercises.length / 2);
        const colWidth = contentWidth / 2;

        let rowIdx = 0;
        while (rowIdx < halfCount) {
          if (doc.y + rowHeight > bottomLimit) {
            doc.addPage();
            doc.y = margin;
          }

          const availRows = Math.max(1, Math.floor((bottomLimit - doc.y) / rowHeight));
          const exOnPage = Math.min(halfCount - rowIdx, availRows);
          const gridStartY = doc.y;

          for (let r = 0; r < exOnPage; r++) {
            const rowY = gridStartY + r * rowHeight;
            const idx = rowIdx + r;

            renderExercise(doc, exercises[idx], idx + 1, margin, rowY, cell, fs, answerCells);

            const rightIdx = idx + halfCount;
            if (rightIdx < exercises.length) {
              renderExercise(doc, exercises[rightIdx], rightIdx + 1, margin + colWidth, rowY, cell, fs, answerCells);
            }
          }

          doc.y = gridStartY + exOnPage * rowHeight;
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

function renderExercise(
  doc: any, ex: NumberWordExercise, index: number,
  x: number, y: number, cell: number, fs: number, answerCells: number,
) {
  const textFs = fs * 0.55;
  const label = `${index}) ${ex.word}  =`;

  doc.font('Roboto').fontSize(textFs).fillColor('#000000');
  const textW = doc.widthOfString(label);
  const textY = y + (cell - textFs) / 2;
  doc.text(label, x, textY, { lineBreak: false });

  const gridX = x + textW + cell * 0.5;
  drawCellGrid(doc, gridX, y, 1, answerCells, cell);
  for (let c = 0; c < answerCells; c++) {
    highlightCell(doc, gridX + c * cell, y, cell);
  }
}
