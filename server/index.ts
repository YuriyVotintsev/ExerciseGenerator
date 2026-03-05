import { Hono } from 'hono';
import { serveStatic } from 'hono/bun';
import { cors } from 'hono/cors';
import { existsSync } from 'fs';
import { generateMath, type MathOperation, type SimpleMathType } from './math-generator';
import { generateReadingText, fetchTopics, ClaudeApiError } from './claude-service';
import { generatePdf, type PropisiEntry } from './pdf-generator';
import {
  loadSettings,
  saveSettings,
  loadTopics,
  saveTopics,
  topicsNeedRefresh,
  getRandomTopic,
} from './storage';

const app = new Hono();
app.use('/api/*', cors());

app.onError((err, c) => {
  console.error('Server error:', err);
  return c.json({ error: err.message || String(err) }, 500);
});

app.get('/api/settings', (c) => {
  const s = loadSettings();
  return c.json({ ...s, apiKey: s.apiKey ? '***' : '' });
});

app.get('/api/settings/full', (c) => {
  return c.json(loadSettings());
});

app.put('/api/settings', async (c) => {
  const body = await c.req.json();
  const current = loadSettings();
  const updated = { ...current };
  if ('students' in body) updated.students = body.students;
  if ('fontSize' in body) updated.fontSize = body.fontSize;
  if ('apiKey' in body) updated.apiKey = body.apiKey;
  if ('propisiText' in body) updated.propisiText = body.propisiText;
  if ('propisiScale' in body) updated.propisiScale = body.propisiScale;
  if ('propisiSlantAngle' in body) updated.propisiSlantAngle = body.propisiSlantAngle;
  if ('propisiShear' in body) updated.propisiShear = body.propisiShear;
  if ('mathScale' in body) updated.mathScale = body.mathScale;
  saveSettings(updated);
  return c.json({ ok: true });
});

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

app.post('/api/generate', async (c) => {
  const body = await c.req.json();
  const settings = loadSettings();

  try {
    const students = settings.students.length > 0 ? settings.students : [''];
    const studentSections: Record<string, any> = {};

    for (const name of students) {
      const sections: any = {};

      if (body.math) {
        const exercises = generateMath({
          firstMin: body.math.firstMin,
          firstMax: body.math.firstMax,
          secondMin: body.math.secondMin,
          secondMax: body.math.secondMax,
          types: body.math.types as SimpleMathType[],
          operations: body.math.operations as MathOperation[],
          allowNegative: body.math.allowNegative ?? false,
          count: body.math.count,
        });

        const ops = body.math.operations as MathOperation[];
        const title =
          ops.length === 2
            ? 'Сложение и вычитание'
            : ops.includes('addition')
              ? 'Сложение'
              : 'Вычитание';
        sections.math = { title, exercises, scale: body.math.scale ?? 100 };
      }

      if (body.reading) {
        if (!settings.apiKey) return c.json({ error: 'No API key configured' }, 400);
        const topic = getRandomTopic();
        const text = await generateReadingText({
          apiKey: settings.apiKey,
          sentenceCount: body.reading.sentenceCount,
          topic,
        });
        sections.reading = { title: 'Чтение', text };
      }

      if (body.propisi) {
        const lines: string[] = body.propisi.text
          .split('\n')
          .filter((l: string) => l.trim().length > 0);
        const entries: PropisiEntry[] = lines.map((l: string) => {
          const trimmed = l.trim();
          const isGray = trimmed.endsWith('...');
          const text = isGray ? trimmed.slice(0, -3).trim() : trimmed;
          return { text, gray: isGray };
        });
        sections.propisi = {
          title: 'Прописи',
          entries,
          scale: body.propisi.scale ?? 100,
          slantAngle: body.propisi.slantAngle ?? 65,
          shear: body.propisi.shear ?? 0,
        };
      }

      studentSections[name] = sections;
    }

    const pdf = await generatePdf({
      studentSections,
      fontSize: settings.fontSize,
      date: body.date ?? '',
    });

    return new Response(pdf, {
      headers: {
        'Content-Type': 'application/pdf',
        'Content-Disposition': 'inline; filename="exercises.pdf"',
      },
    });
  } catch (e: any) {
    if (e instanceof ClaudeApiError) {
      return c.json({ error: `Claude API: ${e.message}` }, e.statusCode);
    }
    return c.json({ error: e.message }, 500);
  }
});

if (existsSync('./dist')) {
  app.use('/*', serveStatic({ root: './dist' }));
  app.get('*', serveStatic({ path: './dist/index.html' }));
}

const port = parseInt(process.env.PORT ?? '3001');
console.log(`Server running on http://localhost:${port}`);

export default {
  port,
  idleTimeout: 120,
  fetch: async (req: Request) => {
    try {
      return await app.fetch(req);
    } catch (e: any) {
      console.error('[srv] Unhandled error:', e);
      return Response.json({ error: e.message || String(e) }, { status: 500 });
    }
  },
};
