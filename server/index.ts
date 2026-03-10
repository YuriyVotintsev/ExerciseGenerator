import { Hono } from 'hono';
import { serveStatic } from 'hono/bun';
import { cors } from 'hono/cors';
import { existsSync } from 'fs';
import { generators } from './registry';
import { generatePdf } from './pdf-generator';
import { loadSettings, saveSettings } from './storage';
import type { GeneratorSection } from './generator-types';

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
  saveSettings({ ...current, ...body });
  return c.json({ ok: true });
});

generators.forEach(g => g.routes?.(app));

app.post('/api/generate', async (c) => {
  const body = await c.req.json();
  const settings = loadSettings();

  try {
    const students = settings.students.length > 0 ? settings.students : [''];
    const studentSections: Record<string, GeneratorSection[]> = {};

    for (const name of students) {
      const sections: GeneratorSection[] = [];

      for (const gen of generators) {
        if (body[gen.id]) {
          const section = await gen.generate(body, settings);
          sections.push(section);
        }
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
    if (e.statusCode) {
      return c.json({ error: e.message }, e.statusCode);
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
