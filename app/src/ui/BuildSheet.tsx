// Bâtir, en tiroir bas (proposition B, choisie le 8 décembre) : la cité reste visible au-dessus, avec ses
// flèches dorées, et on touche un bâtiment pour l'améliorer. Dans le tiroir on fait défiler ce qu'on peut
// lancer : l'étage suivant de la tour en doré, les améliorations, les bâtiments débloqués, puis ceux du
// palier suivant en silhouette. Pas de voile sur la cité : elle reste touchable.

import { useEffect, useState } from 'react';
import { ScrollView, StyleSheet, View } from 'react-native';
import {
  BUILDINGS, BUILD_MENU, BuildingType, Cost, FLOOR_POP, Kingdom, MATERIALS, QUEUE_MAX, TIERS, isUnlocked, missing,
  nextFloor, queueFull, upgradable, upgradeSpec,
} from '@/rules';
import { Badge, Card, Icon, IconButton, IconName, Sheet, SheetHead, Stat, T, UpDisc } from './kit';
import { iconSize, space, useColors } from './theme';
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
      <Sheet onLayout={(e) => setTrayY(e.nativeEvent.layout.y)}>
        <SheetHead
          title="Bâtir"
          sub={queued > 0 ? `${queued} sur ${QUEUE_MAX} chantiers · ${minutes(left)}` : undefined}
          right={<IconButton glyph="close" label="Fermer Bâtir" onPress={onClose} />}
        />

        {full ? (
          <T v="caption" tone="dim">{QUEUE_MAX} chantiers au plus. Lance un focus pour les finir, puis reviens.</T>
        ) : ready.length > 0 ? (
          <View style={s.hint}>
            <UpDisc />
            <T v="caption" tone="dim" style={s.hintText}>Touche un bâtiment à flèche dorée pour l’améliorer.</T>
          </View>
        ) : null}

        <ScrollView horizontal showsHorizontalScrollIndicator={false} style={s.scroll} contentContainerStyle={s.tiles}>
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
      </Sheet>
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
    <Card
      selected={gold}
      dashed={upgrade}
      off={off}
      onPress={onPress}
      style={s.tile}
      accessibilityLabel={`${name}${sub ? `, ${sub.toLowerCase()}` : ''}, ${minutes(focusMin)}`}
    >
      <Icon name={icon} size={iconSize.card} />
      <View style={s.words}>
        <T v="heading" numberOfLines={2}>{name}</T>
        {sub && <T v="caption" tone="dim" numberOfLines={1}>{sub}</T>}
      </View>
      <View style={s.stats}>
        {MATERIALS.filter((m) => (cost[m] ?? 0) > 0).map((m) => (
          <Stat key={m} icon={MAT_ICON[m]} value={cost[m]!} iconSize={iconSize.badge} tone={lack[m] != null ? 'loss' : undefined} />
        ))}
        <Stat icon="temps" value={minutes(focusMin)} iconSize={iconSize.badge} />
      </View>
      <View style={s.gain}>
        <Badge tone="gain" icon={gain.icon} text={`+${gain.n}${gain.perHour ? '/h' : ''}`} />
      </View>
    </Card>
  );
}

function Locked({ type, tier }: { type: BuildingType; tier: number }) {
  const c = useColors();
  const d = BUILDINGS[type];
  const how = d.upgradeOf ? `en améliorant une ${BUILDINGS[d.upgradeOf].name.toLowerCase()}` : `${TIERS[tier]!.pop} habitants`;
  return (
    <Card dashed style={[s.tile, s.locked]} accessibilityLabel={`${d.name}, se débloque ${atTier(tier).toLowerCase()}, ${how}`}>
      <Icon name={buildingIcon(type)} size={iconSize.card} color={c.textDim} />
      <View style={s.words}>
        <T v="heading" tone="dim" numberOfLines={2}>{d.name}</T>
        <T v="caption" tone="dim">{atTier(tier)}</T>
        <T v="caption" tone="dim" numberOfLines={2}>{how}</T>
      </View>
    </Card>
  );
}

const s = StyleSheet.create({
  hint: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  hintText: { flex: 1 },
  // Les tuiles défilent de bord à bord : on reprend la marge du panneau.
  scroll: { marginHorizontal: -space.xl },
  tiles: { gap: space.sm + 2, paddingHorizontal: space.xl, paddingBottom: 2 },
  tile: { width: 128, minHeight: 176, gap: space.sm },
  locked: { opacity: 0.8 },
  words: { gap: 2 },
  stats: { flexDirection: 'row', flexWrap: 'wrap', columnGap: space.md, rowGap: space.xs },
  gain: { marginTop: 'auto' },
});
