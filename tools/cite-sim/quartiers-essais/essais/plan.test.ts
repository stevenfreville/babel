import { it } from 'vitest';
import { writeFileSync } from 'node:fs';
import { BUILDINGS, STEP_M, BuildingType, newKingdom, townFootprint, townFree, townFreeNear, townNearestFree, townOutline, townPlan, townPose, wallAt } from '../src/rules';

const C: Record<string, string> = { house: '#c98f5a', garden: '#7fa66b', market: '#c25b4a', fountain: '#6fa3c0', statue: '#e8e2d2', sawmill: '#8a6a45', brickworks: '#a5542f', quarry: '#b9b4a8' };
export function svg(seed: number, b: { type: BuildingType; i: number; j: number }[], rings: number, outline?: BuildingType) {
  const p = townPlan(seed, b, rings), R = p.wall + 3;
  const occ = new Set<number>(b.flatMap((x) => townFootprint(x.type, x.i, x.j)));
  const rect = (q: number[], f: string, o = 1) => `<g transform="translate(${q[0]},${q[1]}) rotate(${(-q[2]! * 180) / Math.PI})"><rect x="${-q[3]! / 2}" y="${-q[4]! / 2}" width="${q[3]}" height="${q[4]}" fill="${f}" opacity="${o}"/><line x1="-.5" x2=".5" y1="${q[4]! / 2}" y2="${q[4]! / 2}" stroke="#222" stroke-width=".25"/></g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${-R} ${-R} ${2 * R} ${2 * R}" width="900"><rect x="${-R}" y="${-R}" width="200" height="200" fill="#e7cf9e"/><circle r="${p.wall}" fill="none" stroke="#8d6b48" stroke-width="1.2"/><circle r="9" fill="#cdb28a"/><circle r="4.8" fill="#8d6b48"/>${p.edges.map((e) => `<line x1="${e[0]}" y1="${e[1]}" x2="${e[2]}" y2="${e[3]}" stroke="#b8935f" stroke-width="${e[4] * 2}" stroke-linecap="round"/>`).join('')}${p.fields.map((f) => rect([f[0], f[1], f[2], f[4], f[4]], '#b9c27a', 0.6)).join('')}${b.map((x) => { const q = townPose(seed, x.type, x.i, x.j); return rect(q.rect, C[x.type]!, 0.55) + rect([q.pol[0], q.pol[1], q.pol[2], ((BUILDINGS[x.type].core ?? Math.min(BUILDINGS[x.type].w, BUILDINGS[x.type].d)) * STEP_M) * 0.8, ((BUILDINGS[x.type].core ?? BUILDINGS[x.type].d) * STEP_M) * 0.8], C[x.type]!); }).join('')}${outline ? townOutline(outline, { seed, occ, rings }).map((l) => `<line x1="${l[0]}" y1="${l[1]}" x2="${l[2]}" y2="${l[3]}" stroke="#fff3c4" stroke-width=".2" stroke-dasharray=".5 .3"/>`).join('') : ''}</svg>`;
}

it('capacité', () => {
  for (const rings of [1, 2, 3, 5]) {
    const n: number[] = [];
    let ms = 0;
    for (let seed = 1; seed <= 12; seed++) {
      const k = newKingdom(0, seed * 7717);
      const occ = new Set(k.buildings.flatMap((x) => townFootprint(x.type, x.i, x.j)));
      let c = k.buildings.length;
      const t = performance.now();
      for (;;) {
        const c0 = { seed: k.seed, occ, rings }; const n0 = townNearestFree('house', c0); const p0 = n0 && townPose(k.seed, 'house', n0.i, n0.j).rect; const s = p0 && townFreeNear('house', p0[0], p0[1], c0, 5);
        if (!s) break;
        for (const x of townFootprint('house', s.i, s.j)) occ.add(x);
        c++;
      }
      ms += performance.now() - t;
      n.push(c);
    }
    console.log('rempart', wallAt(rings), 'bâtiments :', n.join(' '), 'ms', Math.round(ms / 12));
  }
  // une ville tirée au hasard
  for (const [seed, rings, n] of [[1850214507, 1, 24], [1850214507, 2, 45], [99, 3, 90]] as const) {
    const k = newKingdom(0, seed);
    const b: { type: BuildingType; i: number; j: number }[] = [...k.buildings];
    const bag: BuildingType[] = ['house', 'house', 'house', 'garden', 'house', 'market', 'house', 'sawmill', 'house', 'fountain', 'house', 'brickworks', 'statue', 'house', 'house'];
    let r = 7;
    const rand = () => (r = (r * 16807) % 2147483647) / 2147483647;
    while (b.length < n) {
      const occ = new Set<number>(b.flatMap((x) => townFootprint(x.type, x.i, x.j)));
      const type = bag[b.length % bag.length]!;
      const L = townFree(type, { seed, occ, rings }).slice(0, 60);
      if (!L.length) break;
      b.push({ type, ...L[Math.floor(rand() * L.length)]! });
    }
    const t = performance.now();
    const out = svg(seed, b, rings, 'house');
    console.log('svg', seed, rings, b.length, Math.round(performance.now() - t), 'ms');
    writeFileSync(`${process.env.OUT}/plan-${rings}.svg`, out);
  }
});
