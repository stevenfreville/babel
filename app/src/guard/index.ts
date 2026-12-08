// Le pont vers le module natif calamity-guard (app/modules/calamity-guard) : la liste des applis, les
// autorisations, le temps du jour sur les applis suivies et le blocage pendant un focus. Sans le module
// (iPhone pour l'instant, ou une version installée avant lui), tout répond « rien » au lieu de planter :
// l'appli reste jouable avec le panneau de test.

import { PermissionsAndroid, Platform } from 'react-native';
import { requireOptionalNativeModule } from 'expo';

export interface InstalledApp {
  pkg: string;
  name: string;
  category: 'game' | 'video' | 'social' | 'news' | 'audio' | 'image' | 'other';
  /** file:// vers l'icône en PNG, dans le cache de l'appli */
  icon: string | null;
  /** temps au premier plan sur les 7 derniers jours (0 sans l'accès à l'usage) */
  weekMs: number;
}

export interface AppInfo {
  pkg: string;
  name: string;
  icon: string | null;
}

export interface UsageToday {
  /** faux sans l'accès à l'usage : rien n'est compté */
  granted: boolean;
  /** secondes passées aujourd'hui sur les applis suivies, depuis minuit */
  seconds: number;
  /** le jour compté, AAAA-MM-JJ */
  date: string;
  perApp: Record<string, number>;
}

export interface Permissions {
  usage: boolean;
  overlay: boolean;
  notifications: boolean;
}

/** Une appli bloquée qu'on vient d'ouvrir pendant un focus. */
export interface Blocked {
  pkg: string;
  name: string;
  /** quand, en millisecondes depuis 1970 */
  at: number;
}

interface Native {
  installedApps(): Promise<InstalledApp[]>;
  appsInfo(pkgs: string[]): Promise<AppInfo[]>;
  permissions(): Promise<Permissions>;
  setTracked(pkgs: string[]): Promise<void>;
  usageToday(): Promise<UsageToday>;
  openUsageAccess(): void;
  openOverlay(): void;
  openNotificationSettings(): void;
  startFocusGuard(start: number, end: number): Promise<void>;
  stopFocusGuard(): Promise<void>;
  takeBlocked(): Promise<Blocked | null>;
  addListener(event: 'onBlocked', listener: (b: Blocked) => void): { remove(): void };
}

const native = Platform.OS === 'android' ? requireOptionalNativeModule<Native>('CalamityGuard') : null;

/** Vrai si le module natif est là (Android, version compilée avec lui). */
export const guardAvailable = native != null;

export function installedApps(): Promise<InstalledApp[]> {
  return native ? native.installedApps() : Promise.resolve([]);
}

export function appsInfo(pkgs: string[]): Promise<AppInfo[]> {
  return native && pkgs.length ? native.appsInfo(pkgs) : Promise.resolve([]);
}

/** Dit au natif quelles applis compter (et, plus tard, bloquer). */
export function setTracked(pkgs: string[]): Promise<void> {
  return native ? native.setTracked(pkgs) : Promise.resolve();
}

/** Le temps du jour sur les applis suivies ; null sans le module natif. */
export function usageToday(): Promise<UsageToday | null> {
  return native ? native.usageToday() : Promise.resolve(null);
}

/** Bloque les applis suivies jusqu'à `end` : Calamity revient devant si on en ouvre une. Appli ouverte seulement. */
export function startFocusGuard(start: number, end: number): Promise<void> {
  return native ? native.startFocusGuard(start, end) : Promise.resolve();
}

export function stopFocusGuard(): Promise<void> {
  return native ? native.stopFocusGuard() : Promise.resolve();
}

/** La dernière appli bloquée pas encore montrée, et le natif l'oublie. */
export function takeBlocked(): Promise<Blocked | null> {
  return native ? native.takeBlocked() : Promise.resolve(null);
}

/** Appelé à chaque appli bloquée, appli en marche. Renvoie de quoi arrêter d'écouter. */
export function onBlocked(listener: (b: Blocked) => void): () => void {
  if (!native) return () => {};
  const sub = native.addListener('onBlocked', listener);
  return () => sub.remove();
}

const NONE: Permissions = { usage: false, overlay: false, notifications: false };

export function permissions(): Promise<Permissions> {
  return native ? native.permissions() : Promise.resolve(NONE);
}

export function openUsageAccess(): void {
  native?.openUsageAccess();
}

export function openOverlay(): void {
  native?.openOverlay();
}

/**
 * Les notifications : la fenêtre d'Android si on peut encore la montrer (Android 13 et plus),
 * sinon les réglages de notifications de Calamity. Renvoie vrai si c'est accordé tout de suite.
 */
export async function askNotifications(): Promise<boolean> {
  if (!native) return false;
  if (Platform.OS === 'android' && Number(Platform.Version) >= 33) {
    const r = await PermissionsAndroid.request(PermissionsAndroid.PERMISSIONS.POST_NOTIFICATIONS);
    if (r === PermissionsAndroid.RESULTS.GRANTED) return true;
    if (r === PermissionsAndroid.RESULTS.DENIED) return false;
  }
  native.openNotificationSettings();
  return false;
}
