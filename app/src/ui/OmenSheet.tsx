// Le panneau du présage (docs/calamites.md, « Les écrans ») : un panneau du bas, la cité visible au-dessus avec
// la masse sombre qui avance. Il s'ouvre quand on touche la petite pilule de la calamité, et tout seul à
// l'ouverture de l'appli pendant le présage. « Bloquer 1 h » lance un focus d'une heure : les applis se
// bloquent et la calamité s'éloigne jusqu'à minuit (avant la limite, il l'arrête seulement en chemin). Jamais son nom : on ne sait laquelle c'est qu'une fois qu'elle a frappé.
// Le tout premier présage : une bulle dit que le scroll la rapproche et que le focus l'éloigne (useFirstTime).

import { useEffect } from 'react';
import { StyleSheet, View } from 'react-native';
import type { MenacePhase } from '@/rules';
import { useFirstTime } from '@/kingdom/settings';
import { track } from '@/stats';
import { t } from '@/i18n';
import { PrimaryButton, Sheet, SheetHead, Tip } from './kit';
import { minutes } from './words';

/** Ce que disent la petite pilule et le panneau, selon la phase : avant la première frappe, puis après. */
export function omenTitle(phase: MenacePhase): string {
  return phase === 'frappe' ? t('omen.lingers') : t('omen.coming');
}

export function OmenSheet({ phase, strikeIn, onBlock, onClose, onHeight }: {
  phase: MenacePhase;
  /** minutes d'applis avant la prochaine frappe */
  strikeIn: number;
  onBlock: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const firstOmen = useFirstTime('presage');
  // Un présage vu (statistiques, lot 4) : une fois par ouverture du panneau.
  useEffect(() => {
    track('omen_seen', { phase });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          onBack={onClose}
          backLabel={t('action.later')}
          icon="calamite"
          ring="loss"
          title={omenTitle(phase)}
          sub={t('omen.sub', minutes(strikeIn), phase === 'frappe')}
        />
        {firstOmen && <Tip icon="menace" text={t('omen.tip')} />}
        <PrimaryButton label={t('action.block')} sub={phase === 'approche' ? t('omen.holds') : t('omen.turnsAway')} onPress={onBlock} />
      </Sheet>
    </View>
  );
}
