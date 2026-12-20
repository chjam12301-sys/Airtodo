const path = require('node:path');
const os = require('node:os');
const CHROME_PATH = process.env.CHROME_PATH || (process.platform === 'darwin' ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' : '/usr/local/bin/chromium');
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const BASE = process.env.TEST_BASE_URL || 'http://127.0.0.1:4173';
const KEY = 'airtodo.experience.v1';
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: CHROME_PATH, args: ['--no-sandbox'] });
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true, locale: 'zh-CN' });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
  await page.goto(BASE, { waitUntil: 'networkidle' });
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();

  // 1. Newer schema must be preserved and block writes.
  const newer = JSON.stringify({ schemaVersion: 2, marker: 'NEWER_SENTINEL', tasks: [] });
  await page.evaluate(({ KEY, newer }) => localStorage.setItem(KEY, newer), { KEY, newer });
  await page.reload({ waitUntil: 'networkidle' });
  await page.getByText('数据版本较新', { exact: true }).waitFor();
  await page.waitForTimeout(300);
  assert.equal(await page.evaluate(k => localStorage.getItem(k), KEY), newer);
  assert.equal(await page.locator('#composer-input').count(), 0);
  assert.equal(await page.evaluate(k => localStorage.getItem(k), KEY), newer);
  console.log('PASS newer schema is blocked and original data remains untouched');

  // 2. Explicit reset creates v1 demo and restores app.
  page.once('dialog', d => d.accept());
  await page.locator('[data-action="reset-incompatible"]').click();
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();
  const afterReset = await page.evaluate(k => JSON.parse(localStorage.getItem(k)), KEY);
  assert.equal(afterReset.schemaVersion, 1);
  assert.ok(Array.isArray(afterReset.tasks) && afterReset.tasks.length > 0);
  console.log('PASS explicit reset restores v1 after confirmation');

  // 3. Corrupt data must not be overwritten.
  const corrupt = '{broken-json';
  await page.evaluate(({ KEY, corrupt }) => localStorage.setItem(KEY, corrupt), { KEY, corrupt });
  await page.reload({ waitUntil: 'networkidle' });
  await page.getByText('原有数据无法读取', { exact: true }).waitFor();
  await page.waitForTimeout(300);
  assert.equal(await page.evaluate(k => localStorage.getItem(k), KEY), corrupt);
  assert.equal(await page.locator('[data-action="export-raw"]').count(), 1);
  console.log('PASS corrupt data is preserved and export is offered');

  // Reset corrupt so subsequent tests start clean.
  page.once('dialog', d => d.accept());
  await page.locator('[data-action="reset-incompatible"]').click();
  await page.getByRole('heading', { name: 'Now', exact: true }).waitFor();

  // 4. Persist failure rolls back in-memory object and reports failure.
  await page.evaluate(() => { window.__origSetItem = Storage.prototype.setItem; Storage.prototype.setItem = function () { throw new DOMException('quota', 'QuotaExceededError'); }; });
  const before = await page.evaluate(k => JSON.parse(localStorage.getItem(k)).tasks.length, KEY);
  const title = '存储失败不应保存 ' + Date.now();
  await page.locator('[data-action="composer-open"]').click();
  await page.locator('#composer-input').fill(title);
  await page.locator('#primary-action').click();
  await page.getByText('还没有保存，请检查浏览器存储权限', { exact: true }).waitFor();
  const after = await page.evaluate(k => JSON.parse(localStorage.getItem(k)).tasks.length, KEY);
  assert.equal(after, before);
  assert.equal(await page.locator('.task-card .task-title').filter({ hasText: title }).count(), 0);
  await page.evaluate(() => { Storage.prototype.setItem = window.__origSetItem; });
  console.log('PASS persist failure rolls back state and does not render full save');

  // 5. Storage access denial shows unavailable state and does not replace data.
  const blockedContext = await browser.newContext({ viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true });
  await blockedContext.addInitScript(() => { Storage.prototype.getItem = function () { throw new Error('denied'); }; });
  const blockedPage = await blockedContext.newPage();
  await blockedPage.goto(BASE, { waitUntil: 'networkidle' });
  await blockedPage.getByText('无法访问本机存储', { exact: true }).waitFor();
  assert.equal(await blockedPage.locator('[data-action="reset-incompatible"]').count(), 0);
  assert.equal(await blockedPage.locator('#composer-input').count(), 0);
  await blockedContext.close();
  console.log('PASS unavailable storage shows a blocking explanation without offering destructive reset');

  assert.deepEqual(errors, []);
  await browser.close();
})().catch(err => { console.error(err); process.exit(1); });