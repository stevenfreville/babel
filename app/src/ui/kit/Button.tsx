// Les boutons. Une seule action principale par écran, le reste en secondaire. Tout est à plat : ni dégradé
// ni halo autour d'un bouton (Steven, 8 décembre) ; seule l'icône garde sa lueur fine.
// - PrimaryButton : la pilule dorée, libellé en capitales espacées (« Reprendre », « Lancer le focus »).
// - SecondaryButton : sur la cité, un filet fin et un aplat léger comme les anneaux ; dans un panneau, une pilule
//   de carte (« Plus tard »).
// - IconButton : un anneau (fermer, retour, réglages), jamais une icône seule.
// - RingButton : un grand anneau avec son nom dessous (« Bâtir » sur l'accueil, les choix de Bâtir).
// - Ring : le même anneau, qu'on ne touche pas (en tête d'un panneau : le chantier, le bâtiment, la calamité).
// - Gauge : le cadran de la Menace, un anneau fin et son arc doré.
// - UpMark : la marque des bâtiments qu'on peut améliorer, une petite flèche sur un point de lumière.
// - Choices : une rangée de choix (durées du focus), un seul choisi, bord doré.
// - Progress : la barre d'avancée, fine et dorée (couchée, ou debout entre deux jalons).
// - StepDisc : un jalon du chemin des paliers (franchi, atteint, à venir).
// - Check : la coche d'une rangée qu'on choisit.

import { useEffect } from 'react';
import { Pressable, StyleProp, StyleSheet, View, ViewStyle } from 'react-native';
import Animated, {
  cancelAnimation, Easing, useAnimatedStyle, useSharedValue, withRepeat, withSequence, withTiming,
} from 'react-native-reanimated';
import Svg, { Circle } from 'react-native-svg';
import { iconSize, size, space, themed, useColors } from '../theme';
import { Icon, IconName } from './Icon';
import { useOnSheet } from './Surface';
import { T } from './Text';

export function PrimaryButton({ label, sub, onPress, large, disabled, style }: {
  label: string; sub?: string; onPress: () => void; large?: boolean; disabled?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const h = large ? size.primaryLarge : size.primary;
  return (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      accessibilityLabel={sub ? `${label}, ${sub}` : label}
      style={({ pressed }) => [
        s.primary, { height: h, borderRadius: h / 2 }, disabled ? s.disabled : s.primaryOn, pressed && s.pressed, style,
      ]}
    >
      {/* Désactivé : une pilule vide au filet doré en pointillés et au texte pâle. On voit que c'est l'action
          principale, pas encore possible, sans jamais la confondre avec un bouton secondaire. */}
      <T v="button" tone={disabled ? 'dim' : 'onPrimary'} numberOfLines={1} style={s.caps}>{label.toUpperCase()}</T>
      {sub && <T v="caption" tone={disabled ? 'dim' : 'onPrimary'} numberOfLines={1} style={s.sub}>{sub}</T>}
    </Pressable>
  );
}

/** `tall` : à la hauteur du bouton principal, quand ils sont côte à côte (ActionRow). */
export function SecondaryButton({ label, onPress, tone, tall, style }: {
  label: string; onPress: () => void; tone?: 'loss'; tall?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  return (
    <Pressable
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
 * Un anneau de 48 avec une icône. `glyph` : close, back, ou une icône du kit (réglages, recentrer).
 * Sur la cité, un filet fin et un aplat léger ; dans un panneau, la teinte des cartes.
 */
export function IconButton({ glyph, label, onPress }: {
  glyph: 'close' | 'back' | IconName; label: string; onPress: () => void;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  const icon = glyph === 'close' || glyph === 'back' ? GLYPH[glyph] : glyph;
  return (
    <Pressable
      accessibilityLabel={label}
      accessibilityRole="button"
      onPress={onPress}
      hitSlop={6}
      style={({ pressed }) => [s.disc, onSheet ? s.onSheet : s.ring, pressed && s.pressed]}
    >
      <Icon name={icon} size={iconSize.bar} />
    </Pressable>
  );
}

/**
 * La teinte d'un anneau : `primary` filet et aplat dorés (l'action de l'écran, le choix au centre), `plain` le filet
 * fin, `dashed` une amélioration, `loss` filet et icône en braise (une calamité, un bâtiment abîmé).
 */
export type RingTone = 'primary' | 'plain' | 'dashed' | 'loss';

/**
 * Un anneau et son icône, qu'on ne touche pas : en tête d'un panneau, ce dont il parle (le chantier, le bâtiment,
 * la calamité). `d` : le diamètre (size.ringSmall par défaut). `count` : un petit nombre doré en haut à droite.
 */
export function Ring({ icon, tone = 'plain', d = size.ringSmall, iconPx, off, count }: {
  icon: IconName; tone?: RingTone; d?: number; iconPx?: number; off?: boolean; count?: number;
}) {
  const s = useStyles();
  const c = useColors();
  const look = { primary: s.ringOn, plain: s.ring, dashed: s.ringDashed, loss: s.ringLoss }[tone];
  const color = off ? c.textDim : tone === 'loss' ? c.loss : undefined;
  return (
    <View style={[s.bigRing, { width: d, height: d, borderRadius: d / 2 }, look, off && s.ringOff]}>
      <Icon name={icon} size={iconPx ?? Math.round(d * 0.46)} color={color} />
      {count != null && count > 0 && <T v="heading" tone="accent" onCity style={s.count}>{count}</T>}
    </View>
  );
}

/**
 * Un grand anneau, son icône, et son nom dessous en capitales espacées (« BÂTIR »). `tone` : voir RingTone.
 * `count` : un petit nombre doré en haut à droite (les chantiers en file).
 * `d` : le diamètre (size.ring par défaut). Sans `label`, l'anneau seul.
 */
export function RingButton({ icon, label, tone = 'primary', count, d = size.ring, iconPx, off, breathe, onPress, accessibilityLabel, style }: {
  icon: IconName; label?: string; tone?: RingTone; count?: number; d?: number; iconPx?: number;
  off?: boolean;
  /** respire doucement : quelque chose l'attend (Bâtir, quand un chantier est en file) */
  breathe?: boolean;
  onPress?: () => void; accessibilityLabel: string; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const breath = useBreath(!!breathe);
  return (
    <Pressable
      onPress={onPress}
      disabled={!onPress}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      style={({ pressed }) => [s.ringWrap, pressed && s.pressed, style]}
    >
      <Animated.View style={breath}>
        <Ring icon={icon} tone={tone} d={d} iconPx={iconPx} off={off} count={count} />
      </Animated.View>
      {label && <T v="label" tone={tone === 'primary' ? 'accent' : 'dim'} onCity style={s.ringLabel}>{label.toUpperCase()}</T>}
    </Pressable>
  );
}

/** Une respiration lente (lot 5) : l'anneau grossit à peine et revient, toutes les 2,6 s, tant que `on`. */
const BREATH_MS = 1300;
const BREATH_SCALE = 1.05;

function useBreath(on: boolean) {
  const k = useSharedValue(1);
  useEffect(() => {
    if (on) {
      const ease = Easing.inOut(Easing.sin);
      k.value = withRepeat(
        withSequence(withTiming(BREATH_SCALE, { duration: BREATH_MS, easing: ease }), withTiming(1, { duration: BREATH_MS, easing: ease })),
        -1,
      );
    } else {
      cancelAnimation(k);
      k.value = withTiming(1, { duration: 300 });
    }
  }, [on, k]);
  return useAnimatedStyle(() => ({ transform: [{ scale: k.value }] }));
}

/**
 * Le cadran de la Menace : un anneau fin, l'arc doré de 0 à `value` (0 à 1, du haut, dans le sens des aiguilles),
 * et le nombre au milieu. `tone="loss"` : l'arc et le nombre en braise (la limite est atteinte).
 */
export function Gauge({ value, text, tone, d = size.gauge }: { value: number; text: string | number; tone?: 'loss'; d?: number }) {
  const s = useStyles();
  const c = useColors();
  const r = d / 2 - 4;
  const len = 2 * Math.PI * r;
  const v = Math.max(0, Math.min(1, value));
  const arc = tone === 'loss' ? c.loss : c.icon;
  return (
    <View style={[s.gauge, { width: d, height: d, borderRadius: d / 2 }]}>
      <Svg width={d} height={d} style={StyleSheet.absoluteFill}>
        <Circle cx={d / 2} cy={d / 2} r={r} stroke={c.ring} strokeWidth={1} fill="none" />
        {v > 0 && (
          <Circle
            cx={d / 2} cy={d / 2} r={r} stroke={arc} strokeWidth={2} fill="none" strokeLinecap="round"
            strokeDasharray={`${len * v} ${len}`} transform={`rotate(-90 ${d / 2} ${d / 2})`}
          />
        )}
      </Svg>
      <T v="title" tone={tone ?? 'text'} onCity>{text}</T>
    </View>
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
 * Un jalon du chemin des paliers, à plat comme les anneaux. `done` : l'anneau doré coché (palier franchi).
 * `here` : le palier atteint, plus grand, en or plein comme le bouton principal. `next` : à venir, en pointillés
 * avec un cadenas.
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
  if (state === 'done') {
    return (
      <View style={[s.bigRing, s.ringOn, box]}>
        <Icon name="coche" size={iconSize.badge} />
      </View>
    );
  }
  return (
    <View style={[s.bigRing, s.gold, box]}>
      <Icon name={icon} size={iconSize.bar + 2} color={c.onPrimary} />
    </View>
  );
}

/** La coche d'une rangée qu'on choisit (Mes applis) : disque d'or plein coché, ou anneau vide au filet doré. */
export function Check({ on }: { on: boolean }) {
  const s = useStyles();
  const c = useColors();
  const d = size.check;
  const box = { width: d, height: d, borderRadius: d / 2 };
  if (!on) return <View style={[s.checkOff, box]} />;
  return (
    <View style={[s.bigRing, s.gold, box]}>
      <Icon name="coche" size={iconSize.badge} color={c.onPrimary} />
    </View>
  );
}

/**
 * La marque des bâtiments qu'on peut améliorer, comme dans la cité (game/ui/fleche-amelioration.png) :
 * une petite flèche dorée sur un point de lumière.
 */
export function UpMark({ size: d = 24 }: { size?: number }) {
  const s = useStyles();
  const dot = Math.max(5, Math.round(d * 0.27));
  return (
    <View style={[s.mark, { width: d, height: d }]}>
      <Icon name="haut" size={Math.round(d * 0.62)} weight={2.6} style={{ marginBottom: -d * 0.12 }} />
      <View style={[s.dot, { width: dot, height: dot, borderRadius: dot / 2 }]} />
    </View>
  );
}

/**
 * La barre d'avancée : 4 de haut, or sur un rail pâle. Sans `width`, elle prend la place qu'on lui laisse.
 * `vertical` : debout, 4 de large, elle se remplit du bas vers le haut et prend la hauteur qu'on lui laisse.
 * `hair` : un fil d'un point, or qui luit un peu sur un filet fin (le palier, en haut de l'accueil).
 */
export function Progress({ value, width, vertical, hair, style }: {
  value: number; width?: number; vertical?: boolean; hair?: boolean; style?: StyleProp<ViewStyle>;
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
  if (hair) {
    return (
      <View style={[s.hairTrack, width != null ? { width } : { alignSelf: 'stretch' }, style]}>
        <View style={[s.hairFill, { width: pct }]} />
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
  primaryOn: { backgroundColor: c.primary },
  // L'espacement des lettres pousse le mot à gauche : on rend la même marge de l'autre côté.
  caps: { paddingLeft: 3.6 },
  sub: { opacity: 0.8 },
  secondary: {
    height: size.secondary, borderRadius: size.secondary / 2, alignItems: 'center', justifyContent: 'center',
    paddingHorizontal: space.xxl, borderWidth: 1,
  },
  tall: { height: size.primary, borderRadius: size.primary / 2, paddingHorizontal: space.xl },
  onSheet: { backgroundColor: c.card, borderColor: c.cardBorder },
  // Sur la cité, comme les anneaux : un aplat léger et un filet fin, pas de verre.
  onCity: { backgroundColor: c.ringFill, borderColor: c.ring },
  lossEdge: { borderColor: c.lossBorder },
  disc: {
    width: size.disc, height: size.disc, borderRadius: size.disc / 2, borderWidth: 1,
    alignItems: 'center', justifyContent: 'center',
  },
  // borderStyle écrit partout : sur Android, un anneau passé de pointillés à plein garderait ses pointillés.
  ring: { backgroundColor: c.ringFill, borderWidth: 1, borderStyle: 'solid', borderColor: c.ring },
  ringOn: { backgroundColor: c.accentFill, borderWidth: 1.5, borderStyle: 'solid', borderColor: c.icon },
  ringDashed: { backgroundColor: c.ringFill, borderWidth: 1.5, borderStyle: 'dashed', borderColor: c.icon },
  ringLoss: { backgroundColor: c.lossBg, borderWidth: 1.5, borderStyle: 'solid', borderColor: c.loss },
  gold: { backgroundColor: c.primary },
  ringOff: { opacity: 0.55 },
  ringWrap: { alignItems: 'center', gap: space.sm + 2 },
  bigRing: { alignItems: 'center', justifyContent: 'center' },
  ringLabel: { paddingLeft: 3.3 },
  count: { position: 'absolute', top: -6, right: -10 },
  gauge: { alignItems: 'center', justifyContent: 'center', backgroundColor: c.ringFill },
  mark: { alignItems: 'center', justifyContent: 'flex-end' },
  dot: { backgroundColor: '#FFF0CF', boxShadow: '0 0 6px 2px rgba(255, 190, 90, 0.85)' },
  hairTrack: { height: 1, backgroundColor: c.ring },
  hairFill: { height: 1, backgroundColor: c.icon, boxShadow: `0 0 6px ${c.icon}` },
  choices: { flexDirection: 'row', gap: space.sm },
  choice: {
    flex: 1, height: size.secondary, borderRadius: size.secondary / 2, alignItems: 'center', justifyContent: 'center',
    backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  choiceOn: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.cardOn },
  track: { height: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden' },
  trackV: { width: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden', justifyContent: 'flex-end' },
  fillV: { width: 4, borderRadius: 2, backgroundColor: c.icon },
  checkOff: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.card },
  stepNext: {
    alignItems: 'center', justifyContent: 'center', borderWidth: 1.5, borderStyle: 'dashed',
    borderColor: c.cardOnBorder, backgroundColor: c.card,
  },
  fill: { height: 4, borderRadius: 2, backgroundColor: c.icon },
  disabled: { borderWidth: 1.5, borderStyle: 'dashed', borderColor: c.cardOnBorder, opacity: 0.75 },
  pressed: { opacity: 0.72 },
}));
