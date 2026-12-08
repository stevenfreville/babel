// Pendant le focus : le temps qui reste, en grand, et ce que les bâtisseurs montent.
// Étape 1 : les applis ne sont pas encore bloquées (étape 2), le compte à rebours tourne dans l'appli.

import { StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, building } from '@/rules';
import { FocusSession, focusEnd } from '@/kingdom/focus';
import { Bar, Glass, GlassButton, Icon, IconName } from './Glass';
import { colors, font } from './theme';
import { useBand } from './useBand';
import { buildingIcon, minutes, ownName } from './words';

function clock(ms: number): string {
  const s = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h > 0 ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

/**
 * `kingdom` : le royaume tel qu'il serait avec le focus déjà fait (previewFocus).
 * `onBand` : la cité visible entre l'horloge et le bandeau du bas, pour y centrer la tour.
 */
export function FocusView({ session, kingdom, now, onStop, onBand }: {
  session: FocusSession; kingdom: Kingdom; now: number; onStop: () => void; onBand?: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const band = useBand(onBand);
  const left = focusEnd(session) - now;
  const done = 1 - left / (session.minutes * 60_000);

  const q = kingdom.queue[0];
  let icon: IconName = 'batisseur';
  let what = 'Aucun chantier en file : ce focus ne bâtit rien';
  if (q?.kind === 'floor') {
    icon = 'etage';
    what = `Les bâtisseurs montent ${ownName('floor', kingdom.floors + 1)}`;
  } else if (q) {
    const type = building(kingdom, q.id)?.type ?? 'house';
    icon = buildingIcon(type);
    what = `Les bâtisseurs ${q.rebuild ? 'relèvent' : 'montent'} ${ownName(type)}`;
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      <LinearGradient
        pointerEvents="none"
        colors={['rgba(8,10,24,0.82)', 'rgba(8,10,24,0.5)', 'rgba(8,10,24,0)', 'rgba(8,10,24,0)', 'rgba(8,10,24,0.75)']}
        locations={[0, 0.32, 0.52, 0.74, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[styles.top, { top: insets.top + 16 }]} pointerEvents="none" onLayout={band.onTop}>
        <Glass radius={18} style={styles.badge}>
          <Icon name="temps" size={26} />
          <Text style={styles.badgeText}>Focus en cours</Text>
        </Glass>
        <Text style={styles.clock}>{clock(left)}</Text>
        <Text style={styles.sub}>encore, sur {minutes(session.minutes)}</Text>
        <Bar value={done} color={colors.goldBright} width={240} style={{ marginTop: 10 }} />
      </View>
      <View style={[styles.bottom, { bottom: insets.bottom + 32 }]} pointerEvents="box-none" onLayout={band.onBottom}>
        <Glass radius={26} style={styles.what}>
          <Icon name={icon} size={38} />
          <Text style={styles.whatText} numberOfLines={2}>{what}</Text>
        </Glass>
        <GlassButton label="Arrêter" tone="ember" height={48} onPress={onStop} />
        <Text style={styles.note}>{"Rien n'est perdu, le chantier reprendra au prochain focus."}</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  top: { position: 'absolute', left: 0, right: 0, alignItems: 'center', gap: 6 },
  badge: { height: 36, paddingLeft: 6, paddingRight: 14, flexDirection: 'row', alignItems: 'center', gap: 6 },
  badgeText: { color: colors.text, fontFamily: font.bold, fontSize: 14 },
  clock: {
    marginTop: 10, color: colors.text, fontFamily: font.heavy, fontSize: 76, lineHeight: 84, letterSpacing: 1,
    fontVariant: ['tabular-nums'], textShadowColor: 'rgba(0,0,0,0.4)', textShadowRadius: 8,
  },
  sub: { color: colors.textDim, fontFamily: font.semi, fontSize: 16 },
  bottom: { position: 'absolute', left: 24, right: 24, alignItems: 'center', gap: 12 },
  what: { minHeight: 52, paddingLeft: 8, paddingRight: 18, flexDirection: 'row', alignItems: 'center', gap: 10, maxWidth: '100%' },
  whatText: { color: colors.text, fontFamily: font.bold, fontSize: 16, flexShrink: 1 },
  note: { paddingHorizontal: 8, textAlign: 'center', color: colors.textDim, fontFamily: font.regular, fontSize: 13, lineHeight: 18 },
});
