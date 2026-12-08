// Les jetons de l'interface : couleurs (jour et nuit), police, tailles de texte, espacements, hauteurs.
// Les écrans ne prennent jamais une couleur ou une taille à la main : ils passent par le kit (ui/kit),
// qui lit ces jetons. Les règles d'usage sont dans docs/ui-guidelines.md.
// L'interface suit l'heure du téléphone, avec la même courbe que le ciel de la cité (game/scripts/day_cycle.gd).

import { createContext, useContext, useEffect, useState, useSyncExternalStore } from 'react';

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
   * le verre posé sur la cité : pilules, badges, boutons secondaires, disques. Translucide : Godot floute la
   * cité dessous (ui/frost.ts), c'est du verre dépoli, pas du blanc (Steven, 8 décembre).
   */
  glass: string;
  glassBorder: string;
  /** le bord des disques (fermer, retour, réglages) : la couleur de leur icône, pour qu'ils soient d'une pièce */
  discBorder: string;
  /** les panneaux du bas, du même verre dépoli, un peu plus dense, et leur filet doré */
  sheet: string;
  sheetEdge: string;
  sheetGlow: string;
  /** dans un panneau : cartes, badges, choix, boutons secondaires ; et l'état choisi */
  card: string;
  cardBorder: string;
  cardOn: string;
  cardOnBorder: string;
  /** le trait doré des icônes et sa lueur */
  icon: string;
  iconGlow: string;
  /** le bouton crème, seule action principale d'un écran */
  creamTop: string;
  creamBottom: string;
  creamText: string;
  creamGlow: string;
  track: string;
  /** l'ombre douce du texte posé directement sur la cité */
  shade: string;
  /** le voile en haut et en bas de l'écran, pour lire par-dessus la cité */
  scrimTop: string;
  scrimBottom: string;
}

export const NIGHT: Palette = {
  dark: true,
  text: '#F3EBDD',
  textDim: '#B4B0C8',
  gain: '#6FE3B4',
  gainBg: 'rgba(111, 227, 180, 0.12)',
  gainBorder: 'rgba(111, 227, 180, 0.32)',
  loss: '#FF9A66',
  lossBg: 'rgba(255, 154, 102, 0.12)',
  lossBorder: 'rgba(255, 154, 102, 0.4)',
  glass: 'rgba(16, 20, 42, 0.58)',
  glassBorder: 'rgba(232, 190, 130, 0.45)',
  discBorder: 'rgba(234, 185, 122, 0.75)',
  sheet: 'rgba(14, 17, 36, 0.76)',
  sheetEdge: 'rgba(240, 200, 140, 0.7)',
  sheetGlow: 'rgba(255, 210, 140, 0.1)',
  card: 'rgba(255, 245, 225, 0.06)',
  cardBorder: 'rgba(240, 225, 200, 0.16)',
  cardOn: 'rgba(242, 200, 140, 0.12)',
  cardOnBorder: '#F2D39A',
  icon: '#EAB97A',
  iconGlow: '#F2BE6E',
  creamTop: '#F8E8CB',
  creamBottom: '#E8C48E',
  creamText: '#4A2E18',
  creamGlow: 'rgba(255, 200, 130, 0.5)',
  track: 'rgba(240, 230, 210, 0.16)',
  shade: 'rgba(10, 12, 30, 0.9)',
  scrimTop: 'rgba(12, 14, 32, 0.42)',
  scrimBottom: 'rgba(12, 14, 32, 0.5)',
};

export const DAY: Palette = {
  dark: false,
  text: '#3B2A1B',
  textDim: '#7A6550',
  gain: '#137A57',
  gainBg: 'rgba(19, 122, 87, 0.08)',
  gainBorder: 'rgba(19, 122, 87, 0.28)',
  loss: '#B8471B',
  lossBg: 'rgba(184, 71, 27, 0.08)',
  lossBorder: 'rgba(184, 71, 27, 0.3)',
  glass: 'rgba(255, 250, 241, 0.62)',
  glassBorder: 'rgba(206, 150, 70, 0.55)',
  discBorder: 'rgba(201, 132, 36, 0.7)',
  sheet: 'rgba(255, 249, 238, 0.8)',
  sheetEdge: 'rgba(214, 160, 80, 0.85)',
  sheetGlow: 'rgba(255, 196, 110, 0.14)',
  card: 'rgba(255, 255, 255, 0.5)',
  cardBorder: 'rgba(200, 150, 80, 0.3)',
  cardOn: 'rgba(255, 234, 196, 0.95)',
  cardOnBorder: '#D49A45',
  icon: '#C98424',
  iconGlow: '#FFBE5A',
  creamTop: '#FFF6E4',
  creamBottom: '#F2D29A',
  creamText: '#4A2E18',
  creamGlow: 'rgba(230, 170, 80, 0.45)',
  track: 'rgba(120, 90, 50, 0.16)',
  shade: 'rgba(255, 248, 235, 0.95)',
  scrimTop: 'rgba(255, 247, 234, 0.3)',
  scrimBottom: 'rgba(255, 247, 234, 0.4)',
};

/** Quicksand, la police ronde et légère de la maquette, chargée dans _layout.tsx.
 *  Sur Android, ne jamais mettre de fontWeight avec ces polices : changer de fontFamily. */
export const font = {
  light: 'Quicksand_300Light',
  regular: 'Quicksand_400Regular',
  medium: 'Quicksand_500Medium',
  semi: 'Quicksand_600SemiBold',
  bold: 'Quicksand_700Bold',
  /** Quicksand s'arrête au gras (700) */
  heavy: 'Quicksand_700Bold',
};

/**
 * Les huit tailles de texte. Rien d'autre. Comme la maquette : du demi-gras pour les titres et les boutons,
 * du moyen pour les chiffres et le texte, le gras seulement pour les intitulés en capitales.
 */
export const type = {
  /** le compte à rebours du focus */
  display: { fontFamily: font.light, fontSize: 64, lineHeight: 72 },
  /** le titre d'un panneau (« Bâtir », « La maison »), le gros « Bâtir » de l'accueil */
  title: { fontFamily: font.semi, fontSize: 22, lineHeight: 27 },
  /** un nom dans une carte, le libellé d'un bouton secondaire ou d'un choix */
  heading: { fontFamily: font.semi, fontSize: 15, lineHeight: 20 },
  /** le libellé du bouton crème */
  button: { fontFamily: font.semi, fontSize: 19, lineHeight: 23 },
  /** un chiffre dans une pilule ou un badge */
  value: { fontFamily: font.medium, fontSize: 17, lineHeight: 22 },
  /** le texte courant */
  body: { fontFamily: font.medium, fontSize: 15, lineHeight: 21 },
  /** les précisions, en dessous */
  caption: { fontFamily: font.medium, fontSize: 13, lineHeight: 18 },
  /** l'intitulé d'une rangée, en capitales */
  label: { fontFamily: font.bold, fontSize: 12, lineHeight: 16, letterSpacing: 1.3 },
} as const;
export type TypeName = keyof typeof type;

/** Les espacements : 4, 8, 12, 16, 20, 24. */
export const space = { xs: 4, sm: 8, md: 12, lg: 16, xl: 20, xxl: 24 } as const;

/** Les hauteurs. Pilules, badges et boutons sont toujours arrondis à la moitié de leur hauteur. */
export const size = {
  /** la pilule du haut sur la cité */
  bar: 54,
  /** bouton crème : dans un panneau, et le gros « Bâtir » de l'accueil */
  primary: 60,
  primaryLarge: 70,
  /** bouton secondaire, choix de durée */
  secondary: 52,
  /** bouton rond (fermer, retour, réglages) */
  disc: 48,
  /** badge */
  badge: 32,
  /** taille minimale d'une zone qu'on touche */
  tap: 48,
  /** une rangée de liste (Réglages, Mes applis), l'icône d'appli dedans, la coche à droite */
  row: 64,
  appIcon: 40,
  check: 28,
} as const;

/** Les rayons des surfaces qui ne sont pas des pilules. */
export const radius = { card: 22, sheet: 30 } as const;

/** Les tailles d'icône : dans un badge, dans une pilule, dans une carte, en tête de panneau. */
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
  if (m !== 'auto') return m === 'night' ? NIGHT : DAY;
  return (city ?? night) ? NIGHT : DAY;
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
