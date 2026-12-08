// Les petites étiquettes. Deux formes seulement :
// - Stat : une icône et un chiffre, sans fond (la pilule du haut, le coût dans une tuile).
// - Badge : une icône et un court texte dans une pilule. neutral pour un coût ou une durée,
//   gain pour ce qu'on gagne (jade), loss pour ce qui manque (braise). Même hauteur partout.

import { StyleSheet, View } from 'react-native';
import { iconSize, size, space, themed, useColors } from '../theme';
import { Icon, IconName } from './Icon';
import { T } from './Text';
import { useOnSheet } from './Surface';
import { useGlass } from '../frost';

export type BadgeTone = 'neutral' | 'gain' | 'loss';

export function Badge({ icon, text, tone = 'neutral', accessibilityLabel }: {
  icon?: IconName; text: string; tone?: BadgeTone; accessibilityLabel?: string;
}) {
  const s = useStyles();
  const c = useColors();
  const onSheet = useOnSheet();
  const glass = useGlass({ pill: true, on: !onSheet });
  const color = tone === 'gain' ? c.gain : tone === 'loss' ? c.loss : undefined;
  return (
    <View
     
      onLayout={glass.onLayout}
      accessible
      accessibilityLabel={accessibilityLabel ?? text}
      style={[
        s.badge, onSheet ? s.sheet : s.city,
        tone === 'gain' && (onSheet ? s.gain : s.gainCity), tone === 'loss' && (onSheet ? s.loss : s.lossCity),
        !icon && s.noIcon,
      ]}
    >
      {icon && <Icon name={icon} size={iconSize.badge} color={color} />}
      <T v="value" tone={tone === 'neutral' ? 'text' : tone} numberOfLines={1}>{text}</T>
    </View>
  );
}

/**
 * Une icône et un chiffre, sans fond. `tone` teinte les deux : loss quand il en manque, gain pour ce qu'on a gagné.
 * `onCity` : posé directement sur la cité (la ligne des matières de l'accueil), le chiffre prend son halo.
 */
export function Stat({ icon, value, tone, iconSize: is = iconSize.bar, onCity, accessibilityLabel }: {
  icon: IconName; value: string | number; tone?: 'loss' | 'gain'; iconSize?: number; onCity?: boolean; accessibilityLabel?: string;
}) {
  const s = useStyles();
  const c = useColors();
  return (
    <View style={s.stat} accessible accessibilityLabel={accessibilityLabel ?? String(value)}>
      <Icon name={icon} size={is} color={tone ? c[tone] : undefined} />
      <T v="value" tone={tone ?? 'text'} onCity={onCity} numberOfLines={1}>{value}</T>
    </View>
  );
}

const useStyles = themed((c) => StyleSheet.create({
  badge: {
    flexDirection: 'row', alignItems: 'center', gap: 5, alignSelf: 'flex-start',
    height: size.badge, borderRadius: size.badge / 2, paddingLeft: 9, paddingRight: space.md, borderWidth: 1,
  },
  noIcon: { paddingLeft: space.md },
  // Sur la cité, toujours le même verre (un fond teinté laisserait voir la cité à travers) : seuls le bord
  // et le texte prennent la couleur du gain ou du manque. Dans un panneau, opaque, le fond se teinte aussi.
  sheet: { backgroundColor: c.card, borderColor: c.cardBorder },
  city: { backgroundColor: c.glass, borderColor: c.glassBorder },
  gain: { backgroundColor: c.gainBg, borderColor: c.gainBorder },
  loss: { backgroundColor: c.lossBg, borderColor: c.lossBorder },
  gainCity: { borderColor: c.gainBorder },
  lossCity: { borderColor: c.lossBorder },
  stat: { flexDirection: 'row', alignItems: 'center', gap: 6 },
}));
