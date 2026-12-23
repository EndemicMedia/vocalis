import { test, expect } from '@playwright/test';
import fs from 'fs';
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


const locales = ['en', 'pt-BR', 'es', 'de', 'it'];

for (const code of locales) {
  test(`has no horizontal overflow at 320px in ${code}`, async ({ page }) => {
    await page.setViewportSize({ width: 320, height: 640 });
    await page.goto(fileUrl);
    await page.locator('#language-select').selectOption(code);
    await expect(page.locator('html')).toHaveAttribute('lang', code);
    const overflow = await page.evaluate(() => {
      const viewport = document.documentElement.clientWidth;
      const wide = [...document.querySelectorAll('body *')]
        .filter(el => el.getBoundingClientRect().right > viewport + 0.5)
        .map(el => el.className || el.tagName);
      // Text that spills out of its own box, such as a long word in a narrow card.
      const spilling = [...document.querySelectorAll('main *, footer *, .topbar *')]
        .filter(el => !el.closest('.sr-only, select, svg') && el.clientWidth > 0 && el.scrollWidth > el.clientWidth + 1)
        .map(el => `${el.tagName.toLowerCase()}[${el.dataset.i18n || el.className}]`);
      return { scrollWidth: document.documentElement.scrollWidth, viewport, wide, spilling };
    });
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.viewport);
    expect(overflow.wide).toEqual([]);
    expect(overflow.spilling).toEqual([]);
  });
}

for (const colorScheme of ['light', 'dark']) {
  test(`is accessible in German in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await page.goto(fileUrl);
    await page.locator('#language-select').selectOption('de');
    await expect(page.locator('html')).toHaveAttribute('lang', 'de');
    const results = await new AxeBuilder({ page }).analyze();
    expect(results.violations).toEqual([]);
  });
}

test('is accessible on a phone-sized screen', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(fileUrl);
  const results = await new AxeBuilder({ page }).analyze();
  expect(results.violations).toEqual([]);
});

test('skip link is the first focusable element and moves focus to main', async ({ page }) => {
  await page.goto(fileUrl);
  await page.keyboard.press('Tab');
  const skipLink = page.locator('a.skip-link');
  await expect(skipLink).toBeFocused();
  await expect(skipLink).toBeInViewport();
  await expect(skipLink).toHaveAttribute('href', '#page');
  await page.keyboard.press('Enter');
  await expect(page.locator('main#page')).toBeFocused();
});

test('labels the planned design as planned and as an illustration', async ({ page }) => {
  await page.goto(fileUrl);
  await expect(page.locator('[data-i18n="chipPlanned"]')).toBeVisible();
  await expect(page.locator('[data-i18n="chipPlanned"]')).toHaveText('Planned');
  await expect(page.locator('[data-i18n="ideaFigureCaption"]')).toBeVisible();
  await expect(page.locator('[data-i18n="ideaFigureCaption"]')).toContainText('not a screenshot');
  await expect(page.locator('[data-i18n="ideaNote"]')).toBeVisible();
  // The planned-design figure is a picture, not a control.
  await expect(page.locator('figure button, figure a, figure [role="button"]')).toHaveCount(0);
});

test('hero image only animates when motion is allowed', async ({ browser }) => {
  for (const [reducedMotion, expected] of [['reduce', 'none'], ['no-preference', 'rise']]) {
    const context = await browser.newContext({ reducedMotion });
    const page = await context.newPage();
    await page.goto(fileUrl);
    const animation = await page.evaluate(() => ({
      name: getComputedStyle(document.getElementById('hero-image')).animationName,
      scroll: getComputedStyle(document.documentElement).scrollBehavior
    }));
    expect(animation.name).toBe(expected);
    expect(animation.scroll).toBe(reducedMotion === 'reduce' ? 'auto' : 'smooth');
    await context.close();
  }
});

for (const [code, width] of [['en', 1280], ['de', 320]]) {
  test(`controls are at least 44px high (${code}, ${width}px)`, async ({ page }) => {
    await page.setViewportSize({ width, height: 720 });
    await page.goto(fileUrl);
    await page.locator('#language-select').selectOption(code);
    const small = await page.$$eval('button, select, a.button, a.top-link', els => els
      .map(el => ({ name: el.id || el.textContent.trim(), height: el.getBoundingClientRect().height }))
      .filter(item => item.height < 44));
    expect(small).toEqual([]);
  });
}

test('page files make none of the claims we cannot support', () => {
  const banned = ['HIPAA', 'advisory board', 'FDA', 'certified', 'clinically proven', 'trusted by', 'testimonial'];
  for (const file of ['index.html', 'translations.js']) {
    const text = fs.readFileSync(path.join(__dirname, '..', file), 'utf8').toLowerCase();
    const found = banned.filter(term => text.includes(term.toLowerCase()));
    expect(found, file).toEqual([]);
  }
});

test('no locale says the app is available', async ({ page }) => {
  await page.goto(fileUrl);
  const hits = await page.evaluate(() => {
    const { translations } = window.vocalisTranslations;
    const pattern = /is available|está disponible|disponível|verfügbar|disponibile/i;
    return Object.entries(translations).flatMap(([code, dictionary]) =>
      Object.entries(dictionary)
        .filter(([key, value]) => pattern.test(value) && !['statusNote', 'faqLanguageA'].includes(key))
        .map(([key]) => `${code}:${key}`));
  });
  expect(hits).toEqual([]);
});

test('every locale has the same keys and plain-text values', async ({ page }) => {
  await page.goto(fileUrl);
  const problems = await page.evaluate(() => {
    const { defaultLanguage, supportedLanguages, translations } = window.vocalisTranslations;
    const expected = Object.keys(translations[defaultLanguage]).sort().join();
    return supportedLanguages.flatMap(code => {
      const dictionary = translations[code];
      const issues = Object.keys(dictionary).sort().join() === expected ? [] : [`${code}: key set differs`];
      // Strings are inserted as plain text, so markup would show up literally.
      return issues.concat(Object.entries(dictionary)
        .filter(([, value]) => /[<>&]/.test(value))
        .map(([key]) => `${code}:${key} contains markup`));
    });
  });
  expect(problems).toEqual([]);
});

test('document outline and images follow the page rules', async ({ page }) => {
  await page.goto(fileUrl);
  await expect(page.locator('h1')).toHaveCount(1);
  const outline = await page.evaluate(() => {
    const levels = [...document.querySelectorAll('h1, h2, h3, h4, h5, h6')].map(h => Number(h.tagName[1]));
    const skips = levels.filter((level, index) => index > 0 && level > levels[index - 1] + 1);
    const images = [...document.images].map(img => ({
      sized: img.hasAttribute('width') && img.hasAttribute('height'),
      lazy: img.loading === 'lazy',
      belowFold: img.getBoundingClientRect().top > window.innerHeight
    }));
    return { skips, images };
  });
  expect(outline.skips).toEqual([]);
  expect(outline.images.length).toBe(5);
  expect(outline.images.every(img => img.sized)).toBe(true);
  // The hero photo is the largest thing on the first screen, so it must not wait.
  expect(outline.images[0].lazy).toBe(false);
  expect(outline.images.filter(img => img.lazy).every(img => img.belowFold)).toBe(true);
});

const photoNames = ['hero-conversation', 'who-communicating', 'who-supporting', 'who-professional'];

test('photos have the documented size, a crop, a caption and lazy loading', async ({ page }) => {
  await page.goto(fileUrl);
  const photos = page.locator('img.photo');
  await expect(photos).toHaveCount(photoNames.length);
  for (let index = 0; index < photoNames.length; index++) {
    const photo = photos.nth(index);
    await photo.scrollIntoViewIfNeeded();
    await expect.poll(() => photo.evaluate(img => img.complete && img.naturalWidth > 0)).toBe(true);
    const info = await photo.evaluate(img => ({
      src: img.getAttribute('src'),
      // A real photo that is not the size in docs/landing-photo-briefs.md fails here.
      sizeMatches: img.naturalWidth === Number(img.getAttribute('width')) && img.naturalHeight === Number(img.getAttribute('height')),
      fit: getComputedStyle(img).objectFit,
      lazy: img.loading === 'lazy',
      caption: img.closest('figure').querySelector('figcaption').textContent
    }));
    expect(info.src).toMatch(new RegExp(`^\\./assets/photos/${photoNames[index]}\\.(svg|jpg)$`));
    expect(info.sizeMatches, info.src).toBe(true);
    expect(info.fit).toBe('cover');
    expect(info.lazy).toBe(index > 0);
    expect(info.caption).toContain('Illustrative image');
    await expect(photo.locator('xpath=ancestor::figure/figcaption')).toBeVisible();
  }
});

test('photos are cropped for each layout without distortion', async ({ page }) => {
  await page.goto(fileUrl);
  const ratios = {};
  for (const width of [390, 768, 1280]) {
    await page.setViewportSize({ width, height: 800 });
    ratios[width] = await page.$$eval('img.photo', imgs => imgs.map(img => {
      const { width, height } = img.getBoundingClientRect();
      return Math.round(width / height * 100) / 100;
    }));
  }
  expect(ratios[390]).toEqual([1.33, 1.5, 1.5, 1.5]);
  expect(ratios[768]).toEqual([1.33, 1, 1, 1]);
  expect(ratios[1280]).toEqual([0.8, 1.5, 1.5, 1.5]);
});

test('every photo has its own alt text and caption in every language', async ({ page }) => {
  await page.goto(fileUrl);
  const english = await page.$$eval('img.photo', imgs => imgs.map(img => img.alt));
  expect(new Set(english).size).toBe(photoNames.length);
  for (const code of ['pt-BR', 'es', 'de', 'it']) {
    await page.locator('#language-select').selectOption(code);
    const alts = await page.$$eval('img.photo', imgs => imgs.map(img => img.alt));
    expect(new Set(alts).size, code).toBe(photoNames.length);
    expect(alts.filter(alt => english.includes(alt)), code).toEqual([]);
    const captions = await page.$$eval('.hero-figure figcaption, .who-photo figcaption', els => els.map(el => el.textContent));
    expect(captions.filter(caption => /Illustrative image/.test(caption)), code).toEqual([]);
  }
});

test('placeholders are labelled with the final file name and size', () => {
  const dir = path.join(__dirname, '..', 'assets', 'photos');
  const sizes = { 'og-share': [1200, 630], 'hero-conversation': [1600, 1200] };
  for (const name of [...photoNames, 'og-share']) {
    const file = path.join(dir, `${name}.svg`);
    // Once the real photo is in place the placeholder is deleted.
    if (!fs.existsSync(file)) {
      expect(fs.existsSync(path.join(dir, `${name}.jpg`)), name).toBe(true);
      continue;
    }
    const [width, height] = sizes[name] || [1200, 800];
    const svg = fs.readFileSync(file, 'utf8');
    expect(svg).toContain(`width="${width}" height="${height}"`);
    expect(svg).toContain(`>${name}.jpg<`);
    expect(svg).toContain(`${width} × ${height} px`);
  }
});

// Width and height from the first start-of-frame marker of a JPEG.
function jpegSize(buffer) {
  for (let offset = 2; offset + 9 < buffer.length; offset += 2 + buffer.readUInt16BE(offset + 2)) {
    const marker = buffer[offset + 1];
    if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) {
      return [buffer.readUInt16BE(offset + 7), buffer.readUInt16BE(offset + 5)];
    }
  }
  return null;
}

test('real photos match the documented pixel size and weight', () => {
  const limits = {
    'hero-conversation': [1600, 1200, 250],
    'who-communicating': [1200, 800, 140],
    'who-supporting': [1200, 800, 140],
    'who-professional': [1200, 800, 140],
    'og-share': [1200, 630, 250]
  };
  for (const [name, [width, height, kilobytes]] of Object.entries(limits)) {
    const file = path.join(__dirname, '..', 'assets', 'photos', `${name}.jpg`);
    if (!fs.existsSync(file)) continue;
    const buffer = fs.readFileSync(file);
    expect(jpegSize(buffer), name).toEqual([width, height]);
    expect(buffer.length, name).toBeLessThanOrEqual(kilobytes * 1000);
  }
});

test('the share image is only announced once the real file exists', () => {
  const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8').replace(/<!--[\s\S]*?-->/g, '');
  const tag = /<meta property="og:image" content="([^"]+)"/.exec(html);
  if (!tag) {
    expect(html).toContain('<meta name="twitter:card" content="summary" />');
    return;
  }
  expect(tag[1]).toBe('https://endemicmedia.github.io/vocalis/assets/photos/og-share.jpg');
  expect(fs.existsSync(path.join(__dirname, '..', 'assets', 'photos', 'og-share.jpg'))).toBe(true);
  expect(html).toContain('<meta name="twitter:card" content="summary_large_image" />');
});

// Records whether the page was hidden while the English markup was still in place.
function recordWaitClass() {
  window.sawWait = false;
  const add = DOMTokenList.prototype.add;
  DOMTokenList.prototype.add = function (...names) {
    if (names.includes('i18n-wait')) window.sawWait = true;
    return add.apply(this, names);
  };
}

test('visitors with another language never see the English text first', async ({ browser }) => {
  const context = await browser.newContext({ locale: 'de-DE' });
  const page = await context.newPage();
  await page.addInitScript(recordWaitClass);
  await page.goto(fileUrl);
  await expect(page.locator('html')).toHaveAttribute('lang', 'de');
  await expect(page.locator('html')).not.toHaveClass(/i18n-wait/);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  expect(await page.evaluate(() => window.sawWait)).toBe(true);
  // A saved language choice wins over the browser language, in both directions.
  await page.locator('#language-select').selectOption('en');
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('lang', 'en');
  expect(await page.evaluate(() => window.sawWait)).toBe(false);
  await context.close();
});

test('English visitors are never hidden', async ({ page }) => {
  await page.addInitScript(recordWaitClass);
  await page.goto(fileUrl);
  expect(await page.evaluate(() => window.sawWait)).toBe(false);
});

test('works when browser storage is blocked', async ({ page }) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.addInitScript(() => {
    Object.defineProperty(window, 'localStorage', {
      get() { throw new DOMException('denied', 'SecurityError'); }
    });
  });
  await page.goto(fileUrl);
  await page.getByRole('button', { name: /switch to dark mode/i }).click();
  await expect(page.locator('html')).toHaveClass(/dark/);
  await page.locator('#language-select').selectOption('it');
  await expect(page.locator('html')).toHaveAttribute('lang', 'it');
  await expect(page.locator('#year')).not.toBeEmpty();
  expect(errors).toEqual([]);
});

test('page scripts avoid syntax that old Safari cannot parse', () => {
  const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
  const inline = [...html.matchAll(/<script(?![^>]*(?:src=|ld\+json))[^>]*>([\s\S]*?)<\/script>/g)]
    .map(match => match[1].replace(/\/\/.*$/gm, ''));
  expect(inline.length).toBe(2);
  expect(html).not.toContain('type="module"');
  const code = fs.readFileSync(path.join(__dirname, '..', 'translations.js'), 'utf8')
    .split('const translations =')[1];
  for (const script of [...inline, code]) {
    expect(script).not.toMatch(/\?\?|\?\.[a-zA-Z_(\[]/);
  }
});

test('the picture of today’s build is labelled as an illustration', async ({ page }) => {
  await page.goto(fileUrl);
  const caption = page.locator('#today figcaption');
  await expect(caption).toBeVisible();
  await expect(caption).toContainText('not a screenshot');
  await expect(page.locator('#today img')).toHaveAttribute('alt', /^Illustration/);
});

test('hero heading and buttons fit a landscape tablet', async ({ page }) => {
  await page.setViewportSize({ width: 1024, height: 768 });
  await page.goto(fileUrl);
  const layout = await page.evaluate(() => {
    const heading = document.querySelector('h1');
    const lines = Math.round(heading.getBoundingClientRect().height / parseFloat(getComputedStyle(heading).lineHeight));
    const tops = [...document.querySelectorAll('.hero .button')].map(el => Math.round(el.getBoundingClientRect().top));
    return { lines, tops };
  });
  expect(layout.lines).toBeLessThanOrEqual(3);
  expect(new Set(layout.tops).size).toBe(1);
});

test('language names and the chosen suggestion are exposed to assistive technology', async ({ page }) => {
  await page.goto(fileUrl);
  const langs = await page.$$eval('#language-select option', options => options.map(o => o.lang === o.value));
  expect(langs.every(Boolean)).toBe(true);
  // The check mark is decorative, so the chosen state needs text.
  await expect(page.locator('.cand.is-chosen')).toContainText('Chosen:');
  await expect(page.locator('.cand:not(.is-chosen)').first()).not.toContainText('Chosen:');
});
