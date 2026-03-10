import MathGenerator from './MathGenerator.svelte';
import ReadingGenerator from './ReadingGenerator.svelte';
import PropisiGenerator from './PropisiGenerator.svelte';
import ComparisonGenerator from './ComparisonGenerator.svelte';
import SignGenerator from './SignGenerator.svelte';
import NumberWordsGenerator from './NumberWordsGenerator.svelte';

export const generators = [
  { id: 'math', label: 'Арифметика', component: MathGenerator, defaultEnabled: true },
  { id: 'reading', label: 'Чтение', component: ReadingGenerator, defaultEnabled: false },
  { id: 'propisi', label: 'Прописи', component: PropisiGenerator, defaultEnabled: false },
  { id: 'comparison', label: 'Сравнение', component: ComparisonGenerator, defaultEnabled: false },
  { id: 'sign', label: 'Вставь знак', component: SignGenerator, defaultEnabled: false },
  { id: 'numberWords', label: 'Запиши число', component: NumberWordsGenerator, defaultEnabled: false },
];
