// Ce que l'interface écrit : durées, prix, gains, noms des bâtiments avec leur article.
// Les chiffres viennent des règles (src/rules) ; ici on ne fait que les mettre en phrases, dans la langue du
// téléphone (src/i18n : les mots eux-mêmes sont dans i18n/fr.ts et i18n/en.ts).

import {
  BUILDINGS, Building, BuildingType, CHARMS, CalamityKind, Cost, DAMAGED_SHARE, FLOOR_POP, HOME_POP, Kingdom, MATERIALS,
  Material, PlaceError, Report, WORKSHOP, building, homeLevelAt, homesAround, homesRaised, hpLeft, isDamaged, levelOf, popOf, storeCap,
  workshopsNeeded,
} from '../rules';
import { t } from '../i18n';
import type { DoneHow } from '../i18n/fr';
import type { IconName } from './Glass';

export function matName(m: Material, n: number): string {
  return t('name.mat', m, n);
}

/** Des minutes entières, arrondies vers le haut. */
const whole = (min: number) => Math.max(0, Math.ceil(min - 1e-9));

/** « 25 min », « 1 h », « 1 h 05 » ; « 25 min », « 1 hr », « 1 hr 5 min ». */
export function minutes(min: number): string {
  return t('fmt.minutes', whole(min));
}

/** Une durée dans une rangée de choix, où la place manque : comme minutes(), « 1h 30m » en anglais. */
export function minutesShort(min: number): string {
  return t('fmt.minutesShort', whole(min));
}

/** Le nom d'un bâtiment : « Maison », « Brick house ». */
export function buildingName(type: BuildingType): string {
  return t('name.building', type);
}

/** Le nom d'un palier : « Bourg », « Town ». */
export function tierLabel(tier: number): string {
  return t('name.tier', tier);
}

/** Un gain par heure, arrondi au dixième : « +1,5/h », « +1.5/hr », « 0/h ». */
export function perHour(n: number): string {
  return t('fmt.rate', Math.round(n * 10) / 10);
}

/**
 * Une quantité de matière, en court dès 1 000 (Steven, 14 décembre) : « 950 », « 1,2K », « 12K », « 1,2M ».
 * Coupée vers le bas : jamais plus que ce qu'on a. La lecture vocale garde le nombre entier.
 */
export function amount(n: number): string {
  return t('fmt.amount', n, false);
}

/** Un prix, en court lui aussi, mais arrondi vers le haut : jamais moins que ce qu'il coûte (« 1,1K » pour 1 010). */
export function price(n: number): string {
  return t('fmt.amount', n, true);
}

/**
 * Une durée de focus à côté du sablier : le nombre de minutes seul, « 20 », « 90 » (Steven, 8 décembre :
 * l'icône et le nombre, sans « min » ni « de focus »). Les phrases et les choix de durée gardent minutes().
 */
export function focusNum(min: number): string {
  return String(Math.max(0, Math.ceil(min - 1e-9)));
}

/** Ce que rapporte un chantier, en icône et en nombre : « [population] +7 », « [bois] +3/h ». `said` pour l'oreille. */
export interface Gain { icon: IconName; text: string; said: string }

/** Ce qu'apporte une belle chose : un niveau de plus aux maisons d'à côté (homeLevel). */
const charm = (): Gain => ({ icon: 'evolution', text: '+1', said: t('gain.charm') });

/**
 * Ce que rapportera un chantier. `level` : c'est un niveau de plus qu'il donne au bâtiment. `home` : le niveau qu'aura
 * la maison là où on la pose.
 */
export function buildGain(type: BuildingType | 'floor', { level = false, home = 1 }: { level?: boolean; home?: number } = {}): Gain {
  if (type === 'floor') return { icon: 'population', text: `+${FLOOR_POP}`, said: t('gain.residents', FLOOR_POP) };
  const d = BUILDINGS[type];
  if (d.makes) {
    const n = d.makes.perHour;
    return { icon: MAT_ICON[d.makes.material], text: perHour(n), said: t('gain.rateSaid', n, d.makes.material) };
  }
  // Un jardin qui prend un niveau : il compte comme un jardin de plus pour les étages qui en demandent (floorNeed).
  if (type === 'garden' && level) return { icon: 'jardin', text: '+1', said: t('gain.garden') };
  if (CHARMS.includes(type)) return charm();
  const n = HOME_POP[home - 1]!;
  return { icon: 'population', text: `+${n}`, said: t('gain.residents', n) };
}

/**
 * Ce que rapporte un bâtiment tel qu'il est (sa fiche) : « [population] 5 », « [bois] +1,5/h » (un atelier : fois son
 * niveau), « [évolution] 3 » (une belle chose : les maisons qu'elle embellit).
 * `full` faux quand il rapporte moins qu'intact (abîmé : moitié moins ; en ruines ou en chantier : rien).
 */
export function ownGain(k: Kingdom, b: Building): Gain & { full: boolean } {
  const d = BUILDINGS[b.type];
  const share = b.state !== 'built' ? 0 : isDamaged(b) ? DAMAGED_SHARE : 1;
  if (d.makes) {
    const n = Math.round(d.makes.perHour * levelOf(b) * share * 10) / 10;
    return { icon: MAT_ICON[d.makes.material], text: perHour(n), said: t('gain.rateSaid', n, d.makes.material), full: share === 1 };
  }
  if (CHARMS.includes(b.type)) {
    const homes = b.state === 'built' ? homesAround(k, b).length : 0;
    return { icon: 'evolution', text: String(homes), said: t('gain.charmNow', homes), full: b.state === 'built' };
  }
  const n = popOf(k, b);
  return { icon: 'population', text: String(n), said: t('gain.residentsNow', n), full: share === 1 };
}

/** Plus de la moitié de sa solidité perdue : très abîmé (Godot lui arrache un bout de toit). */
export function badlyDamaged(b: Building): boolean {
  return isDamaged(b) && hpLeft(b) / BUILDINGS[b.type].hp < 0.5;
}

/** L'état d'un bâtiment, accordé : « En bon état », « Abîmée », « Très abîmé », « En ruines », « En chantier ». */
export function stateText(b: Building): string {
  if (b.state === 'ruin') return t('state.ruin');
  if (b.state === 'site') return t('state.site');
  if (badlyDamaged(b)) return t('state.badly', b.type);
  if (isDamaged(b)) return t('state.damaged', b.type);
  return t('state.ok');
}

/** « 40 bois », « 40 bois, 30 briques ». */
export function costText(cost: Cost): string {
  const parts = MATERIALS.filter((m) => (cost[m] ?? 0) > 0).map((m) => `${cost[m]} ${matName(m, cost[m]!)}`);
  return parts.length ? parts.join(', ') : t('cost.free');
}

/**
 * « Il te faut une briqueterie de plus. » : ce prix dépasse ce que les ateliers peuvent garder (STORE), attendre
 * ne suffira pas. null quand ce n'est qu'une question de temps.
 */
export function storeHint(k: Kingdom, cost: Cost): string | null {
  const need = workshopsNeeded(k, cost);
  const m = MATERIALS.find((x) => need[x] != null);
  return m ? t('store.need', WORKSHOP[m], need[m]!, storeCap(k)[m] > 0) : null;
}

/** Avec l'article : « ta maison », « ton marché », « l'étage 6 ». */
export function ownName(type: BuildingType | 'floor', floor?: number): string {
  return t('name.own', type, floor);
}

/** « La maison », « Le marché » : en début de phrase. */
export function theName(type: BuildingType | 'floor', floor?: number): string {
  return t('name.the', type, floor);
}

/** Ce qu'un focus a fait d'un bâtiment : amélioré (prêt), réparé, relevé, sinon bâti (debout). */
export function doneHow(d: { upgrade: boolean; repair: boolean; rebuild: boolean }): DoneHow {
  return d.upgrade ? 'ready' : d.repair ? 'repaired' : d.rebuild ? 'rebuilt' : 'built';
}

/**
 * La notification d'un focus fini appli fermée (lot 2) : ce qui attend en titre (« Il manque une brique à ta maison »,
 * « 3 chantiers attendent leur dernière brique », sinon « Ton focus est fini »), et quoi faire en texte.
 */
export function focusDoneNote(r: Report, k: Kingdom, tracked: boolean, calm = false): { title: string; text: string } {
  const [d] = r.done;
  if (!d) return { title: t('done.focus'), text: calm ? t('done.calm') : tracked ? t('done.appsOpen') : t('done.comeSee') };
  const text = tracked ? `${t('done.appsOpen')} ${t('done.layIt')}` : t('done.layIt');
  if (r.done.length > 1) return { title: t('done.bricks', r.done.length), text };
  const own = d.kind === 'floor' ? ownName('floor', d.floors) : ownName(building(k, d.id)?.type ?? 'house');
  return { title: t('done.brick', own), text };
}

/** Avec un article indéfini : « une maison », « un marché ». */
export function aName(type: BuildingType): string {
  return t('name.a', type);
}

/** Icône d'un bâtiment (planche art/ui/planches/planche-v1.jpg pour ceux de la v1). */
const ICON: Record<BuildingType, IconName> = {
  house: 'maison',
  sawmill: 'scierie',
  brickworks: 'briqueterie',
  garden: 'jardin',
  market: 'marche',
  fountain: 'fontaine',
  quarry: 'carriere',
  statue: 'statue',
};

export function buildingIcon(type: BuildingType): IconName {
  return ICON[type];
}

/**
 * Ce que le blocage fait avancer : le chantier lancé, ou la première réparation (`fix`).
 * `left` et `total` en minutes de focus. null s'il n'y a rien.
 */
export function headSite(k: Kingdom): {
  type: BuildingType | 'floor'; floor?: number; icon: IconName; fix: boolean; left: number; total: number;
} | null {
  const q = k.queue[0];
  if (!q) return null;
  if (q.kind === 'floor') {
    return { type: 'floor', floor: k.floors + 1, icon: 'etage', fix: false, left: q.minutesLeft, total: q.minutesTotal };
  }
  const type = building(k, q.id)?.type ?? 'house';
  return { type, icon: ICON[type], fix: q.rebuild || q.repair === true, left: q.minutesLeft, total: q.minutesTotal };
}

export const MAT_ICON: Record<Material, IconName> = { wood: 'bois', brick: 'briques', marble: 'marbre' };

/** « Au Bourg », « À la Ville », « À l'Empire » ; « Town tier ». */
export function atTier(tier: number): string {
  return t('build.lockedAt', tier);
}

/** La première lettre en capitale : « La ville devient... ». */
export const capitalize = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

/**
 * Le chantier du focus : « Étage 6 en chantier », « Ta maison en chantier », « Ton marché se
 * relève », « Ta scierie en réparation ». Sur l'écran du focus et dans sa notification ; null sans chantier.
 */
export function siteWhat(k: Kingdom): string | null {
  const q = k.queue[0];
  if (!q) return null;
  if (q.kind === 'floor') return t('site.floor', k.floors + 1);
  const name = capitalize(ownName(building(k, q.id)?.type ?? 'house'));
  return t('site.building', name, q.repair ? 'repair' : q.rebuild ? 'rebuild' : 'site');
}

export function placeErrorText(e: PlaceError): string {
  switch (e) {
    case 'taken': return t('place.taken');
    case 'tower': return t('place.tower');
    case 'outside': return t('place.outside');
    case 'street': return t('place.street');
  }
}

/**
 * Ce que change l'endroit choisi : « Embellit 3 maisons à côté. » pour une belle chose, « Ici, ta maison sera de niveau 3. »
 * pour une maison. null quand l'endroit n'y fait rien. `moving` : le bâtiment qu'on déplace.
 */
export function spotText(k: Kingdom, type: BuildingType, i: number, j: number, moving?: number): string | null {
  if (type === 'house') {
    const level = homeLevelAt(k, i, j, moving);
    return level > 1 ? t('place.home', level) : null;
  }
  return CHARMS.includes(type) ? t('place.charm', homesRaised(k, type, i, j, moving).length) : null;
}

/**
 * « 19 min » : le focus qu'il reste à faire sur un chantier, arrondi vers le haut, dans une phrase (« encore
 * 19 min »). L'étiquette au sablier de la cité, elle, n'écrit que le nombre (focusNum, citySnapshot).
 * `_total` est gardé pour les appels existants.
 */
export function siteTag(left: number, _total?: number): string {
  return minutes(left);
}

/** Le nom d'une calamité : seulement dans l'appli, une fois qu'elle a frappé (docs/calamites.md). */
export function calamityName(kind: CalamityKind): string {
  return t('name.calamity', kind);
}

/** L'icône d'une calamité, à côté de son nom (scène rejouée, carte). */
export const CALAMITY_ICON: Record<CalamityKind, IconName> = {
  fire: 'feu', sand: 'sable', quake: 'seisme', flood: 'crue',
};

/** Quand elle a frappé, vu d'aujourd'hui : « Aujourd'hui », « Hier », « Il y a 3 jours ». */
export function struckWhen(at: number, now = Date.now()): string {
  const day = (ms: number) => {
    const d = new Date(ms);
    return Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86_400_000;
  };
  return t('calamity.when', day(now) - day(at));
}
