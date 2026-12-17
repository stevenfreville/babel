// Copie figée de app/src/rules/quarters.ts, la ville en quartiers libres, en jeu du 16 au 17 décembre. Remplacée par les
// rues rondes (app/src/rules/streets.ts). Elle sert de repère aux simulations, rien d'autre.

import { BUILDINGS, BuildingType, RAMPART_FLOORS } from '../../../../app/src/rules/defs';
import { HOME_YAW } from '../../../../app/src/rules/creek';
import { hash, rng } from '../../../../app/src/rules/rng';

const TAU = Math.PI * 2;
/** L'angle (x, z) d'où regarde la vue d'accueil : une avenue descend vers elle. */
export const HOME_ANGLE = Math.PI / 2 - HOME_YAW;
/** Le pas de la pose, en mètres. Les emprises (BUILDINGS, w et d) se comptent en pas. */
export const STEP_M = 0.6;
/** Plus près de la tour, c'est la place. */
const PLAZA = 9.5;
/** Le premier mur possible : la rue qui fait le tour de la place reste libre. */
const FRONT = 10.2;
/** Du mur d'un bâtiment au milieu de la rue, entre deux quartiers. */
const STREET = 0.6;
/** Du mur d'un bâtiment au milieu d'une avenue. */
const AVENUE = 1.25;
/** Du mur d'un bâtiment au milieu du rempart. */
const WALL = 1.7;
/** Trois avenues, de la place aux portes du rempart : la première descend vers la vue d'accueil. */
const AVENUES = 3;
/** Le premier rempart, et ce dont il recule à chaque étage de RAMPART_FLOORS, en mètres. */
const WALL_0 = 26;
const WALL_STEP = 6.8;
/** Le plan s'arrête là : un rempart à 99 m, plus loin que ce qu'une cité atteint en des années. */
export const MAX_RINGS = RAMPART_FLOORS.length + 1;
/** Une couronne de quartiers : sa profondeur, et la surface d'un quartier (m²). */
const CROWN = 12;
const AREA = 165;
/** Le pas (0, 0) d'un quartier est au milieu de SPAN pas. */
const SPAN = 48;
const HALF = SPAN / 2;
/** Demi-largeur dessinée, en mètres : avenue (2), rue (1). */
const HALF_WIDTH: Record<1 | 2, number> = { 2: 0.78, 1: 0.4 };

const round3 = (v: number) => Math.round(v * 1000) / 1000;
const round4 = (v: number) => Math.round(v * 10000) / 10000;

/** Le rayon du rempart, en mètres, quand il a reculé `rings - 1` fois. */
export function wallAt(rings: number): number {
  return WALL_0 + WALL_STEP * (rings - 1);
}

// --- Les quartiers ---------------------------------------------------------------------------

/** Un côté d'un quartier : le milieu entre lui et son voisin `to` (n·p = c, vers le voisin), et ses deux bouts. */
interface Side { to: number; nx: number; nz: number; c: number; ax: number; az: number; bx: number; bz: number }

interface Quarter {
  x: number;
  z: number;
  /** son orientation : l'angle (x, z) de son axe u */
  turn: number;
  sides: Side[];
  /** pour chaque coin de pas, son rayon, ou -1 là où l'on ne bâtit pas (rue, avenue, place, voisin) */
  corners?: Float64Array;
}

interface Town {
  seed: number;
  /** les points des quartiers, couronne par couronne */
  points: { x: number; z: number; turn: number; crown: number }[];
  crowns: number;
  quarters: (Quarter | undefined)[];
  /** la phase de chaque avenue */
  waves: number[];
}

let lastTown: Town | undefined;

function townOf(seed: number): Town {
  if (lastTown?.seed === seed) return lastTown;
  const r = rng(Math.imul(seed, 104729) + 41);
  lastTown = { seed, points: [], crowns: 0, quarters: [], waves: Array.from({ length: AVENUES }, () => r() * TAU) };
  return lastTown;
}

/** Les points des `n` premières couronnes : chacune a sa part du hasard, une couronne de plus ne change pas les autres. */
function growTo(t: Town, n: number): void {
  for (; t.crowns < n; t.crowns++) {
    const c = t.crowns;
    const r = rng(hash(`${t.seed}:quartiers:${c}`));
    const r0 = PLAZA + CROWN * c, r1 = r0 + CROWN;
    const count = Math.max(6, Math.round((Math.PI * (r1 * r1 - r0 * r0)) / AREA));
    const phase = r() * TAU;
    for (let k = 0; k < count; k++) {
      const a = phase + (TAU * (k + (r() - 0.5) * 0.62)) / count;
      const d = (r0 + r1) / 2 + (r() - 0.5) * CROWN * 0.62;
      t.points.push({ x: d * Math.cos(a), z: d * Math.sin(a), turn: a + (r() - 0.5) * 0.9, crown: c });
    }
  }
}

/** Les couronnes à connaître pour tout ce qui est derrière ce rempart. */
const crownsFor = (wall: number) => Math.ceil((wall - PLAZA) / CROWN) + 1;

/** Un coin du contour d'un quartier ; `to` : le voisin, de l'autre côté du bord qui part de ce coin. */
interface Corner { x: number; z: number; to: number }

/** Le quartier q, avec ses côtés : il faut connaître les deux couronnes suivantes. */
function quarterOf(t: Town, q: number): Quarter | undefined {
  const known = t.quarters[q];
  if (known) return known;
  const p = t.points[q];
  if (!p) return undefined;
  growTo(t, p.crown + 3);
  // Sa part du sol : un grand carré, coupé à mi-chemin de chaque voisin.
  let shape: Corner[] = [[-40, -40], [40, -40], [40, 40], [-40, 40]].map(([x, z]) => ({ x: p.x + x!, z: p.z + z!, to: -1 }));
  t.points.forEach((o, n) => {
    if (n === q || Math.hypot(o.x - p.x, o.z - p.z) > 4 * CROWN) return;
    const nx = o.x - p.x, nz = o.z - p.z;
    const c = (o.x * o.x + o.z * o.z - p.x * p.x - p.z * p.z) / 2;
    const out: Corner[] = [];
    shape.forEach((a, k) => {
      const b = shape[(k + 1) % shape.length]!;
      const da = nx * a.x + nz * a.z - c, db = nx * b.x + nz * b.z - c;
      const cut = (to: number): Corner => {
        const u = da / (da - db);
        return { x: a.x + (b.x - a.x) * u, z: a.z + (b.z - a.z) * u, to };
      };
      if (da <= 0) out.push(a);
      if (da <= 0 && db > 0) out.push(cut(n));
      if (da > 0 && db <= 0) out.push(cut(a.to));
    });
    shape = out;
  });
  const sides = shape.map((a, k): Side => {
    const b = shape[(k + 1) % shape.length]!;
    const o = t.points[a.to] ?? { x: p.x + 1, z: p.z };
    const len = Math.hypot(o.x - p.x, o.z - p.z) || 1;
    const nx = (o.x - p.x) / len, nz = (o.z - p.z) / len;
    return { to: a.to, nx, nz, c: nx * a.x + nz * a.z, ax: a.x, az: a.z, bx: b.x, bz: b.z };
  });
  const made: Quarter = { x: p.x, z: p.z, turn: p.turn, sides };
  t.quarters[q] = made;
  return made;
}

/** L'angle d'une avenue au rayon r : elle ondule un peu. */
function avenueAngle(t: Town, n: number, r: number): number {
  return HOME_ANGLE + (TAU * n) / AVENUES + (0.9 * Math.sin(r * 0.17 + t.waves[n]!)) / r;
}

/** Un point du quartier, en pas depuis son milieu. */
function pointAt(q: Quarter, u: number, v: number): [number, number] {
  const c = Math.cos(q.turn) * STEP_M, s = Math.sin(q.turn) * STEP_M;
  return [q.x + u * c - v * s, q.z + u * s + v * c];
}

/** Les coins de pas où l'on peut bâtir : leur rayon, ou -1. */
function cornersOf(t: Town, n: number): Float64Array | undefined {
  const q = quarterOf(t, n);
  if (!q) return undefined;
  if (q.corners) return q.corners;
  const out = new Float64Array((SPAN + 1) * (SPAN + 1)).fill(-1);
  for (let v = 0; v <= SPAN; v++) {
    for (let u = 0; u <= SPAN; u++) {
      const [x, z] = pointAt(q, u - HALF, v - HALF);
      if (q.sides.some((s) => s.c - (s.nx * x + s.nz * z) < STREET)) continue;
      const r = Math.hypot(x, z);
      if (r < FRONT) continue;
      const a = Math.atan2(z, x);
      let free = true;
      for (let w = 0; w < AVENUES && free; w++) {
        const off = a - avenueAngle(t, w, r);
        free = Math.abs(Math.atan2(Math.sin(off), Math.cos(off))) * r >= AVENUE;
      }
      if (free) out[v * (SPAN + 1) + u] = r;
    }
  }
  q.corners = out;
  return out;
}

// --- Un emplacement -----------------------------------------------------------------------------

/** Ce que disent (i, j) : le quartier, le premier pas de l'emprise, et le sens. */
interface Spot { q: number; u: number; v: number; turned: boolean }

const encode = (q: number, u: number, v: number, turned: boolean) => ({ i: (q * SPAN + u) * 2 + (turned ? 1 : 0), j: v });

function decode(i: number, j: number): Spot | undefined {
  if (!Number.isInteger(i) || !Number.isInteger(j) || i < 0 || j < 0 || j >= SPAN) return undefined;
  const n = i >> 1;
  return { q: Math.floor(n / SPAN), u: n % SPAN, v: j, turned: (i & 1) === 1 };
}

/** L'emprise dans son quartier, en pas : le long de l'axe u, puis en travers. */
function spanOf(type: BuildingType, turned: boolean): [number, number] {
  const { w, d } = BUILDINGS[type];
  return turned ? [d, w] : [w, d];
}

/** Le numéro d'un pas de sol, unique dans toute la ville. */
const cellId = (q: number, u: number, v: number) => (q * SPAN + v) * SPAN + u;

/** Les pas que couvre un bâtiment de ce type posé en (i, j) : leurs numéros, pour savoir ce qui est pris. */
export function townFootprint(type: BuildingType, i: number, j: number): number[] {
  const s = decode(i, j);
  if (!s) return [];
  const [w, d] = spanOf(type, s.turned);
  const out: number[] = [];
  for (let dv = 0; dv < d; dv++) for (let du = 0; du < w; du++) out.push(cellId(s.q, s.u + du, s.v + dv));
  return out;
}

/** Le milieu de l'emprise d'un bâtiment posé en (i, j), en mètres. undefined si l'emplacement n'existe pas. */
export function townCenter(seed: number, type: BuildingType, i: number, j: number): [number, number] | undefined {
  const s = decode(i, j);
  if (!s) return undefined;
  const t = townOf(seed);
  while (!t.points[s.q] && t.crowns <= crownsFor(wallAt(MAX_RINGS))) growTo(t, t.crowns + 1);
  const q = quarterOf(t, s.q);
  if (!q) return undefined;
  const [w, d] = spanOf(type, s.turned);
  return pointAt(q, s.u - HALF + w / 2, s.v - HALF + d / 2);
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
 * La pose d'un bâtiment posé en (i, j). La façade regarde d'un côté ou de l'autre, plutôt vers la vue d'accueil. Le
 * modèle d'un atelier prend le carré de `core` pas, à un bout de l'emprise que choisit l'emplacement, et le reste est
 * sa cour ; sans `core`, le modèle est au milieu. Ne dépend que de l'emplacement : le fantôme tombe juste.
 * À n'appeler que si l'emplacement existe (townCenter).
 */
export function townPose(seed: number, type: BuildingType, i: number, j: number): TownPose {
  const s = decode(i, j)!;
  const [x, z] = townCenter(seed, type, i, j)!;
  const q = quarterOf(townOf(seed), s.q)!;
  const { w, d, core } = BUILDINGS[type];
  const luck = hash(`${i},${j}`);
  // La façade est en travers de la largeur : vers +v ou -v, ou le long de u quand il est tourné.
  const face = q.turn + (s.turned ? 0 : Math.PI / 2);
  const toHome = Math.cos(face - HOME_ANGLE);
  const ahead = Math.abs(toHome) > 0.45 ? toHome > 0 : luck % 2 === 0;
  const turn = Math.PI / 2 - face + (ahead ? 0 : Math.PI);
  const yaw = round4(Math.atan2(Math.sin(turn), Math.cos(turn)));
  const W = w * STEP_M, D = d * STEP_M;
  // Le long de la façade : l'axe x du modèle.
  const sx = Math.cos(yaw), sz = -Math.sin(yaw);
  const ex = (Math.abs(sx) * W + Math.abs(sz) * D) / 2, ez = (Math.abs(sz) * W + Math.abs(sx) * D) / 2;
  const pose: TownPose = {
    rect: [round3(x), round3(z), yaw, W, D],
    pol: [round3(x), round3(z), yaw, round3(Math.hypot(x, z)), 0, 1],
    box: [round3(x - ex), round3(z - ez), round3(x + ex), round3(z + ez)],
  };
  if (core && core < w) {
    const side = (luck >> 3) % 2 === 0 ? 1 : -1;
    const C = core * STEP_M;
    const mx = x + (sx * side * (W - C)) / 2, mz = z + (sz * side * (W - C)) / 2;
    pose.pol = [round3(mx), round3(mz), yaw, round3(Math.hypot(mx, mz)), 0, 1];
    pose.yard = [round3(x - (sx * side * C) / 2), round3(z - (sz * side * C) / 2), yaw, W - C, D];
  }
  return pose;
}

// --- La place ---------------------------------------------------------------------------------

/** Un bâtiment posé : ce que ces règles lisent d'un Building. */
export interface Placed { type: BuildingType; i: number; j: number }

/** Les pas pris par les bâtiments, chantiers et ruines compris. */
export function townOccupied(buildings: readonly Placed[]): Set<number> {
  const occ = new Set<number>();
  for (const b of buildings) for (const s of townFootprint(b.type, b.i, b.j)) occ.add(s);
  return occ;
}

/** street : sur une rue, une avenue, ou à cheval sur deux quartiers ; outside : au-delà du rempart. */
export type TownError = 'outside' | 'street' | 'taken';

export interface TownContext { seed: number; occ: ReadonlySet<number>; rings: number }

/** Le plus grand rayon de l'emprise, ou 'street' quand elle ne tient pas dans son quartier. */
function reachOf(t: Town, type: BuildingType, s: Spot): number | 'street' {
  const c = cornersOf(t, s.q);
  const [w, d] = spanOf(type, s.turned);
  if (!c || s.u + w > SPAN || s.v + d > SPAN) return 'street';
  let far = 0;
  for (let dv = 0; dv <= d; dv++) {
    for (let du = 0; du <= w; du++) {
      const r = c[(s.v + dv) * (SPAN + 1) + s.u + du]!;
      if (r < 0) return 'street';
      far = Math.max(far, r);
    }
  }
  return far;
}

/** Rien de posé sur ces pas. */
function isFree(type: BuildingType, at: { i: number; j: number }, occ: ReadonlySet<number>): boolean {
  if (!occ.size) return true;
  const s = decode(at.i, at.j)!;
  const { w, d } = BUILDINGS[type];
  const a = s.turned ? d : w, b = s.turned ? w : d;
  for (let dv = 0; dv < b; dv++) for (let du = 0; du < a; du++) if (occ.has(cellId(s.q, s.u + du, s.v + dv))) return false;
  return true;
}

/** Combien de ses quatre côtés touchent un voisin ou le bord de son quartier : un bâtiment aime s'appuyer. */
function leans(t: Town, type: BuildingType, at: { i: number; j: number }, occ: ReadonlySet<number>): number {
  const s = decode(at.i, at.j)!;
  const c = cornersOf(t, s.q)!;
  const [a, b] = spanOf(type, s.turned);
  const blocked = (u: number, v: number) => u < 0 || v < 0 || u >= SPAN || v >= SPAN || occ.has(cellId(s.q, u, v))
    || c[v * (SPAN + 1) + u]! < 0 || c[(v + 1) * (SPAN + 1) + u + 1]! < 0;
  let n = 0;
  for (const u of [s.u - 1, s.u + a]) if (Array.from({ length: b }, (_, k) => k).some((k) => blocked(u, s.v + k))) n++;
  for (const v of [s.v - 1, s.v + b]) if (Array.from({ length: a }, (_, k) => k).some((k) => blocked(s.u + k, v))) n++;
  return n;
}

/** Peut-on poser un bâtiment de ce type en (i, j) ? null si oui, sinon la raison. */
export function townPlaceError(type: BuildingType, i: number, j: number, ctx: TownContext): TownError | null {
  const s = decode(i, j);
  if (!s || !townCenter(ctx.seed, type, i, j)) return 'outside';
  const far = reachOf(townOf(ctx.seed), type, s);
  if (far === 'street') return 'street';
  if (far > wallAt(ctx.rings) - WALL) return 'outside';
  return isFree(type, { i, j }, ctx.occ) ? null : 'taken';
}

/** Un emplacement du plan, et le milieu de son emprise. */
export interface Place { i: number; j: number; x: number; z: number }

/** Les emplacements du plan pour une emprise : tous, et ceux de chaque quartier, avec le cercle qui les tient. */
interface Places { all: Place[]; quarters: { x: number; z: number; r: number; list: Place[] }[] }

const placeLists = new Map<string, Places>();
let placeSeed: number | undefined;

/**
 * Tous les emplacements que le plan permet à ce type, pris ou non, du plus proche de la tour au plus lointain ; à peu
 * près à la même distance, devant (vers la vue d'accueil) d'abord.
 */
function placesOf(seed: number, type: BuildingType, rings: number): Places {
  if (placeSeed !== seed) {
    placeLists.clear();
    placeSeed = seed;
  }
  const { w, d } = BUILDINGS[type];
  const key = `${w}x${d}|${rings}`;
  const known = placeLists.get(key);
  if (known) return known;
  const t = townOf(seed);
  const wall = wallAt(rings) - WALL;
  growTo(t, crownsFor(wallAt(rings)));
  const all: (Place & { rank: number })[] = [];
  t.points.forEach((p, q) => {
    if (Math.hypot(p.x, p.z) > wall + CROWN) return;
    for (const turned of w === d ? [false] : [false, true]) {
      const [a, b] = turned ? [d, w] : [w, d];
      for (let v = 0; v + b <= SPAN; v++) {
        for (let u = 0; u + a <= SPAN; u++) {
          const far = reachOf(t, type, { q, u, v, turned });
          if (far === 'street' || far > wall) continue;
          const [x, z] = pointAt(quarterOf(t, q)!, u - HALF + a / 2, v - HALF + b / 2);
          const front = (x * Math.cos(HOME_ANGLE) + z * Math.sin(HOME_ANGLE)) / Math.hypot(x, z);
          all.push({ ...encode(q, u, v, turned), x, z, rank: Math.hypot(x, z) - 1.5 * front });
        }
      }
    }
  });
  all.sort((m, n) => m.rank - n.rank || m.i - n.i || m.j - n.j);
  const byQuarter = new Map<number, Place[]>();
  for (const p of all) {
    const q = decode(p.i, p.j)!.q;
    const list = byQuarter.get(q);
    if (list) list.push(p);
    else byQuarter.set(q, [p]);
  }
  const quarters = [...byQuarter.values()].map((list) => {
    const x = list.reduce((sum, p) => sum + p.x, 0) / list.length;
    const z = list.reduce((sum, p) => sum + p.z, 0) / list.length;
    return { x, z, r: Math.max(...list.map((p) => Math.hypot(p.x - x, p.z - z))), list };
  });
  const places = { all, quarters };
  placeLists.set(key, places);
  return places;
}

/** Les emplacements du plan à moins de `within` mètres du point (x, z), et leur distance : seuls les quartiers d'à côté sont regardés. */
function placesNear(
  seed: number, type: BuildingType, rings: number, x: number, z: number, within: number,
): [Place, number][] {
  const out: [Place, number][] = [];
  for (const q of placesOf(seed, type, rings).quarters) {
    if (Math.hypot(q.x - x, q.z - z) > within + q.r) continue;
    for (const p of q.list) {
      const dx = p.x - x, dz = p.z - z;
      const far = dx * dx + dz * dz;
      if (far < within * within) out.push([p, Math.sqrt(far)]);
    }
  }
  return out;
}

/** Les emplacements libres pour ce type, du plus proche de la tour au plus lointain. */
export function townFree(type: BuildingType, ctx: TownContext): Place[] {
  return placesOf(ctx.seed, type, ctx.rings).all.filter((p) => isFree(type, p, ctx.occ));
}

/** L'emplacement libre le plus proche de la tour pour ce type, devant d'abord. */
export function townNearestFree(type: BuildingType, ctx: TownContext): { i: number; j: number } | null {
  const p = placesOf(ctx.seed, type, ctx.rings).all.find((x) => isFree(type, x, ctx.occ));
  return p ? { i: p.i, j: p.j } : null;
}

/** Ce que vaut un côté appuyé contre un voisin ou une rue, en mètres de détour : la ville se serre sans s'aligner. */
const LEAN = 0.45;

/** L'emplacement libre le plus proche du point (x, z), à `within` mètres au plus, appuyé si possible. */
export function townFreeNear(
  type: BuildingType, x: number, z: number, ctx: TownContext, within = Infinity,
): { i: number; j: number } | null {
  const t = townOf(ctx.seed);
  let best: Place | undefined;
  let score = Infinity;
  for (const [p, far] of placesNear(ctx.seed, type, ctx.rings, x, z, within)) {
    if (far - 4 * LEAN >= score || !isFree(type, p, ctx.occ)) continue;
    const mark = far - LEAN * leans(t, type, p, ctx.occ);
    if (mark < score) [best, score] = [p, mark];
  }
  return best ? { i: best.i, j: best.j } : null;
}

/** Jusqu'où le bâtiment glisse tout seul du doigt vers une place où il tient, en mètres. */
const SNAP = 3.2;

/**
 * L'emplacement que désigne un point du sol (le doigt), pour ce type, et pourquoi il ne peut pas y aller (null s'il le
 * peut). Il se range tout seul : le plus proche où il tient, à SNAP mètres au plus. Faute de mieux, celui sous le doigt,
 * avec la raison. 'tower' : la place ; une rue, le dehors : pas d'emplacement, (-1, -1).
 */
export function townPick(
  type: BuildingType, x: number, z: number, ctx: TownContext,
): { i: number; j: number; err: TownError | 'tower' | null } {
  const free = townFreeNear(type, x, z, ctx, SNAP);
  if (free) return { ...free, err: null };
  const r = Math.hypot(x, z);
  if (r < PLAZA) return { i: -1, j: -1, err: 'tower' };
  if (r > wallAt(ctx.rings) - WALL) return { i: -1, j: -1, err: 'outside' };
  let best: Place | undefined;
  let near = SNAP;
  for (const [p, far] of placesNear(ctx.seed, type, ctx.rings, x, z, SNAP)) if (far < near) [best, near] = [p, far];
  return best ? { i: best.i, j: best.j, err: 'taken' } : { i: -1, j: -1, err: 'street' };
}

/**
 * Combien de fois le rempart a reculé, plus un : la tour le pousse (RAMPART_FLOORS, `floors` : son record), et aucun
 * bâtiment ne reste dehors (une cité rangée depuis un ancien plan peut en demander plus que sa tour).
 */
export function townRings(seed: number, floors: number, buildings: readonly Placed[]): number {
  let rings = 1 + RAMPART_FLOORS.filter((f) => floors >= f).length;
  const t = townOf(seed);
  for (const b of buildings) {
    const s = decode(b.i, b.j);
    if (!s || !townCenter(seed, b.type, b.i, b.j)) continue;
    const far = reachOf(t, b.type, s);
    while (far !== 'street' && rings < MAX_RINGS && far > wallAt(rings) - WALL) rings++;
  }
  return rings;
}

/** Le socle de départ : au bord de la place, de part et d'autre de l'avenue de devant, selon la graine. */
export function townStart(seed: number): { type: BuildingType; i: number; j: number }[] {
  const occ = new Set<number>();
  const ctx: TownContext = { seed, occ, rings: 1 };
  const r = rng(hash(`${seed}:socle`));
  const near: [BuildingType, number][] = [['house', 0.34], ['house', -0.34], ['sawmill', 0.85], ['brickworks', -0.85]];
  return near.flatMap(([type, a]) => {
    const at = HOME_ANGLE + a + (r() - 0.5) * 0.2, d = 13 + r() * 1.5;
    const spot = townFreeNear(type, d * Math.cos(at), d * Math.sin(at), ctx);
    if (!spot) return [];
    for (const c of townFootprint(type, spot.i, spot.j)) occ.add(c);
    return [{ type, ...spot }];
  });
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
    const occ = new Set<number>();
    const out = new Map<number, { i: number; j: number }>();
    for (const b of order) {
      const spot = townFreeNear(b.type, b.at[0], b.at[1], { seed, occ, rings });
      if (!spot) break;
      for (const c of townFootprint(b.type, spot.i, spot.j)) occ.add(c);
      out.set(b.id, spot);
    }
    if (out.size === order.length || rings >= MAX_RINGS) return out;
  }
}

// --- Ce qui se dessine ------------------------------------------------------------------------

/** Un contour suit les pas : le long d'une rue en biais, il ferait des marches. On l'arrondit d'un pas au plus. */
const SMOOTH = 1.05;

/** La ligne brisée de `pts`, de a à b, sans les points à moins de `tol` du trait droit (Douglas-Peucker). */
function straighten(pts: readonly [number, number][], a: number, b: number, tol: number, keep: Set<number>): void {
  const [ax, ay] = pts[a]!, [bx, by] = pts[b % pts.length]!;
  const dx = bx - ax, dy = by - ay;
  const long = Math.hypot(dx, dy);
  let far = -1, most = tol;
  for (let n = a + 1; n < b; n++) {
    const [x, y] = pts[n]!;
    const off = long < 1e-6 ? Math.hypot(x - ax, y - ay) : Math.abs((x - ax) * dy - (y - ay) * dx) / long;
    if (off > most) [far, most] = [n, off];
  }
  if (far < 0) return;
  keep.add(far);
  straighten(pts, a, far, tol, keep);
  straighten(pts, far, b, tol, keep);
}

/**
 * Où ce type peut aller, pour l'écran de pose : le contour des endroits libres, en traits droits (ax, az, bx, bz), en
 * mètres. Un peu plus simple que les vrais pas : c'est placeError qui dit si le bâtiment tient.
 */
export function townOutline(type: BuildingType, ctx: TownContext): [number, number, number, number][] {
  const open = new Set<number>();
  for (const p of townFree(type, ctx)) for (const c of townFootprint(type, p.i, p.j)) open.add(c);
  const t = townOf(ctx.seed);
  const lines: [number, number, number, number][] = [];
  const quarters = new Set([...open].map((c) => Math.floor(c / (SPAN * SPAN))));
  const W = SPAN + 1;
  for (const q of quarters) {
    const at = quarterOf(t, q)!;
    const has = (u: number, v: number) => u >= 0 && v >= 0 && u < SPAN && v < SPAN && open.has(cellId(q, u, v));
    // Les bords, d'un coin de pas au suivant, le sol libre toujours du même côté ; puis on les suit jusqu'au départ.
    const next = new Map<number, number[]>();
    const add = (u0: number, v0: number, u1: number, v1: number) => {
      const from = v0 * W + u0, to = v1 * W + u1;
      const known = next.get(from);
      if (known) known.push(to);
      else next.set(from, [to]);
    };
    for (let v = 0; v < SPAN; v++) {
      for (let u = 0; u < SPAN; u++) {
        if (!has(u, v)) continue;
        if (!has(u, v - 1)) add(u, v, u + 1, v);
        if (!has(u + 1, v)) add(u + 1, v, u + 1, v + 1);
        if (!has(u, v + 1)) add(u + 1, v + 1, u, v + 1);
        if (!has(u - 1, v)) add(u, v + 1, u, v);
      }
    }
    for (const start of next.keys()) {
      const loop: [number, number][] = [];
      for (let c = start; next.get(c)?.length; ) {
        loop.push([c % W, Math.floor(c / W)]);
        c = next.get(c)!.pop()!;
      }
      if (loop.length < 4) continue;
      // Deux points d'appui : le départ et le plus loin de lui.
      const reach = loop.map(([u, v]) => Math.hypot(u - loop[0]![0], v - loop[0]![1]));
      const far = reach.indexOf(Math.max(...reach));
      const keep = new Set([0, far]);
      straighten(loop, 0, far, SMOOTH, keep);
      straighten(loop, far, loop.length, SMOOTH, keep);
      const kept = [...keep].sort((a, b) => a - b).map((n) => pointAt(at, loop[n]![0] - HALF, loop[n]![1] - HALF));
      kept.forEach((a, n) => {
        const b = kept[(n + 1) % kept.length]!;
        lines.push([round3(a[0]), round3(a[1]), round3(b[0]), round3(b[1])]);
      });
    }
  }
  return lines;
}

/** Ce que Godot dessine du plan : les rues, le rempart, et le décor qui dépend des bâtiments. */
export interface TownPlan {
  /** aucune case n'est réservée : le décor suit les bâtiments, pas un quadrillage */
  cells: [number, number][];
  /** bouts de rue à tracer, en mètres : ax, az, bx, bz, demi-largeur, classe (2 avenue, 1 rue) */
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

interface Net {
  nodes: [number, number][];
  edges: { a: number; b: number }[];
  /** par où une rue rejoint la place : le voisin et le bout de rue qui y mènent */
  toPlaza: ({ node: number; edge: number } | null)[];
}

const nets = new Map<string, Net>();

/** Une rue n'est pas tirée au cordeau. */
const wave = (x: number, z: number): [number, number] => [x + 0.22 * Math.sin(z * 0.9), z + 0.22 * Math.sin(x * 0.8)];

/** Les rues entre les quartiers, jusqu'au rempart. */
function netOf(seed: number, rings: number): Net {
  const id = `${seed}|${rings}`;
  const known = nets.get(id);
  if (known) return known;
  const t = townOf(seed);
  const wall = wallAt(rings);
  growTo(t, crownsFor(wall));
  const nodes: [number, number][] = [];
  const edges: Net['edges'] = [];
  const node = (x: number, z: number) => {
    const n = nodes.findIndex((p) => Math.abs(p[0] - x) < 0.02 && Math.abs(p[1] - z) < 0.02);
    return n >= 0 ? n : nodes.push([x, z]) - 1;
  };
  t.points.forEach((p, q) => {
    if (Math.hypot(p.x, p.z) > wall + CROWN) return;
    for (const s of quarterOf(t, q)!.sides) {
      if (s.to < q) continue;
      const steps = Math.max(1, Math.round(Math.hypot(s.bx - s.ax, s.bz - s.az) / 1.7));
      let prev = -1;
      for (let k = 0; k <= steps; k++) {
        const x = s.ax + ((s.bx - s.ax) * k) / steps, z = s.az + ((s.bz - s.az) * k) / steps;
        const r = Math.hypot(x, z);
        if (r < PLAZA - 0.9 || r > wall - 1) {
          prev = -1;
          continue;
        }
        const n = node(...wave(x, z));
        if (prev >= 0 && prev !== n) edges.push({ a: prev, b: n });
        prev = n;
      }
    }
  });
  const around: { node: number; edge: number }[][] = nodes.map(() => []);
  edges.forEach((e, n) => {
    around[e.a]!.push({ node: e.b, edge: n });
    around[e.b]!.push({ node: e.a, edge: n });
  });
  const toPlaza: Net['toPlaza'] = nodes.map(() => null);
  const seen = nodes.map(([x, z]) => Math.hypot(x, z) <= PLAZA + 0.9);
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
  const net = { nodes, edges, toPlaza };
  if (nets.size > 6) nets.clear();
  nets.set(id, net);
  return net;
}

/** Une rue se trace dès que le milieu d'un bâtiment est à cette distance d'elle, en mètres. */
const BORDERS = 4.2;

/**
 * Le plan tel qu'il se voit aujourd'hui : les avenues toujours, jusqu'à leur porte ; une rue dès qu'un bâtiment la
 * borde, avec le chemin qui la relie à la place, et jamais hors du rempart.
 */
export function townPlan(seed: number, buildings: readonly Placed[], rings: number): TownPlan {
  const p = netOf(seed, rings);
  const t = townOf(seed);
  const wall = wallAt(rings);
  const centers = buildings.flatMap((b) => {
    const c = townCenter(seed, b.type, b.i, b.j);
    return c ? [c] : [];
  });
  const edges: TownPlan['edges'] = [];
  for (let n = 0; n < AVENUES; n++) {
    // Une avenue dépasse un peu sa porte : la piste du désert la prolonge, tout droit.
    let prev: [number, number] | undefined;
    for (let r = PLAZA - 0.2; r < wall + 2.4; r += 1.9) {
      const a = avenueAngle(t, n, Math.min(r, wall));
      const at: [number, number] = [round3(r * Math.cos(a)), round3(r * Math.sin(a))];
      if (prev) edges.push([...prev, ...at, HALF_WIDTH[2], 2]);
      prev = at;
    }
  }
  const on = new Set<number>();
  p.edges.forEach((e, n) => {
    const [ax, az] = p.nodes[e.a]!, [bx, bz] = p.nodes[e.b]!;
    const mx = (ax + bx) / 2, mz = (az + bz) / 2;
    if (!centers.some(([cx, cz]) => Math.hypot(cx - mx, cz - mz) <= BORDERS)) return;
    on.add(n);
    for (const end of [e.a, e.b]) {
      for (let step = p.toPlaza[end]; step; step = p.toPlaza[step.node]) on.add(step.edge);
    }
  });
  for (const n of [...on].sort((a, b) => a - b)) {
    const [ax, az] = p.nodes[p.edges[n]!.a]!, [bx, bz] = p.nodes[p.edges[n]!.b]!;
    edges.push([round3(ax), round3(az), round3(bx), round3(bz), HALF_WIDTH[1], 1]);
  }
  return {
    cells: [], edges, exits: Array.from({ length: AVENUES }, (_, n) => avenueAngle(t, n, wall)), wall: round3(wall), walls: [],
    fields: fieldsOf(t, townOccupied(buildings), wall),
  };
}

/** Le côté d'un champ, en pas. */
const FIELD = 4;

/** Les champs, au bord du rempart, par carrés de FIELD pas : sur le sol libre, à deux pas des bâtiments. */
function fieldsOf(t: Town, occ: ReadonlySet<number>, wall: number): TownPlan['fields'] {
  const fields: TownPlan['fields'] = [];
  t.points.forEach((p, q) => {
    const far = Math.hypot(p.x, p.z);
    if (far > wall + CROWN || far < wall - 2 * CROWN) return;
    const c = cornersOf(t, q)!;
    const at = quarterOf(t, q)!;
    for (let v = 0; v + FIELD <= SPAN; v += FIELD) {
      for (let u = 0; u + FIELD <= SPAN; u += FIELD) {
        const [x, z] = pointAt(at, u - HALF + FIELD / 2, v - HALF + FIELD / 2);
        if (Math.hypot(x, z) < Math.max(wall - 8.5, FRONT + 5)) continue;
        let free = true;
        for (let dv = 0; dv <= FIELD && free; dv++) {
          for (let du = 0; du <= FIELD && free; du++) {
            const r = c[(v + dv) * (SPAN + 1) + u + du]!;
            free = r >= 0 && r <= wall - WALL;
          }
        }
        for (let dv = -2; dv < FIELD + 2 && free; dv++) {
          for (let du = -2; du < FIELD + 2 && free; du++) free = !occ.has(cellId(q, u + du, v + dv));
        }
        // Deux carrés voisins font un même champ.
        if (free) fields.push([round3(x), round3(z), round4(-at.turn), hash(`${q},${u >> 3},${v >> 3}`) % 1000, FIELD * STEP_M]);
      }
    }
  });
  return fields;
}
