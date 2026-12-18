// Le pont vers le module natif calamity-guard (app/modules/calamity-guard) : la liste des applis, les
// autorisations, le temps du jour sur les applis suivies et le blocage pendant un focus. Sans le module
// (une version installée avant lui), tout répond « rien » au lieu de planter : l'appli reste jouable avec le
// panneau de test. Sur iPhone, les applis suivies sont des jetons d'Apple choisis dans son sélecteur
// (pickApps) : `pkg` est le jeton, sans nom ; le blocage est l'écran d'Apple.

import { PermissionsAndroid, Platform } from 'react-native';
import { requireOptionalNativeModule } from 'expo';
import type { Fact } from '@/rules';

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
  /** « Bloquer 1 h » a éloigné la calamité du jour ; absent avec une version installée avant lui, et sur iPhone */
  calm?: boolean;
  /** de combien de minutes d'applis le présage est venu en retard : les frappes attendent autant */
  late?: number;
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
  setTrackedNext(pkgs: string[], from: number): Promise<void>;
  usageToday(): Promise<UsageToday>;
  /** sur iPhone, la fenêtre Temps d'écran : la promesse se tient quand elle se ferme */
  openUsageAccess(): void | Promise<void>;
  openOverlay(): void;
  /** sur iPhone, la fenêtre des notifications : la promesse se tient quand elle se ferme */
  openNotificationSettings(): void | Promise<void>;
  /** iPhone : le sélecteur d'Apple, ouvert sur `ids` ; rend le nouveau choix */
  pickApps?(ids: string[]): Promise<string[]>;
  /** iPhone : les mots de l'écran de blocage, en JSON */
  setShieldWords?(json: string): Promise<void>;
  /** iPhone : l'heure où « Arrêter le chantier » a été touché sur l'écran de blocage, ou 0 */
  takeStopped?(): Promise<number>;
  startFocusGuard(start: number, end: number): Promise<void>;
  stopFocusGuard(): Promise<void>;
  setFocusDone(end: number, title: string, text: string): Promise<void>;
  setFocusLive(end: number, title: string): Promise<void>;
  cityPhotoChanged(): Promise<boolean>;
  setLockCity(on: boolean): Promise<boolean>;
  refreshWidget(): Promise<void>;
  widgetPreview(w: number, h: number): Promise<string>;
  otherMusic?(): Promise<boolean>;
  takeBlocked(): Promise<Blocked | null>;
  addListener(event: 'onBlocked', listener: (b: Blocked) => void): { remove(): void };
  setWatch(json: string): Promise<void>;
  takeStorm(): Promise<string>;
  /** la mise en place est finie : la journée ne compte qu'à partir d'ici */
  startCounting?(): Promise<void>;
  /** la calamité du jour s'éloigne, le temps d'un blocage qui finit à `end` ; 0 : arrêté en route, elle revient */
  setCalm?(end: number): Promise<void>;
  checkStormNow(): Promise<string>;
}

const native = Platform.OS === 'android' || Platform.OS === 'ios' ? requireOptionalNativeModule<Native>('CalamityGuard') : null;

/** Vrai si le module natif est là (version compilée avec lui). */
export const guardAvailable = native != null;

/** Vrai si le module sait bloquer (une version installée avant l'étape 3 ne sait que compter). */
const canBlock = typeof native?.startFocusGuard === 'function';
/** Vrai si le module connaît l'orage (étape 4). */
const canStorm = typeof native?.setWatch === 'function';
/** Vrai si le module sait prévenir de la fin d'un focus appli fermée (lot 2). */
const canFinish = typeof native?.setFocusDone === 'function';
/** Vrai si le module sait dire le chantier dans la notification du focus (lot 6). */
const canLive = typeof native?.setFocusLive === 'function';
/** Vrai si le module sait poser la photo de la cité : widget d'accueil et écran verrouillé (lot 6). */
export const photoAvailable = typeof native?.cityPhotoChanged === 'function';
/** Vrai si le module sait changer les applis suivies à minuit, appli fermée. */
const canTomorrow = typeof native?.setTrackedNext === 'function';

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

/**
 * Les applis suivies à partir de `from` (le prochain minuit), choisies dans Réglages : le natif bascule seul,
 * même appli fermée. `from` à 0 : aucun changement prévu.
 */
export function setTrackedNext(pkgs: string[], from: number): Promise<void> {
  return canTomorrow && native ? native.setTrackedNext(pkgs, from) : Promise.resolve();
}

/** Le temps du jour sur les applis suivies ; null sans le module natif. */
export function usageToday(): Promise<UsageToday | null> {
  return native ? native.usageToday() : Promise.resolve(null);
}

/** La mise en place est finie : ce qu'on avait fait de ses applis avant d'installer Calamity ne compte pas. */
export function startCounting(): Promise<void> {
  return native?.startCounting ? native.startCounting() : Promise.resolve();
}

/** « Bloquer 1 h » : la calamité du jour s'éloigne, le temps d'un blocage qui finit à `end`. 0 : arrêté en route. */
export function setCalm(end: number): Promise<void> {
  return native?.setCalm ? native.setCalm(end) : Promise.resolve();
}

/** Bloque les applis suivies jusqu'à `end` : Calamity revient devant si on en ouvre une. Appli ouverte seulement. */
export function startFocusGuard(start: number, end: number): Promise<void> {
  return canBlock && native ? native.startFocusGuard(start, end) : Promise.resolve();
}

export function stopFocusGuard(): Promise<void> {
  return canBlock && native ? native.stopFocusGuard() : Promise.resolve();
}

/** Ce que dira la notification si le focus qui finit à `end` se termine appli fermée. */
export function setFocusDone(end: number, title: string, text: string): Promise<void> {
  return canFinish && native ? native.setFocusDone(end, title, text) : Promise.resolve();
}

/** Le chantier que montre la notification du focus qui finit à `end` (« Ta maison en chantier »). */
export function setFocusLive(end: number, title: string): Promise<void> {
  return canLive && native ? native.setFocusLive(end, title) : Promise.resolve();
}

/** Godot vient de poser une photo de la cité : le widget et l'écran verrouillé (si choisi) la reprennent. */
export function cityPhotoChanged(): Promise<boolean> {
  return photoAvailable && native ? native.cityPhotoChanged() : Promise.resolve(false);
}

/** Le réglage « Écran verrouillé » : allumé, la cité y va ; coupé, l'écran reprend le fond de l'accueil. */
export function setLockCity(on: boolean): Promise<boolean> {
  return photoAvailable && native ? native.setLockCity(on) : Promise.resolve(false);
}

/** La Menace a bougé : les widgets posés se redessinent. */
export function refreshWidget(): Promise<void> {
  return photoAvailable && native ? native.refreshWidget() : Promise.resolve();
}

/** Outils de test : le widget dessiné dans une image, `w` × `h` dp ; renvoie son chemin. */
export function widgetPreview(w: number, h: number): Promise<string> {
  return photoAvailable && native ? native.widgetPreview(w, h) : Promise.resolve('');
}

/** Une autre appli joue-t-elle de la musique, un podcast, une vidéo ? Faux avec une version installée avant lui. */
export function otherMusic(): Promise<boolean> {
  return native?.otherMusic ? native.otherMusic() : Promise.resolve(false);
}

/** La dernière appli bloquée pas encore montrée, et le natif l'oublie. */
export function takeBlocked(): Promise<Blocked | null> {
  return canBlock && native ? native.takeBlocked() : Promise.resolve(null);
}

/** Appelé à chaque appli bloquée, appli en marche. Renvoie de quoi arrêter d'écouter. */
export function onBlocked(listener: (b: Blocked) => void): () => void {
  if (!native) return () => {};
  const sub = native.addListener('onBlocked', listener);
  return () => sub.remove();
}

/** Ce que le natif doit savoir pour l'orage appli fermée : la limite, les seuils, les dégâts par niveau. */
export interface Watch {
  /** la limite du jour, en minutes d'applis */
  limit: number;
  /** la limite choisie pour demain, qui compte à partir de `nextFrom` (le prochain minuit) */
  nextLimit?: number;
  nextFrom?: number;
  /** minutes au-delà de la limite avant la calamité de niveau 1 */
  first: number;
  /** puis une calamité d'un niveau de plus toutes les N minutes */
  every: number;
  /** les minutes de « Bloquer 1 h » */
  block: number;
  /** bâtiments touchés aux niveaux 1, 2, 3… (le dernier vaut pour les niveaux au-delà) */
  hits: number[];
  /** étages de la tour (la foudre en prend un dès `floorLevel`) */
  floors: number;
  floorLevel: number;
  /** part de la limite où la calamité approche : la notification silencieuse (MENACE.omen) */
  omen: number;
  /** les notifications coupées dans Réglages (`signes`, `calamites`, `chantiers`) ; l'orage passe quand même */
  quiet: string[];
}

/**
 * Ce que l'orage a laissé appli fermée : les calamités (et les « Bloquer 1 h » déjà finis, s'il y en a eu un autre après),
 * des faits que les règles rejouent ; puis le dernier « Bloquer 1 h » lancé d'une notification. `calm` : il éloigne la
 * calamité.
 */
export interface StormNews {
  facts: Fact[];
  focus: { id: string; start: number; minutes: number; calm?: boolean } | null;
}

/** Pousse les réglages de l'orage et programme la vérification toutes les 15 min. */
export function setWatch(w: Watch): Promise<void> {
  return canStorm && native ? native.setWatch(JSON.stringify(w)) : Promise.resolve();
}

/** Les nouvelles de l'orage depuis la dernière fois ; le natif les oublie. */
export async function takeStorm(): Promise<StormNews | null> {
  if (!canStorm || !native) return null;
  return JSON.parse(await native.takeStorm()) as StormNews;
}

/** Panneau de test : la vérification de l'orage tout de suite ; dit ce qui s'est passé. */
export function checkStormNow(): Promise<string> {
  return canStorm && native ? native.checkStormNow() : Promise.resolve('module sans orage');
}

const NONE: Permissions = { usage: false, overlay: false, notifications: false };

export function permissions(): Promise<Permissions> {
  return native ? native.permissions() : Promise.resolve(NONE);
}

/** Android : les réglages de l'accès à l'usage. iPhone : la fenêtre Temps d'écran, tenue quand elle se ferme. */
export async function openUsageAccess(): Promise<void> {
  await native?.openUsageAccess();
}

/** iPhone : le sélecteur d'Apple, ouvert sur les jetons `ids`. Rend le nouveau choix (le même si on annule). */
export function pickApps(ids: string[]): Promise<string[]> {
  return native?.pickApps ? native.pickApps(ids) : Promise.resolve(ids);
}

/** Les mots de l'écran de blocage d'Apple (iPhone) ; `{app}` dans le titre devient le nom de l'appli. */
export interface ShieldWords {
  title: string;
  titleAny: string;
  sub: string;
  back: string;
  stop: string;
}

export function setShieldWords(w: ShieldWords): Promise<void> {
  return native?.setShieldWords ? native.setShieldWords(JSON.stringify(w)) : Promise.resolve();
}

/** iPhone : l'heure où « Arrêter le chantier » a été touché sur l'écran de blocage (0 : jamais). Lue une fois. */
export function takeStopped(): Promise<number> {
  return native?.takeStopped ? native.takeStopped() : Promise.resolve(0);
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
  if (Platform.OS === 'ios') {
    await native.openNotificationSettings();
    return (await native.permissions()).notifications;
  }
  if (Platform.OS === 'android' && Number(Platform.Version) >= 33) {
    const r = await PermissionsAndroid.request(PermissionsAndroid.PERMISSIONS.POST_NOTIFICATIONS);
    if (r === PermissionsAndroid.RESULTS.GRANTED) return true;
    if (r === PermissionsAndroid.RESULTS.DENIED) return false;
  }
  native.openNotificationSettings();
  return false;
}
