<script lang="ts">
  let { onselect, onclose }: {
    onselect: (date: string) => void;
    onclose: () => void;
  } = $props();

  function fmt(d: Date): string {
    const dd = String(d.getDate()).padStart(2, '0');
    const mm = String(d.getMonth() + 1).padStart(2, '0');
    return `${dd}.${mm}.${d.getFullYear()}`;
  }

  const today = new Date();
  const tomorrow = new Date(today);
  tomorrow.setDate(tomorrow.getDate() + 1);

  let customDate = $state('');

  function selectCustom() {
    if (!customDate) return;
    const d = new Date(customDate);
    onselect(fmt(d));
  }
</script>

<div class="dialog-overlay" onclick={onclose} role="presentation">
  <!-- svelte-ignore a11y_click_events_have_key_events -->
  <div class="dialog" onclick={(e) => e.stopPropagation()} role="dialog" tabindex="-1">
    <h2>Дата</h2>
    <button class="date-option" onclick={() => onselect(fmt(today))}>
      Сегодня ({fmt(today)})
    </button>
    <button class="date-option" onclick={() => onselect(fmt(tomorrow))}>
      Завтра ({fmt(tomorrow)})
    </button>
    <div class="date-custom">
      <input type="date" bind:value={customDate} />
      <button onclick={selectCustom} disabled={!customDate}>Выбрать</button>
    </div>
  </div>
</div>
