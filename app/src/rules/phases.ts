// Les phases d'une calamité (docs/calamites.md, « Le déroulé de C ») : une masse sombre naît à l'horizon du
// désert et marche vers la cité à mesure qu'on scrolle. Rien de neuf dans les règles : les seuils sont ceux de
// MENACE. La phase et l'avancée ne servent qu'à la mise en scène (Godot) et à l'interface.

import { CALAMITY_KINDS, CalamityKind, MENACE } from './defs';
import { hash } from './rng';

export type MenacePhase =
  | 'calme' // avant la moitié de la limite : rien à l'horizon
  | 'ombre' // dès la moitié : une tache sombre au loin
  | 'approche' // dès les trois quarts : elle traverse la plaine
  | 'presage' // à la limite : elle touche la cité, elle frappe dans `strikeIn` minutes
  | 'frappe'; // au-delà de la limite + 10 min : elle a frappé `level` fois

export interface PhaseState {
  phase: MenacePhase;
  /** où est la masse : 0 absente, un peu plus de 0 à l'horizon, 0,8 à la lisière, 1 au-dessus de la cité */
  approach: number;
  /** le niveau de la dernière frappe atteinte par les minutes (0 avant la première) */
  level: number;
  /** minutes d'applis avant la prochaine frappe (la pilule et le panneau du présage) ; null au calme */
  strikeIn: number | null;
}

/** L'avancée de la masse aux seuils (part de la limite, avancée), puis 1 à la première frappe. */
const WAYPOINTS: readonly (readonly [number, number])[] = [
  [MENACE.skyDark, 0.05],
  [MENACE.omen, 0.4],
  [1, 0.8],
];

/**
 * La phase du moment, à partir des minutes d'applis du jour et de la limite. `late` : de combien de minutes d'applis le
 * téléphone a prévenu en retard, tout ce qui suit la limite attend autant. `calm` : « Bloquer 1 h » l'a éloignée, il ne se
 * passe plus rien jusqu'à minuit.
 */
export function menacePhase(minutes: number, limit: number, late = 0, calm = false): PhaseState {
  if (calm || limit <= 0 || minutes < limit * MENACE.skyDark) return { phase: 'calme', approach: 0, level: 0, strikeIn: null };
  const first = limit + late + MENACE.firstCalamityAfter;
  if (minutes >= first) {
    const level = 1 + Math.floor((minutes - first) / MENACE.calamityEvery);
    const next = first + level * MENACE.calamityEvery;
    return { phase: 'frappe', approach: 1, level, strikeIn: next - minutes };
  }
  if (minutes >= limit) {
    const t = Math.max(0, minutes - limit - late) / MENACE.firstCalamityAfter;
    return { phase: 'presage', approach: 0.8 + 0.2 * t, level: 0, strikeIn: first - minutes };
  }
  const phase = minutes >= limit * MENACE.omen ? 'approche' : 'ombre';
  let approach = WAYPOINTS[0]![1];
  for (let k = 0; k + 1 < WAYPOINTS.length; k++) {
    const [a, va] = WAYPOINTS[k]!;
    const [b, vb] = WAYPOINTS[k + 1]!;
    if (minutes >= limit * a && minutes < limit * b) {
      approach = va + ((vb - va) * (minutes - limit * a)) / (limit * (b - a));
    }
  }
  return { phase, approach, level: 0, strikeIn: first - minutes };
}

/**
 * La Menace affichée, de 0 à 100 : la part de la limite déjà scrollée (Steven, 8 décembre). 50 l'ombre à l'horizon,
 * 75 l'approche, 100 le présage. Elle reste à 100 au-delà : la pilule de braise compte alors avant la frappe.
 */
export function menacePercent(minutes: number, limit: number): number {
  if (limit <= 0) return 0;
  return Math.max(0, Math.min(100, Math.floor((100 * minutes) / limit)));
}

const DAY_MS = 86_400_000;
/** Le premier jour du tirage. Avant lui, toujours la pluie de feu (l'appli n'existait pas encore). */
const EPOCH_DAY = Date.UTC(2026, 0, 1) / DAY_MS;

/** Le jour local d'un instant, en nombre de jours : les calamités changent à minuit, comme la Menace. */
export function localDay(at: number): number {
  const d = new Date(at);
  return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / DAY_MS);
}

/** Panneau de test : la calamité imposée à tous les soirs (null : le tirage). En mémoire seulement. */
let forcedKind: CalamityKind | null = null;

export function forceCalamityKind(kind: CalamityKind | null): void {
  forcedKind = kind;
}

export function forcedCalamityKind(): CalamityKind | null {
  return forcedKind;
}

/**
 * La calamité d'un soir : la même pour tout le monde ce jour-là, tirée au hasard, jamais la même que la
 * veille. Chaque jour avance de 1 à 3 crans dans la liste, jamais de 0 ni d'un tour complet.
 */
export function calamityOfDay(at: number): CalamityKind {
  if (forcedKind) return forcedKind;
  const day = localDay(at);
  let step = 0;
  for (let d = EPOCH_DAY + 1; d <= day; d++) step += 1 + (hash(`calamite-${d}`) % (CALAMITY_KINDS.length - 1));
  return CALAMITY_KINDS[step % CALAMITY_KINDS.length]!;
}
