// « Confidentialité », ouvert depuis Réglages (lot 4) : ce qui reste sur le téléphone, ce qui part, et
// l'interrupteur des statistiques anonymes (stats.ts). Court exprès : la politique complète viendra avec la
// fiche du store (lot 7).

import { StyleSheet, View } from 'react-native';
import { setStatsOn, useSettings } from '@/kingdom/settings';
import { statsOptIn } from '@/stats';
import { Check, ListRow, Sheet, SheetHead, T } from './kit';

export function PrivacySheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const { noStats } = useSettings();
  const on = !noStats;
  const toggle = () => {
    setStatsOn(!on);
    statsOptIn(!on);
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Confidentialité" onClose={onClose} closeLabel="Revenir aux réglages" />
        <ListRow icon="cadenas" title="Reste sur ton téléphone" sub="Ta cité, tes applis suivies, ton temps d’écran." />
        <ListRow
          icon="loupe"
          title="Statistiques anonymes"
          sub="Ce que tu fais dans le jeu et les plantages, sans ton nom, pour améliorer Calamity."
          right={<Check on={on} />}
          selected={on}
          onPress={toggle}
          accessibilityLabel={`Statistiques anonymes, ${on ? 'allumées' : 'coupées'}`}
        />
        <T v="caption" tone="dim" center>Ton avis ne part que si tu l’envoies.</T>
      </Sheet>
    </View>
  );
}
