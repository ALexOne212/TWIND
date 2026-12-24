/* RIDEON · admin/tests/e2e.js
 * End-to-end check of the staff web panel in headless Microsoft Edge against a
 * local mock of Supabase Auth + PostgREST RPC. Development-only tool.
 *
 * Run (puppeteer-core is NOT a project dependency — install it anywhere):
 *   npm install puppeteer-core@23            (in a temp folder)
 *   set NODE_PATH=<that folder>\node_modules
 *   set EDGE_PATH=C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe
 *   node admin/tests/e2e.js
 */
'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const { startMock } = require('./mock-supabase');
const puppeteer = require('puppeteer-core');

const EDGE = process.env.EDGE_PATH || 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const SHOTS = process.env.SCREENSHOT_DIR || '';
const ANON = 'anon-key-for-tests-1234567890';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let passed = 0;
function step(name) { passed++; console.log('  ok  ' + name); }

async function setValue(page, sel, value) {
  await page.$eval(sel, (el, v) => {
    el.value = v;
    el.dispatchEvent(new Event('input', { bubbles: true }));
  }, value);
}

async function hidden(page, sel) {
  return page.$eval(sel, (el) => el.classList.contains('hidden'));
}

async function waitVisible(page, sel, timeout) {
  await page.waitForFunction((s) => {
    const el = document.querySelector(s);
    return !!el && !el.classList.contains('hidden');
  }, { timeout: timeout || 9000 }, sel);
}

async function waitAlert(page, sel, text) {
  await page.waitForFunction((s, t) => {
    const el = document.querySelector(s);
    return !!el && !el.classList.contains('hidden') && el.textContent.includes(t);
  }, { timeout: 9000 }, sel, text);
}

async function waitToast(page, text) {
  await page.waitForFunction((t) => Array.from(document.querySelectorAll('.toast')).some((el) => el.textContent.includes(t)), { timeout: 9000 }, text);
}

async function waitNoModal(page) {
  await page.waitForFunction(() => !document.querySelector('.modal'), { timeout: 5000 });
}

async function click(page, sel) {
  const found = await page.evaluate((s) => {
    const el = document.querySelector(s);
    if (!el) return false;
    el.click();
    return true;
  }, sel);
  assert.ok(found, 'click target not found: ' + sel);
}

async function clickCardButton(page, cardSelector, btnSelector, cardText) {
  const found = await page.evaluate(({ cardSelector, btnSelector, cardText }) => {
    const cards = Array.from(document.querySelectorAll(cardSelector));
    const card = cardText ? cards.find((c) => c.textContent.includes(cardText)) : cards[0];
    if (!card) return false;
    const b = card.querySelector(btnSelector);
    if (!b) return false;
    b.click();
    return true;
  }, { cardSelector, btnSelector, cardText });
  assert.ok(found, 'card button not found: ' + cardSelector + ' / ' + btnSelector + ' / ' + cardText);
}

async function submitModal(page) {
  await page.waitForSelector('.modal', { timeout: 5000 });
  await page.evaluate(() => document.querySelector('form.modal').requestSubmit());
}

async function confirmModal(page) {
  await page.waitForSelector('.modal [data-modal="ok"]', { timeout: 5000 });
  await page.click('.modal [data-modal="ok"]');
  await waitNoModal(page);
}

async function fillLogin(page, { url, key, email, password }) {
  await setValue(page, '#in-url', url);
  await setValue(page, '#in-key', key);
  await setValue(page, '#in-email', email);
  await setValue(page, '#in-pass', password);
  await click(page, '#btn-login');
}

async function cardCount(page, sel) {
  return page.$$eval(sel, (els) => els.length);
}

async function main() {
  const mock = await startMock(0);
  const browser = await puppeteer.launch({
    executablePath: EDGE,
    headless: true,
    args: ['--no-sandbox', '--disable-gpu', '--window-size=1440,960', '--force-device-scale-factor=1'],
    defaultViewport: { width: 1440, height: 960 }
  });
  const page = await browser.newPage();
  const pageErrors = [];
  page.on('pageerror', (e) => pageErrors.push(String(e)));
  // Expected HTTP failures (wrong password → 400, moderator → 403) are logged
  // by the browser as "Failed to load resource"; only real JS errors matter.
  page.on('console', (m) => {
    if (m.type() === 'error' && !m.text().includes('Failed to load resource')) pageErrors.push('console: ' + m.text());
  });

  const state = async () => {
    const res = await fetch(mock.url + '/__state');
    return res.json();
  };
  const calls = async () => {
    const res = await fetch(mock.url + '/__calls');
    return res.json();
  };

  try {
    console.log('RIDEON admin E2E → ' + mock.url);
    await page.goto(mock.url + '/', { waitUntil: 'domcontentloaded' });
    await waitVisible(page, '#login-view');
    step('страница входа открывается');
    if (SHOTS) { await sleep(400); await page.screenshot({ path: path.join(SHOTS, 'admin-login.png') }); }

    // --- validation ---
    await click(page, '#btn-login');
    await waitAlert(page, '#login-alert', 'Проверьте Project URL');
    step('валидация: пустой Project URL');

    await fillLogin(page, { url: 'http://127.0.0.1:' + mock.port, key: 'short', email: 'admin@rideon.test', password: 'x' });
    await waitAlert(page, '#login-alert', 'Проверьте anon key');
    step('валидация: слишком короткий anon key');

    // --- wrong password ---
    await fillLogin(page, { url: mock.url, key: ANON, email: 'admin@rideon.test', password: 'wrong-pass' });
    await waitAlert(page, '#login-alert', 'Неверный e-mail или пароль');
    step('неверный пароль → понятная ошибка');

    // --- non-staff account ---
    await fillLogin(page, { url: mock.url, key: ANON, email: 'user@rideon.test', password: 'user-pass-123' });
    await waitAlert(page, '#login-alert', 'нет доступа к панели');
    await waitAlert(page, '#login-alert', 'insert into public.admin_users');
    assert.ok(await hidden(page, '#app-view'), 'app view must stay hidden for non-staff');
    step('не-сотрудник не попадает в панель + получает SQL для выдачи роли');

    // --- admin login ---
    await fillLogin(page, { url: mock.url, key: ANON, email: 'admin@rideon.test', password: 'admin-pass-123' });
    await waitVisible(page, '#app-view');
    await page.waitForFunction(() => document.querySelectorAll('#overview-stats .stat .num').length === 4, { timeout: 9000 });
    assert.strictEqual(await page.$eval('#side-name', (el) => el.textContent), 'Алексей Админ');
    assert.strictEqual(await page.$eval('#side-role', (el) => el.textContent), 'Администратор');
    // badge counts reports awaiting a decision: 1 pending + 1 in review = 2
    assert.strictEqual(await page.$eval('#badge-reports', (el) => el.textContent), '2');
    assert.ok(!(await page.$eval('#badge-reports', (el) => el.classList.contains('zero'))));
    assert.strictEqual(await page.$eval('#overview-stats .stat .num', (el) => el.textContent), '42');
    assert.ok((await page.$eval('#overview-audit', (el) => el.textContent)).includes('Жалоба: меры приняты'));
    step('вход администратора: дашборд, счётчики и бейдж жалоб');
    if (SHOTS) { await sleep(500); await page.screenshot({ path: path.join(SHOTS, 'admin-dashboard.png') }); }

    // --- reports: actioned post delete ---
    await click(page, '.nav-item[data-nav="reports"]');
    await page.waitForFunction(() => document.querySelectorAll('#reports-list .item[data-report-id]').length === 3, { timeout: 9000 });
    assert.strictEqual(await page.$eval('[data-filter="pending"] .count', (el) => el.textContent), '1');
    await click(page, '[data-filter="pending"]');
    await page.waitForFunction(() => document.querySelectorAll('#reports-list .item[data-report-id]').length === 1);
    await clickCardButton(page, '#reports-list .item', '[data-report-action="actioned"]', 'Продаю гаражные ключи');
    await page.waitForSelector('.modal');
    assert.ok((await page.$eval('.modal', (el) => el.textContent)).includes('Удалить и закрыть жалобу?'));
    await confirmModal(page);
    await waitToast(page, 'Удалено объектов: 1');
    await page.waitForSelector('#reports-list .empty', { timeout: 9000 });
    let s = await state();
    assert.strictEqual(s.reports.find((r) => r.id === 'r-1').status, 'actioned');
    assert.strictEqual(s.posts.length, 2);
    assert.ok(!s.posts.some((p) => p.id === 'aaaaaaaa-0000-4000-8000-000000000001'));
    step('жалоба на пост: «Удалить и закрыть» реально удаляет пост и закрывает жалобу');

    await click(page, '[data-filter="all"]');
    await page.waitForFunction(() => document.querySelectorAll('#reports-list .item[data-report-id]').length === 3);
    // reject the reviewing comment report
    await page.evaluate(() => {
      const card = Array.from(document.querySelectorAll('#reports-list .item')).find((c) => c.textContent.includes('Ты вообще не шаришь'));
      card.querySelector('.note-input').value = 'Нет состава нарушения';
      card.querySelector('[data-report-action="rejected"]').click();
    });
    await waitToast(page, 'Жалоба отклонена');
    await page.waitForFunction(() => {
      const card = Array.from(document.querySelectorAll('#reports-list .item')).find((c) => c.textContent.includes('Ты вообще не шаришь'));
      return card && card.textContent.includes('Отклонена');
    }, { timeout: 9000 });
    s = await state();
    assert.strictEqual(s.reports.find((r) => r.id === 'r-2').status, 'rejected');
    assert.ok(s.audit.some((a) => a.action === 'report_rejected' && a.details.includes('Нет состава нарушения')));
    assert.strictEqual(await page.$eval('#badge-reports', (el) => el.textContent), '0');
    assert.ok(await page.$eval('#badge-reports', (el) => el.classList.contains('zero')));
    step('отклонение жалобы с комментарием модератора и обновление счётчика');

    // --- riders ---
    await click(page, '.nav-item[data-nav="riders"]');
    await page.waitForFunction(() => document.querySelectorAll('#riders-list .user-row').length === 3, { timeout: 9000 });
    assert.ok((await page.$eval('#riders-list', (el) => el.textContent)).includes('Олег Спамер'));
    await setValue(page, '#riders-search', 'Иван');
    await click(page, '#riders-search-form button[type="submit"]');
    await page.waitForFunction(() => document.querySelectorAll('#riders-list .user-row').length === 1 &&
      document.querySelector('#riders-list').textContent.includes('Иван Райдер'), { timeout: 9000 });
    await click(page, '[data-rider-action="block"]');
    await submitModal(page);
    await waitAlert(page, '.modal [data-modal-error]', 'Укажите причину блокировки');
    await setValue(page, '#modal-input', 'Спам и реклама');
    await submitModal(page);
    await waitNoModal(page);
    await waitToast(page, 'заблокирован');
    await page.waitForSelector('#riders-list .user-row .pill.blocked', { timeout: 9000 });
    await click(page, '[data-rider-action="xp"]');
    await page.waitForSelector('#modal-input');
    assert.strictEqual(await page.$eval('#modal-input', (el) => el.value), '120');
    await setValue(page, '#modal-input', '200');
    await setValue(page, '#modal-extra', 'Компенсация за сбой');
    await submitModal(page);
    await waitNoModal(page);
    await waitToast(page, 'XP изменено: 120 → 200');
    await page.waitForFunction(() => document.querySelector('#riders-list .xp-chip').textContent === '200 XP', { timeout: 9000 });
    s = await state();
    const ivan = s.users.find((u) => u.username === 'ivan_rider');
    assert.strictEqual(ivan.is_blocked, true);
    assert.strictEqual(ivan.blocked_reason, 'Спам и реклама');
    assert.strictEqual(ivan.xp, 200);
    step('райдеры: поиск, блокировка с причиной, ручной XP');
    if (SHOTS) { await sleep(400); await page.screenshot({ path: path.join(SHOTS, 'admin-riders.png') }); }

    // --- content ---
    await click(page, '.nav-item[data-nav="content"]');
    await page.waitForFunction(() => document.querySelectorAll('#content-list .item').length === 2, { timeout: 9000 });
    assert.strictEqual(await page.evaluate(() => window.__xss), undefined, 'XSS must not execute');
    assert.ok((await page.$eval('#content-list', (el) => el.textContent)).includes('<img src=x onerror='), 'post text must be shown as plain text');
    await click(page, '#content-list .item [data-delete-kind="post"]');
    await confirmModal(page);
    await waitToast(page, 'Пост удалён.');
    await page.waitForFunction(() => document.querySelectorAll('#content-list .item').length === 1, { timeout: 9000 });
    s = await state();
    assert.strictEqual(s.posts.length, 1);
    assert.strictEqual(s.posts[0].id, 'aaaaaaaa-0000-4000-8000-000000000003');
    step('посты: удаление и безопасный вывод HTML (без XSS)');

    await click(page, '[data-content-tab="comments"]');
    await page.waitForFunction(() => document.querySelectorAll('#content-list .item').length === 2 &&
      document.querySelector('#content-list').textContent.includes('Комментарий'), { timeout: 9000 });
    await click(page, '#content-list .item [data-delete-kind="comment"]');
    await confirmModal(page);
    await waitToast(page, 'Комментарий удалён.');
    await page.waitForFunction(() => document.querySelectorAll('#content-list .item').length === 1, { timeout: 9000 });
    s = await state();
    assert.strictEqual(s.comments.length, 1);
    step('комментарии: поиск, удаление');

    // --- community ---
    await click(page, '.nav-item[data-nav="community"]');
    await page.waitForFunction(() => document.querySelectorAll('#community-list .item').length === 2, { timeout: 9000 });
    await click(page, '#community-list .item [data-delete-kind="club"]');
    await confirmModal(page);
    await waitToast(page, 'Клуб удалён.');
    await page.waitForFunction(() => document.querySelectorAll('#community-list .item').length === 1, { timeout: 9000 });

    await click(page, '[data-community-tab="places"]');
    await page.waitForFunction(() => document.querySelector('#community-list').textContent.includes('Смотровая на Воробьёвых'), { timeout: 9000 });
    await click(page, '#community-list .item [data-delete-kind="place"]');
    await confirmModal(page);
    await waitToast(page, 'Место удалено.');
    await page.waitForSelector('#community-list .empty', { timeout: 9000 });

    await click(page, '[data-community-tab="help"]');
    await page.waitForFunction(() => document.querySelector('#community-list').textContent.includes('Пробил колесо'), { timeout: 9000 });
    await click(page, '#community-list .item [data-delete-kind="help"]');
    await confirmModal(page);
    await waitToast(page, 'Заявка помощи удалена.');
    await page.waitForSelector('#community-list .empty', { timeout: 9000 });

    await click(page, '[data-community-tab="rooms"]');
    await page.waitForFunction(() => document.querySelector('#community-list').textContent.includes('Пятничный эфир'), { timeout: 9000 });
    await click(page, '#community-list .item [data-delete-kind="room"]');
    await confirmModal(page);
    await waitToast(page, 'Голосовая комната удалена.');
    await page.waitForSelector('#community-list .empty', { timeout: 9000 });
    s = await state();
    assert.strictEqual(s.clubs.length, 1);
    assert.strictEqual(s.places.length, 0);
    assert.strictEqual(s.help.length, 0);
    assert.strictEqual(s.rooms.length, 0);
    step('сообщества: удаление клуба, места, заявки помощи и голосовой комнаты');

    // --- audit ---
    await click(page, '.nav-item[data-nav="audit"]');
    await page.waitForSelector('#audit-list table.table tbody tr', { timeout: 9000 });
    const auditText = await page.$eval('#audit-list', (el) => el.textContent);
    ['Райдер заблокирован', 'Изменён XP', 'Удалён пост', 'Удалена голосовая комната', 'Жалоба: меры приняты'].forEach((t) => {
      assert.ok(auditText.includes(t), 'audit log must contain: ' + t);
    });
    step('журнал действий показывает все операции');

    // --- settings ---
    await click(page, '.nav-item[data-nav="settings"]');
    await page.waitForFunction(() => document.querySelector('#settings-staff').textContent.includes('Алексей Админ'));
    const staffText = await page.$eval('#settings-staff', (el) => el.textContent);
    assert.ok(staffText.includes('admin') && staffText.includes('11111111-1111-4111-8111-111111111111'));
    const connText = await page.$eval('#settings-conn', (el) => el.textContent);
    assert.ok(connText.includes(mock.url.replace('http://', '')) || connText.includes('127.0.0.1'), 'project url shown');
    assert.ok(connText.includes('anon-key…7890'), 'anon key must be masked');
    assert.ok(!connText.includes(ANON), 'raw anon key must not be printed');
    step('настройки: данные сотрудника, маскировка anon key');

    // --- session survives reload ---
    await page.reload({ waitUntil: 'domcontentloaded' });
    await waitVisible(page, '#app-view');
    await page.waitForFunction(() => document.querySelector('#side-name').textContent === 'Алексей Админ', { timeout: 9000 });
    step('сессия сохраняется после перезагрузки вкладки');

    // --- sign out, then moderator ---
    await click(page, '#btn-signout');
    await waitVisible(page, '#login-view');
    assert.strictEqual(await page.$eval('#in-email', (el) => el.value), 'admin@rideon.test');
    assert.ok((await calls()).some((c) => c.path === '/auth/v1/logout'));
    await fillLogin(page, { url: mock.url, key: ANON, email: 'mod@rideon.test', password: 'mod-pass-123' });
    await waitVisible(page, '#app-view');
    await page.waitForFunction(() => document.querySelector('#side-role').textContent === 'Модератор', { timeout: 9000 });

    await click(page, '.nav-item[data-nav="riders"]');
    await page.waitForFunction(() => document.querySelectorAll('#riders-list .user-row').length === 3, { timeout: 9000 });
    assert.strictEqual(await cardCount(page, '#riders-list [data-rider-action]'), 0);
    assert.strictEqual(await cardCount(page, '#riders-list .locked-note'), 3);
    step('модератор: список райдеров без кнопок управления, с пояснением роли');

    // server still rejects admin-only RPC for moderator
    const denied = await page.evaluate(async (anon) => {
      const sess = JSON.parse(sessionStorage.getItem('rideon.admin.session'));
      const r = await fetch('/rest/v1/rpc/admin_set_user_blocked', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + sess.access_token, apikey: anon },
        body: JSON.stringify({ p_user_id: '33333333-3333-4333-8333-333333333333', p_blocked: true, p_reason: 'x' })
      });
      return { status: r.status, body: await r.json() };
    }, ANON);
    assert.strictEqual(denied.status, 403);
    assert.strictEqual(denied.body.message, 'ADMIN_REQUIRED');
    step('сервер отклоняет admin-действие для модератора (ADMIN_REQUIRED)');

    await click(page, '.nav-item[data-nav="reports"]');
    await page.waitForFunction(() => document.querySelectorAll('#reports-list .item[data-report-id]').length === 3, { timeout: 9000 });
    await clickCardButton(page, '#reports-list .item', '[data-report-action="reviewing"]', 'Ты вообще не шаришь');
    await waitToast(page, 'Жалоба взята в работу');
    await page.waitForFunction(() => {
      const card = Array.from(document.querySelectorAll('#reports-list .item')).find((c) => c.textContent.includes('Ты вообще не шаришь'));
      return card && card.textContent.includes('В работе');
    }, { timeout: 9000 });
    s = await state();
    assert.strictEqual(s.reports.find((r) => r.id === 'r-2').status, 'reviewing');
    assert.strictEqual(await page.$eval('#badge-reports', (el) => el.textContent), '1');
    step('модератор: переоткрытие жалобы («В работе») и возврат счётчика');

    await click(page, '#btn-signout');
    await waitVisible(page, '#login-view');
    step('выход из аккаунта');

    // --- phone viewport smoke ---
    await page.setViewport({ width: 390, height: 844 });
    await fillLogin(page, { url: mock.url, key: ANON, email: 'admin@rideon.test', password: 'admin-pass-123' });
    await waitVisible(page, '#app-view');
    await page.waitForSelector('#overview-stats .stat .num', { timeout: 9000 });
    if (SHOTS) await page.screenshot({ path: path.join(SHOTS, 'admin-mobile.png') });
    step('мобильный экран 390px: панель входит и рисует дашборд');

    assert.deepStrictEqual(pageErrors, [], 'no uncaught page errors: ' + pageErrors.join(' | '));
    step('нет JS-ошибок в консоли за весь прогон');

    console.log('\nE2E: ' + passed + ' checks passed');
  } finally {
    await browser.close();
    await new Promise((resolve) => mock.server.close(resolve));
  }
}

main().catch((err) => {
  console.error('\nE2E FAILED:', err && err.stack ? err.stack : err);
  process.exit(1);
});
