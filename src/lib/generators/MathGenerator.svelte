<script lang="ts" module>
  export type MathGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
  };
</script>

<script lang="ts">
  let { settings }: { settings: Record<string, any> } = $props();

  let firstMin = $state('1');
  let firstMax = $state('9');
  let secondMin = $state('1');
  let secondMax = $state('9');
  let mathCount = $state('20');
  let hideFirst = $state(true);
  let hideSecond = $state(true);
  let hideResult = $state(true);
  let opAddition = $state(true);
  let opSubtraction = $state(false);
  let allowNegative = $state(false);
  let mathScale = $state('100');

  let _init = false;
  $effect(() => {
    if (!_init && Object.keys(settings).length > 0) {
      _init = true;
      mathScale = settings.mathScale || '100';
    }
  });

  export function validate(): string | null {
    const fMin = parseInt(firstMin), fMax = parseInt(firstMax);
    const sMin = parseInt(secondMin), sMax = parseInt(secondMax);
    const count = parseInt(mathCount);
    if (isNaN(fMin) || isNaN(fMax) || isNaN(sMin) || isNaN(sMax))
      return 'Все поля диапазонов должны быть заполнены';
    if (fMin > fMax) return 'Мин. первого числа > макс.';
    if (sMin > sMax) return 'Мин. второго числа > макс.';
    if (!hideFirst && !hideSecond && !hideResult)
      return 'Выберите хотя бы один тип задания';
    if (!opAddition && !opSubtraction)
      return 'Выберите хотя бы одну операцию';
    if (isNaN(count) || count < 1 || count > 100)
      return 'Количество заданий: 1-100';
    const ms = parseFloat(mathScale);
    if (isNaN(ms) || ms < 25 || ms > 500) return 'Масштаб: 25-500%';
    return null;
  }

  export function buildBody(): any {
    const types: string[] = [];
    if (hideFirst) types.push('hideFirst');
    if (hideSecond) types.push('hideSecond');
    if (hideResult) types.push('hideResult');
    const operations: string[] = [];
    if (opAddition) operations.push('addition');
    if (opSubtraction) operations.push('subtraction');
    return {
      firstMin: parseInt(firstMin), firstMax: parseInt(firstMax),
      secondMin: parseInt(secondMin), secondMax: parseInt(secondMax),
      types, operations, allowNegative,
      count: parseInt(mathCount),
      scale: parseFloat(mathScale),
    };
  }

  export function getSettingsToSave(): Record<string, any> {
    return { mathScale };
  }
</script>

<h4>Операции</h4>
<label><input type="checkbox" bind:checked={opAddition} /> Сложение (+)</label>
<label><input type="checkbox" bind:checked={opSubtraction} /> Вычитание (&minus;)</label>
{#if opSubtraction}
  <label>
    <input type="checkbox" bind:checked={allowNegative} />
    Разрешить отрицательные
  </label>
{/if}
<hr />
<div class="range-row">
  <span>Первое число:</span>
  <input type="number" bind:value={firstMin} /> &mdash;
  <input type="number" bind:value={firstMax} />
</div>
<div class="range-row">
  <span>Второе число:</span>
  <input type="number" bind:value={secondMin} /> &mdash;
  <input type="number" bind:value={secondMax} />
</div>
<hr />
<h4>Типы заданий</h4>
<label><input type="checkbox" bind:checked={hideFirst} /> ___ &plusmn; b = c</label>
<label><input type="checkbox" bind:checked={hideSecond} /> a &plusmn; ___ = c</label>
<label><input type="checkbox" bind:checked={hideResult} /> a &plusmn; b = ___</label>
<hr />
<div class="range-row">
  <span>Количество заданий:</span>
  <input type="number" bind:value={mathCount} />
</div>
<div class="range-row">
  <span>Масштаб, %:</span>
  <input type="number" bind:value={mathScale} />
</div>
