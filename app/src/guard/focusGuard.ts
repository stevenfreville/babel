// Le blocage pendant un focus, côté appli. Le service natif tourne tant qu'un focus court et qu'il y a des
// applis suivies : il bloque ces applis jusqu'à la fin du chantier. Si on en ouvre une, il ramène Calamity
// devant, et l'écran du focus dit laquelle attend (useBlocked), avec « Retour » et « Arrêter le chantier ».

import { useEffect, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { focusEnd, getFocus, subscribeFocus } from '@/kingdom/focus';
import { getSettings, subscribeSettings } from '@/kingdom/settings';
import { Blocked, onBlocked, startFocusGuard, stopFocusGuard, takeBlocked } from './index';

/** Une appli bloquée plus vieille que ça ne s'affiche plus (l'appli a été rouverte bien plus tard). */
const STALE_MS = 2 * 60_000;

let guardKey: string | null = null;

/** Démarre ou arrête le service selon le focus et les applis suivies. `force` : le relance même sans changement. */
function syncGuard(force = false): void {
  const f = getFocus();
  const end = f ? focusEnd(f) : 0;
  const on = f != null && end > Date.now() && getSettings().apps.length > 0;
  const key = on ? `${f.id}:${end}` : '';
  if (key === guardKey && !force) return;
  guardKey = key;
  const done = on ? startFocusGuard(f.start, end) : stopFocusGuard();
  done.catch((e) => console.warn('Blocage du focus non transmis', e));
  if (!f) setBlocked(null);
}

let blocked: Blocked | null = null;
const listeners = new Set<() => void>();

function setBlocked(next: Blocked | null): void {
  if (next?.at === blocked?.at) return;
  blocked = next;
  listeners.forEach((l) => l());
}

function show(b: Blocked): void {
  if (getFocus() && Date.now() - b.at < STALE_MS) setBlocked(b);
}

function fetchBlocked(): void {
  takeBlocked()
    .then((b) => b && show(b))
    .catch((e) => console.warn('Appli bloquée illisible', e));
}

/** « Retour » : la carte se ferme, le chantier continue. */
export function dismissBlocked(): void {
  setBlocked(null);
}

/** À poser une fois, sur l'écran principal. */
export function useFocusGuard(): void {
  useEffect(() => {
    syncGuard(true);
    fetchBlocked();
    const offFocus = subscribeFocus(() => syncGuard());
    const offSettings = subscribeSettings(() => syncGuard());
    const offBlocked = onBlocked(show);
    // Au retour dans l'appli : le service a pu être arrêté par Android, et une appli bloquée attend peut-être.
    const sub = AppState.addEventListener('change', (s) => {
      if (s !== 'active') return;
      syncGuard(true);
      fetchBlocked();
    });
    return () => {
      offFocus();
      offSettings();
      offBlocked();
      sub.remove();
    };
  }, []);
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

/** L'appli bloquée à montrer sur l'écran du focus, ou null. */
export function useBlocked(): Blocked | null {
  return useSyncExternalStore(subscribe, () => blocked);
}
