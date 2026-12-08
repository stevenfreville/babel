// Le scroll du jour, en minutes d'applis suivies, et la limite choisie.
// Étape 1 : une valeur en mémoire qu'on règle depuis le panneau Dev. À l'étape 3, le service natif
// compte les vraies minutes et cette valeur vient de lui.

import { useSyncExternalStore } from 'react';

export interface Menace {
  minutes: number;
  limit: number;
}

let menace: Menace = { minutes: 0, limit: 60 };
const listeners = new Set<() => void>();

export function getMenace(): Menace {
  return menace;
}

export function addScrollMinutes(n: number): void {
  menace = { ...menace, minutes: Math.max(0, menace.minutes + n) };
  listeners.forEach((l) => l());
}

export function resetScroll(): void {
  menace = { ...menace, minutes: 0 };
  listeners.forEach((l) => l());
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useMenace(): Menace {
  return useSyncExternalStore(subscribe, getMenace);
}
