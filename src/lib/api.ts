export async function getSettingsFull() {
  const resp = await fetch('/api/settings/full');
  return resp.json();
}

export async function saveSettings(partial: Record<string, any>) {
  await fetch('/api/settings', {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(partial),
  });
}

export async function getTopics() {
  const resp = await fetch('/api/topics');
  return resp.json();
}

export async function ensureTopics() {
  const resp = await fetch('/api/topics/ensure', { method: 'POST' });
  return resp.json();
}

export async function regenerateTopics() {
  const resp = await fetch('/api/topics/regenerate', { method: 'POST' });
  return resp.json();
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
