// Le royaume du joueur : chargé au démarrage, sauvegardé à chaque changement, lu par les écrans.
// Toute modification passe par update(), qui travaille sur une copie puis la sauvegarde.

import { useSyncExternalStore } from 'react';
import { File, Paths } from 'expo-file-system';
import { Fact, Kingdom, Report, advance, newKingdom, settle } from '@/rules';

const FILE = new File(Paths.document, 'kingdom.json');
const TMP_NAME = 'kingdom.tmp.json';
/** La cité telle qu'elle était sur un ancien plan, gardée une fois avant d'être rangée sur les parcelles (settle). */
const OLD_COPY_NAME = {
  grid: 'kingdom-quadrillage.json', fan: 'kingdom-eventail.json', quarters: 'kingdom-quartiers.json', streets: 'kingdom-rues.json',
};

let kingdom: Kingdom = load();
const listeners = new Set<() => void>();

/**
 * Ne remplace jamais une sauvegarde sans la garder. Le 14 décembre, un rechargement à chaud a lancé settle() sur des
 * règles à moitié écrites : l'erreur a été prise pour une sauvegarde illisible, et une cité neuve a écrasé la vraie.
 * - Une sauvegarde lisible que notre code n'arrive pas à ranger : ce n'est pas elle qui est cassée. En version de
 *   test, l'erreur remonte et rien n'est écrit (le rechargement suivant la retrouve). Chez un joueur, elle est mise
 *   de côté avant qu'une cité neuve prenne sa place.
 * - Une sauvegarde illisible : mise de côté elle aussi, puis une cité neuve.
 */
function load(): Kingdom {
  let text: string | undefined;
  let saved: Kingdom | undefined;
  try {
    if (FILE.exists) {
      text = FILE.textSync();
      saved = JSON.parse(text) as Kingdom;
    }
  } catch (e) {
    console.warn('Sauvegarde illisible', e);
    saved = undefined;
  }
  if (saved && saved.v === 1 && text !== undefined) {
    try {
      // Le passage sur les parcelles est un aller simple : on garde la sauvegarde d'avant, à côté, avant tout.
      if (saved.plan !== 'lots') keepCopy(OLD_COPY_NAME[saved.plan ?? 'grid'], text);
      // Sur une copie : si le rangement casse en route, la sauvegarde lue reste entière.
      const k = structuredClone(saved);
      if (settle(k)) write(k);
      return k;
    } catch (e) {
      if (__DEV__) throw e;
      console.warn('Sauvegarde lisible mais impossible à ranger : mise de côté, nouveau royaume', e);
    }
  }
  setAside(text);
  const k = newKingdom(Date.now(), Math.floor(Math.random() * 2 ** 31));
  write(k);
  return k;
}

/** Garde ce texte dans un fichier à côté de la sauvegarde, s'il n'y est pas déjà. */
function keepCopy(name: string, text: string): void {
  try {
    const copy = new File(Paths.document, name);
    if (!copy.exists) copy.writeSync(text);
  } catch (e) {
    console.warn(`Copie ${name} impossible`, e);
  }
}

/** Met de côté la sauvegarde qu'une cité neuve va remplacer : son texte s'il a pu être lu, sinon le fichier lui-même. */
function setAside(text: string | undefined): void {
  const name = `kingdom-ecartee-${new Date().toISOString().replace(/[:.]/g, '-')}.json`;
  if (text !== undefined) {
    keepCopy(name, text);
    return;
  }
  try {
    // Un File neuf : moveSync fait pointer l'objet sur sa destination (voir write).
    const old = new File(Paths.document, 'kingdom.json');
    if (old.exists) old.moveSync(new File(Paths.document, name), { overwrite: true });
  } catch (e) {
    console.warn('Sauvegarde illisible impossible à mettre de côté', e);
  }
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
