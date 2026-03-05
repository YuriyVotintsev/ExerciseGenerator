import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'fs';
import { join } from 'path';

const DATA_DIR = join(process.cwd(), 'data');
const SETTINGS_FILE = join(DATA_DIR, 'settings.json');
const TOPICS_FILE = join(DATA_DIR, 'topics.json');

if (!existsSync(DATA_DIR)) mkdirSync(DATA_DIR, { recursive: true });

export interface Settings {
  students: string[];
  fontSize: number;
  apiKey: string;
  propisiText: string;
  propisiScale: string;
  propisiSlantAngle: string;
  propisiShear: string;
  mathScale: string;
}

export interface TopicData {
  topics: string[];
  generatedAt: string;
}

const REFRESH_DAYS = 7;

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
    propisiText: '',
    propisiScale: '100',
    propisiSlantAngle: '65',
    propisiShear: '0',
    mathScale: '100',
  });
}

export function saveSettings(s: Settings): void {
  writeJson(SETTINGS_FILE, s);
}

export function loadTopics(): TopicData {
  return readJson<TopicData>(TOPICS_FILE, { topics: [], generatedAt: '' });
}

export function saveTopics(data: TopicData): void {
  writeJson(TOPICS_FILE, data);
}

export function topicsNeedRefresh(): boolean {
  const data = loadTopics();
  if (!data.generatedAt || data.topics.length === 0) return true;
  const age = Date.now() - new Date(data.generatedAt).getTime();
  return age >= REFRESH_DAYS * 24 * 60 * 60 * 1000;
}

export function getRandomTopic(): string {
  const data = loadTopics();
  if (data.topics.length === 0) throw new Error('No topics available');
  return data.topics[Math.floor(Math.random() * data.topics.length)];
}
