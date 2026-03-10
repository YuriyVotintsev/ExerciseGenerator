import MathGenerator from './MathGenerator.svelte';
import ReadingGenerator from './ReadingGenerator.svelte';
import PropisiGenerator from './PropisiGenerator.svelte';
import ComparisonGenerator from './ComparisonGenerator.svelte';

export const generators = [
  { id: 'math', label: 'Арифметика', component: MathGenerator, defaultEnabled: true },
  { id: 'reading', label: 'Чтение', component: ReadingGenerator, defaultEnabled: false },
  { id: 'propisi', label: 'Прописи', component: PropisiGenerator, defaultEnabled: false },
  { id: 'comparison', label: 'Сравнение', component: ComparisonGenerator, defaultEnabled: false },
];
