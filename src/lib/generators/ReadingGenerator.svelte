<script lang="ts" module>
  export type ReadingGeneratorApi = {
    validate(): string | null;
    buildBody(): any;
    getSettingsToSave(): Record<string, any>;
    resetTopics(): void;
  };
</script>

<script lang="ts">
  import * as api from '../api';

  let { settings }: { settings: Record<string, any> } = $props();

  let sentenceCount = $state('5');
  let hasTopics = $state(false);
  let isLoadingTopics = $state(false);

  $effect(() => {
    const key = settings.apiKey;
    if (key && !hasTopics && !isLoadingTopics) {
      ensureTopics();
    }
  });

  async function ensureTopics() {
    if (!settings.apiKey || isLoadingTopics) return;
    isLoadingTopics = true;
    try {
      const result = await api.ensureTopics();
      hasTopics = result.hasTopics ?? false;
    } catch {
      hasTopics = false;
    } finally {
      isLoadingTopics = false;
    }
  }

  export function validate(): string | null {
    if (!settings.apiKey) return 'Укажите API ключ в настройках';
    if (!hasTopics) return 'Темы для чтения не загружены';
    const sc = parseInt(sentenceCount);
    if (isNaN(sc) || sc < 1 || sc > 20) return 'Предложений: 1-20';
    return null;
  }

  export function buildBody(): any {
    return { sentenceCount: parseInt(sentenceCount) };
  }

  export function getSettingsToSave(): Record<string, any> {
    return {};
  }

  export function resetTopics() {
    hasTopics = false;
  }
</script>

{#if !settings.apiKey}
  <p class="hint">Укажите API ключ в настройках</p>
{:else if isLoadingTopics}
  <p class="loading">Загрузка тем...</p>
{:else if !hasTopics}
  <p class="hint">Темы для чтения не загружены</p>
{:else}
  <div class="range-row">
    <span>Количество предложений:</span>
    <input type="number" bind:value={sentenceCount} />
  </div>
{/if}
