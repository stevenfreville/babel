import { it } from 'vitest';
import fs from 'node:fs';
import { Kingdom, BuildingType, homeLevelAt, homesAround, nearestFree, placeContext, placeError, settle, townFree, townOutline, townPose, townCenter } from '../src/rules';
import { cityModel, citySnapshot } from '../src/city/snapshot';
import { setLang } from '../src/i18n';
setLang('fr');
const OUT = 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/out';
const load = (p: string) => { const k = JSON.parse(fs.readFileSync(p, 'utf8')) as Kingdom; settle(k); return k; };
const A = Math.PI / 2 - 0.62;
function put(name: string, k: Kingdom, type: BuildingType, want: (p: { i: number; j: number }) => number) {
  const ctx = placeContext(k);
  const t = performance.now();
  const lines = townOutline(type, ctx);
  const ms = performance.now() - t;
  let best = { i: -1, j: -1 }, s = -1e9;
  for (const p of townFree(type, ctx)) { const v = want(p); if (v > s) { s = v; best = p; } }
  const { rect, pol } = townPose(k.seed, type, best.i, best.j);
  const m = cityModel(type, type === 'house' ? homeLevelAt(k, best.i, best.j) : 1);
  fs.writeFileSync(`${OUT}/pose-${name}.json`, JSON.stringify({ lines, rect, pol, ok: true, type: m.type, fit: m.fit }));
  fs.writeFileSync(`${OUT}/pose-${name}-cite.json`, JSON.stringify({ ...citySnapshot(k), floorTag: null }));
  console.log(name, type, lines.length, 'traits', JSON.stringify(lines).length, 'octets', ms.toFixed(1), 'ms', placeError(k, type, best.i, best.j), best);
}
it('pose', () => {
  const pixel = load('C:/Users/Steven-PC/calamity-sauvegardes/2026-12-16/kingdom.json');
  const front = (k: Kingdom, type: BuildingType) => (p: { i: number; j: number }) => { const [x, z] = townCenter(k.seed, type, p.i, p.j)!; return Math.cos(Math.atan2(z, x) - A) * 14 - Math.abs(Math.hypot(x, z) - 14); };
  put('pixel-maison', pixel, 'house', front(pixel, 'house'));
  const t = load(`${OUT}/neuf/thomas-j030.save.json`);
  put('thomas-jardin', t, 'garden', (p) => homesAround(t, 'garden', p.i, p.j).length + front(t, 'garden')(p) * 0.3);
  put('thomas-carriere', t, 'quarry', front(t, 'quarry'));
  const s = load(`${OUT}/neuf/sophie-j365.save.json`);
  put('sophie-maison', s, 'house', (p) => homeLevelAt(s, p.i, p.j) + front(s, 'house')(p) * 0.1);
});
