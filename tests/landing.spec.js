import { test, expect } from '@playwright/test';
import path from 'path';
import { AxeBuilder } from '@axe-core/playwright';

test.use({ ignoreHTTPSErrors: true });

const fileUrl = 'file://' + path.join(__dirname, '..', 'index.html');

const viewports = [
  { name: 'mobile-portrait', width: 375, height: 667 },
  { name: 'mobile-landscape', width: 667, height: 375 },
  { name: 'tablet-portrait', width: 768, height: 1024 },
  { name: 'tablet-landscape', width: 1024, height: 768 },
  { name: 'desktop', width: 1280, height: 800 }
];

for (const vp of viewports) {
  test(`render ${vp.name}`, async ({ page }) => {
    await page.setViewportSize({ width: vp.width, height: vp.height });
    await page.goto(fileUrl);
    await expect(page).toHaveTitle(/Vocalis/);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Follow progress on GitHub' })).toBeVisible();
  });
}

test('has no console errors or failed requests and loads quickly', async ({ page }) => {
  const errors = [];
  const failed = [];
  page.on('pageerror', err => errors.push(err.message));
  page.on('console', msg => {
    if (msg.type() === 'error') errors.push(msg.text());
  });
  page.on('requestfailed', req => failed.push(req.url()));
  await page.goto(fileUrl);
  await page.waitForLoadState('load');
  const loadTime = await page.evaluate(() => {
    const { loadEventEnd, navigationStart } = performance.timing;
    return loadEventEnd - navigationStart;
  });
  expect(loadTime).toBeLessThan(5000);
  expect(errors).toEqual([]);
  expect(failed).toEqual([]);
});

test('requests nothing outside the site itself', async ({ page }) => {
  const external = [];
  page.on('request', request => {
    if (!/^(file|data):/.test(request.url())) external.push(request.url());
  });
  await page.goto(fileUrl);
  await page.waitForLoadState('networkidle');
  for (const code of ['pt-BR', 'es', 'de', 'it']) {
    await page.locator('#language-select').selectOption(code);
  }
  await page.locator('#theme-toggle').click();
  expect(external).toEqual([]);
});

test('layout styles apply to the hero area', async ({ page }) => {
  await page.goto(fileUrl);
  await page.waitForLoadState('load');
  const metrics = await page.evaluate(() => {
    const header = getComputedStyle(document.querySelector('header'));
    const cta = getComputedStyle(document.querySelector('header .button'));
    const hero = document.getElementById('hero-image');
    return {
      headerDisplay: header.display,
      ctaBackground: cta.backgroundColor,
      heroLoaded: hero.complete && hero.naturalWidth > 0
    };
  });
  expect(metrics.headerDisplay).toBe('grid');
  expect(metrics.ctaBackground).not.toBe('rgba(0, 0, 0, 0)');
  expect(metrics.heroLoaded).toBe(true);
});

for (const colorScheme of ['light', 'dark']) {
  test(`is accessible in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await page.goto(fileUrl);
    const results = await new AxeBuilder({ page }).analyze();
    expect(results.violations).toEqual([]);
  });
}

test('every locale defines every key used by the page', async ({ page }) => {
  await page.goto(fileUrl);
  const missing = await page.evaluate(() => {
    const { supportedLanguages, translations } = window.vocalisTranslations;
    const keys = [...document.querySelectorAll('[data-i18n]')].map(el => el.dataset.i18n);
    keys.push('themeToggleLight', 'themeToggleDark');
    return supportedLanguages.flatMap(code =>
      keys.filter(key => !translations[code][key]).map(key => `${code}:${key}`));
  });
  expect(missing).toEqual([]);
});

test('respects system dark mode and toggles theme', async ({ page }) => {
  await page.emulateMedia({ colorScheme: 'dark' });
  await page.goto(fileUrl);
  await expect(page.locator('meta[name="color-scheme"]')).toHaveAttribute('content', 'light dark');
  const body = page.locator('body');
  const html = page.locator('html');
  await expect(html).toHaveClass(/dark/);
  await expect(body).toHaveAttribute('data-theme', 'dark');
  const { initialScheme, darkBackground } = await page.evaluate(() => ({
    initialScheme: document.documentElement.style.colorScheme,
    darkBackground: getComputedStyle(document.body).backgroundColor
  }));
  expect(initialScheme).toBe('dark light');
  expect(darkBackground).not.toBe('rgba(0, 0, 0, 0)');
  const toggle = page.getByRole('button', { name: /switch to light mode/i });
  await toggle.click();
  await expect(html).not.toHaveClass(/dark/);
  await expect(body).toHaveAttribute('data-theme', 'light');
  const { lightScheme, lightBackground } = await page.evaluate(() => ({
    lightScheme: document.documentElement.style.colorScheme,
    lightBackground: getComputedStyle(document.body).backgroundColor
  }));
  expect(lightScheme).toBe('light dark');
  expect(lightBackground).not.toBe('rgba(0, 0, 0, 0)');
  await expect(page.getByRole('button', { name: /switch to dark mode/i })).toBeVisible();
  await page.reload();
  await expect(html).not.toHaveClass(/dark/);
  await expect(body).toHaveAttribute('data-theme', 'light');
});

test('states status, limits and contact honestly', async ({ page }) => {
  await page.goto(fileUrl);
  await expect(page.getByText('Not yet available')).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Not working yet' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Not a medical device' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Privacy' })).toBeVisible();
  await expect(page.getByRole('link', { name: 'Open an issue on GitHub' }))
    .toHaveAttribute('href', 'https://github.com/EndemicMedia/vocalis/issues');
  await expect(page.locator('link[rel="canonical"]'))
    .toHaveAttribute('href', 'https://endemicmedia.github.io/vocalis/');
  await expect(page.locator('form, input')).toHaveCount(0);
});

test('images have alt text', async ({ page }) => {
  await page.goto(fileUrl);
  const alts = await page.$$eval('img', imgs => imgs.map(img => img.getAttribute('alt')));
  expect(alts.every(a => a && a.trim().length > 0)).toBe(true);
});

test('hero layout scales across breakpoints', async ({ page }) => {
  await page.goto(fileUrl);
  const sizes = [];
  for (const width of [375, 768, 1280]) {
    await page.setViewportSize({ width, height: 720 });
    await page.waitForTimeout(50);
    const rect = await page.evaluate(() => {
      const header = document.querySelector('header');
      if (!header) throw new Error('Missing header');
      const { width, height } = header.getBoundingClientRect();
      return { width, height };
    });
    sizes.push(rect);
  }
  expect(sizes[0].width).toBeGreaterThan(300);
  expect(sizes[1].width).toBeGreaterThan(500);
  expect(sizes[2].width).toBeGreaterThan(sizes[1].width);
  expect(sizes.every(size => size.height > 200)).toBe(true);
});

