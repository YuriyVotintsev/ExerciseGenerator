<script lang="ts">
  import * as api from './api';

  let {
    initialStudents = [],
    initialFontSize = 16,
    initialApiKey = '',
    onsave,
    onclose,
  }: {
    initialStudents: string[];
    initialFontSize: number;
    initialApiKey: string;
    onsave: (s: { students: string[]; fontSize: number; apiKey: string }) => void;
    onclose: () => void;
  } = $props();

  // svelte-ignore state_referenced_locally - intentional: captures initial value on mount
  let students = $state<string[]>([...initialStudents]);
  let fontSizeStr = $state(String(initialFontSize));
  let apiKeyStr = $state(initialApiKey);
  let newStudent = $state('');
  let isRegenerating = $state(false);
  let regenMessage = $state('');

  function addStudent() {
    const name = newStudent.trim();
    if (name && !students.includes(name)) {
      students = [...students, name];
      newStudent = '';
    }
  }

  function removeStudent(i: number) {
    students = students.filter((_, idx) => idx !== i);
  }

  async function regenerate() {
    if (isRegenerating || !apiKeyStr.trim()) return;
    isRegenerating = true;
    regenMessage = '';
    try {
      await api.saveSettings({ apiKey: apiKeyStr.trim() });
      const result = await api.regenerateTopics();
      if (result.error) {
        regenMessage = `Ошибка: ${result.error}`;
      } else {
        regenMessage = `Загружено тем: ${result.count}`;
      }
    } catch (e: any) {
      regenMessage = `Ошибка: ${e.message}`;
    } finally {
      isRegenerating = false;
    }
  }

  function save() {
    const fs = parseFloat(fontSizeStr) || initialFontSize;
    const result = { students, fontSize: fs, apiKey: apiKeyStr.trim() };
    api.saveSettings(result);
    onsave(result);
  }
</script>

<div class="dialog-overlay" onclick={onclose} role="presentation">
  <!-- svelte-ignore a11y_click_events_have_key_events -->
  <div class="dialog" onclick={(e) => e.stopPropagation()} role="dialog" tabindex="-1">
    <h2>Настройки</h2>

    <div class="field-row">
      <label for="settings-fontsize">Размер шрифта (pt):</label>
      <input id="settings-fontsize" type="number" bind:value={fontSizeStr} style="width:80px" />
    </div>

    <div class="field">
      <label for="settings-apikey">Claude API ключ</label>
      <input id="settings-apikey" type="password" bind:value={apiKeyStr} placeholder="sk-ant-..." />
    </div>

    <h3>Список ученик ов</h3>
    {#each students as student, i}
      <div class="student-row">
        <span>{student}</span>
        <button onclick={() => removeStudent(i)}>&#10005;</button>
      </div>
    {/each}
    <div class="add-student-row">
      <input
        bind:value={newStudent}
        placeholder="Имя"
        onkeydown={(e) => e.key === 'Enter' && addStudent()}
      />
      <button onclick={addStudent}>Добавить</button>
    </div>

    <h3>Темы для чтения</h3>
    <div class="topics-row">
      <button onclick={regenerate} disabled={isRegenerating || !apiKeyStr.trim()}>
        {isRegenerating ? 'Загр  ываузка...' : 'Перегенерировать'}
      </button>
      {#if regenMessage}<span class="regen-msg">{regenMessage}</span>{/if}
    </div>

    <div class="dialog-actions">
      <button onclick={onclose}>Отмена</button>
      <button class="primary" onclick={save}>OK</button>
    </div>
  </div>
</div>
