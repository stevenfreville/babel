// Bâtir, en tiroir bas (proposition B, choisie le 8 décembre) : la cité reste visible au-dessus, avec ses
// flèches dorées, et on touche un bâtiment pour l'améliorer. Dans le tiroir on fait défiler ce qu'on peut
// lancer : l'étage suivant de la tour en doré, les améliorations, les bâtiments débloqués, puis ceux du
// palier suivant en silhouette. Pas de voile sur la cité : elle reste touchable.
// Les tuiles disent tout en icônes et en nombres : le prix, la durée au sablier (« 20 »), et le gain en jade
// (« [population] +5 », « [bois] +3/h »). Pas de mot à la place d'une icône (Steven, 8 décembre).
// Quand des chantiers attendent, le bouton crème du bas les reprend (il n'y a plus de pilule « Reprendre »
// sur l'accueil, choix de Steven le 8 décembre).

import { useEffect, useState } from 'react';
import { ScrollView, StyleSheet, View } from 'react-native';
import {
  BUILDINGS, BUILD_MENU, BuildingType, Cost, Kingdom, TIERS, isUnlocked, missing,
  nextFloor, queueFull, upgradable, upgradeSpec,
} from '@/rules';
import { Amount, Card, CostLine, GainLine, Icon, IconButton, IconName, PrimaryButton, Sheet, SheetHead, T, UpDisc } from './kit';
import { iconSize, space, useColors } from './theme';
import { Gain, aName, atTier, buildGain, buildingIcon, focusNum, headSite, minutes, ownName, plural } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
const capital = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

export function BuildSheet({ kingdom, onPick, onUpgrade, onResume, onClose, onHeight }: {
  kingdom: Kingdom;
  onPick: (type: BuildingType | 'floor') => void;
  /** ouvre la fiche d'amélioration de ce bâtiment (la caméra va vers lui) */
  onUpgrade: (id: number) => void;
  /** ouvre la fiche qui lance le focus sur les chantiers en file */
  onResume: () => void;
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
  // Le chantier en tête de file : entamé, on le reprend ; sinon on lance la file.
  const head = headSite(kingdom);
  const started = head != null && head.left < head.total - 1e-6;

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
          sub={queued > 0 ? (
            <View style={s.queue} accessible accessibilityLabel={`${queued} ${plural(queued, 'chantier', 'chantiers')} en file, ${minutes(left)} de focus`}>
              <Amount icon="chantier" text={queued} />
              <Amount icon="temps" text={focusNum(left)} />
            </View>
          ) : undefined}
          right={<IconButton glyph="close" label="Fermer Bâtir" onPress={onClose} />}
        />

        {full ? (
          <T v="caption" tone="dim">File pleine : lance un focus pour la vider.</T>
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
            gain={buildGain('floor')}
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
              sub={`${target ? 'sur' : 'il faut'} ${aName(from)}`}
              cost={spec.cost}
              focusMin={spec.focusMin}
              gain={buildGain(to, from)}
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
                gain={buildGain(type)}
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

        {head && (
          <PrimaryButton
            label={started ? 'Reprendre' : 'Lancer le focus'}
            sub={started ? capital(ownName(head.type, head.floor)) : undefined}
            onPress={onResume}
          />
        )}
      </Sheet>
    </View>
  );
}

function Tile({ icon, name, sub, cost, focusMin, gain, kingdom, full, gold, upgrade, blocked, onPress }: {
  icon: IconName; name: string; sub?: string; cost: Cost; focusMin: number; gain: Gain;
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
      accessibilityLabel={`${name}${sub ? `, ${sub}` : ''}, ${minutes(focusMin)} de focus, ${gain.said}`}
    >
      <Icon name={icon} size={iconSize.card} style={s.icon} />
      <T v="heading" numberOfLines={2}>{name}</T>
      {sub && <T v="caption" tone="dim" numberOfLines={2}>{sub}</T>}
      <CostLine cost={cost} lack={lack} focusMin={focusMin} tone="text" />
      <View style={s.gain}><GainLine gain={gain} /></View>
    </Card>
  );
}

function Locked({ type, tier }: { type: BuildingType; tier: number }) {
  const c = useColors();
  const d = BUILDINGS[type];
  const pop = TIERS[tier]!.pop;
  const how = d.upgradeOf ? `en améliorant ${aName(d.upgradeOf)}` : `à ${pop} habitants`;
  return (
    <Card dashed style={[s.tile, s.locked]} accessibilityLabel={`${d.name}, se débloque ${atTier(tier).toLowerCase()}, ${how}`}>
      <Icon name={buildingIcon(type)} size={iconSize.card} color={c.textDim} style={s.icon} />
      <T v="heading" tone="dim" numberOfLines={2}>{d.name}</T>
      <T v="caption" tone="dim">{atTier(tier)}</T>
      {d.upgradeOf
        ? <T v="caption" tone="dim" numberOfLines={1}>sur {aName(d.upgradeOf)}</T>
        : <Amount icon="population" text={pop} />}
    </Card>
  );
}

const s = StyleSheet.create({
  queue: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  hint: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  hintText: { flex: 1 },
  // Les tuiles défilent de bord à bord : on reprend la marge du panneau.
  scroll: { marginHorizontal: -space.xl },
  tiles: { gap: space.sm + 2, paddingHorizontal: space.xl, paddingBottom: 2 },
  // La maquette : 112 × 140 sur un écran de 390, quatre lignes sous l'icône.
  tile: { width: 122, minHeight: 146, gap: 3 },
  icon: { marginBottom: space.xs },
  locked: { opacity: 0.7 },
  // Le gain suit le prix, sans trou quand une tuile voisine est plus haute.
  gain: { paddingTop: 2 },
});
