// Le ruisseau qui traverse l'île. Il vient de la graine du royaume : la même île à chaque ouverture,
// et la même chez un ami qui la visitera. Les cases dans l'eau ne se construisent pas.
// Godot le dessine avec ces chiffres, envoyés dans l'état de la cité (src/city/snapshot.ts).

import { rng } from './rng';

/** Taille d'une case, en mètres (la même que dans Godot). */
export const CELL_M = 2.5;
/** Demi-largeur de l'eau, en mètres. */
export const CREEK_HALF = 1.3;
/** Une case est dans l'eau si son centre est à moins de CREEK_HALF + CREEK_MARGIN de la ligne médiane. */
const CREEK_MARGIN = 0.4;
/** Angle de la vue d'accueil : le ruisseau passe à droite de la tour et descend vers le joueur. */
export const HOME_YAW = 0.62;

/** La ligne médiane : un point (px, pz), une direction (dx, dz), sa normale (nx, nz) et des méandres. */
export interface Creek {
  px: number; pz: number;
  dx: number; dz: number;
  nx: number; nz: number;
  /** méandres : amplitude (m), fréquence, phase */
  a: number; f: number; ph: number;
}

const cache = new Map<number, Creek>();

export function creekOf(seed: number): Creek {
  let c = cache.get(seed);
  if (c) return c;
  const r = rng(Math.imul(seed, 7919) + 13);
  const between = (lo: number, hi: number) => lo + (hi - lo) * r();
  // Vers le joueur, en biais vers la gauche, à 9 m environ à droite de la tour.
  const tx = Math.sin(HOME_YAW), tz = Math.cos(HOME_YAW);
  const rx = Math.cos(HOME_YAW), rz = -Math.sin(HOME_YAW);
  const lean = between(0.3, 0.5);
  let dx = tx - rx * lean, dz = tz - rz * lean;
  const len = Math.hypot(dx, dz);
  dx /= len;
  dz /= len;
  const dist = between(8.8, 9.4);
  c = { px: rx * dist, pz: rz * dist, dx, dz, nx: -dz, nz: dx, a: between(0.5, 0.9), f: between(0.12, 0.17), ph: between(0, Math.PI * 2) };
  cache.set(seed, c);
  return c;
}

/** Écart entre un point (en mètres) et la ligne médiane. */
export function creekOffset(c: Creek, x: number, z: number): number {
  const qx = x - c.px, qz = z - c.pz;
  return qx * c.nx + qz * c.nz - c.a * Math.sin((qx * c.dx + qz * c.dz) * c.f + c.ph);
}

export function isCreek(c: Creek, i: number, j: number): boolean {
  return Math.abs(creekOffset(c, i * CELL_M, j * CELL_M)) < CREEK_HALF + CREEK_MARGIN;
}
