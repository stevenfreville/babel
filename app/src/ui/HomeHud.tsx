// L'accueil par-dessus la cité : bois, briques et habitants en haut, la Menace, la tour,
// les chantiers qui attendent, et un seul gros bouton doré « Bâtir ».

import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, TIERS, population } from '@/rules';
import { useMenace } from '@/kingdom/menace';
import { Bar, Glass, GoldButton, Icon, IconName, RoundButton } from './Glass';
import { colors, font } from './theme';
import { useBand } from './useBand';
import { minutes, plural } from './words';

/**
 * `onBand` : la cité visible entre la 2e rangée et le bas, pour y centrer la tour.
 * `bare` : sans le bas (bouton Bâtir, chantiers en attente), quand le tiroir Bâtir est ouvert par-dessus.
 */
export function HomeHud({ kingdom, onBuild, onSettings, onBand, bare }: {
  kingdom: Kingdom; onBuild: () => void; onSettings: () => void; onBand?: (band: Band) => void; bare?: boolean;
}) {
  const insets = useSafeAreaInsets();
  const band = useBand(onBand);
  const menace = useMenace();
  const pop = population(kingdom);
  const next = TIERS[kingdom.tier + 1];
  const marble = kingdom.tier >= 3 || kingdom.res.marble >= 1;
  const queued = kingdom.queue.length;
  const left = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const popChip = <Chip icon="population" value={pop} of={next?.pop} label={`${pop} habitants${next ? ` sur ${next.pop} pour le palier ${next.name}` : ''}`} />;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      {/* Comme la maquette : le ciel un peu plus sombre en haut, la terre en bas, pour lire les chiffres. */}
      <LinearGradient
        pointerEvents="none"
        colors={['rgba(30,34,62,0.55)', 'rgba(30,34,62,0.2)', 'rgba(30,34,62,0)', 'rgba(20,14,8,0)', 'rgba(20,14,8,0.5)']}
        locations={[0, 0.2, 0.4, 0.74, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[styles.row, { top: insets.top + 8 }]} pointerEvents="box-none">
        <Chip icon="bois" value={kingdom.res.wood} label="bois" />
        <Chip icon="briques" value={kingdom.res.brick} label="briques" />
        {marble ? <Chip icon="marbre" value={kingdom.res.marble} label="marbre" /> : popChip}
        <View style={styles.spacer} pointerEvents="none" />
        <RoundButton glyph="gear" label="Réglages" onPress={onSettings} />
      </View>

      <View style={[styles.row, { top: insets.top + 64 }]} pointerEvents="box-none" onLayout={band.onTop}>
        {marble && popChip}
        <Glass radius={22} style={styles.menace}>
          <Icon name="menace" size={34} />
          {/* Avec le marbre, les habitants passent sur cette rangée : la Menace se fait courte, sans barre. */}
          {marble ? (
            <Text style={styles.menaceText} numberOfLines={1}>
              {Math.round(menace.minutes)}<Text style={styles.dim}>/{menace.limit} min</Text>
            </Text>
          ) : (
            <>
              <Text style={styles.menaceText} numberOfLines={1}>
                {Math.round(menace.minutes)} min <Text style={styles.dim}>sur {menace.limit}</Text>
              </Text>
              <Bar value={menace.minutes / menace.limit} color={colors.ember} width={64} />
            </>
          )}
        </Glass>
        <View style={styles.spacer} pointerEvents="none" />
        <Glass radius={18} style={styles.floors}>
          <Icon name="tour" size={28} />
          <Text style={styles.floorsText}>
            {kingdom.floors} {plural(kingdom.floors, 'étage', 'étages')}
          </Text>
        </Glass>
      </View>

      <View
        style={[styles.bottom, { bottom: insets.bottom + 20 }, bare && styles.hidden]}
        pointerEvents={bare ? 'none' : 'box-none'}
        onLayout={band.onBottom}
      >
        {queued > 0 && (
          <Pressable onPress={onBuild} accessibilityRole="button">
            {({ pressed }) => (
              <Glass radius={20} style={[styles.waiting, pressed && styles.pressed]}>
                <Icon name="chantier" size={26} />
                <Text style={styles.waitingText} numberOfLines={1}>
                  {queued} {plural(queued, 'chantier attend', 'chantiers attendent')} ton focus · {minutes(left)}
                </Text>
              </Glass>
            )}
          </Pressable>
        )}
        <GoldButton label="Bâtir" icon="batir" height={68} onPress={onBuild} />
      </View>
    </View>
  );
}

function Chip({ icon, value, of, label }: { icon: IconName; value: number; of?: number; label: string }) {
  return (
    <Glass radius={22} style={styles.chip}>
      <View accessible accessibilityLabel={`${Math.floor(value)} ${label}`} style={styles.chipInner}>
        <Icon name={icon} size={34} />
        <Text style={styles.chipText}>
          {Math.floor(value)}
          {of != null && <Text style={styles.chipOf}>/{of}</Text>}
        </Text>
      </View>
    </Glass>
  );
}

const styles = StyleSheet.create({
  hidden: { opacity: 0 },
  row: { position: 'absolute', left: 14, right: 14, flexDirection: 'row', alignItems: 'center', gap: 8 },
  spacer: { flex: 1 },
  chip: { height: 44, paddingLeft: 5, paddingRight: 13, justifyContent: 'center' },
  chipInner: { flexDirection: 'row', alignItems: 'center', gap: 5 },
  chipText: { color: colors.text, fontFamily: font.heavy, fontSize: 17 },
  chipOf: { color: colors.textDim, fontFamily: font.bold, fontSize: 13 },
  menace: { height: 44, paddingLeft: 5, paddingRight: 14, flexDirection: 'row', alignItems: 'center', gap: 8, flexShrink: 1 },
  menaceText: { color: colors.text, fontFamily: font.heavy, fontSize: 15 },
  dim: { color: colors.textDim, fontFamily: font.semi },
  floors: { height: 36, paddingLeft: 4, paddingRight: 12, flexDirection: 'row', alignItems: 'center', gap: 4 },
  floorsText: { color: colors.text, fontFamily: font.heavy, fontSize: 14 },
  bottom: { position: 'absolute', left: 16, right: 16, gap: 10 },
  waiting: { height: 40, paddingHorizontal: 16, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8 },
  waitingText: { color: '#E3D6C0', fontFamily: font.bold, fontSize: 14, flexShrink: 1 },
  pressed: { opacity: 0.7 },
});
