// Les chantiers finis qui attendent leur dernière brique (late.ts), et les palmes plantées sur les toits neufs.
// Gardés dans un petit fichier à part du royaume : un focus fini appli fermée attend le retour du joueur, même si
// le téléphone a tué l'appli entre-temps. L'accueil les joue dès qu'il est libre (ui/FinishView.tsx).

import { useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';
import type { Done, Report } from '@/rules';
import { type Late, NOTHING_LATE, addLate, sameDone } from './late';

const FILE_NAME = 'finished.json';
/** La palme des maçons reste un jour sur le toit. */
const PALM_MS = 24 * 3_600_000;

interface Palm { id: number; at: number }

export interface Finished {
  late: Late;
  palms: readonly Palm[];
}

let state: Finished = load();
const listeners = new Set<() => void>();

function load(): Finished {
  try {
    const f = new File(Paths.document, FILE_NAME);
    if (f.exists) {
      const s = JSON.parse(f.textSync()) as Finished;
      if (Array.isArray(s.late?.done) && Array.isArray(s.palms)) return s;
    }
  } catch (e) {
    console.warn('Chantiers finis illisibles', e);
  }
  return { late: NOTHING_LATE, palms: [] };
}

function set(next: Finished): void {
  state = next;
  try {
    new File(Paths.document, FILE_NAME).writeSync(JSON.stringify(next));
  } catch (e) {
    console.warn('Chantiers finis non notés', e);
  }
  listeners.forEach((l) => l());
}

export function getFinished(): Finished {
  return state;
}

/** Un focus vient de finir ces chantiers : ils attendent leur dernière brique. */
export function noteFinished(r: Report, pop: number, minutes: number): void {
  if (r.done.length) set({ ...state, late: addLate(state.late, r.done, pop, minutes, r.tierUps[r.tierUps.length - 1]) });
}

/** La brique est posée sur ces chantiers. `palms` : les bâtiments où les maçons plantent leur palme. */
export function reveal(done: readonly Done[], palms: readonly number[] = [], now = Date.now()): void {
  const rest = state.late.done.filter((d) => !done.some((x) => sameDone(x, d)));
  set({
    late: rest.length ? { ...state.late, done: rest } : NOTHING_LATE,
    palms: [...state.palms.filter((p) => !palms.includes(p.id)), ...palms.map((id) => ({ id, at: now }))],
  });
}

/** Les palmes d'hier s'en vont (appelé chaque minute, et au retour dans l'appli). */
export function dropOldPalms(now = Date.now()): void {
  const palms = state.palms.filter((p) => now - p.at < PALM_MS);
  if (palms.length < state.palms.length) set({ ...state, palms });
}

/** Un royaume tout neuf (panneau de test) : plus rien n'attend. */
export function clearFinished(): void {
  set({ late: NOTHING_LATE, palms: [] });
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useFinished(): Finished {
  return useSyncExternalStore(subscribe, getFinished);
}
