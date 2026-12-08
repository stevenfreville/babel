// Le bilan de la fête d'un palier, au même format que la carte des calamités : le nouveau nom de la cité,
// ce que le palier débloque, le prochain palier, et deux boutons. Le bouton crème mène tout droit au
// premier bâtiment débloqué ; « Voir ma cité » ferme.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { BUILDINGS, BuildingType, Kingdom, TIERS, population, tierUnlocks } from '@/rules';
import { useFirstTime } from '@/kingdom/settings';
import { Amount, Badge, Card, Icon, IconName, PrimaryButton, Progress, SecondaryButton, SectionLabel, Sheet, T, Tip } from './kit';
import { iconSize, space } from './theme';
import { MAT_ICON, aName, buildingIcon, tierName } from './words';

export function TierCard({ kingdom, tier, done, onBuild, onClose, onHeight }: {
  kingdom: Kingdom;
  /** le palier atteint */
  tier: number;
  /** ce que le focus a fini en même temps (« La maison est debout. »), s'il y a lieu */
  done?: string | null;
  /** le bâtiment à bâtir ou à améliorer tout de suite, ou rien : ouvrir Bâtir */
  onBuild: (type: BuildingType | null) => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const { types, ring } = tierUnlocks(tier);
  const next = TIERS[tier + 1];
  // Le tout premier palier : une bulle dit que les paliers suivent les habitants.
  const firstTier = useFirstTime('palier', next != null);
  const pop = population(kingdom);
  const toNext = next ? (pop - TIERS[tier]!.pop) / (next.pop - TIERS[tier]!.pop) : 1;
  // Le bouton crème : un bâtiment qu'on construit d'abord, sinon une amélioration (elle part de Bâtir).
  const first = types.find((t) => !BUILDINGS[t].upgradeOf) ?? types[0] ?? null;
  const from = first ? BUILDINGS[first].upgradeOf : undefined;
  const action = !first ? 'Bâtir' : from ? `Améliorer ${aName(from)}` : `Bâtir ${aName(first)}`;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <View style={s.head}>
          <SectionLabel>Nouveau palier</SectionLabel>
          <T v="title">Ta cité devient {tierName(tier, 'un')}</T>
          <View style={s.step}>
            {tier > 0 && <T v="body" tone="dim">{TIERS[tier - 1]!.name}</T>}
            {tier > 0 && <Icon name="fleche" size={iconSize.badge} />}
            <T v="body">{TIERS[tier]!.name}</T>
            <Amount icon="population" text={TIERS[tier]!.pop} />
          </View>
          {done ? <T v="caption" tone="dim">{done}</T> : null}
        </View>

        <View style={s.list}>
          {types.map((type) => {
            const d = BUILDINGS[type];
            const base = d.upgradeOf ? BUILDINGS[d.upgradeOf] : null;
            const gain: { icon: IconName; text: string } = d.makes
              ? { icon: MAT_ICON[d.makes.material], text: `+${d.makes.perHour}/h` }
              : { icon: 'population', text: `+${d.pop - (base?.pop ?? 0)}` };
            return (
              <Card key={type} style={s.row}>
                <Icon name={buildingIcon(type)} size={iconSize.card} />
                <View style={s.rowText}>
                  <T v="heading" numberOfLines={1}>{d.name}</T>
                  <T v="caption" tone="dim" numberOfLines={1}>
                    {base ? `en améliorant ${aName(d.upgradeOf!)}` : 'nouveau bâtiment'}
                  </T>
                </View>
                <Badge tone="gain" icon={gain.icon} text={gain.text} />
              </Card>
            );
          })}
          {ring > 0 && (
            <Card style={s.row}>
              <Icon name="zone" size={iconSize.card} />
              <View style={s.rowText}>
                <T v="heading" numberOfLines={1}>Plus de place</T>
                <T v="caption" tone="dim" numberOfLines={1}>tout autour de la tour</T>
              </View>
              <Badge icon="zone" text={`+${ring}`} accessibilityLabel={`${ring} cases de plus`} />
            </Card>
          )}
        </View>

        {firstTier && <Tip icon="population" text="Les paliers suivent tes habitants : loge-en plus pour atteindre le suivant." />}
        {next && (
          <View style={s.next}>
            <View style={s.nextLine}>
              <T v="caption" tone="dim">Prochain palier : {next.name}</T>
              <Amount icon="population" text={next.pop} />
            </View>
            <Progress value={toNext} />
          </View>
        )}

        <PrimaryButton label={action} onPress={() => onBuild(first)} />
        <SecondaryButton label="Voir ma cité" onPress={onClose} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  head: { gap: space.xs },
  step: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  list: { gap: space.sm },
  row: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  rowText: { flex: 1, gap: 2 },
  next: { gap: space.sm },
  nextLine: { flexDirection: 'row', alignItems: 'center', gap: space.md },
});
