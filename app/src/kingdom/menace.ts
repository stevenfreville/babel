// Le scroll du jour, en minutes d'applis suivies, et la limite choisie dans les réglages.
// Les minutes viennent du compteur natif (calamity-guard, le journal d'usage d'Android, depuis minuit) :
// relu à l'ouverture, au retour dans l'appli et toutes les 30 s tant qu'elle est ouverte.
// Le panneau de test ajoute ou retire des minutes par-dessus (`extra`), pour essayer l'orage sans scroller.

import { useEffect, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { setTracked, setTrackedNext, usageToday } from '@/guard';
import { MENACE } from '@/rules';
import { getSettings, subscribeSettings } from './settings';

export interface Menace {
  /** minutes d'applis suivies aujourd'hui (plus celles du panneau de test) */
  minutes: number;
  limit: number;
  /** vrai quand le compteur du téléphone compte vraiment (module natif et accès à l'usage) */
  counted: boolean;
}

const REFRESH_MS = 30_000;

let real = 0;
let extra = 0;
let counted = false;
let menace: Menace = { minutes: 0, limit: getSettings().limit, counted };
const listeners = new Set<() => void>();

function publish(): void {
  const next: Menace = { minutes: Math.max(0, real + extra), limit: getSettings().limit, counted };
  if (next.minutes === menace.minutes && next.limit === menace.limit && next.counted === menace.counted) return;
  menace = next;
  listeners.forEach((l) => l());
}

/** Relit le compteur du téléphone. */
export async function refreshMenace(): Promise<void> {
  try {
    const r = await usageToday();
    if (r) {
      real = Math.floor(r.seconds / 60);
      counted = r.granted;
    }
  } catch (e) {
    console.warn('Compteur du jour illisible', e);
  }
  publish();
}

// Les applis suivies vont au natif à chaque changement (et une fois au lancement), puis on recompte. Celles de
// demain aussi : le natif bascule seul à minuit, même appli fermée.
let pushedApps: string | null = null; // null : rien d'envoyé encore, même une liste vide part au démarrage
function pushApps(): void {
  const { apps, next } = getSettings();
  const pkgs = apps.map((a) => a.pkg);
  const nextPkgs = next?.apps?.map((a) => a.pkg) ?? [];
  const from = next?.apps ? next.from : 0;
  const key = `${pkgs.join(',')}|${nextPkgs.join(',')}@${from}`;
  if (key === pushedApps) return;
  pushedApps = key;
  setTracked(pkgs)
    .then(() => setTrackedNext(nextPkgs, from))
    .then(refreshMenace)
    .catch((e) => console.warn('Applis suivies non transmises', e));
}

subscribeSettings(() => {
  pushApps();
  publish();
});
pushApps();

/**
 * L'orage dans le ciel, de 0 à 1 : rien avant la moitié de la limite, 0,6 à la limite (le présage),
 * puis il fonce jusqu'à 1 en 40 min de plus (la première calamité tombe 10 min après la limite).
 */
export function menaceLevel(minutes: number, limit: number): number {
  if (limit <= 0) return 0;
  const start = limit * MENACE.skyDark;
  if (minutes <= start) return 0;
  if (minutes <= limit) return (0.6 * (minutes - start)) / (limit - start);
  const after = MENACE.firstCalamityAfter + MENACE.calamityEvery;
  return Math.min(1, 0.6 + (0.4 * (minutes - limit)) / after);
}

export function getMenace(): Menace {
  return menace;
}

/** Panneau de test : des minutes de scroll en plus, par-dessus le vrai compteur. */
export function addScrollMinutes(n: number): void {
  extra += n;
  publish();
}

/** Panneau de test : le compteur affiché repart de zéro (le vrai continue de compter dessous). */
export function resetScroll(): void {
  extra = -real;
  publish();
}

/** Panneau de test : le compteur affiché passe à `n` minutes, pour sauter d'une phase de la calamité à l'autre. */
export function setScrollMinutes(n: number): void {
  extra = n - real;
  publish();
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useMenace(): Menace {
  return useSyncExternalStore(subscribe, getMenace);
}

/** À monter une fois (l'accueil) : relit le compteur au retour dans l'appli et toutes les 30 s. */
export function useMenaceWatch(): void {
  useEffect(() => {
    void refreshMenace();
    const timer = setInterval(() => {
      if (AppState.currentState === 'active') void refreshMenace();
    }, REFRESH_MS);
    const sub = AppState.addEventListener('change', (s) => {
      if (s === 'active') void refreshMenace();
    });
    return () => {
      clearInterval(timer);
      sub.remove();
    };
  }, []);
}
