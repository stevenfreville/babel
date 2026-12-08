// La note du store (lot 4) : demandée une seule fois, juste après la fête d'un palier, quand le joueur vient
// de voir sa cité grandir grâce à ses focus. Jamais au premier lancement : les stores ne laissent demander
// que quelques fois par an, et un joueur qui n'a encore rien vécu n'a rien à noter (la leçon d'Unfried).
// La fenêtre est celle du store : elle peut ne pas s'afficher, rien n'en dépend.

import { getSettings, markReviewAsked } from '@/kingdom/settings';
import { track } from '@/stats';

/** Le temps de revenir sur la cité après la carte du palier, avant la fenêtre du store. */
const SETTLE_MS = 1500;

type StoreReview = typeof import('expo-store-review');

/** Chargé au moment de demander : une version installée sans le module natif ne plante pas. */
function storeReview(): StoreReview | null {
  try {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('expo-store-review') as StoreReview;
  } catch {
    return null;
  }
}

/** Panneau de test : la fenêtre du store tout de suite, sans regarder si on l'a déjà demandée. */
export async function reviewNow(): Promise<string> {
  const sr = storeReview();
  if (!sr) return 'Module natif absent : réinstaller la version de test';
  if (!(await sr.isAvailableAsync())) return 'Le store ne propose pas de note ici';
  await sr.requestReview();
  return 'Note demandée (elle ne s’affiche que pour une appli installée depuis le store)';
}

/** Après la fête d'un palier : la note du store, si on ne l'a jamais demandée. */
export function askReviewOnce(): void {
  if (getSettings().reviewAsked) return;
  setTimeout(() => {
    const sr = storeReview();
    if (!sr || getSettings().reviewAsked) return;
    sr.isAvailableAsync()
      .then((ok) => {
        if (!ok) return;
        markReviewAsked();
        track('review_asked');
        return sr.requestReview();
      })
      .catch((e) => console.warn('Note du store indisponible', e));
  }, SETTLE_MS);
}
