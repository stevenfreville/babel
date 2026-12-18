// Le royaume : son état (un petit objet JSON, c'est aussi la sauvegarde) et ce qu'on en lit.
// Les fonctions qui le changent sont dans actions.ts et time.ts. Elles modifient l'objet reçu :
// l'interface en passe une copie (structuredClone) quand elle veut garder l'ancien.

import {
  BUILDINGS, BuildingType, CHARMS, CHARM_REACH, CalamityKind, Cost, DAMAGE_CAP, DAMAGE_PER, DAMAGED_SHARE, EMBELLISH,
  EmbellishDef, FINE_HOME, FLOOR_POP, HOME_POP, MATERIALS, Material, NIGHT_SHARE, Need, NeedKind, RAMPART_FLOORS, START, STORE, TIERS,
  WORKSHOP, hasLevels,
} from './defs';
import { OldBuilding, OldPlan, fromOldPlan, oldPrice } from './oldPlans';
import {
  TownContext, TownError, townCenter, townFrom, townNearestFree, townPick, townPlaceError, townPose, townRings, townStart,
} from './streets';

export type BuildingState = 'built' | 'site' | 'ruin';

export interface Building {
  id: number;
  type: BuildingType;
  /** son emplacement dans la ville (streets.ts) : la rue et son côté, puis l'endroit sur la rue */
  i: number;
  j: number;
  state: BuildingState;
  /** points de solidité perdus sous les calamités (absent : intact) ; il tombe en ruines à BUILDINGS[type].hp */
  damage?: number;
  /** la calamité qui l'a abattu : sa ruine en garde la trace (noircie, ensablée, fendue, boueuse) jusqu'à ce qu'il soit relevé */
  struck?: CalamityKind;
  /** bâtiment du socle de départ : il ne tombe jamais */
  base?: true;
  /**
   * Le niveau d'un atelier ou d'un jardin (absent : 1) : il vaut autant de fois plus (LEVEL_PRICE, defs.ts). Pour une
   * maison : le niveau sous lequel elle ne descend pas, celui qu'elle avait gagné sur un ancien plan (settle).
   */
  lvl?: number;
}

export type QueueItem =
  | {
    kind: 'building'; id: number; minutesLeft: number; minutesTotal: number; rebuild: boolean; upgrade?: true;
    /** réparation d'un bâtiment abîmé, resté debout pendant les travaux */
    repair?: true;
    /** les dégâts qu'avait le bâtiment en prenant ce niveau : il les retrouve si on arrête (closeSites) */
    damage?: number;
    /** un chantier d'un ancien plan, qui n'existe plus : ce qu'il avait coûté, et le niveau d'avant pour une maison (settle) */
    old?: { cost: Cost; lvl?: number };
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
  /** la dernière nuit de calamité (le jour local, localDay) et les bâtiments qu'elle a touchés : pas plus de NIGHT_SHARE */
  night?: { day: number; ids: number[] };
  /** le plan de la cité ; tout autre que les parcelles est une sauvegarde d'avant, à ranger une fois (settle) */
  plan?: 'lots' | OldPlan;
}

export function newKingdom(now: number, seed: number): Kingdom {
  const k: Kingdom = {
    v: 1, seed, createdAt: now, clock: now, res: { ...START.res }, buildings: [],
    floors: 0, tier: 0, queue: [], nextId: 1, doneFacts: [], plan: 'lots',
  };
  for (const b of townStart(seed)) {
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

/** Le niveau d'un atelier ou d'un jardin : 1 tant qu'on ne l'a pas amélioré. Les autres n'en ont pas (une maison : homeLevel). */
export function levelOf(b: Building): number {
  return hasLevels(b.type) ? Math.max(1, b.lvl ?? 1) : 1;
}

/** Points de solidité qu'il lui reste. */
export function hpLeft(b: Building): number {
  return b.state === 'ruin' ? 0 : BUILDINGS[b.type].hp - (b.damage ?? 0);
}

// --- Les maisons évoluent seules --------------------------------------------------------------

/** Une belle chose fait-elle évoluer les maisons autour d'elle ? Debout, même abîmée. */
const standing = (b: Building) => b.state === 'built';

/**
 * Les belles choses différentes autour d'un point du sol (x, z), dans l'ordre de CHARMS. `counts` : celles qui comptent
 * (d'office, celles qui sont debout).
 */
export function charmsNear(k: Kingdom, x: number, z: number, counts = standing): BuildingType[] {
  const near = new Set<BuildingType>();
  for (const b of k.buildings) {
    if (near.has(b.type) || !CHARMS.includes(b.type) || !counts(b)) continue;
    const c = townCenter(k.seed, b.type, b.i, b.j);
    if (c && Math.hypot(c[0] - x, c[1] - z) < CHARM_REACH) near.add(b.type);
  }
  return CHARMS.filter((t) => near.has(t));
}

/** Les belles choses différentes autour de ce bâtiment : ce qui fait évoluer une maison. */
export function charmsAround(k: Kingdom, b: Building, counts = standing): BuildingType[] {
  const c = townCenter(k.seed, b.type, b.i, b.j);
  return c ? charmsNear(k, c[0], c[1], counts) : [];
}

/** Le niveau d'une maison, de 1 à 5 : un de plus par belle chose différente autour d'elle. */
export function homeLevel(k: Kingdom, b: Building, counts = standing): number {
  return Math.min(HOME_POP.length, Math.max(b.lvl ?? 1, 1 + charmsAround(k, b, counts).length));
}

/**
 * Les maisons qui gagneraient un niveau si une belle chose de ce type venait en (i, j) : celles qui n'en ont pas encore
 * une autour d'elles. Aucune pour un bâtiment qui n'est pas une belle chose. `ignore` : le bâtiment qu'on déplace.
 */
export function homesRaised(k: Kingdom, type: BuildingType, i: number, j: number, ignore?: number): Building[] {
  const at = CHARMS.includes(type) ? townCenter(k.seed, type, i, j) : undefined;
  if (!at) return [];
  const counts = (b: Building) => b.id !== ignore && standing(b);
  return k.buildings.filter((b) => {
    if (b.type !== 'house') return false;
    const c = townCenter(k.seed, b.type, b.i, b.j);
    if (!c || Math.hypot(c[0] - at[0], c[1] - at[1]) >= CHARM_REACH) return false;
    const has = charmsNear(k, c[0], c[1], counts);
    return !has.includes(type) && 2 + has.length > (b.lvl ?? 1);
  });
}

/** Les maisons à portée d'une belle chose posée là : celles qu'elle embellit, ou qu'elle embellira une fois debout. */
export function homesAround(k: Kingdom, b: Building): Building[] {
  const at = CHARMS.includes(b.type) ? townCenter(k.seed, b.type, b.i, b.j) : undefined;
  if (!at) return [];
  return k.buildings.filter((x) => {
    const c = x.type === 'house' ? townCenter(k.seed, x.type, x.i, x.j) : undefined;
    return c != null && Math.hypot(c[0] - at[0], c[1] - at[1]) < CHARM_REACH;
  });
}

/** Le niveau qu'aurait une maison posée en (i, j) ; `moving` : celle qu'on déplace, qui garde ce qu'elle avait gagné. */
export function homeLevelAt(k: Kingdom, i: number, j: number, moving?: number): number {
  const kept = moving == null ? undefined : building(k, moving);
  return homeLevel(k, { id: -1, type: 'house', state: 'built', lvl: kept?.lvl, i, j });
}

/** Habitants logés par ce bâtiment (aucun s'il est en ruines ou en chantier, moitié moins s'il est abîmé). */
export function popOf(k: Kingdom, b: Building): number {
  if (b.state !== 'built' || b.type !== 'house') return 0;
  const pop = HOME_POP[homeLevel(k, b) - 1]!;
  return isDamaged(b) ? Math.floor(pop * DAMAGED_SHARE) : pop;
}

/** Habitants : les bâtiments debout et les étages de la tour. */
export function population(k: Kingdom): number {
  let pop = FLOOR_POP * k.floors;
  for (const b of k.buildings) pop += popOf(k, b);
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
export function nextEmbellish(k: Kingdom): EmbellishDef | undefined {
  return EMBELLISH[embellishLevel(k)];
}

// --- Ce qu'un étage demande ------------------------------------------------------------------

/**
 * Où en est la cité pour une condition. `have` : ce qui est bâti, ruines comprises (une calamité ne reprend rien).
 * `soon` : ce que les chantiers en file y ajouteront.
 */
export function needCount(k: Kingdom, kind: NeedKind): { have: number; soon: number } {
  const out = { have: 0, soon: 0 };
  // Un chantier ne compte pas encore, sauf ce qui y était déjà : une ruine qu'on relève, un bâtiment qui prend un niveau.
  const item = (b: Building) => (b.state === 'site' ? k.queue.find((x) => x.kind === 'building' && x.id === b.id) : undefined);
  const fresh = (b: Building) => {
    const q = item(b);
    return q?.kind === 'building' && !q.rebuild && !q.upgrade;
  };
  for (const b of k.buildings) {
    if (b.type !== (kind === 'garden' ? 'garden' : 'house')) continue;
    let now = 0, then = 1;
    if (kind === 'garden') {
      const q = item(b);
      then = levelOf(b);
      now = fresh(b) ? 0 : q?.kind === 'building' && q.upgrade ? then - 1 : then;
    } else if (kind === 'home') now = fresh(b) ? 0 : 1;
    else {
      now = !fresh(b) && homeLevel(k, b, (c) => !fresh(c)) >= FINE_HOME ? 1 : 0;
      then = homeLevel(k, b, () => true) >= FINE_HOME ? 1 : 0;
    }
    out.have += now;
    out.soon += then - now;
  }
  return out;
}

/** Ce qui fait avancer une condition : bâtir ce type, ou donner un niveau au bâtiment `id`. */
export interface NeedHelp { type: BuildingType; id?: number }

/**
 * Quoi faire pour une condition, ou null quand plus rien ne le permet : pas de place libre et rien à améliorer.
 * Une maison ne s'améliore pas : pour de belles maisons, il faut la belle chose qui manque au plus grand nombre.
 */
export function needHelp(k: Kingdom, kind: NeedKind): NeedHelp | null {
  const room = (type: BuildingType): NeedHelp | null => (BUILDINGS[type].tier <= k.tier && nearestFree(k, type) ? { type } : null);
  switch (kind) {
    case 'garden': {
      const spot = room('garden');
      if (spot) return spot;
      const b = k.buildings
        .filter((x) => x.type === 'garden' && x.state === 'built')
        .sort((x, y) => levelOf(x) - levelOf(y) || x.id - y.id)[0];
      return b ? { type: 'garden', id: b.id } : null;
    }
    case 'home':
      return room('house');
    case 'fineHome': {
      const plain = k.buildings
        .filter((b) => b.type === 'house' && homeLevel(k, b, () => true) < FINE_HOME)
        .map((b) => charmsAround(k, b, () => true));
      const best = CHARMS
        .map((type) => ({ type, lack: plain.filter((has) => !has.includes(type)).length }))
        .filter((c) => c.lack > 0 && room(c.type))
        .sort((a, b) => b.lack - a.lack)[0];
      return best ? { type: best.type } : room('house');
    }
  }
}

export interface FloorNeed extends Need {
  have: number;
  /** ce que les chantiers en file y ajouteront */
  soon: number;
  /** rien ne manque : l'étage peut se bâtir */
  met: boolean;
}

/**
 * Ce que l'étage n demande à la cité et où elle en est, ou null s'il est libre : pas de condition, un étage que la
 * tour a déjà eu (une calamité l'a pris), ou une condition que plus rien ne permet de remplir. La tour n'est donc
 * jamais bloquée pour de bon.
 */
export function floorNeed(k: Kingdom, n: number): FloorNeed | null {
  if (n <= floorRecord(k)) return null;
  const need = (EMBELLISH as readonly EmbellishDef[]).find((e) => e.floor === n)?.need;
  if (!need) return null;
  const at = needCount(k, need.kind);
  const met = at.have >= need.count;
  if (!met && at.soon === 0 && !needHelp(k, need.kind)) return null;
  return { ...need, ...at, met };
}

/** Une marche d'EMBELLISH vue depuis la cité : acquise, la prochaine (le but), ou plus tard. */
export interface EmbellishStep {
  /** ce que Godot reçoit pour montrer la cité à cette marche (CitySnapshot.embellish) : 1 pour la première */
  level: number;
  floor: number;
  name: string;
  /** done : acquise. next : la prochaine. soon : celle d'après. hidden : les suivantes. */
  state: 'done' | 'next' | 'soon' | 'hidden';
  /** ce que son étage demande à la cité, pour la prochaine et celle d'après */
  need?: FloorNeed;
}

/**
 * Toutes les marches d'EMBELLISH, de la première à la dernière : la fiche de la tour les montre.
 * Pour la curiosité (Steven, 14 décembre), on ne dévoile pas tout : seule la prochaine se voit dans la cité, celle
 * d'après (soon) ne donne que son nom et sa condition, les suivantes (hidden) restent des points d'interrogation.
 */
export function embellishSteps(k: Kingdom): EmbellishStep[] {
  const got = embellishLevel(k);
  return EMBELLISH.map((e, n) => {
    const step: EmbellishStep = {
      level: n + 1, floor: e.floor, name: e.name, state: n < got ? 'done' : n === got ? 'next' : n === got + 1 ? 'soon' : 'hidden',
    };
    const need = step.state === 'next' || step.state === 'soon' ? floorNeed(k, e.floor) : null;
    if (need) step.need = need;
    return step;
  });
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

/** Combien de bâtiments différents un soir peut toucher, toutes frappes comprises : un tiers de la cité, au moins un. */
export function nightCap(k: Kingdom): number {
  return Math.max(1, Math.floor(k.buildings.length * NIGHT_SHARE));
}

// --- La carte -------------------------------------------------------------------------------
// La ville est en rues rondes bordées de parcelles (streets.ts), autour de la tour. L'emplacement (i, j) d'un bâtiment dit
// sa rue, le côté et sa parcelle : il se lit et se compare, il ne se calcule pas.

/** Le bâtiment (ou le chantier, ou la ruine) posé en (i, j), tel que Godot le renvoie quand on le touche. */
export function buildingAt(k: Kingdom, i: number, j: number): Building | undefined {
  return k.buildings.find((b) => b.i === i && b.j === j);
}

/** Le bâtiment dont l'emprise est sous le point (x, z) du sol, en mètres, à un doigt près. */
export function buildingOn(k: Kingdom, x: number, z: number): Building | undefined {
  let best: Building | undefined;
  let near = 0.6;
  for (const b of k.buildings) {
    if (!townCenter(k.seed, b.type, b.i, b.j)) continue;
    const [cx, cz, yaw, w, d] = townPose(k.seed, b.type, b.i, b.j).rect;
    const dx = x - cx, dz = z - cz;
    const along = Math.abs(dx * Math.cos(yaw) - dz * Math.sin(yaw)) - w / 2;
    const deep = Math.abs(dx * Math.sin(yaw) + dz * Math.cos(yaw)) - d / 2;
    const out = Math.hypot(Math.max(along, 0), Math.max(deep, 0));
    if (out < near) [best, near] = [b, out];
  }
  return best;
}

/** La tour, telle que Godot la renvoie quand on la touche : (-1, -1), où rien ne se pose. */
export function isTower(i: number, j: number): boolean {
  return i === -1 && j === -1;
}

let lastZone: { sig: string; rings: number } | undefined;

/**
 * Combien de fois le rempart a reculé, plus un (townRings) : la tour le pousse à chaque étage de RAMPART_FLOORS qu'elle a
 * atteint (son record). Aucun bâtiment ne reste dehors.
 */
export function zoneRings(k: Kingdom): number {
  const best = floorRecord(k);
  const sig = `${k.seed}|${best}|${k.buildings.map((b) => `${b.type}${b.i},${b.j}`).join(' ')}`;
  if (lastZone?.sig === sig) return lastZone.rings;
  const rings = townRings(k.seed, best, k.buildings);
  lastZone = { sig, rings };
  return rings;
}

/**
 * Le prochain étage qui fait reculer le rempart, ou rien quand tout le plan est ouvert. Une cité rangée depuis un ancien
 * plan peut avoir plus de place que sa tour n'en donne : c'est l'étage qui en ouvrira vraiment davantage.
 */
export function nextRampart(k: Kingdom): number | undefined {
  return RAMPART_FLOORS[zoneRings(k) - 1];
}

/** outside : au-delà du rempart ; street : pas de parcelle à cet endroit ; tower : la place, qui reste libre. */
export type PlaceError = TownError | 'tower';

/**
 * Ce qu'il faut savoir pour tester un emplacement : à calculer une fois quand on en teste beaucoup.
 * `ignore` : le bâtiment qu'on déplace, dont la place compte comme libre.
 */
export function placeContext(k: Kingdom, ignore?: number): TownContext {
  return { seed: k.seed, placed: k.buildings.filter((b) => b.id !== ignore), rings: zoneRings(k) };
}

/** Peut-on poser un bâtiment de ce type en (i, j) ? null si oui, sinon la raison. */
export function placeError(k: Kingdom, type: BuildingType, i: number, j: number, ctx = placeContext(k)): PlaceError | null {
  return townPlaceError(type, i, j, ctx);
}

/**
 * Ce que désigne un toucher du sol au point (x, z), en mètres, pour ce type : la parcelle libre qu'on touche, ou pourquoi
 * il n'y en a pas (townPick).
 */
export function pickAt(
  k: Kingdom, type: BuildingType, x: number, z: number, ctx = placeContext(k),
): { i: number; j: number; err: PlaceError | null } {
  return townPick(type, x, z, ctx);
}

/**
 * Range la cité à l'ouverture d'une sauvegarde d'avant les parcelles (au pas près, en quartiers, en éventail, ou sur le
 * quadrillage), une fois pour toutes : chaque bâtiment va sur la parcelle libre la plus proche de là où il était (townFrom), et les
 * logements d'avant deviennent des maisons qui gardent leur niveau (oldPlans.ts). Une maison que le rangement éloigne de
 * son jardin ou de sa fontaine garde aussi le sien : personne ne perd ce qu'il a bâti. Vrai si quelque chose a changé.
 */
export function settle(k: Kingdom): boolean {
  if (k.plan === 'lots') return false;
  const old = k.buildings as (Building & OldBuilding)[];
  const was = old.map((b) => ({ id: b.id, ...fromOldPlan(k.seed, k.plan as OldPlan | undefined, b) }));
  // Le niveau qu'avaient les maisons, sur les deux derniers plans : elles évoluaient déjà avec ce qui les entourait.
  const charms = was.filter((b, n) => CHARMS.includes(b.type) && standing(old[n]!));
  const earned = (b: (typeof was)[number]) => 1 + CHARMS.filter((type) => (
    charms.some((c) => c.type === type && Math.hypot(c.at[0] - b.at[0], c.at[1] - b.at[1]) < CHARM_REACH)
  )).length;
  const had = k.plan === 'quarters' || k.plan === 'streets' ? new Map(was.filter((b) => b.type === 'house').map((b) => [b.id, earned(b)])) : undefined;
  const to = townFrom(k.seed, floorRecord(k), was);
  k.buildings = old.flatMap((b, n) => {
    const spot = to.get(b.id);
    if (!spot) return [];
    const { type, lvl } = was[n]!;
    const moved: Building = { ...b, type, i: spot.i, j: spot.j };
    if (lvl != null) moved.lvl = lvl;
    // Moins solide qu'avant : il reste debout, à un point de la ruine.
    if (moved.state === 'built' && moved.damage) moved.damage = Math.min(moved.damage, Math.max(1, BUILDINGS[type].hp - 1));
    return [moved];
  });
  k.queue = k.queue.filter((q) => q.kind === 'floor' || to.has(q.id));
  // Un chantier d'un logement d'avant : s'il est annulé, il rend ce qu'il avait coûté, pas le prix d'une maison d'aujourd'hui.
  for (const q of k.queue) {
    if (q.kind !== 'building' || q.rebuild || q.repair) continue;
    const price = oldPrice(old.find((b) => b.id === q.id)!.type, q.upgrade === true, k.plan as OldPlan | undefined);
    if (price) q.old = price;
  }
  k.plan = 'lots';
  for (const b of k.buildings) {
    const level = Math.min(HOME_POP.length, had?.get(b.id) ?? 0);
    if (level > homeLevel(k, b)) b.lvl = level;
  }
  return true;
}

/** L'emplacement libre le plus proche de la tour pour ce type (le joueur place lui-même ; ceci dit s'il reste de la place, et sert aux tests). */
export function nearestFree(k: Kingdom, type: BuildingType): { i: number; j: number } | null {
  return townNearestFree(type, placeContext(k));
}
