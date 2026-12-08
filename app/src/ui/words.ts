// Ce que l'interface écrit : durées, prix, gains, noms des bâtiments avec leur article.
// Les chiffres viennent des règles (src/rules) ; ici on ne fait que les mettre en phrases.

import { BUILDINGS, BuildingType, Cost, FLOOR_POP, Kingdom, MATERIALS, Material, PlaceError, TIERS, building } from '../rules';
import type { IconName } from './Glass';

const MAT: Record<Material, { one: string; many: string }> = {
  wood: { one: 'bois', many: 'bois' },
  brick: { one: 'brique', many: 'briques' },
  marble: { one: 'marbre', many: 'marbre' },
};

export function matName(m: Material, n: number): string {
  return n > 1 ? MAT[m].many : MAT[m].one;
}

/** « 25 min », « 1 h », « 1 h 05 ». */
export function minutes(min: number): string {
  const m = Math.max(0, Math.ceil(min - 1e-9));
  if (m < 60) return `${m} min`;
  const h = Math.floor(m / 60);
  const r = m % 60;
  return r === 0 ? `${h} h` : `${h} h ${String(r).padStart(2, '0')}`;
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

export function buildGain(type: BuildingType | 'floor', from?: BuildingType): Gain {
  if (type === 'floor') return { icon: 'population', text: `+${FLOOR_POP}`, said: `+${FLOOR_POP} habitants` };
  const d = BUILDINGS[type];
  if (d.makes) {
    const n = d.makes.perHour;
    return { icon: MAT_ICON[d.makes.material], text: `+${n}/h`, said: `+${n} ${matName(d.makes.material, n)} par heure` };
  }
  const n = d.pop - (from ? BUILDINGS[from].pop : 0);
  return { icon: 'population', text: `+${n}`, said: `+${n} habitants` };
}

/** « 40 bois », « 40 bois, 30 briques ». */
export function costText(cost: Cost): string {
  const parts = MATERIALS.filter((m) => (cost[m] ?? 0) > 0).map((m) => `${cost[m]} ${matName(m, cost[m]!)}`);
  return parts.length ? parts.join(', ') : 'gratuit';
}

/** Ce que rapporte un bâtiment, une fois debout. */
export function gainText(type: BuildingType): string {
  const d = BUILDINGS[type];
  if (d.makes) return `+${d.makes.perHour} ${matName(d.makes.material, d.makes.perHour)} par heure`;
  return `+${d.pop} habitants`;
}

/** Avec l'article : « ta maison », « ton palais ». */
const OWN: Record<BuildingType, string> = {
  house: 'ta maison',
  sawmill: 'ta scierie',
  brickworks: 'ta briqueterie',
  brickHouse: 'ta maison de brique',
  villa: 'ta villa',
  quarry: 'ta carrière',
  palace: 'ton palais',
};

export function ownName(type: BuildingType | 'floor', floor?: number): string {
  return type === 'floor' ? `l'étage ${floor}` : OWN[type];
}

/** « La maison », « Le palais » : en début de phrase. */
export function theName(type: BuildingType | 'floor', floor?: number): string {
  if (type === 'floor') return `L'étage ${floor}`;
  const own = OWN[type];
  return own.startsWith('ton ') ? `Le ${own.slice(4)}` : `La ${own.slice(3)}`;
}

/** Avec un article indéfini : « une villa », « un palais ». */
export function aName(type: BuildingType): string {
  const own = OWN[type];
  return own.startsWith('ton ') ? `un ${own.slice(4)}` : `une ${own.slice(3)}`;
}

/** Icône d'un bâtiment (planche art/ui/planches/planche-v1.jpg pour ceux de la v1). */
const ICON: Record<BuildingType, IconName> = {
  house: 'maison',
  sawmill: 'scierie',
  brickworks: 'briqueterie',
  brickHouse: 'maisonBrique',
  villa: 'villa',
  quarry: 'carriere',
  palace: 'palais',
};

export function buildingIcon(type: BuildingType): IconName {
  return ICON[type];
}

/**
 * Le chantier en tête de file : celui que le prochain focus fait avancer, le seul qui peut être à moitié fait.
 * `left` et `total` en minutes de focus. null si la file est vide.
 */
export function headSite(k: Kingdom): {
  type: BuildingType | 'floor'; floor?: number; icon: IconName; rebuild: boolean; left: number; total: number;
} | null {
  const q = k.queue[0];
  if (!q) return null;
  if (q.kind === 'floor') {
    return { type: 'floor', floor: k.floors + 1, icon: 'etage', rebuild: false, left: q.minutesLeft, total: q.minutesTotal };
  }
  const type = building(k, q.id)?.type ?? 'house';
  return { type, icon: ICON[type], rebuild: q.rebuild, left: q.minutesLeft, total: q.minutesTotal };
}

export const MAT_ICON: Record<Material, IconName> = { wood: 'bois', brick: 'briques', marble: 'marbre' };

/** « Au Bourg », « À la Ville », « À l'Empire ». */
export function atTier(tier: number): string {
  const name = TIERS[tier]!.name;
  if (name === 'Bourg') return 'Au Bourg';
  if (name === 'Ville') return 'À la Ville';
  if (name === 'Empire') return "À l'Empire";
  return `Au ${name}`;
}

/** Un palier avec son article : « une ville » (un) ou « la ville » (le). */
const TIER_WORDS: Record<string, { un: string; le: string }> = {
  Village: { un: 'un village', le: 'le village' },
  Bourg: { un: 'un bourg', le: 'le bourg' },
  Ville: { un: 'une ville', le: 'la ville' },
  Empire: { un: 'un empire', le: "l'empire" },
};

export function tierName(tier: number, article: 'un' | 'le'): string {
  const name = TIERS[tier]!.name;
  return TIER_WORDS[name]?.[article] ?? name.toLowerCase();
}

/** La première lettre en capitale : « La ville devient... ». */
export const capitalize = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

export function placeErrorText(e: PlaceError): string {
  switch (e) {
    case 'taken': return 'Cette case est déjà prise.';
    case 'tower': return 'Cette place revient à la tour.';
    case 'outside': return 'Hors de la zone où l’on bâtit.';
    case 'water': return 'Dans le fleuve : choisis une case sur le sable.';
  }
}

/**
 * « 19 min » : le focus qu'il reste à faire sur un chantier, arrondi vers le haut, dans une phrase (« encore
 * 19 min »). L'étiquette au sablier de la cité, elle, n'écrit que le nombre (focusNum, citySnapshot).
 * `_total` est gardé pour les appels existants.
 */
export function siteTag(left: number, _total?: number): string {
  return minutes(left);
}

export const plural = (n: number, one: string, many: string) => (n > 1 ? many : one);
