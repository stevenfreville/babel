// Placer et lancer : on touche une case libre dans la cité (aucune n'est choisie d'avance),
// puis « Bloquer mes applis » ou « Plus tard » (le chantier attend dans la file). Pas de durée à choisir : le
// blocage dure le temps du chantier, écrit sous le bouton (Steven, 14 décembre).
// Pour un étage, pas de case : il monte au sommet de la tour.
// Comme la maquette : une petite pilule en haut, et le panneau du kit, qui reprend l'anneau doré du choix de Bâtir.
// Le tout premier chantier : une bulle dit que le focus bâtit (useFirstTime).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, Kingdom, PlaceError, floorsFirst, missing, nextFloor, sessionMinutes,
  startBuild, startFloor,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { ActionRow, CostLine, GainLine, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, buildingName, minutes, placeErrorText, storeHint, theName } from './words';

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
  /** vrai : le blocage part tout de suite, pour le temps du chantier ; faux : « Plus tard », il attend dans la file */
  onConfirm: (now: boolean) => void;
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
    ? { name: t('name.floor', floor.n), cost: floor.cost, focusMin: floor.focusMin }
    : { name: buildingName(type), cost: BUILDINGS[type].cost, focusMin: BUILDINGS[type].focusMin };
  const lack = missing(kingdom, spec.cost);
  const ready = isFloor || (pick != null && pick.err === null);

  // Le chantier lancé sur une copie du royaume (React Compiler mémorise) : s'il peut partir, et le temps du blocage.
  // Il passe devant ceux qui attendent : le blocage dure ce qu'il lui faut, à lui (un étage attend ceux d'avant).
  const launch = (() => {
    if (!ready) return null;
    const copy = structuredClone(kingdom);
    const r = isFloor ? startFloor(copy) : startBuild(copy, type, pick!.i, pick!.j);
    if (!r.ok) return { error: r.error, left: 0 };
    return { error: null, left: isFloor ? floorsFirst(copy) : spec.focusMin };
  })();
  const length = sessionMinutes(launch && !launch.error ? launch.left : spec.focusMin);

  let hint: string;
  let hintLoss = false;
  // Avant de toucher une case, la barre du haut dit déjà quoi faire : ici on parle du blocage.
  if (!isFloor && pick?.err) {
    hint = placeErrorText(pick.err);
    hintLoss = true;
  } else if (launch?.error) {
    hint = launch.error === 'cost' ? storeHint(kingdom, spec.cost) ?? t('place.noMaterials') : t('place.cannot');
    hintLoss = true;
  } else {
    // Une ligne, sans chiffre : la durée est sous le bouton.
    hint = t('will.finish', theName(type, floor.n), type, 'finished');
  }
  const top = isFloor ? t('place.topFloor') : t('place.tapTile');
  const canGo = ready && !launch?.error;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        icon={isFloor ? 'etage' : 'case'}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead
          onBack={onBack}
          icon={isFloor ? 'etage' : buildingIcon(type)}
          ring="primary"
          title={spec.name}
          sub={(
            <>
              <CostLine cost={spec.cost} lack={lack} focusMin={spec.focusMin} />
              <GainLine gain={gain} />
            </>
          )}
        />
        {firstSite && <Tip icon="chantier" text={t('place.tip')} />}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center style={s.hint}>{hint}</T>
        <ActionRow
          // « Plus tard » : le chantier attend dans la file. Pâle tant qu'aucune case n'est choisie, comme le bouton doré.
          secondary={{ label: t('action.later'), disabled: !canGo, onPress: () => onConfirm(false) }}
          primary={{
            label: t('action.startFocus'),
            sub: minutes(length),
            disabled: !canGo,
            onPress: () => onConfirm(true),
          }}
        />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  hint: { minHeight: 20 },
});
