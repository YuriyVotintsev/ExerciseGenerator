import { existsSync, mkdirSync, copyFileSync } from 'fs';

const FONTS_DIR = './fonts';
if (!existsSync(FONTS_DIR)) mkdirSync(FONTS_DIR, { recursive: true });

const downloads: Record<string, string> = {
  'Roboto-Regular.ttf':
    'https://github.com/googlefonts/roboto-2/raw/main/src/hinted/Roboto-Regular.ttf',
  'Roboto-Bold.ttf':
    'https://github.com/googlefonts/roboto-2/raw/main/src/hinted/Roboto-Bold.ttf',
};

for (const [name, url] of Object.entries(downloads)) {
  const path = `${FONTS_DIR}/${name}`;
  if (existsSync(path)) {
    console.log(`  ${name} already exists`);
    continue;
  }
  console.log(`Downloading ${name}...`);
  try {
    const resp = await fetch(url);
    if (resp.ok) {
      await Bun.write(path, resp);
      console.log(`  ${name} OK`);
    } else {
      console.error(`  Failed: ${resp.status}`);
    }
  } catch (e) {
    console.error(`  Failed: ${e}`);
  }
}

if (!existsSync(`${FONTS_DIR}/Propisi.ttf`) && existsSync('assets/fonts/Propisi.ttf')) {
  copyFileSync('assets/fonts/Propisi.ttf', `${FONTS_DIR}/Propisi.ttf`);
  console.log('  Copied Propisi.ttf');
}
