// Ce qui se touche dans le kit : boutons, anneaux, cartes, pilules. Aucun écran ne refait son effet de toucher.

import type { ReactNode, RefObject } from 'react';
import { Pressable, type PressableProps, type StyleProp, StyleSheet, type ViewInstance, type ViewStyle } from 'react-native';
import Animated, { useAnimatedStyle, useSharedValue, withSequence, withTiming } from 'react-native-reanimated';
import { themed } from '../theme';
import { SOFT } from './motion';

const APressable = Animated.createAnimatedComponent(Pressable);

/**
 * Tout ce qui se touche dans le kit. Le doigt posé, la pièce s'estompe en douceur et revient. `edge` : le rayon de
 * son contour, dont le trait doré s'éclaire un instant (un bouton, un choix). `ring` : le diamètre de l'anneau posé en
 * haut, au milieu, dont c'est le trait qui s'éclaire (Bâtir et son nom dessous). Une `opacity` dans `style` reste comptée.
 */
export function Press({ ref, style, edge, ring, children, onPressIn, onPressOut, ...rest }: Omit<PressableProps, 'style' | 'children' | 'ref'> & {
  ref?: RefObject<ViewInstance | null>; style?: StyleProp<ViewStyle>; edge?: number; ring?: number; children?: ReactNode;
}) {
  const s = useStyles();
  const down = useSharedValue(0);
  const flash = useSharedValue(0);
  const flat = StyleSheet.flatten(style);
  const base = typeof flat?.opacity === 'number' ? flat.opacity : 1;
  const look = useAnimatedStyle(() => ({ opacity: base * (1 - 0.28 * down.value) }));
  const glow = useAnimatedStyle(() => ({ opacity: flash.value }));
  return (
    <APressable
      {...rest}
      ref={ref}
      onPressIn={(e) => {
        down.set(withTiming(1, { duration: 90, ...SOFT }));
        flash.set(withSequence(withTiming(1, { duration: 90 }), withTiming(0, { duration: 260 })));
        onPressIn?.(e);
      }}
      onPressOut={(e) => {
        down.set(withTiming(0, { duration: 220, ...SOFT }));
        onPressOut?.(e);
      }}
      style={[style, look]}
    >
      {children}
      {edge != null && <Animated.View pointerEvents="none" style={[StyleSheet.absoluteFill, s.flash, { borderRadius: edge }, glow]} />}
      {ring != null && (
        <Animated.View pointerEvents="none" style={[s.flash, s.ring, { width: ring, height: ring, borderRadius: ring / 2 }, glow]} />
      )}
    </APressable>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  flash: { borderWidth: 1.5, borderColor: c.iconGlow },
  ring: { position: 'absolute', top: 0, alignSelf: 'center' },
}));
