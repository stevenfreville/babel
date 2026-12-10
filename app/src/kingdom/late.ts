// La dernière brique (proposition A, choisie le 10 décembre ; docs/derniere-brique.md) : ce qu'un focus a terminé
// compte tout de suite (habitants, revenus), mais la cité le montre encore dans son échafaudage, jusqu'à ce que le
// joueur vienne poser la dernière brique. Ici, les règles sans fichier ni écran : ce qui attend, et dans quel ordre.

import { BUILDINGS, Done, Kingdom, building } from '../rules';

/** Les chantiers finis qui attendent leur dernière brique. */
export interface Late {
  done: Done[];
  /** les habitants gagnés par ces chantiers, pas encore annoncés en haut de l'accueil */
  pop: number;
  /** les minutes de focus qui les ont finis */
  minutes: number;
  /** le palier atteint en même temps : sa fête passe après la brique */
  tier?: number;
}

export const NOTHING_LATE: Late = { done: [], pop: 0, minutes: 0 };

/** Une scène par chantier, trois au plus : les suivants (des réparations, le plus souvent) s'ouvrent avec la dernière. */
export const SCENES_MAX = 3;

/** Ce qui attendait déjà, plus ce qu'un focus vient de finir. */
export function addLate(late: Late, done: readonly Done[], pop: number, minutes: number, tier?: number): Late {
  if (!done.length) return late;
  const reached = tier ?? late.tier;
  return {
    done: [...late.done, ...done],
    pop: late.pop + Math.max(0, pop),
    minutes: late.minutes + Math.max(0, Math.round(minutes)),
    ...(reached !== undefined && { tier: reached }),
  };
}

export function sameDone(a: Done, b: Done): boolean {
  return a.kind === 'building' ? b.kind === 'building' && a.id === b.id : b.kind === 'floor' && a.floors === b.floors;
}

/** Encore debout : une calamité a pu passer entre la fin du focus et le retour du joueur. */
export function stillUp(k: Kingdom, d: Done): boolean {
  return d.kind === 'floor' ? d.floors <= k.floors : building(k, d.id)?.state === 'built';
}

/** Une petite fin : un jardin, une réparation. La scène dure 2 s, sans palme. */
export function isSmall(k: Kingdom, d: Done): boolean {
  return d.kind === 'building' && (d.repair || building(k, d.id)?.type === 'garden');
}

/** Ce qu'on raconte, le plus grand d'abord : les étages de bas en haut, puis les bâtiments (les plus longs en tête), puis les petites fins. */
export function sceneOrder(k: Kingdom, done: readonly Done[]): Done[] {
  const weight = (d: Done): number => {
    if (d.kind === 'floor') return 1e6 - d.floors;
    const type = building(k, d.id)?.type;
    return (isSmall(k, d) ? 0 : 1000) + (type ? BUILDINGS[type].focusMin : 0);
  };
  return done.filter((d) => stillUp(k, d)).sort((a, b) => weight(b) - weight(a));
}
