// Les vraies sauvegardes et de grosses cités d'avant, rangées dans les quartiers.
import { it, expect } from 'vitest';
import fs from 'node:fs';
import { Kingdom, settle, population, homeLevel } from '../src/rules';
import { citySnapshot } from '../src/city/snapshot';
import { setLang } from '../src/i18n';
setLang('fr');
const OUT = 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/out';
const files = [
  ['pixel', 'C:/Users/Steven-PC/calamity-sauvegardes/2026-12-16/kingdom.json'],
  ['pixel-quadrillage', 'C:/Users/Steven-PC/calamity-sauvegardes/2026-12-16/kingdom-quadrillage.json'],
  ...fs.readdirSync(`${OUT}/vieux`).filter((f) => f.endsWith('.save.json')).map((f) => [f.replace('.json.save.json', ''), `${OUT}/vieux/${f}`]),
] as [string, string][];
for (const [name, path] of files) it(name, () => {
  const k = JSON.parse(fs.readFileSync(path, 'utf8')) as Kingdom;
  const before = k.buildings.length, q = k.queue.length;
  const t = performance.now();
  expect(settle(k)).toBe(true);
  const ms = performance.now() - t;
  const by: Record<string, number> = {};
  for (const b of k.buildings) { const t2 = b.type === "house" ? `maison${homeLevel(k, b)}` : b.type; by[t2] = (by[t2] ?? 0) + 1; }
  console.log(name, `étages ${k.floors} tier ${k.tier} bâtiments ${before}->${k.buildings.length} file ${q}->${k.queue.length} hab ${population(k)} ${ms.toFixed(0)} ms`, JSON.stringify(by));
  const s = citySnapshot(k);
  fs.writeFileSync(`${OUT}/migre-${name}.json`, JSON.stringify(s));
  expect(k.buildings.length).toBe(before);
});
