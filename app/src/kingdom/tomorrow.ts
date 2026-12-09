// La limite du jour et les applis suivies ne changent qu'à minuit (choix de Steven, 9 décembre) : sinon on
// monterait sa limite, ou on retirerait Instagram, au moment où on a envie de scroller, et l'appli ne servirait
// plus à rien. Ici, les règles pures de ce « demain » ; settings.ts les garde, menace.ts et storm.ts les poussent
// au natif, qui bascule seul à minuit même appli fermée (GuardStore.tracked, Storm.watch).

import type { Settings, TrackedApp } from './settings';

/** Ce qui change à minuit : la limite, les applis suivies, ou les deux. */
export interface Tomorrow {
  /** le minuit où le changement compte, en millisecondes depuis 1970 */
  from: number;
  limit?: number;
  apps?: TrackedApp[];
}

/** La limite et les applis : ce qu'on ne peut pas changer pour le jour même. */
export type Rules = Pick<Settings, 'limit' | 'apps'>;

/** Le prochain minuit, à l'heure du téléphone. */
export function nextMidnight(now: number): number {
  const d = new Date(now);
  return new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime();
}

const samePkgs = (a: TrackedApp[], b: TrackedApp[]) =>
  a.length === b.length && a.every((x) => b.some((y) => y.pkg === x.pkg));

/** Minuit passé, la limite et les applis de demain deviennent celles du jour. */
export function applyDue(s: Settings, now: number): Settings {
  if (!s.next || now < s.next.from) return s;
  const { next, ...rest } = s;
  return { ...rest, limit: next.limit ?? s.limit, apps: next.apps ?? s.apps };
}

/**
 * Un changement de limite ou d'applis ne compte qu'à partir de demain. Pendant le premier lancement, ou tant
 * qu'aucune appli n'est suivie, il compte tout de suite : c'est la mise en place, rien n'est encore compté.
 * Revenir à la valeur du jour annule le changement.
 */
export function changeRules(s: Settings, change: Partial<Rules>, now: number): Settings {
  const cur = applyDue(s, now);
  const { next: pending, ...rest } = cur;
  if (!cur.introDone || cur.apps.length === 0) {
    const left: Tomorrow | undefined = pending && { ...pending };
    if (left && change.limit !== undefined) delete left.limit;
    if (left && change.apps !== undefined) delete left.apps;
    return tidy({ ...rest, ...change, next: left });
  }
  const next: Tomorrow = { ...pending, ...change, from: nextMidnight(now) };
  if (next.limit === cur.limit) delete next.limit;
  if (next.apps && samePkgs(next.apps, cur.apps)) delete next.apps;
  return tidy({ ...rest, next });
}

/** Sans rien à changer demain, plus de `next`. */
function tidy(s: Settings): Settings {
  if (s.next && (s.next.limit !== undefined || s.next.apps !== undefined)) return s;
  const { next: _none, ...rest } = s;
  return rest;
}

/** Les applis suivies telles qu'elles seront demain (celles du jour s'il n'y a aucun changement). */
export function appsTomorrow(s: Settings): TrackedApp[] {
  return s.next?.apps ?? s.apps;
}
