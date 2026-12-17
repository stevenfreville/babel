// Placer et lancer : on touche un endroit libre dans la cité (aucun n'est choisi d'avance),
// puis « Bloquer mes applis » : le chantier ne vit que pendant son blocage, il n'attend jamais (Steven, 17 décembre).
// Pas de durée à choisir : le blocage dure le temps du chantier, écrit sous le bouton (Steven, 14 décembre).
// Pour un étage, pas de case : il monte au sommet de la tour.
// Comme la maquette : une petite pilule en haut, et le panneau du kit, qui reprend l'anneau doré du choix de Bâtir.
// Le tout premier chantier : une bulle dit que le focus bâtit (useFirstTime). La première belle chose (jardin, marché,
// fontaine, statue) : une bulle dit qu'elle fait évoluer les maisons d'à côté. L'endroit touché, la ligne dit ce que ça
// change : les maisons embellies, ou le niveau qu'aura la maison.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, CHARMS, Kingdom, PlaceError, homeLevelAt, missing, nextFloor, sessionMinutes, startBuild, startFloor,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { CostLine, GainLine, PrimaryButton, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, buildingName, minutes, placeErrorText, spotText, storeHint, theName } from './words';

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
  /** le chantier se lance, et le blocage part avec lui, pour le même temps */
  onConfirm: () => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const firstSite = useFirstTime('chantier');
  const firstCharm = useFirstTime('evolution', !firstSite && type !== 'floor' && CHARMS.includes(type));
  // Mesures pour cadrer la zone dans la cité visible entre la barre du haut et le panneau.
  const [rootH, setRootH] = useState(0);
  const [barBottom, setBarBottom] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && barBottom > 0 && sheetTop > 0) onBand({ top: barBottom, bottom: rootH - sheetTop });
  }, [rootH, barBottom, sheetTop, onBand]);
  const floor = nextFloor(kingdom);
  const isFloor = type === 'floor';
  const ready = isFloor || (pick != null && pick.err === null);
  const gain = buildGain(type, { home: type === 'house' && pick && ready ? homeLevelAt(kingdom, pick.i, pick.j) : 1 });
  const spec = isFloor
    ? { name: t('name.floor', floor.n), cost: floor.cost, focusMin: floor.focusMin }
    : { name: buildingName(type), cost: BUILDINGS[type].cost, focusMin: BUILDINGS[type].focusMin };
  const lack = missing(kingdom, spec.cost);

  // Le chantier lancé sur une copie du royaume (React Compiler mémorise) : s'il peut partir, sinon pourquoi.
  const error = (() => {
    if (!ready) return null;
    const copy = structuredClone(kingdom);
    const r = isFloor ? startFloor(copy) : startBuild(copy, type, pick!.i, pick!.j);
    return r.ok ? null : r.error;
  })();

  let hint: string;
  let hintLoss = false;
  // Avant de toucher un endroit, la barre du haut dit déjà quoi faire : ici on parle du blocage.
  if (!isFloor && pick?.err) {
    hint = placeErrorText(pick.err);
    hintLoss = true;
  } else if (error) {
    hint = error === 'cost' ? storeHint(kingdom, spec.cost) ?? t('place.noMaterials') : t('place.cannot');
    hintLoss = true;
  } else {
    // Une ligne, sans chiffre : la durée est sous le bouton.
    hint = (isFloor || !pick ? null : spotText(kingdom, type, pick.i, pick.j)) ?? t('will.finish', theName(type, floor.n), type, 'finished');
  }
  const top = isFloor ? t('place.topFloor') : t('place.tapTile');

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
        {firstCharm && <Tip icon="evolution" text={t('place.charmTip')} />}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center style={s.hint}>{hint}</T>
        {/* Pâle tant qu'aucun endroit n'est choisi. */}
        <PrimaryButton
          label={t('action.startFocus')}
          sub={minutes(sessionMinutes(spec.focusMin))}
          disabled={!ready || !!error}
          onPress={onConfirm}
        />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  hint: { minHeight: 20 },
});
