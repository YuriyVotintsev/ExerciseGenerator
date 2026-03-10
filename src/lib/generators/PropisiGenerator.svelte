<script lang="ts" module>
  export type PropisiGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
  };
</script>

<script lang="ts">
  let { settings }: { settings: Record<string, any> } = $props();

  let propisiText = $state('');
  let propisiScale = $state('100');
  let propisiSlantAngle = $state('65');
  let propisiShear = $state('0');

  let _init = false;
  $effect(() => {
    if (!_init && Object.keys(settings).length > 0) {
      _init = true;
      propisiText = settings.propisiText || '';
      propisiScale = settings.propisiScale || '100';
      propisiSlantAngle = settings.propisiSlantAngle || '65';
      propisiShear = settings.propisiShear || '0';
    }
  });

  export function validate(): string | null {
    if (!propisiText.split('\n').some((l) => l.trim()))
      return 'Введите текст для прописей';
    const sc = parseFloat(propisiScale);
    if (isNaN(sc) || sc < 25 || sc > 500) return 'Масштаб: 25-500%';
    const ang = parseFloat(propisiSlantAngle);
    if (isNaN(ang) || ang < 30 || ang > 89) return 'Угол линий: 30-89°';
    const sh = parseFloat(propisiShear);
    if (isNaN(sh) || sh < -30 || sh > 30) return 'Наклон шрифта: -30…30°';
    return null;
  }

  export function buildBody(): any {
    return {
      text: propisiText,
      scale: parseFloat(propisiScale),
      slantAngle: parseFloat(propisiSlantAngle),
      shear: parseFloat(propisiShear),
    };
  }

  export function getSettingsToSave(): Record<string, any> {
    return { propisiText, propisiScale, propisiSlantAngle, propisiShear };
  }
</script>

<textarea
  bind:value={propisiText}
  rows="5"
  placeholder="По одному слову/букве на строку&#10;Добавьте ... для серого режима"
></textarea>
<div class="range-row">
  <span>Масштаб, %:</span>
  <input type="number" bind:value={propisiScale} />
</div>
<div class="range-row">
  <span>Угол линий, °:</span>
  <input type="number" bind:value={propisiSlantAngle} />
</div>
<div class="range-row">
  <span>Наклон шрифта, °:</span>
  <input type="number" bind:value={propisiShear} />
</div>
