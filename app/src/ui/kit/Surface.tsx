// Les surfaces (maquette « Ligne et cadran », choisie le 8 décembre) : la pilule de verre posée sur la cité pour
// un message, l'encart du récap, le panneau du bas, la carte dans un panneau, et les voiles qui font lire par-dessus
// la cité. Le panneau du bas n'est plus du verre : c'est le voile de Bâtir, qui monte du bas, de transparent à presque
// plein, sans bord ni filet. Tous les panneaux le partagent.
// Un panneau dit à ce qu'il contient qu'il est un panneau (OnSheet) : badges, boutons secondaires et
// disques prennent alors la teinte des cartes, et gardent celle de la cité dessus. Personne ne choisit.
// Pas de trait décoratif par-dessus une surface : seul le bord (border) dessine le contour.
// La pilule et l'encart sont en verre dépoli : ils donnent leur rectangle à Godot, qui floute la cité
// dessous (../frost.ts). La teinte du thème, translucide, se pose par-dessus.

import { createContext, type ReactNode, useContext, useState } from 'react';
import { LayoutChangeEvent, Pressable, ScrollView, StyleProp, StyleSheet, useWindowDimensions, View, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import Animated, {
  Easing, FadeIn, FadeOut, withTiming, type EntryAnimationsValues, type ExitAnimationsValues,
} from 'react-native-reanimated';
import { HUD_BOTTOM, radius, space, themed, useColors, veil } from '../theme';
import { useGlass } from '../frost';
import { useKeyboardHeight } from './useKeyboard';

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

/** Le voile du panneau commence un peu au-dessus de lui, pour se fondre dans la cité. */
const VEIL_ABOVE = 90;

// La glisse douce (lot 5, choix de Steven) : un panneau monte du bas en un quart de seconde et ralentit en
// arrivant ; il redescend un peu plus vite. Son voile se fond à l'arrivée et redescend avec lui (en se fondant, il
// laissait voir la cité à travers les rangées). L'accueil et le focus passent en fondu (Layer).
const GLIDE_IN = 250;
const GLIDE_OUT = 200;
function glideIn(v: EntryAnimationsValues) {
  'worklet';
  return {
    initialValues: { transform: [{ translateY: v.targetHeight }] },
    animations: { transform: [{ translateY: withTiming(0, { duration: GLIDE_IN, easing: Easing.out(Easing.cubic) }) }] },
  };
}
function glideOut(v: ExitAnimationsValues) {
  'worklet';
  return {
    initialValues: { transform: [{ translateY: 0 }] },
    animations: {
      transform: [{ translateY: withTiming(v.currentHeight, { duration: GLIDE_OUT, easing: Easing.in(Easing.cubic) }) }],
    },
  };
}
const veilIn = FadeIn.duration(GLIDE_IN);
const layerIn = FadeIn.duration(300);
const layerOut = FadeOut.duration(GLIDE_OUT);

/**
 * Un écran entier posé sur la cité (l'accueil, le focus) : il arrive et s'en va en fondu, pendant que l'autre
 * fait l'inverse. Prend tout l'écran et laisse passer les touchers à la cité.
 */
export function Layer({ children, onLayout }: { children?: ReactNode; onLayout?: (e: LayoutChangeEvent) => void }) {
  return (
    <Animated.View entering={layerIn} exiting={layerOut} style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={onLayout}>
      {children}
    </Animated.View>
  );
}

/**
 * Le panneau du bas (Bâtir, Réglages, Placer…) : pas de verre, un voile qui monte du bas, de bord à bord,
 * transparent un peu au-dessus du panneau, presque plein dessous. Il compte lui-même la marge du bas du téléphone.
 * Il ne monte jamais plus haut que le fil du palier de l'accueil (HUD_BOTTOM) : au-delà, son contenu défile,
 * et son voile ne passe pas sur le haut de l'accueil.
 * `onHeight` : sa hauteur, pour cadrer la cité au-dessus. `onLayout` : pour savoir où il commence.
 * À poser dans une vue qui prend tout l'écran (StyleSheet.absoluteFill).
 */
export function Sheet({ children, style, onLayout, onHeight, inline, tall }: {
  children?: ReactNode; style?: StyleProp<ViewStyle>; onLayout?: (e: LayoutChangeEvent) => void;
  onHeight?: (h: number) => void;
  /** dans le flux plutôt que collé en bas de l'écran (la vitrine du kit) */
  inline?: boolean;
  /** monte presque jusqu'en haut de l'écran (une longue liste, comme Mes applis) ; le contenu prend la hauteur */
  tall?: boolean;
}) {
  const s = useStyles();
  const c = useColors();
  const insets = useSafeAreaInsets();
  const win = useWindowDimensions();
  const [h, setH] = useState(0);
  // Clavier ouvert : le panneau et son voile se posent dessus, et prennent d'autant moins de hauteur.
  const keyboard = useKeyboardHeight();
  const kb = inline ? 0 : keyboard;
  // Le plus haut où monte le panneau : sous le fil du palier, avec un écart. Son voile peut prendre l'écart,
  // pas plus : il ne passe jamais sur le haut de l'accueil.
  const ceiling = insets.top + HUD_BOTTOM;
  const maxH = win.height - kb - ceiling;
  const above = Math.max(0, Math.min(VEIL_ABOVE, win.height - kb - h - (ceiling - space.md)));
  const layout = (e: LayoutChangeEvent) => {
    const height = e.nativeEvent.layout.height;
    setH(height);
    onHeight?.(height);
    onLayout?.(e);
  };
  // Le voile est presque plein (0,86) dès le haut du panneau, un peu plus bas encore (0,95).
  const full = h > 0 ? Math.min(1, (above + space.xxl) / (h + above)) : 0.3;
  const content = <OnSheet.Provider value>{children}</OnSheet.Provider>;
  const pad = { paddingBottom: (inline || kb ? 0 : insets.bottom) + space.xl };
  return (
    <>
      {!inline && h > 0 && (
        <Animated.View
          entering={veilIn}
          exiting={glideOut}
          pointerEvents="none"
          style={[s.veil, { height: h + (tall ? VEIL_ABOVE : above) }, kb > 0 && { bottom: kb - 1 }]}
        >
          <LinearGradient colors={[veil(c, 0), veil(c, 0.86), veil(c, 0.95)]} locations={[0, full, 1]} style={StyleSheet.absoluteFill} />
        </Animated.View>
      )}
      {inline || tall ? (
        <Animated.View
          onLayout={layout}
          entering={inline ? undefined : glideIn}
          exiting={inline ? undefined : glideOut}
          style={[inline ? undefined : s.sheetWrap, tall && { top: insets.top + space.lg, bottom: kb }, s.sheet, tall && s.tall, pad, style]}
        >
          {content}
        </Animated.View>
      ) : (
        // La marge du bas est dans ce qui défile : le contenu file jusqu'au bord de l'écran, sans coupure au-dessus.
        <Animated.View onLayout={layout} entering={glideIn} exiting={glideOut} style={[s.sheetWrap, { maxHeight: maxH, bottom: kb }]}>
          <ScrollView
            style={s.scroll}
            contentContainerStyle={[s.sheet, pad, style]}
            showsVerticalScrollIndicator={false}
            keyboardShouldPersistTaps="handled"
            overScrollMode="never"
          >
            {content}
          </ScrollView>
        </Animated.View>
      )}
    </>
  );
}

/**
 * Le voile en haut et en bas de l'écran, pour lire par-dessus la cité sans la cacher (l'accueil, le focus, les
 * scènes). `top` : jusqu'où il descend, en part de l'écran (null : pas de voile en haut). `bottom` : d'où il monte.
 * `strong` : le bas presque plein, derrière un grand chiffre (le chrono du focus).
 */
export function Scrim({ top = 0.26, bottom = 0.66, strong }: { top?: number | null; bottom?: number | null; strong?: boolean }) {
  const c = useColors();
  const clear = veil(c, 0);
  const colors: string[] = top != null ? [c.scrimTop, clear] : [clear];
  const locations: number[] = top != null ? [0, top] : [0];
  if (bottom != null) {
    colors.push(clear, strong ? veil(c, 0.9) : c.scrimBottom);
    locations.push(bottom, 1);
  } else {
    colors.push(clear);
    locations.push(1);
  }
  return (
    <LinearGradient
      pointerEvents="none"
      colors={colors as unknown as readonly [string, string, ...string[]]}
      locations={locations as unknown as readonly [number, number, ...number[]]}
      style={StyleSheet.absoluteFill}
    />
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
  sheetWrap: { position: 'absolute', left: 0, right: 0, bottom: 0 },
  // bottom -1 : pas de liseré de cité sous le voile quand la hauteur tombe entre deux pixels.
  veil: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: { paddingHorizontal: space.xxl, gap: space.md },
  // Le contenu prend sa hauteur, sans dépasser celle que le panneau peut prendre : au-delà, il défile.
  scroll: { flexGrow: 0 },
  tall: { flex: 1 },
  card: {
    borderRadius: radius.card, padding: space.md,
    backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  cardOn: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.cardOn },
  dashed: { borderStyle: 'dashed', borderColor: c.cardOnBorder },
  off: { opacity: 0.5 },
  pressed: { backgroundColor: c.cardOn },
}));
