// Le blocage pendant un focus, côté appli. Le service natif tourne tant qu'un focus court : il bloque les
// applis suivies jusqu'à la fin du chantier. Si on en ouvre une, il ramène Calamity devant, et l'écran du
// focus dit laquelle attend (useBlocked), avec « Retour » et « Arrêter le chantier ». À la fin, appli fermée,
// il prévient avec le texte écrit ici au lancement (« Ta maison est debout », lot 2).
// Sur iPhone, c'est l'écran de blocage d'Apple qui s'affiche, avec les mots poussés ici ; son « Arrêter le
// chantier » lève le blocage tout de suite, et le focus s'arrête au retour dans l'appli (takeStopped).

import { useEffect, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { previewFocus } from '@/rules';
import { focusEnd, getFocus, stopFocus, subscribeFocus } from '@/kingdom/focus';
import { getSettings, subscribeSettings } from '@/kingdom/settings';
import { getKingdom } from '@/kingdom/store';
import { focusDoneNote, siteWhat } from '@/ui/words';
import { hour, t } from '@/i18n';
import {
  Blocked, onBlocked, setFocusDone, setFocusLive, setShieldWords, startFocusGuard, stopFocusGuard, takeBlocked, takeStopped,
} from './index';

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
    // Les mots de l'écran de blocage d'abord : il les lit dès que le blocage tombe.
    setShieldWords({
      title: t('focus.wait', '{app}'),
      titleAny: t('focus.waitAny'),
      sub: `${t('focus.reopens', hour(end), siteWhat(getKingdom()) !== null)} ${t('focus.stopZero')}`,
      back: t('action.back'),
      stop: siteWhat(getKingdom()) !== null ? t('action.stopBuilding') : t('action.stopBlock'),
    })
      .then(() => startFocusGuard(f.start, end))
      .catch(warn);
    const after = previewFocus(getKingdom(), f.minutes);
    const note = focusDoneNote(after.report, after.kingdom, tracked, f.calm);
    setFocusDone(end, note.title, note.text).catch(warn);
    setFocusLive(end, siteWhat(getKingdom()) ?? (f.calm ? t('focus.calm') : t('focus.live'))).catch(warn);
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

/** iPhone : « Arrêter le chantier » touché sur l'écran de blocage, appli fermée. Le chantier en cours repart de zéro. */
function fetchStopped(): Promise<void> {
  return takeStopped()
    .then((at) => {
      const f = getFocus();
      if (at > 0 && f && at > f.start) stopFocus(at);
    })
    .catch((e) => console.warn('Arrêt du chantier illisible', e));
}

/** « Retour » : la carte se ferme, le chantier continue. */
export function dismissBlocked(): void {
  setBlocked(null);
}

/** À poser une fois, sur l'écran principal. */
export function useFocusGuard(): void {
  useEffect(() => {
    // L'arrêt d'abord : sinon le blocage repartirait pour un focus déjà arrêté.
    void fetchStopped().then(() => syncGuard(true));
    fetchBlocked();
    const offFocus = subscribeFocus(() => syncGuard());
    const offSettings = subscribeSettings(() => syncGuard());
    const offBlocked = onBlocked(show);
    // Au retour dans l'appli : le service a pu être arrêté par Android, et une appli bloquée attend peut-être.
    const sub = AppState.addEventListener('change', (s) => {
      if (s !== 'active') return;
      void fetchStopped().then(() => syncGuard(true));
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
