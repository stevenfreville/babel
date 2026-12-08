// Les surfaces : la pilule de verre posée sur la cité, le panneau du bas, la carte dans un panneau.
// Un panneau dit à ce qu'il contient qu'il est un panneau (OnSheet) : badges, boutons secondaires et
// disques prennent alors la teinte des cartes, et gardent celle du verre sur la cité. Personne ne choisit.
// Pas de trait décoratif par-dessus une surface : seul le bord (border) dessine le contour.

import { createContext, type ReactNode, useContext } from 'react';
import { LayoutChangeEvent, Pressable, StyleProp, StyleSheet, View, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import { radius, space, themed, useColors } from '../theme';

const OnSheet = createContext(false);
/** Vrai dans un panneau du bas, faux sur la cité. */
export const useOnSheet = () => useContext(OnSheet);

/** La pilule de verre sur la cité, toujours arrondie à moitié de sa hauteur. Contenu en ligne, centré en hauteur. */
export function Pill({ style, children, onLayout }: {
  style?: StyleProp<ViewStyle>; children?: ReactNode; onLayout?: (e: LayoutChangeEvent) => void;
}) {
  const s = useStyles();
  return <View onLayout={onLayout} style={[s.pill, style]}>{children}</View>;
}

/**
 * Le panneau du bas, de bord à bord, presque opaque, avec son filet doré et une lueur douce à l'intérieur
 * du bord du haut. Il compte lui-même la marge du bas du téléphone. `onLayout` : pour mesurer où il commence.
 */
export function Sheet({ children, style, onLayout, inline }: {
  children?: ReactNode; style?: StyleProp<ViewStyle>; onLayout?: (e: LayoutChangeEvent) => void;
  /** dans le flux plutôt que collé en bas de l'écran (la vitrine du kit) */
  inline?: boolean;
}) {
  const s = useStyles();
  const c = useColors();
  const insets = useSafeAreaInsets();
  return (
    <View style={inline ? undefined : s.sheetWrap} onLayout={onLayout}>
      <View style={[s.sheet, { paddingBottom: (inline ? 0 : insets.bottom) + space.xl }, style]}>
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
  // bottom -1 : pas de liseré de cité sous le panneau quand la hauteur tombe entre deux pixels.
  sheetWrap: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: {
    backgroundColor: c.sheet, borderTopLeftRadius: radius.sheet, borderTopRightRadius: radius.sheet,
    borderTopWidth: 1, borderColor: c.sheetEdge, overflow: 'hidden',
    paddingTop: space.xl, paddingHorizontal: space.xl, gap: space.md,
  },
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
