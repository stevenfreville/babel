// Déplacer un bâtiment, depuis sa fiche : gratuit, et il garde tout (son état, ses dégâts, sa réparation en cours).
// Comme la pose d'un chantier : la petite pilule en haut, la grille dorée dans la cité. Le bâtiment est soulevé,
// son fantôme part de sa place actuelle ; on touche un endroit libre, puis « Poser ici ». Comme pour la pose, la ligne dit
// ce que l'endroit change : les maisons embellies, ou le niveau de la maison.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Kingdom, building } from '@/rules';
import type { Band } from '@/city/godot';
import { t } from '@/i18n';
import { PrimaryButton, Sheet, SheetHead, T, TopBar } from './kit';
import { space } from './theme';
import type { Pick } from './PlaceSheet';
import { buildingIcon, buildingName, placeErrorText, spotText } from './words';

export function MoveSheet({ kingdom, id, pick, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  id: number;
  /** l'endroit touché ; null tant qu'on n'a rien touché (le fantôme est encore à sa place) */
  pick: Pick | null;
  onBack: () => void;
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
  if (!b) return null;
  const moved = pick != null && (pick.i !== b.i || pick.j !== b.j);
  const canGo = moved && pick.err === null;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={t('place.tapTile')}
        icon="case"
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead onBack={onBack} icon={buildingIcon(b.type)} title={buildingName(b.type)} />
        <T v="caption" tone={pick?.err ? 'loss' : 'dim'} center style={s.hint}>
          {pick?.err ? placeErrorText(pick.err) : (moved && spotText(kingdom, b.type, pick.i, pick.j, id)) || t('move.free')}
        </T>
        <PrimaryButton label={t('action.placeHere')} disabled={!canGo} onPress={onConfirm} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  hint: { minHeight: 20 },
});
