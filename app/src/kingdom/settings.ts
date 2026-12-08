// Les réglages du joueur : les applis suivies (comptées pour l'orage, bloquées pendant le focus) et la
// limite du jour. Gardés dans un fichier, à part du royaume : ce sont des choix, pas l'état du jeu.

import { useSyncExternalStore } from 'react';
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
}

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

export function subscribeSettings(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useSettings(): Settings {
  return useSyncExternalStore(subscribeSettings, getSettings);
}
