// Les textes de l'appli dans la langue du téléphone : le français s'il est en français, l'anglais sinon.
// Une table par langue (fr.ts, la référence, et en.ts), une clé par texte, et t() pour les lire :
//   t('action.back')                  « Retour » / « Back »
//   t('apps.tracked', 3)              « 3 applis suivies » / « 3 tracked apps »
// Les clés et leurs paramètres sont typés : une clé absente d'une langue ne compile pas.
// La langue est posée au démarrage par device.ts (expo-localization) ; ce fichier ne dépend pas de React
// Native, pour que les tests puissent lire les textes (setLang).
// Côté Android, les notifications et le widget ont leurs textes dans les ressources du module
// (modules/calamity-guard/.../res/values et values-fr), choisis par Android avec la même règle.

import { en } from './en';
import { fr, type Strings } from './fr';

export type Lang = 'en' | 'fr';

const TABLES: Record<Lang, Strings> = { en, fr };

let current: Lang = 'en';
/** l'heure sur 24 h (« 14:45 ») ou sur 12 h (« 2:45 PM »), comme le téléphone ; en français, toujours « 14 h 45 » */
let clock24 = false;

export function setLang(lang: Lang, uses24hourClock = clock24): void {
  current = lang;
  clock24 = uses24hourClock;
}

export const lang = (): Lang => current;

/**
 * La première langue du téléphone que l'appli connaît : [allemand, français] donne le français, comme les
 * ressources d'Android ; aucune connue, l'anglais.
 */
export function pickLang(codes: readonly (string | null | undefined)[]): Lang {
  for (const c of codes) {
    if (c === 'fr') return 'fr';
    if (c === 'en') return 'en';
  }
  return 'en';
}

export type Key = keyof Strings;
/** Les clés d'un texte simple, sans paramètre. */
export type TextKey = { [K in Key]: Strings[K] extends string ? K : never }[Key];
type Args<K extends Key> = Strings[K] extends (...a: infer A) => string ? A : [];

/** Le texte de `key` dans la langue du téléphone. */
export function t<K extends Key>(key: K, ...args: Args<K>): string {
  const v: unknown = TABLES[current][key];
  return typeof v === 'function' ? (v as (...a: unknown[]) => string)(...args) : (v as string);
}

/** L'heure : « 22 h 40 » en français ; « 10:40 PM » ou « 22:40 » en anglais, selon le téléphone. */
export function hour(ms: number): string {
  const d = new Date(ms);
  const mm = String(d.getMinutes()).padStart(2, '0');
  if (current === 'fr') return `${d.getHours()} h ${mm}`;
  if (clock24) return `${String(d.getHours()).padStart(2, '0')}:${mm}`;
  const h = d.getHours() % 12 || 12;
  return `${h}:${mm} ${d.getHours() < 12 ? 'AM' : 'PM'}`;
}

/** Le jour et le mois : « 16 décembre », « December 16 ». */
export function dayMonth(ms: number): string {
  return new Date(ms).toLocaleDateString(current === 'fr' ? 'fr-FR' : 'en-US', { day: 'numeric', month: 'long' });
}
