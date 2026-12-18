// Le scroll du jour, en minutes d'applis suivies, et la limite choisie dans les réglages.
// Les minutes viennent du compteur natif (calamity-guard, le journal d'usage d'Android, depuis minuit) :
// relu à l'ouverture, au retour dans l'appli et toutes les 30 s tant qu'elle est ouverte.
// Le panneau de test ajoute ou retire des minutes par-dessus (`extra`), pour essayer l'orage sans scroller.

import { useEffect, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { setCalm, setTracked, setTrackedNext, startCounting, usageToday } from '@/guard';
import { MENACE } from '@/rules';
import { getSettings, subscribeSettings } from './settings';

export interface Menace {
  /** minutes d'applis suivies aujourd'hui (plus celles du panneau de test) */
  minutes: number;
  limit: number;
  /** vrai quand le compteur du téléphone compte vraiment (module natif et accès à l'usage) */
  counted: boolean;
  /** de combien de minutes d'applis le présage est venu en retard (menacePhase) */
  late: number;
  /** « Bloquer 1 h » a éloigné la calamité : plus rien jusqu'à minuit */
  calm: boolean;
}

const REFRESH_MS = 30_000;

let real = 0;
let extra = 0;
let counted = false;
let late = 0;
let calm = false;
/** le jour du dernier relevé : à minuit, la calamité écartée la veille ne compte plus */
let day = '';
let menace: Menace = { minutes: 0, limit: getSettings().limit, counted, late, calm };
const listeners = new Set<() => void>();

function publish(): void {
  const next: Menace = { minutes: Math.max(0, real + extra), limit: getSettings().limit, counted, late, calm };
  if ((Object.keys(next) as (keyof Menace)[]).every((k) => next[k] === menace[k])) return;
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
      if (r.date !== day) {
        day = r.date;
        calm = false;
      }
      // Des minutes ajoutées par le panneau de test : le natif ne les connaît pas, il ne sait rien de cet orage-là.
      if (!extra) {
        late = Math.ceil(r.late ?? 0);
        calm = r.calm ?? calm;
      }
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

/** La mise en place est faite : le premier lancement fini, et des applis choisies. Tout compte à partir de là. */
const isSet = () => getSettings().introDone === true && getSettings().apps.length > 0;
let wasSet = isSet();

subscribeSettings(() => {
  pushApps();
  if (isSet() && !wasSet) {
    startCounting().then(refreshMenace).catch((e) => console.warn('Début du compte non transmis', e));
  }
  wasSet = isSet();
  publish();
});
pushApps();

/** « Bloquer 1 h » : la calamité du jour s'éloigne, le temps d'un blocage qui finit à `end`, et ne revient plus. */
export function turnAway(end: number): void {
  calm = true;
  publish();
  setCalm(end).then(refreshMenace).catch((e) => console.warn('Accalmie non transmise', e));
}

/** Ce blocage-là arrêté en route : elle revient. */
export function comeBack(): void {
  calm = false;
  publish();
  setCalm(0).then(refreshMenace).catch((e) => console.warn('Retour de la calamité non transmis', e));
}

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

/** Panneau de test : un autre orage commence, l'accalmie et le retard du vrai ne comptent pas pour lui. */
function fresh(): void {
  calm = false;
  late = 0;
}

/** Panneau de test : des minutes de scroll en plus, par-dessus le vrai compteur. */
export function addScrollMinutes(n: number): void {
  extra += n;
  fresh();
  publish();
}

/** Panneau de test : le compteur affiché repart de zéro (le vrai continue de compter dessous). */
export function resetScroll(): void {
  extra = -real;
  fresh();
  publish();
}

/** Panneau de test : le compteur affiché passe à `n` minutes, pour sauter d'une phase de la calamité à l'autre. */
export function setScrollMinutes(n: number): void {
  extra = n - real;
  fresh();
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
