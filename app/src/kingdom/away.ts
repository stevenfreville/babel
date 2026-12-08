// Le message « Pendant ton absence » (maquette B, choisie le 8 décembre) : quand on quitte l'appli, on note
// l'heure et les matières ; au retour, la différence dit ce que la cité a produit sans nous. Gardé dans un petit
// fichier à part du royaume, pour qu'une ouverture à froid (l'appli tuée en arrière-plan) le retrouve aussi.

import { File, Paths } from 'expo-file-system';
import { Kingdom, MATERIALS, Material } from '@/rules';

const FILE_NAME = 'away.json';
/** Plus court, on est juste allé voir une notification : pas de message. */
const AWAY_MIN_MS = 30 * 60_000;

/** Ce que la cité a produit pendant l'absence, en unités entières, sans les matières restées à zéro. */
export type AwayGain = Partial<Record<Material, number>>;

interface Left {
  at: number;
  res: Record<Material, number>;
}

/** On quitte l'appli : l'heure et les matières du moment. */
export function noteLeaving(k: Kingdom, now = Date.now()): void {
  try {
    const left: Left = { at: now, res: k.res };
    new File(Paths.document, FILE_NAME).writeSync(JSON.stringify(left));
  } catch (e) {
    console.warn('Absence non notée', e);
  }
}

/**
 * Au retour, après le rattrapage du revenu : ce qui a poussé depuis le départ, ou null si l'absence est courte
 * ou si rien n'a poussé. La note est oubliée : le message ne se montre qu'une fois.
 */
export function takeAwayGain(k: Kingdom, now = Date.now()): AwayGain | null {
  let left: Left;
  try {
    const f = new File(Paths.document, FILE_NAME);
    if (!f.exists) return null;
    left = JSON.parse(f.textSync()) as Left;
    f.delete();
  } catch (e) {
    console.warn('Absence illisible', e);
    return null;
  }
  return awayGain(left, k, now);
}

/** La différence, à part pour qu'elle se lise (et se teste) sans fichier. */
export function awayGain(left: Left, k: Kingdom, now: number): AwayGain | null {
  if (now - left.at < AWAY_MIN_MS) return null;
  const gain: AwayGain = {};
  for (const m of MATERIALS) {
    const n = Math.floor(k.res[m]) - Math.floor(left.res[m] ?? 0);
    if (n > 0) gain[m] = n;
  }
  return Object.keys(gain).length ? gain : null;
}
