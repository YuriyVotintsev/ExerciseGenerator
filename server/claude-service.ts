export class ClaudeApiError extends Error {
  constructor(public statusCode: number, message: string) {
    super(message);
  }
}

export async function generateReadingText(opts: {
  apiKey: string;
  sentenceCount: number;
  topic: string;
}): Promise<string> {
  const resp = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': opts.apiKey,
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify({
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
    }),
  });

  if (!resp.ok) {
    const body = await resp.json();
    const message = body?.error?.message ?? JSON.stringify(body);
    throw new ClaudeApiError(resp.status, message);
  }

  const body = await resp.json();
  return (body.content as any[])[0].text as string;
}

export async function fetchTopics(apiKey: string): Promise<string[]> {
  const resp = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify({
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
    }),
  });

  if (!resp.ok) {
    const body = await resp.json();
    const message = body?.error?.message ?? JSON.stringify(body);
    throw new ClaudeApiError(resp.status, message);
  }

  const body = await resp.json();
  const text = (body.content as any[])[0].text as string;

  const numberedLine = /^\d+\.\s*/;
  const allTopics = text
    .split('\n')
    .map((line) => line.replace(numberedLine, '').trim())
    .filter((line) => line.length > 0);

  return allTopics.length > 10 ? allTopics.slice(10) : allTopics;
}
