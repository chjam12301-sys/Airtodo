import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const htmlPath = path.join(root, 'index.html');
const html = fs.readFileSync(htmlPath, 'utf8');
const scriptMatch = html.match(/<script>([\s\S]*?)<\/script>/);
if (!scriptMatch) throw new Error('index.html is missing an inline script');

const tmpScript = path.join(os.tmpdir(), `airtodo-inline-${process.pid}.js`);
fs.writeFileSync(tmpScript, scriptMatch[1], 'utf8');
try {
  for (const file of [tmpScript, path.join(root, 'sw.js'), path.join(root, 'scripts', 'check.mjs')]) {
    const result = spawnSync(process.execPath, ['--check', file], { stdio: 'inherit' });
    if (result.status !== 0) process.exit(result.status);
  }
} finally {
  fs.rmSync(tmpScript, { force: true });
}

const manifest = JSON.parse(fs.readFileSync(path.join(root, 'manifest.webmanifest'), 'utf8'));
for (const icon of manifest.icons || []) {
  const iconPath = path.resolve(root, icon.src);
  if (!fs.existsSync(iconPath)) throw new Error(`Manifest icon missing: ${icon.src}`);
}
if (!manifest.start_url || !manifest.scope) throw new Error('Manifest start_url or scope missing');

const sw = fs.readFileSync(path.join(root, 'sw.js'), 'utf8');
if (!/airtodo-experience-v\d+\.\d+\.\d+/.test(sw)) throw new Error('Service Worker cache version missing');

console.log('PASS: inline script, Service Worker, manifest, icons, and scripts are valid');