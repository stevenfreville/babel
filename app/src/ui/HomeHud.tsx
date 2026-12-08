// L'accueil par-dessus la cité (maquette « A », choisie le 8 décembre) : une seule pilule de verre en haut
// (la Menace de 0 à 100, bois, briques, marbre), dessous le palier dans une pilule avec sa jauge (elle ouvre le chemin
// des paliers), et en bas le bouton crème « Bâtir ».
// Toucher la pilule du haut ouvre juste dessous le récap de la cité (CityRecap) : ce qui produit, combien par heure,
// ce qui loge les habitants. Il prend la place de la pilule du palier, sans bouger le cadrage de la cité.
// Au retour dans l'appli, une bulle sous le palier dit ce qui a poussé : « Pendant ton absence +18 [bois] ».
// Quand une calamité est en vue (docs/calamites.md), la petite pilule de braise se pose sous le palier, à la place
// des bulles, qui descendent d'un cran ; on la touche pour ouvrir le panneau du présage.
// Sous « Bâtir », les chantiers en file (« 2 chantiers · 1 h 10 ») ; on les reprend depuis Bâtir.

import { useState } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, MATERIALS, TIERS, menacePercent, population } from '@/rules';
import type { AwayGain } from '@/kingdom/away';
import { useMenace } from '@/kingdom/menace';
import { Amount, CalamityPill, Icon, IconButton, Pill, PrimaryButton, Progress, Stat, T } from './kit';
import { iconSize, size, space, useColors } from './theme';
import { useBand } from './useBand';
import { GlassOff } from './frost';
import { CityRecap } from './CityRecap';
import { MAT_ICON, matName, plural } from './words';

/** Sous la pilule du palier, la place des bulles (sous la marge du haut du téléphone). */
const BUBBLE_TOP = 144;
/** Où se posent les bulles (fin du focus, absence) : un cran plus bas quand la pilule de la calamité est là. */
export function bubbleTop(insetTop: number, calamity: boolean): number {
  return insetTop + BUBBLE_TOP + (calamity ? size.tap + space.md : 0);
}

/** La petite pilule de la calamité : sa ligne, et les minutes avant la frappe dès le présage (null avant). */
export interface CalamityLine { text: string; strikeIn: number | null }

/**
 * `onBand` : la cité visible entre la ligne du palier et le bas, pour y centrer la tour.
 * `bare` : sans le bas (bouton Bâtir, chantier à reprendre), quand un panneau est ouvert par-dessus.
 * `onRecenter` : la vue a été déplacée au doigt ; un disque à gauche de Bâtir la ramène sur la tour.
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

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      {/* Un voile léger en haut et en bas, pour lire par-dessus la cité sans la cacher. */}
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)', 'rgba(0,0,0,0)', c.scrimBottom]}
        locations={[0, 0.24, 0.72, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        <Pressable
          onPress={() => setOpen(!recap)}
          accessibilityRole="button"
          accessibilityState={{ expanded: recap }}
          accessibilityLabel={recap ? 'Fermer le récap de la cité' : 'Voir ce que rapporte ta cité'}
          style={({ pressed }) => pressed && s.pressed}
        >
          <Pill style={s.bar}>
            <View style={s.time}>
              <Stat icon="menace" value={threat} tone={threat >= 100 ? 'loss' : undefined} accessibilityLabel={`Menace ${threat} sur 100`} />
            </View>
            <Stat icon="bois" value={res(kingdom.res.wood)} accessibilityLabel={`${res(kingdom.res.wood)} bois`} />
            <Stat icon="briques" value={res(kingdom.res.brick)} accessibilityLabel={`${res(kingdom.res.brick)} briques`} />
            {marble && <Stat icon="marbre" value={res(kingdom.res.marble)} accessibilityLabel={`${res(kingdom.res.marble)} marbre`} />}
            <Icon name="chevron" size={iconSize.badge} style={[s.chevron, recap && s.flip]} />
          </Pill>
        </Pressable>
        {/* Sous le récap ouvert, la pilule du palier reste en place (le cadrage de la cité ne bouge pas), cachée et sans verre. */}
        <GlassOff off={recap}>
          <View style={[s.tierWrap, recap && s.hidden]} pointerEvents={recap ? 'none' : 'box-none'}>
            <Pressable
              onPress={onTiers}
              accessibilityRole="button"
              accessibilityLabel={`${tier.name}, ${habitants}. Voir les paliers`}
              style={({ pressed }) => pressed && s.pressed}
            >
              <Pill style={s.tier}>
                <Icon name="palier" size={iconSize.bar} />
                <View style={s.tierText}>
                  <View style={s.tierLine}>
                    <T v="value" numberOfLines={1}>{tier.name}</T>
                    <Amount icon="population" text={next ? `${pop}/${next.pop}` : pop} />
                  </View>
                  <Progress value={toNext} />
                </View>
                <Icon name="fleche" size={iconSize.badge} />
              </Pill>
            </Pressable>
          </View>
        </GlassOff>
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
        <View style={[s.recap, { top: insets.top + space.sm + size.bar + space.sm }]} pointerEvents="box-none">
          <CityRecap kingdom={kingdom} marble={marble} onClose={() => setOpen(false)} />
        </View>
      )}

      <View
        style={[s.bottom, { bottom: insets.bottom + space.xxl }, bare && s.hidden]}
        pointerEvents={bare ? 'none' : 'box-none'}
        onLayout={band.onBottom}
      >
        <View style={s.actions} pointerEvents="box-none">
          <PrimaryButton
            label="Bâtir"
            sub={queued > 0 ? `${queued} ${plural(queued, 'chantier', 'chantiers')}` : undefined}
            large
            onPress={leave(onBuild)}
            style={s.build}
          />
          {/* Caché sous un panneau sans être démonté : pas de verre sous le disque. */}
          <GlassOff off={bare}>
            {onRecenter && (
              <View style={s.recenter}>
                <IconButton glyph="recentrer" label="Recentrer sur la tour" onPress={onRecenter} />
              </View>
            )}
            <View style={s.gear}>
              <IconButton glyph="reglages" label="Réglages" onPress={leave(onSettings)} />
            </View>
          </GlassOff>
        </View>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  hidden: { opacity: 0 },
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.md },
  bar: { height: size.bar, paddingHorizontal: space.lg + 2, gap: space.lg },
  time: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 5, minWidth: 0 },
  // Le chevron colle aux chiffres : il dit que la pilule s'ouvre, sans prendre la place d'un chiffre.
  chevron: { marginLeft: -space.sm },
  flip: { transform: [{ rotate: '180deg' }] },
  recap: { position: 'absolute', left: space.lg, right: space.lg },
  // À la place des bulles de l'appli (même hauteur), en deux lignes.
  away: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  awayPill: { flexDirection: 'column', paddingHorizontal: space.xxl, paddingVertical: space.sm + 2, gap: 2 },
  awayLine: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  bottom: { position: 'absolute', left: space.lg, right: space.lg, gap: space.lg },
  tierWrap: { alignSelf: 'center', maxWidth: '100%' },
  tier: { minHeight: size.tap + 6, paddingLeft: space.lg, paddingRight: space.md + 2, gap: space.md },
  tierText: { flexShrink: 1, gap: 5, paddingVertical: space.sm },
  tierLine: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  actions: { height: size.primaryLarge, alignItems: 'center', justifyContent: 'center' },
  build: { width: 200 },
  gear: { position: 'absolute', right: 2, top: (size.primaryLarge - size.disc) / 2 },
  recenter: { position: 'absolute', left: 2, top: (size.primaryLarge - size.disc) / 2 },
  pressed: { opacity: 0.72 },
});
