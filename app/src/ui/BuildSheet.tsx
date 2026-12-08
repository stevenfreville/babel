// Bâtir, en tiroir bas (proposition B, choisie le 8 décembre) : la cité reste visible au-dessus, avec ses
// flèches dorées, et on touche un bâtiment pour l'améliorer. Dans le tiroir on fait défiler ce qu'on peut
// lancer : l'étage suivant de la tour en doré, les améliorations, les bâtiments débloqués, puis ceux du
// palier suivant en silhouette. Pas de voile sur la cité : elle reste touchable.

import { useEffect, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import {
  BUILDINGS, BUILD_MENU, BuildingType, Cost, FLOOR_POP, Kingdom, MATERIALS, QUEUE_MAX, TIERS, isUnlocked, missing,
  nextFloor, queueFull, upgradable, upgradeSpec,
} from '@/rules';
import { Glass, Icon, IconName, RoundButton } from './Glass';
import { colors, font } from './theme';
import { MAT_ICON, atTier, buildingIcon, minutes } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];

export function BuildSheet({ kingdom, onPick, onUpgrade, onClose, onHeight }: {
  kingdom: Kingdom;
  onPick: (type: BuildingType | 'floor') => void;
  /** ouvre la fiche d'amélioration de ce bâtiment (la caméra va vers lui) */
  onUpgrade: (id: number) => void;
  onClose: () => void;
  /** hauteur du tiroir en dp, pour que la cité se cadre au-dessus */
  onHeight?: (h: number) => void;
}) {
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [trayY, setTrayY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && trayY > 0) onHeight(rootH - trayY);
  }, [rootH, trayY, onHeight]);

  const full = queueFull(kingdom);
  const floor = nextFloor(kingdom);
  const ready = upgradable(kingdom);
  const queued = kingdom.queue.length;
  const left = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const nextTier = kingdom.tier + 1;

  // Les améliorations débloquées : on touche la tuile, et la fiche s'ouvre sur un bâtiment à améliorer.
  const upgrades = TYPES.filter((t) => BUILDINGS[t].upgradeOf && isUnlocked(kingdom, t)).map((to) => {
    const from = BUILDINGS[to].upgradeOf!;
    const target = ready.find((b) => b.type === from)
      ?? kingdom.buildings.find((b) => b.type === from && b.state === 'built');
    return { to, from, spec: upgradeSpec(from)!, target };
  });

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <View style={styles.wrap} onLayout={(e) => setTrayY(e.nativeEvent.layout.y)}>
        <Glass radius={28} sheet style={[styles.sheet, { paddingBottom: insets.bottom + 16 }]}>
          <View style={styles.head}>
            <Text style={styles.title}>Bâtir</Text>
            {queued > 0 && (
              <View style={styles.queue} accessible accessibilityLabel={`${queued} chantiers en cours, ${minutes(left)}`}>
                <Icon name="chantier" size={28} />
                <Text style={styles.queueText}>
                  {queued} sur {QUEUE_MAX} · {minutes(left)}
                </Text>
              </View>
            )}
            <View style={styles.spacer} />
            <RoundButton glyph="close" label="Fermer Bâtir" onPress={onClose} />
          </View>

          {full ? (
            <Text style={styles.note}>{QUEUE_MAX} chantiers au plus. Lance un focus pour les finir, puis reviens.</Text>
          ) : ready.length > 0 ? (
            <View style={styles.hint}>
              <UpDisc />
              <Text style={styles.hintText}>Touche un bâtiment à flèche dorée pour l’améliorer.</Text>
            </View>
          ) : null}

          <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.tiles}>
            <Tile
              icon="etage"
              name={`Étage ${floor.n}`}
              cost={floor.cost}
              focusMin={floor.focusMin}
              gain={{ n: FLOOR_POP, icon: 'population' }}
              kingdom={kingdom}
              full={full}
              gold
              onPress={() => onPick('floor')}
            />
            {upgrades.map(({ to, from, spec, target }) => (
              <Tile
                key={to}
                icon={buildingIcon(to)}
                name={BUILDINGS[to].name}
                sub={`${target ? 'sur' : 'il faut'} une ${BUILDINGS[from].name.toLowerCase()}`}
                cost={spec.cost}
                focusMin={spec.focusMin}
                gain={{ n: BUILDINGS[to].pop - BUILDINGS[from].pop, icon: 'population' }}
                kingdom={kingdom}
                full={full}
                upgrade
                blocked={!target}
                onPress={() => target && onUpgrade(target.id)}
              />
            ))}
            {BUILD_MENU.filter((t) => isUnlocked(kingdom, t)).map((type) => {
              const d = BUILDINGS[type];
              return (
                <Tile
                  key={type}
                  icon={buildingIcon(type)}
                  name={d.name}
                  cost={d.cost}
                  focusMin={d.focusMin}
                  gain={d.makes ? { n: d.makes.perHour, icon: MAT_ICON[d.makes.material], perHour: true } : { n: d.pop, icon: 'population' }}
                  kingdom={kingdom}
                  full={full}
                  onPress={() => onPick(type)}
                />
              );
            })}
            {nextTier < TIERS.length && TYPES.filter((t) => BUILDINGS[t].tier === nextTier).map((type) => (
              <Locked key={type} type={type} tier={nextTier} />
            ))}
          </ScrollView>
        </Glass>
      </View>
    </View>
  );
}

/** Le petit disque doré à flèche, comme au-dessus des bâtiments dans la cité. */
function UpDisc() {
  return (
    <View style={styles.disc}>
      <Svg width={16} height={16} viewBox="0 0 24 24" fill="none">
        <Path d="M12 19V6M6 11l6-6 6 6" stroke={colors.goldText} strokeWidth={3} strokeLinecap="round" strokeLinejoin="round" />
      </Svg>
    </View>
  );
}

function Tile({ icon, name, sub, cost, focusMin, gain, kingdom, full, gold, upgrade, blocked, onPress }: {
  icon: IconName; name: string; sub?: string; cost: Cost; focusMin: number;
  gain: { n: number; icon: IconName; perHour?: boolean };
  kingdom: Kingdom; full: boolean; gold?: boolean; upgrade?: boolean; blocked?: boolean; onPress: () => void;
}) {
  const lack = missing(kingdom, cost);
  // Une amélioration s'ouvre même trop chère : sa fiche dit ce qui manque. Un chantier neuf, non.
  const off = full || blocked || (!upgrade && Object.keys(lack).length > 0);
  return (
    <Pressable
      onPress={onPress}
      disabled={off}
      accessibilityRole="button"
      accessibilityState={{ disabled: off }}
      accessibilityLabel={`${name}${sub ? `, ${sub.toLowerCase()}` : ''}, ${minutes(focusMin)}`}
      style={({ pressed }) => [
        styles.tile, gold && styles.tileGold, upgrade && styles.tileUpgrade, off && styles.tileOff, pressed && styles.pressed,
      ]}
    >
      <Icon name={icon} size={60} style={off && { opacity: 0.55 }} />
      <Text style={[styles.name, gold && { color: colors.goldLight }]} numberOfLines={2}>{name}</Text>
      {sub && <Text style={styles.sub} numberOfLines={1}>{sub}</Text>}
      <View style={styles.cost}>
        {MATERIALS.filter((m) => (cost[m] ?? 0) > 0).map((m) => (
          <View key={m} style={styles.mat}>
            <Icon name={MAT_ICON[m]} size={20} />
            <Text style={[styles.matText, lack[m] != null && { color: colors.emberText }]}>{cost[m]}</Text>
          </View>
        ))}
        <Text style={styles.time}>{minutes(focusMin)}</Text>
      </View>
      <View style={styles.gain}>
        <Text style={styles.gainText}>+{gain.n}</Text>
        <Icon name={gain.icon} size={22} />
        {gain.perHour && <Text style={styles.perHour}>/h</Text>}
      </View>
    </Pressable>
  );
}

function Locked({ type, tier }: { type: BuildingType; tier: number }) {
  const d = BUILDINGS[type];
  const how = d.upgradeOf ? `en améliorant une ${BUILDINGS[d.upgradeOf].name.toLowerCase()}` : `${TIERS[tier]!.pop} habitants`;
  return (
    <View
      accessible
      accessibilityLabel={`${d.name}, se débloque ${atTier(tier).toLowerCase()}, ${how}`}
      style={[styles.tile, styles.tileLocked]}
    >
      <Icon name={buildingIcon(type)} size={60} style={styles.silhouette} />
      <Text style={[styles.name, { color: colors.textDim }]} numberOfLines={2}>{d.name}</Text>
      <Text style={styles.sub}>{atTier(tier)}</Text>
      <Text style={styles.sub} numberOfLines={2}>{how}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: {
    borderBottomLeftRadius: 0, borderBottomRightRadius: 0, borderBottomWidth: 0, paddingTop: 14, gap: 10,
  },
  head: { flexDirection: 'row', alignItems: 'center', gap: 10, paddingHorizontal: 16 },
  title: { color: colors.text, fontFamily: font.heavy, fontSize: 24 },
  spacer: { flex: 1 },
  queue: {
    height: 40, borderRadius: 20, paddingLeft: 6, paddingRight: 12, flexDirection: 'row', alignItems: 'center', gap: 6,
    backgroundColor: 'rgba(246, 238, 223, 0.08)', borderWidth: 1, borderColor: 'rgba(242, 199, 122, 0.22)',
  },
  queueText: { color: colors.jade, fontFamily: font.bold, fontSize: 14 },
  hint: { flexDirection: 'row', alignItems: 'center', gap: 8, paddingHorizontal: 16 },
  disc: {
    width: 28, height: 28, borderRadius: 14, alignItems: 'center', justifyContent: 'center',
    backgroundColor: colors.goldBright, borderWidth: 1.5, borderColor: '#FFF3D6',
  },
  note: { color: colors.textDim, fontFamily: font.semi, fontSize: 14, lineHeight: 19, paddingHorizontal: 16 },
  hintText: { flex: 1, color: colors.textDim, fontFamily: font.semi, fontSize: 14, lineHeight: 19 },
  tiles: { gap: 10, paddingHorizontal: 16, paddingBottom: 2 },
  tile: {
    width: 128, minHeight: 190, borderRadius: 20, padding: 8, alignItems: 'center', gap: 2,
    backgroundColor: colors.glassLight, borderWidth: 1, borderColor: 'rgba(242, 199, 122, 0.4)',
  },
  tileGold: { borderWidth: 1.5, borderColor: colors.goldBright, backgroundColor: 'rgba(242, 196, 107, 0.15)' },
  tileUpgrade: { borderStyle: 'dashed', borderColor: colors.goldBright },
  tileOff: { backgroundColor: 'rgba(246, 238, 223, 0.05)' },
  tileLocked: { borderStyle: 'dashed', backgroundColor: 'rgba(246, 238, 223, 0.04)' },
  silhouette: { tintColor: '#000', opacity: 0.55 },
  pressed: { backgroundColor: colors.glassLighter },
  name: { color: colors.text, fontFamily: font.heavy, fontSize: 15, lineHeight: 19, textAlign: 'center', minHeight: 38, textAlignVertical: 'center' },
  sub: { color: colors.textDim, fontFamily: font.regular, fontSize: 12, textAlign: 'center' },
  cost: { flexDirection: 'row', flexWrap: 'wrap', justifyContent: 'center', alignItems: 'center', columnGap: 6, marginTop: 2 },
  mat: { flexDirection: 'row', alignItems: 'center', gap: 1 },
  matText: { color: colors.text, fontFamily: font.bold, fontSize: 14 },
  time: { color: colors.textDim, fontFamily: font.semi, fontSize: 13 },
  gain: {
    flexDirection: 'row', alignItems: 'center', gap: 1, height: 28, paddingLeft: 9, paddingRight: 6, borderRadius: 14,
    marginTop: 'auto', backgroundColor: 'rgba(111, 227, 180, 0.13)',
  },
  gainText: { color: colors.jade, fontFamily: font.heavy, fontSize: 16 },
  perHour: { color: colors.jade, fontFamily: font.bold, fontSize: 12 },
});
