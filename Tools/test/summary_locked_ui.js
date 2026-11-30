// The Discord summary every few hours is in Premium: in Classic its row is in Settings > Discord notifications
// with the Premium tag, it stays Off, and a click says it's a Premium feature instead of changing it.
// node summary_locked_ui.js <macro folder> <shot dir>   (headless Chromium, the page with a demo state)
const { chromium } = require("playwright"); const fs = require("fs");
const [base, out] = process.argv.slice(2);
const demo = JSON.parse(fs.readFileSync(base + "/Tools/test/demo_state.json", "utf8").replace(/^﻿/, ""));
let fails = 0;
const check = (name, ok, detail = "") => { console.log((ok ? "PASS " : "FAIL ") + name + (ok ? "" : ": " + detail)); if (!ok) fails++; };

(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1423, height: 900 } });
  p.errors = []; p.on("pageerror", (e) => p.errors.push(e.message));
  await p.addInitScript(() => {
    window.__sent = [];
    window.chrome = { webview: { postMessage: (m) => window.__sent.push(JSON.parse(m)), addEventListener() {} } };
  });
  await p.goto("file://" + base + "/UI/index.html"); await p.waitForTimeout(200);
  const st = JSON.parse(JSON.stringify(demo)); st.edition = "classic";
  await p.evaluate((s) => { try { localStorage.setItem("page", "settings"); } catch (e) {} window.ui.init(s); }, st);
  await p.waitForTimeout(400);
  const info = await p.evaluate(() => {
    const sel = document.querySelector("#hookEvery"), row = sel && sel.closest("[data-premium]"), pane = sel && sel.closest(".pane");
    return { has: !!sel, inDiscord: !!pane && /Discord/.test(pane.querySelector("h3").textContent), locked: !!row,
      tag: !!row && !!row.querySelector(".prem-tag"), shown: sel ? sel.options[sel.selectedIndex].textContent : "" };
  });
  check("the Summary list is in Discord notifications", info.has && info.inDiscord, JSON.stringify(info));
  check("  marked Premium", info.locked && info.tag, JSON.stringify(info));
  check("  shows Off", info.shown === "Off", info.shown);
  try { await p.click("#hookEvery", { timeout: 2000 }); } catch (e) {}
  await p.waitForTimeout(200);
  const toasts = await p.$$eval("#toasts .toast", (els) => els.map((e) => e.textContent));
  const sent = await p.evaluate(() => window.__sent.filter((m) => m.cmd === "set" && m.key === "hookEvery"));
  check("a click: it's a Premium feature, nothing changed", toasts.some((t) => /Premium feature/.test(t)) && sent.length === 0, JSON.stringify([toasts, sent]));
  check("no page errors", p.errors.length === 0, p.errors.join(" | "));
  await b.close();
  console.log(fails ? "FAILED " + fails : "ALL PASSED");
  process.exit(fails ? 1 : 0);
})();
