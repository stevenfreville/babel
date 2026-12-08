// Le royaume du joueur : chargé au démarrage, sauvegardé à chaque changement, lu par les écrans.
// Toute modification passe par update(), qui travaille sur une copie puis la sauvegarde.

import { useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';
import { Fact, Kingdom, Report, advance, newKingdom, settle } from '@/rules';

const FILE = new File(Paths.document, 'kingdom.json');
const TMP_NAME = 'kingdom.tmp.json';

let kingdom: Kingdom = load();
const listeners = new Set<() => void>();

function load(): Kingdom {
  try {
    if (FILE.exists) {
      const k = JSON.parse(FILE.textSync()) as Kingdom;
      if (k.v === 1) {
        if (settle(k)) write(k);
        return k;
      }
    }
  } catch (e) {
    console.warn('Sauvegarde illisible, nouveau royaume', e);
  }
  const k = newKingdom(Date.now(), Math.floor(Math.random() * 2 ** 31));
  write(k);
  return k;
}

/**
 * Écrit d'abord à côté, puis remplace : une coupure en pleine écriture ne casse pas la sauvegarde.
 * Un File neuf à chaque fois : moveSync fait pointer l'objet sur sa destination, et le même objet
 * réutilisé au tour suivant se déplacerait sur lui-même (plantage au démarrage).
 */
function write(k: Kingdom): void {
  const tmp = new File(Paths.document, TMP_NAME);
  tmp.writeSync(JSON.stringify(k));
  tmp.moveSync(new File(Paths.document, 'kingdom.json'), { overwrite: true });
}

function publish(next: Kingdom): void {
  kingdom = next;
  write(next);
  listeners.forEach((l) => l());
}

export function getKingdom(): Kingdom {
  return kingdom;
}

/** Change le royaume : `fn` reçoit une copie qu'il peut modifier. */
export function update<R>(fn: (k: Kingdom) => R): R {
  const next = structuredClone(kingdom);
  const result = fn(next);
  publish(next);
  return result;
}

/** Fait avancer le royaume jusqu'à maintenant (revenu passif, faits venus du natif). */
export function catchUp(facts: readonly Fact[] = [], now = Date.now()): Report {
  return update((k) => advance(k, facts, now));
}

/** Repart de zéro (debug). */
export function resetKingdom(): void {
  publish(newKingdom(Date.now(), Math.floor(Math.random() * 2 ** 31)));
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useKingdom(): Kingdom {
  return useSyncExternalStore(subscribe, getKingdom);
}
