// Les assemblages qui reviennent d'un écran à l'autre, pour qu'ils soient partout les mêmes.

import type { ReactNode } from 'react';
import { LayoutChangeEvent, StyleSheet, View } from 'react-native';
import { iconSize, space, size } from '../theme';
import { IconButton } from './Button';
import { Icon, IconName } from './Icon';
import { Pill } from './Surface';
import { T } from './Text';

/** La tête d'un panneau : une icône (facultative), le titre, une ligne dessous, et à droite un bouton. */
export function SheetHead({ icon, title, sub, right }: {
  icon?: IconName; title: string; sub?: ReactNode; right?: ReactNode;
}) {
  return (
    <View style={s.head}>
      {icon && <Icon name={icon} size={iconSize.hero} />}
      <View style={s.headText}>
        <T v="title" numberOfLines={1}>{title}</T>
        {sub != null && (typeof sub === 'string' ? <T v="caption" tone="dim">{sub}</T> : sub)}
      </View>
      {right}
    </View>
  );
}

/** L'intitulé d'une rangée (« DURÉE DU FOCUS »). */
export function SectionLabel({ children }: { children: string }) {
  return <T v="label" tone="dim" style={s.label}>{children.toUpperCase()}</T>;
}

/** Une rangée de badges qui passe à la ligne si besoin. */
export function BadgeRow({ children }: { children: ReactNode }) {
  return <View style={s.row}>{children}</View>;
}

/** La barre du haut d'un écran où l'on choisit dans la cité : retour et une consigne. */
export function TopBar({ text, onBack, top, onLayout }: {
  text: string; onBack: () => void; top: number; onLayout?: (e: LayoutChangeEvent) => void;
}) {
  return (
    <View pointerEvents="box-none" style={[s.top, { top }]} onLayout={onLayout}>
      <Pill style={s.bar}>
        <IconButton glyph="back" label="Retour" onPress={onBack} />
        <T v="body" style={s.barText}>{text}</T>
      </Pill>
    </View>
  );
}

const s = StyleSheet.create({
  head: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  headText: { flex: 1, gap: 2 },
  label: { marginTop: space.xs },
  row: { flexDirection: 'row', flexWrap: 'wrap', gap: space.sm },
  top: { position: 'absolute', left: space.lg, right: space.lg },
  bar: { minHeight: size.disc + 12, padding: 5, paddingRight: space.lg, gap: space.sm },
  barText: { flex: 1 },
});
