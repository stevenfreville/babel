// Le chemin des paliers (concept C, choisi le 8 décembre) : ouvert depuis la ligne du palier de l'accueil.
// Les quatre paliers empilés du bas vers le haut, comme la tour : ceux qu'on a franchis, celui où l'on est,
// ce qui vient. Seul le prochain palier, le but, montre ses déblocages en badges ; les autres tiennent en
// deux lignes, pour laisser voir la cité. Entre le palier atteint et le suivant, le trait se remplit.

import { StyleSheet, View } from 'react-native';
import { Kingdom, TIERS, population, tierUnlocks } from '@/rules';
import { t } from '@/i18n';
import { Amount, Badge, BadgeRow, Card, PrimaryButton, Progress, Sheet, SheetHead, StepDisc, T } from './kit';
import { space } from './theme';
import { buildingIcon, buildingName, tierLabel } from './words';

/** L'écart entre deux paliers : le trait du chemin le traverse. */
const GAP = space.md + 2;

export function TiersSheet({ kingdom, onBuild, onClose, onHeight }: {
  kingdom: Kingdom;
  onBuild: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const pop = population(kingdom);
  const here = kingdom.tier;
  const next = TIERS[here + 1];
  // Le palier reste acquis même si des maisons tombent : la jauge part du seuil du palier atteint.
  const toNext = next ? (pop - TIERS[here]!.pop) / (next.pop - TIERS[here]!.pop) : 1;
  const order = TIERS.map((_, t) => t).reverse();

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          label={t('tiers.title')}
          onClose={onClose}
          closeLabel={t('tiers.close')}
          sub={(
            <View accessible accessibilityLabel={t('tiers.popSaid', pop, next?.pop)}>
              <Amount icon="population" text={next ? `${pop}/${next.pop}` : pop} />
            </View>
          )}
        />
        <View style={s.path}>
          {order.map((n) => {
            const tier = TIERS[n]!;
            const { types, ring } = tierUnlocks(n);
            const state = n < here ? 'done' : n === here ? 'here' : 'next';
            // Le trait qui descend vers le palier d'en dessous : plein si ce palier est atteint.
            const line = n === 0 ? null : n <= here ? 1 : n === here + 1 ? toNext : 0;
            const names = types.map((type) => buildingName(type));
            const gains = [...names, ...(ring > 0 ? [t('tiers.tiles', ring)] : [])];
            const threshold = n === 0 ? t('tiers.start') : t('gain.residentsNow', tier.pop);
            const name = tierLabel(n);
            return (
              <View key={tier.name} style={s.row} accessible accessibilityLabel={`${name}, ${threshold}, ${gains.join(', ')}`}>
                <View style={s.rail}>
                  <StepDisc state={state} />
                  {line !== null && <Progress vertical value={line} style={s.line} />}
                </View>
                {state === 'here' ? (
                  <Card selected style={s.body}>
                    <Head name={name} pop={n === 0 ? null : tier.pop} note={t('tiers.here')} />
                    <T v="caption" tone="dim">{gains.join(' · ')}</T>
                  </Card>
                ) : n === here + 1 ? (
                  // Le prochain palier, le but : ce qu'il débloque en badges, et combien d'habitants il manque.
                  <View style={[s.body, s.text]}>
                    <Head name={name} pop={tier.pop} />
                    <View style={s.badges}>
                      <BadgeRow>
                        {types.map((type) => <Badge key={type} icon={buildingIcon(type)} text={buildingName(type)} />)}
                        {ring > 0 && <Badge icon="zone" text={`+${ring}`} accessibilityLabel={t('tier.moreTilesSaid', ring)} />}
                      </BadgeRow>
                    </View>
                  </View>
                ) : (
                  <View style={[s.body, s.text, state === 'next' && s.ahead]}>
                    <Head name={name} pop={n === 0 ? null : tier.pop} />
                    <T v="caption" tone="dim">{gains.join(' · ')}</T>
                  </View>
                )}
              </View>
            );
          })}
        </View>
        <PrimaryButton label={t('action.build')} onPress={onBuild} />
      </Sheet>
    </View>
  );
}

/** Le nom du palier, puis son seuil en icône (« [population] 100 ») et, s'il y a lieu, une note (« tu y es »). */
function Head({ name, pop, note }: { name: string; pop: number | null; note?: string }) {
  return (
    <View style={s.head}>
      <T v="heading">{name}</T>
      {pop != null && <Amount icon="population" text={pop} />}
      {note && <T v="caption" tone="dim">{note}</T>}
    </View>
  );
}

const s = StyleSheet.create({
  head: { flexDirection: 'row', alignItems: 'center', flexWrap: 'wrap', gap: space.md },
  path: { gap: GAP, marginBottom: space.xs },
  row: { flexDirection: 'row', gap: space.md },
  rail: { width: 44, alignItems: 'center' },
  line: { flex: 1, marginTop: space.xs, marginBottom: -GAP },
  body: { flex: 1 },
  badges: { marginTop: space.sm },
  text: { paddingTop: space.xs },
  ahead: { opacity: 0.75 },
});
