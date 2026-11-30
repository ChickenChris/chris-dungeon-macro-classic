// A unit that takes more room, like a farm (Chris 30 Nov: "farms like bulma are placed a bit further away as she
// takes more space?"): a "More room" switch on each slot of the Units page, under Hill unit. It shows what's
// saved, and a click sends slot <n> farm 1 (the macro keeps the other units further from that one).
// node farm_room_ui.js <macro folder> <shot dir>   (headless Chromium, the page with a demo state)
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
  const st = JSON.parse(JSON.stringify(demo));
  st.cfg.slots.forEach((s, i) => { s.farm = i === 2 ? 1 : 0; });
  delete st.cfg.slots[4].farm;                           // a slot saved before the switch existed
  await p.evaluate((s) => { try { localStorage.setItem("page", "units"); } catch (e) {} window.ui.init(s); }, st);
  await p.waitForTimeout(400);
  const rows = await p.evaluate(() => [...document.querySelectorAll("#slots .slot")].map((c) => {
    const sw = c.querySelector('.switch[data-p="farm"]'), row = sw && sw.closest(".row");
    return { has: !!sw, on: !!sw && sw.classList.contains("on"), label: row ? row.querySelector(".lbl").textContent.trim() : "",
      tip: row ? row.title : "", visible: !!sw && sw.getBoundingClientRect().width > 0 };
  }));
  check("6 slots, each with a More room switch", rows.length === 6 && rows.every((r) => r.has && r.visible), JSON.stringify(rows));
  check("  labelled More room", rows.every((r) => r.label === "More room"), rows.map((r) => r.label).join(","));
  check("  its tip says what it's for (a farm like Bulma)", rows.every((r) => /Bulma/.test(r.tip) && /room|space/i.test(r.tip)), rows[0] && rows[0].tip);
  check("slot 3 saved as a farm: on, the others off", rows.map((r) => r.on ? 1 : 0).join("") === "001000", rows.map((r) => r.on ? 1 : 0).join(""));
  const click = async (sel) => { try { await p.click(sel, { timeout: 2000 }); } catch (e) {} await p.waitForTimeout(150); };
  await click('#slots .slot[data-i="0"] .switch[data-p="farm"]');
  let sent = await p.evaluate(() => window.__sent.filter((m) => m.cmd === "slot" && m.prop === "farm"));
  check("a click on slot 1's: slot 1 farm 1 sent", sent.some((m) => m.i === 1 && m.value === 1), JSON.stringify(sent));
  await click('#slots .slot[data-i="2"] .switch[data-p="farm"]');
  sent = await p.evaluate(() => window.__sent.filter((m) => m.cmd === "slot" && m.prop === "farm"));
  check("  slot 3's off again: slot 3 farm 0 sent", sent.some((m) => m.i === 3 && m.value === 0), JSON.stringify(sent));
  check("no page errors", p.errors.length === 0, p.errors.join(" | "));
  if (out) await p.locator("#slots").screenshot({ path: out + "/farm_room.png" });
  await b.close();
  console.log(fails ? "FAILED " + fails : "ALL PASSED");
  process.exit(fails ? 1 : 0);
})();
