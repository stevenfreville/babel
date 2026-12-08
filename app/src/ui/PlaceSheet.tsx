// Placer et lancer : on touche une case libre dans la cité (aucune n'est choisie d'avance),
// on choisit la durée du focus, puis « Lancer le focus » ou « Plus tard » (le chantier attend dans la file).
// Pour un étage, pas de case : il monte au sommet de la tour.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, FLOOR_POP, FOCUS_DURATIONS, Kingdom, MATERIALS, PlaceError, missing, nextFloor, previewFocus,
  startBuild, startFloor,
} from '@/rules';
import type { Band } from '@/city/godot';
import {
  Badge, BadgeRow, Choices, PrimaryButton, SecondaryButton, SectionLabel, Sheet, SheetHead, T, TopBar,
} from './kit';
import type { IconName } from './kit';
import { space } from './theme';
import { MAT_ICON, buildingIcon, matName, minutes, ownName, placeErrorText, theName } from './words';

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
  const makes = isFloor ? undefined : BUILDINGS[type].makes;
  const gain: { icon: IconName; text: string; label: string } = makes
    ? { icon: MAT_ICON[makes.material], text: `+${makes.perHour}/h`, label: `${makes.perHour} ${matName(makes.material, makes.perHour)} par heure` }
    : (() => {
      const n = isFloor ? FLOOR_POP : BUILDINGS[type].pop;
      return { icon: 'population' as const, text: `+${n}`, label: `${n} habitants` };
    })();
  const spec = isFloor
    ? { name: `Étage ${floor.n}`, cost: floor.cost, focusMin: floor.focusMin }
    : { name: BUILDINGS[type].name, cost: BUILDINGS[type].cost, focusMin: BUILDINGS[type].focusMin };
  const lack = missing(kingdom, spec.cost);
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
  let hintLoss = false;
  // Avant de toucher une case, la barre du haut dit déjà quoi faire : ici on parle de la durée.
  if (!isFloor && pick?.err) {
    hint = placeErrorText(pick.err);
    hintLoss = true;
  } else if (finishes && 'error' in finishes) {
    hint = finishes.error === 'cost' ? 'Il manque des matériaux.' : 'Impossible de lancer ce chantier maintenant.';
    hintLoss = true;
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
      <TopBar
        text={top}
        onBack={onBack}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead icon={isFloor ? 'etage' : buildingIcon(type)} title={spec.name} />
        <BadgeRow>
          {MATERIALS.filter((m) => (spec.cost[m] ?? 0) > 0).map((m) => (
            <Badge
              key={m}
              icon={MAT_ICON[m]}
              text={String(spec.cost[m])}
              tone={lack[m] != null ? 'loss' : 'neutral'}
              accessibilityLabel={`${spec.cost[m]} ${matName(m, spec.cost[m]!)}`}
            />
          ))}
          <Badge icon="temps" text={minutes(spec.focusMin)} accessibilityLabel={`${minutes(spec.focusMin)} de focus`} />
          <Badge icon={gain.icon} text={gain.text} tone="gain" accessibilityLabel={`plus ${gain.label}`} />
        </BadgeRow>
        <SectionLabel>Durée du focus</SectionLabel>
        <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
        <T v="body" tone={hintLoss ? 'loss' : 'dim'} style={s.hint}>{hint}</T>
        <PrimaryButton label={`Lancer le focus · ${minutes(chosen)}`} disabled={!canGo} onPress={() => onConfirm(chosen)} />
        <SecondaryButton label="Plus tard" onPress={() => (canGo ? onConfirm(null) : onBack())} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  hint: { minHeight: 42 },
});
