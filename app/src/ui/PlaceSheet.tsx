// Placer et lancer : on touche une case libre dans la cité (aucune n'est choisie d'avance),
// on choisit la durée du focus, puis « Lancer le focus » ou « Plus tard » (le chantier attend dans la file).
// Pour un étage, pas de case : il monte au sommet de la tour.
// Comme la maquette : une petite pilule en haut, et un panneau court pour garder la cité visible.
// Le tout premier chantier : une bulle dit que le focus bâtit (useFirstTime).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, FOCUS_DURATIONS, Kingdom, PlaceError, missing, nextFloor, previewFocus,
  startBuild, startFloor,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { ActionRow, Choices, CostLine, GainLine, SectionLabel, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, minutes, placeErrorText, theName } from './words';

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
  const firstSite = useFirstTime('chantier');
  // Mesures pour cadrer la zone dans la cité visible entre la barre du haut et le panneau.
  const [rootH, setRootH] = useState(0);
  const [barBottom, setBarBottom] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && barBottom > 0 && sheetTop > 0) onBand({ top: barBottom, bottom: rootH - sheetTop });
  }, [rootH, barBottom, sheetTop, onBand]);
  const floor = nextFloor(kingdom);
  const isFloor = type === 'floor';
  const gain = buildGain(type);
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
    // Une ligne, sans chiffre : la durée est juste au-dessus (Steven, 8 décembre).
    const finished = finishes?.out.get(chosen) ?? chosen >= total - 1e-6;
    hint = finished ? `${the} sera ${done} pendant ce focus.` : `Il faudra un autre focus pour ${fem ? 'la' : 'le'} finir.`;
  }
  const top = isFloor ? 'Au sommet de la tour' : 'Touche une case libre';
  const canGo = ready && !(finishes && 'error' in finishes);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        icon={isFloor ? 'etage' : 'case'}
        onBack={onBack}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead
          icon={isFloor ? 'etage' : buildingIcon(type)}
          title={spec.name}
          sub={(
            <View style={s.sub}>
              <CostLine cost={spec.cost} lack={lack} focusMin={spec.focusMin} />
              <GainLine gain={gain} />
            </View>
          )}
        />
        {firstSite && <Tip icon="chantier" text="Le focus bâtit : ton chantier n’avance que pendant un focus, maintenant ou plus tard." />}
        <SectionLabel>Durée du focus</SectionLabel>
        <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} style={s.hint}>{hint}</T>
        <ActionRow
          secondary={canGo ? { label: 'Plus tard', onPress: () => onConfirm(null) } : { label: 'Retour', onPress: onBack }}
          primary={{
            label: 'Lancer le focus',
            sub: 'Tes applis se bloquent',
            disabled: !canGo,
            onPress: () => onConfirm(chosen),
          }}
        />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  sub: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.md, rowGap: 2 },
  hint: { minHeight: 20 },
});
