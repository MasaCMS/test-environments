import { expect, Locator, Page } from '@playwright/test';

/** Site Settings > Basic > Locale: the language Masa looks for first in the resource bundles. */
export class ResourceBundlesPage {
  /** Set when a scenario changed the site locale, so that the default locale is put back afterwards. */
  touched = false;

  constructor(private readonly page: Page) {}

  async setSiteLocale(locale: string) {
    this.touched = true;
    await this.page.goto('/admin/?muraAction=cSettings.editSite&siteid=default');
    const select = this.page.locator('select[name=siteLocale]');
    await select.selectOption(await this.localeOption(select, locale));
    await this.page.getByRole('button', { name: /Save Settings/ }).click();
    await expect(this.page).toHaveURL(/cSettings\.list/);
  }

  /**
   * The engines name the locales differently: Lucee and BoxLang offer `dutch`, ACF offers
   * `Dutch (Standard)`, `Dutch (Belgian)` and `nl_NL`. Picks the exact name, else the standard
   * variant, else the first that starts with it.
   */
  private async localeOption(select: Locator, locale: string): Promise<string> {
    const values = await select.locator('option').evaluateAll((os) => os.map((o) => (o as HTMLOptionElement).value));
    const want = locale.toLowerCase();
    const found =
      values.find((v) => v.toLowerCase() === want) ??
      values.find((v) => v.toLowerCase() === `${want} (standard)`) ??
      values.find((v) => v.toLowerCase().startsWith(want));
    // '' is the "Default" option, used to put the default back.
    expect(found, `the site locale list offers "${locale}"`).not.toBeUndefined();
    return found!;
  }

  /** The text of one of the theme's footer lines, as a visitor sees the home page. */
  async footerText(visitorPage: Page, id: 'greeting' | 'onlyenglish' | 'missing'): Promise<string> {
    const response = await visitorPage.goto('/index.cfm/');
    expect(response?.status()).toBe(200);
    return (await visitorPage.locator(`#e2e-rb-${id}`).innerText()).trim();
  }
}
