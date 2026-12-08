// Les réglages du joueur : les applis suivies (comptées pour l'orage, bloquées pendant le focus), la
// limite du jour, le premier lancement déjà fait et les premières fois déjà expliquées, les notifications
// coupées, les statistiques, les outils de test montrés et la note du store déjà demandée. Gardés dans un
// fichier, à part du royaume : ce sont des choix, pas l'état du jeu.

import { useEffect, useState, useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';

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
  /** les outils de test montrés, après 7 touchers sur la version */
  devTools?: boolean;
  /** la note du store déjà demandée : une seule fois, après la fête d'un palier */
  reviewAsked?: boolean;
}

/** Les notifications qu'on peut couper une à une : le signe sans bruit, les calamités, les chantiers finis. */
export type NotifKind = 'signes' | 'calamites' | 'chantiers';

/** Les premières fois qu'une bulle explique, une seule fois chacune (lot 3, tutoriel C). */
export type FirstTime = 'chantier' | 'amelioration' | 'presage' | 'palier';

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
  listeners.forEach((l) => l());
}

export function getSettings(): Settings {
  return settings;
}

export function setLimit(limit: number): void {
  if (limit !== settings.limit) publish({ ...settings, limit });
}

/** Ajoute ou retire une appli des applis suivies. */
export function toggleApp(app: TrackedApp): void {
  const on = settings.apps.some((a) => a.pkg === app.pkg);
  const apps = on ? settings.apps.filter((a) => a.pkg !== app.pkg) : [...settings.apps, app];
  publish({ ...settings, apps });
}

/** Allume ou coupe un type de notification (le natif le lit dans les réglages de l'orage). */
export function setNotif(kind: NotifKind, on: boolean): void {
  const quiet = (settings.quiet ?? []).filter((k) => k !== kind);
  publish({ ...settings, quiet: on ? quiet : [...quiet, kind] });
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
