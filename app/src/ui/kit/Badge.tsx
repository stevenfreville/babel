// Les petites étiquettes. Deux formes seulement :
// - Stat : une icône et un chiffre, sans fond (la pilule du haut, le coût dans une tuile).
// - Badge : une icône et un court texte dans une pilule. neutral pour un coût ou une durée,
//   gain pour ce qu'on gagne (jade), loss pour ce qui manque (braise). Même hauteur partout.

import { useEffect, useRef, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { iconSize, size, space, themed, useColors } from '../theme';
import { Icon, IconName } from './Icon';
import { T } from './Text';
import { useOnSheet } from './Surface';

export type BadgeTone = 'neutral' | 'gain' | 'loss';

export function Badge({ icon, text, tone = 'neutral', accessibilityLabel }: {
  icon?: IconName; text: string; tone?: BadgeTone; accessibilityLabel?: string;
}) {
  const s = useStyles();
  const c = useColors();
  const onSheet = useOnSheet();
  const color = tone === 'gain' ? c.gain : tone === 'loss' ? c.loss : undefined;
  return (
    <View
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
  const shown = useCountUp(value);
  return (
    <View style={s.stat} accessible accessibilityLabel={accessibilityLabel ?? String(value)}>
      <Icon name={icon} size={is} color={tone ? c[tone] : undefined} />
      <T v="value" tone={tone ?? 'text'} onCity={onCity} numberOfLines={1}>{shown}</T>
    </View>
  );
}

/** Le temps que met un chiffre à monter jusqu'à sa nouvelle valeur. */
const COUNT_MS = 700;

/**
 * Un nombre entier qui monte (une ressource qui arrive) défile jusqu'à sa nouvelle valeur et ralentit en arrivant
 * (lot 5). Un nombre qui baisse, ou un texte, change tout de suite : une dépense n'a pas à se voir défiler.
 */
export function useCountUp(value: string | number): string | number {
  const [shown, setShown] = useState(value);
  const at = useRef(value);
  useEffect(() => {
    const from = at.current;
    if (typeof value !== 'number' || typeof from !== 'number' || !Number.isInteger(value) || !Number.isInteger(from)
      || value <= from) {
      at.current = value;
      setShown(value);
      return;
    }
    const t0 = Date.now();
    let frame = 0;
    const step = () => {
      const k = Math.min(1, (Date.now() - t0) / COUNT_MS);
      const n = Math.round(from + (value - from) * (1 - (1 - k) ** 3));
      at.current = n;
      setShown(n);
      if (k < 1) frame = requestAnimationFrame(step);
    };
    frame = requestAnimationFrame(step);
    return () => cancelAnimationFrame(frame);
  }, [value]);
  return shown;
}

const useStyles = themed((c) => StyleSheet.create({
  badge: {
    flexDirection: 'row', alignItems: 'center', gap: 5, alignSelf: 'flex-start',
    height: size.badge, borderRadius: size.badge / 2, paddingLeft: 9, paddingRight: space.md, borderWidth: 1,
  },
  noIcon: { paddingLeft: space.md },
  // Sur la cité, comme les anneaux : un aplat léger et un filet fin, toujours le même (un fond teinté laisserait
  // voir la cité à travers) ; seuls le bord et le texte prennent la couleur du gain ou du manque.
  // Dans un panneau, le fond se teinte aussi.
  sheet: { backgroundColor: c.card, borderColor: c.cardBorder },
  city: { backgroundColor: c.ringFill, borderColor: c.ring },
  gain: { backgroundColor: c.gainBg, borderColor: c.gainBorder },
  loss: { backgroundColor: c.lossBg, borderColor: c.lossBorder },
  gainCity: { borderColor: c.gainBorder },
  lossCity: { borderColor: c.lossBorder },
  stat: { flexDirection: 'row', alignItems: 'center', gap: 6 },
}));
