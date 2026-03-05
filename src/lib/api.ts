async function jsonOrThrow(resp: Response) {
  const text = await resp.text();
  if (!text) throw new Error(`Empty response (HTTP ${resp.status})`);
  const data = JSON.parse(text);
  if (!resp.ok) throw new Error(data.error || `HTTP ${resp.status}`);
  return data;
}

export async function getSettingsFull() {
  return jsonOrThrow(await fetch('/api/settings/full'));
}

export async function saveSettings(partial: Record<string, any>) {
  await fetch('/api/settings', {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(partial),
  });
}

export async function getTopics() {
  return jsonOrThrow(await fetch('/api/topics'));
}

export async function ensureTopics() {
  return jsonOrThrow(await fetch('/api/topics/ensure', { method: 'POST' }));
}

export async function regenerateTopics() {
  return jsonOrThrow(await fetch('/api/topics/regenerate', { method: 'POST' }));
}

export async function generatePdf(body: Record<string, any>): Promise<Blob> {
  const resp = await fetch('/api/generate', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (!resp.ok) {
    const err = await resp.json().catch(() => ({ error: `HTTP ${resp.status}` }));
    throw new Error(err.error || 'Generation failed');
  }
  return resp.blob();
}
