// Anciens noms, gardés pour les fichiers qui les importent encore (le toast de index.tsx, words.ts).
// Pour un nouvel écran : importer depuis './kit'.

import type { ReactNode } from 'react';
import type { StyleProp, ViewStyle } from 'react-native';
import { Pill } from './kit';

export type { IconName } from './kit';
export { Icon, Progress as Bar } from './kit';

/** = Pill. `radius` et `sheet` ne servent plus : une pilule est toujours arrondie à moitié de sa hauteur. */
export function Glass({ style, children }: { style?: StyleProp<ViewStyle>; radius?: number; children?: ReactNode; sheet?: boolean }) {
  return <Pill style={style}>{children}</Pill>;
}
