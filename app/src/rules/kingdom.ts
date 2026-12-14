// Le royaume : son état (un petit objet JSON, c'est aussi la sauvegarde) et ce qu'on en lit.
// Les fonctions qui le changent sont dans actions.ts et time.ts. Elles modifient l'objet reçu :
// l'interface en passe une copie (structuredClone) quand elle veut garder l'ancien.

import {
  BUILDINGS, BUILD_MENU, BuildingType, CalamityKind, DAMAGE_CAP, DAMAGE_PER, DAMAGED_SHARE, EMBELLISH, FLOOR_POP, Material,
  MATERIALS, START, STORE, TIERS, TOWER_HALF, WORKSHOP, ZONE_MAX_FILL,
} from './defs';
import { Creek, creekOf, isCreek } from './creek';
import { PLAN_RADIUS, buildable, isPlaza } from './plan';

export type BuildingState = 'built' | 'site' | 'ruin';

export interface Building {
  id: number;
  type: BuildingType;
  /** case d'origine (coin le plus bas) ; la tour est au centre, en 0, 0 */
  i: number;
  j: number;
  state: BuildingState;
  /** points de solidité perdus sous les calamités (absent : intact) ; il tombe en ruines à BUILDINGS[type].hp */
  damage?: number;
  /** la calamité qui l'a abattu : sa ruine en garde la trace (noircie, ensablée, fendue, boueuse) jusqu'à ce qu'il soit relevé */
  struck?: CalamityKind;
  /** bâtiment du socle de départ : il ne tombe jamais */
  base?: true;
}

export type QueueItem =
  | {
    kind: 'building'; id: number; minutesLeft: number; minutesTotal: number; rebuild: boolean; upgrade?: true;
    /** réparation d'un bâtiment abîmé, resté debout pendant les travaux */
    repair?: true;
  }
  | { kind: 'floor'; minutesLeft: number; minutesTotal: number };

export interface Kingdom {
  v: 1;
  /** graine du royaume, mêlée à celle de chaque calamité */
  seed: number;
  createdAt: number;
  /** heure (ms) jusqu'à laquelle le revenu passif est compté */
  clock: number;
  res: Record<Material, number>;
  buildings: Building[];
  floors: number;
  /** le plus d'étages que la tour ait eus (absent : jamais plus que floors) ; les embellissements le suivent */
  floorsBest?: number;
  /** palier atteint (index dans TIERS) : acquis pour de bon */
  tier: number;
  queue: QueueItem[];
  nextId: number;
  /** identifiants des faits déjà appliqués (les plus récents seulement) */
  doneFacts: string[];
}

export function newKingdom(now: number, seed: number): Kingdom {
  const k: Kingdom = {
    v: 1, seed, createdAt: now, clock: now, res: { ...START.res }, buildings: [],
    floors: 0, tier: 0, queue: [], nextId: 1, doneFacts: [],
  };
  for (const b of START.base) {
    k.buildings.push({ id: k.nextId++, type: b.type, i: b.i, j: b.j, state: 'built', base: true });
  }
  return k;
}

export function building(k: Kingdom, id: number): Building | undefined {
  return k.buildings.find((b) => b.id === id);
}

/** Debout mais abîmé par une calamité : il loge et produit moitié moins. */
export function isDamaged(b: Building): boolean {
  return b.state === 'built' && (b.damage ?? 0) > 0;
}

/** Points de solidité qu'il lui reste. */
export function hpLeft(b: Building): number {
  return b.state === 'ruin' ? 0 : BUILDINGS[b.type].hp - (b.damage ?? 0);
}

/** Habitants logés par ce bâtiment (aucun s'il est en ruines ou en chantier, moitié moins s'il est abîmé). */
export function popOf(b: Building): number {
  if (b.state !== 'built') return 0;
  const pop = BUILDINGS[b.type].pop;
  return isDamaged(b) ? Math.floor(pop * DAMAGED_SHARE) : pop;
}

/** Habitants : les bâtiments debout et les étages de la tour. */
export function population(k: Kingdom): number {
  let pop = FLOOR_POP * k.floors;
  for (const b of k.buildings) pop += popOf(b);
  return pop;
}

/** Le record de la tour : un étage perdu dans une calamité ne reprend pas ce qu'il a donné à la cité. */
export function floorRecord(k: Kingdom): number {
  return Math.max(k.floorsBest ?? 0, k.floors);
}

/** Combien de marches d'EMBELLISH la cité a franchies. */
export function embellishLevel(k: Kingdom): number {
  const best = floorRecord(k);
  return EMBELLISH.filter((e) => best >= e.floor).length;
}

/** La prochaine marche d'EMBELLISH, ou rien quand la cité les a toutes. */
export function nextEmbellish(k: Kingdom): (typeof EMBELLISH)[number] | undefined {
  return EMBELLISH[embellishLevel(k)];
}

/** Revenu passif par heure. Les ruines et les chantiers ne produisent rien, un bâtiment abîmé moitié moins. */
export function ratesPerHour(k: Kingdom): Record<Material, number> {
  const r: Record<Material, number> = { wood: 0, brick: 0, marble: 0 };
  for (const b of k.buildings) {
    const makes = BUILDINGS[b.type].makes;
    if (makes && b.state === 'built') r[makes.material] += makes.perHour * (isDamaged(b) ? DAMAGED_SHARE : 1);
  }
  return r;
}

/**
 * Ce que les ateliers peuvent garder de chaque matière : STORE par atelier debout (abîmé, il garde autant ;
 * en ruines ou en chantier, rien). Au-delà, la production attend (collect, time.ts).
 */
export function storeCap(k: Kingdom): Record<Material, number> {
  const cap: Record<Material, number> = { wood: 0, brick: 0, marble: 0 };
  for (const m of MATERIALS) {
    cap[m] = STORE[m] * k.buildings.filter((b) => b.type === WORKSHOP[m] && b.state === 'built').length;
  }
  return cap;
}

/**
 * Combien de chaque bâtiment est debout : ceux qui produisent et ceux qui logent (le récap de l'accueil).
 * Comme pour la population et le revenu, les ruines et les chantiers ne comptent pas.
 */
export function standingCount(k: Kingdom): Record<BuildingType, number> {
  const n = Object.fromEntries((Object.keys(BUILDINGS) as BuildingType[]).map((t) => [t, 0])) as Record<BuildingType, number>;
  for (const b of k.buildings) if (b.state === 'built') n[b.type]++;
  return n;
}

/** Le palier que donne une population (sans tenir compte de ce qui est déjà acquis). */
export function tierForPop(pop: number): number {
  let t = 0;
  while (t + 1 < TIERS.length && pop >= TIERS[t + 1]!.pop) t++;
  return t;
}

/** Ce qu'un palier débloque : ses bâtiments (dans l'ordre des règles) et les cases gagnées tout autour de la tour. */
export function tierUnlocks(tier: number): { types: BuildingType[]; ring: number } {
  const types = (Object.keys(BUILDINGS) as BuildingType[]).filter((t) => BUILDINGS[t].tier === tier);
  const ring = tier > 0 ? TIERS[tier]!.radius - TIERS[tier - 1]!.radius : 0;
  return { types, ring };
}

/** Bâtiments qu'une calamité peut toucher : debout, hors socle, sauf ceux qu'elles épargnent (le jardin). */
export function damageable(k: Kingdom): Building[] {
  return k.buildings.filter((b) => b.state === 'built' && !b.base && !BUILDINGS[b.type].spared);
}

/** Bâtiments touchés par niveau de calamité, selon la population. */
export function hitsPerLevel(k: Kingdom): number {
  return Math.min(DAMAGE_CAP, Math.max(1, Math.floor(population(k) / DAMAGE_PER)));
}

/** Combien de bâtiments une calamité de ce niveau toucherait maintenant (pour le texte des notifications). */
export function hitsFor(k: Kingdom, level: number): number {
  return Math.min(hitsPerLevel(k) * level, damageable(k).length);
}

// --- La carte -------------------------------------------------------------------------------

const key = (i: number, j: number) => `${i},${j}`;

/** Les cases d'un bâtiment de ce type posé en (i, j), son coin : w cases le long de i, d le long de j. */
export function footprint(type: BuildingType, i: number, j: number): [number, number][] {
  const { w, d } = BUILDINGS[type];
  const cells: [number, number][] = [];
  for (let dj = 0; dj < d; dj++) for (let di = 0; di < w; di++) cells.push([i + di, j + dj]);
  return cells;
}

/** Cases prises par les bâtiments, chantiers et ruines compris. */
export function occupied(k: Kingdom): Set<string> {
  const occ = new Set<string>();
  for (const b of k.buildings) {
    for (const [ci, cj] of footprint(b.type, b.i, b.j)) occ.add(key(ci, cj));
  }
  return occ;
}

/** Le bâtiment (ou le chantier, ou la ruine) qui couvre la case (i, j), s'il y en a un. */
export function buildingAt(k: Kingdom, i: number, j: number): Building | undefined {
  return k.buildings.find((b) => {
    const { w, d } = BUILDINGS[b.type];
    return i >= b.i && i < b.i + w && j >= b.j && j < b.j + d;
  });
}

export function isTower(i: number, j: number): boolean {
  return Math.abs(i) <= TOWER_HALF && Math.abs(j) <= TOWER_HALF;
}

export function inZone(i: number, j: number, radius: number): boolean {
  return i * i + j * j <= radius * radius;
}

const freeByZone = new Map<string, number>();

/** Les cases de la zone où l'on peut bâtir : ni la place, ni une rue du plan (plan.ts), ni le fleuve. */
function freeCells(seed: number, radius: number): number {
  const id = `${seed}|${radius}`;
  let n = freeByZone.get(id);
  if (n === undefined) {
    const creek = creekOf(seed);
    n = cellsNearFirst(radius).filter(([i, j]) => buildable(i, j) && !isCreek(creek, i, j)).length;
    freeByZone.set(id, n);
  }
  return n;
}

let lastZone: { sig: string; radius: number } | undefined;

/**
 * Rayon de la zone constructible, en cases. Il grandit à chaque palier, puis de lui-même, et l'île s'étend avec
 * le royaume :
 * - les bâtiments ne couvrent jamais plus de ZONE_MAX_FILL des cases où l'on peut bâtir ;
 * - chaque bâtiment de Bâtir déjà débloqué garde au moins une place (une carrière ne tient pas dans tous les îlots) ;
 * - aucun bâtiment ne reste dehors.
 */
export function zoneRadius(k: Kingdom): number {
  const sig = `${k.seed}|${k.tier}|${k.buildings.map((b) => `${b.type}${b.i},${b.j}`).join(' ')}`;
  if (lastZone?.sig === sig) return lastZone.radius;
  const occ = occupied(k);
  let radius: number = TIERS[k.tier]!.radius;
  for (const b of k.buildings) {
    for (const [ci, cj] of footprint(b.type, b.i, b.j)) radius = Math.max(radius, Math.ceil(Math.hypot(ci, cj)));
  }
  radius = Math.min(radius, PLAN_RADIUS);
  while (radius < PLAN_RADIUS && occ.size > ZONE_MAX_FILL * freeCells(k.seed, radius)) radius++;
  const creek = creekOf(k.seed);
  const menu = BUILD_MENU.filter((t) => BUILDINGS[t].tier <= k.tier);
  const fits = (type: BuildingType, r: number) => cellsNearFirst(r).some(([i, j]) => footprint(type, i, j).every(
    ([ci, cj]) => inZone(ci, cj, r) && buildable(ci, cj) && !isCreek(creek, ci, cj) && !occ.has(key(ci, cj)),
  ));
  while (radius < PLAN_RADIUS && !menu.every((t) => fits(t, radius))) radius++;
  lastZone = { sig, radius };
  return radius;
}

/** tower : la tour et sa place, qui reste libre ; street : une rue du plan (plan.ts). */
export type PlaceError = 'outside' | 'tower' | 'street' | 'water' | 'taken';

/**
 * Ce qu'il faut savoir pour tester une case : à calculer une fois quand on en teste beaucoup.
 * `ignore` : le bâtiment qu'on déplace, dont les cases comptent comme libres (on peut le décaler d'une case).
 */
export function placeContext(k: Kingdom, ignore?: number): { occ: Set<string>; radius: number; creek: Creek } {
  const occ = occupied(k);
  const lifted = ignore == null ? undefined : building(k, ignore);
  if (lifted) for (const [ci, cj] of footprint(lifted.type, lifted.i, lifted.j)) occ.delete(key(ci, cj));
  return { occ, radius: zoneRadius(k), creek: creekOf(k.seed) };
}

/** Peut-on poser un bâtiment de ce type en (i, j) ? null si oui, sinon la raison. */
export function placeError(k: Kingdom, type: BuildingType, i: number, j: number, ctx = placeContext(k)): PlaceError | null {
  for (const [ci, cj] of footprint(type, i, j)) {
    if (isPlaza(ci, cj)) return 'tower';
    if (!inZone(ci, cj, ctx.radius)) return 'outside';
    if (!buildable(ci, cj)) return 'street';
    if (isCreek(ctx.creek, ci, cj)) return 'water';
    if (ctx.occ.has(key(ci, cj))) return 'taken';
  }
  return null;
}

const cellsByRadius = new Map<number, [number, number][]>();

/** Les cases de la zone, de la plus proche de la tour à la plus lointaine. */
export function cellsNearFirst(radius: number): [number, number][] {
  let cells = cellsByRadius.get(radius);
  if (!cells) {
    const list: [number, number, number][] = [];
    for (let j = -radius; j <= radius; j++) {
      for (let i = -radius; i <= radius; i++) if (inZone(i, j, radius)) list.push([i, j, i * i + j * j]);
    }
    list.sort((a, b) => a[2] - b[2] || a[1] - b[1] || a[0] - b[0]);
    cells = list.map(([i, j]) => [i, j] as [number, number]);
    cellsByRadius.set(radius, cells);
  }
  return cells;
}

/**
 * Range les bâtiments mal placés, à l'ouverture d'une sauvegarde. Deux cas : une cité d'avant le plan de rues
 * (14 décembre), dont des bâtiments sont sur la place ou sur une rue ; une sauvegarde d'avant les emprises en
 * largeur × profondeur (8 décembre), où une scierie d'une case en prend maintenant deux et chevauche sa voisine.
 * Ceux qui tiennent gardent leur place, du plus ancien au plus récent. Les autres vont sur la place libre la plus
 * proche de la leur, les plus grands d'abord (leurs îlots sont rares). Une fois rangée, la cité ne bouge plus.
 * Vrai si l'un a bougé.
 */
export function settle(k: Kingdom): boolean {
  const occ = new Set<string>();
  const creek = creekOf(k.seed);
  const fits = (type: BuildingType, i: number, j: number) =>
    footprint(type, i, j).every(([ci, cj]) => buildable(ci, cj) && !isCreek(creek, ci, cj) && !occ.has(key(ci, cj)));
  const take = (b: Building) => {
    for (const [ci, cj] of footprint(b.type, b.i, b.j)) occ.add(key(ci, cj));
  };
  const lost: Building[] = [];
  for (const b of [...k.buildings].sort((x, y) => x.id - y.id)) {
    if (fits(b.type, b.i, b.j)) take(b);
    else lost.push(b);
  }
  const size = (b: Building) => BUILDINGS[b.type].w * BUILDINGS[b.type].d;
  let moved = false;
  for (const b of lost.sort((x, y) => size(y) - size(x) || x.id - y.id)) {
    const far = (p: [number, number]) => (p[0] - b.i) ** 2 + (p[1] - b.j) ** 2;
    // Dans la zone d'abord ; faute de place, de plus en plus loin.
    for (let radius = zoneRadius(k) + 2; radius <= PLAN_RADIUS; radius += 4) {
      const spot = cellsNearFirst(radius).filter(([i, j]) => fits(b.type, i, j)).sort((p, q) => far(p) - far(q))[0];
      if (!spot) continue;
      [b.i, b.j] = spot;
      moved = true;
      break;
    }
    take(b);
  }
  return moved;
}

/** La case libre la plus proche de la tour pour ce type (le joueur place lui-même ; ceci sert aux tests et au debug). */
export function nearestFree(k: Kingdom, type: BuildingType): { i: number; j: number } | null {
  const ctx = placeContext(k);
  for (const [i, j] of cellsNearFirst(ctx.radius)) if (placeError(k, type, i, j, ctx) === null) return { i, j };
  return null;
}
