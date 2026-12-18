// Les jetons de l'interface : couleurs (jour et nuit), police, tailles de texte, espacements, hauteurs.
// Les écrans ne prennent jamais une couleur ou une taille à la main : ils passent par le kit (ui/kit),
// qui lit ces jetons. Les règles d'usage sont dans docs/ui-guidelines.md.
// L'interface suit l'heure du téléphone, avec la même courbe que le ciel de la cité (game/scripts/day_cycle.gd).

import { createContext, useContext, useEffect, useRef, useState, useSyncExternalStore } from 'react';

export interface Palette {
  dark: boolean;
  text: string;
  textDim: string;
  /** gains (jade) et pertes ou manques (braise) */
  gain: string;
  gainBg: string;
  gainBorder: string;
  loss: string;
  lossBg: string;
  lossBorder: string;
  /**
   * le verre posé sur la cité : les bulles (calamité, absence), la consigne, le récap. Translucide : Godot floute
   * la cité dessous (ui/frost.ts), c'est du verre dépoli, pas du blanc (Steven, 8 décembre).
   */
  glass: string;
  glassBorder: string;
  /** dans un panneau : cartes, badges, choix, boutons secondaires ; et l'état choisi */
  card: string;
  cardBorder: string;
  cardOn: string;
  cardOnBorder: string;
  /** le trait doré des icônes et sa lueur */
  icon: string;
  iconGlow: string;
  /**
   * Les anneaux posés sur la cité (réglages, recentrer, le cadran de la Menace) : un filet fin et un aplat
   * léger, sans verre ni lueur. L'anneau principal (Bâtir, le choix au centre de Bâtir) : filet doré, et un aplat doré
   * posé sur la teinte du voile, pour que l'icône se lise aussi devant une grande cité.
   */
  ring: string;
  ringFill: string;
  accentFill: string;
  /** le bouton principal : un aplat doré, sans dégradé ni halo (Steven, 8 décembre), et son texte */
  primary: string;
  onPrimary: string;
  track: string;
  /** le halo du texte posé directement sur la cité */
  shade: string;
  /** le voile en haut et en bas de l'écran, pour lire par-dessus la cité */
  scrimTop: string;
  scrimBottom: string;
  /**
   * la teinte des voiles, en « r, g, b » : celui des panneaux (il monte du bas, de transparent à presque plein)
   * et ceux du haut et du bas de l'écran. Pour une opacité : veil(c, 0.9).
   */
  veilRgb: string;
}

/** La teinte du voile à cette opacité (0 : transparent, sans virer au gris dans un dégradé). */
export const veil = (c: Palette, alpha: number) => `rgba(${c.veilRgb}, ${alpha})`;

export const NIGHT: Palette = {
  dark: true,
  text: '#F4EDE2',
  textDim: '#BDB6C9',
  gain: '#7FE3BC',
  gainBg: 'rgba(127, 227, 188, 0.12)',
  gainBorder: 'rgba(127, 227, 188, 0.32)',
  loss: '#FF9A66',
  lossBg: 'rgba(255, 154, 102, 0.12)',
  lossBorder: 'rgba(255, 154, 102, 0.4)',
  glass: 'rgba(16, 20, 42, 0.58)',
  glassBorder: 'rgba(232, 190, 130, 0.4)',
  card: 'rgba(255, 245, 225, 0.06)',
  cardBorder: 'rgba(240, 225, 200, 0.14)',
  cardOn: 'rgba(234, 185, 122, 0.15)',
  cardOnBorder: '#EAB97A',
  icon: '#EAB97A',
  iconGlow: '#F2BE6E',
  ring: 'rgba(244, 237, 226, 0.42)',
  ringFill: 'rgba(8, 10, 26, 0.34)',
  accentFill: 'rgba(67, 56, 51, 0.58)',
  primary: '#EAB97A',
  onPrimary: '#2A1D10',
  track: 'rgba(244, 237, 226, 0.3)',
  shade: 'rgba(6, 8, 22, 0.92)',
  scrimTop: 'rgba(8, 10, 26, 0.55)',
  scrimBottom: 'rgba(8, 10, 26, 0.5)',
  veilRgb: '8, 10, 26',
};

// Le jour de la maquette retenue (art/ui/ui-raffinee, « Ligne et cadran ») : un brun plus profond pour le texte,
// un or plus sombre qui se lit sur le sable clair, et un voile crème au lieu de pilules de verre.
export const DAY: Palette = {
  dark: false,
  text: '#2E2216',
  textDim: '#5E4E3B',
  gain: '#1B7455',
  gainBg: 'rgba(27, 116, 85, 0.08)',
  gainBorder: 'rgba(27, 116, 85, 0.28)',
  loss: '#B8471B',
  lossBg: 'rgba(184, 71, 27, 0.08)',
  lossBorder: 'rgba(184, 71, 27, 0.3)',
  glass: 'rgba(252, 241, 222, 0.58)',
  glassBorder: 'rgba(176, 122, 52, 0.42)',
  card: 'rgba(255, 250, 240, 0.5)',
  cardBorder: 'rgba(176, 122, 52, 0.24)',
  cardOn: 'rgba(168, 105, 30, 0.13)',
  cardOnBorder: '#A8691E',
  icon: '#A8691E',
  iconGlow: '#FFBE64',
  ring: 'rgba(46, 34, 22, 0.38)',
  ringFill: 'rgba(255, 243, 224, 0.34)',
  accentFill: 'rgba(237, 214, 183, 0.6)',
  primary: '#A8691E',
  onPrimary: '#FFF7EA',
  track: 'rgba(46, 34, 22, 0.3)',
  shade: 'rgba(255, 246, 228, 0.95)',
  scrimTop: 'rgba(255, 243, 224, 0.6)',
  scrimBottom: 'rgba(255, 243, 224, 0.5)',
  veilRgb: '255, 243, 224',
};

/** Jost, la police de la maquette retenue, chargée dans _layout.tsx.
 *  Sur Android, ne jamais mettre de fontWeight avec ces polices : changer de fontFamily. */
export const font = {
  light: 'Jost_300Light',
  regular: 'Jost_400Regular',
  medium: 'Jost_500Medium',
  semi: 'Jost_500Medium',
  bold: 'Jost_600SemiBold',
  /** le plus gras qu'on charge */
  heavy: 'Jost_600SemiBold',
};

/**
 * Les neuf tailles de texte. Rien d'autre. Comme la maquette : du léger pour les grands chiffres, du normal
 * pour le texte et les chiffres, du moyen pour les noms et les intitulés en capitales espacées.
 */
export const type = {
  /** le nom de l'appli, au premier lancement */
  display: { fontFamily: font.light, fontSize: 64, lineHeight: 72 },
  /** le compte à rebours du focus, dans son anneau */
  clock: { fontFamily: font.light, fontSize: 54, lineHeight: 58 },
  /** le titre d'un panneau (« La maison »), le nom du choix au centre de Bâtir */
  title: { fontFamily: font.regular, fontSize: 21, lineHeight: 27 },
  /** un nom dans une carte, le libellé d'un bouton secondaire ou d'un choix */
  heading: { fontFamily: font.medium, fontSize: 15, lineHeight: 20 },
  /** le libellé du bouton principal, en capitales espacées (le bouton les met lui-même) */
  button: { fontFamily: font.medium, fontSize: 13, lineHeight: 17, letterSpacing: 3.6 },
  /** un chiffre sur la cité ou dans un badge */
  value: { fontFamily: font.regular, fontSize: 18, lineHeight: 24 },
  /** le texte courant */
  body: { fontFamily: font.regular, fontSize: 15, lineHeight: 21 },
  /** les précisions, en dessous */
  caption: { fontFamily: font.regular, fontSize: 13, lineHeight: 18 },
  /** un intitulé en capitales espacées (« BOURG », « BÂTIR », « DURÉE DU FOCUS ») */
  label: { fontFamily: font.medium, fontSize: 11, lineHeight: 15, letterSpacing: 3.3 },
} as const;
export type TypeName = keyof typeof type;

/** Les espacements : 4, 8, 12, 16, 20, 24. */
export const space = { xs: 4, sm: 8, md: 12, lg: 16, xl: 20, xxl: 24 } as const;

/** Les hauteurs. Pilules, badges et boutons sont toujours arrondis à la moitié de leur hauteur. */
export const size = {
  /** bouton principal dans un panneau ; `large` pour l'écran du premier lancement */
  primary: 56,
  primaryLarge: 64,
  /** bouton secondaire, choix de durée */
  secondary: 52,
  /** anneau (fermer, retour, réglages, recentrer) */
  disc: 48,
  /** le cadran de la Menace, en haut à gauche de l'accueil */
  gauge: 64,
  /** l'anneau en tête d'un panneau, les voisins du choix au centre de Bâtir */
  ringSmall: 56,
  /** l'anneau Bâtir de l'accueil ; le choix au centre de Bâtir */
  ring: 76,
  ringBig: 84,
  /** le tour du chrono, pendant le focus */
  dial: 212,
  /** l'anneau qu'on maintient (la dernière brique), et celui de son icône */
  hold: 132,
  holdIn: 96,
  /** badge */
  badge: 32,
  /** taille minimale d'une zone qu'on touche */
  tap: 48,
  /** une rangée de liste (Réglages, Mes applis), l'icône d'appli dedans, la coche à droite */
  row: 64,
  appIcon: 40,
  check: 28,
} as const;

/**
 * Le bas du haut de l'accueil (le cadran, puis le fil du palier), sous la marge du haut du téléphone, plus un écart :
 * les bulles se posent là, et un panneau ne monte jamais plus haut (au-delà, son contenu défile).
 */
export const HUD_BOTTOM = space.sm + size.gauge + size.tap + space.md;

/** Le rayon des surfaces qui ne sont pas des pilules (cartes, encart du récap). */
export const radius = { card: 22 } as const;

/** Les tailles d'icône : dans un badge, dans une pilule ou un disque, dans une carte, en grand. */
export const iconSize = { badge: 18, bar: 22, card: 30, hero: 36 } as const;

export const ThemeContext = createContext<Palette>(NIGHT);

/** La palette du moment (jour ou nuit). */
export const useColors = () => useContext(ThemeContext);

/** Des styles qui dépendent de la palette : calculés une fois par palette, puis gardés. */
export function themed<T>(make: (c: Palette) => T): () => T {
  const cache = new Map<Palette, T>();
  return function useThemed() {
    const c = useColors();
    let s = cache.get(c);
    if (!s) {
      s = make(c);
      cache.set(c, s);
    }
    return s;
  };
}

const smoothstep = (a: number, b: number, x: number) => {
  const t = Math.min(1, Math.max(0, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};

/** Nuit dans la cité, à l'heure du téléphone : même calcul que DayCycle.apply() (vers 18 h 20 à 5 h 40). */
export function isNight(date = new Date()): boolean {
  const t = (date.getHours() * 3600 + date.getMinutes() * 60 + date.getSeconds()) / 86400;
  const h = -Math.cos(t * 2 * Math.PI);
  return 1 - smoothstep(-0.3, 0.12, h) > 0.5;
}

/** Pour essayer les deux thèmes depuis le panneau Dev, sans attendre le soir. */
export type ThemeMode = 'auto' | 'day' | 'night';
let mode: ThemeMode = 'auto';
/** La nuit que la cité affiche vraiment (lue chaque seconde), null tant qu'elle ne répond pas. */
let cityNight: boolean | null = null;
const listeners = new Set<() => void>();
const subscribe = (l: () => void) => {
  listeners.add(l);
  return () => {
    listeners.delete(l);
  };
};
export function setThemeMode(m: ThemeMode): void {
  mode = m;
  listeners.forEach((l) => l());
}
export function useThemeMode(): ThemeMode {
  return useSyncExternalStore(subscribe, () => mode);
}
/**
 * La cité dit si elle est de nuit : l'interface suit son ciel, même quand son heure est imposée
 * (panneau Dev, fichier de test) ou que l'appli redémarre.
 */
export function setCityNight(n: boolean): void {
  if (n === cityNight) return;
  cityNight = n;
  listeners.forEach((l) => l());
}

// Le passage du jour à la nuit : l'interface change de teinte avec le ciel, en une seconde et demie. Quelques palettes
// intermédiaires, calculées une fois : les styles de chacune sont gardés comme ceux du jour et de la nuit (themed).
const DUSK_STEPS = 10;
const DUSK_MS = 1500;
let dusk: Palette[] | null = null;

type Rgba = [number, number, number, number];
function rgba(color: string): Rgba {
  if (color.startsWith('#')) {
    const n = parseInt(color.slice(1), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255, 1];
  }
  const [r = 0, g = 0, b = 0, a = 1] = (color.match(/[\d.]+/g) ?? []).map(Number);
  return [r, g, b, a];
}

/** La palette entre celle du jour (k = 0) et celle de la nuit (k = 1). */
export function mixPalette(k: number): Palette {
  if (k <= 0) return DAY;
  if (k >= 1) return NIGHT;
  const out: Record<string, string | boolean> = { dark: k > 0.5 };
  for (const key of Object.keys(DAY) as (keyof Palette)[]) {
    const a = DAY[key];
    const b = NIGHT[key];
    if (typeof a !== 'string' || typeof b !== 'string') continue;
    const bare = key === 'veilRgb';
    const from = rgba(a);
    const to = rgba(b);
    const [r, g, bl, al] = from.map((v, i) => v + (to[i]! - v) * k) as Rgba;
    const rgb = [r, g, bl].map(Math.round).join(', ');
    out[key] = bare ? rgb : `rgba(${rgb}, ${Math.round(al * 1000) / 1000})`;
  }
  return out as unknown as Palette;
}

/** Va d'une palette à l'autre par les intermédiaires ; la première est là tout de suite. */
function useDusk(night: boolean): Palette {
  const to = night ? DUSK_STEPS : 0;
  const [at, setAt] = useState(to);
  const now = useRef(at);
  useEffect(() => {
    if (now.current === to) return;
    const timer = setInterval(() => {
      now.current += Math.sign(to - now.current);
      setAt(now.current);
      if (now.current === to) clearInterval(timer);
    }, DUSK_MS / DUSK_STEPS);
    return () => clearInterval(timer);
  }, [to]);
  dusk ??= Array.from({ length: DUSK_STEPS + 1 }, (_, i) => mixPalette(i / DUSK_STEPS));
  return dusk[at]!;
}

/**
 * La palette du ciel de la cité ; avant que la cité réponde, celle de l'heure, revue toutes les 30 secondes.
 * À poser une fois, en haut de l'appli.
 */
export function useDayNight(): Palette {
  const m = useThemeMode();
  const city = useSyncExternalStore(subscribe, () => cityNight);
  const [night, setNight] = useState(isNight);
  useEffect(() => {
    const id = setInterval(() => setNight(isNight()), 30_000);
    return () => clearInterval(id);
  }, []);
  return useDusk(m !== 'auto' ? m === 'night' : city ?? night);
}

/** Les anciennes couleurs fixes (nuit), pour le panneau Dev et l'écran d'erreur. Pas pour un nouvel écran. */
export const colors = {
  night: '#141A33',
  glass: 'rgba(23, 17, 11, 0.72)',
  glassSheet: 'rgba(14, 17, 36, 0.9)',
  glassLight: 'rgba(246, 238, 223, 0.1)',
  glassLighter: 'rgba(246, 238, 223, 0.16)',
  gold: 'rgba(242, 199, 122, 0.55)',
  goldSoft: 'rgba(242, 199, 122, 0.3)',
  goldGlow: 'rgba(255, 226, 160, 0.6)',
  goldBright: '#F2C46B',
  goldLight: '#F7D488',
  goldDeep: '#E9B452',
  goldText: '#3A2210',
  jade: '#6FE3B4',
  ember: '#FF8048',
  emberText: '#FFB08A',
  text: '#F6EEDF',
  textDim: '#D9CCB6',
  hairline: 'rgba(246, 238, 223, 0.2)',
  track: 'rgba(246, 238, 223, 0.16)',
};

/** Taille minimale d'une zone qu'on touche. */
export const TAP = size.tap;
