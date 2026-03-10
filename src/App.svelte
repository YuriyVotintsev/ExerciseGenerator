<script lang="ts">
  import { onMount } from 'svelte';
  import * as api from './lib/api';
  import SettingsDialog from './lib/SettingsDialog.svelte';
  import DateDialog from './lib/DateDialog.svelte';
  import { generators } from './lib/generators/registry';

  let enabled = $state<Record<string, boolean>>(
    Object.fromEntries(generators.map(g => [g.id, g.defaultEnabled]))
  );
  let refs = $state<Record<string, any>>({});
  let settings = $state<Record<string, any>>({});

  let students = $state<string[]>([]);
  let fontSize = $state(16);
  let apiKey = $state('');

  let isGenerating = $state(false);
  let showSettings = $state(false);
  let showDatePicker = $state(false);
  let error = $state('');

  onMount(async () => {
    try {
      const s = await api.getSettingsFull();
      students = s.students;
      fontSize = s.fontSize;
      apiKey = s.apiKey;
      settings = s;
    } catch {}
  });

  $effect(() => {
    if (error) {
      const timer = setTimeout(() => (error = ''), 5000);
      return () => clearTimeout(timer);
    }
  });

  function validate(): string | null {
    const anyEnabled = generators.some(g => enabled[g.id]);
    if (!anyEnabled) return 'Выберите хотя бы один генератор';
    for (const g of generators) {
      if (enabled[g.id] && refs[g.id]) {
        const err = refs[g.id].validate();
        if (err) return err;
      }
    }
    return null;
  }

  function startGenerate() {
    const err = validate();
    if (err) { error = err; return; }
    showDatePicker = true;
  }

  async function generate(date: string) {
    showDatePicker = false;
    isGenerating = true;
    error = '';
    try {
      const settingsToSave: Record<string, any> = {};
      const body: Record<string, any> = { date };

      for (const g of generators) {
        if (enabled[g.id] && refs[g.id]) {
          body[g.id] = refs[g.id].buildBody();
          Object.assign(settingsToSave, refs[g.id].getSettingsToSave());
        }
      }

      await api.saveSettings(settingsToSave);

      const blob = await api.generatePdf(body);
      const url = URL.createObjectURL(blob);
      window.open(url, '_blank');
    } catch (e: any) {
      error = e.message || 'Ошибка генерации';
    } finally {
      isGenerating = false;
    }
  }

  function handleSettingsSave(s: { students: string[]; fontSize: number; apiKey: string }) {
    students = s.students;
    fontSize = s.fontSize;
    apiKey = s.apiKey;
    settings = { ...settings, ...s };
    showSettings = false;
    for (const g of generators) {
      if (refs[g.id]?.resetTopics) {
        refs[g.id].resetTopics();
      }
    }
  }
</script>

<header>
  <h1>Генератор заданий</h1>
  <button onclick={() => (showSettings = true)} title="Настройки">&#9881;</button>
</header>

<main>
  {#each generators as gen (gen.id)}
    <div class="card">
      <label class="card-header">
        <input type="checkbox" bind:checked={enabled[gen.id]} />
        <span>{gen.label}</span>
      </label>
      {#if enabled[gen.id]}
        <div class="card-body">
          <gen.component bind:this={refs[gen.id]} {settings} />
        </div>
      {/if}
    </div>
  {/each}

  <button class="generate-btn" onclick={startGenerate} disabled={isGenerating}>
    Сгенерировать
  </button>
</main>

{#if error}
  <!-- svelte-ignore a11y_click_events_have_key_events a11y_no_static_element_interactions -->
  <div class="toast" role="alert" onclick={() => (error = '')}>{error}</div>
{/if}

{#if isGenerating}
  <div class="overlay"><div class="spinner"></div></div>
{/if}

{#if showDatePicker}
  <DateDialog onselect={generate} onclose={() => (showDatePicker = false)} />
{/if}

{#if showSettings}
  <SettingsDialog
    initialStudents={students}
    initialFontSize={fontSize}
    initialApiKey={apiKey}
    onsave={handleSettingsSave}
    onclose={() => (showSettings = false)}
  />
{/if}
