// L'orage appli fermée, côté appli (étape 4 du lot 1). Le natif vérifie le temps du jour toutes les 15 min :
// présage à la limite, calamités ensuite, « Bloquer 1 h » sur les notifications. Ici : on lui pousse ce
// qu'il doit savoir (la limite, les seuils, les bâtiments touchés par niveau pour écrire « 2 bâtiments touchés »),
// et à chaque ouverture on rejoue ce qu'il a noté : les calamités (racontées ensuite par l'accueil, struck.ts),
// et le focus lancé par « Bloquer 1 h ».

import { useEffect, useRef } from 'react';
import { AppState } from 'react-native';
import { FLOOR_LOSS_LEVEL, Kingdom, MENACE, hitsFor, population } from '@/rules';
import { adoptFocus } from '@/kingdom/focus';
import { catchUp, getKingdom } from '@/kingdom/store';
import { noteStruck } from '@/kingdom/struck';
import { Watch, setWatch, takeStorm } from './index';

/** Les niveaux dont on pousse les bâtiments touchés ; au-delà, le natif garde le dernier. */
const LEVELS = [1, 2, 3, 4, 5];

function watchFor(k: Kingdom, limit: number, quiet: string[]): Watch {
  return {
    limit,
    first: MENACE.firstCalamityAfter,
    every: MENACE.calamityEvery,
    block: MENACE.blockMinutes,
    hits: LEVELS.map((l) => hitsFor(k, l)),
    floors: k.floors,
    floorLevel: FLOOR_LOSS_LEVEL,
    omen: MENACE.omen,
    quiet,
  };
}

/**
 * Rejoue ce que l'orage a laissé : les calamités vont aux règles, puis attendent l'accueil pour être racontées
 * (noteStruck) ; le focus de « Bloquer 1 h » devient le focus en cours (`onFocus` pour l'appliquer s'il est
 * déjà fini). Rend le nombre de frappes rejouées.
 */
export async function pullStorm(onFocus: () => void): Promise<number> {
  const news = await takeStorm();
  if (!news) return 0;
  let struck = 0;
  if (news.facts.length) {
    const before = population(getKingdom());
    const r = catchUp(news.facts);
    noteStruck(r.calamities, before - population(getKingdom()));
    struck = r.calamities.length;
  }
  if (news.focus) {
    adoptFocus({ id: news.focus.id, start: news.focus.start, minutes: news.focus.minutes });
    onFocus();
  }
  return struck;
}

/** À poser une fois, sur l'écran principal, avec le royaume, la limite et les notifications coupées du moment. */
export function useStorm(kingdom: Kingdom, limit: number, quiet: string[], onFocus: () => void): void {
  // Les réglages de l'orage changent avec la population (les bâtiments touchés par niveau) : on ne pousse que s'ils changent.
  const watch = JSON.stringify(watchFor(kingdom, limit, quiet));
  useEffect(() => {
    setWatch(JSON.parse(watch) as Watch).catch((e) => console.warn("Réglages de l'orage non transmis", e));
  }, [watch]);

  const focusDone = useRef(onFocus);
  useEffect(() => {
    focusDone.current = onFocus;
  }, [onFocus]);

  useEffect(() => {
    const pull = () =>
      pullStorm(() => focusDone.current())
        .catch((e) => console.warn("Nouvelles de l'orage illisibles", e));
    pull();
    const sub = AppState.addEventListener('change', (s) => {
      if (s === 'active') pull();
    });
    return () => sub.remove();
  }, []);
}
