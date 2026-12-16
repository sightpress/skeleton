// After the upgrade (tools/upgrade/check.sh): the first admin, made by the old version's site:create, sets their
// password with the setup code it printed, signs in, renames the "About us" page, publishes it, and the public page
// shows the new name.
import { expect, test } from '@playwright/test';

const PASSWORD = 'A long password for the upgrade check 7!';

test('the first admin sets a password, signs in, changes a page and publishes it', async ({ page }) => {
  await page.goto('/login/setup');
  await page.getByLabel('Email address').fill('ada@example.org');
  await page.getByLabel('6-digit code').fill(process.env.SETUP_CODE ?? '');
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByLabel('New password').fill(PASSWORD);
  await page.getByRole('button', { name: 'Set password' }).click();

  if (await page.getByLabel('Password', { exact: true }).isVisible()) {
    await page.getByLabel('Email address').fill('ada@example.org');
    await page.getByLabel('Password', { exact: true }).fill(PASSWORD);
    await page.getByRole('button', { name: 'Sign in' }).click();
  }

  await page.goto('/admin/pages');
  await page.getByRole('link', { name: 'About us', exact: true }).first().click();
  await page.getByLabel('Title', { exact: true }).fill('About Riverside Library');
  await page.getByRole('button', { name: 'Save page' }).first().click();
  const publish = page.getByRole('button', { name: 'Publish', exact: true });
  if (await publish.isVisible()) {
    await publish.click();
  }

  await page.goto('/about');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('About Riverside Library');
});
