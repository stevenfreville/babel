// Améliorer un bâtiment sur place : on l'a touché dans la cité (ou sa tuile dans Bâtir), la caméra est
// venue sur lui. Ce qu'il devient, ce que ça coûte (la différence), puis « Améliorer » qui lance le blocage, pour
// le temps du chantier (écrit sous le bouton), ou « Plus tard » (le chantier attend dans la file).
// La toute première amélioration : une bulle dit qu'on ne paie que la différence (useFirstTime).
// Un atelier ne change pas de forme : il prend un niveau (« Niveau 2 »), et sa première bulle dit ce que vaut un niveau.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, Kingdom, TIERS, building, levelOf, missing, sessionMinutes, upgradeError, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { t } from '@/i18n';
import { ActionRow, CostLine, GainLine, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, buildingName, minutes, storeHint, theName } from './words';

export function UpgradeSheet({ kingdom, id, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  /** vrai : le blocage part tout de suite, pour le temps du chantier ; faux : « Plus tard », il attend dans la file */
  onConfirm: (now: boolean) => void;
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
  // Un atelier : le même bâtiment, un niveau de plus. La fiche est à lui tant qu'elle est ouverte (key = son id).
  const level = up?.level && b ? levelOf(b) + 1 : null;
  const firstUp = useFirstTime(level ? 'niveau' : 'amelioration', !error);
  // Le blocage dure le temps de l'amélioration : elle passe devant les chantiers qui attendent.
  const length = sessionMinutes(up?.focusMin ?? 0);

  const gain = buildGain(to, from);
  const lack = up ? missing(kingdom, up.cost) : {};
  const tier = BUILDINGS[to].tier;
  const top = error === 'locked' ? t('upgrade.lockedTop', tier, TIERS[tier]!.pop) : t('upgrade.top', from);

  let hint: string;
  let hintLoss = false;
  if (error === 'cost') {
    hint = (up && storeHint(kingdom, up.cost)) ?? t('upgrade.noMaterials');
    hintLoss = true;
  } else if (error === 'queueFull') {
    hint = t('queue.full');
    hintLoss = true;
  } else if (error === 'locked') {
    hint = t('upgrade.needResidents');
  } else if (error) {
    hint = t('upgrade.cannot');
    hintLoss = true;
  } else {
    // Une ligne, sans chiffre : la durée est sous le bouton.
    hint = t('will.finish', theName(to), to, 'ready');
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        icon={buildingIcon(from)}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        {/* Ce qu'il devient, dans l'anneau en pointillés des améliorations de Bâtir. */}
        <SheetHead
          onBack={onBack}
          icon={buildingIcon(to)}
          ring="dashed"
          title={level ? t('name.level', level) : buildingName(to)}
          sub={(
            <>
              {up && <CostLine cost={up.cost} lack={lack} focusMin={up.focusMin} />}
              <GainLine gain={gain} />
            </>
          )}
        />

        {!error && firstUp && <Tip icon="batir" text={t(level ? 'upgrade.levelTip' : 'upgrade.tip')} />}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center>{hint}</T>
        {/* Impossible pour l'instant : la ligne au-dessus dit pourquoi, on sort par la flèche. */}
        {!error && (
          <ActionRow
            secondary={{ label: t('action.later'), onPress: () => onConfirm(false) }}
            primary={{ label: t('action.upgrade'), sub: t('action.blocksFor', minutes(length)), onPress: () => onConfirm(true) }}
          />
        )}
      </Sheet>
    </View>
  );
}
