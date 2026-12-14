// Des cités jouées par le bot sur les vraies règles, pour les voir dans Godot à une semaine, un mois, trois mois, un an.
// Ne tourne que sur demande : WRITE_CITIES=<dossier> npx vitest run src/city/__tests__/cites.test.ts
// puis Godot --path <copie du jeu> res://kingdom.tscn -- --sample=<dossier>/thomas-j090.json (tools/cite-sim/render.sh).
// Le bot de rythme pose au plus près de la tour ; ici il pose comme un joueur : près de la tour et de ses voisins,
// les ateliers d'un côté et les grandes maisons de l'autre, un jardin tous les cinq bâtiments.
import { it } from 'vitest';
import {
  BuildingType, CELL_M, HOME_YAW, Kingdom, MENACE, applyCalamity, collect, fanCenter, fanLotsNearFirst, footprint, newKingdom, occupied,
  placeContext, placeError, population, rng, startBuild, zoneRings,
} from '../../rules';
import { ACCEPT, Bot, FOCUS_PER_DAY, SCROLL, calamityLevels } from '../../rules/__tests__/bot';
import { setLang } from '../../i18n';
import { citySnapshot } from '../snapshot';

setLang('fr');
const HOUR = 3_600_000;
const ENV = (globalThis as { process?: { env: Record<string, string | undefined> } }).process?.env ?? {};
const OUT = ENV.WRITE_CITIES;
// CITES_DAYS=3,7,14 : d'autres jours que ceux d'office (les images du site et du store, tools/rendus).
const DAYS = ENV.CITES_DAYS?.split(',').map(Number);
const RIGHT = [Math.cos(HOME_YAW), -Math.sin(HOME_YAW)] as const;
const TOWARD = [Math.sin(HOME_YAW), Math.cos(HOME_YAW)] as const;
const FAMILY: Partial<Record<BuildingType, 'riche' | 'prod'>> = { villa: 'riche', palace: 'riche', sawmill: 'prod', brickworks: 'prod', quarry: 'prod' };

function pick(k: Kingdom, type: BuildingType, rand: () => number, garden = false): { i: number; j: number } | null {
  const ctx = placeContext(k);
  const fam = FAMILY[type] ?? 'logis';
  const goal = { logis: [-0.5, 0.5], riche: [0.3, 1.0], prod: [0.7, -0.7] }[fam];
  let gx = goal[0]! * RIGHT[0] + goal[1]! * TOWARD[0], gz = goal[0]! * RIGHT[1] + goal[1]! * TOWARD[1];
  const n = Math.hypot(gx, gz);
  gx /= n; gz /= n;
  const zoneW = { logis: 1.2, riche: 2.4, prod: 4.0 }[fam];
  let best: { i: number; j: number } | null = null, bestScore = Infinity;
  for (const [i, j] of fanLotsNearFirst(ctx.rings)) {
    if (placeError(k, type, i, j, ctx) !== null) continue;
    // Ses voisins : les parcelles d'à côté dans le rang, et celle qui lui tourne le dos dans l'îlot. Toute parcelle
    // donne sur une rue : plus besoin de chercher un accès.
    const own = new Set(footprint(type, i, j).map(([a, b]) => `${a},${b}`));
    let near = 0;
    for (const [ci, cj] of footprint(type, i, j)) {
      for (const [oi, oj] of [[ci - 1, cj], [ci + 1, cj], [ci, cj ^ 1]]) {
        if (!own.has(`${oi},${oj}`) && ctx.occ.has(`${oi},${oj}`)) near++;
      }
    }
    // En pas de 2,5 m, comme sur le quadrillage : les mêmes poids.
    const [mx, mz] = fanCenter(type, i, j);
    const x = mx / CELL_M, z = mz / CELL_M;
    const r = Math.hypot(x, z);
    const cos = (x * gx + z * gz) / Math.max(r, 1e-6);
    const score = garden
      ? r * 0.5 - Math.min(near, 2) * 1.2 + rand() * 1.5
      : r * 0.7 - Math.min(near, 3) * 0.55 + (1 - cos) * zoneW + rand() * 0.7;
    if (score < bestScore) { bestScore = score; best = { i, j }; }
  }
  return best;
}

function play(seed: number, profile: keyof typeof SCROLL, focus: [number, number][], snaps: number[], name: string, fs: { writeFileSync(p: string, d: string): void }) {
  const rand = rng(seed * 7919 + 1);
  const where = rng(seed * 31 + 7);
  const k = newKingdom(0, seed);
  const bot = new Bot(k, rand);
  let placed = 0;
  (bot as unknown as { build(t: BuildingType): boolean }).build = (type) => {
    const at = pick(k, type, where);
    if (!at) throw new Error(`plus de place pour ${type}`);
    const ok = startBuild(k, type, at.i, at.j).ok;
    if (ok && ++placed % 5 === 0) {
      const g = pick(k, 'garden', where, true);
      if (g) k.buildings.push({ id: k.nextId++, type: 'garden', i: g.i, j: g.j, state: 'built' });
    }
    return ok;
  };
  const [badDays, over] = SCROLL[profile];
  let weekBad = new Set<number>();
  for (let day = 0; day < Math.max(...snaps); day++) {
    if (day % 7 === 0) {
      const week = [0, 1, 2, 3, 4, 5, 6].sort(() => rand() - 0.5);
      weekBad = new Set(week.slice(0, badDays));
    }
    for (let hour = 0; hour < 24; hour++) {
      const t = (day * 24 + hour + 1) * HOUR;
      collect(k, t);
      for (const [h, mins] of focus) if (h === hour) bot.focus(mins);
      if (hour === 22 && weekBad.has(day % 7)) {
        const levels = calamityLevels(over);
        if (rand() < ACCEPT[0]) bot.focus(MENACE.blockMinutes);
        else for (const lvl of levels) applyCalamity(k, lvl, `d${day}-${lvl}`, t);
      }
    }
    if (snaps.includes(day + 1)) {
      const s = citySnapshot(k);
      const file = `${name}-j${String(day + 1).padStart(3, '0')}`;
      fs.writeFileSync(`${OUT}/${file}.json`, JSON.stringify(s));
      // CITES_SAVES=1 : la sauvegarde elle-même, à poser dans l'appli (files/kingdom.json) pour y voir la même cité.
      if (ENV.CITES_SAVES) fs.writeFileSync(`${OUT}/${file}.save.json`, JSON.stringify(k));
      const count: Record<string, number> = {};
      for (const b of k.buildings) count[b.type] = (count[b.type] ?? 0) + 1;
      console.log(file, 'hab', population(k), 'palier', k.tier, 'étages', k.floors, 'anneaux', zoneRings(k), 'parcelles', occupied(k).size,
        'bâtiments', k.buildings.length, JSON.stringify(count), 'rues', s.plan.edges.length, 'json', JSON.stringify(s).length);
    }
  }
}

it.skipIf(!OUT)('écrit les cités de Thomas (moyen) et de Sophie (assidue)', async () => {
  // Sans les types de Node dans l'appli : un import par nom.
  const fsName = 'node:fs';
  const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(p: string, d: string): void; mkdirSync(p: string, o: object): void };
  fs.mkdirSync(OUT!, { recursive: true });
  play(11, 'typique', FOCUS_PER_DAY, DAYS ?? [7, 30, 90, 365], 'thomas', fs);
  play(23, 'sage', [[8, 60], [13, 45], [20, 60]], DAYS ?? [90, 365], 'sophie', fs);
}, 120_000);
