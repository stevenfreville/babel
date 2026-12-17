// Les réglages du joueur : les applis suivies (comptées pour l'orage, bloquées pendant le focus), la
// limite du jour (les deux ne changent qu'à minuit, voir tomorrow.ts), le premier lancement déjà fait et les premières fois déjà expliquées, les notifications
// coupées, les statistiques, les outils de test montrés et la note du store déjà demandée. Gardés dans un
// fichier, à part du royaume : ce sont des choix, pas l'état du jeu.

import { useEffect, useState, useSyncExternalStore } from 'react';
import { AppState } from 'react-native';
import { File, Paths } from 'expo-file-system';
import { type Tomorrow, applyDue, appsTomorrow, changeRules } from './tomorrow';

export { appsTomorrow } from './tomorrow';
export type { Tomorrow } from './tomorrow';

export interface TrackedApp {
  pkg: string;
  name: string;
}

export interface Settings {
  v: 1;
  apps: TrackedApp[];
  /** la limite du jour, en minutes d'applis suivies */
  limit: number;
  /** le premier lancement est fait (lot 3) : la promesse, les applis, la limite, les autorisations */
  introDone?: boolean;
  /** les premières fois déjà expliquées par une bulle (tutoriel C) */
  seen?: FirstTime[];
  /** les notifications coupées dans Réglages (lot 4) ; toutes allumées par défaut */
  quiet?: NotifKind[];
  /** les statistiques anonymes coupées (Confidentialité) */
  noStats?: boolean;
  /** les sons de la cité coupés (Réglages) ; allumés par défaut */
  mute?: boolean;
  /** la musique de la cité, à part des sons (Réglages) ; absente : allumée, sauf si les sons sont coupés */
  music?: boolean;
  /** les outils de test montrés, après 7 touchers sur la version */
  devTools?: boolean;
  /** la note du store déjà demandée : une seule fois, après la fête d'un palier */
  reviewAsked?: boolean;
  /** la limite et les applis choisies pour demain, en attendant minuit (voir `changeRules`) */
  next?: Tomorrow;
  /** la cité en fond de l'écran verrouillé (lot 6) ; coupé par défaut, c'est le fond du joueur */
  lockCity?: boolean;
  /** Calamity+ tel que Google Play l'a dit la dernière fois (src/plus.ts) : sert hors ligne */
  plus?: PlusCache;
  /** les moments de vente déjà montrés, une fois chacun (docs/pret-a-sortir.md, « Les moments de vente ») */
  plusSeen?: PlusMoment[];
  /** panneau de test : Calamity+ forcé (vrai) ou retiré (faux), quoi que dise Google Play */
  plusDev?: boolean;
}

/** L'abonnement : actif ou non, la formule, la fin de l'essai ou de la période (ms), le renouvellement. */
export interface PlusCache {
  active: boolean;
  plan?: 'annual' | 'monthly' | 'lifetime';
  /** fin de l'essai gratuit, s'il est en cours */
  trialEnd?: number;
  /** fin de la période payée (absente pour l'achat à vie) */
  until?: number;
  renews?: boolean;
  /** identifiant du produit Google Play, pour ouvrir sa page d'abonnement */
  product?: string;
}

/** Les moments où l'écran de Calamity+ s'ouvre de lui-même : la première maison debout, le seuil de la Ville. */
export type PlusMoment = 'house' | 'ville';

/** Les notifications qu'on peut couper une à une : le signe sans bruit, les calamités, les chantiers finis. */
export type NotifKind = 'signes' | 'calamites' | 'chantiers';

/** Les premières fois qu'une bulle explique, une seule fois chacune (lot 3, tutoriel C). */
export type FirstTime = 'chantier' | 'evolution' | 'niveau' | 'presage' | 'palier';

/** Les limites qu'on peut choisir, en minutes. */
export const LIMITS = [30, 60, 90, 120] as const;

const DEFAULT: Settings = { v: 1, apps: [], limit: 60 };
const FILE_NAME = 'settings.json';

let settings: Settings = load();
const listeners = new Set<() => void>();

function load(): Settings {
  try {
    const f = new File(Paths.document, FILE_NAME);
    if (f.exists) {
      const s = JSON.parse(f.textSync()) as Settings;
      if (s.v === 1) return s;
    }
  } catch (e) {
    console.warn('Réglages illisibles, on repart des réglages de départ', e);
  }
  return DEFAULT;
}

/** Écrit à côté puis remplace, comme le royaume. */
function write(s: Settings): void {
  const tmp = new File(Paths.document, 'settings.tmp.json');
  tmp.writeSync(JSON.stringify(s));
  tmp.moveSync(new File(Paths.document, FILE_NAME), { overwrite: true });
}

function publish(next: Settings): void {
  settings = next;
  write(next);
  armMidnight();
  listeners.forEach((l) => l());
}

export function getSettings(): Settings {
  return settings;
}

/** Choisit la limite : pour demain, sauf pendant la mise en place (`changeRules`). */
export function setLimit(limit: number): void {
  publishIfChanged(changeRules(settings, { limit }, Date.now()));
}

/** Ajoute ou retire une appli des applis suivies de demain (tout de suite pendant la mise en place). */
export function toggleApp(app: TrackedApp): void {
  const base = appsTomorrow(applyDue(settings, Date.now()));
  const on = base.some((a) => a.pkg === app.pkg);
  const apps = on ? base.filter((a) => a.pkg !== app.pkg) : [...base, app];
  publishIfChanged(changeRules(settings, { apps }, Date.now()));
}

/** iPhone : tout le choix du sélecteur d'Apple d'un coup, pour demain (tout de suite pendant la mise en place). */
export function setApps(apps: TrackedApp[]): void {
  publishIfChanged(changeRules(settings, { apps }, Date.now()));
}

function publishIfChanged(next: Settings): void {
  if (JSON.stringify(next) !== JSON.stringify(settings)) publish(next);
}

/** Minuit passé : les réglages de demain deviennent ceux du jour. */
function promote(now = Date.now()): void {
  const next = applyDue(settings, now);
  if (next !== settings) publish(next);
  else armMidnight();
}

/** Panneau de test : la limite et les applis de demain tout de suite, sans attendre minuit. */
export function promoteNow(): boolean {
  if (!settings.next) return false;
  promote(Infinity);
  return true;
}

// Le passage de minuit, appli ouverte : un minuteur (relancé au plus toutes les heures, il ne compte pas
// quand le téléphone dort), et le retour dans l'appli.
const HOUR_MS = 3_600_000;
let midnightTimer: ReturnType<typeof setTimeout> | null = null;

function armMidnight(): void {
  if (midnightTimer) clearTimeout(midnightTimer);
  midnightTimer = null;
  if (!settings.next) return;
  const wait = Math.max(0, settings.next.from - Date.now()) + 1000;
  midnightTimer = setTimeout(() => promote(), Math.min(wait, HOUR_MS));
}

/** Allume ou coupe un type de notification (le natif le lit dans les réglages de l'orage). */
export function setNotif(kind: NotifKind, on: boolean): void {
  const quiet = (settings.quiet ?? []).filter((k) => k !== kind);
  publish({ ...settings, quiet: on ? quiet : [...quiet, kind] });
}

/** La cité en fond de l'écran verrouillé, allumée ou coupée dans Réglages (le natif suit : guard.setLockCity). */
export function setLockCityOn(on: boolean): void {
  if (on === !!settings.lockCity) return;
  const { lockCity: _off, ...rest } = settings;
  publish(on ? { ...rest, lockCity: true } : rest);
}

/** Les sons de la cité, allumés par défaut, coupés dans Réglages (la cité suit : citySounds, dans app/index.tsx). */
export function setSoundsOn(on: boolean): void {
  if (on === !settings.mute) return;
  // Le choix de la musique est écrit noir sur blanc : couper les sons ne la coupe pas, les rallumer ne la rallume pas.
  const { mute: _off, ...rest } = { ...settings, music: musicOn(settings) };
  publish(on ? rest : { ...rest, mute: true });
}

/** La musique de la cité est-elle allumée ? Qui avait coupé les sons avant qu'elle existe ne l'entend pas arriver. */
export function musicOn(s: Settings): boolean {
  return s.music ?? !s.mute;
}

/** La musique de la cité, allumée ou coupée dans Réglages (la cité suit : cityMusic, dans app/index.tsx). */
export function setMusicOn(on: boolean): void {
  if (on !== musicOn(settings)) publish({ ...settings, music: on });
}

/** Les statistiques anonymes, allumées par défaut, coupées depuis Confidentialité. */
export function setStatsOn(on: boolean): void {
  if (on === !settings.noStats) return;
  const { noStats: _off, ...rest } = settings;
  publish(on ? rest : { ...rest, noStats: true });
}

/** Les 7 touchers sur la version : les outils de test apparaissent dans Réglages, pour de bon. */
export function showDevTools(): void {
  if (!settings.devTools) publish({ ...settings, devTools: true });
}

/** La note du store a été demandée : on ne la redemandera plus. */
export function markReviewAsked(): void {
  if (!settings.reviewAsked) publish({ ...settings, reviewAsked: true });
}

/** Calamity+ selon Google Play (src/plus.ts). */
export function setPlusCache(plus: PlusCache): void {
  publishIfChanged({ ...settings, plus });
}

/** Ce moment de vente a eu lieu : il ne reviendra pas. */
export function markPlusSeen(moment: PlusMoment): void {
  if (!settings.plusSeen?.includes(moment)) publish({ ...settings, plusSeen: [...(settings.plusSeen ?? []), moment] });
}

/** Panneau de test : forcer Calamity+ (vrai), le retirer (faux), ou revenir à Google Play (null). */
export function setPlusDev(on: boolean | null): void {
  const { plusDev: _dev, ...rest } = settings;
  publish(on === null ? rest : { ...rest, plusDev: on });
}

/** Panneau de test : revoir les moments de vente. */
export function replayPlusMoments(): void {
  const { plusSeen: _seen, ...rest } = settings;
  publish(rest);
}

/** Le premier lancement est fini : il ne reviendra pas. */
export function finishIntro(): void {
  if (!settings.introDone) publish({ ...settings, introDone: true });
}

/** Panneau de test : revoir le premier lancement, et les bulles des premières fois. */
export function replayIntro(): void {
  const { introDone: _done, seen: _seen, ...rest } = settings;
  publish(rest);
}

function markSeen(key: FirstTime): void {
  if (!settings.seen?.includes(key)) publish({ ...settings, seen: [...(settings.seen ?? []), key] });
}

/**
 * La bulle d'une première fois : vraie tant que ce panneau reste ouvert, si on ne l'avait encore jamais vue.
 * Elle compte comme vue dès qu'elle s'affiche (`when`) ; on ne la reverra plus.
 */
export function useFirstTime(key: FirstTime, when = true): boolean {
  const [first] = useState(() => !settings.seen?.includes(key));
  const show = first && when;
  useEffect(() => {
    if (show) markSeen(key);
  }, [show, key]);
  return show;
}

export function subscribeSettings(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useSettings(): Settings {
  return useSyncExternalStore(subscribeSettings, getSettings);
}

// Au lancement, un minuit passé appli fermée ; puis à chaque retour dans l'appli.
promote();
AppState.addEventListener('change', (state) => {
  if (state === 'active') promote();
});
