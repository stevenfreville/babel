// Le bilan de la fête d'un palier, au même format que la carte des calamités : le nouveau nom de la cité,
// ce que le palier débloque, le prochain palier, et deux boutons. Le bouton crème mène tout droit au
// premier bâtiment débloqué ; « Voir ma cité » ferme.

import { StyleSheet, View } from 'react-native';
import { BUILDINGS, BuildingType, Kingdom, TIERS, population, tierUnlocks } from '@/rules';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { Amount, Badge, Card, Icon, IconName, PrimaryButton, Progress, SecondaryButton, Sheet, SheetHead, T, Tip } from './kit';
import { iconSize, space } from './theme';
import { MAT_ICON, buildingIcon, buildingName, perHour, tierLabel } from './words';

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

  const { types, ring } = tierUnlocks(tier);
  const next = TIERS[tier + 1];
  // Le tout premier palier : une bulle dit que les paliers suivent les habitants.
  const firstTier = useFirstTime('palier', next != null);
  const pop = population(kingdom);
  const toNext = next ? (pop - TIERS[tier]!.pop) / (next.pop - TIERS[tier]!.pop) : 1;
  // Le bouton crème : un bâtiment qu'on construit d'abord, sinon une amélioration (elle part de Bâtir).
  const first = types.find((t) => !BUILDINGS[t].upgradeOf) ?? types[0] ?? null;
  const from = first ? BUILDINGS[first].upgradeOf : undefined;
  const action = !first ? t('action.build') : from ? t('tier.upgradeA', from) : t('tier.buildA', first);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          label={t('tier.new')}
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
        {done ? <T v="caption" tone="dim" center>{done}</T> : null}

        <View style={s.list}>
          {types.map((type) => {
            const d = BUILDINGS[type];
            const base = d.upgradeOf ? BUILDINGS[d.upgradeOf] : null;
            const gain: { icon: IconName; text: string } = d.makes
              ? { icon: MAT_ICON[d.makes.material], text: perHour(d.makes.perHour) }
              : d.spared ? { icon: 'solidite', text: '∞' }
                : { icon: 'population', text: `+${d.pop - (base?.pop ?? 0)}` };
            return (
              <Card key={type} style={s.row}>
                <Icon name={buildingIcon(type)} size={iconSize.card} />
                <View style={s.rowText}>
                  <T v="heading" numberOfLines={1}>{buildingName(type)}</T>
                  <T v="caption" tone="dim" numberOfLines={1}>
                    {base ? t('build.byUpgrading', d.upgradeOf!) : t('tier.newBuilding')}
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
                <T v="heading" numberOfLines={1}>{t('tier.moreRoom')}</T>
                <T v="caption" tone="dim" numberOfLines={1}>{t('tier.aroundTower')}</T>
              </View>
              <Badge icon="zone" text={`+${ring}`} accessibilityLabel={t('tier.moreTilesSaid', ring)} />
            </Card>
          )}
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
