<script lang="ts" module>
  export type SignGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
  };
</script>

<script lang="ts">
  let { settings }: { settings: Record<string, any> } = $props();

  let rangeMin = $state('1');
  let rangeMax = $state('9');
  let allowNegative = $state(false);
  let signCount = $state('20');
  let signScale = $state('100');

  let _init = false;
  $effect(() => {
    if (!_init && Object.keys(settings).length > 0) {
      _init = true;
      signScale = settings.signScale || '100';
    }
  });

  export function validate(): string | null {
    const min = parseInt(rangeMin), max = parseInt(rangeMax);
    if (isNaN(min) || isNaN(max)) return 'Заполните диапазон чисел';
    if (min > max) return 'Мин. значение > макс.';
    const count = parseInt(signCount);
    if (isNaN(count) || count < 1 || count > 100) return 'Количество заданий: 1-100';
    const sc = parseFloat(signScale);
    if (isNaN(sc) || sc < 25 || sc > 500) return 'Масштаб: 25-500%';
    return null;
  }

  export function buildBody(): any {
    return {
      min: parseInt(rangeMin), max: parseInt(rangeMax),
      allowNegative,
      count: parseInt(signCount),
      scale: parseFloat(signScale),
    };
  }

  export function getSettingsToSave(): Record<string, any> {
    return { signScale };
  }
</script>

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
  <input type="number" bind:value={signCount} />
</div>
<div class="range-row">
  <span>Масштаб, %:</span>
  <input type="number" bind:value={signScale} />
</div>
