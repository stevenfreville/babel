// Les plans d'avant les parcelles des rues rondes (17 décembre), pour ranger une fois les sauvegardes qui en viennent (settle,
// kingdom.ts) : le quadrillage à rues carrées (jusqu'au 14 décembre, sans `plan`), puis l'éventail, des anneaux de
// parcelles autour de la place ('fan', 14 au 16 décembre, la version 1.1.0 du Play Store), puis des quartiers irréguliers
// ('quarters', un seul jour, jamais publiés), puis les rues rondes où l'on posait au pas près ('streets', quelques
// heures). Ici, seulement où était chaque bâtiment, et ce qu'il devient. Rien de neuf
// ne s'y pose.

import { BUILDINGS, type BuildingType, type Cost } from './defs';
import { CELL_M, HOME_YAW } from './creek';
import { hash, rng } from './rng';
import { townStepCenter } from './streets';

export type OldPlan = 'fan' | 'quarters' | 'streets';
/** Les logements d'avant : on les obtenait en améliorant. Ils deviennent des maisons, au niveau où elles sont aussi belles. */
export type OldType = BuildingType | 'brickHouse' | 'villa' | 'palace';
export interface OldBuilding { id: number; type: OldType; i: number; j: number; lvl?: number }

/** Emprises d'avant, en cases de 2,5 m : le long du rang, puis en profondeur. Les autres : une case. */
const DIMS: Partial<Record<OldType, [number, number]>> = {
  sawmill: [2, 1], brickworks: [2, 1], villa: [2, 2], palace: [2, 2], quarry: [3, 2],
};
/**
 * Le niveau qu'un logement d'avant garde pour toujours, même sans belle chose autour : celui qui loge à peu près autant de
 * monde (12, 30 et 60 habitants avant ; 10, 35 et 60 maintenant). Personne ne perd ce qu'il a bâti.
 */
const KEPT: Partial<Record<OldType, number>> = { brickHouse: 2, villa: 4, palace: 5 };

/**
 * Ce qu'avait coûté un chantier lancé sur un de ces plans, et le niveau que retrouve la maison s'il est annulé, quand ce
 * n'est plus le prix d'aujourd'hui (closeSites). Une maison de brique et un palais ne s'obtenaient qu'en améliorant.
 */
export function oldPrice(type: OldType, upgrade: boolean, plan: OldPlan | undefined): { cost: Cost; lvl?: number } | undefined {
  if (type === 'brickHouse' && upgrade) return { cost: { brick: 30 } };
  if (type === 'palace' && upgrade) return { cost: { brick: 20, marble: 60 }, lvl: KEPT.villa };
  if (type === 'villa') return { cost: { wood: 100, brick: 80 } };
  if (type === 'garden' && !upgrade && (plan === undefined || plan === 'fan')) return { cost: { wood: 20 } };
  return undefined;
}

const TAU = Math.PI * 2;
const HOME_ANGLE = Math.PI / 2 - HOME_YAW;

/** Le milieu d'une emprise de w x d parcelles posée en (i, j) dans l'éventail, en mètres. */
function fanCenter(i: number, j: number, w: number, d: number): [number, number] {
  const q = j >> 1;
  const rIn = 10 + 6.8 * q;
  const n = q <= 1 ? 6 : q <= 4 ? 12 : 24;
  const gap = (s: number) => ((s % n) % (n / 3) === 0 ? 1.1 : 0.7) / (rIn + 2.5);
  let first = 0;
  for (let s = 0; s < n; s++) {
    const a = HOME_ANGLE + (TAU * s) / n + gap(s);
    const b = HOME_ANGLE + (TAU * (s + 1)) / n - gap(s + 1);
    const lots = Math.max(1, Math.round(((b - a) * (rIn + 3.75)) / CELL_M));
    if (i < first + lots || s === n - 1) {
      const at = a + ((i - first + w / 2) * (b - a)) / lots;
      const r = d === 2 ? rIn + 2.5 : rIn + (j % 2 === 0 ? 1.25 : 3.75);
      return [r * Math.cos(at), r * Math.sin(at)];
    }
    first += lots;
  }
  return [0, rIn];
}

/**
 * Le milieu d'un bâtiment posé en (i, j) dans les quartiers. Leurs points naissaient couronne par couronne, chacun avec
 * son orientation ; i disait le quartier, le pas de 0,6 m le long de son axe et le sens, j le pas en travers.
 */
function quarterCenter(seed: number, type: BuildingType, i: number, j: number): [number, number] {
  const SPAN = 48, CROWN = 12, STEP = 0.6;
  const n = i >> 1;
  let q = Math.floor(n / SPAN);
  for (let c = 0; c < 12; c++) {
    const r = rng(hash(`${seed}:quartiers:${c}`));
    const r0 = 9.5 + CROWN * c, r1 = r0 + CROWN;
    const count = Math.max(6, Math.round((Math.PI * (r1 * r1 - r0 * r0)) / 165));
    const phase = r() * TAU;
    for (let k = 0; k < count; k++) {
      const a = phase + (TAU * (k + (r() - 0.5) * 0.62)) / count;
      const d = (r0 + r1) / 2 + (r() - 0.5) * CROWN * 0.62;
      const turn = a + (r() - 0.5) * 0.9;
      if (q-- > 0) continue;
      const { w, d: deep } = BUILDINGS[type];
      const [along, across] = i & 1 ? [deep, w] : [w, deep];
      const u = ((n % SPAN) - SPAN / 2 + along / 2) * STEP, v = (j - SPAN / 2 + across / 2) * STEP;
      return [d * Math.cos(a) + u * Math.cos(turn) - v * Math.sin(turn), d * Math.sin(a) + u * Math.sin(turn) + v * Math.cos(turn)];
    }
  }
  return [0, 12];
}

/** Où était ce bâtiment, en mètres, et ce qu'il devient dans la ville d'aujourd'hui. */
export function fromOldPlan(
  seed: number, plan: OldPlan | undefined, b: OldBuilding,
): { type: BuildingType; lvl?: number; at: [number, number] } {
  if (plan === 'quarters' || plan === 'streets') {
    // Ces deux plans n'avaient déjà plus que les types d'aujourd'hui.
    const type = b.type as BuildingType;
    return { type, at: (plan === 'quarters' ? quarterCenter : townStepCenter)(seed, type, b.i, b.j) };
  }
  const [w, d] = DIMS[b.type] ?? [1, 1];
  const at: [number, number] = plan === 'fan' ? fanCenter(b.i, b.j, w, d) : [(b.i + (w - 1) / 2) * CELL_M, (b.j + (d - 1) / 2) * CELL_M];
  const lvl = KEPT[b.type];
  if (b.type === 'brickHouse' || b.type === 'villa' || b.type === 'palace') return { type: 'house', lvl, at };
  return { type: b.type, at };
}
