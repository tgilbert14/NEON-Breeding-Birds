#!/usr/bin/env node
// Browser check: a tab chosen the moment the app says a site is ready must stay
// chosen. For each site it opens ?site=<SITE>, clicks the Community tab in
// the same instant the loading overlay is hidden (the app's ready signal: only
// the server's loadDone hides it), waits two seconds, and requires the tabs
// input and the open tab pane to still be Community. The load queues
// nav_select("tabs", "overview") for the end of its flush; if the app says ready
// before that flush lands, the queued switch undoes the click.
//
// Then the overlay's safety net, on Playwright's clock, at 1440 and 390 px
// (as in Small Mammal's check): smtLoadStart() with no load behind it keeps the
// overlay up at 89 s and 91 s (with the 90 s note) and lifts it by 96 s. A
// second start 92 s into a first one, once right after a loadDone and once with
// none between, opens with the page's own note and is still up 10 s later, so
// an earlier load's 5 s lift cannot close a later load's overlay.
//
// Needs Playwright with Chromium (npm install -g playwright; npx playwright install chromium).
// Usage, against a running app:
//   NODE_PATH="$(npm root -g)" node scripts/check_tab_after_load.mjs [base-url] [SITE,SITE,...]
// Defaults: http://127.0.0.1:7435 and SRER,HARV,KONZ,JORN,TOOL. Exit 0 when every
// site keeps the tab and the safety net holds, 1 when any does not, 2 when the
// check could not run.
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
let chromium;
try {
  ({ chromium } = require("playwright"));
} catch (e) {
  console.error('Playwright is not installed: npm install -g playwright, then run with NODE_PATH="$(npm root -g)".');
  process.exit(2);
}

const base = (process.argv[2] || "http://127.0.0.1:7435").replace(/\/+$/, "");
const sites = (process.argv[3] || "SRER,HARV,KONZ,JORN,TOOL").split(",").map((s) => s.trim().toUpperCase()).filter(Boolean);
const TAB = "community";
const HOLD_MS = 2000;

let browser;
try {
  browser = await chromium.launch();
} catch (e) {
  console.error(`Chromium did not start: ${String(e.message).split("\n")[0]}`);
  process.exit(2);
}

let failed = 0;
let broken = 0;
for (const site of sites) {
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  // Click inside the page, in the observer that sees the overlay go from shown
  // to hidden, so nothing between "ready" and the click can let a queued
  // update land first.
  await page.addInitScript(({ tab, site }) => {
    window.__tabCheck = { readyAt: null, clicked: false, heroNamesSite: null };
    const shown = (style) => /display:\s*flex/.test(style || "");
    document.addEventListener("DOMContentLoaded", () => {
      const overlay = document.getElementById("loadOverlay");
      if (!overlay) return;
      const t0 = performance.now();
      let wasShown = shown(overlay.getAttribute("style"));
      new MutationObserver((records) => {
        if (window.__tabCheck.clicked) return;
        if (records.some((r) => shown(r.oldValue))) wasShown = true;
        if (shown(overlay.getAttribute("style"))) { wasShown = true; return; }
        if (!wasShown || getComputedStyle(overlay).display !== "none") return;
        window.__tabCheck.readyAt = Math.round(performance.now() - t0);
        const hero = document.getElementById("heroStats");
        window.__tabCheck.heroNamesSite = !!hero && new RegExp("\\b" + site + "\\b").test(hero.textContent || "");
        const link = document.querySelector(`#tabs a[data-value="${tab}"]`);
        if (link) { link.click(); window.__tabCheck.clicked = true; }
      }).observe(overlay, { attributes: true, attributeFilter: ["style"], attributeOldValue: true });
    });
  }, { tab: TAB, site });
  try {
    await page.goto(`${base}/?site=${encodeURIComponent(site)}`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction(() => window.__tabCheck && window.__tabCheck.clicked, null, { timeout: 120000 });
    await page.waitForTimeout(HOLD_MS);
    const state = await page.evaluate(() => {
      // The open pane, named by the link that opens it: each link is followed
      // to its pane rather than matching ids.
      const nav = document.getElementById("tabs");
      const links = nav ? Array.from(nav.querySelectorAll('a[data-value][href^="#"]')) : [];
      const open = links.filter((a) => {
        const pane = document.getElementById(a.getAttribute("href").slice(1));
        return pane && pane.classList.contains("active");
      }).map((a) => a.getAttribute("data-value"));
      return {
        readyAt: window.__tabCheck.readyAt,
        heroNamesSite: window.__tabCheck.heroNamesSite,
        input: window.Shiny && window.Shiny.shinyapp ? window.Shiny.shinyapp.$inputValues.tabs : null,
        pane: open.length ? open.join(" and ") : null,
      };
    });
    const ok = state.input === TAB && state.pane === TAB;
    if (!ok) failed++;
    console.log(`${ok ? "ok  " : "FAIL"} ${site}: ready at ${state.readyAt} ms (hero named the site: ${state.heroNamesSite}), clicked ${TAB}; ${HOLD_MS / 1000} s later the tabs input is ${state.input} and the open pane is ${state.pane}${ok ? "" : " (switched back)"}${errors.length ? `; console errors: ${errors.length}` : ""}`);
  } catch (e) {
    broken++;
    console.log(`ERR  ${site}: ${String(e.message).split("\n")[0]}`);
  }
  await ctx.close();
}

// safety net: a start with no load behind it, on the page's own clock, at 1440
// and 390 px. With no loadDone the overlay shows a note at 90 s and lifts 5 s
// later. A second start 92 s into a first one, right after a loadDone or with
// none between, must open with the page's own note and keep its overlay up.
const PAGE_NOTE = "Building the species board";            // the note ui.R builds the overlay with
const LATE_NOTE = "Still opening the bundled site data.";  // the note the 90 s step writes
let netChecks = 0;
let netFailed = 0;
let netBroken = 0;
for (const viewport of [{ width: 1440, height: 900 }, { width: 390, height: 844 }]) {
  const at = `${viewport.width} px`;
  const ctx = await browser.newContext({ viewport });
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  const overlay = () => page.evaluate(() => {
    const ov = document.getElementById("loadOverlay");
    const note = document.getElementById("loadNote");
    return { up: !!ov && getComputedStyle(ov).display !== "none", note: note ? note.textContent.trim() : "" };
  });
  const expect = (label, s, up, noteStart) => {
    const ok = s.up === up && (!up || !noteStart || s.note.startsWith(noteStart));
    netChecks++;
    if (!ok) netFailed++;
    console.log(`${ok ? "ok  " : "FAIL"} safety net at ${at}, ${label}: the overlay is ${s.up ? `up, note "${s.note.slice(0, 48)}"` : "down"}` +
      `${ok ? "" : ` (expected ${up ? `up${noteStart ? ` with "${noteStart}..."` : ""}` : "down"})`}`);
  };
  const idle = () => page.waitForFunction(() => !document.documentElement.classList.contains("shiny-busy"), null, { timeout: 60000 });
  try {
    await page.clock.install();
    await page.goto(`${base}/`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForFunction(() => window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected(), null, { timeout: 120000 });
    await idle(); await page.waitForTimeout(1500); await idle();
    await page.evaluate(() => smtLoadStart("safety net check"));
    await page.clock.runFor(89000);
    expect("89 s after a start that never hears loadDone", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(2000);
    expect("91 s", await overlay(), true, LATE_NOTE);
    await page.clock.runFor(5000);
    expect("96 s", await overlay(), false, "");
    await page.evaluate(() => smtLoadStart("first"));
    await page.clock.runFor(92000);
    expect("92 s into a first start", await overlay(), true, LATE_NOTE);
    await page.evaluate(() => { smtLoadDone(); smtLoadStart("second"); });
    expect("a start right after a loadDone at 92 s", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(10000);
    expect("that start 10 s later", await overlay(), true, PAGE_NOTE);
    await page.evaluate(() => smtLoadDone());
    await page.evaluate(() => smtLoadStart("third"));
    await page.clock.runFor(92000);
    await page.evaluate(() => smtLoadStart("fourth"));
    expect("a second start 92 s into a first, no loadDone between", await overlay(), true, PAGE_NOTE);
    await page.clock.runFor(10000);
    expect("that start 10 s later", await overlay(), true, PAGE_NOTE);
    await page.evaluate(() => smtLoadDone());
  } catch (e) {
    netBroken++;
    console.log(`ERR  safety net at ${at}: ${String(e.message).split("\n")[0]}`);
  }
  if (errors.length) console.log(`     ${errors.length} console error${errors.length === 1 ? "" : "s"} in the safety-net page at ${at}; first: ${errors[0].slice(0, 160)}`);
  await ctx.close();
}
await browser.close();
if (broken || netBroken) {
  if (broken) console.log(`${broken} of ${sites.length} sites could not be checked.`);
  if (netBroken) console.log(`The safety net could not be checked at ${netBroken} width${netBroken === 1 ? "" : "s"}.`);
  process.exit(2);
}
console.log(failed ? `${failed} of ${sites.length} sites switched the chosen tab back.` : `All ${sites.length} sites kept the chosen tab.`);
console.log(netFailed ? `${netFailed} of ${netChecks} safety-net checks failed.` : `All ${netChecks} safety-net checks passed.`);
process.exit(failed || netFailed ? 1 : 0);
