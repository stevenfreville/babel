// Le blocage pendant un focus, côté appli. Le service natif tourne tant qu'un focus court : il bloque les
// applis suivies jusqu'à la fin du chantier. Si on en ouvre une, il ramène Calamity devant, et l'écran du
// focus dit laquelle attend (useBlocked), avec « Retour » et « Arrêter le chantier ». À la fin, appli fermée,
// il prévient avec le texte écrit ici au lancement (« Ta maison est debout », lot 2).

import { useEffect, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { previewFocus } from '@/rules';
import { focusEnd, getFocus, subscribeFocus } from '@/kingdom/focus';
import { getSettings, subscribeSettings } from '@/kingdom/settings';
import { getKingdom } from '@/kingdom/store';
import { focusDoneNote, siteWhat } from '@/ui/words';
import { t } from '@/i18n';
import { Blocked, onBlocked, setFocusDone, setFocusLive, startFocusGuard, stopFocusGuard, takeBlocked } from './index';

/** Une appli bloquée plus vieille que ça ne s'affiche plus (l'appli a été rouverte bien plus tard). */
const STALE_MS = 2 * 60_000;

let guardKey: string | null = null;
/** la fin du focus que le service garde (0 : aucun) */
let guardEnd = 0;

const warn = (e: unknown) => console.warn('Blocage du focus non transmis', e);

/** Démarre ou arrête le service selon le focus et les applis suivies. `force` : le relance même sans changement. */
function syncGuard(force = false): void {
  const f = getFocus();
  const now = Date.now();
  const end = f ? focusEnd(f) : 0;
  const on = f != null && end > now;
  const tracked = getSettings().apps.length > 0;
  const key = on ? `${f.id}:${end}:${tracked}` : '';
  if (key === guardKey && !force) return;
  guardKey = key;
  if (on) {
    startFocusGuard(f.start, end).catch(warn);
    const after = previewFocus(getKingdom(), f.minutes);
    const note = focusDoneNote(after.report, after.kingdom, tracked);
    setFocusDone(end, note.title, note.text).catch(warn);
    setFocusLive(end, siteWhat(getKingdom()) ?? t('focus.live')).catch(warn);
    guardEnd = end;
  } else {
    // Fini à son heure, le service s'arrête seul et prévient si Calamity n'est pas à l'écran ; arrêté avant,
    // on le coupe tout de suite.
    if (guardEnd === 0 || guardEnd > now) stopFocusGuard().catch(warn);
    guardEnd = 0;
  }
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
