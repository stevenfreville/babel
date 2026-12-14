// Les vibrations (lot 5) : légères, à la pose d'un chantier qui attend, au lancement d'un focus, quand une calamité
// frappe, l'anneau d'or qui se pose, et la dernière brique d'un chantier fini. expo-haptics est chargé à la première
// vibration : une version installée sans lui ne plante pas, elle ne vibre pas.
//
// Les gestes s'entendent aussi (pose, blocage, anneau) : le son joue dans la cité, qui se tait si « Sons » est coupé
// dans Réglages. La frappe et la dernière brique ont leur son dans leur scène (game/scripts/strike.gd, finish.gd).

import { citySound } from '@/city/godot';

type Haptics = typeof import('expo-haptics');

let haptics: Haptics | null | undefined;

function get(): Haptics | null {
  if (haptics === undefined) {
    try {
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      haptics = require('expo-haptics') as Haptics;
    } catch {
      haptics = null;
    }
  }
  return haptics;
}

const quiet = () => {};

/** Un chantier posé, en attente du prochain focus. */
export function feelPlace(): void {
  const h = get();
  h?.impactAsync(h.ImpactFeedbackStyle.Light).catch(quiet);
  citySound('pose').catch(quiet);
}

/** Un focus qui commence (le chantier se met en route). */
export function feelFocus(): void {
  const h = get();
  h?.impactAsync(h.ImpactFeedbackStyle.Medium).catch(quiet);
  citySound('blocage').catch(quiet);
}

/** L'anneau d'or se pose à sa place (ui/kit/Travel.tsx) : à peine un frôlement. */
export function feelRing(): void {
  const h = get();
  h?.impactAsync(h.ImpactFeedbackStyle.Soft).catch(quiet);
  citySound('anneau').catch(quiet);
}

/** Une calamité qui frappe la cité. */
export function feelStrike(): void {
  const h = get();
  h?.notificationAsync(h.NotificationFeedbackType.Warning).catch(quiet);
}

/** Le doigt tient la dernière brique : de petits coups, de plus en plus francs. `k` : l'avancée, de 0 à 1. */
export function feelHold(k: number): void {
  const h = get();
  if (!h) return;
  (k < 0.35 ? h.selectionAsync() : h.impactAsync(k < 0.75 ? h.ImpactFeedbackStyle.Light : h.ImpactFeedbackStyle.Medium)).catch(quiet);
}

/** La brique est posée : un coup sec. */
export function feelLaid(): void {
  const h = get();
  h?.impactAsync(h.ImpactFeedbackStyle.Heavy).catch(quiet);
}
