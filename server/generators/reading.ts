import { existsSync, readFileSync, writeFileSync } from 'fs';
import { join } from 'path';
import type { Hono } from 'hono';
import type { PdfContext, GeneratorDefinition, GeneratorSection } from '../generator-types';
import { loadSettings } from '../storage';

const TOPICS_FILE = join(process.cwd(), 'data', 'topics.json');

export interface TopicData {
  topics: string[];
  generatedAt: string;
}

const REFRESH_DAYS = 7;

function loadTopics(): TopicData {
  if (!existsSync(TOPICS_FILE)) return { topics: [], generatedAt: '' };
  try {
    return JSON.parse(readFileSync(TOPICS_FILE, 'utf-8'));
  } catch {
    return { topics: [], generatedAt: '' };
  }
}

function saveTopics(data: TopicData): void {
  writeFileSync(TOPICS_FILE, JSON.stringify(data, null, 2), 'utf-8');
}

function topicsNeedRefresh(): boolean {
  const data = loadTopics();
  if (!data.generatedAt || data.topics.length === 0) return true;
  const age = Date.now() - new Date(data.generatedAt).getTime();
  return age >= REFRESH_DAYS * 24 * 60 * 60 * 1000;
}

function getRandomTopic(): string {
  const data = loadTopics();
  if (data.topics.length === 0) throw new Error('No topics available');
  return data.topics[Math.floor(Math.random() * data.topics.length)];
}

export class ClaudeApiError extends Error {
  constructor(public statusCode: number, message: string) {
    super(message);
  }
}

async function callClaude(apiKey: string, body: object): Promise<any> {
  const resp = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify(body),
  });

  const text = await resp.text();
  if (!text) {
    throw new ClaudeApiError(resp.status, `Empty response from Claude API (HTTP ${resp.status})`);
  }

  let data: any;
  try {
    data = JSON.parse(text);
  } catch {
    throw new ClaudeApiError(resp.status, `Invalid JSON from Claude API: ${text.slice(0, 200)}`);
  }

  if (!resp.ok) {
    throw new ClaudeApiError(resp.status, data?.error?.message ?? text.slice(0, 200));
  }

  return data;
}

async function generateReadingText(opts: {
  apiKey: string;
  sentenceCount: number;
  topic: string;
}): Promise<string> {
  const data = await callClaude(opts.apiKey, {
    model: 'claude-haiku-4-5-20251001',
    max_tokens: 300,
    temperature: 0.7,
    system:
      `Ты генератор текстов для чтения детьми 1 класса (6-7 лет, русский язык).\n\n` +
      `Правила:\n` +
      `- ${opts.sentenceCount} коротких предложений\n` +
      `- Никаких сложных или редких слов\n` +
      `- Предложения по 3-6 слов\n` +
      `- Один абзац, отсутствуют переносы строк, все в одну строчку\n` +
      `- Отвечай ТОЛЬКО текстом для чтения, без заголовков, пояснений и markdown`,
    messages: [
      { role: 'user', content: `Напиши текст для чтения по сюжету: ${opts.topic}` },
    ],
  });

  return (data.content as any[])[0].text as string;
}

async function fetchTopics(apiKey: string): Promise<string[]> {
  const data = await callClaude(apiKey, {
    model: 'claude-haiku-4-5-20251001',
    max_tokens: 8192,
    temperature: 1.0,
    system:
      'Ты генератор сюжетов для коротких текстов для чтения детьми 1 класса (6-7 лет, русский язык).\n\n' +
      'Правила для сюжетов:\n' +
      '- Каждый сюжет — одно предложение\n' +
      '- Конкретная ситуация с деталями, не абстракция\n' +
      '- Простые слова понятные ребёнку\n' +
      '- Никакого насилия, страхов, опасностей\n' +
      '- Разнообразие: дети, животные, семья, природа, школа, фантазия, профессии, транспорт, еда, праздники, погода, игры, путешествия\n\n',
    messages: [
      {
        role: 'user',
        content:
          'Сгенерируй 50 уникальных сюжетов для детских текстов. Нумеруй каждый. Не повторяйся. Каждый сюжет должен отличаться от остальных персонажами, местом и действием.',
      },
    ],
  });

  const text = (data.content as any[])[0].text as string;

  const numberedLine = /^\d+\.\s*/;
  const allTopics = text
    .split('\n')
    .map((line) => line.replace(numberedLine, '').trim())
    .filter((line) => line.length > 0);

  return allTopics.length > 10 ? allTopics.slice(10) : allTopics;
}

export const reading: GeneratorDefinition = {
  id: 'reading',

  async generate(body: any, settings: Record<string, any>): Promise<GeneratorSection> {
    if (!settings.apiKey) {
      const err = new ClaudeApiError(400, 'No API key configured');
      throw err;
    }

    const topic = getRandomTopic();
    const text = await generateReadingText({
      apiKey: settings.apiKey,
      sentenceCount: body.reading.sentenceCount,
      topic,
    });

    const fontSize = settings.fontSize;

    return {
      title: 'Чтение',
      render(ctx: PdfContext) {
        const { doc, margin, contentWidth } = ctx;

        doc.moveDown(0.5);
        doc.font('Roboto').fontSize(fontSize).text(text, margin, doc.y, {
          width: contentWidth,
        });
        doc.moveDown(1.5);
      },
    };
  },

  routes(app: Hono) {
    app.get('/api/topics', (c) => {
      const data = loadTopics();
      return c.json(data);
    });

    app.post('/api/topics/ensure', async (c) => {
      const settings = loadSettings();
      if (!settings.apiKey) return c.json({ error: 'No API key' }, 400);

      const data = loadTopics();
      if (data.topics.length > 0 && !topicsNeedRefresh()) {
        return c.json({ hasTopics: true, count: data.topics.length });
      }

      try {
        const topics = await fetchTopics(settings.apiKey);
        saveTopics({ topics, generatedAt: new Date().toISOString() });
        return c.json({ hasTopics: true, count: topics.length });
      } catch (e: any) {
        return c.json({ error: e.message }, 500);
      }
    });

    app.post('/api/topics/regenerate', async (c) => {
      const settings = loadSettings();
      if (!settings.apiKey) return c.json({ error: 'No API key' }, 400);

      try {
        const topics = await fetchTopics(settings.apiKey);
        saveTopics({ topics, generatedAt: new Date().toISOString() });
        return c.json({ count: topics.length });
      } catch (e: any) {
        return c.json({ error: e.message }, 500);
      }
    });
  },
};
