// Les boutons. Une seule action principale par écran, le reste en secondaire. Tout est à plat : ni dégradé
// ni halo autour d'un bouton (Steven, 8 décembre) ; seule l'icône garde sa lueur fine.
// - PrimaryButton : la pilule dorée, libellé en capitales espacées (« Reprendre », « Lancer le focus »).
// - SecondaryButton : sur la cité, un filet fin et un aplat léger comme les anneaux ; dans un panneau, une pilule
//   de carte (« Plus tard »).
// - IconButton : un anneau (retour, réglages, déplacer), jamais une icône seule.
// - RingButton : un grand anneau avec son nom dessous (« Bâtir » sur l'accueil, les choix de Bâtir).
// - Ring : le même anneau, qu'on ne touche pas (en tête d'un panneau : le chantier, le bâtiment, la calamité).
// - Gauge : le cadran de la Menace, un anneau fin et son arc doré.
// - UpMark : la marque des bâtiments qu'on peut améliorer, une petite flèche sur un point de lumière.
// - Choices : une rangée de choix (durées du focus), un seul choisi, bord doré.
// - Progress : la barre d'avancée, fine et dorée (couchée, ou debout entre deux jalons).
// - StepDisc : un jalon du chemin des paliers (franchi, atteint, à venir).
// - Check : la coche d'une rangée qu'on choisit.
// - Dial : le grand anneau du chrono, pendant le focus.
// Les anneaux sont aussi les places de l'anneau qui voyage d'un écran à l'autre (`travel`, voir Travel.tsx).

import { type ReactNode, type RefObject, useEffect, useRef, useState } from 'react';
import { StyleProp, StyleSheet, View, type ViewInstance, ViewStyle } from 'react-native';
import Animated, {
  cancelAnimation, Easing, ReduceMotion, useAnimatedProps, useAnimatedStyle, useSharedValue, withDelay, withRepeat, withSequence,
  withTiming,
} from 'react-native-reanimated';
import Svg, { Circle, Rect } from 'react-native-svg';
import { iconSize, size, space, themed, useColors, veil } from '../theme';
import { Icon, IconName } from './Icon';
import { FIL, SOFT, useLeaving } from './motion';
import { MS } from './ms';
import { Press } from './Press';
import { useOnSheet } from './Surface';
import { T } from './Text';
import { type RingName, useRing, useRings } from './Travel';
import { useCountUp } from './useCountUp';

const ACircle = Animated.createAnimatedComponent(Circle);
const ARect = Animated.createAnimatedComponent(Rect);

function PrimaryLabel({ label, sub, tone }: { label: string; sub?: string; tone: 'dim' | 'onPrimary' }) {
  const s = useStyles();
  return (
    <>
      <T v="button" tone={tone} numberOfLines={1} style={s.caps}>{label.toUpperCase()}</T>
      {sub && <T v="caption" tone={tone} numberOfLines={1} style={s.sub}>{sub}</T>}
    </>
  );
}

export function PrimaryButton({ label, sub, onPress, large, disabled, style }: {
  label: string; sub?: string; onPress: () => void; large?: boolean; disabled?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const h = large ? size.primaryLarge : size.primary;
  const rings = useRings();
  const me = useRef<ViewInstance>(null);
  // L'or se remplit quand l'action devient possible (une case libre touchée), et se vide si elle ne l'est plus.
  const full = useSharedValue(disabled ? 0 : 1);
  useEffect(() => {
    full.set(withTiming(disabled ? 0 : 1, { duration: 260, ...SOFT }));
  }, [disabled, full]);
  const gold = useAnimatedStyle(() => ({ opacity: full.value }));
  const empty = useAnimatedStyle(() => ({ opacity: 0.75 * (1 - full.value) }));
  return (
    <Press
      ref={me}
      onPress={() => {
        // L'anneau d'or de l'écran suivant peut naître de ce bouton (le premier lancement, « Bâtir » d'un palier).
        rings?.press(me.current);
        onPress();
      }}
      disabled={disabled}
      edge={h / 2}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      accessibilityLabel={sub ? `${label}, ${sub}` : label}
      style={[s.primary, { height: h, borderRadius: h / 2 }, style]}
    >
      {/* Désactivé : une pilule vide au filet doré en pointillés et au texte pâle. On voit que c'est l'action
          principale, pas encore possible, sans jamais la confondre avec un bouton secondaire.
          Chaque état porte son texte : l'un s'efface pendant que l'autre paraît, le mot se lit toujours. */}
      <Animated.View pointerEvents="none" style={[StyleSheet.absoluteFill, s.disabled, { borderRadius: h / 2 }, empty]} />
      <Animated.View pointerEvents="none" style={[s.primaryFace, empty]}>
        <PrimaryLabel label={label} sub={sub} tone="dim" />
      </Animated.View>
      <Animated.View pointerEvents="none" style={[StyleSheet.absoluteFill, s.primaryFace, s.goldFace, { borderRadius: h / 2 }, gold]}>
        <PrimaryLabel label={label} sub={sub} tone="onPrimary" />
      </Animated.View>
    </Press>
  );
}

/**
 * `tall` : à la hauteur du bouton principal, quand ils sont côte à côte (ActionRow).
 * `disabled` : pâle, on ne peut pas encore le toucher (« Plus tard » avant d'avoir choisi une case).
 */
export function SecondaryButton({ label, onPress, tone, tall, disabled, style }: {
  label: string; onPress: () => void; tone?: 'loss'; tall?: boolean; disabled?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  return (
    <Press
      onPress={onPress}
      disabled={disabled}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      edge={(tall ? size.primary : size.secondary) / 2}
      style={[s.secondary, tall && s.tall, onSheet ? s.onSheet : s.onCity, tone && s.lossEdge, disabled && s.ringOff, style]}
    >
      <T v="heading" tone={tone ?? 'text'} numberOfLines={1}>{label}</T>
    </Press>
  );
}

const GLYPH: Record<'close' | 'back', IconName> = { close: 'fermer', back: 'retour' };

/**
 * Un anneau de 48 avec une icône. `glyph` : close, back, ou une icône du kit (réglages, recentrer).
 * Sur la cité, un filet fin et un aplat léger ; dans un panneau, la teinte des cartes.
 * `travel` : c'est la place d'un anneau qui voyage (le disque des réglages devient la flèche de son panneau).
 * `follow` : la flèche ne prend l'anneau que s'il vient d'un autre disque. `here` faux : il est parti ailleurs.
 */
export function IconButton({ glyph, label, onPress, travel, follow, here }: {
  glyph: 'close' | 'back' | IconName; label: string; onPress: () => void; travel?: RingName; follow?: boolean; here?: boolean;
}) {
  const s = useStyles();
  const onSheet = useOnSheet();
  const icon = glyph === 'close' || glyph === 'back' ? GLYPH[glyph] : glyph;
  const { ref: place, style: ringLook } = useRing(travel, { tone: onSheet ? 'card' : 'plain', icon, iconPx: iconSize.bar }, here, { follow });
  return (
    <Press accessibilityLabel={label} accessibilityRole="button" onPress={onPress} hitSlop={6} edge={size.disc / 2}>
      <View ref={place} collapsable={false} style={s.discBox}>
        <Animated.View style={ringLook}>
          <View style={[s.disc, onSheet ? s.onSheet : s.ring]}>
            <Icon name={icon} size={iconSize.bar} />
          </View>
        </Animated.View>
      </View>
    </Press>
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
 * `travel` : c'est la place de l'anneau qui voyage (Travel.tsx). `here` faux : la place est cachée. `group` : des
 * places voisines entre lesquelles il passe sans trajet. `tick` : une vibration légère quand il s'y pose.
 */
export function Ring({ icon, tone = 'plain', d = size.ringSmall, iconPx, off, count, travel, here, group, tick, anchor }: RingPlace & {
  icon: IconName; tone?: RingTone; d?: number; iconPx?: number; off?: boolean; count?: number;
}) {
  const s = useStyles();
  const c = useColors();
  const look = { primary: s.ringOn, plain: s.ring, dashed: s.ringDashed, loss: s.ringLoss }[tone];
  const color = off ? c.textDim : tone === 'loss' ? c.loss : undefined;
  const px = iconPx ?? Math.round(d * 0.46);
  const { ref: place, style: ringLook } = useRing(travel, { tone, icon, iconPx: px }, here, { group, tick, anchor });
  return (
    <View ref={place} collapsable={false} style={{ width: d, height: d }}>
      <Animated.View style={ringLook}>
        <View style={[s.bigRing, { width: d, height: d, borderRadius: d / 2 }, look, off && s.ringOff]}>
          <Icon name={icon} size={px} color={color} />
        </View>
      </Animated.View>
      {count != null && count > 0 && <T v="heading" tone="accent" onCity style={s.count}>{count}</T>}
    </View>
  );
}

/** Les places de l'anneau qui voyage (voir Ring). */
export interface RingPlace {
  travel?: RingName; here?: boolean; group?: string; tick?: boolean;
  /** une vue qui marque l'endroit exact où l'anneau se pose, quand lui-même défile encore (le centre de Bâtir) */
  anchor?: RefObject<ViewInstance | null>;
}

/**
 * Un grand anneau, son icône, et son nom dessous en capitales espacées (« BÂTIR »). `tone` : voir RingTone.
 * `count` : un petit nombre doré en haut à droite (les chantiers en file).
 * `d` : le diamètre (size.ring par défaut). Sans `label`, l'anneau seul.
 */
export function RingButton({
  icon, label, tone = 'primary', count, d = size.ring, iconPx, off, breathe, onPress, accessibilityLabel, style, ...place
}: RingPlace & {
  icon: IconName; label?: string; tone?: RingTone; count?: number; d?: number; iconPx?: number;
  off?: boolean;
  /** respire doucement : quelque chose l'attend (Bâtir, quand un chantier est en file) */
  breathe?: boolean;
  onPress?: () => void; accessibilityLabel: string; style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const breath = useBreath(!!breathe);
  return (
    <Press
      onPress={onPress}
      disabled={!onPress}
      ring={d}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      style={[s.ringWrap, style]}
    >
      <Animated.View style={breath}>
        <Ring icon={icon} tone={tone} d={d} iconPx={iconPx} off={off} count={count} {...place} />
      </Animated.View>
      {label && <T v="label" tone={tone === 'primary' ? 'accent' : 'dim'} onCity style={s.ringLabel}>{label.toUpperCase()}</T>}
    </Press>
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
      // Après l'arrivée de l'anneau : il se pose d'abord, il respire ensuite.
      k.set(withDelay(MS.ringFar, withRepeat(
        withSequence(withTiming(BREATH_SCALE, { duration: BREATH_MS, easing: ease }), withTiming(1, { duration: BREATH_MS, easing: ease })),
        -1,
      )));
    } else {
      cancelAnimation(k);
      k.set(withTiming(1, { duration: 300 }));
    }
  }, [on, k]);
  return useAnimatedStyle(() => ({ transform: [{ scale: k.value }] }));
}

/**
 * Le cadran de la Menace : un anneau fin, l'arc doré de 0 à `value` (0 à 1, du haut, dans le sens des aiguilles),
 * et le nombre au milieu. `tone="loss"` : l'arc et le nombre en braise (la limite est atteinte). L'arc se dessine
 * jusqu'à sa valeur, le nombre défile avec lui.
 */
export function Gauge({ value, text, tone, d = size.gauge }: { value: number; text: string | number; tone?: 'loss'; d?: number }) {
  const s = useStyles();
  const c = useColors();
  const r = d / 2 - 4;
  const arc = tone === 'loss' ? c.loss : c.icon;
  const shown = useCountUp(text);
  return (
    <View style={[s.gauge, { width: d, height: d, borderRadius: d / 2 }]}>
      <Svg width={d} height={d} style={StyleSheet.absoluteFill}>
        <Circle cx={d / 2} cy={d / 2} r={r} stroke={c.ring} strokeWidth={1} fill="none" />
        <Arc value={value} d={d} r={r} width={2} color={arc} ms={MS.bar} />
      </Svg>
      <T v="title" tone={tone ?? 'text'} onCity>{shown}</T>
    </View>
  );
}

/** Un arc doré, du haut et dans le sens des aiguilles, qui avance jusqu'à `value` (0 à 1) sans à-coups. */
function Arc({ value, d, r, width, color, ms, steady }: {
  value: number; d: number; r: number; width: number; color: string; ms: number;
  /** une avancée régulière (le chrono, une fois par seconde), au lieu d'un trait qui ralentit en arrivant */
  steady?: boolean;
}) {
  const len = 2 * Math.PI * r;
  const k = useSharedValue(0);
  const v = Math.max(0, Math.min(1, value));
  const begun = useRef(false);
  useEffect(() => {
    // Le premier trait se dessine ; ensuite, au rythme de l'horloge.
    const even = steady && begun.current;
    begun.current = true;
    k.set(withTiming(v, even ? { duration: 1000, easing: Easing.linear } : { duration: ms, easing: FIL }));
  }, [v, k, ms, steady]);
  // Un trait vide garderait un point au bout rond : on l'éteint.
  const props = useAnimatedProps(() => ({ strokeDashoffset: len * (1 - k.value), strokeOpacity: Math.min(1, k.value * 200) }));
  return (
    <ACircle
      cx={d / 2} cy={d / 2} r={r} stroke={color} strokeWidth={width} fill="none" strokeLinecap="round"
      strokeDasharray={`${len} ${len}`} transform={`rotate(-90 ${d / 2} ${d / 2})`} animatedProps={props}
    />
  );
}

/**
 * Le grand anneau du focus : Bâtir (ou la tête du panneau) s'ouvre et devient le tour du chrono. Le trait doré avance
 * en continu de 0 à `value`, du haut. `children` : le temps qui reste, qui se fond une fois l'anneau posé.
 */
export function Dial({ value, children }: { value: number; children?: ReactNode }) {
  const s = useStyles();
  const c = useColors();
  const d = size.dial;
  const { ref: place, style: ringLook } = useRing('or', { tone: 'dial' }, true, { grab: true, far: true });
  const leaving = useLeaving();
  const k = useSharedValue(0);
  useEffect(() => {
    k.set(leaving ? withTiming(0, { duration: MS.out, ...SOFT })
      : withDelay(MS.ringFar * 0.7, withTiming(1, { duration: MS.row, ...SOFT }), ReduceMotion.Never));
  }, [leaving, k]);
  const inside = useAnimatedStyle(() => ({ opacity: k.value }));
  return (
    <View ref={place} collapsable={false} style={[s.bigRing, { width: d, height: d }]}>
      <Animated.View style={[StyleSheet.absoluteFill, ringLook]}>
        <View style={[s.dial, { width: d, height: d, borderRadius: d / 2 }]} />
        <Svg width={d} height={d} style={StyleSheet.absoluteFill}>
          <Arc value={value} d={d} r={d / 2 - 1.5} width={3} color={c.icon} ms={MS.bar} steady />
        </Svg>
      </Animated.View>
      <Animated.View style={[s.dialIn, inside]}>{children}</Animated.View>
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
          <Press
            key={String(o.value)}
            onPress={() => onChange(o.value)}
            accessibilityRole="button"
            accessibilityState={{ selected: on }}
            style={s.choice}
          >
            <Outline on={on} />
            <T v="heading">{o.label}</T>
          </Press>
        );
      })}
    </View>
  );
}

/** Le contour doré d'un choix : il se dessine autour de celui qu'on prend, et s'efface de celui qu'on quitte. */
function Outline({ on }: { on: boolean }) {
  const s = useStyles();
  const c = useColors();
  const [box, setBox] = useState<{ w: number; h: number } | null>(null);
  const line = useSharedValue(0);
  const seen = useSharedValue(0);
  const ready = box !== null;
  useEffect(() => {
    if (!ready) return;
    if (on) {
      line.set(0);
      line.set(withTiming(1, { duration: MS.draw, easing: FIL }));
      seen.set(withTiming(1, { duration: 160, ...SOFT }));
    } else seen.set(withTiming(0, { duration: 180, ...SOFT }));
  }, [on, ready, line, seen]);
  const w = box ? box.w - 1.5 : 0;
  const h = box ? box.h - 1.5 : 0;
  const r = h / 2;
  const len = 2 * Math.max(0, w - h) + 2 * Math.PI * r;
  const fill = useAnimatedStyle(() => ({ opacity: seen.value }));
  const draw = useAnimatedProps(() => ({ strokeDashoffset: len * (1 - line.value) }));
  return (
    <Animated.View
      pointerEvents="none"
      onLayout={(e) => setBox({ w: e.nativeEvent.layout.width, h: e.nativeEvent.layout.height })}
      style={[s.outline, fill]}
    >
      {box && (
        <Svg width={box.w} height={box.h}>
          <ARect
            x={0.75} y={0.75} width={w} height={h} rx={r} ry={r} fill="none" stroke={c.cardOnBorder} strokeWidth={1.5}
            strokeDasharray={`${len} ${len}`} animatedProps={draw}
          />
        </Svg>
      )}
    </Animated.View>
  );
}

/** Les tailles des jalons : le palier atteint est le plus grand. Un écran s'en sert pour tirer le trait entre deux. */
export const STEP = { here: 44, next: 40, done: 32 } as const;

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
  const k = useSharedValue(on ? 1 : 0);
  useEffect(() => {
    k.set(withTiming(on ? 1 : 0, { duration: on ? 260 : 160, ...SOFT }));
  }, [on, k]);
  const disc = useAnimatedStyle(() => ({ opacity: k.value, transform: [{ scale: 0.6 + 0.4 * k.value }] }));
  return (
    <View style={[s.checkOff, box]}>
      <Animated.View style={[s.bigRing, s.gold, box, s.checkOn, disc]}>
        <Icon name="coche" size={iconSize.badge} color={c.onPrimary} />
      </Animated.View>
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
 * `vertical` : debout, 4 de large, elle se remplit du bas vers le haut et prend la hauteur qu'on lui laisse ;
 * `down` : du haut vers le bas (une liste qui se lit en descendant, les embellissements de la tour).
 * `hair` : un fil d'un point, or qui luit un peu sur un filet fin (le palier, en haut de l'accueil).
 * Elle se dessine en arrivant, puis glisse d'une valeur à l'autre. `run` : elle se remplit d'elle-même, régulière, en
 * tant de millisecondes (le fil de temps d'une scène) ; `value` ne compte plus.
 */
export function Progress({ value = 0, run, width, vertical, down, hair, style }: {
  value?: number; run?: number | null; width?: number; vertical?: boolean; down?: boolean; hair?: boolean;
  style?: StyleProp<ViewStyle>;
}) {
  const s = useStyles();
  const to = Math.max(0, Math.min(1, value));
  const k = useSharedValue(0);
  const t0 = useRef(0);
  useEffect(() => {
    if (run === undefined) {
      k.set(withTiming(to, { duration: MS.bar, easing: FIL }));
    } else if (run !== null) {
      // La scène peut s'allonger en route : on reprend d'où on en est, pour arriver à l'heure.
      t0.current ||= Date.now();
      const left = Math.max(0, run - (Date.now() - t0.current));
      k.set(withTiming(1, { duration: left, easing: Easing.linear, reduceMotion: ReduceMotion.Never }));
    }
  }, [to, run, k]);
  const grow = useAnimatedStyle(() => ({ transform: [vertical ? { scaleY: k.value } : { scaleX: k.value }] }));
  if (vertical) {
    return (
      <View style={[s.trackV, style]}>
        <Animated.View style={[s.fillV, down ? s.fromTop : s.fromBottom, grow]} />
      </View>
    );
  }
  return (
    <View style={[hair ? s.hairTrack : s.track, width != null ? { width } : { alignSelf: 'stretch' }, style]}>
      <Animated.View style={[hair ? s.hairFill : s.fill, s.fromLeft, grow]} />
    </View>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  primary: { alignItems: 'center', justifyContent: 'center', paddingHorizontal: space.xxl },
  primaryFace: { alignItems: 'center', justifyContent: 'center' },
  goldFace: { paddingHorizontal: space.xxl, backgroundColor: c.primary },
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
  discBox: { width: size.disc, height: size.disc },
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
  dial: { backgroundColor: veil(c, 0.72), borderWidth: 1, borderColor: c.ring },
  dialIn: { alignItems: 'center', justifyContent: 'center' },
  gauge: { alignItems: 'center', justifyContent: 'center', backgroundColor: c.ringFill },
  mark: { alignItems: 'center', justifyContent: 'flex-end' },
  dot: { backgroundColor: '#FFF0CF', boxShadow: '0 0 6px 2px rgba(255, 190, 90, 0.85)' },
  hairTrack: { height: 1, backgroundColor: c.ring },
  hairFill: { width: '100%', height: 1, backgroundColor: c.icon, boxShadow: `0 0 6px ${c.icon}` },
  choices: { flexDirection: 'row', gap: space.sm },
  choice: {
    flex: 1, height: size.secondary, borderRadius: size.secondary / 2, alignItems: 'center', justifyContent: 'center',
    backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  // Par-dessus le filet pâle du choix : même boîte, bord compris.
  outline: { position: 'absolute', left: -1, right: -1, top: -1, bottom: -1, borderRadius: size.secondary / 2, backgroundColor: c.cardOn },
  track: { height: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden' },
  trackV: { width: 4, borderRadius: 2, backgroundColor: c.track, overflow: 'hidden', justifyContent: 'flex-end' },
  fillV: { width: 4, height: '100%', borderRadius: 2, backgroundColor: c.icon },
  fromLeft: { transformOrigin: 'left' },
  fromBottom: { transformOrigin: 'bottom' },
  fromTop: { transformOrigin: 'top' },
  checkOn: { position: 'absolute', left: -1.5, top: -1.5 },
  checkOff: { borderWidth: 1.5, borderColor: c.cardOnBorder, backgroundColor: c.card },
  stepNext: {
    alignItems: 'center', justifyContent: 'center', borderWidth: 1.5, borderStyle: 'dashed',
    borderColor: c.cardOnBorder, backgroundColor: c.card,
  },
  fill: { width: '100%', height: 4, borderRadius: 2, backgroundColor: c.icon },
  disabled: { borderWidth: 1.5, borderStyle: 'dashed', borderColor: c.cardOnBorder },
}));
