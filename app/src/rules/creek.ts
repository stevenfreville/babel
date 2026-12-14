// Le fleuve du désert. Il passe derrière la ville, vu de l'accueil, comme sur la maquette
// (art/ui/ui-jour-nuit/fonds) : en travers de l'image, un peu de biais, et se perd vers l'horizon.
// Il vient de la graine du royaume : le même à chaque ouverture, et le même chez un ami qui le visitera.
// Ce n'est qu'un fond (Steven, 14 décembre) : ni la cité ni son rempart ne l'atteignent. Quand le mur s'en approche,
// le fleuve recule avec lui (creekOf, `wall`) : il faut donc lui donner le rayon du rempart partout où on le lit.
// Godot le dessine avec ces chiffres, envoyés dans l'état de la cité (src/city/snapshot.ts).

import { rng } from './rng';

/** Taille d'une case, en mètres (la même que dans Godot). */
export const CELL_M = 2.5;
/** Demi-largeur de l'eau, en mètres (KingdomMap.CREEK_HALF dans Godot). */
export const CREEK_HALF = 4.5;
/** Une case est dans l'eau si son centre est à moins de CREEK_HALF + CREEK_MARGIN de la ligne médiane. */
const CREEK_MARGIN = 0.4;
/** Angle de la vue d'accueil : le fleuve passe derrière la tour, de gauche à droite. */
export const HOME_YAW = 0.62;

/**
 * La ligne médiane : un point (px, pz), une direction (dx, dz), sa normale (nx, nz), des méandres, et une
 * courbe `b` qui ramène ses deux bouts vers l'horizon : le point de la ligne à s mètres du point de départ
 * est p + d·s + n·(a·sin(s·f + ph) − b·s²). La normale regarde vers le joueur.
 */
export interface Creek {
  px: number; pz: number;
  dx: number; dz: number;
  nx: number; nz: number;
  /** méandres : amplitude (m), fréquence, phase */
  a: number; f: number; ph: number;
  /** courbe (1/m) : les deux bouts s'éloignent du joueur */
  b: number;
}

/** Au plus près, la ligne médiane passe à cette distance de la tour : loin derrière la ville. */
const CREEK_NEAREST = 36;
/**
 * Le fleuve n'est qu'un fond (Steven, 14 décembre) : le rempart ne le touche jamais. Du milieu du mur au milieu de
 * l'eau, il reste toujours au moins cette distance. Quand la cité grandit au-delà, le fleuve recule avec le mur.
 */
export const CREEK_BEHIND = 11.5;

function creekPoint(c: Creek, s: number): [number, number] {
  const w = c.a * Math.sin(s * c.f + c.ph) - c.b * s * s;
  return [c.px + c.dx * s + c.nx * w, c.pz + c.dz * s + c.nz * w];
}

const cache = new Map<string, Creek>();

/**
 * Le fleuve d'un royaume. `wall` : le rayon du rempart, en mètres (le milieu du mur). Sans lui, ou tant que la cité
 * est petite, le fleuve passe à CREEK_NEAREST mètres ; ensuite il se tient à CREEK_BEHIND mètres derrière le mur.
 * Même tracé à toutes les tailles : seul son recul change.
 */
export function creekOf(seed: number, wall = 0): Creek {
  const nearest = Math.round(Math.max(CREEK_NEAREST, wall + CREEK_BEHIND) * 1000) / 1000;
  const id = `${seed}|${nearest}`;
  let c = cache.get(id);
  if (c) return c;
  const r = rng(Math.imul(seed, 7919) + 13);
  const between = (lo: number, hi: number) => lo + (hi - lo) * r();
  // Vers le joueur (t) et vers la droite de l'image (r). Comme sur la maquette, le fleuve fait un arc
  // derrière la ville : il arrive de l'horizon à gauche, passe derrière la tour et repart vers l'horizon
  // à droite, plus loin. Au plus près, `nearest` mètres.
  const tx = Math.sin(HOME_YAW), tz = Math.cos(HOME_YAW);
  const rx = Math.cos(HOME_YAW), rz = -Math.sin(HOME_YAW);
  const lean = between(0.45, 0.6);
  let dx = rx - tx * lean, dz = rz - tz * lean;
  const len = Math.hypot(dx, dz);
  dx /= len;
  dz /= len;
  c = {
    px: -tx * nearest, pz: -tz * nearest, dx, dz, nx: -dz, nz: dx,
    a: between(2.5, 3.5), f: between(0.045, 0.065), ph: between(0, Math.PI * 2), b: between(0.006, 0.009),
  };
  // On recule la ligne jusqu'à ce que son point le plus proche soit à `nearest` mètres.
  for (let k = 0; k < 4; k++) {
    let near = Infinity;
    for (let s = -80; s <= 80; s += 0.5) near = Math.min(near, Math.hypot(...creekPoint(c, s)));
    c.px -= tx * (nearest - near);
    c.pz -= tz * (nearest - near);
  }
  cache.set(id, c);
  return c;
}

/** Écart entre un point (en mètres) et la ligne médiane. */
export function creekOffset(c: Creek, x: number, z: number): number {
  const qx = x - c.px, qz = z - c.pz;
  const u = qx * c.dx + qz * c.dz;
  return qx * c.nx + qz * c.nz - c.a * Math.sin(u * c.f + c.ph) + c.b * u * u;
}

export function isCreek(c: Creek, i: number, j: number): boolean {
  return Math.abs(creekOffset(c, i * CELL_M, j * CELL_M)) < CREEK_HALF + CREEK_MARGIN;
}
