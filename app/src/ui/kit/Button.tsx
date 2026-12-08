// Les boutons. Une seule action principale par écran (crème), le reste en secondaire.
// - PrimaryButton : la pilule crème qui brille (« Bâtir », « Lancer le focus »).
// - SecondaryButton : une pilule de verre sur la cité, une pilule de carte dans un panneau (« Plus tard »).
// - IconButton : un disque (fermer, retour, réglages), jamais une icône seule.
// - Choices : une rangée de choix (durées du focus), un seul choisi, bord doré.
// - Progress : la barre d'avancée, fine et dorée (couchée, ou debout entre deux jalons).
// - StepDisc : un jalon du chemin des paliers (franchi, atteint, à venir).
// - Check : la coche d'une rangée qu'on choisit.

import { LinearGradient } from 'expo-linear-gradient';
import { Pressable, StyleProp, StyleSheet, View, ViewStyle } from 'react-native';
import Svg, { Path } from 'react-native-svg';
import { iconSize, size, space, themed, useColors } from '../theme';
import { useGlass } from '../frost';
import { Icon, IconName } from './Icon';
import { useOnSheet } from './Surface';
import { T } from './Text';

export function PrimaryButton({ label, sub, onPress, large, disabled, style }: {
  label: string; sub?: string; onPress: () => void; large?: boolean; disabled?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const c = useColors();
  const h = large ? size.primaryLarge : size.primary;
  return (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      accessibilityLabel={sub ? `${label}, ${sub}` : label}
      style={({ pressed }) => [
        s.primary, { height: h, borderRadius: h / 2 }, disabled ? s.disabled : s.glow, pressed && s.pressed, style,
      ]}
    >
      {/* Désactivé : pas de crème terni (il vire au brun sur la nuit). Une pilule vide au filet doré en
          pointillés et au texte pâle : on voit que c'est l'action principale, pas encore possible. */}
      {!disabled && <LinearGradient colors={[c.creamTop, c.creamBottom]} style={[StyleSheet.absoluteFill, { borderRadius: h / 2 }]} />}
      <T v={large ? 'title' : 'button'} tone={disabled ? 'dim' : 'cream'} numberOfLines={1}>{label}</T>
      {sub && <T v="caption" tone={disabled ? 'dim' : 'cream'} numberOfLines={1} style={s.sub}>{sub}</T>}
    </Pressable>
  );
}

/** `tall` : à la hauteur du bouton crème, quand ils sont côte à côte (ActionRow). */
export function SecondaryButton({ label, onPress, tone, tall, style }: {
  label: string; onPress: () => void; tone?: 'loss'; tall?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  const glass = useGlass({ pill: true, on: !onSheet });
  return (
    <Pressable
     
      onLayout={glass.onLayout}
      onPress={onPress}
      accessibilityRole="button"
      style={({ pressed }) => [
        s.secondary, tall && s.tall, onSheet ? s.onSheet : s.onCity, tone && s.lossEdge, pressed && s.pressed, style,
      ]}
    >
      <T v="heading" tone={tone ?? 'text'} numberOfLines={1}>{label}</T>
    </Pressable>
  );
}

const GLYPH: Record<'close' | 'back', IconName> = { close: 'fermer', back: 'retour' };

/**
 * Un disque de 48 avec une icône. `glyph` : close, back, ou une icône du kit (réglages).
 * Son bord a la couleur de l'icône : le disque est d'une seule pièce, sur la cité comme dans un panneau.
 */
export function IconButton({ glyph, label, onPress }: {
  glyph: 'close' | 'back' | IconName; label: string; onPress: () => void;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  const icon = glyph === 'close' || glyph === 'back' ? GLYPH[glyph] : glyph;
  const glass = useGlass({ pill: true, on: !onSheet });
  return (
    <Pressable
     
      onLayout={glass.onLayout}
      accessibilityLabel={label}
      accessibilityRole="button"
      onPress={onPress}
      hitSlop={6}
      style={({ pressed }) => [s.disc, onSheet ? s.onSheet : s.onCity, s.discEdge, pressed && s.pressed]}
    >
      <Icon name={icon} size={iconSize.bar} />
    </Pressable>
  );
}

export function Choices<V extends string | number>({ options, value, onChange }: {
  options: { value: V; label: string }[]; value: V; onChange: (v: V) => void;
}) {
  const s = useStyles();
  return (
    <View style={s.choices}>
      {options.map((o) => {
        const on = o.value === value;
        return (
          <Pressable
            key={String(o.value)}
            onPress={() => onChange(o.value)}
            accessibilityRole="button"
            accessibilityState={{ selected: on }}
            style={({ pressed }) => [s.choice, on && s.choiceOn, pressed && s.pressed]}
          >
            <T v="heading">{o.label}</T>
          </Pressable>
        );
      })}
    </View>
  );
}

/** Les tailles des jalons : le palier atteint est le plus grand. */
const STEP = { here: 44, next: 40, done: 32 } as const;

/**
 * Un jalon du chemin des paliers. `done` : un disque doré coché (palier franchi). `here` : le palier atteint,
 * plus grand, qui brille. `next` : à venir, en pointillés avec un cadenas.
 */
export function StepDisc({ state, icon = 'palier' }: { state: 'done' | 'here' | 'next'; icon?: IconName }) {
  const s = useStyles();
  const c = useColors();
  const d = STEP[state];
  const box = { width: d, height: d, borderRadius: d / 2 };
  if (state === 'next') {
    return (
      <View style={[s.stepNext, box]}>
        <Icon name="cadenas" size={iconSize.badge} color={c.textDim} />
      </View>
    );
  }
  return (
    <View style={[s.up, box, state === 'here' && s.stepHere]}>
      <Icon name={state === 'here' ? icon : 'coche'} size={state === 'here' ? iconSize.bar + 2 : iconSize.badge} color="#3A2210" />
    </View>
  );
}

/** La coche d'une rangée qu'on choisit (Mes applis) : disque doré coché, ou anneau vide au filet doré. */
export function Check({ on }: { on: boolean }) {
  const s = useStyles();
  const d = size.check;
  const box = { width: d, height: d, borderRadius: d / 2 };
  if (!on) return <View style={[s.checkOff, box]} />;
  return (
    <View style={[s.up, box]}>
      <Icon name="coche" size={iconSize.badge} color="#3A2210" />
    </View>
  );
}

/** Le petit disque doré à flèche, comme au-dessus des bâtiments qu'on peut améliorer. */
export function UpDisc({ size: d = 24 }: { size?: number }) {
  const s = useStyles();
  return (
    <View style={[s.up, { width: d, height: d, borderRadius: d / 2 }]}>
      <Svg width={d * 0.56} height={d * 0.56} viewBox="0 0 24 24" fill="none">
        <Path d="M12 19V6M6 11l6-6 6 6" stroke="#3A2210" strokeWidth={2.8} strokeLinecap="round" strokeLinejoin="round" />
      </Svg>
    </View>
  );
}

/**
 * La barre d'avancée : 4 de haut, or sur un rail pâle. Sans `width`, elle prend la place qu'on lui laisse.
 * `vertical` : debout, 4 de large, elle se remplit du bas vers le haut et prend la hauteur qu'on lui laisse.
 */
export function Progress({ value, width, vertical, style }: {
  value: number; width?: number; vertical?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const pct = `${Math.round(Math.max(0, Math.min(1, value)) * 100)}%` as const;
  if (vertical) {
    return (
      <View style={[s.trackV, style]}>
        <View style={[s.fillV, { height: pct }]} />
      </View>
    );
  }
  return (
    <View style={[s.track, width != null ? { width } : { alignSelf: 'stretch' }, style]}>
      <View style={[s.fill, { width: pct }]} />
    </View>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  primary: { alignItems: 'center', justifyContent: 'center', paddingHorizontal: space.xxl },
  glow: { boxShadow: `0 0 24px ${c.creamGlow}` },
  sub: { opacity: 0.75 },
  secondary: {
    height: size.secondary, borderRadius: size.secondary / 2, alignItems: 'center', justifyContent: 'center',
    paddingHorizontal: space.xxl, borderWidth: 1,
  },
  tall: { height: size.primary, borderRadius: size.primary / 2, paddingHorizontal: space.xl },
  onSheet: { backgroundColor: c.card, borderColor: c.cardBorder },
  onCity: { backgroundColor: c.glass, borderColor: c.glassBorder },
  lossEdge: { borderColor: c.lossBorder },
  disc: {
    width: size.disc, height: size.disc, borderRadius: size.disc / 2, borderWidth: 1,
    alignItems: 'center', justifyContent: 'center',
  },
  discEdge: { borderColor: c.discBorder },
  choices: { flexDirection: 'row', gap: space.sm },
  choice: {
    flex: 1, height: size.secondary, borderRadius: size.secondary / 2, alignItems: 'center', justifyContent: 'center',
    backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  choiceOn: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.cardOn },
  up: {
    alignItems: 'center', justifyContent: 'center', backgroundColor: '#EDBB60', borderWidth: 1.5, borderColor: '#FFF3D6',
    boxShadow: '0 0 12px rgba(255, 205, 120, 0.8)',
  },
  track: { height: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden' },
  trackV: { width: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden', justifyContent: 'flex-end' },
  fillV: { width: 4, borderRadius: 2, backgroundColor: c.icon },
  stepHere: { boxShadow: '0 0 18px rgba(255, 205, 120, 0.9), 0 0 0 5px rgba(255, 215, 150, 0.2)' },
  checkOff: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.card },
  stepNext: {
    alignItems: 'center', justifyContent: 'center', borderWidth: 1.5, borderStyle: 'dashed',
    borderColor: c.cardOnBorder, backgroundColor: c.card,
  },
  fill: { height: 4, borderRadius: 2, backgroundColor: c.icon },
  disabled: { borderWidth: 1.5, borderStyle: 'dashed', borderColor: c.cardOnBorder, opacity: 0.75 },
  pressed: { opacity: 0.72 },
}));
