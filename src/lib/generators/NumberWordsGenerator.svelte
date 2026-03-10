<script lang="ts" module>
  export type NumberWordsGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
  };
</script>

<script lang="ts">
  let { settings }: { settings: Record<string, any> } = $props();

  let nwCount = $state('20');
  let nwScale = $state('100');

  let _init = false;
  $effect(() => {
    if (!_init && Object.keys(settings).length > 0) {
      _init = true;
      nwScale = settings.numberWordsScale || '100';
    }
  });

  export function validate(): string | null {
    const count = parseInt(nwCount);
    if (isNaN(count) || count < 1 || count > 100) return 'Количество заданий: 1-100';
    const sc = parseFloat(nwScale);
    if (isNaN(sc) || sc < 25 || sc > 500) return 'Масштаб: 25-500%';
    return null;
  }

  export function buildBody(): any {
    return {
      count: parseInt(nwCount),
      scale: parseFloat(nwScale),
    };
  }

  export function getSettingsToSave(): Record<string, any> {
    return { numberWordsScale: nwScale };
  }
</script>

<div class="range-row">
  <span>Количество заданий:</span>
  <input type="number" bind:value={nwCount} />
</div>
<div class="range-row">
  <span>Масштаб, %:</span>
  <input type="number" bind:value={nwScale} />
</div>
