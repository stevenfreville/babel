// Placer et lancer : on touche une case libre dans la cité (aucune n'est choisie d'avance),
// on choisit la durée du focus, puis « Lancer le focus » ou « Plus tard » (le chantier attend dans la file).
// Pour un étage, pas de case : il monte au sommet de la tour.

import { useEffect, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, FLOOR_POP, FOCUS_DURATIONS, Kingdom, PlaceError, nextFloor, previewFocus, startBuild, startFloor,
} from '@/rules';
import type { Band } from '@/city/godot';
import { Glass, GlassButton, GoldButton, Icon, RoundButton } from './Glass';
import { colors, font } from './theme';
import { buildingIcon, costText, gainText, minutes, ownName, placeErrorText, theName } from './words';

export interface Pick {
  i: number;
  j: number;
  err: PlaceError | null;
}

export function PlaceSheet({ kingdom, type, pick, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  type: BuildingType | 'floor';
  pick: Pick | null;
  onBack: () => void;
  onConfirm: (focusMinutes: number | null) => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  // Mesures pour cadrer la zone dans la cité visible entre la barre du haut et le panneau.
  const [rootH, setRootH] = useState(0);
  const [barBottom, setBarBottom] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && barBottom > 0 && sheetTop > 0) onBand({ top: barBottom, bottom: rootH - sheetTop });
  }, [rootH, barBottom, sheetTop, onBand]);
  const floor = nextFloor(kingdom);
  const isFloor = type === 'floor';
  const spec = isFloor
    ? { name: `Étage ${floor.n}`, cost: floor.cost, focusMin: floor.focusMin, gain: `+${FLOOR_POP} habitants` }
    : { name: BUILDINGS[type].name, cost: BUILDINGS[type].cost, focusMin: BUILDINGS[type].focusMin, gain: gainText(type) };
  const ahead = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const total = ahead + spec.focusMin;
  const [chosen, setChosen] = useState<number>(() => FOCUS_DURATIONS.find((d) => d >= total) ?? FOCUS_DURATIONS.at(-1)!);
  const ready = isFloor || (pick != null && pick.err === null);

  // Ce que donnerait chaque durée, en lançant le chantier sur une copie du royaume (React Compiler mémorise).
  const finishes = (() => {
    if (!ready) return null;
    const copy = structuredClone(kingdom);
    const r = isFloor ? startFloor(copy) : startBuild(copy, type, pick!.i, pick!.j);
    if (!r.ok) return { error: r.error } as const;
    const out = new Map<number, boolean>();
    for (const d of FOCUS_DURATIONS) {
      const { report } = previewFocus(copy, d);
      out.set(d, report.done.some((x) => (isFloor ? x.kind === 'floor' && x.floors === floor.n : x.kind === 'building' && x.id === r.id)));
    }
    return { out } as const;
  })();

  const fem = type !== 'palace' && type !== 'floor';
  const done = fem ? 'finie' : 'fini';
  let hint: string;
  let hintColor: string = colors.textDim;
  // Avant de toucher une case, la barre du haut dit déjà quoi faire : ici on parle de la durée.
  if (!isFloor && pick?.err) {
    hint = placeErrorText(pick.err);
    hintColor = colors.ember;
  } else if (finishes && 'error' in finishes) {
    hint = finishes.error === 'cost' ? 'Il manque des matériaux.' : 'Impossible de lancer ce chantier maintenant.';
    hintColor = colors.ember;
  } else {
    const the = theName(type, floor.n);
    // Sans case choisie, pas d'aperçu exact : la file passe dans l'ordre, donc le temps total suffit.
    const finished = finishes?.out.get(chosen) ?? chosen >= total - 1e-6;
    if (finished && total >= chosen - 0.5) hint = `${the} sera ${done} à la fin du focus.`;
    else if (finished) hint = `${the} est ${done} en ${minutes(total)}, le reste fait avancer la file.`;
    else hint = `${the} sera ${done} après ${minutes(total)} de focus en tout : ce focus en fait une partie.`;
    if (ahead > 0) hint += ' Les chantiers déjà en file passent avant.';
    hint += ' Plus tard : le chantier attend dans la file.';
  }
  const top = isFloor
    ? `${theName('floor', floor.n)} monte au sommet de la tour.`
    : `Touche une case libre pour poser ${ownName(type)}.`;
  const canGo = ready && !(finishes && 'error' in finishes);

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
            <Icon name={isFloor ? 'etage' : buildingIcon(type)} size={48} />
            <View style={{ flex: 1 }}>
              <Text style={styles.name}>{spec.name}</Text>
              <Text style={styles.line}>
                {costText(spec.cost)} · {minutes(spec.focusMin)} · <Text style={{ color: colors.jade }}>{spec.gain}</Text>
              </Text>
            </View>
          </View>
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
          <Text style={[styles.hint, { color: hintColor }]}>{hint}</Text>
          <GoldButton label={`Lancer le focus · ${minutes(chosen)}`} disabled={!canGo} onPress={() => onConfirm(chosen)} />
          <GlassButton label="Plus tard" onPress={() => (canGo ? onConfirm(null) : onBack())} />
        </Glass>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  topWrap: { position: 'absolute', left: 14, right: 14 },
  topBar: {
    height: 60, paddingLeft: 6, paddingRight: 16,
    flexDirection: 'row', alignItems: 'center', gap: 10,
  },
  topText: { flex: 1, color: colors.text, fontFamily: font.bold, fontSize: 16, lineHeight: 20 },
  sheetWrap: { position: 'absolute', left: 0, right: 0, bottom: -1 },
  sheet: {
    borderBottomLeftRadius: 0, borderBottomRightRadius: 0,
    borderBottomWidth: 0, paddingTop: 18, paddingHorizontal: 16, gap: 12,
  },
  what: { flexDirection: 'row', alignItems: 'center', gap: 12 },
  name: { color: colors.text, fontFamily: font.heavy, fontSize: 20 },
  line: { color: colors.textDim, fontFamily: font.regular, fontSize: 14 },
  label: { color: colors.textDim, fontFamily: font.heavy, fontSize: 13, letterSpacing: 1.2, marginTop: 4 },
  pills: { flexDirection: 'row', gap: 8 },
  pill: {
    flex: 1, height: 52, borderRadius: 26, alignItems: 'center', justifyContent: 'center',
    backgroundColor: 'rgba(246, 238, 223, 0.08)', borderWidth: 1, borderColor: 'rgba(242, 199, 122, 0.35)',
  },
  pillOn: { borderWidth: 2, borderColor: colors.goldBright, backgroundColor: 'rgba(242, 196, 107, 0.2)' },
  pillText: { color: colors.text, fontFamily: font.heavy, fontSize: 17 },
  hint: { fontFamily: font.regular, fontSize: 14, lineHeight: 20, minHeight: 40 },
  pressed: { opacity: 0.7 },
});
