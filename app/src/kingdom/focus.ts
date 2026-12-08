// La session de focus en cours : quand elle a commencé et pour combien de minutes.
// Gardée dans un fichier, pour qu'un focus lancé puis appli fermée compte quand même.
// À la fin (ou si on arrête), elle devient un fait 'focus' que les règles appliquent au royaume.
//
// Étape 1 : rien n'est encore bloqué, le compte à rebours tourne dans l'appli. Le blocage des applis
// et l'écran de blocage arrivent à l'étape 2 (module natif calamity-guard).

import { useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';
import { Fact, Report } from '@/rules';
import { catchUp } from './store';

export interface FocusSession {
  id: string;
  start: number;
  minutes: number;
}

const FILE = new File(Paths.document, 'focus.json');

let session: FocusSession | null = load();
const listeners = new Set<() => void>();

function load(): FocusSession | null {
  try {
    if (FILE.exists) return JSON.parse(FILE.textSync()) as FocusSession | null;
  } catch (e) {
    console.warn('Focus illisible, on repart sans', e);
  }
  return null;
}

function set(next: FocusSession | null): void {
  session = next;
  FILE.writeSync(JSON.stringify(next));
  listeners.forEach((l) => l());
}

export function getFocus(): FocusSession | null {
  return session;
}

export function focusEnd(f: FocusSession): number {
  return f.start + f.minutes * 60_000;
}

/** Minutes de focus déjà faites. */
export function focusElapsed(f: FocusSession, now = Date.now()): number {
  return Math.max(0, Math.min(f.minutes, (now - f.start) / 60_000));
}

export function startFocus(minutes: number, now = Date.now()): void {
  set({ id: `focus-${now}`, start: now, minutes });
}

function commit(f: FocusSession, end: number, stopped: boolean): Report {
  const fact: Fact = { kind: 'focus', id: f.id, start: f.start, end, stopped };
  set(null);
  return catchUp([fact], Math.max(end, Date.now()));
}

/** Arrête le focus : le temps déjà fait compte, rien n'est perdu. */
export function stopFocus(now = Date.now()): Report | null {
  const f = session;
  return f ? commit(f, Math.min(now, focusEnd(f)), true) : null;
}

/** Si le focus est arrivé au bout, l'applique au royaume et renvoie ce qui s'est terminé. */
export function finishFocusIfDone(now = Date.now()): Report | null {
  const f = session;
  if (!f || now < focusEnd(f)) return null;
  return commit(f, focusEnd(f), false);
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useFocus(): FocusSession | null {
  return useSyncExternalStore(subscribe, getFocus);
}
