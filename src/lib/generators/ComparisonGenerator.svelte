<script lang="ts" module>
  export type ComparisonGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
  };
</script>

<script lang="ts">
  let { settings }: { settings: Record<string, any> } = $props();

  let leftNumber = $state(true);
  let leftSum = $state(false);
  let leftDifference = $state(false);

  let rightNumber = $state(true);
  let rightSum = $state(false);
  let rightDifference = $state(false);

  let rangeMin = $state('1');
  let rangeMax = $state('9');
  let allowNegative = $state(false);
  let compCount = $state('20');
  let compScale = $state('100');

  let _init = false;
  $effect(() => {
    if (!_init && Object.keys(settings).length > 0) {
      _init = true;
      compScale = settings.comparisonScale || '100';
    }
  });

  export function validate(): string | null {
    if (!leftNumber && !leftSum && !leftDifference)
      return 'Выберите хотя бы один тип для левой стороны';
    if (!rightNumber && !rightSum && !rightDifference)
      return 'Выберите хотя бы один тип для правой стороны';
    const min = parseInt(rangeMin), max = parseInt(rangeMax);
    if (isNaN(min) || isNaN(max)) return 'Заполните диапазон чисел';
    if (min > max) return 'Мин. значение > макс.';
    const count = parseInt(compCount);
    if (isNaN(count) || count < 1 || count > 100) return 'Количество заданий: 1-100';
    const sc = parseFloat(compScale);
    if (isNaN(sc) || sc < 25 || sc > 500) return 'Масштаб: 25-500%';
    return null;
  }

  export function buildBody(): any {
    const leftTypes: string[] = [];
    if (leftNumber) leftTypes.push('number');
    if (leftSum) leftTypes.push('sum');
    if (leftDifference) leftTypes.push('difference');
    const rightTypes: string[] = [];
    if (rightNumber) rightTypes.push('number');
    if (rightSum) rightTypes.push('sum');
    if (rightDifference) rightTypes.push('difference');
    return {
      leftTypes, rightTypes,
      min: parseInt(rangeMin), max: parseInt(rangeMax),
      allowNegative,
      count: parseInt(compCount),
      scale: parseFloat(compScale),
    };
  }

  export function getSettingsToSave(): Record<string, any> {
    return { comparisonScale: compScale };
  }
</script>

<h4>Левая сторона</h4>
<label><input type="checkbox" bind:checked={leftNumber} /> Число</label>
<label><input type="checkbox" bind:checked={leftSum} /> Сумма (+)</label>
<label><input type="checkbox" bind:checked={leftDifference} /> Разность (&minus;)</label>

<h4>Правая сторона</h4>
<label><input type="checkbox" bind:checked={rightNumber} /> Число</label>
<label><input type="checkbox" bind:checked={rightSum} /> Сумма (+)</label>
<label><input type="checkbox" bind:checked={rightDifference} /> Разность (&minus;)</label>

<hr />
<div class="range-row">
  <span>Диапазон чисел:</span>
  <input type="number" bind:value={rangeMin} /> &mdash;
  <input type="number" bind:value={rangeMax} />
</div>
<label>
  <input type="checkbox" bind:checked={allowNegative} />
  Разрешить отрицательные
</label>
<hr />
<div class="range-row">
  <span>Количество заданий:</span>
  <input type="number" bind:value={compCount} />
</div>
<div class="range-row">
  <span>Масштаб, %:</span>
  <input type="number" bind:value={compScale} />
</div>
