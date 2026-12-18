// Le récap de la cité (maquette B, choisie le 8 décembre) : il s'ouvre sous la pilule du haut quand on la touche.
// Pour chaque matière, le stock sur ce que les ateliers peuvent garder (« 86 / 200 », en or quand c'est plein), ce
// qui la produit et le gain par heure ; puis les habitants et ce qui les loge.
// Une matière pleine ne gagne plus rien : « plein » prend la place du gain, et la ligne du dessous dit quoi faire.
// Une ligne courte sous chaque groupe dit comment ça marche. Un bâtiment abîmé met son icône en braise :
// il produit ou loge moitié moins, c'est ce qui fait baisser le chiffre.

import { StyleSheet, View } from 'react-native';
import {
  BUILDINGS, BuildingType, Kingdom, MATERIALS, Material, isDamaged, population, ratesPerHour, standingCount, storeCap,
} from '@/rules';
import { t } from '@/i18n';
import { Amount, IconButton, Panel, Stat, T } from './kit';
import { space } from './theme';
import { MAT_ICON, amount, buildingIcon, buildingName, matName, perHour } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
/** Ce qui produit chaque matière (scierie, briqueterie, carrière). */
const MAKERS = Object.fromEntries(
  MATERIALS.map((m) => [m, TYPES.filter((t) => BUILDINGS[t].makes?.material === m)]),
) as Record<Material, BuildingType[]>;
/** Ce qui loge des habitants, dans l'ordre des règles (maison, maison de brique, villa, palais). */
const HOMES = TYPES.filter((t) => BUILDINGS[t].pop > 0);

export function CityRecap({ kingdom, marble, onClose }: {
  kingdom: Kingdom;
  /** le marbre est dans la pilule du haut : il est aussi dans le récap */
  marble: boolean;
  onClose: () => void;
}) {
  const rates = ratesPerHour(kingdom);
  const cap = storeCap(kingdom);
  const count = standingCount(kingdom);
  const hurt = new Set(kingdom.buildings.filter(isDamaged).map((b) => b.type));
  const mats = MATERIALS.filter((m) => m !== 'marble' || marble);
  const pop = population(kingdom);
  const homes = HOMES.filter((t) => count[t] > 0);
  const isFull = (m: Material) => cap[m] > 0 && kingdom.res[m] >= cap[m];
  const name = (type: BuildingType) => `${count[type]} × ${buildingName(type).toLowerCase()}`;

  return (
    <Panel>
      <View style={s.head}>
        <T v="heading" style={s.grow}>{t('recap.title')}</T>
        <IconButton glyph="close" label={t('recap.close')} onPress={onClose} />
      </View>
      {mats.map((m) => {
        const stock = Math.floor(kingdom.res[m]);
        const makers = MAKERS[m].filter((t) => count[t] > 0);
        const stockSaid = cap[m] > 0 ? t('recap.stockSaid', stock, cap[m], m) : `${stock} ${matName(m, stock)}`;
        const said = [stockSaid, ...makers.map(name), isFull(m) ? t('recap.full') : t('recap.rateSaid', Math.round(rates[m] * 10) / 10)];
        return (
          <View key={m} style={s.row} accessible accessibilityLabel={said.join(', ')}>
            <View style={[s.grow, s.stock]}>
              <Stat icon={MAT_ICON[m]} value={stock} short tone={isFull(m) ? 'accent' : undefined} />
              {cap[m] > 0 && <T v="caption" tone="dim" numberOfLines={1}>{`/ ${amount(cap[m])}`}</T>}
            </View>
            {makers.map((t) => <Amount key={t} icon={buildingIcon(t)} text={count[t]} tone={hurt.has(t) ? 'loss' : 'dim'} />)}
            <T v="value" tone={isFull(m) ? 'accent' : rates[m] > 0 ? 'gain' : 'dim'} numberOfLines={1} style={s.rate}>
              {isFull(m) ? t('recap.full') : perHour(rates[m])}
            </T>
          </View>
        );
      })}
      <T v="caption" tone="dim">{t(mats.some(isFull) ? 'recap.fullNote' : 'recap.matsNote')}</T>
      <View
        style={[s.row, s.group]}
        accessible
        accessibilityLabel={[t('gain.residentsNow', pop), ...homes.map(name), ...(kingdom.floors > 0 ? [t('recap.floorsSaid', kingdom.floors)] : [])].join(', ')}
      >
        <View style={s.grow}><Stat icon="population" value={pop} /></View>
        {homes.map((t) => <Amount key={t} icon={buildingIcon(t)} text={count[t]} tone={hurt.has(t) ? 'loss' : 'dim'} />)}
        {kingdom.floors > 0 && <Amount icon="etage" text={kingdom.floors} />}
      </View>
      <T v="caption" tone="dim">{t('recap.homesNote')}</T>
    </Panel>
  );
}

const s = StyleSheet.create({
  // Le disque de fermeture se range dans le coin, comme dans la maquette.
  head: { flexDirection: 'row', alignItems: 'center', marginTop: -space.sm, marginRight: -space.sm },
  grow: { flex: 1, minWidth: 0 },
  stock: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  row: { flexDirection: 'row', alignItems: 'center', gap: space.md, minHeight: 34 },
  group: { marginTop: space.md },
  rate: { minWidth: 56, textAlign: 'right' },
});
