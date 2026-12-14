// Le royaume : son état (un petit objet JSON, c'est aussi la sauvegarde) et ce qu'on en lit.
// Les fonctions qui le changent sont dans actions.ts et time.ts. Elles modifient l'objet reçu :
// l'interface en passe une copie (structuredClone) quand elle veut garder l'ancien.

import {
  BUILDINGS, BuildingType, CalamityKind, DAMAGE_CAP, DAMAGE_PER, DAMAGED_SHARE, EMBELLISH, FLOOR_POP, MATERIALS,
  Material, RAMPART_FLOORS, START, STORE, TIERS, WORKSHOP,
} from './defs';
import {
  FanContext, FanError, MAX_RINGS, fanFootprint, fanFromGrid, fanLotAt, fanNearestFree, fanOccupied, fanPlaceError,
  fanRings, fanSpotAt, fanStart,
} from './fan';

export type BuildingState = 'built' | 'site' | 'ruin';

export interface Building {
  id: number;
  type: BuildingType;
  /** sa parcelle d'origine dans l'éventail (fan.ts) : j le rang, i la place dans le rang */
  i: number;
  j: number;
  state: BuildingState;
  /** points de solidité perdus sous les calamités (absent : intact) ; il tombe en ruines à BUILDINGS[type].hp */
  damage?: number;
  /** la calamité qui l'a abattu : sa ruine en garde la trace (noircie, ensablée, fendue, boueuse) jusqu'à ce qu'il soit relevé */
  struck?: CalamityKind;
  /** bâtiment du socle de départ : il ne tombe jamais */
  base?: true;
  /** le niveau d'un atelier (absent : 1) : il produit et garde autant de fois plus (LEVEL_PRICE, defs.ts) */
  lvl?: number;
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
  /** la cité est sur les parcelles en éventail ; absent : une sauvegarde du quadrillage, à ranger (settle) */
  plan?: 'fan';
}

export function newKingdom(now: number, seed: number): Kingdom {
  const k: Kingdom = {
    v: 1, seed, createdAt: now, clock: now, res: { ...START.res }, buildings: [],
    floors: 0, tier: 0, queue: [], nextId: 1, doneFacts: [], plan: 'fan',
  };
  for (const b of fanStart()) {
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

/** Le niveau d'un atelier : 1 tant qu'on ne l'a pas amélioré. Les autres bâtiments n'en ont pas (toujours 1). */
export function levelOf(b: Building): number {
  return BUILDINGS[b.type].makes ? Math.max(1, b.lvl ?? 1) : 1;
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

/** Une marche d'EMBELLISH vue depuis la cité : acquise, la prochaine (le but), ou plus tard. */
export interface EmbellishStep {
  /** ce que Godot reçoit pour montrer la cité à cette marche (CitySnapshot.embellish) : 1 pour la première */
  level: number;
  floor: number;
  name: string;
  /** done : acquise. next : la prochaine. soon : celle d'après. hidden : les suivantes. */
  state: 'done' | 'next' | 'soon' | 'hidden';
}

/**
 * Toutes les marches d'EMBELLISH, de la première à la dernière : la fiche de la tour les montre.
 * Pour la curiosité (Steven, 14 décembre), on ne dévoile pas tout : seule la prochaine se voit dans la cité, celle
 * d'après (soon) ne donne que son nom, les suivantes (hidden) restent des points d'interrogation.
 */
export function embellishSteps(k: Kingdom): EmbellishStep[] {
  const got = embellishLevel(k);
  return EMBELLISH.map((e, n) => ({
    level: n + 1, floor: e.floor, name: e.name, state: n < got ? 'done' : n === got ? 'next' : n === got + 1 ? 'soon' : 'hidden',
  }));
}

/**
 * Où en est la tour vers sa prochaine marche, de 0 à 1 : en étages debout, depuis la dernière marche acquise
 * (ou le sol). 1 quand elle les a toutes.
 */
export function embellishProgress(k: Kingdom): number {
  const got = embellishLevel(k);
  const next = EMBELLISH[got];
  if (!next) return 1;
  const from = got > 0 ? EMBELLISH[got - 1]!.floor : 0;
  return Math.max(0, Math.min(1, (k.floors - from) / (next.floor - from)));
}

/**
 * Revenu passif par heure : chaque atelier debout, fois son niveau. Les ruines et les chantiers ne produisent rien,
 * un bâtiment abîmé moitié moins.
 */
export function ratesPerHour(k: Kingdom): Record<Material, number> {
  const r: Record<Material, number> = { wood: 0, brick: 0, marble: 0 };
  for (const b of k.buildings) {
    const makes = BUILDINGS[b.type].makes;
    if (makes && b.state === 'built') r[makes.material] += makes.perHour * levelOf(b) * (isDamaged(b) ? DAMAGED_SHARE : 1);
  }
  return r;
}

/**
 * Ce que les ateliers peuvent garder de chaque matière : STORE par atelier debout, fois son niveau (abîmé, il garde
 * autant ; en ruines ou en chantier, rien). Au-delà, la production attend (collect, time.ts).
 */
export function storeCap(k: Kingdom): Record<Material, number> {
  const cap: Record<Material, number> = { wood: 0, brick: 0, marble: 0 };
  for (const m of MATERIALS) {
    for (const b of k.buildings) if (b.type === WORKSHOP[m] && b.state === 'built') cap[m] += STORE[m] * levelOf(b);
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

/** Ce qu'un palier débloque : ses bâtiments, dans l'ordre des règles. La place, elle, vient de la tour (RAMPART_FLOORS). */
export function tierUnlocks(tier: number): { types: BuildingType[] } {
  return { types: (Object.keys(BUILDINGS) as BuildingType[]).filter((t) => BUILDINGS[t].tier === tier) };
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
// La cité est en éventail (fan.ts) : des anneaux de parcelles autour de la tour, deux rangs dos à dos entre deux
// rues rondes. La « case » (i, j) d'un bâtiment est sa parcelle d'origine : j son rang (0 et 1 pour le premier
// anneau), i sa place dans le rang.

/** Les parcelles d'un bâtiment de ce type posé en (i, j) : w le long du rang, d rangs de fond. */
export function footprint(type: BuildingType, i: number, j: number): [number, number][] {
  return fanFootprint(type, i, j);
}

/** Parcelles prises par les bâtiments, chantiers et ruines compris. */
export function occupied(k: Kingdom): Set<string> {
  return fanOccupied(k.buildings);
}

/** Le bâtiment (ou le chantier, ou la ruine) qui couvre la parcelle (i, j), s'il y en a un. */
export function buildingAt(k: Kingdom, i: number, j: number): Building | undefined {
  return k.buildings.find((b) => {
    const { w, d } = BUILDINGS[b.type];
    return i >= b.i && i < b.i + w && j >= b.j && j < b.j + d;
  });
}

/** Le bâtiment dont la parcelle est sous le point (x, z) du sol, en mètres (sur une rue : celle d'à côté). */
export function buildingOn(k: Kingdom, x: number, z: number): Building | undefined {
  const lot = fanLotAt(x, z);
  return lot && buildingAt(k, lot.i, lot.j);
}

/** La tour, telle que Godot la renvoie quand on la touche : (-1, -1), qui n'est la parcelle de personne. */
export function isTower(i: number, j: number): boolean {
  return i === -1 && j === -1;
}

let lastZone: { sig: string; rings: number } | undefined;

/**
 * Le nombre d'anneaux ouverts : le rempart est juste derrière le dernier. C'est la tour qui le pousse (fanRings) :
 * un anneau au départ, un de plus à chaque étage de RAMPART_FLOORS qu'elle a atteint (son record). Aucun bâtiment
 * ne reste dehors.
 */
export function zoneRings(k: Kingdom): number {
  const best = floorRecord(k);
  const sig = `${best}|${k.buildings.map((b) => `${b.type}${b.i},${b.j}`).join(' ')}`;
  if (lastZone?.sig === sig) return lastZone.rings;
  const rings = fanRings(best, k.buildings);
  lastZone = { sig, rings };
  return rings;
}

/**
 * Le prochain étage qui fait reculer le rempart, ou rien quand tout le plan est ouvert. Une cité rangée depuis le
 * quadrillage peut avoir plus d'anneaux que sa tour n'en donne : c'est l'étage qui en ouvrira vraiment un de plus.
 */
export function nextRampart(k: Kingdom): number | undefined {
  return RAMPART_FLOORS[zoneRings(k) - 1];
}

/**
 * outside : au-delà du dernier anneau ouvert ; street : à cheval sur un rayon ; tower : la place, qui reste libre
 * (elle n'a pas de parcelle : c'est le toucher qui le dit, pickAt).
 */
export type PlaceError = FanError | 'tower';

/**
 * Ce qu'il faut savoir pour tester une parcelle : à calculer une fois quand on en teste beaucoup.
 * `ignore` : le bâtiment qu'on déplace, dont les parcelles comptent comme libres (on peut le décaler d'un cran).
 */
export function placeContext(k: Kingdom, ignore?: number): FanContext {
  const occ = occupied(k);
  const lifted = ignore == null ? undefined : building(k, ignore);
  if (lifted) for (const [ci, cj] of footprint(lifted.type, lifted.i, lifted.j)) occ.delete(`${ci},${cj}`);
  return { occ, rings: zoneRings(k) };
}

/** Peut-on poser un bâtiment de ce type sur la parcelle (i, j) ? null si oui, sinon la raison. */
export function placeError(k: Kingdom, type: BuildingType, i: number, j: number, ctx = placeContext(k)): PlaceError | null {
  return fanPlaceError(type, i, j, ctx);
}

/**
 * Ce que désigne un toucher du sol au point (x, z), en mètres, pour ce type : sa parcelle d'origine, et pourquoi il
 * ne peut pas y aller (null s'il le peut). La place de la tour et le dehors du plan n'ont pas de parcelle : (-1, -1).
 */
export function pickAt(
  k: Kingdom, type: BuildingType, x: number, z: number, ctx = placeContext(k),
): { i: number; j: number; err: PlaceError | null } {
  const spot = fanSpotAt(x, z, type);
  if (typeof spot === 'string') return { i: -1, j: -1, err: spot };
  return { ...spot, err: fanPlaceError(type, spot.i, spot.j, ctx) };
}

/**
 * Range la cité à l'ouverture d'une sauvegarde. Une cité du quadrillage (avant le 14 décembre, sans `plan`) passe
 * sur les parcelles, une fois pour toutes : chaque bâtiment va sur l'emplacement libre le plus proche de là où il
 * était (fanFromGrid). Une cité déjà sur les parcelles ne bouge pas, sauf un bâtiment qui n'y tiendrait plus : il
 * va sur la place libre la plus proche de la tour. Vrai si quelque chose a changé.
 */
export function settle(k: Kingdom): boolean {
  if (k.plan !== 'fan') {
    const to = fanFromGrid(k.buildings);
    for (const b of k.buildings) {
      const lot = to.get(b.id);
      if (lot) [b.i, b.j] = [lot.i, lot.j];
    }
    k.plan = 'fan';
    return true;
  }
  const occ = new Set<string>();
  const ctx: FanContext = { occ, rings: MAX_RINGS };
  const take = (b: Building) => { for (const [ci, cj] of footprint(b.type, b.i, b.j)) occ.add(`${ci},${cj}`); };
  // Les bâtiments bien placés gardent leur place, du plus ancien au plus récent ; les autres se casent ensuite.
  const lost: Building[] = [];
  for (const b of [...k.buildings].sort((x, y) => x.id - y.id)) {
    if (fanPlaceError(b.type, b.i, b.j, ctx) === null) take(b);
    else lost.push(b);
  }
  let moved = false;
  for (const b of lost) {
    const spot = fanNearestFree(b.type, ctx);
    if (!spot) continue;
    [b.i, b.j] = [spot.i, spot.j];
    take(b);
    moved = true;
  }
  return moved;
}

/** L'emplacement libre le plus proche de la tour pour ce type (le joueur place lui-même ; ceci sert aux tests et au debug). */
export function nearestFree(k: Kingdom, type: BuildingType): { i: number; j: number } | null {
  return fanNearestFree(type, placeContext(k));
}
