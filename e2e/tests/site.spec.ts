import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

/** Waits until hydration has attached event handlers (the app marks <body> when ready). */
async function ready(page: Page) {
  await page.waitForFunction(() => document.body.dataset.clientReady === "true");
}

// Every test fails if its page logged an error: hydration mismatches show up here first.
let errors: string[] = [];
test.beforeEach(async ({ page }) => {
  errors = [];
  page.on("console", (message) => {
    if (message.type() === "error") errors.push(message.text());
  });
  page.on("pageerror", (error) => errors.push(error.message));
});
test.afterEach(() => {
  expect(errors).toEqual([]);
});

test("home page renders its content before JavaScript runs", async ({ browser }) => {
  const context = await browser.newContext({ javaScriptEnabled: false });
  const page = await context.newPage();
  await page.goto("/");
  await expect(page.getByText("Total Items")).toBeVisible();
  await context.close();
});

test("an added item survives a reload (local-first storage)", async ({ page }) => {
  await page.goto("/");
  await ready(page);
  const title = `E2E item ${Date.now()}`;

  await page.getByLabel("Title").fill(title);
  await page.getByRole("button", { name: "Add Item" }).click();
  await expect(page.getByRole("heading", { name: title })).toBeVisible();

  await page.reload();
  await ready(page);
  await expect(page.getByRole("heading", { name: title })).toBeVisible();
});

test("navigation reaches every page", async ({ page }) => {
  await page.goto("/");
  await ready(page);
  for (const name of ["Analytics", "About"]) {
    await page.getByRole("link", { name, exact: true }).first().click();
    await expect(page).toHaveTitle(new RegExp(`^${name} \|`));
  }
});

test("every page has exactly one top-level heading", async ({ page }) => {
  for (const path of ["/", "/analytics", "/about", "/404"]) {
    await page.goto(path);
    await expect(page.getByRole("heading", { level: 1 }), path).toHaveCount(1);
  }
  // /404 answers with status 404, which Chrome logs as a console error; that one is expected.
  errors = errors.filter((e) => !e.includes("404 (Not Found)"));
});

test("unknown paths get the 404 page", async ({ page }) => {
  const response = await page.goto("/no-such-page");
  expect(response?.status()).toBe(404);
  await expect(page.getByRole("heading", { name: "Page not found" })).toBeVisible();
  // Chrome logs the 404 document itself as a console error; that one is expected.
  errors = errors.filter((e) => !e.includes("404 (Not Found)"));
});

// Every theme must pass WCAG 2 A/AA automated checks on every page. The theme is set the
// way a returning visitor's saved choice would be.
const themes = ["dark", "light", "high-contrast-dark", "high-contrast-light"];
for (const theme of themes) {
  for (const path of ["/", "/analytics", "/about"]) {
    test(`${path} in the ${theme} theme has no detectable accessibility violations`, async ({
      page,
    }) => {
      await page.addInitScript((t) => {
        localStorage.setItem("serverless_leptos_theme", t);
        // Report storage as evictable so the storage warning banner always renders and is
        // checked too (whether a browser grants persistence varies between machines).
        StorageManager.prototype.persisted = async () => false;
      }, theme);
      await page.goto(path);
      await ready(page);
      await expect(page.locator("html")).toHaveAttribute("data-theme", theme);
      await expect(page.getByRole("button", { name: "Request Persistence" })).toBeVisible();
      const results = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa"]).analyze();
      expect(results.violations).toEqual([]);
    });
  }
}
