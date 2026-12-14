// Les vitrines des niveaux d'atelier dans le vrai plan (l'éventail) : cinq ateliers d'un type, tournés vers la vue
// d'accueil, aux niveaux 1, 2, 3, 5 et 8, au milieu de quelques maisons. Lit les règles du dépôt, n'y écrit rien.
import {
  BUILDINGS, BuildingType, Kingdom, applyFocus, nearestFree, newKingdom, startBuild,
} from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules';
import { HOME_ANGLE, fanCenter, fanFits, fanLotsNearFirst, fanPlaceError, fanOccupied } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules/fan';
import { setLang } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/i18n';
import { citySnapshot } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/city/snapshot';

setLang('fr');
const T0 = Date.UTC(2026, 11, 8, 8);
const OUT = 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/594037229401/scratchpad/niveaux/samples';
const LEVELS = [1, 2, 3, 5, 8];

function city(type: BuildingType, gap: number, houses: number): { k: Kingdom; ids: number[] } {
  const k = newKingdom(T0, 20261207);
  k.res = { wood: 1e6, brick: 1e6, marble: 1e6 };
  k.tier = 3;
  k.floors = 55;
  (k as unknown as { floorsBest: number }).floorsBest = 55;
  const rings = 3;
  const deep = BUILDINGS[type].d === 2;
  const picked: [number, number][] = [];
  const ids: number[] = [];
  for (const [i, j] of fanLotsNearFirst(rings)) {
    if (ids.length === LEVELS.length) break;
    if (deep ? j % 2 !== 0 : j % 2 !== 1) continue;   // tourné vers le dehors, donc vers la vue d'accueil
    if (!fanFits(type, i, j)) continue;
    if (fanPlaceError(type, i, j, { occ: fanOccupied(k.buildings), rings })) continue;
    const [x, z] = fanCenter(type, i, j);
    const a = Math.atan2(z, x) - HOME_ANGLE;
    if (Math.cos(a) < (deep ? 0.3 : 0.5)) continue;
    if (picked.some(([px, pz]) => Math.hypot(px - x, pz - z) < gap)) continue;
    const r = startBuild(k, type, i, j);
    if (!r.ok) continue;
    applyFocus(k, 2000);
    picked.push([x, z]);
    ids.push(r.id!);
  }
  ids.forEach((id, n) => { k.buildings.find((b) => b.id === id)!.lvl = LEVELS[n]; });
  for (let n = 0; n < houses; n++) {
    const t: BuildingType = n % 4 === 3 ? 'garden' : 'house';
    const at = nearestFree(k, t);
    if (!at) break;
    startBuild(k, t, at.i, at.j);
    applyFocus(k, 2000);
  }
  return { k, ids };
}

// Le rang : trois ateliers d'un type côte à côte sur la même rue, face à la vue d'accueil, aux niveaux 1, 2 et 3
// de gauche à droite. Pour comparer les modèles sous le même angle.
function row(type: BuildingType, houses: number): { k: Kingdom; n: number; j: number } {
  const deep = BUILDINGS[type].d === 2;
  const right = [Math.cos(Math.PI / 2 - HOME_ANGLE), -Math.sin(Math.PI / 2 - HOME_ANGLE)];
  const rings = 3;
  const fresh = (): Kingdom => {
    const k = newKingdom(T0, 20261207);
    k.res = { wood: 1e6, brick: 1e6, marble: 1e6 };
    k.tier = 3;
    k.floors = 55;
    (k as unknown as { floorsBest: number }).floorsBest = 55;
    return k;
  };
  // Sur chaque rue tournée vers la vue d'accueil, tous les lots qui tiennent, puis les trois voisins les plus serrés.
  let best: { j: number; lots: { i: number; s: number }[]; span: number } | undefined;
  for (const j of deep ? [2, 4, 0] : [3, 5, 1]) {
    const k = fresh();
    const put: { i: number; s: number }[] = [];
    for (const [i, q] of fanLotsNearFirst(rings)) {
      if (q !== j || !fanFits(type, i, q)) continue;
      const [x, z] = fanCenter(type, i, q);
      if (Math.cos(Math.atan2(z, x) - HOME_ANGLE) < 0.55) continue;
      if (fanPlaceError(type, i, q, { occ: fanOccupied(k.buildings), rings })) continue;
      if (!startBuild(k, type, i, q).ok) continue;
      put.push({ i, s: x * right[0] + z * right[1] });
    }
    put.sort((a, b) => a.s - b.s);
    for (let n = 0; n + 2 < put.length; n++) {
      const span = put[n + 2].s - put[n].s;
      const mid = Math.abs(put[n + 1].s);
      if (!best || span < best.span - 0.3 || (Math.abs(span - best.span) <= 0.3 && mid < Math.abs(best.lots[1].s))) {
        best = { j, lots: put.slice(n, n + 3), span };
      }
    }
  }
  if (!best) throw new Error(`pas de rang pour ${type}`);
  const k = fresh();
  best.lots.forEach((l, n) => {
    const r = startBuild(k, type, l.i, best!.j);
    if (!r.ok) throw new Error(`lot refusé ${l.i}`);
    applyFocus(k, 2000);
    k.buildings.find((b) => b.id === r.id)!.lvl = n + 1;
  });
  for (let n = 0; n < houses; n++) {
    const t: BuildingType = n % 4 === 3 ? 'garden' : 'house';
    const at = nearestFree(k, t);
    if (!at) break;
    startBuild(k, t, at.i, at.j);
    applyFocus(k, 2000);
  }
  return { k, n: 3, j: best.j * 100 + Math.round(best.span) };
}

describe('rangs', () => {
  it('écrit les trois rangs', async () => {
    const fsName = 'node:fs';
    const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(path: string, data: string): void; mkdirSync(p: string, o: object): void };
    fs.mkdirSync(OUT, { recursive: true });
    const notes: string[] = [];
    for (const type of ['sawmill', 'brickworks', 'quarry'] as BuildingType[]) {
      const { k, n, j } = row(type, 14);
      const s = citySnapshot(k) as unknown as { buildings: { id: number; lvl?: number }[] };
      for (const b of s.buildings) {
        const lvl = k.buildings.find((q) => q.id === b.id)?.lvl;
        if (lvl) b.lvl = lvl;
      }
      fs.writeFileSync(`${OUT}/rang-${type}.json`, JSON.stringify(s));
      notes.push(`${type}: ${n} ateliers au rang ${j}`);
    }
    fs.writeFileSync(`${OUT}/rang.txt`, notes.join('\n'));
    expect(notes).toHaveLength(3);
  });
});

describe('vitrines', () => {
  it('écrit les trois cités', async () => {
    const fsName = 'node:fs';
    const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(path: string, data: string): void; mkdirSync(p: string, o: object): void };
    fs.mkdirSync(OUT, { recursive: true });
    const notes: string[] = [];
    for (const [type, gap] of [['sawmill', 7], ['brickworks', 7], ['quarry', 9]] as [BuildingType, number][]) {
      const { k, ids } = city(type, gap, 14);
      const s = citySnapshot(k) as unknown as { buildings: { id: number; lvl?: number }[] };
      for (const b of s.buildings) {
        const lvl = k.buildings.find((q) => q.id === b.id)?.lvl;
        if (lvl) b.lvl = lvl;
      }
      fs.writeFileSync(`${OUT}/eventail-${type}.json`, JSON.stringify(s));
      notes.push(`${type}: ${ids.length} ateliers, ${k.buildings.length} bâtiments`);
    }
    fs.writeFileSync(`${OUT}/eventail.txt`, notes.join('\n'));
    expect(notes.join(' ')).not.toMatch(/: [0-4] ateliers/);
  });
});
