import { test, expect } from '@playwright/test';

test.use({ ignoreHTTPSErrors: true });

const deployUrl = process.env.DEPLOY_URL;

// Skip the suite when the deployment URL is not provided.
test.describe('GitHub Pages deployment', () => {
  test.skip(!deployUrl, 'DEPLOY_URL not set');

  test('loads styles and assets', async ({ page }) => {
    await page.goto(deployUrl);
    await page.waitForLoadState('networkidle');
    const brokenImages = await page.evaluate(() =>
      Array.from(document.images).filter(img => !img.complete || img.naturalWidth === 0).length);
    expect(brokenImages).toBe(0);
  });

  test('has no console errors or failed requests and loads quickly', async ({ page }) => {
    const errors = [];
    const failed = [];
    page.on('pageerror', err => errors.push(err.message));
    page.on('console', msg => {
      if (msg.type() === 'error') errors.push(msg.text());
    });
    page.on('requestfailed', req => failed.push(req.url()));
    await page.goto(deployUrl);
    await page.waitForLoadState('load');
    const loadTime = await page.evaluate(() => {
      const { loadEventEnd, navigationStart } = performance.timing;
      return loadEventEnd - navigationStart;
    });
    expect(loadTime).toBeLessThan(5000);
    expect(errors).toEqual([]);
    expect(failed).toEqual([]);
  });

  test('supports dark mode toggle', async ({ page }) => {
    await page.emulateMedia({ colorScheme: 'dark' });
    await page.goto(deployUrl);
    await page.waitForLoadState('load');
    await expect(page.locator('html')).toHaveClass(/dark/);
    await page.getByRole('button', { name: /switch to light mode/i }).click();
    await expect(page.locator('html')).not.toHaveClass(/dark/);
    await expect(page.getByRole('button', { name: /switch to dark mode/i })).toBeVisible();
  });
});
