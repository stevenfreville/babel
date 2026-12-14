// Le premier lancement (lot 3 de docs/pret-a-sortir.md, choix de Steven le 8 décembre) : d'abord la promesse,
// en plein écran sur la cité vivante, puis chaque étape dans un tiroir du kit, la cité au-dessus (Mes applis,
// la limite, les autorisations), et enfin la première maison à poser, avec un focus de 25 min proposé.
// Ici : la promesse, et le petit tiroir de la limite. Mes applis et Autorisations sont les mêmes que dans
// Réglages, avec « Continuer » à la place de la flèche.

import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LIMITS, setLimit, useSettings } from '@/kingdom/settings';
import { t } from '@/i18n';
import { Choices, PrimaryButton, Scrim, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { minutesShort } from './words';

/** La promesse : le nom, le concept en une phrase, ce que le scroll risque, « Commencer ». Rien d'autre sur la cité. */
export function PromiseView({ onStart }: { onStart: () => void }) {
  const insets = useSafeAreaInsets();
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Scrim top={0.4} bottom={0.6} />
      <View style={[s.top, { top: insets.top + space.xxl }]} pointerEvents="none" accessibilityRole="header">
        <T v="display" onCity center>Calamity</T>
        <View style={s.rules}>
          <T v="title" onCity center>{t('intro.rule1')}</T>
          <T v="title" onCity center>{t('intro.rule2')}</T>
        </View>
      </View>
      <View style={[s.bottom, { bottom: insets.bottom + space.xl }]}>
        <PrimaryButton label={t('intro.start')} large onPress={onStart} />
      </View>
    </View>
  );
}

/** La limite du jour, la seule question du premier lancement qui ne soit pas une liste. */
export function LimitSheet({ onNext, onHeight }: { onNext: () => void; onHeight?: (h: number) => void }) {
  const { limit } = useSettings();
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead title={t('limit.title')} sub={t('limit.sub')} />
        <Choices options={LIMITS.map((l) => ({ value: l, label: minutesShort(l) }))} value={limit} onChange={setLimit} />
        <T v="caption" tone="dim" center>{t('limit.past')}</T>
        <PrimaryButton label={t('action.continue')} onPress={onNext} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.xl, right: space.xl, gap: space.md },
  rules: { gap: space.sm },
  bottom: { position: 'absolute', left: space.xl, right: space.xl },
});
