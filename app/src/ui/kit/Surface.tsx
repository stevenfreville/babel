// Les surfaces : la pilule de verre posée sur la cité, le panneau du bas, la carte dans un panneau.
// Un panneau dit à ce qu'il contient qu'il est un panneau (OnSheet) : badges, boutons secondaires et
// disques prennent alors la teinte des cartes, et gardent celle du verre sur la cité. Personne ne choisit.
// Pas de trait décoratif par-dessus une surface : seul le bord (border) dessine le contour.
// Le verre est dépoli : chaque pilule et chaque panneau donne son rectangle à Godot, qui floute la cité
// dessous (../frost.ts). La teinte du thème, translucide, se pose par-dessus.

import { createContext, type ReactNode, useContext } from 'react';
import { LayoutChangeEvent, Pressable, StyleProp, StyleSheet, View, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import { radius, space, themed, useColors } from '../theme';
import { useGlass } from '../frost';

const OnSheet = createContext(false);
/** Vrai dans un panneau du bas, faux sur la cité. */
export const useOnSheet = () => useContext(OnSheet);

/**
 * La pilule de verre sur la cité, toujours arrondie à moitié de sa hauteur. Contenu en ligne, centré en hauteur.
 * `tone="loss"` : le même verre au bord de braise (la petite pilule de la calamité).
 */
export function Pill({ style, children, onLayout, tone }: {
  style?: StyleProp<ViewStyle>; children?: ReactNode; onLayout?: (e: LayoutChangeEvent) => void; tone?: 'loss';
}) {
  const s = useStyles();
  const glass = useGlass({ pill: true, on: !useOnSheet() });
  return (
    <View onLayout={(e) => { glass.onLayout(e); onLayout?.(e); }} style={[s.pill, tone === 'loss' && s.pillLoss, style]}>
      {children}
    </View>
  );
}

/**
 * Un encart de verre posé sur la cité, qui s'ouvre sous la pilule qu'on touche (le récap de la cité).
 * Arrondi comme une carte, contenu en colonne. Comme un panneau, il prévient ce qu'il contient : ses disques
 * et ses badges prennent la teinte des cartes au lieu de poser du verre sur son verre.
 */
export function Panel({ style, children }: { style?: StyleProp<ViewStyle>; children?: ReactNode }) {
  const s = useStyles();
  const glass = useGlass({ radius: radius.card, on: !useOnSheet() });
  return (
    <View onLayout={glass.onLayout} style={[s.panel, style]}>
      <OnSheet.Provider value>{children}</OnSheet.Provider>
    </View>
  );
}

/**
 * Le panneau du bas, de bord à bord, en verre dépoli, avec son filet doré et une lueur douce à l'intérieur
 * du bord du haut. Il compte lui-même la marge du bas du téléphone. `onLayout` : pour mesurer où il commence.
 */
export function Sheet({ children, style, onLayout, inline, tall }: {
  children?: ReactNode; style?: StyleProp<ViewStyle>; onLayout?: (e: LayoutChangeEvent) => void;
  /** dans le flux plutôt que collé en bas de l'écran (la vitrine du kit) */
  inline?: boolean;
  /** monte presque jusqu'en haut de l'écran (une longue liste, comme Mes applis) ; le contenu prend la hauteur */
  tall?: boolean;
}) {
  const s = useStyles();
  const c = useColors();
  const insets = useSafeAreaInsets();
  const wrap = inline ? undefined : [s.sheetWrap, tall && { top: insets.top + space.lg }];
  // Le verre déborde sous le bas de l'écran : seuls les coins du haut sont arrondis.
  const glass = useGlass({ radius: radius.sheet, bleed: true, on: !inline });
  return (
    <View style={wrap} onLayout={(e) => { glass.onLayout(e); onLayout?.(e); }}>
      <View style={[s.sheet, tall && s.tall, { paddingBottom: (inline ? 0 : insets.bottom) + space.xl }, style]}>
        <LinearGradient pointerEvents="none" colors={[c.sheetGlow, 'rgba(0,0,0,0)']} style={s.sheetGlow} />
        <OnSheet.Provider value>{children}</OnSheet.Provider>
      </View>
    </View>
  );
}

/**
 * Une carte dans un panneau (une tuile de Bâtir). `selected` : bord doré. `dashed` : une amélioration
 * ou un bâtiment pas encore débloqué. `off` : grisée, on ne peut pas la toucher.
 */
export function Card({ children, selected, dashed, off, onPress, style, accessibilityLabel }: {
  children?: ReactNode; selected?: boolean; dashed?: boolean; off?: boolean; onPress?: () => void;
  style?: StyleProp<ViewStyle>; accessibilityLabel?: string;
}) {
  const s = useStyles();
  const look = [s.card, selected && s.cardOn, dashed && s.dashed, off && s.off, style];
  if (!onPress) {
    return <View accessible accessibilityLabel={accessibilityLabel} style={look}>{children}</View>;
  }
  return (
    <Pressable
      onPress={onPress}
      disabled={off}
      accessibilityRole="button"
      accessibilityState={{ disabled: off, selected }}
      accessibilityLabel={accessibilityLabel}
      style={({ pressed }) => [...look, pressed && s.pressed]}
    >
      {children}
    </Pressable>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  // Pas d'elevation : sur Android, son ombre se voit à travers le verre comme un rectangle sombre.
  pill: {
    flexDirection: 'row', alignItems: 'center', borderRadius: 999,
    backgroundColor: c.glass, borderWidth: 1, borderColor: c.glassBorder,
  },
  pillLoss: { borderColor: c.lossBorder },
  panel: {
    borderRadius: radius.card, backgroundColor: c.glass, borderWidth: 1, borderColor: c.glassBorder,
    padding: space.lg, gap: space.xs,
  },
  // bottom -1 : pas de liseré de cité sous le panneau quand la hauteur tombe entre deux pixels.
  sheetWrap: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: {
    backgroundColor: c.sheet, borderTopLeftRadius: radius.sheet, borderTopRightRadius: radius.sheet,
    borderTopWidth: 1, borderColor: c.sheetEdge, overflow: 'hidden',
    paddingTop: space.xl, paddingHorizontal: space.xl, gap: space.md,
  },
  tall: { flex: 1 },
  sheetGlow: { position: 'absolute', left: 0, right: 0, top: 0, height: 28 },
  card: {
    borderRadius: radius.card, padding: space.md,
    backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  cardOn: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.cardOn },
  dashed: { borderStyle: 'dashed', borderColor: c.cardOnBorder },
  off: { opacity: 0.5 },
  pressed: { backgroundColor: c.cardOn },
}));
