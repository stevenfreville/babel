// Calamity+ (lot 7, docs/pret-a-sortir.md « Le modèle économique ») : l'abonnement passe par RevenueCat, comme Unfried
// et Scrolless. Choix de Steven le 9 décembre : rien du jeu n'est bloqué, la Ville et l'Empire compris. Calamity+ ouvrira
// un bâtiment qui produit des joyaux, et les joyaux paient le style de la cité (la tour, les bâtiments, les jardins, les
// routes, les remparts). Tant que ce bâtiment n'existe pas, l'offre dort (PLUS_FOR_SALE) : rien ne la propose.
//
// La clé publique du projet RevenueCat est lue dans app/.env (EXPO_PUBLIC_REVENUECAT_ANDROID_KEY, hors de git) au moment
// où Metro fait le paquet JS. Absente : pas d'achat possible, l'écran de vente montre les prix prévus et le dit.
//
// Ce que Google Play a répondu la dernière fois est gardé dans les réglages (`plus`) : hors ligne, un abonné le reste.

import { AppState, Linking, Platform } from 'react-native';
import type { CustomerInfo, PurchasesPackage } from 'react-native-purchases';
import {
  type PlusCache, type PlusMoment, type Settings, getSettings, setPlusCache, useSettings,
} from '@/kingdom/settings';
import { track } from '@/stats';

const KEY = process.env.EXPO_PUBLIC_REVENUECAT_ANDROID_KEY ?? '';
/** Le droit RevenueCat que donnent les trois offres. */
const ENTITLEMENT = 'plus';
const PACKAGE = 'app.calamity';

/**
 * L'offre est-elle proposée ? Faux tant que l'atelier à joyaux et la personnalisation n'existent pas : pas de moment de
 * vente, pas de ligne dans Réglages (sauf pour un abonné, qui doit pouvoir résilier).
 */
export const PLUS_FOR_SALE = false;

/** Vrai si les achats peuvent marcher sur ce téléphone (Android, projet RevenueCat branché). */
export const plusReady = KEY !== '' && Platform.OS === 'android';

export type Plan = 'annual' | 'monthly' | 'lifetime';

/** Une offre de l'écran de vente. `pkg` absent : les prix prévus, pas encore achetables. */
export interface Offer {
  plan: Plan;
  /** le prix tel que Google Play l'écrit (« 29,99 € ») */
  price: string;
  /** jours d'essai gratuit offerts à ce joueur (Google Play ne les propose qu'une fois) */
  trialDays: number | null;
  pkg: PurchasesPackage | null;
}

/** Les prix choisis le 9 décembre, montrés tant que Google Play ne répond pas. */
const PLANNED: Offer[] = [
  { plan: 'annual', price: '29,99 €', trialDays: 7, pkg: null },
  { plan: 'monthly', price: '4,99 €', trialDays: null, pkg: null },
  { plan: 'lifetime', price: '69,99 €', trialDays: null, pkg: null },
];

type Purchases = typeof import('react-native-purchases').default;
let client: Purchases | null = null;

/** Chargé à la première utilisation, pas à l'import (comme les statistiques, stats.ts). */
function purchases(): Purchases | null {
  if (!plusReady) return null;
  if (!client) {
    try {
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      const { default: P } = require('react-native-purchases') as typeof import('react-native-purchases');
      P.configure({ apiKey: KEY });
      P.addCustomerInfoUpdateListener(apply);
      client = P;
    } catch (e) {
      console.warn('Achats indisponibles', e);
      return null;
    }
  }
  return client;
}

function cacheOf(info: CustomerInfo): PlusCache {
  const e = info.entitlements.active[ENTITLEMENT];
  if (!e) return { active: false };
  // Un abonnement Google : le produit (calamity_plus) et son forfait (annuel, mensuel).
  const id = `${e.productIdentifier}:${e.productPlanIdentifier ?? ''}`.toLowerCase();
  const end = e.expirationDateMillis ?? undefined;
  const plan: Plan = end === undefined ? 'lifetime' : id.includes('mensuel') || id.includes('month') ? 'monthly' : 'annual';
  const cache: PlusCache = { active: true, plan, renews: e.willRenew, product: e.productIdentifier };
  if (end !== undefined) cache.until = end;
  if (e.periodType === 'TRIAL' && end !== undefined) cache.trialEnd = end;
  return cache;
}

function apply(info: CustomerInfo): void {
  setPlusCache(cacheOf(info));
}

/** Calamity+ est-il ouvert pour ce joueur ? Le panneau de test passe avant Google Play. */
export function plusOn(s: Settings = getSettings()): boolean {
  return s.plusDev ?? s.plus?.active ?? false;
}

/** L'abonnement tel qu'on le connaît, pour les écrans. */
export function usePlus(): { on: boolean; cache: PlusCache | undefined } {
  const s = useSettings();
  return { on: plusOn(s), cache: s.plus };
}

async function refresh(): Promise<void> {
  const p = purchases();
  if (!p) return;
  try {
    apply(await p.getCustomerInfo());
  } catch (e) {
    console.warn('Calamity+ non relu', e);
  }
}

/** À l'ouverture : Google Play est relu, puis à chaque retour dans l'appli. */
export function startPlus(): void {
  void refresh();
  AppState.addEventListener('change', (state) => {
    if (state === 'active') void refresh();
  });
}

/** « P7D », « P1W » : la durée d'un essai, en jours. */
function days(iso: string | undefined): number | null {
  const m = iso ? /^P(\d+)([DWMY])$/.exec(iso) : null;
  if (!m) return null;
  return Number(m[1]) * ({ D: 1, W: 7, M: 30, Y: 365 } as const)[m[2] as 'D' | 'W' | 'M' | 'Y'];
}

/** Les trois offres, avec les vrais prix de Google Play quand il répond (`live`), sinon ceux prévus. */
export async function loadOffers(): Promise<{ offers: Offer[]; live: boolean }> {
  const p = purchases();
  if (!p) return { offers: PLANNED, live: false };
  try {
    const current = (await p.getOfferings()).current;
    const offers: Offer[] = [];
    for (const [plan, pkg] of [['annual', current?.annual], ['monthly', current?.monthly], ['lifetime', current?.lifetime]] as const) {
      if (!pkg) continue;
      offers.push({ plan, price: pkg.product.priceString, trialDays: days(pkg.product.defaultOption?.freePhase?.billingPeriod?.iso8601), pkg });
    }
    return offers.length ? { offers, live: true } : { offers: PLANNED, live: false };
  } catch (e) {
    console.warn('Offres de Calamity+ non lues', e);
    return { offers: PLANNED, live: false };
  }
}

/**
 * Achète une offre. `trial` faux : l'annuel sans son essai (la première maison, achat direct). Rend « cancelled » si le
 * joueur ferme la fenêtre de Google Play ; une vraie erreur est levée.
 */
export async function buyPlus(offer: Offer, trial: boolean): Promise<'bought' | 'cancelled'> {
  const p = purchases();
  if (!p || !offer.pkg) throw new Error('Les achats ne sont pas encore ouverts.');
  try {
    const base = !trial && offer.plan !== 'lifetime' ? offer.pkg.product.subscriptionOptions?.find((o) => o.isBasePlan) : undefined;
    const r = base ? await p.purchaseSubscriptionOption(base) : await p.purchasePackage(offer.pkg);
    apply(r.customerInfo);
    track('plus_bought', { plan: offer.plan, trial: !base && offer.trialDays != null });
    return 'bought';
  } catch (e) {
    if ((e as { userCancelled?: boolean | null }).userCancelled) return 'cancelled';
    throw e;
  }
}

/** « Restaurer mes achats » : vrai si Google Play retrouve Calamity+ sur ce compte. */
export async function restorePlus(): Promise<boolean> {
  const p = purchases();
  if (!p) throw new Error('Les achats ne sont pas encore ouverts.');
  const info = await p.restorePurchases();
  apply(info);
  track('plus_restored', { found: cacheOf(info).active });
  return cacheOf(info).active;
}

/** Ouvre la page de l'abonnement dans Google Play, où on le résilie. */
export function openPlusManage(): void {
  const sku = getSettings().plus?.product?.split(':')[0];
  const url = sku
    ? `https://play.google.com/store/account/subscriptions?sku=${encodeURIComponent(sku)}&package=${PACKAGE}`
    : 'https://play.google.com/store/account/subscriptions';
  void Linking.openURL(url);
}

/** Ce moment de vente est-il à montrer ? Seulement si l'offre est en vente, jamais à un abonné, une seule fois chacun. */
export function plusMomentDue(moment: PlusMoment, s: Settings = getSettings()): boolean {
  return PLUS_FOR_SALE && !plusOn(s) && !s.plusSeen?.includes(moment);
}
