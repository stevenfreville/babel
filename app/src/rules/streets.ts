// La ville en rues rondes. Steven l'a choisie le 17 décembre (docs/temps-ecran.md, « Les rues rondes ») ; elle remplace les
// quartiers de la veille, où les maisons ne regardaient pas les chemins. Des rues font le tour de la tour, jamais tout à
// fait rondes, et des ruelles vont de l'une à l'autre. De part et d'autre, dos à dos, des parcelles toutes tracées : on ne
// choisit plus au mètre près, on prend une parcelle (Steven, le même jour : « il faudrait que ça soit prédéfini »).
// Tout bâtiment tient dans une parcelle, la porte vers la rue ; la carrière en prend deux côte à côte.
// Un emplacement s'écrit (i, j) : i dit la rue et le côté de la rue, j le numéro de la parcelle (la première des deux).
// Seules les fonctions d'ici le lisent. Tout vient de la graine : le rempart qui recule montre des rues de plus, sans
// toucher aux autres.
// Ici, la géométrie et les règles de place ; kingdom.ts s'en sert pour le royaume (placeError, zoneRings, settle).
// Godot ne connaît pas ces rues : il dessine ce que city/snapshot.ts et city/godot.ts lui donnent.

import { BUILDINGS, BuildingType, RAMPART_FLOORS } from './defs';
import { HOME_YAW } from './creek';
import { hash, rng } from './rng';

const TAU = Math.PI * 2;
/** L'angle (x, z) d'où regarde la vue d'accueil : une avenue descend vers elle. */
export const HOME_ANGLE = Math.PI / 2 - HOME_YAW;
/** L'unité des emprises (BUILDINGS, w et d), en mètres. */
export const STEP_M = 0.6;
/** Plus près de la tour, c'est la place : la rue 0 en fait le tour. */
const PLAZA = 9.5;
/** Le premier mur possible, au bord de la place. */
const FRONT = 10.2;
/** D'une rue à la suivante : deux rangées de maisons dos à dos. Réglé pour que chaque rempart en ouvre à peu près autant. */
const PITCH = 9.8;
/** Une parcelle, en mètres : de quoi tenir le plus large (un atelier) et le plus profond (une maison). */
const LOT_W = 8 * STEP_M;
const LOT_D = 6 * STEP_M;
/** Le pas d'une rue, en mètres, à peu près ; un point de rue se dessine tous les NODE pas. */
const SLIDE = 0.3;
const NODE = 5;
/** Demi-largeurs dessinées, en mètres. */
const AVENUE = 0.78;
const STREET = 0.46;
const LANE = 0.36;
/** Ce qu'un mur laisse au bord d'une avenue, d'une ruelle et de sa rue (la sienne, il peut reculer un peu plus : SETBACK). */
const OFF_AVENUE = 0.35;
const OFF_LANE = 0.16;
const OFF_STREET = 0.22;
const SETBACK = 0.4;
/** Entre deux parcelles, au moins. */
const GAP = 0.24;
/** Du mur d'un bâtiment au milieu du rempart, et d'une rue au milieu du rempart. */
const WALL = 1.7;
const STREET_WALL = 1.1;
/** Trois avenues, de la place aux portes du rempart : la première descend vers la vue d'accueil. */
const AVENUES = 3;
/** Le premier rempart, et ce dont il recule à chaque étage de RAMPART_FLOORS, en mètres. */
const WALL_0 = 26;
const WALL_STEP = 6.8;
/** Le plan s'arrête là : un rempart à 99 m, plus loin que ce qu'une cité atteint en des années. */
export const MAX_RINGS = RAMPART_FLOORS.length + 1;
const STREETS = Math.floor((WALL_0 + WALL_STEP * (MAX_RINGS - 1) + 2 - PLAZA) / PITCH) + 1;
/** Ce qu'une rue s'écarte du rond parfait, au plus, en mètres. */
const WOBBLE = 1.4;

const round3 = (v: number) => Math.round(v * 1000) / 1000;
const round4 = (v: number) => Math.round(v * 10000) / 10000;

/** Le rayon du rempart, en mètres, quand il a reculé `rings - 1` fois. */
export function wallAt(rings: number): number {
  return WALL_0 + WALL_STEP * (rings - 1);
}

// --- Les rues ---------------------------------------------------------------------------------

/** Une rue : ses `n` pas, et où passe son milieu à chacun d'eux. */
interface Street { n: number; r: Float64Array; x: Float64Array; z: Float64Array }

/** Un rectangle tourné : son milieu, l'axe de sa façade (c, -s), celui de sa porte (s, c), et ses demi-côtés. */
interface Box { x: number; z: number; c: number; s: number; hw: number; hd: number }

/** Un emplacement, calculé une fois : `far`, son coin le plus loin de la tour. */
interface Spot extends Box { yaw: number; far: number }

/**
 * Une parcelle : son rectangle, et l'endroit de la rue qu'elle regarde (le pas `m`). `luck` : son hasard, d'où viennent son
 * recul et son angle. `next` : la suivante est juste à côté, sans avenue ni ruelle entre les deux.
 */
interface Lot extends Spot { k: number; side: 1 | -1; m: number; luck: number; push?: number; next: boolean }

/** Une ruelle, d'un point de la rue k à un point de la rue k + 1 (en pas, des multiples de NODE). */
interface Lane { from: number; to: number; ax: number; az: number; bx: number; bz: number }

interface Town {
  seed: number;
  /** la phase de chaque avenue */
  avenues: number[];
  /** ce qui écarte les rues du rond : trois vagues, qui tournent d'une rue à la suivante */
  waves: { n: number; amp: number; phase: number; turn: number }[];
  streets: Street[];
  lanes: Lane[][];
  spots: Map<string, Spot>;
  rows: Map<number, Lot[]>;
  /** les parcelles que prend une carrière */
  covers: Map<string, string[]>;
}

let lastTown: Town | undefined;

function townOf(seed: number): Town {
  if (lastTown?.seed === seed) return lastTown;
  const a = rng(Math.imul(seed, 104729) + 41);
  const w = rng(hash(`${seed}:rondes`));
  lastTown = {
    seed,
    avenues: Array.from({ length: AVENUES }, () => a() * TAU),
    waves: ([[2, 0.62], [3, 0.5], [5, 0.26]] as const).map(([n, amp]) => (
      { n, amp, phase: w() * TAU, turn: (0.15 + w() * 0.25) * (w() < 0.5 ? -1 : 1) }
    )),
    streets: [], lanes: [], spots: new Map(), rows: new Map(), covers: new Map(),
  };
  return lastTown;
}

const mod = (m: number, n: number) => ((m % n) + n) % n;
/** Un angle, entre -π et π. */
const turn = (a: number) => Math.atan2(Math.sin(a), Math.cos(a));

function streetOf(t: Town, k: number): Street {
  const known = t.streets[k];
  if (known) return known;
  const mid = PLAZA + PITCH * k;
  const n = NODE * Math.round((TAU * mid) / SLIDE / NODE);
  const out: Street = { n, r: new Float64Array(n), x: new Float64Array(n), z: new Float64Array(n) };
  // La rue 0 est le bord de la place, rond ; la première rue ondule un peu moins que les autres.
  const bend = Math.min(1, k * 0.75);
  for (let m = 0; m < n; m++) {
    const a = (TAU * m) / n;
    const r = mid + bend * t.waves.reduce((sum, w) => sum + w.amp * Math.sin(w.n * a + w.phase + w.turn * k), 0);
    out.r[m] = r;
    out.x[m] = r * Math.cos(a);
    out.z[m] = r * Math.sin(a);
  }
  t.streets[k] = out;
  return out;
}

/** Le rayon d'une rue à cet angle. */
function radiusAt(s: Street, a: number): number {
  const m = mod((a / TAU) * s.n, s.n);
  const m0 = Math.floor(m);
  return s.r[m0 % s.n]! + (s.r[(m0 + 1) % s.n]! - s.r[m0 % s.n]!) * (m - m0);
}

/** L'angle d'une avenue au rayon r : elle ondule un peu. */
function avenueAngle(t: Town, n: number, r: number): number {
  return HOME_ANGLE + (TAU * n) / AVENUES + (0.9 * Math.sin(r * 0.17 + t.avenues[n]!)) / r;
}

/**
 * Les ruelles entre la rue k et la suivante : une toutes les quatre ou cinq parcelles. Aucune au bord de la place, où
 * chacune coûterait une parcelle sur trois : les avenues y mènent déjà.
 */
function lanesOf(t: Town, k: number): Lane[] {
  const known = t.lanes[k];
  if (known) return known;
  const r = rng(hash(`${t.seed}:ruelles:${k}`));
  const inner = streetOf(t, k), outer = streetOf(t, k + 1);
  const mid = PLAZA + PITCH * (k + 0.5), arc = TAU / AVENUES;
  const out: Lane[] = [];
  for (let s = 0; s < AVENUES; s++) {
    const a0 = avenueAngle(t, s, mid), n = k === 0 ? 1 : Math.max(2, Math.round((arc * mid) / 24));
    for (let j = 1; j < n; j++) {
      const a = a0 + (arc * (j + (r() - 0.5) * 0.36)) / n, slant = ((r() - 0.5) * 2.4) / mid;
      const on = (st: Street, at: number) => mod(NODE * Math.round(((at / TAU) * st.n) / NODE), st.n);
      const from = on(inner, a - slant), to = on(outer, a + slant);
      out.push({ from, to, ax: inner.x[from]!, az: inner.z[from]!, bx: outer.x[to]!, bz: outer.z[to]! });
    }
  }
  t.lanes[k] = out;
  return out;
}

// --- Les parcelles ------------------------------------------------------------------------------

/** L'emprise d'un type, en mètres : le long de la façade, puis en profondeur. */
const sizeOf = (type: BuildingType): [number, number] => [BUILDINGS[type].w * STEP_M, BUILDINGS[type].d * STEP_M];
/** Ce type prend-il deux parcelles ? */
const isWide = (type: BuildingType) => BUILDINGS[type].w * STEP_M > LOT_W;

/** Le hasard d'un bâtiment sans recul ni angle. */
const STRAIGHT = 50 << 8;

/** L'emprise de w x d mètres au pas m d'une rue, de ce côté, la porte vers la rue ; `push` : un recul de plus, en mètres. */
function boxAt(st: Street, k: number, side: 1 | -1, m: number, w: number, d: number, luck: number, push = 0): Spot {
  const before = mod(m - 2, st.n), after = (m + 2) % st.n;
  const dx = st.x[after]! - st.x[before]!, dz = st.z[after]! - st.z[before]!;
  const len = Math.hypot(dx, dz);
  // De la rue vers le bâtiment.
  const nx = (side * dz) / len, nz = (-side * dx) / len;
  const back = (k === 0 ? FRONT - PLAZA : STREET + OFF_STREET) + ((luck % 100) / 100) * SETBACK + push + d / 2;
  const x = st.x[m]! + nx * back, z = st.z[m]! + nz * back;
  const yaw = turn(Math.atan2(-nx, -nz) + (((luck >> 8) % 100) / 100 - 0.5) * 0.09);
  const c = Math.cos(yaw), s = Math.sin(yaw);
  const hw = w / 2, hd = d / 2;
  // Le coin le plus loin : chaque demi-côté du sens qui éloigne de la tour.
  const u = x * c - z * s >= 0 ? hw : -hw, v = x * s + z * c >= 0 ? hd : -hd;
  return { x, z, yaw, c, s, hw, hd, far: Math.hypot(x + c * u + s * v, z - s * u + c * v) };
}

/** Deux rectangles tournés sont-ils à moins de `gap` l'un de l'autre ? */
function touch(
  ax: number, az: number, ac: number, as: number, ahw: number, ahd: number, b: Box, gap: number,
): boolean {
  const dx = b.x - ax, dz = b.z - az, g = gap / 2;
  const hw = ahw + g, hd = ahd + g, ow = b.hw + g, od = b.hd + g;
  // Les axes de l'un vus depuis l'autre : leur cosinus et leur sinus.
  const c = Math.abs(ac * b.c + as * b.s), s = Math.abs(as * b.c - ac * b.s);
  return Math.abs(dx * ac - dz * as) < hw + ow * c + od * s
    && Math.abs(dx * as + dz * ac) < hd + ow * s + od * c
    && Math.abs(dx * b.c - dz * b.s) < ow + hw * c + hd * s
    && Math.abs(dx * b.s + dz * b.c) < od + hw * s + hd * c;
}
const meet = (a: Box, b: Box, gap: number) => touch(a.x, a.z, a.c, a.s, a.hw, a.hd, b, gap);

/** Un bout de voie, vu comme un rectangle : `half`, sa demi-largeur avec ce qu'on laisse libre à côté. */
function strip(ax: number, az: number, bx: number, bz: number, half: number): Box {
  const len = Math.hypot(bx - ax, bz - az) || 1;
  return { x: (ax + bx) / 2, z: (az + bz) / 2, c: (bx - ax) / len, s: -(bz - az) / len, hw: len / 2, hd: half };
}

/** Ce qui sépare la façade du bord de sa rue, en mètres : dans un virage, un de ses coins peut mordre dessus (moins de 0). */
function room(st: Street, k: number, side: 1 | -1, b: Box): number {
  return Math.min(...[-b.hw, 0, b.hw].map((u) => {
    const x = b.x + b.c * u + b.s * b.hd, z = b.z - b.s * u + b.c * b.hd;
    return side * (Math.hypot(x, z) - radiusAt(st, Math.atan2(z, x)));
  })) - (k === 0 ? FRONT - PLAZA - 0.05 : STREET + 0.1);
}

/**
 * Les parcelles d'un côté d'une rue, dans l'ordre du tour, à partir de l'avenue de devant. Entre deux voies, il en tient
 * autant que possible, et ce qui reste se partage entre elles : leur écart change donc d'un bout de rue à l'autre.
 */
function rowOf(t: Town, k: number, side: 1 | -1): Lot[] {
  const id = 2 * k + (side < 0 ? 1 : 0);
  const known = t.rows.get(id);
  if (known) return known;
  const st = streetOf(t, k), n = st.n;
  const band = side > 0 ? k : k - 1;
  // Ce qu'une parcelle ne touche pas : les avenues, les ruelles, et l'autre rangée, dos à dos.
  const roads: Box[] = lanesOf(t, band).map((l) => strip(l.ax, l.az, l.bx, l.bz, LANE + OFF_LANE));
  const r0 = PLAZA + PITCH * band - WOBBLE, r1 = r0 + PITCH + 2 * WOBBLE;
  for (let a = 0; a < AVENUES; a++) {
    for (let r = r0; r < r1; r += 1.9) {
      const p = avenueAngle(t, a, r), q = avenueAngle(t, a, r + 1.9);
      roads.push(strip(r * Math.cos(p), r * Math.sin(p), (r + 1.9) * Math.cos(q), (r + 1.9) * Math.sin(q), AVENUE + OFF_AVENUE));
    }
  }
  const back = side < 0 ? rowOf(t, k - 1, 1) : [];
  const clear = (b: Box) => {
    const close = (o: Box) => Math.hypot(o.x - b.x, o.z - b.z) < 12;
    if (roads.some((o) => close(o) && meet(b, o, 0)) || back.some((o) => close(o) && meet(b, o, GAP))) return false;
    return room(st, k, side, b) >= 0;
  };
  const start = Math.round((avenueAngle(t, 0, PLAZA + PITCH * k) / TAU) * n);
  const out: Lot[] = [];
  // La parcelle numéro `q` au pas `o` du tour : son premier hasard qui tient là, au pire ni recul ni angle.
  const lotAt = (o: number, q: number): Lot | undefined => {
    const m = mod(start + o, n);
    for (let go = 0; go < 4; go++) {
      const luck = go < 3 ? hash(`${t.seed}:parcelle:${k}:${side}:${q}:${go}`) : STRAIGHT;
      const b = boxAt(st, k, side, m, LOT_W, LOT_D, luck);
      if (clear(b)) return { ...b, k, side, m, luck, next: true };
    }
    return undefined;
  };
  for (let o = 0; o < n; o++) {
    const one = lotAt(o, out.length), before = out.at(-1);
    if (!one || (before && meet(before, one, GAP))) continue;
    // Un bout de rue, d'une voie à la suivante : les parcelles serrées l'une contre l'autre, tant qu'il y a la place.
    const first = out.length, at = [o];
    let lots = [one], end = o;
    for (let p = o + 1; p < n; p++) {
      const lot = lotAt(p, first + at.length);
      if (!lot) break;
      end = p;
      if (meet(lots.at(-1)!, lot, GAP)) continue;
      at.push(p);
      lots.push(lot);
    }
    // Ce qui reste se partage entre elles, si tout tient encore.
    const spare = end - at.at(-1)!;
    const spread = at.map((p, q) => lotAt(p + Math.round((spare * (q + 0.5)) / at.length), first + q));
    if (spread.every((lot, q) => lot && (q === 0 || !meet(spread[q - 1]!, lot, GAP)))) lots = spread as Lot[];
    lots.at(-1)!.next = false;
    // Coupé par la rangée de derrière, pas par une voie : c'est le même bout de rue.
    if (before && Math.hypot(before.x - lots[0]!.x, before.z - lots[0]!.z) < LOT_W + 0.8) before.next = true;
    out.push(...lots);
    o = end;
  }
  t.rows.set(id, out);
  return out;
}

/** La parcelle (i, j) que prend ce type, ou ses deux parcelles réunies ; rien si elle n'existe pas. */
function plotOf(t: Town, type: BuildingType, i: number, j: number): Lot | undefined {
  if (!Number.isInteger(i) || !Number.isInteger(j) || i < 0 || j < 0 || i === 1 || i >> 1 >= STREETS) return undefined;
  const row = rowOf(t, i >> 1, i & 1 ? -1 : 1);
  const lot = row[j];
  if (!lot || !isWide(type)) return lot;
  if (!lot.next) return undefined;
  const key = `2|${i},${j}`;
  const known = t.spots.get(key);
  if (known) return known as Lot;
  const st = streetOf(t, lot.k), other = row[j + 1]!;
  const m = mod(lot.m + Math.round(mod(other.m - lot.m, st.n) / 2), st.n);
  const [w, d] = sizeOf(type);
  // Sa façade est longue : dans un virage, elle recule de ce qu'il faut.
  const push = Math.max(0, -room(st, lot.k, lot.side, boxAt(st, lot.k, lot.side, m, w, d, STRAIGHT)));
  const wide = Math.max(w, Math.hypot(other.x - lot.x, other.z - lot.z) + LOT_W - 0.1);
  const made: Lot = {
    ...boxAt(st, lot.k, lot.side, m, wide, d, STRAIGHT, push), far: boxAt(st, lot.k, lot.side, m, w, d, STRAIGHT, push).far,
    k: lot.k, side: lot.side, m, luck: STRAIGHT, push, next: false,
  };
  t.spots.set(key, made);
  return made;
}

/** L'emprise de ce type en (i, j), au milieu de sa parcelle, la façade au bord de la rue ; rien si elle n'existe pas. */
function spotOf(t: Town, type: BuildingType, i: number, j: number): Spot | undefined {
  const { w, d } = BUILDINGS[type];
  const key = `${w}x${d}|${i},${j}`;
  const known = t.spots.get(key);
  if (known) return known;
  const lot = plotOf(t, type, i, j);
  if (!lot) return undefined;
  const made = boxAt(streetOf(t, lot.k), lot.k, lot.side, lot.m, w * STEP_M, d * STEP_M, lot.luck, lot.push);
  t.spots.set(key, made);
  return made;
}

/**
 * Ce que prend ce type en (i, j) : sa parcelle ; pour une carrière, les deux, celles qu'elle gêne derrière (elle est un peu
 * plus profonde), et ce qu'elle dispute à une autre carrière, dos à dos. Deux bâtiments sans rien en commun tiennent.
 */
function coverOf(t: Town, type: BuildingType, i: number, j: number): string[] {
  if (!isWide(type)) return [`${i},${j}`];
  const key = `${i},${j}`;
  const known = t.covers.get(key);
  if (known) return known;
  const box = spotOf(t, type, i, j), out = [key, `${i},${j + 1}`];
  if (box) {
    const k = i >> 1, other = i & 1 ? 2 * (k - 1) : 2 * (k + 1) + 1;
    if (other >> 1 < STREETS) {
      rowOf(t, other >> 1, other & 1 ? -1 : 1).forEach((lot, n) => {
        if (Math.hypot(lot.x - box.x, lot.z - box.z) > 14) return;
        if (meet(box, lot, 0.1)) out.push(`${other},${n}`);
        const back = spotOf(t, type, other, n);
        if (back && meet(box, back, 0.1)) out.push([key, `${other},${n}`].sort().join('|'));
      });
    }
  }
  t.covers.set(key, out);
  return out;
}

/** Le milieu de l'emprise d'un bâtiment posé en (i, j), en mètres. undefined si l'emplacement n'existe pas. */
export function townCenter(seed: number, type: BuildingType, i: number, j: number): [number, number] | undefined {
  const s = spotOf(townOf(seed), type, i, j);
  return s && [s.x, s.z];
}

/** La parcelle de ce type en (i, j) : x, z, lacet, largeur le long de la rue, fond, en mètres. */
export function townLot(seed: number, type: BuildingType, i: number, j: number): TownPose['rect'] | undefined {
  const p = plotOf(townOf(seed), type, i, j);
  return p && [round3(p.x), round3(p.z), round4(p.yaw), round3(p.hw * 2), round3(p.hd * 2)];
}

/**
 * Où va un bâtiment, tel que Godot le lit. `rect` : son emprise, un rectangle tourné (x, z, lacet, largeur le long de
 * la façade, fond), en mètres ; `pol` : son modèle (x, z, lacet, puis son rayon, 0 et 1) ; `yard` : la cour d'un atelier,
 * à côté du modèle (x, z, lacet, largeur, fond) ; `box` : la boîte droite qui tient l'emprise (x0, z0, x1, z1).
 */
export interface TownPose {
  rect: [number, number, number, number, number];
  pol: [number, number, number, number, number, number];
  yard?: [number, number, number, number, number];
  box: [number, number, number, number];
}

/**
 * Les ateliers ouverts d'un côté (la scierie : un mur crénelé, l'auvent et la lame devant ; la briqueterie, ses fours) :
 * ce côté se tourne vers la caméra d'accueil plutôt que vers la rue, sinon on ne voit que le mur (Steven, 18 décembre).
 */
const OPEN_TO_VIEW: readonly BuildingType[] = ['sawmill', 'brickworks'];

/**
 * La pose d'un bâtiment posé en (i, j), la façade vers sa rue ; un atelier ouvert, vers la caméra (OPEN_TO_VIEW). Le modèle d'un atelier prend le carré de `core` pas, à un
 * bout de l'emprise que choisit l'emplacement, et le reste est sa cour ; sans `core`, le modèle est au milieu. Ne dépend
 * que de l'emplacement : le fantôme tombe juste. À n'appeler que si l'emplacement existe (townCenter).
 */
export function townPose(seed: number, type: BuildingType, i: number, j: number): TownPose {
  const { x, z, c, s, hw, hd, yaw: turned } = spotOf(townOf(seed), type, i, j)!;
  const { w, core } = BUILDINGS[type];
  const yaw = round4(turned);
  // Le modèle regarde vers +z une fois tourné de `face` : (sin, cos). La caméra d'accueil est du côté (sin, cos) de HOME_YAW.
  const face = OPEN_TO_VIEW.includes(type) && Math.sin(yaw) * Math.sin(HOME_YAW) + Math.cos(yaw) * Math.cos(HOME_YAW) < 0
    ? round4(yaw > 0 ? yaw - Math.PI : yaw + Math.PI) : yaw;
  const W = w * STEP_M, D = hd * 2;
  const ex = Math.abs(c) * hw + Math.abs(s) * hd, ez = Math.abs(s) * hw + Math.abs(c) * hd;
  const pose: TownPose = {
    rect: [round3(x), round3(z), yaw, W, D],
    pol: [round3(x), round3(z), face, round3(Math.hypot(x, z)), 0, 1],
    box: [round3(x - ex), round3(z - ez), round3(x + ex), round3(z + ez)],
  };
  if (core && core < w) {
    const side = hash(`${i},${j}`) % 2 === 0 ? 1 : -1;
    const C = core * STEP_M;
    const mx = x + (c * side * (W - C)) / 2, mz = z - (s * side * (W - C)) / 2;
    pose.pol = [round3(mx), round3(mz), face, round3(Math.hypot(mx, mz)), 0, 1];
    pose.yard = [round3(x - (c * side * C) / 2), round3(z + (s * side * C) / 2), yaw, W - C, D];
  }
  return pose;
}

// --- La place ---------------------------------------------------------------------------------

/** Un bâtiment posé : ce que ces règles lisent d'un Building. */
export interface Placed { type: BuildingType; i: number; j: number }

/** street : pas de parcelle à cet endroit ; outside : au-delà du rempart. */
export type TownError = 'outside' | 'street' | 'taken';

/** `placed` : tout ce qui prend de la place, chantiers et ruines compris. */
export interface TownContext { seed: number; placed: readonly Placed[]; rings: number }

const takenOf = (t: Town, placed: readonly Placed[]) => new Set(placed.flatMap((p) => coverOf(t, p.type, p.i, p.j)));

/** Peut-on poser un bâtiment de ce type en (i, j) ? null si oui, sinon la raison. */
export function townPlaceError(type: BuildingType, i: number, j: number, ctx: TownContext): TownError | null {
  const t = townOf(ctx.seed);
  const lot = plotOf(t, type, i, j);
  if (!lot) return 'street';
  if (lot.far > wallAt(ctx.rings) - WALL) return 'outside';
  const taken = takenOf(t, ctx.placed);
  return coverOf(t, type, i, j).some((c) => taken.has(c)) ? 'taken' : null;
}

/** Un emplacement du plan, et le milieu de sa parcelle. */
export interface Place { i: number; j: number; x: number; z: number }

/**
 * Les emplacements qu'on propose pour ce type : les parcelles libres derrière le rempart. Pour une carrière, les paires
 * libres, sans qu'aucune parcelle soit dans deux paires : chaque emplacement se voit, et se touche, une seule fois.
 * `all` : toutes les paires, même à cheval.
 */
function offered(t: Town, type: BuildingType, ctx: TownContext, all = false): Place[] {
  const wall = wallAt(ctx.rings) - WALL;
  const taken = takenOf(t, ctx.placed);
  const apart = isWide(type) && !all;
  const out: Place[] = [];
  for (let i = 0; i >> 1 < STREETS; i++) {
    const k = i >> 1;
    if (i === 1 || PLAZA + PITCH * k - WOBBLE - (i & 1 ? LOT_D + 1 : 0) > wall) continue;
    const row = rowOf(t, k, i & 1 ? -1 : 1);
    for (let j = 0; j < row.length; j++) {
      const lot = plotOf(t, type, i, j);
      if (!lot || lot.far > wall || coverOf(t, type, i, j).some((c) => taken.has(c))) continue;
      out.push({ i, j, x: lot.x, z: lot.z });
      if (apart) {
        for (const c of coverOf(t, type, i, j)) taken.add(c);
        j++;
      }
    }
  }
  return out;
}

/** Du plus proche de la tour au plus lointain ; à peu près à la même distance, devant (vers la vue d'accueil) d'abord. */
function rank({ x, z }: Place): number {
  const r = Math.hypot(x, z);
  return r - (1.5 * (x * Math.cos(HOME_ANGLE) + z * Math.sin(HOME_ANGLE))) / r;
}

/** Les emplacements libres pour ce type, du plus proche de la tour au plus lointain. */
export function townFree(type: BuildingType, ctx: TownContext): Place[] {
  return offered(townOf(ctx.seed), type, ctx).sort((a, b) => rank(a) - rank(b) || a.i - b.i || a.j - b.j);
}

/** L'emplacement libre le plus proche de la tour pour ce type, devant d'abord. */
export function townNearestFree(type: BuildingType, ctx: TownContext): { i: number; j: number } | null {
  const first = townFree(type, ctx)[0];
  return first ? { i: first.i, j: first.j } : null;
}

/** L'emplacement libre le plus proche du point (x, z), à `within` mètres au plus. */
export function townFreeNear(
  type: BuildingType, x: number, z: number, ctx: TownContext, within = Infinity,
): { i: number; j: number } | null {
  let best: { i: number; j: number } | null = null;
  let score = within;
  for (const p of offered(townOf(ctx.seed), type, ctx, true)) {
    const far = Math.hypot(p.x - x, p.z - z);
    if (far < score) [best, score] = [{ i: p.i, j: p.j }, far];
  }
  return best;
}

/** Jusqu'où le doigt peut tomber à côté d'une parcelle, en mètres. */
const REACH = 2.2;

/**
 * La parcelle que désigne un point du sol (le doigt), pour ce type, et pourquoi il ne peut pas y aller (null s'il le
 * peut) : celle qu'on touche, ou la plus proche à REACH mètres, une libre d'abord. 'tower' : la place ; une avenue, le
 * dehors : pas d'emplacement, (-1, -1).
 */
export function townPick(
  type: BuildingType, x: number, z: number, ctx: TownContext,
): { i: number; j: number; err: TownError | 'tower' | null } {
  const t = townOf(ctx.seed);
  const r = Math.hypot(x, z);
  if (r < PLAZA - 1) return { i: -1, j: -1, err: 'tower' };
  const under = (placed: readonly Placed[]) => {
    let best: Place | undefined;
    let score = REACH;
    for (const p of offered(t, type, { ...ctx, placed })) {
      if (Math.abs(p.x - x) > 9 || Math.abs(p.z - z) > 9) continue;
      const b = plotOf(t, type, p.i, p.j)!;
      const dx = x - b.x, dz = z - b.z;
      const far = Math.hypot(Math.max(Math.abs(dx * b.c - dz * b.s) - b.hw, 0), Math.max(Math.abs(dx * b.s + dz * b.c) - b.hd, 0));
      if (far < score) [best, score] = [p, far];
    }
    return best && { i: best.i, j: best.j };
  };
  const free = under(ctx.placed);
  if (free) return { ...free, err: null };
  if (r < PLAZA) return { i: -1, j: -1, err: 'tower' };
  if (r > wallAt(ctx.rings) - WALL) return { i: -1, j: -1, err: 'outside' };
  const there = under([]);
  return there ? { ...there, err: 'taken' } : { i: -1, j: -1, err: 'street' };
}

/**
 * Combien de fois le rempart a reculé, plus un : la tour le pousse (RAMPART_FLOORS, `floors` : son record), et aucun
 * bâtiment ne reste dehors (une cité rangée depuis un ancien plan peut en demander plus que sa tour).
 */
export function townRings(seed: number, floors: number, buildings: readonly Placed[]): number {
  let rings = 1 + RAMPART_FLOORS.filter((f) => floors >= f).length;
  const t = townOf(seed);
  for (const b of buildings) {
    const far = plotOf(t, b.type, b.i, b.j)?.far ?? 0;
    while (rings < MAX_RINGS && far > wallAt(rings) - WALL) rings++;
  }
  return rings;
}

/** Le socle de départ : au bord de la place, de part et d'autre de l'avenue de devant, selon la graine. */
export function townStart(seed: number): { type: BuildingType; i: number; j: number }[] {
  const placed: Placed[] = [];
  const r = rng(hash(`${seed}:socle`));
  const near: [BuildingType, number][] = [['house', 0.36], ['house', -0.36], ['sawmill', 0.85], ['brickworks', -0.85]];
  for (const [type, a] of near) {
    const at = HOME_ANGLE + a + (r() - 0.5) * 0.2, d = 12.4;
    const spot = townFreeNear(type, d * Math.cos(at), d * Math.sin(at), { seed, placed, rings: 1 });
    if (spot) placed.push({ type, ...spot });
  }
  return placed;
}

/**
 * Range des bâtiments venus d'un autre plan : chacun va sur l'emplacement libre le plus proche du point où il était
 * (`at`, en mètres), les plus grands d'abord (leurs emplacements sont plus rares), puis du plus ancien au plus récent.
 * Le rempart reste où la tour l'a mis tant que tout y tient. Renvoie l'emplacement de chacun, par identifiant.
 */
export function townFrom(
  seed: number, floors: number, buildings: readonly { id: number; type: BuildingType; at: [number, number] }[],
): Map<number, { i: number; j: number }> {
  const size = (t: BuildingType) => BUILDINGS[t].w * BUILDINGS[t].d;
  const order = [...buildings].sort((a, b) => size(b.type) - size(a.type) || a.id - b.id);
  for (let rings = townRings(seed, floors, []); ; rings++) {
    const placed: Placed[] = [];
    const out = new Map<number, { i: number; j: number }>();
    for (const b of order) {
      const spot = townFreeNear(b.type, b.at[0], b.at[1], { seed, placed, rings });
      if (!spot) break;
      placed.push({ type: b.type, ...spot });
      out.set(b.id, spot);
    }
    if (out.size === order.length || rings >= MAX_RINGS) return out;
  }
}

/**
 * Où était un bâtiment posé au mètre près, le 17 décembre au matin (plan 'streets', jamais publié) : j disait le pas le
 * long de la rue. Ne sert qu'à ranger ces sauvegardes (oldPlans.ts).
 */
export function townStepCenter(seed: number, type: BuildingType, i: number, j: number): [number, number] {
  const t = townOf(seed), k = Math.min(i >> 1, STREETS - 1), side = i & 1 ? -1 : 1, st = streetOf(t, k);
  const { x, z } = boxAt(st, k, side, mod(j, st.n), ...sizeOf(type), hash(`${seed}:${k}:${side}:${Math.floor(j / 20)}`));
  return [x, z];
}

// --- Ce qui se dessine ------------------------------------------------------------------------

/** Ce qu'on laisse entre le trait et le bord de la parcelle, en mètres : deux voisines gardent chacune le leur. */
const INSET = 0.14;

/** Les parcelles où ce type peut aller, pour l'écran de pose : le tour de chacune, en traits droits (ax, az, bx, bz), en mètres. */
export function townOutline(type: BuildingType, ctx: TownContext): [number, number, number, number][] {
  const t = townOf(ctx.seed);
  return offered(t, type, ctx).flatMap((p) => {
    const b = plotOf(t, type, p.i, p.j)!;
    const at = (u: number, v: number) => [round3(b.x + b.c * u + b.s * v), round3(b.z - b.s * u + b.c * v)] as const;
    const w = b.hw - INSET, d = b.hd - INSET;
    const ring = [at(-w, -d), at(w, -d), at(w, d), at(-w, d)];
    return ring.map((a, n): [number, number, number, number] => [...a, ...ring[(n + 1) % 4]!]);
  });
}

/** Ce que Godot dessine du plan : les rues, le rempart, et le décor qui dépend des bâtiments. */
export interface TownPlan {
  /** aucune case n'est réservée : le décor suit les bâtiments, pas un quadrillage */
  cells: [number, number][];
  /** bouts de rue à tracer, en mètres : ax, az, bx, bz, demi-largeur, classe (2 avenue, 1 rue ou ruelle) */
  edges: [number, number, number, number, number, 1 | 2][];
  /** angles des avenues à leur porte, dans le rempart */
  exits: number[];
  /** rayon du rempart, en mètres */
  wall: number;
  /** murs mitoyens : plus aucun, les maisons ne se touchent plus au cordeau */
  walls: [number, number, number, number][];
  /** champs sur le sol libre au bord du rempart : x, z, lacet, numéro du champ, largeur */
  fields: [number, number, number, number, number][];
}

/** Le réseau des rues derrière un rempart : des points, les bouts de rue entre eux, et le chemin de chacun à la place. */
interface Net {
  x: number[];
  z: number[];
  links: { a: number; b: number; half: number; cls: 1 | 2 }[];
  /** par où l'on rentre à la place : le point suivant et le bout qui y mène, ou rien */
  home: ({ node: number; link: number } | null)[];
  /** les points de chaque rue, un tous les NODE pas, et le bout de rue qui part de chacun */
  rings: { nodes: number[]; links: number[] }[];
  lanes: { ends: [number, number]; links: number[]; x: number; z: number }[];
}

const nets = new Map<string, Net>();

function netOf(seed: number, rings: number): Net {
  const id = `${seed}|${rings}`;
  const known = nets.get(id);
  if (known) return known;
  const t = townOf(seed);
  const wall = wallAt(rings);
  const net: Net = { x: [], z: [], links: [], home: [], rings: [], lanes: [] };
  const cost: number[] = [];
  const node = (x: number, z: number) => {
    net.z.push(z);
    return net.x.push(x) - 1;
  };
  const link = (a: number, b: number, half: number, cls: 1 | 2, weight: number) => {
    cost.push(weight * Math.hypot(net.x[a]! - net.x[b]!, net.z[a]! - net.z[b]!));
    return net.links.push({ a, b, half, cls }) - 1;
  };
  const count = Math.min(STREETS, Math.floor((wall + WOBBLE - STREET_WALL - PLAZA) / PITCH) + 1);
  // Les rues : contre le rempart, elles le longent.
  for (let k = 0; k < count; k++) {
    const st = streetOf(t, k);
    const nodes: number[] = [];
    for (let m = 0; m < st.n; m += NODE) {
      const pull = Math.min(1, (wall - STREET_WALL) / st.r[m]!);
      nodes.push(node(st.x[m]! * pull, st.z[m]! * pull));
    }
    net.rings.push({ nodes, links: [] });
  }
  // Les avenues : elles passent par un point de chaque rue, qu'on met juste à la croisée.
  const starts = [...net.rings[0]!.nodes];
  for (let n = 0; n < AVENUES; n++) {
    const on = (r: number): [number, number] => {
      const a = avenueAngle(t, n, Math.min(r, wall));
      return [r * Math.cos(a), r * Math.sin(a)];
    };
    const crossings = net.rings.slice(1).map(({ nodes }, at) => {
      const st = streetOf(t, at + 1);
      let r = PLAZA + PITCH * (at + 1);
      for (let pass = 0; pass < 4; pass++) r = Math.min(wall - STREET_WALL, radiusAt(st, avenueAngle(t, n, r)));
      const a = avenueAngle(t, n, r);
      const cross = nodes[mod(Math.round((a / TAU) * nodes.length), nodes.length)]!;
      [net.x[cross], net.z[cross]] = on(r);
      return { r, cross };
    });
    let prev = -1;
    const step = (next: number) => {
      if (prev >= 0) link(prev, next, AVENUE, 2, 0.7);
      else starts.push(next);
      prev = next;
    };
    // Une avenue dépasse un peu sa porte : la piste du désert la prolonge, tout droit.
    for (let r = PLAZA - 0.2; r < wall + 2.4; r += 1.9) {
      if (!crossings.some((c) => Math.abs(c.r - r) < 0.95)) step(node(...on(r)));
      for (const c of crossings) if (c.r > r - 0.95 && c.r <= r + 0.95) step(c.cross);
    }
  }
  net.rings.forEach(({ nodes, links }, k) => {
    if (k > 0) nodes.forEach((m, n) => links.push(link(m, nodes[(n + 1) % nodes.length]!, STREET, 1, 1)));
  });
  for (let k = 0; k + 1 < count; k++) {
    for (const l of lanesOf(t, k)) {
      const ends: [number, number] = [net.rings[k]!.nodes[l.from / NODE]!, net.rings[k + 1]!.nodes[l.to / NODE]!];
      const links: number[] = [];
      const steps = 5;
      let prev = ends[0];
      for (let s = 1; s <= steps; s++) {
        const u = s / steps;
        const next = s === steps ? ends[1]
          : node(net.x[ends[0]]! + (net.x[ends[1]]! - net.x[ends[0]]!) * u, net.z[ends[0]]! + (net.z[ends[1]]! - net.z[ends[0]]!) * u);
        links.push(link(prev, next, LANE, 1, 1.15));
        prev = next;
      }
      net.lanes.push({ ends, links, x: (l.ax + l.bx) / 2, z: (l.az + l.bz) / 2 });
    }
  }
  // Le plus court chemin de chaque point à la place.
  const around: { node: number; link: number }[][] = net.x.map(() => []);
  net.links.forEach((l, n) => {
    around[l.a]!.push({ node: l.b, link: n });
    around[l.b]!.push({ node: l.a, link: n });
  });
  net.home = net.x.map(() => null);
  const far = net.x.map(() => Infinity);
  for (const s of starts) far[s] = 0;
  const todo = new Set(starts);
  while (todo.size) {
    let n = -1;
    for (const m of todo) if (n < 0 || far[m]! < far[n]!) n = m;
    todo.delete(n);
    for (const o of around[n]!) {
      const there = far[n]! + cost[o.link]!;
      if (there >= far[o.node]! - 1e-9) continue;
      far[o.node] = there;
      net.home[o.node] = { node: n, link: o.link };
      todo.add(o.node);
    }
  }
  if (nets.size > 6) nets.clear();
  nets.set(id, net);
  return net;
}

/** Un bout de rue qui manque entre deux bouts tracés se trace aussi, jusqu'à cette longueur : pas d'impasse à trois pas d'une autre. */
const HOLE = 8;
/** Une ruelle se trace quand elle a ce nombre de bâtiments autour d'elle, à LANE_NEAR mètres de son milieu. */
const LANE_HOMES = 2;
const LANE_NEAR = 5;

/**
 * Le plan tel qu'il se voit aujourd'hui : les avenues toujours, jusqu'à leur porte ; une rue, devant les bâtiments qui la
 * bordent et pas plus loin, avec le chemin qui la relie à la place. Jamais hors du rempart.
 */
export function townPlan(seed: number, buildings: readonly Placed[], rings: number): TownPlan {
  const t = townOf(seed);
  const net = netOf(seed, rings);
  const wall = wallAt(rings);
  const on = new Set<number>();
  for (const b of buildings) {
    const at = plotOf(t, b.type, b.i, b.j);
    const ring = at && net.rings[at.k];
    if (!ring || at.k === 0) continue;
    const n = ring.nodes.length;
    // Toute la parcelle donne sur la rue.
    const half = at.hw / SLIDE;
    for (let m = Math.floor((at.m - half) / NODE); m < Math.ceil((at.m + half) / NODE); m++) on.add(ring.links[mod(m, n)]!);
    for (let step = net.home[ring.nodes[mod(Math.round(at.m / NODE), n)]!]; step; step = net.home[step.node]) on.add(step.link);
  }
  for (const { links } of net.rings) {
    const first = links.findIndex((l) => on.has(l));
    if (first < 0) continue;
    let hole: number[] = [];
    for (let s = 1; s <= links.length; s++) {
      const l = links[(first + s) % links.length]!;
      if (!on.has(l)) {
        hole.push(l);
        continue;
      }
      if (hole.length * NODE * SLIDE <= HOLE) for (const h of hole) on.add(h);
      hole = [];
    }
  }
  const used = new Set(net.rings[0]!.nodes);
  for (const l of on) used.add(net.links[l]!.a).add(net.links[l]!.b);
  const centers = buildings.flatMap((b) => spotOf(t, b.type, b.i, b.j) ?? []);
  for (const l of net.lanes) {
    if (!used.has(l.ends[0]) || !used.has(l.ends[1])) continue;
    if (centers.filter((c) => Math.hypot(c.x - l.x, c.z - l.z) < LANE_NEAR).length >= LANE_HOMES) for (const n of l.links) on.add(n);
  }
  const edges: TownPlan['edges'] = [];
  net.links.forEach(({ a, b, half, cls }, n) => {
    if (cls === 2 || on.has(n)) edges.push([round3(net.x[a]!), round3(net.z[a]!), round3(net.x[b]!), round3(net.z[b]!), half, cls]);
  });
  return {
    cells: [], edges, exits: Array.from({ length: AVENUES }, (_, n) => avenueAngle(t, n, wall)), wall: round3(wall), walls: [],
    fields: fieldsOf(t, centers, edges, wall),
  };
}

/** Le côté d'un carré de culture, en mètres, et un champ : des carrés côte à côte, sur deux rangs. */
const FIELD = 2.4;
const FIELD_WIDE = 3;
const FIELD_DEEP = 2;
/** Un champ dont le numéro est un multiple de ça est une palmeraie (TownGround._plan_fields) : un carré sur deux suffit. */
const GROVE = 7;

/** Les champs, au bord du rempart : sur le sol libre, à l'écart des bâtiments et des rues, chacun tourné vers la tour. */
function fieldsOf(t: Town, buildings: readonly Box[], edges: TownPlan['edges'], wall: number): TownPlan['fields'] {
  const fields: TownPlan['fields'] = [];
  const mid = wall - WALL - 0.4 - (FIELD * FIELD_DEEP) / 2;
  const near = mid - FIELD * FIELD_DEEP;
  const homes = buildings.filter((b) => Math.hypot(b.x, b.z) + Math.hypot(b.hw, b.hd) > near - 1.5);
  const roads = edges.filter((e) => Math.max(Math.hypot(e[0], e[1]), Math.hypot(e[2], e[3])) > near - 1)
    .map((e) => strip(e[0], e[1], e[2], e[3], e[4] + 0.5));
  const count = Math.floor((TAU * mid) / (FIELD * FIELD_WIDE + 2.2));
  for (let n = 0; n < count; n++) {
    const luck = hash(`${t.seed}:champs:${Math.round(wall)}:${n}`);
    // Un sur cinq reste en herbe : le bord de la cité n'est pas une couronne.
    if (luck % 5 === 0) continue;
    const a = (TAU * (n + (((luck >> 4) % 100) / 100 - 0.5) * 0.3)) / count;
    const deep = mid - (((luck >> 11) % 100) / 100) * 1.8;
    const yaw = turn(Math.PI / 2 - a + (((luck >> 18) % 100) / 100 - 0.5) * 0.3);
    const c = Math.cos(yaw), s = Math.sin(yaw);
    for (let u = 0; u < FIELD_WIDE; u++) {
      for (let v = 0; v < FIELD_DEEP; v++) {
        if ((luck % 1000) % GROVE === 0 && (u + v) % 2) continue;
        const along = (u - (FIELD_WIDE - 1) / 2) * FIELD, out = (v - (FIELD_DEEP - 1) / 2) * FIELD;
        const x = deep * Math.cos(a) + c * along + s * out, z = deep * Math.sin(a) - s * along + c * out;
        const reach = Math.hypot(x, z);
        if (reach + FIELD * 0.71 > wall - WALL + 0.3 || reach < FRONT + 5) continue;
        const hit = (b: Box, gap: number) => touch(x, z, c, s, FIELD / 2, FIELD / 2, b, gap);
        if (homes.some((b) => hit(b, 1.2)) || roads.some((b) => hit(b, 0))) continue;
        // Les carrés d'un même champ portent la même culture.
        fields.push([round3(x), round3(z), round4(yaw), luck % 1000, FIELD]);
      }
    }
  }
  return fields;
}
