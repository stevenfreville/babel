// Les calamités qui attendent d'être racontées (lot 2 de docs/pret-a-sortir.md) : celles que le natif a notées
// appli fermée, rejouées par les règles à l'ouverture, ou celles du panneau de test. L'accueil les prend dès
// qu'il est libre (cité prête, pas de focus, rien d'ouvert) : la scène rejouée, puis la carte.

import { useSyncExternalStore } from 'react';
import { CalamityResult, Kingdom, building, isDamaged } from '@/rules';
import { track } from '@/stats';

export interface Struck {
  cals: CalamityResult[];
  /** habitants perdus, toutes frappes comprises */
  popLost: number;
}

let pending: Struck | null = null;
const listeners = new Set<() => void>();

function set(next: Struck | null): void {
  pending = next;
  for (const l of listeners) l();
}

/** Des frappes de plus à raconter ; elles s'ajoutent à celles qui attendent encore. */
export function noteStruck(cals: CalamityResult[], popLost: number): void {
  if (!cals.length) return;
  const t = struckTally(cals);
  track('calamity_struck', {
    strikes: cals.length, max_level: Math.max(...cals.map((c) => c.level)), ruined: t.ruined.length,
    damaged: t.damaged.length, floors: t.floors, pop_lost: Math.max(0, popLost),
  });
  set({ cals: [...(pending?.cals ?? []), ...cals], popLost: (pending?.popLost ?? 0) + Math.max(0, popLost) });
}

/** L'accueil les prend pour les raconter : elles ne reviendront pas. */
export function takeStruck(): Struck | null {
  const s = pending;
  if (s) set(null);
  return s;
}

/**
 * Le compte de plusieurs frappes : les bâtiments tombés, ceux qui restent abîmés (abîmé par un coup puis
 * abattu par le suivant : on ne le compte qu'en ruines), dans l'ordre des coups, et les étages perdus.
 */
export function struckTally(cals: readonly CalamityResult[]): { ruined: number[]; damaged: number[]; floors: number } {
  const ruined = [...new Set(cals.flatMap((c) => c.ruined.map((b) => b.id)))];
  const fell = new Set(ruined);
  const damaged = [...new Set(cals.flatMap((c) => c.damaged.map((b) => b.id)))].filter((id) => !fell.has(id));
  return { ruined, damaged, floors: cals.filter((c) => c.floorLost).length };
}

/**
 * Les bâtiments touchés qui attendent encore d'être relevés ou réparés (en ruines, abîmés, ou en file pour ça),
 * les ruines d'abord : ce que « Reconstruire » et « Bloquer 1 h » mettent en tête de file.
 */
export function stillHurt(k: Kingdom, cals: readonly CalamityResult[]): number[] {
  const { ruined, damaged } = struckTally(cals);
  return [...ruined, ...damaged].filter((id) => {
    const b = building(k, id);
    if (!b) return false;
    if (b.state === 'ruin' || isDamaged(b)) return true;
    return k.queue.some((q) => q.kind === 'building' && q.id === id && (q.rebuild || q.repair === true));
  });
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useStruck(): Struck | null {
  return useSyncExternalStore(subscribe, () => pending);
}
