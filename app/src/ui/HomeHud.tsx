// L'accueil par-dessus la cité (maquette « A », choisie le 8 décembre) : une seule pilule de verre en haut
// (temps d'applis, bois, briques, marbre), dessous le palier dans une pilule avec sa jauge (elle ouvre le chemin
// des paliers), et en bas le bouton crème « Bâtir ».
// Le chantier entamé se reprend depuis une petite pilule au-dessus de Bâtir.

import { Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, TIERS, population } from '@/rules';
import { useMenace } from '@/kingdom/menace';
import { Icon, IconButton, Pill, PrimaryButton, Progress, Stat, T } from './kit';
import { iconSize, size, space, useColors } from './theme';
import { useBand } from './useBand';
import { headSite, minutes, ownName, plural } from './words';

/**
 * `onBand` : la cité visible entre la ligne du palier et le bas, pour y centrer la tour.
 * `bare` : sans le bas (bouton Bâtir, chantier à reprendre), quand un panneau est ouvert par-dessus.
 * `onRecenter` : la vue a été déplacée au doigt ; un disque à gauche de Bâtir la ramène sur la tour.
 */
export function HomeHud({ kingdom, onBuild, onResume, onSettings, onTiers, onBand, bare, onRecenter }: {
  kingdom: Kingdom; onBuild: () => void; onResume: () => void; onSettings: () => void; onTiers: () => void;
  onBand?: (band: Band) => void; bare?: boolean; onRecenter?: () => void;
}) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const band = useBand(onBand);
  const menace = useMenace();
  const over = menace.minutes > menace.limit;
  const pop = population(kingdom);
  const next = TIERS[kingdom.tier + 1];
  const marble = kingdom.tier >= 3 || kingdom.res.marble >= 1;
  const queued = kingdom.queue.length;
  const left = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  // Un chantier entamé puis arrêté : on propose de le reprendre, avec ce qu'il lui reste.
  const head = headSite(kingdom);
  const resume = head && head.left < head.total - 1e-6
    ? `Reprendre ${ownName(head.type, head.floor)} · encore ${minutes(head.left)}`
    : `${queued} ${plural(queued, 'chantier attend', 'chantiers attendent')} ton focus · ${minutes(left)}`;
  const tier = TIERS[kingdom.tier]!;
  const habitants = `${pop}${next ? `/${next.pop}` : ''} habitants`;
  // La jauge part du seuil du palier atteint : il reste acquis même si des maisons tombent.
  const toNext = next ? (pop - tier.pop) / (next.pop - tier.pop) : 1;
  const res = (n: number) => Math.floor(n);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      {/* Un voile léger en haut et en bas, pour lire par-dessus la cité sans la cacher. */}
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)', 'rgba(0,0,0,0)', c.scrimBottom]}
        locations={[0, 0.24, 0.72, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        <Pill style={s.bar}>
          <View
            style={s.time}
            accessible
            accessibilityLabel={`${minutes(menace.minutes)} d'applis aujourd'hui, sur ${minutes(menace.limit)}`}
          >
            <Stat icon="temps" value={minutes(menace.minutes)} tone={over ? 'loss' : undefined} />
            <T v="value" tone="dim" numberOfLines={1} style={s.of}>/ {minutes(menace.limit)}</T>
          </View>
          <Stat icon="bois" value={res(kingdom.res.wood)} accessibilityLabel={`${res(kingdom.res.wood)} bois`} />
          <Stat icon="briques" value={res(kingdom.res.brick)} accessibilityLabel={`${res(kingdom.res.brick)} briques`} />
          {marble && <Stat icon="marbre" value={res(kingdom.res.marble)} accessibilityLabel={`${res(kingdom.res.marble)} marbre`} />}
        </Pill>
        <Pressable
          onPress={onTiers}
          accessibilityRole="button"
          accessibilityLabel={`${tier.name}, ${habitants}. Voir les paliers`}
          style={({ pressed }) => [s.tierWrap, pressed && s.pressed]}
        >
          <Pill style={s.tier}>
            <Icon name="palier" size={iconSize.bar} />
            <View style={s.tierText}>
              <T v="value" numberOfLines={1}>{tier.name} <T v="caption" tone="dim">· {habitants}</T></T>
              <Progress value={toNext} />
            </View>
            <Icon name="fleche" size={iconSize.badge} />
          </Pill>
        </Pressable>
      </View>

      <View
        style={[s.bottom, { bottom: insets.bottom + space.xxl }, bare && s.hidden]}
        pointerEvents={bare ? 'none' : 'box-none'}
        onLayout={band.onBottom}
      >
        {queued > 0 && (
          <Pressable
            onPress={onResume}
            accessibilityRole="button"
            style={({ pressed }) => [s.resumeWrap, pressed && s.pressed]}
          >
            <Pill style={s.resume}>
              <Icon name="chantier" size={iconSize.badge} />
              <T v="body" numberOfLines={1} style={s.resumeText}>{resume}</T>
            </Pill>
          </Pressable>
        )}
        <View style={s.actions} pointerEvents="box-none">
          <PrimaryButton label="Bâtir" large onPress={onBuild} style={s.build} />
          {onRecenter && (
            <View style={s.recenter}>
              <IconButton glyph="recentrer" label="Recentrer sur la tour" onPress={onRecenter} />
            </View>
          )}
          <View style={s.gear}>
            <IconButton glyph="reglages" label="Réglages" onPress={onSettings} />
          </View>
        </View>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  hidden: { opacity: 0 },
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.md },
  bar: { height: size.bar, paddingHorizontal: space.lg + 2, gap: space.lg },
  time: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 5, minWidth: 0 },
  of: { flexShrink: 1 },
  bottom: { position: 'absolute', left: space.lg, right: space.lg, gap: space.lg },
  tierWrap: { alignSelf: 'center', maxWidth: '100%' },
  tier: { minHeight: size.tap + 6, paddingLeft: space.lg, paddingRight: space.md + 2, gap: space.md },
  tierText: { flexShrink: 1, gap: 5, paddingVertical: space.sm },
  resumeWrap: { alignSelf: 'center', maxWidth: '100%' },
  resume: { height: size.tap, paddingLeft: space.md, paddingRight: space.lg, gap: space.sm },
  resumeText: { flexShrink: 1 },
  actions: { height: size.primaryLarge, alignItems: 'center', justifyContent: 'center' },
  build: { width: 200 },
  gear: { position: 'absolute', right: 2, top: (size.primaryLarge - size.disc) / 2 },
  recenter: { position: 'absolute', left: 2, top: (size.primaryLarge - size.disc) / 2 },
  pressed: { opacity: 0.72 },
});
