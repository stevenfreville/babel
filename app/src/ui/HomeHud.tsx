// L'accueil par-dessus la cité (maquette « Ligne et cadran », art/ui/ui-raffinee, choisie le 8 décembre) : rien
// n'est posé dans du verre. En haut, le cadran de la Menace (0 à 100) et la ligne des matières (bois, briques,
// marbre), les réglages à droite ; dessous, le fil d'or du palier (« BOURG », les habitants), qui ouvre le chemin
// des paliers. En bas, l'anneau « Bâtir » au centre.
// Toucher le cadran ou la ligne ouvre juste dessous le récap de la cité (CityRecap) : ce qui produit, combien par
// heure, ce qui loge les habitants. Il prend la place du fil du palier, sans bouger le cadrage de la cité.
// Au retour dans l'appli, une bulle sous le palier dit ce qui a poussé : « Pendant ton absence +18 [bois] ».
// Quand une calamité est en vue (docs/calamites.md), la petite pilule de braise se pose sous le palier, à la place
// des bulles, qui descendent d'un cran ; on la touche pour ouvrir le panneau du présage.
// Sur l'anneau « Bâtir », le nombre de bâtiments à réparer ; on les répare depuis Bâtir.
// Bâtir est l'anneau qui voyage (kit/Travel.tsx) : touché, il va en tête du panneau, et il revient ici. Le disque des
// réglages fait pareil avec la flèche de son panneau. Ce qui apparaît et s'en va se fond.

import { useEffect, useState } from 'react';
import { BackHandler, StyleSheet, View } from 'react-native';
import Animated, { useAnimatedStyle, useSharedValue, withTiming } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import type { Band } from '@/city/godot';
import { Kingdom, MATERIALS, TIERS, menacePercent, population, repairsWork, storeCap } from '@/rules';
import type { AwayGain } from '@/kingdom/away';
import { useMenace } from '@/kingdom/menace';
import { Bubble, CalamityPill, Fade, Gauge, Icon, IconButton, Layer, MS, Pill, Press, Progress, RingButton, Scrim, Stat, Stay, T, useCountUp } from './kit';
import { HUD_BOTTOM, iconSize, size, space } from './theme';
import { useBand } from './useBand';
import { CityRecap } from './CityRecap';
import { t } from '@/i18n';
import { MAT_ICON, amount, matName, tierLabel } from './words';

/** Où se posent les bulles (fin du focus, absence) : un cran plus bas quand la pilule de la calamité est là. */
export function bubbleTop(insetTop: number, calamity: boolean): number {
  return insetTop + HUD_BOTTOM + (calamity ? size.tap + space.md : 0);
}

/** La petite pilule de la calamité : sa ligne, et les minutes avant la frappe dès le présage (null avant). */
export interface CalamityLine { text: string; strikeIn: number | null }

/**
 * `onBand` : la cité visible entre la ligne du palier et le bas, pour y centrer la tour.
 * `bare` : sans le bas (bouton Bâtir), quand un panneau est ouvert par-dessus.
 * `inSettings` : les réglages sont ouverts, leur disque est devenu la flèche du panneau.
 * `onRecenter` : la vue a été déplacée au doigt ; un anneau à gauche de Bâtir la ramène sur la tour.
 * `away` : ce que la cité a produit pendant l'absence, montré un moment au retour.
 * `popHeld` : des habitants gagnés mais pas encore annoncés (la dernière brique) ; à 0, le compteur monte jusqu'au bout.
 * `calamity` : une calamité en vue, la petite pilule de braise ; `onCalamity` ouvre le panneau du présage.
 * `onBlind` : l'accès à l'usage est coupé, plus rien n'est compté ; la même pilule le dit et mène aux autorisations.
 */
export function HomeHud({ kingdom, popHeld = 0, onBuild, onSettings, onTiers, onBand, bare, inSettings, onRecenter, away, calamity, onCalamity, onBlind }: {
  kingdom: Kingdom; popHeld?: number; onBuild: () => void; onSettings: () => void; onTiers: () => void;
  onBand?: (band: Band) => void; bare?: boolean; inSettings?: boolean; onRecenter?: () => void; away?: AwayGain | null;
  calamity?: CalamityLine | null; onCalamity?: () => void; onBlind?: () => void;
}) {
  const insets = useSafeAreaInsets();
  const band = useBand(onBand);
  const menace = useMenace();
  // La Menace, pas le temps : 100 à la limite, et elle n'en bouge plus jusqu'à minuit.
  const threat = onBlind ? null : menacePercent(menace.minutes, menace.limit);
  const pill = !!calamity || !!onBlind;
  const pop = useCountUp(Math.max(0, population(kingdom) - popHeld)) as number;
  const next = TIERS[kingdom.tier + 1];
  const marble = kingdom.tier >= 3 || kingdom.res.marble >= 1;
  const hurt = repairsWork(kingdom).count;
  const tier = TIERS[kingdom.tier]!;
  const tierName = tierLabel(kingdom.tier);
  // La jauge part du seuil du palier atteint : il reste acquis même si des maisons tombent.
  const toNext = next ? (pop - tier.pop) / (next.pop - tier.pop) : 1;
  const res = (n: number) => Math.floor(n);
  const [open, setOpen] = useState(false);
  // Un panneau par-dessus (Bâtir, paliers, réglages) cache le récap, et le referme quand on l'ouvre d'ici.
  const recap = open && !bare;
  // Retour d'Android : le récap se referme, l'appli reste.
  useEffect(() => {
    if (!recap) return;
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      setOpen(false);
      return true;
    });
    return () => sub.remove();
  }, [recap]);
  const leave = (go: () => void) => () => {
    setOpen(false);
    go();
  };

  const mats = MATERIALS.filter((m) => m !== 'marble' || marble);
  // Les ateliers stockent : le chiffre d'une matière passe à l'or quand ses ateliers sont pleins.
  const cap = storeCap(kingdom);
  const isFull = (m: (typeof mats)[number]) => cap[m] > 0 && kingdom.res[m] >= cap[m];
  const matSaid = (m: (typeof mats)[number]) =>
    `${res(kingdom.res[m])} ${matName(m, res(kingdom.res[m]))}${isFull(m) ? ` (${t('store.full')})` : ''}`;

  return (
    <Layer onLayout={band.onRoot}>
      {/* Un voile en haut et en bas, pour lire par-dessus la cité sans la cacher. */}
      <Scrim />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        <View style={s.row} pointerEvents="box-none">
          <Press
            onPress={() => setOpen(!recap)}
            accessibilityRole="button"
            accessibilityState={{ expanded: recap }}
            accessibilityLabel={t('hud.recapSaid', threat, mats.map(matSaid).join(', '), recap)}
            style={s.stats}
          >
            {/* À 100, la braise : elle est là. Éloignée par « Bloquer 1 h », le nombre reste, la braise s'en va. */}
            <Gauge value={(threat ?? 0) / 100} text={threat ?? '–'} tone={(threat ?? 0) >= 100 && !menace.calm ? 'loss' : undefined} />
            <View style={s.mats}>
              {mats.map((m) => (
                <Stat key={m} icon={MAT_ICON[m]} value={res(kingdom.res[m])} short tone={isFull(m) ? 'accent' : undefined} iconSize={iconSize.badge} onCity />
              ))}
              <Chevron up={recap} />
            </View>
          </Press>
          <IconButton glyph="reglages" label={t('settings.title')} onPress={leave(onSettings)} travel="clair" here={!inSettings} />
        </View>
        {/* Sous le récap ouvert, le fil du palier garde sa place (le cadrage de la cité ne bouge pas), caché. */}
        <Fade on={!recap} out={MS.layerOut} pointerEvents="box-none">
          <Press
            onPress={onTiers}
            accessibilityRole="button"
            accessibilityLabel={t('hud.tierSaid', tierName, pop, next?.pop)}
            style={s.tier}
          >
            <Progress hair value={toNext} />
            <View style={s.tierLine}>
              <T v="label" onCity numberOfLines={1}>{tierName.toUpperCase()}</T>
              <View style={s.pop}>
                <Icon name="population" size={13} />
                <T v="label" tone="dim" onCity style={s.popText}>{next ? `${pop} / ${next.pop}` : pop}</T>
              </View>
            </View>
          </Press>
        </Fade>
      </View>

      <Stay>
        {calamity && onCalamity && !recap && !bare && (
          <Fade ms={MS.bubble} style={[s.away, { top: bubbleTop(insets.top, false) }]} pointerEvents="box-none">
            <CalamityPill text={calamity.text} strikeIn={calamity.strikeIn} onPress={leave(onCalamity)} />
          </Fade>
        )}

        {onBlind && !calamity && !recap && !bare && (
          <Fade ms={MS.bubble} style={[s.away, { top: bubbleTop(insets.top, false) }]} pointerEvents="box-none">
            <Press onPress={leave(onBlind)} edge={size.tap / 2} accessibilityRole="button">
              <Pill tone="loss" style={s.blind}>
                <Icon name="temps" size={iconSize.bar} />
                <T v="heading" numberOfLines={1} style={s.blindText}>{t('home.blind')}</T>
              </Pill>
            </Press>
          </Fade>
        )}

        {away && !recap && !bare && (
          <Fade ms={MS.bubble} out={MS.layerOut} style={[s.away, { top: bubbleTop(insets.top, pill) }]} pointerEvents="none">
            <Bubble>
              <T v="caption" tone="dim">{t('hud.away')}</T>
              <View style={s.awayLine}>
                {MATERIALS.filter((m) => away[m]).map((m) => (
                  <Stat
                    key={m}
                    icon={MAT_ICON[m]}
                    value={`+${amount(away[m]!)}`}
                    tone="gain"
                    accessibilityLabel={`+${away[m]} ${matName(m, away[m]!)}`}
                  />
                ))}
              </View>
            </Bubble>
          </Fade>
        )}

        {recap && (
          <View style={[s.recap, { top: insets.top + space.sm + size.gauge + space.sm }]} pointerEvents="box-none">
            <CityRecap kingdom={kingdom} marble={marble} onClose={() => setOpen(false)} />
          </View>
        )}
      </Stay>

      <Fade
        on={!bare}
        style={[s.bottom, { bottom: insets.bottom + space.xxl }]}
        pointerEvents="box-none"
        onLayout={band.onBottom}
      >
        <RingButton
          travel="or"
          here={!bare}
          icon="batir"
          label={t('action.build')}
          count={hurt}
          onPress={leave(onBuild)}
          accessibilityLabel={t('hud.buildSaid', hurt)}
        />
        <Fade on={!!onRecenter} out={MS.layerOut} style={s.recenter}>
          <IconButton glyph="recentrer" label={t('hud.recenter')} onPress={() => onRecenter?.()} />
        </Fade>
      </Fade>
    </Layer>
  );
}

/** La petite flèche du récap : elle se retourne pendant qu'il s'ouvre. */
function Chevron({ up }: { up: boolean }) {
  const k = useSharedValue(0);
  useEffect(() => {
    k.value = withTiming(up ? 1 : 0, { duration: 260 });
  }, [up, k]);
  const turn = useAnimatedStyle(() => ({ transform: [{ rotate: `${k.value * 180}deg` }] }));
  return <Animated.View style={turn}><Icon name="chevron" size={14} /></Animated.View>;
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg },
  row: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  stats: { flexDirection: 'row', alignItems: 'center', gap: space.md + 2, flexShrink: 1 },
  mats: { flexDirection: 'row', alignItems: 'center', gap: space.lg, flexShrink: 1 },
  // Le fil du palier : toute la largeur, son nom à gauche, les habitants à droite. 48 de haut pour le doigt.
  tier: { minHeight: size.tap, justifyContent: 'center', gap: space.sm - 1, paddingHorizontal: space.xs },
  tierLine: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  pop: { flexDirection: 'row', alignItems: 'center', gap: 5 },
  popText: { letterSpacing: 1.5 },
  recap: { position: 'absolute', left: space.lg, right: space.lg },
  // À la place des bulles de l'appli (même hauteur), en deux lignes.
  away: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  blind: { minHeight: size.tap, paddingHorizontal: space.lg, gap: space.sm + 1 },
  blindText: { flexShrink: 1 },
  awayLine: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  bottom: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  // À gauche, à la hauteur du milieu de l'anneau Bâtir.
  recenter: { position: 'absolute', left: 0, top: (size.ring - size.disc) / 2 },
});
