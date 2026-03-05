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
