// Des cités jouées par le bot sur les vraies règles, pour les voir dans Godot à une semaine, un mois, trois mois, un an.
// Ne tourne que sur demande : WRITE_CITIES=<dossier> npx vitest run src/city/__tests__/cites.test.ts
// puis Godot --path <copie du jeu> res://kingdom.tscn -- --sample=<dossier>/thomas-j090.json (tools/cite-sim/render.sh).
// Le bot de rythme choisit déjà la place des maisons et de ce qui les embellit ; ici, en plus, il met ses ateliers à
// l'écart, d'un même côté, comme un joueur qui range sa cité.
import { it } from 'vitest';
import {
  BuildingType, CHARMS, HOME_YAW, Kingdom, MENACE, applyCalamity, closeSites, collect, newKingdom, placeContext, population, rng, startBuild,
  townFreeNear, zoneRings,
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

/** Une place pour un atelier : à droite de la vue d'accueil, derrière la place, au hasard à quelques mètres près. */
function pick(k: Kingdom, type: BuildingType, rand: () => number): { i: number; j: number } | null {
  const [a, b] = [12 + rand() * 8, -10 + rand() * 12];
  return townFreeNear(type, RIGHT[0] * a + TOWARD[0] * b, RIGHT[1] * a + TOWARD[1] * b, placeContext(k));
}

function play(seed: number, profile: keyof typeof SCROLL, focus: [number, number][], snaps: number[], name: string, fs: { writeFileSync(p: string, d: string): void }) {
  const rand = rng(seed * 7919 + 1);
  const where = rng(seed * 31 + 7);
  const k = newKingdom(0, seed);
  const bot = new Bot(k, rand);
  type Build = (type: BuildingType, at?: { i: number; j: number } | null) => boolean;
  const open = bot as unknown as { build: Build };
  const usual: Build = open.build.bind(bot);
  open.build = (type, at) => {
    if (type === 'house' || CHARMS.includes(type)) return usual(type, at);
    const spot = pick(k, type, where);
    return !!spot && startBuild(k, type, spot.i, spot.j).ok;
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
      // Le chantier du moment n'y est pas : dans l'appli, il n'existe que pendant un blocage.
      if (ENV.CITES_SAVES) {
        const save = structuredClone(k);
        closeSites(save);
        fs.writeFileSync(`${OUT}/${file}.save.json`, JSON.stringify(save));
      }
      const count: Record<string, number> = {};
      for (const b of k.buildings) count[b.type] = (count[b.type] ?? 0) + 1;
      console.log(file, 'hab', population(k), 'palier', k.tier, 'étages', k.floors, 'rempart', zoneRings(k),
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
