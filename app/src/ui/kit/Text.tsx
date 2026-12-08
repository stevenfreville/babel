// Le texte : une des huit tailles du thème, une des cinq teintes. Rien d'autre.

import type { ReactNode } from 'react';
import { StyleProp, StyleSheet, Text, TextProps, TextStyle } from 'react-native';
import { TypeName, themed, type } from '../theme';

export type Tone = 'text' | 'dim' | 'gain' | 'loss' | 'cream';

/**
 * `v` : la taille (display, title, heading, button, value, body, caption, label).
 * `tone` : la teinte. `onCity` : posé directement sur la cité, avec une ombre douce pour se lire partout.
 */
export function T({ v = 'body', tone = 'text', onCity, center, style, children, ...rest }: TextProps & {
  v?: TypeName; tone?: Tone; onCity?: boolean; center?: boolean; style?: StyleProp<TextStyle>; children?: ReactNode;
}) {
  const s = useStyles();
  return (
    <Text {...rest} style={[type[v], s[tone], onCity && s.onCity, center && s.center, style]}>
      {children}
    </Text>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  text: { color: c.text },
  dim: { color: c.textDim },
  gain: { color: c.gain },
  loss: { color: c.loss },
  cream: { color: c.creamText },
  onCity: { textShadowColor: c.shade, textShadowRadius: 6, textShadowOffset: { width: 0, height: 1 } },
  center: { textAlign: 'center' },
}));
