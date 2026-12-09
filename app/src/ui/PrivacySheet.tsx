// « Confidentialité », ouvert depuis Réglages (lot 4) : ce qui reste sur le téléphone, ce qui part, et
// l'interrupteur des statistiques anonymes (stats.ts). Court exprès : la politique complète est sur le site
// (site/public/confidentialite.html, lien aussi dans la fiche du store).

import { Linking, StyleSheet, View } from 'react-native';
import { setStatsOn, useSettings } from '@/kingdom/settings';
import { statsOptIn } from '@/stats';
import { lang, t } from '@/i18n';
import { Check, ListRow, SecondaryButton, Sheet, SheetHead, T } from './kit';

/** La politique complète, sur le site de Calamity (calamityapp.com, Firebase Hosting, projet calamity-cite), dans la langue de l'appli. */
export const PRIVACY_URL = { en: 'https://calamityapp.com/privacy', fr: 'https://calamityapp.com/confidentialite' } as const;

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
        <SheetHead label={t('privacy.title')} onClose={onClose} closeLabel={t('action.backToSettings')} />
        <ListRow icon="cadenas" title={t('privacy.stays')} sub={t('privacy.staysSub')} />
        <ListRow
          icon="loupe"
          title={t('privacy.stats')}
          sub={t('privacy.statsSub')}
          right={<Check on={on} />}
          selected={on}
          onPress={toggle}
          accessibilityLabel={t('a11y.onOff', t('privacy.stats'), on)}
        />
        <T v="caption" tone="dim" center>{t('privacy.feedback')}</T>
        <SecondaryButton label={t('privacy.readAll')} onPress={() => void Linking.openURL(PRIVACY_URL[lang()])} />
      </Sheet>
    </View>
  );
}
