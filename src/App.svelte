<script lang="ts">
  import { onMount } from 'svelte';
  import * as api from './lib/api';
  import SettingsDialog from './lib/SettingsDialog.svelte';
  import DateDialog from './lib/DateDialog.svelte';

  let mathEnabled = $state(true);
  let readingEnabled = $state(false);
  let propisiEnabled = $state(false);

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

  let sentenceCount = $state('5');

  let propisiText = $state('');
  let propisiScale = $state('100');
  let propisiSlantAngle = $state('65');
  let propisiShear = $state('0');

  let students = $state<string[]>([]);
  let fontSize = $state(16);
  let apiKey = $state('');

  let hasTopics = $state(false);
  let isLoadingTopics = $state(false);

  let isGenerating = $state(false);
  let showSettings = $state(false);
  let showDatePicker = $state(false);
  let error = $state('');

  onMount(async () => {
    try {
      const [s, t] = await Promise.all([api.getSettingsFull(), api.getTopics()]);
      students = s.students;
      fontSize = s.fontSize;
      apiKey = s.apiKey;
      propisiText = s.propisiText || '';
      propisiScale = s.propisiScale || '100';
      propisiSlantAngle = s.propisiSlantAngle || '65';
      propisiShear = s.propisiShear || '0';
      mathScale = s.mathScale || '100';
      hasTopics = t.topics.length > 0;
    } catch {}
  });

  $effect(() => {
    if (error) {
      const timer = setTimeout(() => (error = ''), 5000);
      return () => clearTimeout(timer);
    }
  });

  $effect(() => {
    if (readingEnabled && apiKey && !hasTopics && !isLoadingTopics) {
      ensureTopics();
    }
  });

  async function ensureTopics() {
    if (!apiKey || isLoadingTopics) return;
    isLoadingTopics = true;
    try {
      const result = await api.ensureTopics();
      hasTopics = result.hasTopics ?? false;
    } catch {
      error = 'Не удалось загрузить темы';
    } finally {
      isLoadingTopics = false;
    }
  }

  function validate(): string | null {
    if (!mathEnabled && !readingEnabled && !propisiEnabled) {
      return 'Выберите хотя бы один генератор';
    }
    if (mathEnabled) {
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
    }
    if (readingEnabled) {
      if (!apiKey) return 'Укажите API ключ в настройках';
      if (!hasTopics) return 'Темы для чтения не загружены';
      const sc = parseInt(sentenceCount);
      if (isNaN(sc) || sc < 1 || sc > 20) return 'Предложений: 1-20';
    }
    if (propisiEnabled) {
      if (!propisiText.split('\n').some((l) => l.trim()))
        return 'Введите текст для прописей';
      const sc = parseFloat(propisiScale);
      if (isNaN(sc) || sc < 25 || sc > 500) return 'Масштаб: 25-500%';
      const ang = parseFloat(propisiSlantAngle);
      if (isNaN(ang) || ang < 30 || ang > 89) return 'Угол линий: 30-89°';
      const sh = parseFloat(propisiShear);
      if (isNaN(sh) || sh < -30 || sh > 30) return 'Наклон шрифта: -30…30°';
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
      await api.saveSettings({ propisiText, propisiScale, propisiSlantAngle, propisiShear, mathScale });

      const body: Record<string, any> = { date };

      if (mathEnabled) {
        const types: string[] = [];
        if (hideFirst) types.push('hideFirst');
        if (hideSecond) types.push('hideSecond');
        if (hideResult) types.push('hideResult');
        const operations: string[] = [];
        if (opAddition) operations.push('addition');
        if (opSubtraction) operations.push('subtraction');
        body.math = {
          firstMin: parseInt(firstMin), firstMax: parseInt(firstMax),
          secondMin: parseInt(secondMin), secondMax: parseInt(secondMax),
          types, operations, allowNegative,
          count: parseInt(mathCount),
          scale: parseFloat(mathScale),
        };
      }

      if (readingEnabled) {
        body.reading = { sentenceCount: parseInt(sentenceCount) };
      }

      if (propisiEnabled) {
        body.propisi = {
          text: propisiText,
          scale: parseFloat(propisiScale),
          slantAngle: parseFloat(propisiSlantAngle),
          shear: parseFloat(propisiShear),
        };
      }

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
    showSettings = false;
    hasTopics = false;
    if (readingEnabled && apiKey) ensureTopics();
  }
</script>

<header>
  <h1>Генератор заданий</h1>
  <button onclick={() => (showSettings = true)} title="Настройки">&#9881;</button>
</header>

<main>
  <div class="card">
    <label class="card-header">
      <input type="checkbox" bind:checked={mathEnabled} />
      <span>Арифметика</span>
    </label>
    {#if mathEnabled}
      <div class="card-body">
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
      </div>
    {/if}
  </div>

  <div class="card">
    <label class="card-header">
      <input type="checkbox" bind:checked={readingEnabled} />
      <span>Чтение</span>
    </label>
    {#if readingEnabled}
      <div class="card-body">
        {#if !apiKey}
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
      </div>
    {/if}
  </div>

  <div class="card">
    <label class="card-header">
      <input type="checkbox" bind:checked={propisiEnabled} />
      <span>Прописи</span>
    </label>
    {#if propisiEnabled}
      <div class="card-body">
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
      </div>
    {/if}
  </div>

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
