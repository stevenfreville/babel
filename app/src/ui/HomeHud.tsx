// L'accueil par-dessus la cité (maquette « Ligne et cadran », art/ui/ui-raffinee, choisie le 8 décembre) : rien
// n'est posé dans du verre. En haut, le cadran de la Menace (0 à 100) et la ligne des matières (bois, briques,
// marbre), les réglages à droite ; dessous, le fil d'or du palier (« BOURG », les habitants), qui ouvre le chemin
// des paliers. En bas, l'anneau « Bâtir » au centre.
// Toucher le cadran ou la ligne ouvre juste dessous le récap de la cité (CityRecap) : ce qui produit, combien par
// heure, ce qui loge les habitants. Il prend la place du fil du palier, sans bouger le cadrage de la cité.
// Au retour dans l'appli, une bulle sous le palier dit ce qui a poussé : « Pendant ton absence +18 [bois] ».
// Quand une calamité est en vue (docs/calamites.md), la petite pilule de braise se pose sous le palier, à la place
// des bulles, qui descendent d'un cran ; on la touche pour ouvrir le panneau du présage.
// Sur l'anneau « Bâtir », le nombre de chantiers en file ; on les reprend depuis Bâtir.

import { useState } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, MATERIALS, TIERS, menacePercent, population } from '@/rules';
import type { AwayGain } from '@/kingdom/away';
import { useMenace } from '@/kingdom/menace';
import { CalamityPill, Gauge, Icon, IconButton, Pill, Progress, RingButton, Stat, T } from './kit';
import { iconSize, size, space, useColors } from './theme';
import { useBand } from './useBand';
import { CityRecap } from './CityRecap';
import { MAT_ICON, matName, plural } from './words';

/** Sous le fil du palier, la place des bulles (sous la marge du haut du téléphone). */
const BUBBLE_TOP = space.sm + size.gauge + size.tap + space.md;
/** Où se posent les bulles (fin du focus, absence) : un cran plus bas quand la pilule de la calamité est là. */
export function bubbleTop(insetTop: number, calamity: boolean): number {
  return insetTop + BUBBLE_TOP + (calamity ? size.tap + space.md : 0);
}

/** La petite pilule de la calamité : sa ligne, et les minutes avant la frappe dès le présage (null avant). */
export interface CalamityLine { text: string; strikeIn: number | null }

/**
 * `onBand` : la cité visible entre la ligne du palier et le bas, pour y centrer la tour.
 * `bare` : sans le bas (bouton Bâtir, chantier à reprendre), quand un panneau est ouvert par-dessus.
 * `onRecenter` : la vue a été déplacée au doigt ; un anneau à gauche de Bâtir la ramène sur la tour.
 * `away` : ce que la cité a produit pendant l'absence, montré un moment au retour.
 * `calamity` : une calamité en vue, la petite pilule de braise ; `onCalamity` ouvre le panneau du présage.
 */
export function HomeHud({ kingdom, onBuild, onSettings, onTiers, onBand, bare, onRecenter, away, calamity, onCalamity }: {
  kingdom: Kingdom; onBuild: () => void; onSettings: () => void; onTiers: () => void;
  onBand?: (band: Band) => void; bare?: boolean; onRecenter?: () => void; away?: AwayGain | null;
  calamity?: CalamityLine | null; onCalamity?: () => void;
}) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const band = useBand(onBand);
  const menace = useMenace();
  // La Menace, pas le temps : 100 à la limite, et elle n'en bouge plus jusqu'à minuit.
  const threat = menacePercent(menace.minutes, menace.limit);
  const pop = population(kingdom);
  const next = TIERS[kingdom.tier + 1];
  const marble = kingdom.tier >= 3 || kingdom.res.marble >= 1;
  const queued = kingdom.queue.length;
  const tier = TIERS[kingdom.tier]!;
  const habitants = `${pop}${next ? `/${next.pop}` : ''} habitants`;
  // La jauge part du seuil du palier atteint : il reste acquis même si des maisons tombent.
  const toNext = next ? (pop - tier.pop) / (next.pop - tier.pop) : 1;
  const res = (n: number) => Math.floor(n);
  const [open, setOpen] = useState(false);
  // Un panneau par-dessus (Bâtir, paliers, réglages) cache le récap, et le referme quand on l'ouvre d'ici.
  const recap = open && !bare;
  const leave = (go: () => void) => () => {
    setOpen(false);
    go();
  };

  const mats = MATERIALS.filter((m) => m !== 'marble' || marble);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      {/* Un voile en haut et en bas, pour lire par-dessus la cité sans la cacher. */}
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)', 'rgba(0,0,0,0)', c.scrimBottom]}
        locations={[0, 0.26, 0.66, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        <View style={s.row} pointerEvents="box-none">
          <Pressable
            onPress={() => setOpen(!recap)}
            accessibilityRole="button"
            accessibilityState={{ expanded: recap }}
            accessibilityLabel={`Menace ${threat} sur 100, ${mats.map((m) => `${res(kingdom.res[m])} ${matName(m, res(kingdom.res[m]))}`).join(', ')}. ${
              recap ? 'Fermer le récap de la cité' : 'Voir ce que rapporte ta cité'}`}
            style={({ pressed }) => [s.stats, pressed && s.pressed]}
          >
            <Gauge value={threat / 100} text={threat} tone={threat >= 100 ? 'loss' : undefined} />
            <View style={s.mats}>
              {mats.map((m) => <Stat key={m} icon={MAT_ICON[m]} value={res(kingdom.res[m])} iconSize={iconSize.badge} onCity />)}
              <Icon name="chevron" size={14} style={recap && s.flip} />
            </View>
          </Pressable>
          <IconButton glyph="reglages" label="Réglages" onPress={leave(onSettings)} />
        </View>
        {/* Sous le récap ouvert, le fil du palier garde sa place (le cadrage de la cité ne bouge pas), caché. */}
        <Pressable
          onPress={onTiers}
          disabled={recap}
          accessibilityRole="button"
          accessibilityLabel={`${tier.name}, ${habitants}. Voir les paliers`}
          style={({ pressed }) => [s.tier, recap && s.hidden, pressed && s.pressed]}
        >
          <Progress hair value={toNext} />
          <View style={s.tierLine}>
            <T v="label" onCity numberOfLines={1}>{tier.name.toUpperCase()}</T>
            <View style={s.pop}>
              <Icon name="population" size={13} />
              <T v="label" tone="dim" onCity style={s.popText}>{next ? `${pop} / ${next.pop}` : pop}</T>
            </View>
          </View>
        </Pressable>
      </View>

      {calamity && onCalamity && !recap && !bare && (
        <View style={[s.away, { top: bubbleTop(insets.top, false) }]} pointerEvents="box-none">
          <CalamityPill text={calamity.text} strikeIn={calamity.strikeIn} onPress={leave(onCalamity)} />
        </View>
      )}

      {away && !recap && !bare && (
        <View style={[s.away, { top: bubbleTop(insets.top, !!calamity) }]} pointerEvents="none">
          <Pill style={s.awayPill}>
            <T v="caption" tone="dim">Pendant ton absence</T>
            <View style={s.awayLine}>
              {MATERIALS.filter((m) => away[m]).map((m) => (
                <Stat
                  key={m}
                  icon={MAT_ICON[m]}
                  value={`+${away[m]}`}
                  tone="gain"
                  accessibilityLabel={`+${away[m]} ${matName(m, away[m]!)}`}
                />
              ))}
            </View>
          </Pill>
        </View>
      )}

      {recap && (
        <View style={[s.recap, { top: insets.top + space.sm + size.gauge + space.sm }]} pointerEvents="box-none">
          <CityRecap kingdom={kingdom} marble={marble} onClose={() => setOpen(false)} />
        </View>
      )}

      <View
        style={[s.bottom, { bottom: insets.bottom + space.xxl }, bare && s.hidden]}
        pointerEvents={bare ? 'none' : 'box-none'}
        onLayout={band.onBottom}
      >
        <RingButton
          icon="batir"
          label="Bâtir"
          count={queued}
          onPress={leave(onBuild)}
          accessibilityLabel={queued > 0 ? `Bâtir, ${queued} ${plural(queued, 'chantier', 'chantiers')} en file` : 'Bâtir'}
        />
        {onRecenter && (
          <View style={s.recenter}>
            <IconButton glyph="recentrer" label="Recentrer sur la tour" onPress={onRecenter} />
          </View>
        )}
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  hidden: { opacity: 0 },
  top: { position: 'absolute', left: space.lg, right: space.lg },
  row: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  stats: { flexDirection: 'row', alignItems: 'center', gap: space.md + 2, flexShrink: 1 },
  mats: { flexDirection: 'row', alignItems: 'center', gap: space.lg, flexShrink: 1 },
  flip: { transform: [{ rotate: '180deg' }] },
  // Le fil du palier : toute la largeur, son nom à gauche, les habitants à droite. 48 de haut pour le doigt.
  tier: { minHeight: size.tap, justifyContent: 'center', gap: space.sm - 1, paddingHorizontal: space.xs },
  tierLine: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  pop: { flexDirection: 'row', alignItems: 'center', gap: 5 },
  popText: { letterSpacing: 1.5 },
  recap: { position: 'absolute', left: space.lg, right: space.lg },
  // À la place des bulles de l'appli (même hauteur), en deux lignes.
  away: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  awayPill: { flexDirection: 'column', paddingHorizontal: space.xxl, paddingVertical: space.sm + 2, gap: 2 },
  awayLine: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  bottom: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  // À gauche, à la hauteur du milieu de l'anneau Bâtir.
  recenter: { position: 'absolute', left: 0, top: (size.ring - size.disc) / 2 },
  pressed: { opacity: 0.72 },
});
