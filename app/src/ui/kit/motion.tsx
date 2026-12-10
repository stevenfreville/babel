// Le mouvement de l'interface (proposition C « L'anneau », choisie par Steven le 10 décembre). Rien n'apparaît ni ne
// disparaît d'un coup : ce qui arrive se fond (Fade), ce qui s'en va reste le temps de se fondre (Stay).
// L'anneau qui voyage d'un écran à l'autre est dans Travel.tsx.
// Si les animations sont coupées dans Android, les trajets disparaissent et il reste les fondus.

import { Children, createContext, isValidElement, type ReactElement, type ReactNode, useContext, useEffect, useState } from 'react';
import { StyleSheet, View, type ViewProps } from 'react-native';
import Animated, { Easing, ReduceMotion, type SharedValue, useAnimatedStyle, useSharedValue, withDelay, withTiming } from 'react-native-reanimated';
import { GlassOff } from '../frost';
import { MS } from './ms';

/** La courbe de l'anneau, et de la caméra de la cité : elle part doucement et se pose longtemps. */
export const FIL = Easing.bezier(0.5, 0, 0.1, 1);
/** Un fondu se joue même si les animations sont coupées dans Android. */
export const SOFT = { easing: Easing.inOut(Easing.quad), reduceMotion: ReduceMotion.Never } as const;

const Leaving = createContext(false);
/** Vrai pour un écran qui s'en va et n'est plus là que le temps de son fondu (Stay). */
export const useLeaving = () => useContext(Leaving);

interface Kept { key: string; at: number; el: ReactElement }

function elements(children: ReactNode): Kept[] {
  const out: Kept[] = [];
  Children.forEach(children, (el, at) => {
    if (isValidElement(el)) out.push({ key: `${at}:${el.key ?? ''}`, at, el });
  });
  return out;
}

/**
 * Garde un moment ce qui vient de partir, pour qu'il se fonde au lieu de disparaître. À poser autour des morceaux
 * d'un écran qui vont et viennent, chacun à sa place : `<Stay>{a && <A />}{b && <B />}</Stay>`. Ce qui part ne se
 * touche plus, rend son verre, et l'apprend par useLeaving (Sheet, Layer et Fade s'en occupent seuls).
 * Chaque morceau prend toute la place de son parent : il se pose lui-même, en absolu.
 */
export function Stay({ children }: { children?: ReactNode }) {
  const outer = useLeaving();
  const [seen, setSeen] = useState(() => ({ children, list: elements(children) }));
  const [gone, setGone] = useState<Kept[]>([]);
  if (seen.children !== children) {
    const list = elements(children);
    const here = new Set(list.map((k) => k.key));
    const left = seen.list.filter((k) => !here.has(k.key));
    setSeen({ children, list });
    if (left.length || gone.some((k) => here.has(k.key))) {
      const again = new Set(left.map((k) => k.key));
      setGone([...gone.filter((k) => !here.has(k.key) && !again.has(k.key)), ...left]);
    }
  }
  useEffect(() => {
    if (!gone.length) return;
    const timer = setTimeout(() => setGone([]), MS.stay);
    return () => clearTimeout(timer);
  }, [gone]);

  const all = [...gone.map((k) => ({ ...k, leaving: true })), ...seen.list.map((k) => ({ ...k, leaving: false }))]
    .sort((a, b) => a.at - b.at);
  return all.map(({ key, el, leaving }) => (
    <Leaving.Provider key={key} value={outer || leaving}>
      <GlassOff off={leaving}>
        <View
          style={StyleSheet.absoluteFill}
          pointerEvents={leaving ? 'none' : 'box-none'}
          importantForAccessibility={leaving ? 'no-hide-descendants' : 'auto'}
        >
          {el}
        </View>
      </GlassOff>
    </Leaving.Provider>
  ));
}

/** Où en est le fondu de la rangée où l'on se trouve (Surface.tsx), de 0 à 1 : l'anneau qui s'y pose l'attend. */
export const RowFade = createContext<SharedValue<number> | null>(null);

/**
 * Ce qui arrive en fondu, et s'en va pareil. `on` faux : caché sans être démonté (le bas de l'accueil sous un
 * panneau). `after` : il attend ce temps-là avant d'arriver. Sur place : le verre d'une pilule ou d'une bulle est
 * flouté par la cité là où elle est, il ne suivrait pas une bulle qui glisse.
 */
export function Fade({ on = true, ms = MS.row, out = MS.out, after = 0, style, children, pointerEvents, ...rest }: ViewProps & {
  on?: boolean; ms?: number; out?: number; after?: number; children?: ReactNode;
}) {
  const leaving = useLeaving();
  const shown = on && !leaving;
  const k = useSharedValue(0);
  useEffect(() => {
    k.set(shown ? withDelay(after, withTiming(1, { duration: ms, ...SOFT }), ReduceMotion.Never) : withTiming(0, { duration: out, ...SOFT }));
  }, [shown, k, ms, out, after]);
  const look = useAnimatedStyle(() => ({ opacity: k.value }));
  return (
    <Animated.View
      {...rest}
      pointerEvents={shown ? pointerEvents : 'none'}
      importantForAccessibility={shown ? 'auto' : 'no-hide-descendants'}
      style={[style, look]}
    >
      {children}
    </Animated.View>
  );
}
