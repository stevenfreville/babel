// Mes applis, sur iPhone. iOS ne donne pas la liste des applis : une rangée ouvre le sélecteur d'Apple, qui
// demande d'abord Temps d'écran s'il n'est pas encore accordé (iOS 26 refuse le sélecteur sans). Le choix
// revient en jetons d'Apple, sans nom : on les compte. Comme sur Android (AppsSheet.tsx), un changement ne
// compte qu'à partir de demain, sauf pendant la mise en place (kingdom/tomorrow.ts).
// Au premier lancement (`onNext`), pas de croix : « Continuer » mène à l'étape suivante.

import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { openUsageAccess, permissions, pickApps } from '@/guard';
import { appsTomorrow, setApps, useSettings } from '@/kingdom/settings';
import { t } from '@/i18n';
import { ListRow, PrimaryButton, Sheet, SheetHead } from './kit';

export function AppsSheet({ onClose, onNext }: { onClose: () => void; onNext?: () => void }) {
  const settings = useSettings();
  const [busy, setBusy] = useState(false);

  const tomorrow = appsTomorrow(settings);
  const n = tomorrow.length;
  const changed = settings.next?.apps !== undefined;

  const choose = async () => {
    setBusy(true);
    try {
      if (!(await permissions()).usage) {
        await openUsageAccess();
        if (!(await permissions()).usage) return;
      }
      const ids = await pickApps(tomorrow.map((a) => a.pkg));
      setApps(ids.map((pkg) => ({ pkg, name: '' })));
    } catch (e) {
      console.warn('Sélecteur des applis', e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet>
        <SheetHead
          label={t('settings.myApps')}
          onClose={onNext ? undefined : onClose}
          sub={t('apps.sub')}
        />
        <ListRow
          icon="applis"
          title={t('apps.pick')}
          sub={t('apps.count', n, changed)}
          subTone={changed ? 'accent' : 'dim'}
          onPress={busy ? undefined : () => void choose()}
        />
        <PrimaryButton
          label={onNext ? t('action.continue') : t('action.done')}
          onPress={onNext ?? onClose}
        />
      </Sheet>
    </View>
  );
}
