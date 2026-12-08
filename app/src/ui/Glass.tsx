// Les briques de l'interface : le verre fumé à filet doré, le bouton doré, le bouton de verre, l'icône.

import type { ReactNode } from 'react';
import { Image, ImageStyle, Pressable, StyleProp, StyleSheet, Text, View, ViewStyle } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import Svg, { Path } from 'react-native-svg';
import { colors, font } from './theme';

const ICONS = {
  batir: require('../../assets/icons/batir.png'),
  batisseur: require('../../assets/icons/batisseur.png'),
  bois: require('../../assets/icons/bois.png'),
  briques: require('../../assets/icons/briques.png'),
  briqueterie: require('../../assets/icons/briqueterie.png'),
  carriere: require('../../assets/icons/carriere.png'),
  chantier: require('../../assets/icons/chantier.png'),
  etage: require('../../assets/icons/etage.png'),
  maison: require('../../assets/icons/maison.png'),
  maisonBrique: require('../../assets/icons/maison-brique.png'),
  marbre: require('../../assets/icons/marbre.png'),
  menace: require('../../assets/icons/menace.png'),
  palais: require('../../assets/icons/palais.png'),
  population: require('../../assets/icons/population.png'),
  ruine: require('../../assets/icons/ruine.png'),
  scierie: require('../../assets/icons/scierie.png'),
  temps: require('../../assets/icons/temps.png'),
  tour: require('../../assets/icons/tour.png'),
  villa: require('../../assets/icons/villa.png'),
} as const;

export type IconName = keyof typeof ICONS;

export function Icon({ name, size, style }: { name: IconName; size: number; style?: StyleProp<ImageStyle> }) {
  return <Image source={ICONS[name]} style={[{ width: size, height: size }, style]} />;
}

/**
 * Verre fumé, filet doré, et un reflet clair le long du bord du haut.
 * `radius` sert aussi à retirer le reflet des coins arrondis.
 */
export function Glass({ style, radius, children, sheet }: {
  style?: StyleProp<ViewStyle>; radius: number; children?: ReactNode; sheet?: boolean;
}) {
  return (
    <View style={[styles.glass, sheet && styles.sheet, { borderRadius: radius }, style]}>
      <View pointerEvents="none" style={[styles.glow, { left: radius * 0.7, right: radius * 0.7 }]} />
      {children}
    </View>
  );
}

/** L'action principale : remplie d'or. */
export function GoldButton({ label, onPress, height = 60, icon, disabled, style }: {
  label: string; onPress: () => void; height?: number; icon?: IconName; disabled?: boolean; style?: StyleProp<ViewStyle>;
}) {
  const r = height / 2;
  return (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      style={({ pressed }) => [styles.goldWrap, { height, borderRadius: r }, disabled && styles.disabled, pressed && styles.pressed, style]}
    >
      <LinearGradient colors={[colors.goldLight, colors.goldDeep]} style={[StyleSheet.absoluteFill, { borderRadius: r }]} />
      <View pointerEvents="none" style={[styles.goldGlow, { left: r * 0.6, right: r * 0.6 }]} />
      {icon && <Icon name={icon} size={height * 0.65} />}
      <Text style={[styles.goldText, { fontSize: height >= 64 ? 22 : 19 }]}>{label}</Text>
    </Pressable>
  );
}

/** Action secondaire : verre clair, filet doré. */
export function GlassButton({ label, onPress, height = 50, tone, style }: {
  label: string; onPress: () => void; height?: number; tone?: 'ember'; style?: StyleProp<ViewStyle>;
}) {
  return (
    <Pressable
      onPress={onPress}
      style={({ pressed }) => [
        styles.glassBtn, { height, borderRadius: height / 2 }, tone === 'ember' && styles.emberBtn, pressed && styles.pressed, style,
      ]}
    >
      <Text style={[styles.glassBtnText, tone === 'ember' && { color: colors.emberText }]}>{label}</Text>
    </Pressable>
  );
}

/** Les tracés de la maquette (style Feather). */
const GLYPHS = {
  close: { d: 'M6 6l12 12M18 6L6 18', w: 2.6, px: 20 },
  back: { d: 'M15 5l-7 7 7 7', w: 2.6, px: 22 },
  gear: {
    d: 'M12 9a3 3 0 1 0 0 6 3 3 0 1 0 0-6zM19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z',
    w: 2,
    px: 24,
  },
} as const;

/** Bouton rond (fermer, retour, réglages) : un vrai disque qu'on voit, pas un signe tout seul. */
export function RoundButton({ glyph, onPress, label, size = 48 }: {
  glyph: keyof typeof GLYPHS; onPress: () => void; label: string; size?: number;
}) {
  const g = GLYPHS[glyph];
  return (
    <Pressable
      accessibilityLabel={label}
      accessibilityRole="button"
      onPress={onPress}
      hitSlop={6}
      style={({ pressed }) => [styles.round, { width: size, height: size, borderRadius: size / 2 }, pressed && styles.pressed]}
    >
      <Svg width={g.px} height={g.px} viewBox="0 0 24 24" fill="none">
        <Path d={g.d} stroke={colors.text} strokeWidth={g.w} strokeLinecap="round" strokeLinejoin="round" />
      </Svg>
    </Pressable>
  );
}

/** Une barre d'avancée fine. */
export function Bar({ value, color, width, style }: { value: number; color: string; width?: number; style?: StyleProp<ViewStyle> }) {
  const pct = `${Math.round(Math.max(0, Math.min(1, value)) * 100)}%` as const;
  return (
    <View style={[styles.track, width != null ? { width } : { flex: 1 }, style]}>
      <View style={[styles.fill, { width: pct, backgroundColor: color }]} />
    </View>
  );
}

const styles = StyleSheet.create({
  glass: {
    backgroundColor: colors.glass,
    borderWidth: 1,
    borderColor: colors.gold,
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 12,
    shadowOffset: { width: 0, height: 6 },
    // Pas d'elevation : sur Android, son ombre se voit à travers le verre comme un rectangle sombre.
    elevation: 0,
  },
  // Pas d'ombre Android sous un panneau : à travers le verre elle dessine un rectangle sombre.
  sheet: { backgroundColor: colors.glassSheet, elevation: 0, shadowOpacity: 0 },
  glow: { position: 'absolute', top: 0, height: 1, backgroundColor: colors.goldGlow },
  goldWrap: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 10,
    shadowColor: '#000',
    shadowOpacity: 0.4,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 5 },
    elevation: 8,
  },
  goldGlow: { position: 'absolute', top: 1, height: 1, backgroundColor: 'rgba(255, 255, 255, 0.65)' },
  goldText: { color: colors.goldText, fontFamily: font.heavy },
  glassBtn: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 24,
    backgroundColor: colors.glassLight,
    borderWidth: 1,
    borderColor: colors.gold,
  },
  emberBtn: { backgroundColor: 'rgba(23, 17, 11, 0.55)', borderColor: 'rgba(255, 128, 72, 0.6)' },
  glassBtnText: { color: colors.text, fontFamily: font.heavy, fontSize: 17 },
  round: {
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'rgba(23, 17, 11, 0.55)',
    borderWidth: 1,
    borderColor: 'rgba(242, 199, 122, 0.6)',
  },
  track: { height: 6, borderRadius: 3, backgroundColor: colors.track, overflow: 'hidden' },
  fill: { height: 6, borderRadius: 3 },
  disabled: { opacity: 0.45 },
  pressed: { opacity: 0.7 },
});
