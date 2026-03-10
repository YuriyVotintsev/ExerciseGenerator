import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'fs';
import { join } from 'path';

const DATA_DIR = join(process.cwd(), 'data');
const SETTINGS_FILE = join(DATA_DIR, 'settings.json');

if (!existsSync(DATA_DIR)) mkdirSync(DATA_DIR, { recursive: true });

export interface Settings {
  students: string[];
  fontSize: number;
  apiKey: string;
  [key: string]: any;
}

function readJson<T>(path: string, fallback: T): T {
  if (!existsSync(path)) return fallback;
  try {
    return JSON.parse(readFileSync(path, 'utf-8'));
  } catch {
    return fallback;
  }
}

function writeJson(path: string, data: unknown): void {
  writeFileSync(path, JSON.stringify(data, null, 2), 'utf-8');
}

export function loadSettings(): Settings {
  return readJson<Settings>(SETTINGS_FILE, {
    students: [],
    fontSize: 16,
    apiKey: '',
  });
}

export function saveSettings(s: Settings): void {
  writeJson(SETTINGS_FILE, s);
}
