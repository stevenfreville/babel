// HoldRing : le grand anneau qu'on maintient (« Pose la dernière brique », ui/FinishView.tsx). L'arc se remplit tant
// que le doigt tient ; lâché trop tôt, il se vide plus vite qu'il ne s'est rempli, et rien n'est perdu. Plein, il
// prévient une fois (onFull). Le doigt peut glisser un peu sans le lâcher. Avec un lecteur d'écran, un double appui
// suffit. L'anneau du chrono vient s'y poser (Travel.tsx). Le temps est compté ici, l'arc ne fait que le montrer : la
// cité suit avec la même durée (finish.gd).

import { useEffect, useRef } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import Animated, { Easing, useAnimatedProps, useAnimatedStyle, useSharedValue, withTiming } from 'react-native-reanimated';
import Svg, { Circle } from 'react-native-svg';
import { feelHold, feelLaid } from '@/feel';
import { size, space, themed, useColors } from '../theme';
import { Ring } from './Button';
import type { IconName } from './Icon';
import { T } from './Text';

/** Le temps de tenir, en ms (HOLD dans game/scripts/kingdom/finish.gd). */
export const HOLD_MS = 1150;
/** Lâché, il se vide plus vite, en parts par seconde (LET_GO dans finish.gd). */
const LET_GO = 2.2;
const TICK_MS = 130;
const ArcCircle = Animated.createAnimatedComponent(Circle);

export function HoldRing({ icon, label, onHold, onFull, accessibilityLabel }: {
  icon: IconName; label: string;
  /** le doigt tient (true) ou lâche avant la fin (false) */
  onHold?: (on: boolean) => void;
  onFull: () => void;
  accessibilityLabel: string;
}) {
  const s = useStyles();
  const c = useColors();
  const d = size.hold;
  const r = d / 2 - 4;
  const len = 2 * Math.PI * r;
  const shown = useSharedValue(0);
  // L'avancée au dernier appui ou lâcher, et son heure : de quoi savoir où on en est sans lire l'animation.
  const from = useRef(0);
  const at = useRef(0);
  const holding = useRef(false);
  const full = useRef(false);
  const timers = useRef<{ end?: ReturnType<typeof setTimeout>; tick?: ReturnType<typeof setInterval> }>({});

  const where = () => {
    const dt = Date.now() - at.current;
    return holding.current ? Math.min(1, from.current + dt / HOLD_MS) : Math.max(0, from.current - (dt / 1000) * LET_GO);
  };
  const stop = () => {
    clearTimeout(timers.current.end);
    clearInterval(timers.current.tick);
  };
  useEffect(() => {
    const now = timers.current;
    return () => {
      clearTimeout(now.end);
      clearInterval(now.tick);
    };
  }, []);

  const finish = () => {
    stop();
    full.current = true;
    shown.value = withTiming(1, { duration: 80 });
    feelLaid();
    onFull();
  };
  const press = () => {
    if (full.current) return;
    const k = where();
    from.current = k;
    at.current = Date.now();
    holding.current = true;
    const left = HOLD_MS * (1 - k);
    shown.value = withTiming(1, { duration: left, easing: Easing.linear });
    stop();
    feelHold(k);
    timers.current.tick = setInterval(() => feelHold(where()), TICK_MS);
    timers.current.end = setTimeout(finish, left);
    onHold?.(true);
  };
  const release = () => {
    if (full.current || !holding.current) return;
    const k = where();
    from.current = k;
    at.current = Date.now();
    holding.current = false;
    stop();
    shown.value = withTiming(0, { duration: (1000 * k) / LET_GO, easing: Easing.linear });
    onHold?.(false);
  };

  const arc = useAnimatedProps(() => ({ strokeDashoffset: len * (1 - shown.value), opacity: shown.value > 0.01 ? 1 : 0 }));
  const sink = useAnimatedStyle(() => ({ transform: [{ scale: 1 - 0.06 * shown.value }] }));
  return (
    <Pressable
      onPressIn={press}
      onPressOut={release}
      pressRetentionOffset={size.hold}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      accessibilityActions={[{ name: 'activate' }]}
      onAccessibilityAction={() => { if (!full.current) finish(); }}
      style={s.wrap}
    >
      <View style={s.ring}>
        <Svg width={d} height={d} style={StyleSheet.absoluteFill}>
          <Circle cx={d / 2} cy={d / 2} r={r} stroke={c.ring} strokeWidth={1} fill="none" />
          <ArcCircle
            cx={d / 2} cy={d / 2} r={r} stroke={c.icon} strokeWidth={4} fill="none" strokeLinecap="round"
            strokeDasharray={`${len} ${len}`} animatedProps={arc} transform={`rotate(-90 ${d / 2} ${d / 2})`}
          />
        </Svg>
        <Animated.View style={sink}>
          <Ring icon={icon} tone="primary" d={size.holdIn} travel="or" />
        </Animated.View>
      </View>
      <T v="label" onCity style={s.label}>{label.toUpperCase()}</T>
    </Pressable>
  );
}

const useStyles = themed(() => StyleSheet.create({
  wrap: { alignItems: 'center', gap: space.sm + 2 },
  ring: { width: size.hold, height: size.hold, alignItems: 'center', justifyContent: 'center' },
  label: { paddingLeft: 3.3 },
}));
