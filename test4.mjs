import { chromium } from 'playwright';
const BASE = 'http://localhost:4173';
let pass = 0, fail = 0;
const ok = (n, c) => { c ? (pass++, console.log('  ✔', n)) : (fail++, console.log('  ✘ FAIL:', n)); };

const run = async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 1360, height: 850 }, locale: 'fa-IR', permissions: ['notifications'] });
  const errors = [];
  const mk = async () => { const p = await ctx.newPage(); p.on('pageerror', (e) => errors.push(String(e))); p.on('console', (m) => m.type() === 'error' && errors.push(m.text())); return p; };
  const owner = await mk();

  console.log('— 1) ورود پنل صاحب‌کار —');
  await owner.goto(`${BASE}/#/owner`); await owner.waitForTimeout(900);
  ok('صفحه قفل پنل', (await owner.locator('.owner-gate').count()) === 1);
  await owner.locator('input[type="password"]').fill('9999');
  await owner.locator('.owner-gate .btn').click(); await owner.waitForTimeout(400);
  ok('رمز غلط رد شد', await owner.locator('.owner-gate .field-error').count() > 0);
  await owner.screenshot({ path: '/home/user/o-gate.png' });
  await owner.locator('input[type="password"]').fill('1234');
  await owner.locator('.owner-gate .btn').click(); await owner.waitForTimeout(700);
  ok('ورود موفق', await owner.locator('.owner-shell').count() === 1);
  ok('کارت‌های آمار', (await owner.locator('.own-tile').count()) === 4);
  await owner.screenshot({ path: '/home/user/o-main.png' });

  console.log('— 2) سفارش از تب دیگر → هشدار زنده در پنل صاحب‌کار —');
  const shop = await mk(); // همان مرورگر → localStorage مشترک
  await shop.goto(`${BASE}/#/batteries`); await shop.waitForTimeout(1000);
  await shop.getByRole('button', { name: 'سفارش و نصب در محل' }).first().click();
  await shop.waitForTimeout(500);
  await shop.locator('.modal input').nth(0).fill('عبدالله زهی');
  await shop.locator('.modal input[type="tel"], .modal .input').nth(1).fill('09124567890');
  await shop.locator('.modal textarea').fill('چابهار، بلوار ملت، روبه‌روی بانک ملی');
  await shop.locator('.modal button').filter({ hasText: 'ثبت سفارش' }).click();
  await shop.waitForTimeout(1500);
  ok('کارت هشدار قرمز ظاهر شد', await owner.locator('.owner-alert').count() > 0);
  ok('متن هشدار = سفارش باتری', (await owner.locator('.owner-alert').first().innerText()).includes('سفارش باتری'));
  ok('تیتر تب شمارنده دارد', (await owner.title()).includes('۱'));
  await owner.screenshot({ path: '/home/user/o-alert.png' });

  console.log('— 3) محتوای پنل: سفارش‌ها و فیش‌ها —');
  await owner.locator('.tab').filter({ hasText: 'سفارش‌ها' }).click(); await owner.waitForTimeout(400);
  ok('سفارش جدید در پنل دیده می‌شود', (await owner.locator('.own-list').innerText()).includes('عبدالله زهی'));
  await owner.locator('.tab').filter({ hasText: 'امدادها' }).click(); await owner.waitForTimeout(400);
  const reqsTxt = await owner.locator('.own-list').innerText().catch(() => '');
  ok('تب امدادها باز می‌شود (سیدهای اولیه یا خالی)', reqsTxt !== '');
  await owner.locator('.tab').filter({ hasText: 'فیش‌ها' }).click(); await owner.waitForTimeout(400);
  await owner.screenshot({ path: '/home/user/o-pays.png' });

  console.log('— 4) تنظیمات ادمین برای اعلان —');
  const adm = await mk();
  await adm.goto(`${BASE}/#/admin/login`); await adm.waitForTimeout(600);
  await adm.locator('input[type="password"]').fill('123654');
  await adm.keyboard.press('Enter'); await adm.waitForTimeout(900);
  await adm.goto(`${BASE}/#/admin/settings`); await adm.waitForTimeout(800);
  const setTxt = await adm.locator('.admin-panel').allInnerTexts();
  ok('پنل «پنل صاحب‌کار و اعلان‌ها» در ادمین', setTxt.some((t) => t.includes('پنل صاحب‌کار و اعلان‌ها')));
  ok('فیلد شناسه ntfy + دکمه ساخت', setTxt.some((t) => t.includes('شناسه اعلان رایگان')));
  await adm.locator('button', { hasText: 'ساخت' }).first().click().catch(() => {});
  await adm.getByRole('button', { name: /ساخت/ }).first().click(); await adm.waitForTimeout(500);
  ok('شناسه تصادفی ساخته شد', (await adm.locator('input[placeholder="chb-owner-xxxx"]').inputValue()).startsWith('chb-owner-'));
  await adm.screenshot({ path: '/home/user/o-settings.png' });

  console.log(`\nنتیجه: ${pass} موفق / ${fail} ناموفق`);
  console.log('Errors:', errors.length ? errors.slice(0, 5) : 'هیچ');
  await browser.close();
  process.exit(fail || errors.length ? 1 : 0);
};
run().catch((e) => { console.error('CRASH:', e); process.exit(1); });
