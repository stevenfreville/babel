// Les statistiques anonymes et les plantages (lot 4, comme Unfried) : PostHog, projet « Calamity », et Crashlytics
// (projet Firebase calamity-cite, réglé par app/firebase.json).
// Anonymes : un identifiant tiré au hasard par PostHog, ni nom ni liste d'applis (seulement leur nombre).
// Les plantages vont aux deux : erreurs JS, et ceux du Kotlin et de Godot (NDK). Crashlytics ne compte jamais dans
// la version de test (crashlytics_debug_enabled), quoi qu'on fasse ici.
//
// La version de test n'envoie rien (__DEV__), sauf un essai lancé depuis les outils de test (`statsFromDev`).
// Coupées depuis Confidentialité (`noStats`) : plus rien ne part, pas même les plantages.
// Ce qu'on mesure : docs/plan-appli.md, étape 4 (présage vu, « Bloquer 1 h », focus finis ou arrêtés, calamités,
// paliers), plus les étapes du premier lancement.

import { TurboModuleRegistry } from 'react-native';
import Constants from 'expo-constants';
import type { PostHog } from 'posthog-react-native';
import { getSettings } from '@/kingdom/settings';

/** La version de l'appli (app.json). */
export const appVersion = Constants.expoConfig?.version ?? '?';

/**
 * La clé du projet PostHog « Calamity », lue dans app/.env (EXPO_PUBLIC_POSTHOG_API_KEY, gardé hors de git) au
 * moment où Metro fait le paquet JS. Absente : rien ne part.
 */
const KEY = process.env.EXPO_PUBLIC_POSTHOG_API_KEY ?? '';
const HOST = process.env.EXPO_PUBLIC_POSTHOG_HOST ?? 'https://eu.i.posthog.com';

export type Props = Record<string, string | number | boolean | null>;

let client: PostHog | null = null;
let fromDev = false;

function allowed(): boolean {
  return KEY !== '' && !getSettings().noStats && (!__DEV__ || fromDev);
}

/**
 * Chargé à la première utilisation, pas à l'import : le module touche le natif dès qu'il se charge
 * (Unfried a vu l'appli planter au démarrage sur iPhone à cause de ça).
 */
function get(): PostHog | null {
  if (!allowed()) return null;
  if (!client) {
    try {
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      const { PostHog: Client } = require('posthog-react-native') as typeof import('posthog-react-native');
      client = new Client(KEY, {
        host: HOST,
        // Ni pays ni ville : PostHog les déduirait de l'adresse IP (choix de Steven, 9 décembre).
        disableGeoip: true,
        errorTracking: {
          autocapture: { uncaughtExceptions: true, unhandledRejections: true, nativeCrashes: true, androidNdkCrashes: true },
        },
      });
    } catch (e) {
      console.warn('Statistiques indisponibles', e);
      return null;
    }
  }
  return client;
}

type CrashlyticsModule = typeof import('@react-native-firebase/crashlytics');

/**
 * Crashlytics, chargé au moment voulu : une version installée sans Firebase ne plante pas. La version de dev
 * (app.calamity.dev) n'a pas Firebase du tout (plugins/withDevSuffix.js).
 */
function crashlytics(): CrashlyticsModule | null {
  if (__DEV__) return null;
  // Sans le module natif de Firebase (iPhone, tant que Firebase n'y est pas branché), le charger plante l'appli
  // malgré le try : dans une version de sortie, Metro signale l'erreur au lieu de la relancer.
  if (TurboModuleRegistry.get('NativeRNFBTurboApp') == null) return null;
  try {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    return require('@react-native-firebase/crashlytics') as CrashlyticsModule;
  } catch {
    return null;
  }
}

/** Allume ou coupe Crashlytics (il garde le réglage d'une ouverture à l'autre). */
function setCrashes(on: boolean): void {
  const c = crashlytics();
  if (!c) return;
  c.setCrashlyticsCollectionEnabled(c.getCrashlytics(), on).catch((e) => console.warn('Crashlytics', e));
}

/** À l'ouverture : branche la capture des plantages au plus tôt (PostHog, et Crashlytics pour les erreurs JS). */
export function startStats(): void {
  get();
  setCrashes(!getSettings().noStats);
}

/** Note un moment du jeu. Chaque événement porte la limite du jour et le nombre d'applis suivies. */
export function track(event: string, props: Props = {}): void {
  const c = get();
  if (!c) return;
  const s = getSettings();
  c.capture(event, { ...props, limit: s.limit, tracked_apps: s.apps.length });
}

/** Confidentialité : coupe ou rallume l'envoi (le réglage lui-même est gardé par settings.ts). */
export function statsOptIn(on: boolean): void {
  setCrashes(on);
  if (!client) {
    if (on) get();
    return;
  }
  if (on) void client.optIn();
  else void client.optOut();
}

/** Outils de test : envoyer depuis la version de test, le temps de vérifier que tout arrive. */
export function statsFromDev(on: boolean): void {
  fromDev = on;
  // Un premier évènement tout de suite, pour voir dans PostHog que la version de test envoie bien.
  if (on) track('dev_stats_on');
  else if (client) void client.optOut().then(() => { client = null; });
}

export function statsFromDevOn(): boolean {
  return fromDev;
}

/** Vrai si un projet est branché : sans clé, l'avis ne peut pas partir. */
export const statsReady = KEY !== '';

/**
 * L'avis du joueur (Réglages, « Ton avis ») : envoyé à part, même statistiques coupées, puisqu'il le demande.
 * Directement à l'API de PostHog : sans réseau, ça échoue, et le panneau le dit (rien n'est gardé en attente).
 */
export async function sendFeedback(rating: number, text: string): Promise<void> {
  if (!statsReady) throw new Error('Aucun projet PostHog branché');
  const distinctId = client?.getDistinctId() || `avis-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
  const s = getSettings();
  const res = await fetch(`${HOST}/i/v0/e/`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      api_key: KEY,
      event: 'feedback_sent',
      distinct_id: distinctId,
      properties: {
        rating, text, limit: s.limit, tracked_apps: s.apps.length, test: __DEV__, $app_version: appVersion, $lib: 'calamity-avis', $geoip_disable: true,
      },
    }),
  });
  if (!res.ok) throw new Error(`PostHog a répondu ${res.status}`);
}
