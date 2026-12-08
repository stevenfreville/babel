// Le récap de la cité (maquette B, choisie le 8 décembre) : il s'ouvre sous la pilule du haut quand on la touche.
// Pour chaque matière, le stock, ce qui la produit et le gain par heure ; puis les habitants et ce qui les loge.
// Une ligne courte sous chaque groupe dit comment ça marche. Un bâtiment abîmé met son icône en braise :
// il produit ou loge moitié moins, c'est ce qui fait baisser le chiffre.

import { StyleSheet, View } from 'react-native';
import {
  BUILDINGS, BuildingType, Kingdom, MATERIALS, Material, isDamaged, population, ratesPerHour, standingCount,
} from '@/rules';
import { Amount, IconButton, Panel, Stat, T } from './kit';
import { space } from './theme';
import { MAT_ICON, buildingIcon, matName } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
/** Ce qui produit chaque matière (scierie, briqueterie, carrière). */
const MAKERS = Object.fromEntries(
  MATERIALS.map((m) => [m, TYPES.filter((t) => BUILDINGS[t].makes?.material === m)]),
) as Record<Material, BuildingType[]>;
/** Ce qui loge des habitants, dans l'ordre des règles (maison, maison de brique, villa, palais). */
const HOMES = TYPES.filter((t) => BUILDINGS[t].pop > 0);

/** « +3/h », « +1,5/h » (un bâtiment abîmé produit moitié moins), « 0/h ». */
function perHour(n: number): string {
  const r = Math.round(n * 10) / 10;
  return r > 0 ? `+${String(r).replace('.', ',')}/h` : '0/h';
}

export function CityRecap({ kingdom, marble, onClose }: {
  kingdom: Kingdom;
  /** le marbre est dans la pilule du haut : il est aussi dans le récap */
  marble: boolean;
  onClose: () => void;
}) {
  const rates = ratesPerHour(kingdom);
  const count = standingCount(kingdom);
  const hurt = new Set(kingdom.buildings.filter(isDamaged).map((b) => b.type));
  const mats = MATERIALS.filter((m) => m !== 'marble' || marble);
  const pop = population(kingdom);
  const homes = HOMES.filter((t) => count[t] > 0);
  const name = (t: BuildingType) => `${count[t]} × ${BUILDINGS[t].name.toLowerCase()}`;

  return (
    <Panel>
      <View style={s.head}>
        <T v="heading" style={s.grow}>Ta cité</T>
        <IconButton glyph="close" label="Fermer le récap" onPress={onClose} />
      </View>
      {mats.map((m) => {
        const stock = Math.floor(kingdom.res[m]);
        const makers = MAKERS[m].filter((t) => count[t] > 0);
        const said = [`${stock} ${matName(m, stock)}`, ...makers.map(name), `${perHour(rates[m])} par heure`];
        return (
          <View key={m} style={s.row} accessible accessibilityLabel={said.join(', ')}>
            <View style={s.grow}><Stat icon={MAT_ICON[m]} value={stock} /></View>
            {makers.map((t) => <Amount key={t} icon={buildingIcon(t)} text={count[t]} tone={hurt.has(t) ? 'loss' : 'dim'} />)}
            <T v="value" tone={rates[m] > 0 ? 'gain' : 'dim'} numberOfLines={1} style={s.rate}>{perHour(rates[m])}</T>
          </View>
        );
      })}
      <T v="caption" tone="dim">Ça monte tout seul, même appli fermée.</T>
      <View
        style={[s.row, s.group]}
        accessible
        accessibilityLabel={[`${pop} habitants`, ...homes.map(name), ...(kingdom.floors > 0 ? [`${kingdom.floors} étages`] : [])].join(', ')}
      >
        <View style={s.grow}><Stat icon="population" value={pop} /></View>
        {homes.map((t) => <Amount key={t} icon={buildingIcon(t)} text={count[t]} tone={hurt.has(t) ? 'loss' : 'dim'} />)}
        {kingdom.floors > 0 && <Amount icon="etage" text={kingdom.floors} />}
      </View>
      <T v="caption" tone="dim">Chaque maison et chaque étage en loge.</T>
    </Panel>
  );
}

const s = StyleSheet.create({
  // Le disque de fermeture se range dans le coin, comme dans la maquette.
  head: { flexDirection: 'row', alignItems: 'center', marginTop: -space.sm, marginRight: -space.sm },
  grow: { flex: 1, minWidth: 0 },
  row: { flexDirection: 'row', alignItems: 'center', gap: space.md, minHeight: 34 },
  group: { marginTop: space.md },
  rate: { minWidth: 56, textAlign: 'right' },
});
