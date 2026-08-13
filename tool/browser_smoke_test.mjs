#!/usr/bin/env node
/**
 * Headless browser smoke test for the Thai Journal web app.
 *
 * Drives real user flows in headless Chrome via CDP and reports console
 * errors / exceptions / network failures. Learnings baked in:
 *  - semantics node rects can be corrupt in headless (huge bounds); click via
 *    sane rects when available, otherwise fall back to a small coordinate sweep
 *  - the "new notebook" dialog is a bottom SHEET (no role=dialog)
 *  - text entry goes through flt-text-editing (autofocused field)
 *  - a disabled button loses flt-tappable, so undo-enabled proves a stroke
 *
 * Usage: node tool/browser_smoke_test.mjs [appUrl] [port]
 */
import { spawn } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';

const APP_URL = process.argv[2] ?? 'http://localhost:8080/';
const DEBUG_PORT = Number(process.argv[3] ?? 9232);
const CHROME = process.env.CHROME_PATH ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const SHOT_DIR = 'build/screenshots';
mkdirSync(SHOT_DIR, { recursive: true });

const chrome = spawn(CHROME, [
  '--headless=new', `--remote-debugging-port=${DEBUG_PORT}`, '--no-sandbox',
  '--enable-unsafe-swiftshader', '--window-size=1440,900',
  `--user-data-dir=${process.env.TEMP}/cdp-smoke-${Date.now()}`, 'about:blank',
], { stdio: 'ignore' });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function getPageWsUrl() {
  for (let i = 0; i < 60; i++) {
    try {
      const list = await (await fetch(`http://127.0.0.1:${DEBUG_PORT}/json`)).json();
      const page = list.find((t) => t.type === 'page');
      if (page) return page.webSocketDebuggerUrl;
    } catch { /* retry */ }
    await sleep(250);
  }
  throw new Error('Chrome CDP endpoint never came up');
}

class Cdp {
  constructor(wsUrl) { this.ws = new WebSocket(wsUrl); this.id = 0; this.pending = new Map(); this.listeners = new Map(); }
  async open() {
    await new Promise((res, rej) => { this.ws.onopen = res; this.ws.onerror = rej; });
    this.ws.onmessage = (ev) => {
      const msg = JSON.parse(ev.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        msg.error ? reject(new Error(msg.error.message)) : resolve(msg.result);
      } else if (msg.method) {
        for (const fn of this.listeners.get(msg.method) ?? []) fn(msg.params);
      }
    };
  }
  send(method, params = {}) {
    const id = ++this.id;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  on(method, fn) {
    if (!this.listeners.has(method)) this.listeners.set(method, []);
    this.listeners.get(method).push(fn);
  }
}

const errors = [];
const steps = [];
const logStep = (name, ok, extra = '') => {
  const line = `${ok ? 'PASS' : 'FAIL'}  ${name}${extra ? `  (${extra})` : ''}`;
  steps.push(line);
  console.log(line);
};

const evalJson = async (cdp, expression) => {
  const res = await cdp.send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
  if (res.exceptionDetails) throw new Error('eval failed: ' + JSON.stringify(res.exceptionDetails));
  return res.result.value;
};

const semanticsNodes = (cdp) => evalJson(cdp, `(() => {
  const els = Array.from(document.querySelectorAll('flt-semantics'));
  return els.map((el) => {
    const r = el.getBoundingClientRect();
    return {
      label: (el.textContent || '').trim(),
      role: el.getAttribute('role') || '',
      tappable: el.hasAttribute('flt-tappable'),
      x: r.x, y: r.y, w: r.width, h: r.height,
    };
  });
})()`);

const findLabel = async (cdp, needle) => {
  const nodes = await semanticsNodes(cdp);
  return (
    nodes.find((n) => n.tappable && n.label.includes(needle)) ??
    nodes.find((n) => n.label.includes(needle))
  );
};

const findExact = async (cdp, needle, { role } = {}) => {
  const nodes = await semanticsNodes(cdp);
  return nodes.find((n) => n.label === needle && (!role || n.role === role));
};

const saneRect = (n) => n && n.w > 0 && n.w < 800 && n.h > 0 && n.h < 300 && n.x >= 0 && n.y >= 0;

async function clickAt(cdp, x, y) {
  await cdp.send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y });
  await cdp.send('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', buttons: 1, clickCount: 1 });
  await sleep(100);
  await cdp.send('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 });
}

async function tapLabel(cdp, needle, { retries = 5, verify } = {}) {
  for (let attempt = 1; attempt <= retries; attempt++) {
    const node = await findLabel(cdp, needle);
    if (node && saneRect(node)) {
      await clickAt(cdp, node.x + node.w / 2, node.y + node.h / 2);
      await sleep(700);
      if (!verify || (await verify())) {
        logStep(`tap "${needle}"`, true, attempt > 1 ? `attempt ${attempt}` : '');
        return true;
      }
    }
    await sleep(400);
  }
  logStep(`tap "${needle}"`, false, 'never verified');
  return false;
}

async function tapSweep(cdp, xCandidates, yCandidates, verify) {
  for (const x of xCandidates) {
    for (const y of yCandidates) {
      await clickAt(cdp, x, y);
      await sleep(700);
      if (await verify()) return { x, y };
    }
  }
  return null;
}

const screenshot = async (cdp, name) => {
  const { data } = await cdp.send('Page.captureScreenshot', { format: 'png' });
  writeFileSync(`${SHOT_DIR}/${name}.png`, Buffer.from(data, 'base64'));
};

const waitFor = async (cdp, pred, timeoutMs = 25000) => {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (await pred()) return true;
    await sleep(300);
  }
  return false;
};

const hasAnyLabel = (cdp, needles) => evalJson(cdp, `(() => {
  const labels = Array.from(document.querySelectorAll('flt-semantics')).map((e) => (e.textContent || '').trim());
  return ${JSON.stringify(needles)}.some((n) => labels.some((l) => l.includes(n)));
})()`);

const textEditingValue = (cdp) => evalJson(cdp, `(() => {
  const el = document.querySelector('input[type="text"], input:not([type]), textarea');
  return el ? el.value : null;
})()`);

async function drawStroke(cdp, x, y) {
  await cdp.send('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', buttons: 1, clickCount: 1 });
  for (let i = 1; i <= 8; i++) {
    await cdp.send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: x + i * 20, y: y + i * 8, button: 'left', buttons: 1 });
    await sleep(30);
  }
  await cdp.send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: x + 160, y: y + 64, button: 'left', clickCount: 1 });
}

async function main() {
  const cdp = new Cdp(await getPageWsUrl());
  await cdp.open();

  cdp.on('Runtime.consoleAPICalled', (p) => {
    if (p.type === 'error') errors.push(`console.error: ${(p.args ?? []).map((a) => a.value ?? a.description ?? '').join(' ')}`);
  });
  cdp.on('Runtime.exceptionThrown', (p) => {
    errors.push(`exception: ${p.exceptionDetails?.exception?.description ?? 'unknown'}`);
  });
  cdp.on('Log.entryAdded', (p) => { if (p.entry.level === 'error') errors.push(`log: ${p.entry.text}`); });
  cdp.on('Network.loadingFailed', (p) => { errors.push(`net-fail: ${p.errorText}`); });

  await cdp.send('Page.enable');
  await cdp.send('Runtime.enable');
  await cdp.send('Log.enable');
  await cdp.send('Network.enable');
  await cdp.send('Emulation.setDeviceMetricsOverride', { width: 1440, height: 900, deviceScaleFactor: 1, mobile: false });

  await cdp.send('Page.navigate', { url: APP_URL });
  const ready = await waitFor(cdp, async () => (await semanticsNodes(cdp)).length > 5, 30000);
  logStep('app loaded (semantics present)', ready, ready ? `${(await semanticsNodes(cdp)).length} nodes` : '');
  await screenshot(cdp, '01-bookshelf');

  // ---- bookshelf empty state ----
  logStep('bookshelf empty state', await hasAnyLabel(cdp, ['ยังไม่มีสมุดบันทึก']));

  // ---- create notebook ----
  // The FAB sits bottom-right; its semantics rect is unreliable in headless,
  // so sweep a few candidate points.
  const fab = await tapSweep(cdp, [1400, 1360, 1320], [856, 800, 740, 710, 680],
    () => hasAnyLabel(cdp, ['สมุดใหม่', 'โฟลเดอร์ใหม่']));
  logStep('FAB opens create sheet', !!fab, fab ? `${fab.x},${fab.y}` : '');
  await screenshot(cdp, '02-create-menu');

  const sheetItem = await findExact(cdp, 'สมุดใหม่', { role: 'button' });
  const dlgOpened = await tapLabel(cdp, 'สมุดใหม่', {
    verify: () => hasAnyLabel(cdp, ['พื้นผิวปก', 'สร้าง']),
  });
  logStep('new notebook sheet opens', dlgOpened);
  await screenshot(cdp, '03-new-notebook');

  // ---- type the title - the focused input is a plain <input type=text> ----
  await cdp.send('Input.insertText', { text: 'บันทึกทดสอบเว็บ' });
  await sleep(400);
  const value = await textEditingValue(cdp);
  logStep('type notebook title', value?.includes('บันทึกทดสอบเว็บ') ?? false, `value=${value}`);
  await screenshot(cdp, '04-title-typed');

  // ---- create (exact label - the FAB is สร้างรายการใหม่) ----
  const createBtn = await findExact(cdp, 'สร้าง');
  if (createBtn && saneRect(createBtn)) {
    await clickAt(cdp, createBtn.x + createBtn.w / 2, createBtn.y + createBtn.h / 2);
    await sleep(1500);
  } else {
    logStep('tap "สร้าง"', false, 'create button not found');
  }
  await screenshot(cdp, '05-after-create');
  const card = await findLabel(cdp, 'บันทึกทดสอบเว็บ');
  logStep('notebook appears on shelf', !!card);

  // ---- open the notebook ----
  if (card && saneRect(card)) {
    await clickAt(cdp, card.x + card.w / 2, card.y + card.h / 2);
    await sleep(1500);
    const bookMode = await findLabel(cdp, 'โหมดหน้ากระดาษ');
    logStep('book mode opened', !!bookMode);
    await screenshot(cdp, '06-book-mode');

    // ---- open the canvas editor ----
    if (bookMode && saneRect(bookMode)) {
      await clickAt(cdp, bookMode.x + bookMode.w / 2, bookMode.y + bookMode.h / 2);
      await sleep(1500);
      const undoBefore = await findExact(cdp, 'เลิกทำ', { role: 'button' });
      const undoEnabledBefore = undoBefore?.tappable ?? false;
      await screenshot(cdp, '07-canvas');

      // ---- draw ----
      await drawStroke(cdp, 700, 380);
      await sleep(700);
      await screenshot(cdp, '08-after-draw');
      const undoAfter = await findExact(cdp, 'เลิกทำ', { role: 'button' });
      logStep('draw stroke enables undo', undoAfter?.tappable === true, `before=${undoEnabledBefore} after=${undoAfter?.tappable}`);

      // ---- undo ----
      if (undoAfter?.tappable) {
        await clickAt(cdp, undoAfter.x + undoAfter.w / 2, undoAfter.y + undoAfter.h / 2);
        await sleep(500);
        const redo = await findExact(cdp, 'ทำซ้ำ', { role: 'button' });
        logStep('undo stroke (redo becomes available)', redo?.tappable === true);
      }
    }
  }

  // ---- settings ----
  await cdp.send('Page.navigate', { url: APP_URL });
  await waitFor(cdp, async () => (await semanticsNodes(cdp)).length > 5, 30000);
  await tapLabel(cdp, 'ตั้งค่า', { verify: () => hasAnyLabel(cdp, ['เกี่ยวกับ', 'รูปลักษณ์']) });
  await screenshot(cdp, '09-settings');
  logStep('settings screen opened', await hasAnyLabel(cdp, ['เกี่ยวกับ']));

  // ---- mood ----
  await cdp.send('Page.navigate', { url: APP_URL });
  await waitFor(cdp, async () => (await semanticsNodes(cdp)).length > 5, 30000);
  await tapLabel(cdp, 'บันทึกอารมณ์', { verify: () => hasAnyLabel(cdp, ['อารมณ์']) });
  await screenshot(cdp, '10-mood');
  logStep('mood screen opened', await hasAnyLabel(cdp, ['อารมณ์']));

  console.log('\n===== STEP RESULTS =====');
  for (const s of steps) console.log(s);
  console.log(`\n===== ERRORS (${errors.length}) =====`);
  if (errors.length === 0) console.log('none');
  else for (const e of errors) console.log(' - ' + e);

  cdp.ws.close();
  chrome.kill();
  process.exit(errors.length > 0 ? 2 : 0);
}

main().catch((err) => {
  console.error('FATAL:', err.message);
  chrome.kill();
  process.exit(1);
});
