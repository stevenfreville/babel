// Donner un niveau à un atelier ou à un jardin, sur place : on l'a touché dans la cité (ou sa tuile dans Bâtir), la
// caméra est venue sur lui. Le niveau qu'il prend, ce que ça coûte, puis « Améliorer » qui lance le blocage, pour le temps
// du chantier (écrit sous le bouton).
// La toute première fois : une bulle dit ce que vaut un niveau (useFirstTime). Une maison, elle, évolue seule.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, Kingdom, TIERS, building, levelOf, missing, sessionMinutes, upgradeError, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { CostLine, GainLine, PrimaryButton, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, minutes, storeHint, theName } from './words';

export function UpgradeSheet({ kingdom, id, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  /** l'amélioration se lance, et le blocage part avec elle, pour le même temps */
  onConfirm: () => void;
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
  const type = b?.type ?? 'sawmill';
  const up = upgradeSpec(type);
  const error = upgradeError(kingdom, id);
  // La fiche est à lui tant qu'elle est ouverte (key = son id).
  const level = b ? levelOf(b) + 1 : 2;
  const firstUp = useFirstTime('niveau', !error);
  // Le blocage dure le temps de l'amélioration.
  const length = sessionMinutes(up?.focusMin ?? 0);

  const gain = buildGain(type, { level: true });
  const lack = up ? missing(kingdom, up.cost) : {};
  const tier = BUILDINGS[type].tier;
  const top = error === 'locked' ? t('upgrade.lockedTop', tier, TIERS[tier]!.pop) : t('upgrade.top', type);

  let hint: string;
  let hintLoss = false;
  if (error === 'cost') {
    hint = (up && storeHint(kingdom, up.cost)) ?? t('upgrade.noMaterials');
    hintLoss = true;
  } else if (error === 'locked') {
    hint = t('upgrade.needResidents');
  } else if (error) {
    hint = t('upgrade.cannot');
    hintLoss = true;
  } else {
    // Une ligne, sans chiffre : la durée est sous le bouton.
    hint = t('will.finish', theName(type), type, 'ready');
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        icon={buildingIcon(type)}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        {/* Le niveau qu'il prend, dans l'anneau en pointillés des améliorations de Bâtir. */}
        <SheetHead
          onBack={onBack}
          icon={buildingIcon(type)}
          ring="dashed"
          title={t('name.level', level)}
          sub={(
            <>
              {up && <CostLine cost={up.cost} lack={lack} focusMin={up.focusMin} />}
              <GainLine gain={gain} />
            </>
          )}
        />

        {!error && firstUp && <Tip icon="batir" text={t('upgrade.levelTip', type)} />}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center>{hint}</T>
        {/* Impossible pour l'instant : la ligne au-dessus dit pourquoi, on sort par la flèche. */}
        {!error && (
          <PrimaryButton label={t('action.upgrade')} sub={t('action.blocksFor', minutes(length))} onPress={onConfirm} />
        )}
      </Sheet>
    </View>
  );
}
