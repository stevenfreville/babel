// Les icônes au trait doré (maquette art/ui/ui-jour-nuit, planche « Icônes »), sur une grille de 24.
// Une seule façon de les dessiner : trait fin, bouts ronds, et une lueur douce dont la largeur reste
// la même à l'écran quelle que soit la taille de l'icône.

import { StyleProp, View, ViewStyle } from 'react-native';
import Svg, { Path } from 'react-native-svg';
import { useColors } from '../theme';

/** Un cercle en tracé de chemin, pour garder chaque icône en un seul « d ». */
const O = (cx: number, cy: number, r: number) => `M${cx - r} ${cy}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0`;

export const ICON_PATHS = {
  temps: 'M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5',
  bois: `${O(7.5, 15.5, 3.5)}${O(7.5, 15.5, 1.2)}M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3`,
  briques: 'M3 13.5h8.5v5.5H3zM12.5 13.5H21v5.5h-8.5zM7.5 7.5H16v6H7.5z',
  marbre: 'M4 9l8-4 8 4-8 4zM4 9v6l8 4 8-4V9M12 13v6M7.5 10.6c1.2.4 2 1.2 2.6 2.2',
  population: `${O(9, 8, 3)}M3.5 19c0-3 2.5-5 5.5-5s5.5 2 5.5 5${O(17, 9, 2.4)}M15.5 14.2c2.8-.3 5 1.6 5 4.8`,
  maison: 'M4 11l8-6 8 6M6 10v9h12v-9M10 19v-5h4v5',
  maisonBrique: 'M4 11l8-6 8 6M6 10v9h12v-9M6 13.2h12M6 16.2h4M14 16.2h4M9 10.4v2.8M15 10.4v2.8M10 19v-3.6h4V19',
  // Une grosse demi-lame sur son établi, et la carrière : la fosse en gradins et la grue à crochet (Steven, 8 déc.).
  scierie: 'M5.2 16.5L3.7 14.1L5.9 13.5L5.6 10.8L7.8 11.2L8.7 8.6L10.5 9.9L12.5 7.9L13.5 9.9L16.1 9L16.2 11.2L19 11.5L18.1 13.5L20.5 15L18.8 16.5M10.2 16.5a1.8 1.8 0 0 1 3.6 0M2.5 16.5h19M5 16.5v4.5M19 16.5v4.5',
  briqueterie: 'M4 19a8 8 0 0 1 16 0zM10 19v-3a2 2 0 0 1 4 0v3M13 8c1-1.2 0-2.3 1-3.5',
  /** le jardin : un palmier derrière son muret */
  jardin: 'M3 20h18M4.5 20v-3h15v3M12 17c0-3 .4-5.6-.2-8M11.8 9C10 6.8 7.3 6.2 4.8 7.2M11.8 9c1.8-2.2 4.5-2.8 7-1.8M11.8 9C10.2 8.2 7.6 8.6 6 10.6M11.8 9c1.6-.8 4.2-.4 5.8 1.6M11.8 9c-.2-1.9.4-3.6 1.6-4.8',
  /** le marché : un étal sous son auvent à festons */
  marche: 'M5.5 4.5h13L21 9H3zM3 9a2.25 2.25 0 0 0 4.5 0a2.25 2.25 0 0 0 4.5 0a2.25 2.25 0 0 0 4.5 0a2.25 2.25 0 0 0 4.5 0M5 11.3V20M19 11.3V20M3.5 20h17M5 15.5h14',
  /** la fontaine : deux jets qui retombent dans le bassin */
  fontaine: 'M3.5 20h17M4.5 15.5h15l-1.2 4.5H5.7zM12 15.5V6M12 6c-1-2.4-5-2.2-5.5 2M12 6c1-2.4 5-2.2 5.5 2M8 11.5v1.5M16 11.5v1.5',
  /** la statue : un personnage debout, les bras au corps, sur son socle */
  statue: `${O(12, 4.8, 1.8)}M9.6 16l.6-5.2c-.9-2.2.2-3.6 1.8-3.6s2.7 1.4 1.8 3.6l.6 5.2M7.5 16h9v4.5h-9zM5.5 20.5h13`,
  /** une maison qui monte d'un niveau, parce qu'une belle chose est à côté d'elle */
  evolution: 'M2.5 13l6-5 6 5M4.5 11.8V20h8v-8.2M19 18V6.5M16.2 9.3L19 6.5l2.8 2.8',
  etage: 'M7 20v-7h10v7M8.5 13V9h7v4M10 9V5h4v4M5 20h14',
  /** la tour de l'icône de l'appli (gradins et arcades, 9 déc.), réduite à trois gradins pour rester lisible en petit */
  tour: 'M3.5 20h17M5.5 20L5.9 15.5H18.1L18.5 20M7.3 15.5L7.6 11.5H16.4L16.7 15.5M8.9 11.5L9.1 8H14.9L15.1 11.5M10.7 8V5h2.6v3M8.6 20v-1.6a1 1 0 0 1 2 0V20M13.4 20v-1.6a1 1 0 0 1 2 0V20',
  villa: 'M3 20h18M5 20v-9h14v9M3.5 11.5L12 5l8.5 6.5M10 20v-4h4v4M8 14h1.5M14.5 14h1.5',
  carriere: 'M2 13.5h6.5V16H11v2.5h6V16h2.5v-2.5H22M4 13.5V3.5h12M4 7L7.5 3.5M14.5 3.5V8.5a1.6 1.6 0 1 1-1.6 1.6',
  palais: 'M4 20h16M6 20v-6M10 20v-6M14 20v-6M18 20v-6M5 14h14M7 14a5 5 0 0 1 10 0M12 9V6',
  /** le marteau et la truelle croisés (Steven, 8 décembre ; dessinés dans art/ui/ui-raffinee/icones_batir.py) */
  batir: 'M14.83 2.67L21.33 9.17L18.86 11.65L13.2 5.99L13.2 4.29ZM15.61 8.39L5.64 18.36M3.87 3.87L6.2 4.08L8.25 4.72L9.88 5.64L10.66 6.84L10.23 8.25L9.38 9.38L8.25 10.23L6.84 10.66L5.64 9.88L4.72 8.25L4.08 6.2ZM9.45 9.45L12.42 12.42M11.65 13.2L13.2 11.65L19.14 17.59L17.59 19.14Z',
  batisseur: `${O(12, 9.5, 3)}M8.2 8a3.8 3.8 0 0 1 7.6 0M7.5 8h9M5.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6`,
  chantier: 'M7 20V4h12M7 8l4-4M17 4v5M15.5 9h3v3h-3zM4 20h6',
  ruine: 'M3 20h18M5 20v-8l2.5-1.5 1 2 2-2.5V20M14 20v-5l2 1 1.5-2 1.5 1V20',
  /** la solidité d'un bâtiment (sa fiche) : un écu */
  solidite: 'M12 3l7 2.8v5.4c0 4.4-2.9 7.9-7 9.8-4.1-1.9-7-5.4-7-9.8V5.8zM12 7.5v9',
  /**
   * Une calamité qu'on ne connaît pas encore : une spirale, toujours en braise. Avant qu'elle frappe, c'est la
   * seule icône (docs/calamites.md, « La règle des mots ») ; les cinq suivantes n'apparaissent qu'après.
   */
  calamite: 'M12 12a1.5 1.5 0 0 1 3 0a3 3 0 0 1-6 0a4.5 4.5 0 0 1 9 0a6 6 0 0 1-12 0a7.5 7.5 0 0 1 7.5-7.5',
  /** la Menace du jour, de 0 à 100 (la pilule du haut) : un nuage qui regarde la cité, l'ancien œil peint redessiné au trait */
  menace: `M5.5 19A3.5 3.5 0 0 1 4.2 12.3A4 4 0 0 1 8.5 6.6A4.6 4.6 0 0 1 16.4 6.8A4 4 0 0 1 19.8 12.3A3.5 3.5 0 0 1 18.5 19zM7 13Q12 8.5 17 13Q12 17.5 7 13z${O(12, 13, 2.1)}`,
  feu: 'M12 21c-3.5 0-5.5-2.4-5.5-5.3 0-3.2 2.6-4.6 3.3-7.7 1.9 1.3 2.6 3 2.6 4.4.8-.7 1.3-1.8 1.4-3 1.7 1.6 3.7 3.7 3.7 6.3 0 2.9-2 5.3-5.5 5.3zM17.5 3l-1.6 2.6M20.5 5l-1.6 2.6',
  sable: 'M3 8h10a2.5 2.5 0 1 0-2.5-2.5M3 12h14a2.5 2.5 0 1 1-2.5 2.5M3 16h6M12 16h2M3 20h9',
  seisme: 'M3 20h18M3 13h4l2-4 3 8 2.5-6 1.5 2H21',
  crue: 'M3 9c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0M3 14c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0M3 19c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0',
  foudre: 'M13 3L5 13.5h6L10 21l8-10.5h-6z',
  palier: 'M4 20V9l4-3 4 3 4-3 4 3v11M3 20h18M9 20v-4a3 3 0 0 1 6 0v4',
  zone: 'M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5',
  coche: 'M5 12.5l4.5 4.5L19 7.5',
  cadenas: 'M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2zM8 11V8a4 4 0 0 1 8 0v3',
  reglages: `M4 7h10M18 7h2M4 17h4M12 17h8${O(16, 7, 2)}${O(10, 17, 2)}`,
  fermer: 'M6 6l12 12M18 6L6 18',
  retour: 'M15 5l-7 7 7 7',
  fleche: 'M5 12h13M13 6l6 6-6 6',
  /** la pilule du haut ouvre le récap juste dessous (retourné quand il est ouvert) ; la flèche, elle, ouvre un panneau */
  chevron: 'M7 9.5l5 5 5-5',
  /** la petite flèche des bâtiments qu'on peut améliorer, au-dessus de son point de lumière (UpMark) */
  haut: 'M7 14.5l5-5 5 5',
  /** un téléphone : « Mes applis », et l'autorisation d'afficher Calamity par-dessus les applis */
  applis: 'M8 2.5h8a2 2 0 0 1 2 2v15a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2v-15a2 2 0 0 1 2-2zM10.5 18.5h3',
  loupe: `${O(10.5, 10.5, 6)}M15 15l5.5 5.5`,
  cloche: 'M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15zM10 20.5a2 2 0 0 0 4 0',
  /** un haut-parleur et ses deux ondes : « Sons », dans Réglages */
  son: 'M4.5 9.5h3l4.5-4v13l-4.5-4h-3zM15.5 9.2a4 4 0 0 1 0 5.6M18 6.5a7.6 7.6 0 0 1 0 11',
  /** un tambour et sa baguette : « Musique », dans Réglages */
  musique: 'M4 11a8 3 0 1 0 16 0a8 3 0 1 0-16 0M4 11v6a8 3 0 0 0 16 0v-6M14 10.6L20.5 4',
  /** une case de la cité, posée sur une autre (« Touche une case libre ») */
  case: 'M12 5l9 5-9 5-9-5zM3 14l9 5 9-5',
  /** une mire : la vue revient sur la tour (« Recentrer ») */
  recentrer: `${O(12, 12, 6.5)}${O(12, 12, 1.6)}M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3`,
  /** quatre flèches en croix : changer un bâtiment de place (l'anneau « Déplacer » de sa fiche) */
  deplacer: 'M12 3.5v17M3.5 12h17M9.5 6l2.5-2.5L14.5 6M9.5 18l2.5 2.5 2.5-2.5M6 9.5L3.5 12 6 14.5M18 9.5l2.5 2.5-2.5 2.5',
} as const;

export type IconName = keyof typeof ICON_PATHS;

/**
 * Une icône au trait fin avec sa lueur (deux traits larges et pâles sous le trait net).
 * `color` remplace l'or du thème : jade pour un gain, braise pour un manque, gris pour un bâtiment verrouillé.
 */
export function Icon({ name, size, color, weight, style }: {
  name: IconName; size: number; color?: string; style?: StyleProp<ViewStyle>;
  /** un trait plus épais que d'habitude (la petite flèche d'UpMark) */
  weight?: number;
}) {
  const c = useColors();
  const d = ICON_PATHS[name];
  const unit = 26 / size; // unités de la grille par pixel
  const w = weight ?? (size >= 40 ? 1.2 : size >= 28 ? 1.35 : 1.5);
  const glowPx = size < 20 ? 2.2 : 3;
  const glow = color ?? c.iconGlow;
  return (
    <View pointerEvents="none" style={[{ width: size, height: size }, style]}>
      <Svg width={size} height={size} viewBox="-1 -1 26 26" fill="none">
        <Path
          d={d} stroke={glow} strokeOpacity={c.dark ? 0.14 : 0.2} strokeWidth={w + glowPx * unit}
          strokeLinecap="round" strokeLinejoin="round"
        />
        <Path
          d={d} stroke={glow} strokeOpacity={c.dark ? 0.26 : 0.3} strokeWidth={w + (glowPx / 2) * unit}
          strokeLinecap="round" strokeLinejoin="round"
        />
        <Path d={d} stroke={color ?? c.icon} strokeWidth={w} strokeLinecap="round" strokeLinejoin="round" />
      </Svg>
    </View>
  );
}
