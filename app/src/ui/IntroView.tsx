// Le premier lancement (lot 3 de docs/pret-a-sortir.md, choix de Steven le 8 décembre) : d'abord la promesse,
// en plein écran sur la cité vivante, puis chaque étape dans un tiroir du kit, la cité au-dessus (Mes applis,
// la limite, les autorisations), et enfin la première maison à poser, avec un focus de 25 min proposé.
// Ici : la promesse, et le petit tiroir de la limite. Mes applis et Autorisations sont les mêmes que dans
// Réglages, avec « Continuer » à la place de la croix.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import { LIMITS, setLimit, useSettings } from '@/kingdom/settings';
import { Choices, PrimaryButton, Sheet, SheetHead, T } from './kit';
import { space, useColors } from './theme';
import { minutes } from './words';

/** La promesse : le nom, une phrase, « Commencer ». Rien d'autre sur la cité. */
export function PromiseView({ onStart }: { onStart: () => void }) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)']}
        locations={[0, 0.4]}
        style={StyleSheet.absoluteFill}
      />
      <LinearGradient
        pointerEvents="none"
        colors={['rgba(0,0,0,0)', c.scrimBottom]}
        locations={[0.6, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.xxl }]} pointerEvents="none" accessibilityRole="header">
        <T v="display" onCity center>Calamity</T>
        <View>
          <T v="title" onCity center>Le focus bâtit ta cité.</T>
          <T v="title" onCity center>Le scroll la détruit.</T>
        </View>
      </View>
      <View style={[s.bottom, { bottom: insets.bottom + space.xl }]}>
        <PrimaryButton label="Commencer" large onPress={onStart} />
      </View>
    </View>
  );
}

/** La limite du jour, la seule question du premier lancement qui ne soit pas une liste. */
export function LimitSheet({ onNext, onHeight }: { onNext: () => void; onHeight?: (h: number) => void }) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);
  const { limit } = useSettings();
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead icon="temps" title="Ta limite du jour" sub="Le temps d’applis que tu t’accordes chaque jour." />
        <Choices options={LIMITS.map((l) => ({ value: l, label: minutes(l) }))} value={limit} onChange={setLimit} />
        <T v="caption" tone="dim">Au-delà, une calamité approche de ta cité.</T>
        <PrimaryButton label="Continuer" onPress={onNext} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.xl, right: space.xl, gap: space.md },
  bottom: { position: 'absolute', left: space.xl, right: space.xl },
});
