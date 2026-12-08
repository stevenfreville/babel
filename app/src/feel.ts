// Les vibrations (lot 5) : légères, à la pose d'un chantier qui attend, au lancement d'un focus, quand une calamité
// frappe. expo-haptics est chargé à la première vibration : une version installée sans lui ne plante pas, elle ne
// vibre pas.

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
}

/** Un focus qui commence (le chantier se met en route). */
export function feelFocus(): void {
  const h = get();
  h?.impactAsync(h.ImpactFeedbackStyle.Medium).catch(quiet);
}

/** Une calamité qui frappe la cité. */
export function feelStrike(): void {
  const h = get();
  h?.notificationAsync(h.NotificationFeedbackType.Warning).catch(quiet);
}
