// Pendant le focus (maquette « A ») : la pilule du haut dit jusqu'à quand, la ligne dessous ce que les
// bâtisseurs montent, et en bas le temps qui reste, en grand et léger, avec « Arrêter ».
// Étape 1 : les applis ne sont pas encore bloquées (étape 2), le compte à rebours tourne dans l'appli.

import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, building } from '@/rules';
import { FocusSession, focusEnd } from '@/kingdom/focus';
import { Icon, IconName, Pill, Progress, SecondaryButton, T } from './kit';
import { iconSize, size, space, useColors } from './theme';
import { useBand } from './useBand';
import { buildingIcon, minutes, ownName } from './words';

function clock(ms: number): string {
  const s = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h > 0 ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

/** « 22 h 40 » */
function hour(ms: number): string {
  const d = new Date(ms);
  return `${d.getHours()} h ${String(d.getMinutes()).padStart(2, '0')}`;
}

/**
 * `kingdom` : le royaume tel qu'il serait avec le focus déjà fait (previewFocus).
 * `onBand` : la cité visible entre la ligne du haut et le bloc du bas, pour y centrer la tour.
 */
export function FocusView({ session, kingdom, now, onStop, onBand }: {
  session: FocusSession; kingdom: Kingdom; now: number; onStop: () => void; onBand?: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const band = useBand(onBand);
  const end = focusEnd(session);
  const left = end - now;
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
  const veil = c.dark ? 'rgba(12, 14, 32, 0.84)' : 'rgba(255, 247, 234, 0.84)';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)', 'rgba(0,0,0,0)', veil]}
        locations={[0, 0.24, 0.6, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="none" onLayout={band.onTop}>
        <Pill style={s.bar}>
          <Icon name="temps" size={iconSize.bar} />
          <T v="value" numberOfLines={1} style={s.barText}>
            Focus en cours<T v="value" tone="dim">{` · jusqu’à ${hour(end)}`}</T>
          </T>
        </Pill>
        <View style={s.what}>
          <Icon name={icon} size={iconSize.badge} />
          <T v="body" onCity numberOfLines={2} style={s.whatText}>{what}</T>
        </View>
      </View>
      <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="box-none" onLayout={band.onBottom}>
        <T v="display" onCity style={s.clock}>{clock(left)}</T>
        <T v="body" tone="dim" onCity>restantes sur {minutes(session.minutes)}</T>
        <Progress value={done} width={220} style={s.progress} />
        <SecondaryButton label="Arrêter le chantier" tone="loss" onPress={onStop} style={s.stop} />
        <T v="caption" tone="dim" onCity center style={s.note}>{"Rien n'est perdu, le chantier reprendra au prochain focus."}</T>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.md },
  bar: { height: size.bar, paddingHorizontal: space.lg + 2, gap: space.sm, justifyContent: 'center' },
  barText: { flexShrink: 1 },
  what: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: space.sm, paddingHorizontal: space.md },
  whatText: { flexShrink: 1, textAlign: 'center' },
  bottom: { position: 'absolute', left: space.xxl, right: space.xxl, alignItems: 'center', gap: 2 },
  clock: { fontVariant: ['tabular-nums'], letterSpacing: 1 },
  progress: { marginTop: space.md, marginBottom: space.lg },
  stop: { alignSelf: 'stretch', marginHorizontal: space.xxl * 2 },
  note: { marginTop: space.md, paddingHorizontal: space.sm },
});
