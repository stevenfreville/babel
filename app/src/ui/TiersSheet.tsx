// Le chemin des paliers (concept C, choisi le 8 décembre) : ouvert depuis la ligne du palier de l'accueil.
// Les quatre paliers empilés du bas vers le haut, comme la tour : ceux qu'on a franchis, celui où l'on est,
// ce qui vient. Seul le prochain palier, le but, montre ses déblocages en badges ; les autres tiennent en
// deux lignes, pour laisser voir la cité. Entre le palier atteint et le suivant, le trait se remplit.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { BUILDINGS, Kingdom, TIERS, population, tierUnlocks } from '@/rules';
import { Amount, Badge, BadgeRow, Card, IconButton, PrimaryButton, Progress, Sheet, SheetHead, StepDisc, T } from './kit';
import { space } from './theme';
import { buildingIcon } from './words';

/** L'écart entre deux paliers : le trait du chemin le traverse. */
const GAP = space.md + 2;

export function TiersSheet({ kingdom, onBuild, onClose, onHeight }: {
  kingdom: Kingdom;
  onBuild: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const pop = population(kingdom);
  const here = kingdom.tier;
  const next = TIERS[here + 1];
  // Le palier reste acquis même si des maisons tombent : la jauge part du seuil du palier atteint.
  const toNext = next ? (pop - TIERS[here]!.pop) / (next.pop - TIERS[here]!.pop) : 1;
  const order = TIERS.map((_, t) => t).reverse();

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead
          title="Tes paliers"
          sub={(
            <View accessible accessibilityLabel={next ? `${pop} habitants, prochain palier à ${next.pop}` : `${pop} habitants, tous les paliers sont atteints`}>
              <Amount icon="population" text={next ? `${pop}/${next.pop}` : pop} />
            </View>
          )}
          right={<IconButton glyph="close" label="Fermer les paliers" onPress={onClose} />}
        />
        <View style={s.path}>
          {order.map((t) => {
            const tier = TIERS[t]!;
            const { types, ring } = tierUnlocks(t);
            const state = t < here ? 'done' : t === here ? 'here' : 'next';
            // Le trait qui descend vers le palier d'en dessous : plein si ce palier est atteint.
            const line = t === 0 ? null : t <= here ? 1 : t === here + 1 ? toNext : 0;
            const names = types.map((type) => BUILDINGS[type].name);
            const gains = [...names, ...(ring > 0 ? [`+${ring} cases`] : [])];
            const threshold = t === 0 ? 'Le départ' : `${tier.pop} habitants`;
            return (
              <View key={tier.name} style={s.row} accessible accessibilityLabel={`${tier.name}, ${threshold}, ${gains.join(', ')}`}>
                <View style={s.rail}>
                  <StepDisc state={state} />
                  {line !== null && <Progress vertical value={line} style={s.line} />}
                </View>
                {state === 'here' ? (
                  <Card selected style={s.body}>
                    <Head name={tier.name} pop={t === 0 ? null : tier.pop} note="tu y es" />
                    <T v="caption" tone="dim">{gains.join(' · ')}</T>
                  </Card>
                ) : t === here + 1 ? (
                  // Le prochain palier, le but : ce qu'il débloque en badges, et combien d'habitants il manque.
                  <View style={[s.body, s.text]}>
                    <Head name={tier.name} pop={tier.pop} />
                    <View style={s.badges}>
                      <BadgeRow>
                        {types.map((type) => <Badge key={type} icon={buildingIcon(type)} text={BUILDINGS[type].name} />)}
                        {ring > 0 && <Badge icon="zone" text={`+${ring}`} accessibilityLabel={`${ring} cases de plus`} />}
                      </BadgeRow>
                    </View>
                  </View>
                ) : (
                  <View style={[s.body, s.text, state === 'next' && s.ahead]}>
                    <Head name={tier.name} pop={t === 0 ? null : tier.pop} />
                    <T v="caption" tone="dim">{gains.join(' · ')}</T>
                  </View>
                )}
              </View>
            );
          })}
        </View>
        <PrimaryButton label="Bâtir" onPress={onBuild} />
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
