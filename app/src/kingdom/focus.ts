// La session de focus en cours : quand elle a commencé et pour combien de minutes.
// Gardée dans un fichier, pour qu'un focus lancé puis appli fermée compte quand même.
// À la fin (ou si on arrête), elle devient un fait 'focus' que les règles appliquent au royaume.
//
// Pendant le focus, les applis suivies sont bloquées par le service natif (src/guard/focusGuard.ts).

import { useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';
import { Fact, Report, closeSites, hasSite, population } from '@/rules';
import { feelFocus } from '@/feel';
import { track } from '@/stats';
import { noteFinished } from './finished';
import { comeBack, turnAway } from './menace';
import { catchUp, getKingdom, update } from './store';

export interface FocusSession {
  id: string;
  start: number;
  minutes: number;
  /** « Bloquer 1 h » du présage ou d'une calamité : il l'éloigne jusqu'à minuit, sauf si on l'arrête en route */
  calm?: true;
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

/** `calm` : ce blocage éloigne la calamité du jour. */
export function startFocus(minutes: number, calm = false): void {
  const now = Date.now();
  set({ id: `focus-${now}`, start: now, minutes, ...(calm && { calm: true as const }) });
  if (calm) turnAway(now + minutes * 60_000);
  track('focus_started', { minutes });
  feelFocus();
}

function commit(f: FocusSession, end: number, stopped: boolean): Report {
  const fact: Fact = { kind: 'focus', id: f.id, start: f.start, end, stopped };
  const minutes = (end - f.start) / 60_000;
  track(stopped ? 'focus_stopped' : 'focus_finished', { minutes: f.minutes, done_min: Math.round(minutes) });
  const before = population(getKingdom());
  const r = catchUp([fact], Math.max(end, Date.now()));
  // Ce qu'il a terminé compte déjà, mais la cité attend que le joueur pose la dernière brique (finished.ts).
  noteFinished(r, population(getKingdom()) - before, minutes);
  // Oublié seulement une fois compté : si le téléphone tue l'appli entre les deux, il est rejoué à l'ouverture, et le
  // royaume ne le compte pas deux fois (doneFacts).
  set(null);
  if (stopped && f.calm) comeBack();
  return r;
}

/**
 * Un focus lancé hors de l'appli (« Bloquer 1 h » sur une notification de l'orage) : il devient le focus en
 * cours, sauf s'il y en a déjà un. S'il est déjà fini, finishFocusIfDone l'applique ensuite.
 */
export function adoptFocus(f: FocusSession): boolean {
  if (session) return false;
  set(f);
  track('focus_started', { minutes: f.minutes, from: 'notification' });
  track('block_hour', { from: 'notification' });
  return true;
}

/** Arrête le focus : ce qu'il a fini reste, le chantier en cours est annulé et remboursé (Report.refunded). */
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

/**
 * Un chantier sans blocage n'existe pas. Il peut en rester un d'une sauvegarde d'avant le 17 décembre (la file, « Plus
 * tard »), ou d'une appli tuée juste entre le chantier et son blocage : il est annulé, ses matériaux reviennent.
 */
export function closeIdleSites(): void {
  if (!session && hasSite(getKingdom())) update(closeSites);
}

export function subscribeFocus(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useFocus(): FocusSession | null {
  return useSyncExternalStore(subscribeFocus, getFocus);
}
