// node vue.mjs <page.html> <sortie> <largeur> <hauteur> <mobile 0|1> [pas|y1,y2,...]
// Parcourt la page écran par écran dans un Chrome sans fenêtre, et range une image par écran.
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { pathToFileURL } from 'node:url';
import { join, dirname } from 'node:path';

const [, , page, out, w, h, mobile, ys] = process.argv;
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', ['--headless=new', '--hide-scrollbars', '--no-first-run', '--allow-file-access-from-files',
  `--remote-debugging-port=${port}`, `--user-data-dir=${mkdtempSync(join(tmpdir(), 'vue-'))}`, 'about:blank'], { stdio: 'ignore' });
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
try {
  let tabs;
  for (let k = 0; k < 40 && !tabs; k++) { await wait(250); tabs = await fetch(`http://127.0.0.1:${port}/json`).then((r) => r.json()).catch(() => null); }
  const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
  await new Promise((r) => { ws.onopen = r; });
  let id = 0; const pend = new Map();
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data);
    if (d.id) { pend.get(d.id)?.(d.result ?? d.error); pend.delete(d.id); }
    if (d.method === 'Runtime.exceptionThrown') console.log('ERREUR', d.params.exceptionDetails.exception?.description ?? d.params.exceptionDetails.text);
    if (d.method === 'Network.loadingFailed' && !d.params.canceled) console.log('ÉCHEC', d.params.type, d.params.errorText);
  };
  const cdp = (method, params = {}) => new Promise((r) => { pend.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
  const js = async (e) => (await cdp('Runtime.evaluate', { expression: e, returnByValue: true, awaitPromise: true })).result?.value;
  await cdp('Page.enable'); await cdp('Runtime.enable'); await cdp('Network.enable');
  await cdp('Emulation.setDeviceMetricsOverride', { width: +w, height: +h, deviceScaleFactor: +mobile ? 2 : 1, mobile: !!+mobile });
  await cdp('Page.navigate', { url: pathToFileURL(page).href + (process.env.HASH ?? '') });
  await wait(2500);
  console.log('polices', await js('[...document.fonts].filter(f=>f.status==="loaded").map(f=>f.family+" "+f.weight).join(", ")'));
  console.log('hauteur', await js('document.documentElement.scrollHeight'), 'débord', await js('document.documentElement.scrollWidth - innerWidth'));
  console.log('trop large :', await js(`[...document.querySelectorAll('h1,h2,h3,p,b,li,summary,a')].filter(e=>{const r=e.getBoundingClientRect();return r.width&&(r.right>innerWidth+1||e.scrollWidth>e.clientWidth+2&&getComputedStyle(e).display!=='inline')&&!e.closest('.paliers')&&!e.closest('[aria-hidden]')}).map(e=>e.tagName+':'+e.textContent.slice(0,40)).join(' | ')`));
  const H = await js('document.documentElement.scrollHeight');
  const list = ys && ys.includes(',') ? ys.split(',').map(Number) : Array.from({ length: Math.ceil(H / +(ys ?? h)) }, (_, k) => k * +(ys ?? h));
  mkdirSync(dirname(out), { recursive: true });
  for (const [k, y] of list.entries()) {
    await js(`scrollTo({top:${y},behavior:'instant'})`); await wait(+(process.env.ATT ?? 650));
    const s = await cdp('Page.captureScreenshot', { format: 'jpeg', quality: 85 });
    writeFileSync(`${out}-${String(k).padStart(2, '0')}.jpg`, Buffer.from(s.data, 'base64'));
  }
  console.log('écrans', list.length);
} finally { chrome.kill(); }
