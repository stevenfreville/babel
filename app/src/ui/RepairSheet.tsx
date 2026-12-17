// Réparer la cité : tout ce qui est abîmé ou en ruines se relève d'un coup (repairAll), sans matériau. Le blocage dure ce
// temps-là, écrit sous le bouton. La barre ne se montre que si un « Bloquer 1 h » n'a pas suffi : son avancée reste.
// On y arrive par Bâtir (son premier choix après une calamité) ou par la carte de la calamité ; la flèche du coin mène
// à Bâtir.

import { StyleSheet, View } from 'react-native';
import { Kingdom, repairsWork, sessionMinutes } from '@/rules';
import { t } from '@/i18n';
import { Amount, PrimaryButton, Progress, Sheet, SheetHead, T } from './kit';
import { focusNum, minutes } from './words';

export function RepairSheet({ kingdom, onStart, onClose, onHeight }: {
  kingdom: Kingdom;
  onStart: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const { left, total } = repairsWork(kingdom);
  if (left <= 0) return null;
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          onBack={onClose}
          icon="solidite"
          ring="primary"
          title={t('repair.city')}
          sub={(
            <View accessible accessibilityLabel={t('focus.leftSaid', minutes(left))}>
              <Amount icon="temps" text={focusNum(left)} />
            </View>
          )}
        />
        {left < total - 1e-6 && <Progress value={1 - left / total} />}
        <T v="caption" tone="dim" center style={s.hint}>{t('will.repairs')}</T>
        <PrimaryButton label={t('action.startFocus')} sub={minutes(sessionMinutes(left))} onPress={onStart} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  hint: { minHeight: 20 },
});
