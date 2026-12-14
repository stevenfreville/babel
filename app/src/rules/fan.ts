// L'éventail : la cité en anneaux de parcelles. Steven l'a choisi le 14 décembre, sur images
// (art/progression/plans-de-ville/parcelles) ; il remplace le quadrillage à rues carrées du même jour.
// Un anneau = deux rangs de parcelles dos à dos entre deux rues rondes ; des rayons le coupent en îlots. Le rang du
// dedans regarde la rue du dedans, celui du dehors la rue du dehors. Les deux rangs d'un îlot ont les mêmes parts :
// une villa (2 × 2) prend deux parts sur toute la profondeur.
// Une parcelle s'écrit (i, j), comme une case : j est son rang (0 et 1 pour le premier anneau, 2 et 3 pour le
// suivant...), i sa place dans le rang, en tournant depuis l'avenue qui descend vers la vue d'accueil.
// Les bâtiments ne sont pas courbés : chacun est tourné vers sa rue (courbés ou tournés, on ne voyait pas la différence).
// Ici, la géométrie et les règles de place ; kingdom.ts s'en sert pour le royaume (placeError, zoneRings, settle).
// Godot ne connaît pas ce treillis : il dessine ce que city/snapshot.ts et city/godot.ts lui donnent.

import { BUILDINGS, BUILD_MENU, BuildingType, TIERS, ZONE_MAX_FILL } from './defs';
import { CELL_M, HOME_YAW } from './creek';
import { hash } from './rng';

const TAU = Math.PI * 2;
/** L'angle (x, z) d'où regarde la vue d'accueil : une avenue descend vers elle. */
export const HOME_ANGLE = Math.PI / 2 - HOME_YAW;
/** Le devant du premier rang, en mètres : la place (9 m) et la rue qui en fait le tour. */
const FRONT = 10;
/** Le fond d'une parcelle. */
const ROW = 2.5;
/** La bande d'une rue ronde, entre deux anneaux. */
const STRIP = 1.8;
const PITCH = 2 * ROW + STRIP;
/** La bande d'un rayon : une avenue (2), une ruelle (0). */
const GAP: Record<0 | 2, number> = { 2: 2.2, 0: 1.4 };
/** De la dernière rue au milieu du rempart. */
const WALL = 0.9;
/** Trois avenues, de la place aux portes du rempart : la première descend vers la vue d'accueil. */
const AVENUES = 3;
/** Le plan s'arrête là : un rempart à 92,5 m, bien au-delà de ce qu'une cité atteint (quatre anneaux en un an d'assidu). */
export const MAX_RINGS = 12;
/** Demi-largeur dessinée, en mètres : avenue, rue, ruelle. */
const HALF_WIDTH: Record<0 | 1 | 2, number> = { 2: 0.78, 1: 0.55, 0: 0.42 };

const key = (i: number, j: number) => `${i},${j}`;
const round3 = (v: number) => Math.round(v * 1000) / 1000;
const round5 = (v: number) => Math.round(v * 1e5) / 1e5;
/** Rayons par anneau : six près de la place, puis douze, puis vingt-quatre, pour qu'un îlot ne soit jamais une rangée sans fin. */
const spokes = (q: number) => (q <= 1 ? 6 : q <= 4 ? 12 : 24);
const isAvenue = (s: number, n: number) => (s % n) % (n / AVENUES) === 0;

/** Un îlot : l'angle où il commence, l'angle d'une part, ses parts par rang, et la place de sa première part dans le rang. */
export interface FanBlock { a0: number; da: number; lots: number; first: number }

export interface FanBand {
  /** 0 pour le premier anneau */
  q: number;
  /** le devant du rang du dedans, en mètres */
  rIn: number;
  /** le milieu de chaque rang */
  rows: [number, number];
  /** la rue ronde, dehors */
  street: number;
  blocks: FanBlock[];
  /** parts par rang */
  lots: number;
}

const bands: FanBand[] = [];

export function fanBand(q: number): FanBand {
  let band = bands[q];
  if (band) return band;
  const rIn = FRONT + PITCH * q;
  const rows: [number, number] = [rIn + ROW * 0.5, rIn + ROW * 1.5];
  const n = spokes(q);
  const gap = (s: number) => (GAP[isAvenue(s, n) ? 2 : 0] * 0.5) / (rIn + ROW);
  const blocks: FanBlock[] = [];
  let first = 0;
  for (let s = 0; s < n; s++) {
    const a = HOME_ANGLE + (TAU * s) / n + gap(s);
    const b = HOME_ANGLE + (TAU * (s + 1)) / n - gap(s + 1);
    // Une case de large au rang du dehors : au rang du dedans, les parts sont un peu plus serrées.
    const lots = Math.max(1, Math.round(((b - a) * rows[1]) / CELL_M));
    blocks.push({ a0: a, da: (b - a) / lots, lots, first });
    first += lots;
  }
  band = { q, rIn, rows, street: rIn + 2 * ROW + STRIP * 0.5, blocks, lots: first };
  bands[q] = band;
  return band;
}

/** Le rayon du rempart, en mètres, quand `rings` anneaux sont ouverts. */
export function fanWall(rings: number): number {
  return FRONT + PITCH * (rings - 1) + 2 * ROW + STRIP + WALL;
}

/** Parcelles de `rings` anneaux, les deux rangs comptés. */
export function fanLots(rings: number): number {
  let n = 0;
  for (let q = 0; q < rings; q++) n += 2 * fanBand(q).lots;
  return n;
}

function blockAt(band: FanBand, i: number): FanBlock | undefined {
  return band.blocks.find((b) => i >= b.first && i < b.first + b.lots);
}

/** Les parcelles d'un bâtiment de ce type posé en (i, j) : w parts le long du rang, d rangs de fond. */
export function fanFootprint(type: BuildingType, i: number, j: number): [number, number][] {
  const { w, d } = BUILDINGS[type];
  const lots: [number, number][] = [];
  for (let dj = 0; dj < d; dj++) for (let di = 0; di < w; di++) lots.push([i + di, j + dj]);
  return lots;
}

/**
 * Le plan laisse-t-il poser ce bâtiment en (i, j) ? Il tient dans un seul îlot (un rayon ne se bâtit pas), et un
 * bâtiment de deux rangs de fond part du rang du dedans : il prend toute la profondeur de l'îlot.
 */
export function fanFits(type: BuildingType, i: number, j: number): boolean {
  const { w, d } = BUILDINGS[type];
  if (!Number.isInteger(i) || !Number.isInteger(j) || d > 2) return false;
  if (j < 0 || j + d > 2 * MAX_RINGS || (d === 2 && j % 2 === 1)) return false;
  const block = blockAt(fanBand(j >> 1), i);
  return !!block && i + w <= block.first + block.lots;
}

/** Le milieu de la parcelle (i, j), en mètres. undefined si elle n'existe pas. */
export function fanLotCenter(i: number, j: number): [number, number] | undefined {
  if (j < 0 || j >= 2 * MAX_RINGS) return undefined;
  const band = fanBand(j >> 1);
  const block = blockAt(band, i);
  if (!block) return undefined;
  const a = block.a0 + (i - block.first + 0.5) * block.da;
  const r = band.rows[j & 1]!;
  return [r * Math.cos(a), r * Math.sin(a)];
}

/** Le milieu de l'emprise d'un bâtiment posé en (i, j), en mètres. À n'appeler que s'il tient (fanFits). */
export function fanCenter(type: BuildingType, i: number, j: number): [number, number] {
  const { w, d } = BUILDINGS[type];
  const band = fanBand(j >> 1);
  const block = blockAt(band, i)!;
  const a = block.a0 + (i - block.first + w * 0.5) * block.da;
  const r = d === 2 ? band.rIn + ROW : band.rows[j & 1]!;
  return [r * Math.cos(a), r * Math.sin(a)];
}

/**
 * L'emplacement que désigne un point du sol (le doigt), pour ce type : son emprise est centrée sous le point, et
 * poussée dans l'îlot si elle dépassait sur un rayon. 'tower' : la place ; 'outside' : au-delà du plan.
 */
export function fanSpotAt(x: number, z: number, type: BuildingType): { i: number; j: number } | 'tower' | 'outside' {
  const { w, d } = BUILDINGS[type];
  return spotAt(x, z, w, d);
}

/** La parcelle sous un point du sol (sur une rue, la plus proche) ; rien sur la place ni au-delà du plan. */
export function fanLotAt(x: number, z: number): { i: number; j: number } | undefined {
  const spot = spotAt(x, z, 1, 1);
  return typeof spot === 'string' ? undefined : spot;
}

function spotAt(x: number, z: number, w: number, d: number): { i: number; j: number } | 'tower' | 'outside' {
  const r = Math.hypot(x, z);
  // La rue qui fait le tour de la place fait partie du premier rang ; plus près de la tour, c'est la place.
  if (r < FRONT - 1) return 'tower';
  // Sur une rue ronde, le rang le plus proche : celui du dehors de l'anneau d'avant, ou celui du dedans du suivant.
  const q = Math.max(0, Math.floor((r - FRONT + STRIP * 0.5) / PITCH));
  if (q >= MAX_RINGS) return 'outside';
  const band = fanBand(q);
  const n = band.blocks.length;
  const turn = (((Math.atan2(z, x) - HOME_ANGLE) % TAU) + TAU) % TAU;
  const s = Math.min(n - 1, Math.floor((turn * n) / TAU));
  const block = band.blocks[s]!;
  // L'angle du point depuis le début de l'îlot, sans le saut d'un tour.
  const from = turn - (block.a0 - HOME_ANGLE);
  const k = Math.max(0, Math.min(block.lots - w, Math.round(from / block.da - w * 0.5)));
  const outer = d === 1 && r >= band.rIn + ROW;
  return { i: block.first + k, j: 2 * q + (outer ? 1 : 0) };
}

/**
 * Où va le modèle d'un bâtiment, tel que Godot le lit :
 * `pol` : x, z (m), lacet, rayon de son rang, courbure (l'angle que couvre un mètre de façade), sens
 * (1 : la porte vers le dehors, -1 : vers la tour) ; `yard` : la cour d'un atelier, à côté du modèle (x, z, lacet,
 * largeur, fond) ; `arc` : sa part d'anneau (fanArc) ; `box` : la boîte qui la tient (x0, z0, x1, z1), pour le décor.
 */
export interface FanPose {
  pol: [number, number, number, number, number, number];
  yard?: [number, number, number, number, number];
  arc: [number, number, number, number];
  box: [number, number, number, number];
}

/**
 * La part d'anneau d'une emprise posée en (i, j) : du rayon r0 à r1 (m), de l'angle a0 à a1 (rad). C'est elle que
 * Godot dessine sous le doigt et autour d'un bâtiment. À n'appeler que si l'emprise tient (fanFits).
 */
export function fanArc(type: BuildingType, i: number, j: number): [number, number, number, number] {
  const { w, d } = BUILDINGS[type];
  const band = fanBand(j >> 1);
  const block = blockAt(band, i)!;
  const k = i - block.first;
  const r0 = band.rIn + (j & 1) * ROW;
  return [round3(r0), round3(r0 + d * ROW), round5(block.a0 + k * block.da), round5(block.a0 + (k + w) * block.da)];
}

/**
 * La pose d'un bâtiment posé en (i, j). Un rang simple regarde sa rue : le rang du dedans vers la tour, celui du
 * dehors vers le rempart. Sur toute la profondeur, la porte va du côté que montre la vue d'accueil.
 * Le modèle prend le carré de l'emprise ; le reste (une scierie, une carrière) est sa cour, d'un côté ou de l'autre
 * selon `id`, pour que deux ateliers voisins ne se répètent pas. À n'appeler que s'il tient (fanFits).
 */
export function fanPose(type: BuildingType, i: number, j: number, id: number): FanPose {
  const { w, d } = BUILDINGS[type];
  const band = fanBand(j >> 1);
  const block = blockAt(band, i)!;
  const k = i - block.first;
  const core = Math.min(w, d);
  const coreFirst = id % 2 === 0 || core === w;
  const ac = block.a0 + ((coreFirst ? k : k + w - core) + core * 0.5) * block.da;
  const rc = d === 2 ? band.rIn + ROW : band.rows[j & 1]!;
  const sgn = d === 2 ? (Math.cos(ac - HOME_ANGLE) >= 0 ? 1 : -1) : j & 1 ? 1 : -1;
  const yaw = (a: number) => Math.PI / 2 - a + (sgn > 0 ? 0 : Math.PI);
  const round4 = (v: number) => Math.round(v * 10000) / 10000;
  const pose: FanPose = {
    pol: [round3(rc * Math.cos(ac)), round3(rc * Math.sin(ac)), round4(yaw(ac)), round3(rc), Math.round((block.da / CELL_M) * 1e6) / 1e6, sgn],
    arc: fanArc(type, i, j),
    box: [0, 0, 0, 0],
  };
  if (core < w) {
    const ay = block.a0 + ((coreFirst ? k + core : k) + (w - core) * 0.5) * block.da;
    pose.yard = [round3(rc * Math.cos(ay)), round3(rc * Math.sin(ay)), round4(yaw(ay)), round3((w - core) * block.da * rc), d * ROW];
  }
  // L'emprise : la boîte qui tient la part d'anneau.
  const a0 = block.a0 + k * block.da, a1 = block.a0 + (k + w) * block.da;
  const r0 = rc - (d * ROW) / 2, r1 = rc + (d * ROW) / 2;
  let x0 = Infinity, z0 = Infinity, x1 = -Infinity, z1 = -Infinity;
  for (const r of [r0, r1]) {
    for (let u = 0; u <= 6; u++) {
      const a = a0 + ((a1 - a0) * u) / 6;
      x0 = Math.min(x0, r * Math.cos(a));
      x1 = Math.max(x1, r * Math.cos(a));
      z0 = Math.min(z0, r * Math.sin(a));
      z1 = Math.max(z1, r * Math.sin(a));
    }
  }
  pose.box = [round3(x0), round3(z0), round3(x1), round3(z1)];
  return pose;
}

// --- La zone ---------------------------------------------------------------------------------

/** Un bâtiment posé sur une parcelle : ce que ces règles lisent d'un Building. */
export interface FanPlaced { type: BuildingType; i: number; j: number }

/** Parcelles prises par les bâtiments, chantiers et ruines compris. */
export function fanOccupied(buildings: readonly FanPlaced[]): Set<string> {
  const occ = new Set<string>();
  for (const b of buildings) for (const [i, j] of fanFootprint(b.type, b.i, b.j)) occ.add(key(i, j));
  return occ;
}

const lotsByRings: [number, number][][] = [];

/**
 * Les parcelles de `rings` anneaux, de la plus proche de la tour à la plus lointaine ; dans un rang, celles de devant
 * (vers la vue d'accueil) d'abord.
 */
export function fanLotsNearFirst(rings: number): [number, number][] {
  let list = lotsByRings[rings];
  if (list) return list;
  const all: [number, number, number][] = [];
  for (let j = 0; j < 2 * rings; j++) {
    const band = fanBand(j >> 1);
    for (const block of band.blocks) {
      for (let k = 0; k < block.lots; k++) {
        const a = block.a0 + (k + 0.5) * block.da - HOME_ANGLE;
        all.push([block.first + k, j, 1 - Math.cos(a)]);
      }
    }
  }
  all.sort((p, q) => p[1] - q[1] || p[2] - q[2] || p[0] - q[0]);
  list = all.map(([i, j]) => [i, j] as [number, number]);
  lotsByRings[rings] = list;
  return list;
}

/**
 * street : l'emprise passerait sur un rayon ou sur une rue ronde. La place ('tower') se décide au toucher (fanSpotAt).
 * Pas d'eau ici : le fleuve n'est qu'un fond, il recule avec le rempart (creekOf) et ne mouille aucune parcelle.
 */
export type FanError = 'outside' | 'street' | 'taken';

export interface FanContext { occ: ReadonlySet<string>; rings: number }

/** Peut-on poser un bâtiment de ce type en (i, j) ? null si oui, sinon la raison. */
export function fanPlaceError(type: BuildingType, i: number, j: number, ctx: FanContext): FanError | null {
  if (j < 0 || j >= 2 * ctx.rings) return 'outside';
  // Un bâtiment de deux rangs part du rang du dedans : s'il tient, il ne dépasse jamais du dernier anneau.
  if (!fanFits(type, i, j)) return 'street';
  if (fanFootprint(type, i, j).some(([ci, cj]) => ctx.occ.has(key(ci, cj)))) return 'taken';
  return null;
}

/**
 * Où ce type peut aller, pour l'écran de pose : les parcelles qui font partie d'au moins un emplacement possible, en
 * suites le long de chaque rang : [r0, r1, a0, da, n], du rayon r0 à r1, n parts de da radians depuis l'angle a0.
 */
export function fanRuns(type: BuildingType, ctx: FanContext): [number, number, number, number, number][] {
  const open = new Set<string>();
  for (const [i, j] of fanLotsNearFirst(ctx.rings)) {
    if (fanPlaceError(type, i, j, ctx) !== null) continue;
    for (const [ci, cj] of fanFootprint(type, i, j)) open.add(key(ci, cj));
  }
  const runs: [number, number, number, number, number][] = [];
  for (let j = 0; j < 2 * ctx.rings; j++) {
    const band = fanBand(j >> 1);
    const r0 = band.rIn + (j & 1) * ROW;
    for (const block of band.blocks) {
      let from = -1;
      for (let k = 0; k <= block.lots; k++) {
        const on = k < block.lots && open.has(key(block.first + k, j));
        if (on && from < 0) from = k;
        if (on || from < 0) continue;
        runs.push([round3(r0), round3(r0 + ROW), round5(block.a0 + from * block.da), Math.round(block.da * 1e6) / 1e6, k - from]);
        from = -1;
      }
    }
  }
  return runs;
}

/** L'emplacement libre le plus proche de la tour pour ce type, devant d'abord. */
export function fanNearestFree(type: BuildingType, ctx: FanContext): { i: number; j: number } | null {
  for (const [i, j] of fanLotsNearFirst(ctx.rings)) if (fanPlaceError(type, i, j, ctx) === null) return { i, j };
  return null;
}

/**
 * Le nombre d'anneaux ouverts : le rempart est juste derrière le dernier. Il grandit à chaque palier, puis de lui-même :
 * - les bâtiments ne couvrent jamais plus de ZONE_MAX_FILL des parcelles ;
 * - chaque bâtiment de Bâtir déjà débloqué garde au moins une place ;
 * - aucun bâtiment ne reste dehors.
 */
export function fanRings(tier: number, buildings: readonly FanPlaced[]): number {
  const occ = fanOccupied(buildings);
  let rings: number = TIERS[Math.min(tier, TIERS.length - 1)]!.rings;
  for (const b of buildings) rings = Math.max(rings, ((b.j + BUILDINGS[b.type].d - 1) >> 1) + 1);
  rings = Math.min(rings, MAX_RINGS);
  while (rings < MAX_RINGS && occ.size > ZONE_MAX_FILL * fanLots(rings)) rings++;
  const menu = BUILD_MENU.filter((t) => BUILDINGS[t].tier <= tier);
  while (rings < MAX_RINGS && !menu.every((t) => fanNearestFree(t, { occ, rings }))) rings++;
  return rings;
}

/** Le socle de départ sur les parcelles : au bord de la place, de part et d'autre de l'avenue de devant. */
export function fanStart(): { type: BuildingType; i: number; j: number }[] {
  const band = fanBand(0);
  const left = band.blocks[0]!, right = band.blocks[band.blocks.length - 1]!;
  return [
    // Une maison de chaque côté de l'avenue, la scierie plus à gauche, la briqueterie plus à droite. Entre elles et
    // devant elles (le rang du dehors), les parcelles restent libres : c'est là qu'on bâtit d'abord.
    { type: 'house', i: left.first, j: 0 },
    { type: 'house', i: right.first + right.lots - 1, j: 0 },
    { type: 'sawmill', i: left.first + left.lots - 2, j: 0 },
    { type: 'brickworks', i: right.first, j: 0 },
  ];
}

/**
 * Range une cité du quadrillage (les sauvegardes d'avant le 14 décembre) sur les parcelles, une fois : chaque bâtiment va sur l'emplacement libre le
 * plus proche de là où il était, les plus grands d'abord (leurs emplacements sont plus rares), puis du plus ancien
 * au plus récent. La cité se resserre : elle prend les anneaux qu'elle aurait ouverts en grandissant sur les parcelles
 * (pleine à ZONE_MAX_FILL au plus), pas l'étendue qu'elle avait sur le quadrillage, où les rues prenaient plus de place.
 * Renvoie la parcelle de chacun, par identifiant. Rien n'est perdu : le plan a toujours de la place.
 */
export function fanFromGrid(buildings: readonly (FanPlaced & { id: number })[]): Map<number, { i: number; j: number }> {
  const occ = new Set<string>();
  const out = new Map<number, { i: number; j: number }>();
  const size = (b: FanPlaced) => BUILDINGS[b.type].w * BUILDINGS[b.type].d;
  const need = buildings.reduce((n, b) => n + size(b), 0);
  let open = 1;
  while (open < MAX_RINGS && need > ZONE_MAX_FILL * fanLots(open)) open++;
  for (const b of [...buildings].sort((p, q) => size(q) - size(p) || p.id - q.id)) {
    const { w, d } = BUILDINGS[b.type];
    const x = (b.i + (w - 1) / 2) * CELL_M, z = (b.j + (d - 1) / 2) * CELL_M;
    let best: { i: number; j: number; far: number } | undefined;
    // Dans ses anneaux d'abord ; faute de place pour ce type, un anneau de plus.
    for (let rings = open; !best; rings++) {
      const ctx = { occ, rings };
      for (const [i, j] of fanLotsNearFirst(rings)) {
        if (fanPlaceError(b.type, i, j, ctx) !== null) continue;
        const [cx, cz] = fanCenter(b.type, i, j);
        const far = (cx - x) ** 2 + (cz - z) ** 2;
        if (!best || far < best.far - 1e-9) best = { i, j, far };
      }
      if (rings === MAX_RINGS) break;
    }
    if (!best) continue;
    for (const [ci, cj] of fanFootprint(b.type, best.i, best.j)) occ.add(key(ci, cj));
    out.set(b.id, { i: best.i, j: best.j });
  }
  return out;
}

// --- Ce qui se dessine ------------------------------------------------------------------------

/** Ce que Godot dessine du plan : les rues, le rempart, et le décor qui dépend des parcelles. */
export interface FanPlan {
  /** aucune case n'est réservée : le décor suit les parcelles, pas un quadrillage */
  cells: [number, number][];
  /** bouts de rue à tracer, en mètres : ax, az, bx, bz, demi-largeur, classe (2 avenue, 1 rue ronde, 0 ruelle) */
  edges: [number, number, number, number, number, 0 | 1 | 2][];
  /** angles des avenues : les portes du rempart */
  exits: number[];
  /** rayon du rempart, en mètres */
  wall: number;
  /** murs entre deux maisons voisines : x, z, et vers où regarde le rang */
  walls: [number, number, number, number][];
  /** champs sur les parcelles libres du dernier anneau : x, z, lacet, numéro du champ, largeur */
  fields: [number, number, number, number, number][];
}

interface Net {
  nodes: [number, number][];
  edges: { a: number; b: number; cls: 0 | 1 | 2 }[];
  /** par où une rue rejoint la place : le voisin et le bout de rue qui y mènent */
  toPlaza: ({ node: number; edge: number } | null)[];
}

const nets: Net[] = [];

/** Les rues de `rings` anneaux : une rue ronde derrière chaque anneau, et les rayons, de la place au rempart. */
function net(rings: number): Net {
  let made = nets[rings];
  if (made) return made;
  const nodes: [number, number][] = [];
  const nodeAt = new Map<string, number>();
  const edges: Net['edges'] = [];
  const node = (r: number, a: number) => {
    const x = r * Math.cos(a), z = r * Math.sin(a);
    const id = `${Math.round(x * 100)},${Math.round(z * 100)}`;
    let n = nodeAt.get(id);
    if (n === undefined) {
      n = nodes.length;
      nodes.push([x, z]);
      nodeAt.set(id, n);
    }
    return n;
  };
  const line = (points: [number, number][], cls: 0 | 1 | 2) => {
    let prev = -1;
    for (const [r, a] of points) {
      const n = node(r, a);
      if (prev >= 0 && prev !== n) edges.push({ a: prev, b: n, cls });
      prev = n;
    }
  };
  // Les rayons partent de sous les dalles de la place. Au-delà du dernier anneau, seules les avenues continuent,
  // par leur porte.
  let from = 9.3;
  for (let q = 0; q <= rings; q++) {
    const street = fanBand(q).street;
    if (q < rings) {
      const n = 24 * Math.max(1, Math.ceil((TAU * street) / 2.4 / 24));
      line(Array.from({ length: n + 1 }, (_, m): [number, number] => [street, HOME_ANGLE + (TAU * (m % n)) / n]), 1);
    }
    const count = spokes(q);
    for (let s = 0; s < count; s++) {
      const avenue = isAvenue(s, count);
      if (q === rings && !avenue) continue;
      const a = HOME_ANGLE + (TAU * s) / count;
      const steps = Math.max(2, Math.round((street - from) / 2.2));
      line(Array.from({ length: steps + 1 }, (_, u): [number, number] => [from + ((street - from) * u) / steps, a]), avenue ? 2 : 0);
    }
    from = street;
  }
  const around: { node: number; edge: number }[][] = nodes.map(() => []);
  edges.forEach((e, n) => {
    around[e.a]!.push({ node: e.b, edge: n });
    around[e.b]!.push({ node: e.a, edge: n });
  });
  const toPlaza: Net['toPlaza'] = nodes.map(() => null);
  const seen = nodes.map(([x, z]) => Math.hypot(x, z) <= FRONT);
  let todo = nodes.flatMap((_, n) => (seen[n] ? [n] : []));
  while (todo.length) {
    const next: number[] = [];
    for (const n of todo) {
      for (const o of around[n]!) {
        if (seen[o.node]) continue;
        seen[o.node] = true;
        toPlaza[o.node] = { node: n, edge: o.edge };
        next.push(o.node);
      }
    }
    todo = next;
  }
  made = { nodes, edges, toPlaza };
  nets[rings] = made;
  return made;
}

/** Ce qu'il faut savoir d'un bâtiment pour dessiner autour de lui. */
export interface FanStanding extends FanPlaced {
  id: number;
  /** debout et intact : un chantier, une ruine ou un bâtiment abîmé n'a pas de mur mitoyen */
  sound: boolean;
}

const HOMES: readonly BuildingType[] = ['house', 'brickHouse'];

/**
 * Le plan tel qu'il se voit aujourd'hui : les avenues toujours, jusqu'à leur porte ; une rue dès qu'un bâtiment la
 * borde, avec le chemin qui la relie à la place, et jamais hors du rempart.
 */
export function fanPlan(buildings: readonly FanStanding[], rings: number): FanPlan {
  const p = net(rings);
  const wall = fanWall(rings);
  const at = new Map<string, FanStanding>();
  const centers: [number, number][] = [];
  for (const b of buildings) {
    for (const [i, j] of fanFootprint(b.type, b.i, b.j)) {
      at.set(key(i, j), b);
      const c = fanLotCenter(i, j);
      if (c) centers.push(c);
    }
  }
  const on = new Set<number>();
  p.edges.forEach((e, n) => {
    const [ax, az] = p.nodes[e.a]!;
    const [bx, bz] = p.nodes[e.b]!;
    const mx = (ax + bx) / 2, mz = (az + bz) / 2;
    if (e.cls === 2) {
      // Une avenue dépasse un peu sa porte : la piste du désert la prolonge.
      if (Math.hypot(mx, mz) <= wall + 1.8) on.add(n);
      return;
    }
    if (Math.hypot(ax, az) > wall - 0.3 || Math.hypot(bx, bz) > wall - 0.3) return;
    if (!centers.some(([cx, cz]) => Math.abs(cx - mx) <= CELL_M * 1.3 && Math.abs(cz - mz) <= CELL_M * 1.3)) return;
    on.add(n);
    for (const end of [e.a, e.b]) {
      for (let step = p.toPlaza[end]; step; step = p.toPlaza[step.node]) on.add(step.edge);
    }
  });
  const edges: FanPlan['edges'] = [];
  for (const n of [...on].sort((a, b) => a - b)) {
    const e = p.edges[n]!;
    const [ax, az] = p.nodes[e.a]!;
    const [bx, bz] = p.nodes[e.b]!;
    if (Math.hypot(ax, az) > wall + 2.4 && Math.hypot(bx, bz) > wall + 2.4) continue;
    edges.push([round3(ax), round3(az), round3(bx), round3(bz), HALF_WIDTH[e.cls], e.cls]);
  }

  // Entre deux maisons voisines du même rang : un mur au ras des façades.
  const walls: FanPlan['walls'] = [];
  // Des champs sur les parcelles libres du dernier anneau, à un pas des maisons. Pas au premier : il borde la place.
  const fields: FanPlan['fields'] = [];
  for (let q = 0; q < rings; q++) {
    const band = fanBand(q);
    band.blocks.forEach((block, s) => {
      for (const row of [0, 1] as const) {
        const j = 2 * q + row;
        const r = band.rows[row];
        for (let k = 0; k < block.lots; k++) {
          const i = block.first + k;
          const a = at.get(key(i, j));
          const b = k + 1 < block.lots ? at.get(key(i + 1, j)) : undefined;
          if (a && b && a !== b && [a, b].every((v) => v.sound && HOMES.includes(v.type))) {
            const ang = block.a0 + (k + 1) * block.da;
            const sgn = row ? 1 : -1;
            walls.push([round3(r * Math.cos(ang)), round3(r * Math.sin(ang)), round3(sgn * Math.cos(ang)), round3(sgn * Math.sin(ang))]);
          }
          if (q !== rings - 1 || q < 1) continue;
          const other = 2 * q + (1 - row);
          const inBlock = (n: number) => n >= block.first && n < block.first + block.lots;
          const near = [[i, j], [i - 1, j], [i + 1, j], [i, other], [i - 1, other], [i + 1, other]] as const;
          if (near.some(([ni, nj]) => inBlock(ni) && at.has(key(ni, nj)))) continue;
          const mid = block.a0 + (k + 0.5) * block.da;
          fields.push([
            round3(r * Math.cos(mid)), round3(r * Math.sin(mid)), Math.round((Math.PI / 2 - mid) * 10000) / 10000,
            hash(`${q},${s},${k >> 1}`) % 1000, round3(block.da * r),
          ]);
        }
      }
    });
  }
  return {
    cells: [], edges, exits: Array.from({ length: AVENUES }, (_, n) => HOME_ANGLE + (TAU * n) / AVENUES), wall: round3(wall), walls, fields,
  };
}
