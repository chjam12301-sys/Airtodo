const CHROME_PATH = process.env.CHROME_PATH || (process.platform === 'darwin' ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' : '/usr/local/bin/chromium');
const { chromium } = require('playwright');
const assert = require('node:assert/strict');

const BASE = process.env.TEST_BASE_URL || 'http://127.0.0.1:4173';

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: CHROME_PATH, args: ['--no-sandbox'] });
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, locale: 'zh-CN' });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push('pageerror: ' + e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push('console: ' + m.text()); });

  const unique = '冒烟待办 ' + Date.now();
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();
  assert.equal(await page.locator('.nav-btn').count(), 5);
  console.log('PASS smoke: initial NOW and five tabs');

  await page.locator('[data-action="composer-open"]').click();
  await page.waitForFunction(() => document.activeElement && document.activeElement.id === 'composer-input');
  await page.locator('#composer-input').blur();
  await page.locator('.composer').waitFor({ state: 'detached' });
  console.log('PASS smoke: empty composer collapses after focus leaves');

  await page.locator('[data-action="composer-open"]').click();
  await page.locator('#composer-input').fill(unique);
  assert.equal(await page.locator('#primary-action').getAttribute('data-action'), 'quick-save');
  await page.locator('#primary-action').click();
  await page.locator('[data-action="toast-action"]').click();
  await page.locator('#task-content').waitFor();
  assert.equal(await page.locator('#task-content').inputValue(), unique);
  await page.locator('[data-action="back"]').click();
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();
  await page.reload({ waitUntil: 'domcontentloaded' });
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();
  assert.ok(await page.getByText(unique, { exact: true }).count() >= 1);
  console.log('PASS smoke: quick create and reload persistence');

  assert.deepEqual(errors, []);
  console.log('PASS smoke: zero browser runtime errors');
  await browser.close();
})().catch(err => { console.error(err); process.exit(1); });