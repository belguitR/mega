import assert from "node:assert/strict";
import { chromium } from "playwright";

const browser = await chromium.launch({
	channel: process.env.CI ? undefined : "chrome",
	args: ["--enable-unsafe-swiftshader"],
});
try {
	const page = await browser.newPage({ viewport: { width: 960, height: 540 } });
	const errors = [];
	page.on("pageerror", (e) => errors.push(e.message));
	await page.goto("http://localhost:5173");
	const wait = (n) =>
		page.waitForFunction(
			(n) => document.querySelector("#count")?.textContent === `${n} / 6`,
			n,
			{ timeout: 10000 },
		);
	await wait(0);
	await page.screenshot({ path: "test-results/meadow.png" });
	await page.keyboard.press("f");
	await wait(1);
	await page.keyboard.press("q");
	await wait(0);
	await page.keyboard.down("w");
	await page.keyboard.press("Space");
	await page.waitForTimeout(600);
	await page.keyboard.up("w");
	await page.keyboard.press("r");
	await page.mouse.click(400, 200);
	await wait(1);
	await page.keyboard.press("r");
	await wait(0);
	assert.deepEqual(errors, []);
	console.log("Browser smoke passed");
} finally {
	await browser.close();
}
