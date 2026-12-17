// Les cités des prototypes de logements (tools/logis) : un défilé des six marches sur le sable, et la même cité bâtie
// tout en cabanons, tout en maisons, tout en villas, tout en palais et domaines. Lit les règles de l'appli, n'y écrit rien.
//   LOGIS_OUT=<dossier> npx vitest run --config ../tools/logis/vitest.config.mjs   (depuis app/)
import { it } from 'vitest';
import { BUILDINGS, BuildingType, fanArc, fanCenter, fanFits, fanFootprint, fanLotsNearFirst, fanPose, newKingdom } from '../../app/src/rules';
import { HOME_ANGLE, fanBand } from '../../app/src/rules/fan';
import { setLang } from '../../app/src/i18n';
import { citySnapshot } from '../../app/src/city/snapshot';

setLang('fr');
const ENV = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env;
const OUT = ENV.LOGIS_OUT!;
const YAW = 0.62;

type Step = 'cabanon' | 'maison' | 'brique' | 'villa' | 'palais' | 'domaine';
/** Ce que chaque marche est pour le jeu : son type, son emprise, son modèle (rien : celui du jeu). */
const STEP: Record<Step, { type: BuildingType; w: number; d: number; skins?: string[] }> = {
  cabanon: { type: 'house', w: 1, d: 1, skins: ['logis-cabanon-a', 'logis-cabanon-b', 'logis-cabanon-c'] },
  maison: { type: 'house', w: 1, d: 1 },
  brique: { type: 'brickHouse', w: 1, d: 1 },
  villa: { type: 'villa', w: 2, d: 2, skins: ['logis-villa'] },
  palais: { type: 'palace', w: 2, d: 2, skins: ['logis-palais'] },
  domaine: { type: 'palace', w: 4, d: 2, skins: ['logis-domaine'] },
};
interface Out { [k: string]: unknown; id: number; type: BuildingType; i: number; j: number; w: number; d: number; state: string }

/** Une marche posée sur la parcelle (i, j), ou null si elle n'y tient pas. */
function put(step: Step, i: number, j: number, id: number, occ: Set<string>, w0?: number): Out | null {
  const { type, d, skins } = STEP[step];
  const w = w0 ?? STEP[step].w;
  const def = BUILDINGS[type];
  const keep = [def.w, def.d];
  [def.w, def.d] = [w, d];
  try {
    if (!fanFits(type, i, j)) return null;
    const lots = fanFootprint(type, i, j).map(([a, b]) => `${a},${b}`);
    if (lots.some((l) => occ.has(l))) return null;
    lots.forEach((l) => occ.add(l));
    const b: Out = { id, type, i, j, w, d, state: 'built', ...fanPose(type, i, j, id) };
    if (w !== d) {
      const [x, z] = fanCenter(type, i, j);
      const a = Math.atan2(z, x);
      const out = Math.cos(a - HOME_ANGLE) >= 0 ? 1 : -1;
      b.pol = [x, z, Math.PI / 2 - a + (out > 0 ? 0 : Math.PI), Math.hypot(x, z), 0, out];
      b.arc = fanArc(type, i, j);
      delete b.yard;
      const R = 4.9;
      b.box = [x - R, z - R, x + R, z + R];
    }
    if (skins) {
      b.skin = skins[(id * 7) % skins.length];
      b.m = step === 'domaine' ? 0 : (id * 13) % 3 === 0 ? 1 : 0;
    }
    return b;
  } finally {
    [def.w, def.d] = keep;
  }
}

/** Une cité pleine de ces marches, les plus grandes d'abord ; quelques ateliers et jardins partout les mêmes. */
function city(steps: Step[], rings: number, floors: number, embellish: number, share: number[] = []) {
  const k = newKingdom(0, 20261207);
  k.buildings = [];
  k.floors = floors;
  (k as unknown as { floorsBest: number }).floorsBest = rings === 1 ? 10 : rings === 2 ? 40 : 60;
  const s = citySnapshot(k) as unknown as { buildings: Out[]; plan: unknown; floors: number; embellish: number };
  s.floors = floors;
  s.embellish = embellish;
  const occ = new Set<string>();
  const list: Out[] = [];
  let id = 10;
  const lots = [...fanLotsNearFirst(rings)];
  const plain = (type: BuildingType, n: number, ok: (x: number, z: number) => boolean) => {
    for (const [i, j] of lots) {
      if (n <= 0) return;
      if (!fanFits(type, i, j)) continue;
      const own = fanFootprint(type, i, j).map(([a, b]) => `${a},${b}`);
      if (own.some((l) => occ.has(l))) continue;
      const [x, z] = fanCenter(type, i, j);
      if (!ok(x, z)) continue;
      own.forEach((l) => occ.add(l));
      const { w, d } = BUILDINGS[type];
      list.push({ id: id++, type, i, j, w, d, state: 'built', ...fanPose(type, i, j, id) });
      n--;
    }
  };
  // Derrière la tour, vus de l'accueil : les ateliers.
  const back = (x: number, z: number) => Math.cos(Math.atan2(z, x) - HOME_ANGLE) < -0.2;
  plain('brickworks', rings * 2, back);
  plain('sawmill', rings, back);
  const total = steps.map((s2) => ({ s2, n: 0 }));
  steps.forEach((step, n) => {
    const max = share[n] ?? Infinity;
    for (const [i, j] of lots) {
      if (total[n]!.n >= max) break;
      // Sur l'anneau du dedans, un îlot n'a que cinq parts : le domaine le prend en entier.
      const whole = step === 'domaine' && fanBand(j >> 1).blocks[0]!.lots === 5;
      const b = put(step, i, j, id, occ, whole ? 5 : undefined);
      if (!b) continue;
      id++;
      list.push(b);
      total[n]!.n++;
    }
  });
  s.buildings = list;
  return { s, total };
}

/** Le défilé : les six marches côte à côte sur le sable, face à la vue d'accueil. */
function row(order: { step?: Step; type?: BuildingType; skin?: string; v?: number; w: number }[], gap: number, far: number) {
  // Un grand rempart et rien dedans : le sol y est plat, dehors les dunes avaleraient les bâtiments.
  const k = newKingdom(0, 20261207);
  k.buildings = [];
  (k as unknown as { floorsBest: number }).floorsBest = 140;
  const s = citySnapshot(k) as unknown as { buildings: Out[]; embellish: number; floors: number };
  s.embellish = 0;
  s.floors = 0;
  const right = [Math.cos(YAW), -Math.sin(YAW)] as const;
  const toward = [Math.sin(YAW), Math.cos(YAW)] as const;
  const long = order.reduce((t, o) => t + o.w, 0) + gap * (order.length - 1);
  let u = -long / 2;
  order.forEach((o, n) => {
    const c = u + o.w / 2;
    u += o.w + gap;
    const x = right[0] * c + toward[0] * far, z = right[1] * c + toward[1] * far;
    const type = o.type ?? STEP[o.step!].type;
    const b: Out = { id: 900 + n, type, i: 50 + n * 6, j: 50, w: 1, d: 1, state: 'built', pol: [x, z, YAW, 30, 0, 1], box: [x - o.w / 2, z - 2.4, x + o.w / 2, z + 2.4] };
    if (o.skin) Object.assign(b, { skin: o.skin, m: 0 });
    else Object.assign(b, { v: o.v ?? 0, m: 0 });
    s.buildings.push(b);
  });
  return s;
}

it('écrit les cités', async () => {
  const fsName = 'node:fs';
  const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(p: string, d: string): void; mkdirSync(p: string, o: object): void };
  fs.mkdirSync(OUT, { recursive: true });
  const write = (n: string, s: unknown) => fs.writeFileSync(`${OUT}/${n}.json`, JSON.stringify(s));
  write('rang', row([
    { skin: 'logis-cabanon-a', type: 'house', w: 2 }, { type: 'house', w: 2 }, { type: 'brickHouse', w: 2 },
    { skin: 'logis-villa', type: 'villa', w: 4.6 }, { skin: 'logis-palais', type: 'palace', w: 4.7 }, { skin: 'logis-domaine', type: 'palace', w: 9.5 },
  ], 1.5, 24));
  write('rang-cabanons', row([
    { skin: 'logis-cabanon-a', type: 'house', w: 2 }, { skin: 'logis-cabanon-b', type: 'house', w: 2 }, { skin: 'logis-cabanon-c', type: 'house', w: 2 },
  ], 1.2, 24));
  write('rang-avant', row([{ type: 'house', w: 2 }, { type: 'brickHouse', w: 2 }, { type: 'villa', w: 4 }, { type: 'palace', w: 4 }], 1.5, 24));
  // Les départs de ville.py : le rempart d'un, deux, trois anneaux.
  for (const rings of [1, 2, 3]) write(`base-${rings}`, city(['maison'], rings, 24, 0).s);
  const notes: string[] = [];
  const cities: [string, Step[], number[]?][] = [
    ['1-cabanons', ['cabanon']], ['2-maisons', ['brique', 'maison'], [32]], ['3-villas', ['villa', 'brique']], ['4-domaines', ['domaine', 'palais', 'villa', 'brique'], [5, 9]],
  ];
  for (const [name, steps, share] of cities) {
    const { s, total } = city(steps, 2, 24, 0, share);
    write(`cite-${name}`, s);
    notes.push(`${name} : ${total.map((t) => `${t.n} ${t.s2}`).join(', ')}`);
  }
  // Ce qu'une cité à quatre anneaux (étages 88 à 131) peut loger, pleine d'une seule marche, les trous bouchés par la précédente.
  // Habitants par logement : proposition, pas les nombres du jeu.
  const POP: Record<Step, number> = { cabanon: 2, maison: 5, brique: 8, villa: 48, palais: 72, domaine: 200 };
  const fills: Step[][] = [['cabanon'], ['maison'], ['brique'], ['villa', 'brique'], ['palais', 'brique'], ['domaine', 'palais', 'brique']];
  for (const rings of [1, 2, 3, 4]) {
    notes.push(`${rings} anneaux : ` + fills.map((f) => {
      const { total } = city(f, rings, 24, 0);
      return `${f[0]} ${total.reduce((t, x) => t + x.n * POP[x.s2], 0)} (${total.map((x) => `${x.n} ${x.s2}`).join(' + ')})`;
    }).join(' | '));
  }
  fs.writeFileSync(`${OUT}/cites.txt`, notes.join('\n'));
  console.log(notes.join('\n'));
});
