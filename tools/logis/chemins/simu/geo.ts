// Les formes communes aux plans : rectangles tournés, en mètres, comme Godot les lit (x, z, lacet, largeur, fond).
import { BUILDINGS, type BuildingType } from '../../../../app/src/rules/defs';
import { HOME_ANGLE, STEP_M } from './quartiers-defs';
import { hash, rng } from '../../../../app/src/rules/rng';

export { HOME_ANGLE, hash, rng };
export const TAU = Math.PI * 2;
export const PLAZA = 9.5, FRONT = 10.2;
export type Rect = [number, number, number, number, number];
export type P = [number, number];
/** ax, az, bx, bz, demi-largeur, classe (2 avenue, 1 rue, 0 ruelle) */
export type Edge = [number, number, number, number, number, number];
export interface Pose { type: BuildingType; rect: Rect; pol: number[]; yard?: Rect; key?: string }
export const sizeOf = (t: BuildingType): [number, number] => [BUILDINGS[t].w * STEP_M, BUILDINGS[t].d * STEP_M];
/** L'axe de la façade, puis celui de la porte (vers dehors). */
export const axes = (yaw: number): [P, P] => [[Math.cos(yaw), -Math.sin(yaw)], [Math.sin(yaw), Math.cos(yaw)]];
export function corners(r: Rect, g = 0): P[] {
  const [[ax, az], [bx, bz]] = axes(r[2]);
  const hw = r[3] / 2 + g, hd = r[4] / 2 + g;
  return [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([u, v]) => [r[0] + ax * u! * hw + bx * v! * hd, r[1] + az * u! * hw + bz * v! * hd]);
}
/** Le tour du rectangle, un point tous les 60 cm environ. */
export function rim(r: Rect): P[] {
  const c = corners(r), out: P[] = [];
  c.forEach((a, k) => {
    const b = c[(k + 1) % 4]!, n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 0.6));
    for (let i = 0; i < n; i++) out.push([a[0] + ((b[0] - a[0]) * i) / n, a[1] + ((b[1] - a[1]) * i) / n]);
  });
  return out;
}
export function touch(a: Rect, b: Rect, g = 0): boolean {
  const reach = Math.hypot(a[3], a[4]) / 2 + Math.hypot(b[3], b[4]) / 2 + g * 1.5;
  if (Math.abs(a[0] - b[0]) > reach || Math.abs(a[1] - b[1]) > reach) return false;
  const A = corners(a, g), B = corners(b);
  for (const r of [a, b]) {
    for (const [ux, uz] of axes(r[2])) {
      const pa = A.map((p) => p[0] * ux + p[1] * uz), pb = B.map((p) => p[0] * ux + p[1] * uz);
      if (Math.max(...pa) <= Math.min(...pb) + 1e-6 || Math.max(...pb) <= Math.min(...pa) + 1e-6) return false;
    }
  }
  return true;
}
export function inside(r: Rect, x: number, z: number, g: number): boolean {
  const dx = x - r[0], dz = z - r[1], [[ax, az], [bx, bz]] = axes(r[2]);
  return Math.abs(dx * ax + dz * az) < r[3] / 2 + g && Math.abs(dx * bx + dz * bz) < r[4] / 2 + g;
}
/** Le modèle et la cour d'un atelier dans son emprise (comme townPose). */
export function poseOf(type: BuildingType, rect: Rect, luck: number): Pose {
  const { w, core } = BUILDINGS[type];
  const [x, z, yaw, W, D] = rect;
  const pose: Pose = { type, rect, pol: [x, z, yaw, Math.hypot(x, z), 0, 1] };
  if (core && core < w) {
    const side = luck % 2 ? 1 : -1, C = core * STEP_M, [[sx, sz]] = axes(yaw);
    const mx = x + (sx * side * (W - C)) / 2, mz = z + (sz * side * (W - C)) / 2;
    pose.pol = [mx, mz, yaw, Math.hypot(mx, mz), 0, 1];
    pose.yard = [x - (sx * side * C) / 2, z - (sz * side * C) / 2, yaw, W - C, D];
  }
  return pose;
}
export const diff = (a: number) => Math.atan2(Math.sin(a), Math.cos(a));
/** Les trois avenues du jeu : elles ondulent un peu (avenueAngle, quarters.ts). */
export function avenues(seed: number) {
  const r = rng(Math.imul(seed, 104729) + 41);
  const waves = [r() * TAU, r() * TAU, r() * TAU];
  return (n: number, rad: number) => HOME_ANGLE + (TAU * n) / 3 + (0.9 * Math.sin(rad * 0.17 + waves[n]!)) / rad;
}
/** Un plan : où l'on peut poser, et les chemins que les bâtiments font naître. */
export interface Plan {
  /** les places libres pour ce type, derrière ce rempart */
  places(type: BuildingType, wall: number): Pose[];
  /** la place libre la plus proche du doigt, à `within` mètres au plus */
  near(type: BuildingType, x: number, z: number, wall: number, within: number): Pose | null;
  /** la place tient vraiment (un chemin peut y mener) ; sans réponse, oui */
  ready?(p: Pose, wall: number): boolean;
  add(p: Pose): void;
  readonly built: Pose[];
  edges(wall: number): Edge[];
}
export function nearest(list: Pose[], x: number, z: number, within: number, lean: (p: Pose) => number): Pose | null {
  let best: Pose | null = null, score = Infinity;
  for (const p of list) {
    const far = Math.hypot(p.rect[0] - x, p.rect[1] - z);
    if (far > within || far - 1 > score) continue;
    const s = far - lean(p);
    if (s < score) [best, score] = [p, s];
  }
  return best;
}
