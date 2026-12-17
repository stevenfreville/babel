// Le bilan de la fête d'un palier, au même format que la carte des calamités : le nouveau nom de la cité,
// ce que le palier débloque, le prochain palier, et deux boutons. Le bouton crème mène tout droit au
// premier bâtiment débloqué ; « Voir ma cité » ferme.

import { StyleSheet, View } from 'react-native';
import { BuildingType, Kingdom, TIERS, population, tierUnlocks } from '@/rules';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { Amount, Badge, Card, Icon, PrimaryButton, Progress, SecondaryButton, Sheet, SheetHead, T, Tip } from './kit';
import { iconSize, space } from './theme';
import { buildGain, buildingIcon, buildingName, tierLabel } from './words';

export function TierCard({ kingdom, tier, onBuild, onClose, onHeight }: {
  kingdom: Kingdom;
  /** le palier atteint */
  tier: number;
  /** le bâtiment à bâtir ou à améliorer tout de suite, ou rien : ouvrir Bâtir */
  onBuild: (type: BuildingType | null) => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const { types } = tierUnlocks(tier);
  const next = TIERS[tier + 1];
  // Le tout premier palier : une bulle dit que les paliers suivent les habitants.
  const firstTier = useFirstTime('palier', next != null);
  const pop = population(kingdom);
  const toNext = next ? (pop - TIERS[tier]!.pop) / (next.pop - TIERS[tier]!.pop) : 1;
  // Le bouton crème : le nouveau bâtiment.
  const first = types[0] ?? null;
  const action = first ? t('tier.buildA', first) : t('action.build');

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          label={t('tier.new')}
          icon="palier"
          ring="primary"
          title={t('tier.cardTitle', tier)}
          sub={(
            <View style={s.step}>
              {tier > 0 && <T v="body" tone="dim">{tierLabel(tier - 1)}</T>}
              {tier > 0 && <Icon name="fleche" size={iconSize.badge} />}
              <T v="body">{tierLabel(tier)}</T>
              <Amount icon="population" text={TIERS[tier]!.pop} />
            </View>
          )}
        />

        <View style={s.list}>
          {types.map((type) => {
            const gain = buildGain(type);
            return (
              <Card key={type} style={s.row}>
                <Icon name={buildingIcon(type)} size={iconSize.card} />
                <View style={s.rowText}>
                  <T v="heading" numberOfLines={1}>{buildingName(type)}</T>
                  <T v="caption" tone="dim" numberOfLines={1}>{t('tier.newBuilding')}</T>
                </View>
                <Badge tone="gain" icon={gain.icon} text={gain.text} />
              </Card>
            );
          })}
        </View>

        {firstTier && <Tip icon="population" text={t('tier.tip')} />}
        {next && (
          <View style={s.next}>
            <View style={[s.nextLine, s.centered]}>
              <T v="caption" tone="dim">{t('tier.next', tierLabel(tier + 1))}</T>
              <Amount icon="population" text={next.pop} />
            </View>
            <Progress value={toNext} />
          </View>
        )}

        <PrimaryButton label={action} onPress={() => onBuild(first)} />
        <SecondaryButton label={t('action.seeCity')} onPress={onClose} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  step: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  list: { gap: space.sm },
  row: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  rowText: { flex: 1, gap: 2 },
  next: { gap: space.sm },
  nextLine: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  centered: { justifyContent: 'center' },
});
