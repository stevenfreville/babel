// Les surfaces (maquette « Ligne et cadran », choisie le 8 décembre) : la pilule de verre posée sur la cité pour
// un message, l'encart du récap, le panneau du bas, la carte dans un panneau, et les voiles qui font lire par-dessus
// la cité. Le panneau du bas n'est plus du verre : c'est le voile de Bâtir, qui monte du bas, de transparent à presque
// plein, sans bord ni filet. Tous les panneaux le partagent.
// Un panneau dit à ce qu'il contient qu'il est un panneau (OnSheet) : badges, boutons secondaires et
// disques prennent alors la teinte des cartes, et gardent celle de la cité dessus. Personne ne choisit.
// Pas de trait décoratif par-dessus une surface : seul le bord (border) dessine le contour.
// La pilule et l'encart sont en verre dépoli : ils donnent leur rectangle à Godot, qui floute la cité
// dessous (../frost.ts). La teinte du thème, translucide, se pose par-dessus.

import {
  Children, createContext, Fragment, isValidElement, type ReactNode, type RefObject, useContext, useEffect, useLayoutEffect, useRef,
  useState,
} from 'react';
import { LayoutChangeEvent, ScrollView, StyleProp, StyleSheet, useWindowDimensions, View, ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import Animated, { ReduceMotion, useAnimatedStyle, useSharedValue, withDelay, withSequence, withTiming } from 'react-native-reanimated';
import { HUD_BOTTOM, radius, space, themed, useColors, veil } from '../theme';
import { useGlass } from '../frost';
import { Fade, FIL, RowFade, SOFT, useLeaving } from './motion';
import { MS } from './ms';
import { Press } from './Press';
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
 * Un encart de verre posé sur la cité, qui s'ouvre sous la pilule qu'on touche (le récap de la cité) : un trait doré
 * descend et le découvre, son flou se déroule avec. Il s'en va en fondu.
 * Arrondi comme une carte, contenu en colonne. Comme un panneau, il prévient ce qu'il contient : ses disques
 * et ses badges prennent la teinte des cartes au lieu de poser du verre sur son verre.
 */
export function Panel({ style, children }: { style?: StyleProp<ViewStyle>; children?: ReactNode }) {
  const s = useStyles();
  const glass = useGlass({ radius: radius.card, on: !useOnSheet(), roll: MS.bubble / 1000 });
  const leaving = useLeaving();
  const [h, setH] = useState(0);
  /** ce qui est découvert, de 0 à 1 */
  const k = useSharedValue(0);
  const line = useSharedValue(0);
  const seen = useSharedValue(0);
  const ready = h > 0;
  useEffect(() => {
    if (!ready) return;
    if (leaving) {
      seen.set(withTiming(0, { duration: MS.layerOut, ...SOFT }));
      return;
    }
    seen.set(withTiming(1, { duration: MS.out, ...SOFT }));
    k.set(withTiming(1, { duration: MS.bubble, easing: FIL }));
    line.set(withSequence(withTiming(1, { duration: 80 }), withDelay(MS.bubble * 0.6, withTiming(0, { duration: 180 }))));
  }, [ready, leaving, k, line, seen]);
  // Le cadre monte, son contenu redescend d'autant : rien ne bouge à l'écran, seul le bord du bas avance.
  const frame = useAnimatedStyle(() => ({ opacity: seen.value, transform: [{ translateY: (k.value - 1) * h }] }));
  const inside = useAnimatedStyle(() => ({ transform: [{ translateY: (1 - k.value) * h }] }));
  const edge = useAnimatedStyle(() => ({ opacity: line.value }));
  return (
    <Animated.View style={[s.roll, frame]}>
      <Animated.View style={inside}>
        <View onLayout={(e) => { setH(e.nativeEvent.layout.height); glass.onLayout(e); }} style={[s.panel, style]}>
          <OnSheet.Provider value>{children}</OnSheet.Provider>
        </View>
      </Animated.View>
      <Animated.View pointerEvents="none" style={[s.rollEdge, edge]} />
    </Animated.View>
  );
}

/** Le voile du panneau commence un peu au-dessus de lui, pour se fondre dans la cité. */
const VEIL_ABOVE = 90;
/** Un panneau `tall` qui laisse voir la cité au-dessus de lui (`top`) : un dégradé plus long, sans bord qui se devine. */
const VEIL_LONG = 150;
/** ... et plein à cette distance de son haut : la hauteur d'une tête avec son icône, son nom et une ligne. */
const VEIL_HEAD = 130;

/**
 * Un écran entier posé sur la cité (l'accueil, le focus) : il arrive et s'en va en fondu, pendant que l'autre
 * fait l'inverse. Prend tout l'écran et laisse passer les touchers à la cité.
 */
export function Layer({ children, onLayout }: { children?: ReactNode; onLayout?: (e: LayoutChangeEvent) => void }) {
  return (
    <Fade ms={MS.layer} out={MS.layerOut} style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={onLayout}>
      {children}
    </Fade>
  );
}

// Un panneau n'arrive pas en glissant : son voile tombe sur la cité, l'anneau qu'on a touché va se poser en tête
// (Travel.tsx), et le reste apparaît autour de lui, rangée par rangée, vers le bas. En partant, le contenu s'efface
// d'abord, le voile ensuite ; si un autre panneau prend la suite, le voile l'attend un peu (la cité ne clignote pas).

/** Les panneaux ouverts dont le voile n'est pas encore là, et les voiles d'avant, qui attendent le leur pour partir. */
let coming = 0;
const waiting = new Set<() => void>();
/** Chaque rangée attend un peu plus que celle du dessus, jusque-là. */
const ROW_PER_DP = 0.9;
const ROW_LATEST = 330;
/** Une rangée qui arrive après l'ouverture (un conseil, une erreur) n'attend pas. */
const OPENING_MS = 500;

const OpenedAt = createContext<RefObject<number> | null>(null);

/** Une rangée d'un panneau, en fondu, à son tour. */
function Row({ children }: { children?: ReactNode }) {
  const opened = useContext(OpenedAt);
  const k = useSharedValue(0);
  const begun = useRef(false);
  const look = useAnimatedStyle(() => ({ opacity: k.value }));
  return (
    <Animated.View
      onLayout={(e) => {
        if (begun.current) return;
        begun.current = true;
        const late = Date.now() - (opened?.current ?? 0) > OPENING_MS;
        const after = late ? 0 : MS.rowAfter + Math.min(ROW_LATEST, e.nativeEvent.layout.y * ROW_PER_DP);
        k.set(withDelay(after, withTiming(1, { duration: MS.row, ...SOFT }), ReduceMotion.Never));
      }}
      style={[rowStyle, look]}
    >
      <RowFade.Provider value={k}>{children}</RowFade.Provider>
    </Animated.View>
  );
}
const rowStyle = { gap: space.md };

/** Chaque enfant d'un panneau dans sa rangée, ceux d'un fragment compris, avec une clé qui ne change pas. */
function rows(children: ReactNode, under = ''): ReactNode[] {
  const out: ReactNode[] = [];
  Children.forEach(children, (el, i) => {
    if (el == null || typeof el === 'boolean') return;
    const key = `${under}${isValidElement(el) && el.key != null ? `k${el.key}` : i}`;
    if (isValidElement<{ children?: ReactNode }>(el) && el.type === Fragment) out.push(...rows(el.props.children, `${key}.`));
    else out.push(<Row key={key}>{el}</Row>);
  });
  return out;
}

/**
 * Le panneau du bas (Bâtir, Réglages, Placer…) : pas de verre, un voile en bas de l'écran, de bord à bord,
 * transparent un peu au-dessus du panneau, presque plein dessous. Il compte lui-même la marge du bas du téléphone.
 * Il ne monte jamais plus haut que le fil du palier de l'accueil (HUD_BOTTOM) : au-delà, son contenu défile,
 * et son voile ne passe pas sur le haut de l'accueil.
 * `onHeight` : sa hauteur, pour cadrer la cité au-dessus. `onLayout` : pour savoir où il commence.
 * À poser dans une vue qui prend tout l'écran (StyleSheet.absoluteFill). Ses enfants arrivent en fondu, l'un après
 * l'autre ; `tall` d'un seul bloc (sa liste prend la hauteur qui reste).
 */
export function Sheet({ children, style, onLayout, onHeight, inline, tall, top }: {
  children?: ReactNode; style?: StyleProp<ViewStyle>; onLayout?: (e: LayoutChangeEvent) => void;
  onHeight?: (h: number) => void;
  /** dans le flux plutôt que collé en bas de l'écran (la vitrine du kit) */
  inline?: boolean;
  /** monte presque jusqu'en haut de l'écran (une longue liste, comme Mes applis) ; le contenu prend la hauteur */
  tall?: boolean;
  /** avec `tall` : où il commence, en dp depuis le haut de l'écran. Au-dessus, la cité se voit dans un long dégradé. */
  top?: number;
}) {
  const s = useStyles();
  const c = useColors();
  const insets = useSafeAreaInsets();
  const win = useWindowDimensions();
  const [h, setH] = useState(0);
  const [fade, setFade] = useState(0);
  const leaving = useLeaving();
  const opened = useRef(0);
  const came = useRef(false);
  const veilK = useSharedValue(0);
  const body = useSharedValue(inline || !tall ? 1 : 0);
  useLayoutEffect(() => {
    if (inline || leaving) return;
    opened.current = Date.now();
    coming += 1;
    came.current = false;
    return () => { if (!came.current) coming -= 1; };
  }, [inline, leaving]);
  useEffect(() => {
    if (leaving) {
      body.set(withTiming(0, { duration: MS.out, ...SOFT }));
      const go = (after: number) => veilK.set(withDelay(after, withTiming(0, { duration: MS.veilOut, ...SOFT }), ReduceMotion.Never));
      if (coming === 0) {
        go(0);
        return;
      }
      // Un autre panneau prend la suite : ce voile attend que le sien soit presque posé, la cité ne clignote pas entre.
      const relay = () => go(MS.veil / 2);
      waiting.add(relay);
      return () => { waiting.delete(relay); };
    }
    if (tall) body.set(withDelay(MS.rowAfter, withTiming(1, { duration: MS.row, ...SOFT }), ReduceMotion.Never));
    else body.set(withTiming(1, { duration: MS.out, ...SOFT }));
    if (h <= 0) return;
    veilK.set(withTiming(1, { duration: MS.veil, ...SOFT }));
    if (inline || came.current) return;
    came.current = true;
    coming -= 1;
    for (const relay of waiting) relay();
    waiting.clear();
  }, [leaving, inline, tall, h, body, veilK]);
  const veilLook = useAnimatedStyle(() => ({ opacity: veilK.value }));
  const bodyLook = useAnimatedStyle(() => ({ opacity: body.value }));
  // Clavier ouvert : le panneau et son voile se posent dessus, et prennent d'autant moins de hauteur.
  const keyboard = useKeyboardHeight();
  const kb = inline ? 0 : keyboard;
  // Le plus haut où monte le panneau : sous le fil du palier, avec un écart. Son voile peut prendre l'écart,
  // pas plus : il ne passe jamais sur le haut de l'accueil.
  const ceiling = insets.top + HUD_BOTTOM;
  const maxH = win.height - kb - ceiling;
  const above = Math.max(0, Math.min(VEIL_ABOVE, win.height - kb - h - (ceiling - space.md)));
  const layout = (e: LayoutChangeEvent) => {
    if (leaving) return;
    const height = e.nativeEvent.layout.height;
    setH(height);
    onHeight?.(height);
    onLayout?.(e);
  };
  // Le voile est presque plein (0,86) dès le haut du panneau, un peu plus bas encore (0,95).
  const full = h > 0 ? Math.min(1, (above + space.xxl) / (h + above)) : 0.3;
  // La cité au-dessus d'un panneau `tall` : le voile part de plus haut, démarre plus doucement, et finit plein sous la
  // tête. La liste s'y fond (TowerSheet) sans que la cité, juste derrière, dessine le bord du fondu.
  const long = tall && top != null;
  const at = (dp: number) => Math.min(1, Math.max(0, (VEIL_LONG + dp) / (h + VEIL_LONG)));
  const content = (
    <OnSheet.Provider value>
      <OpenedAt.Provider value={opened}>{inline || tall ? children : rows(children)}</OpenedAt.Provider>
    </OnSheet.Provider>
  );
  const pad = { paddingBottom: (inline || kb ? 0 : insets.bottom) + space.xl };
  return (
    <>
      {!inline && h > 0 && (
        <Animated.View
          pointerEvents="none"
          style={[s.veil, { height: h + (long ? VEIL_LONG : tall ? VEIL_ABOVE : above) }, kb > 0 && { bottom: kb - 1 }, veilLook]}
        >
          {long ? (
            <LinearGradient
              colors={[veil(c, 0), veil(c, 0.3), veil(c, 0.86), veil(c, 0.95), veil(c, 1)]}
              locations={[0, at(-VEIL_LONG * 0.45), at(space.xxl), at(space.xxl * 3), at(VEIL_HEAD)]}
              style={StyleSheet.absoluteFill}
            />
          ) : (
            <LinearGradient colors={[veil(c, 0), veil(c, 0.86), veil(c, 0.95)]} locations={[0, full, 1]} style={StyleSheet.absoluteFill} />
          )}
        </Animated.View>
      )}
      {inline || tall ? (
        <Animated.View
          onLayout={layout}
          style={[
            inline ? undefined : s.sheetWrap, tall && { top: top ?? insets.top + space.lg, bottom: kb }, s.sheet, tall && s.tall, pad, style, bodyLook,
          ]}
        >
          {content}
        </Animated.View>
      ) : (
        // La marge du bas est dans ce qui défile : le contenu file jusqu'au bord de l'écran, sans coupure au-dessus.
        <Animated.View onLayout={layout} style={[s.sheetWrap, { maxHeight: maxH, bottom: kb }, bodyLook]}>
          <ScrollView
            style={s.scroll}
            contentContainerStyle={[s.sheet, pad, style]}
            showsVerticalScrollIndicator={false}
            keyboardShouldPersistTaps="handled"
            overScrollMode="never"
            // Défilé, le haut se fond sous la barre de l'accueil au lieu d'y être coupé net (Android seulement). Le fondu
            // grandit avec le défilement : posé en haut, React Native le dessinerait quand même et ternirait le titre.
            fadingEdgeLength={fade ? { start: fade, end: 0 } : 0}
            onScroll={(e) => setFade(Math.min(space.xxl, Math.round(Math.max(0, e.nativeEvent.contentOffset.y) / 6) * 6))}
            scrollEventThrottle={16}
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
 * Une carte dans un panneau (une tuile de Bâtir). `selected` : bord doré, qui vient et s'en va en fondu. `dashed` :
 * une amélioration ou un bâtiment pas encore débloqué. `off` : grisée, on ne peut pas la toucher.
 */
export function Card({ children, selected, dashed, off, onPress, style, accessibilityLabel }: {
  children?: ReactNode; selected?: boolean; dashed?: boolean; off?: boolean; onPress?: () => void;
  style?: StyleProp<ViewStyle>; accessibilityLabel?: string;
}) {
  const s = useStyles();
  const on = useSharedValue(selected ? 1 : 0);
  useEffect(() => {
    on.set(withTiming(selected ? 1 : 0, { duration: selected ? 260 : 180, ...SOFT }));
  }, [selected, on]);
  const gold = useAnimatedStyle(() => ({ opacity: on.value }));
  const look = [s.card, dashed && s.dashed, off && s.off, style];
  const edge = selected !== undefined && <Animated.View pointerEvents="none" style={[s.cardOn, gold]} />;
  if (!onPress) {
    return <View accessible accessibilityLabel={accessibilityLabel} style={look}>{edge}{children}</View>;
  }
  return (
    <Press
      onPress={onPress}
      disabled={off}
      accessibilityRole="button"
      accessibilityState={{ disabled: off, selected }}
      accessibilityLabel={accessibilityLabel}
      style={look}
    >
      {edge}
      {children}
    </Press>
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
  roll: { overflow: 'hidden', borderRadius: radius.card },
  rollEdge: { position: 'absolute', left: radius.card, right: radius.card, bottom: 0, height: 1.5, borderRadius: 1, backgroundColor: c.icon },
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
  // Par-dessus le filet pâle de la carte : même boîte, bord compris.
  cardOn: {
    position: 'absolute', left: -1, right: -1, top: -1, bottom: -1, borderRadius: radius.card,
    borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.cardOn,
  },
  dashed: { borderStyle: 'dashed', borderColor: c.cardOnBorder },
  off: { opacity: 0.5 },
}));
