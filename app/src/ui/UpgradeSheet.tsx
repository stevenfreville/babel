// Améliorer un bâtiment sur place : on l'a touché dans la cité (ou sa tuile dans Bâtir), la caméra est
// venue sur lui. Ce qu'il devient, ce que ça coûte (la différence), la durée du focus, puis
// « Améliorer » qui lance le focus, ou « Plus tard » (le chantier attend dans la file).

import { useEffect, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import {
  BUILDINGS, BuildingType, FOCUS_DURATIONS, Kingdom, MATERIALS, QUEUE_MAX, TIERS, building, missing, previewFocus,
  startUpgrade, upgradeError, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { Glass, GlassButton, GoldButton, Icon, RoundButton } from './Glass';
import { colors, font } from './theme';
import { MAT_ICON, atTier, buildingIcon, costText, matName, minutes, ownName, theName } from './words';

/** « une maison de brique », « un palais de marbre » */
const aName = (t: BuildingType) => `${t === 'palace' ? 'un' : 'une'} ${BUILDINGS[t].name.toLowerCase()}`;

export function UpgradeSheet({ kingdom, id, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  onConfirm: (focusMinutes: number | null) => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [barBottom, setBarBottom] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && barBottom > 0 && sheetTop > 0) onBand({ top: barBottom, bottom: rootH - sheetTop });
  }, [rootH, barBottom, sheetTop, onBand]);

  const b = building(kingdom, id);
  const from = b?.type ?? 'house';
  const up = upgradeSpec(from);
  const to = up?.to ?? 'brickHouse';
  const error = upgradeError(kingdom, id);
  const ahead = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const total = ahead + (up?.focusMin ?? 0);
  const [chosen, setChosen] = useState<number>(() => FOCUS_DURATIONS.find((d) => d >= total) ?? FOCUS_DURATIONS.at(-1)!);

  // Ce que donnerait chaque durée, en lançant l'amélioration sur une copie du royaume.
  const finishes = (() => {
    if (error) return null;
    const copy = structuredClone(kingdom);
    if (!startUpgrade(copy, id).ok) return null;
    const out = new Map<number, boolean>();
    for (const d of FOCUS_DURATIONS) {
      out.set(d, previewFocus(copy, d).report.done.some((x) => x.kind === 'building' && x.id === id));
    }
    return out;
  })();

  const gain = BUILDINGS[to].pop - BUILDINGS[from].pop;
  const lack = up ? missing(kingdom, up.cost) : {};
  const tier = BUILDINGS[to].tier;
  const top = error === 'locked'
    ? `${atTier(tier)} (${TIERS[tier]!.pop} habitants), ${ownName(from)} pourra devenir ${aName(to)}.`
    : `${ownName(from).replace(/^t/, 'T')} peut devenir ${aName(to)}.`;

  const ready = to === 'palace' ? 'prêt' : 'prête';
  let hint: string;
  let hintColor: string = colors.textDim;
  if (error === 'cost') {
    hint = `Il manque ${costText(lack)}. Tes ateliers les produisent pendant que tu fais autre chose.`;
    hintColor = colors.emberText;
  } else if (error === 'queueFull') {
    hint = `${QUEUE_MAX} chantiers au plus. Lance un focus pour les finir, puis reviens.`;
    hintColor = colors.emberText;
  } else if (error === 'locked') {
    hint = 'Fais grandir ton royaume : chaque maison et chaque étage ajoutent des habitants.';
  } else if (error) {
    hint = 'Ce bâtiment ne peut pas être amélioré maintenant.';
    hintColor = colors.emberText;
  } else {
    const the = theName(to);
    const finished = finishes?.get(chosen) ?? chosen >= total - 1e-6;
    if (finished && total >= chosen - 0.5) hint = `${the} sera ${ready} à la fin du focus.`;
    else if (finished) hint = `${the} sera ${ready} en ${minutes(total)}, le reste fait avancer la file.`;
    else hint = `${the} sera ${ready} après ${minutes(total)} de focus en tout : ce focus en fait une partie.`;
    if (ahead > 0) hint += ' Les chantiers déjà en file passent avant.';
    hint += ' Pendant les travaux, personne n’y loge.';
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <View
        pointerEvents="box-none"
        style={[styles.topWrap, { top: insets.top + 8 }]}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      >
        <Glass radius={30} style={styles.topBar}>
          <RoundButton glyph="back" label="Retour" onPress={onBack} />
          <Text style={styles.topText}>{top}</Text>
        </Glass>
      </View>

      <View style={styles.sheetWrap} onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <Glass radius={28} sheet style={[styles.sheet, { paddingBottom: insets.bottom + 20 }]}>
          <View style={styles.what}>
            <View style={styles.step}>
              <Icon name={buildingIcon(from)} size={52} style={{ opacity: 0.85 }} />
              <Text style={styles.stepName} numberOfLines={1}>{BUILDINGS[from].name}</Text>
            </View>
            <Svg width={24} height={24} viewBox="0 0 24 24" fill="none">
              <Path d="M5 12h13M13 6l6 6-6 6" stroke={colors.goldBright} strokeWidth={2.6} strokeLinecap="round" strokeLinejoin="round" />
            </Svg>
            <View style={[styles.step, { flex: 1 }]}>
              <Icon name={buildingIcon(to)} size={68} />
              <Text style={[styles.stepName, styles.toName]} numberOfLines={1}>{BUILDINGS[to].name}</Text>
            </View>
            <View style={styles.gain} accessible accessibilityLabel={`plus ${gain} habitants`}>
              <Text style={styles.gainText}>+{gain}</Text>
              <Icon name="population" size={30} />
            </View>
          </View>

          {up && (
            <View style={styles.chips}>
              {MATERIALS.filter((m) => (up.cost[m] ?? 0) > 0).map((m) => (
                <View key={m} style={styles.chip}>
                  <Icon name={MAT_ICON[m]} size={24} />
                  <Text style={[styles.chipText, lack[m] != null && { color: colors.emberText }]}>
                    {up.cost[m]} {matName(m, up.cost[m]!)}
                  </Text>
                </View>
              ))}
              <View style={styles.chip}>
                <Icon name="temps" size={24} />
                <Text style={styles.chipText}>{minutes(up.focusMin)} de focus</Text>
              </View>
            </View>
          )}

          {!error && (
            <>
              <Text style={styles.label}>DURÉE DU FOCUS</Text>
              <View style={styles.pills}>
                {FOCUS_DURATIONS.map((d) => {
                  const on = d === chosen;
                  return (
                    <Pressable
                      key={d}
                      onPress={() => setChosen(d)}
                      accessibilityRole="button"
                      accessibilityState={{ selected: on }}
                      style={({ pressed }) => [styles.pill, on && styles.pillOn, pressed && styles.pressed]}
                    >
                      <Text style={[styles.pillText, on && { color: colors.goldLight }]}>{minutes(d)}</Text>
                    </Pressable>
                  );
                })}
              </View>
            </>
          )}
          <Text style={[styles.hint, { color: hintColor }]}>{hint}</Text>
          {!error && <GoldButton label={`Améliorer · ${minutes(chosen)}`} onPress={() => onConfirm(chosen)} />}
          <GlassButton label={error ? 'Retour' : 'Plus tard'} onPress={() => (error ? onBack() : onConfirm(null))} />
        </Glass>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  topWrap: { position: 'absolute', left: 14, right: 14 },
  topBar: { minHeight: 60, paddingLeft: 6, paddingRight: 16, paddingVertical: 6, flexDirection: 'row', alignItems: 'center', gap: 10 },
  topText: { flex: 1, color: colors.text, fontFamily: font.bold, fontSize: 16, lineHeight: 20 },
  sheetWrap: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: {
    borderBottomLeftRadius: 0, borderBottomRightRadius: 0,
    borderBottomWidth: 0, paddingTop: 18, paddingHorizontal: 16, gap: 12,
  },
  what: { flexDirection: 'row', alignItems: 'flex-end', gap: 8 },
  step: { alignItems: 'center', gap: 2 },
  stepName: { color: colors.textDim, fontFamily: font.bold, fontSize: 13 },
  toName: { color: colors.goldLight, fontFamily: font.heavy, fontSize: 16 },
  gain: {
    flexDirection: 'row', alignItems: 'center', gap: 2, height: 48, paddingLeft: 14, paddingRight: 10, borderRadius: 24,
    alignSelf: 'center', backgroundColor: 'rgba(111, 227, 180, 0.13)',
  },
  gainText: { color: colors.jade, fontFamily: font.heavy, fontSize: 22 },
  chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  chip: {
    flexDirection: 'row', alignItems: 'center', gap: 4, height: 34, paddingLeft: 6, paddingRight: 12, borderRadius: 17,
    backgroundColor: 'rgba(246, 238, 223, 0.08)',
  },
  chipText: { color: colors.text, fontFamily: font.bold, fontSize: 15 },
  label: { color: colors.textDim, fontFamily: font.heavy, fontSize: 13, letterSpacing: 1.2, marginTop: 2 },
  pills: { flexDirection: 'row', gap: 8 },
  pill: {
    flex: 1, height: 52, borderRadius: 26, alignItems: 'center', justifyContent: 'center',
    backgroundColor: 'rgba(246, 238, 223, 0.08)', borderWidth: 1, borderColor: 'rgba(242, 199, 122, 0.35)',
  },
  pillOn: { borderWidth: 2, borderColor: colors.goldBright, backgroundColor: 'rgba(242, 196, 107, 0.2)' },
  pillText: { color: colors.text, fontFamily: font.heavy, fontSize: 17 },
  hint: { fontFamily: font.regular, fontSize: 14, lineHeight: 20 },
  pressed: { opacity: 0.7 },
});
