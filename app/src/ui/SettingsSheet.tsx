// Réglages, ouvert par le disque de l'accueil : les applis suivies, la limite du jour, les autorisations, les
// notifications, « Comment ça marche », « Ton avis » et « Confidentialité », chacun ouvert par-dessus et qui ramène
// ici. En bas, la version : 7 touchers dessus montrent les outils de test (toujours là dans la version de test),
// tant qu'ils existent (DEV_TOOLS).

import { useRef } from 'react';
import { StyleSheet, View } from 'react-native';
import { guardAvailable } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { LIMITS, setLimit, showDevTools, useSettings } from '@/kingdom/settings';
import { appVersion } from '@/stats';
import { DEV_TOOLS } from './DevMenu';
import { Choices, ListRow, SecondaryButton, SectionLabel, Sheet, SheetHead, T } from './kit';
import { minutes, plural } from './words';

/** Les touchers sur la version qui montrent les outils de test. */
const DEV_TAPS = 7;
/** les types de notification (settings.ts, NotifKind) */
const NOTIF_KINDS = 3;

export function SettingsSheet({ onApps, onPerms, onNotifs, onHow, onFeedback, onPrivacy, onDev, onClose, onHeight }: {
  onApps: () => void;
  onPerms: () => void;
  onNotifs: () => void;
  onHow: () => void;
  onFeedback: () => void;
  onPrivacy: () => void;
  onDev: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const settings = useSettings();
  const { perms } = usePermissions();
  const n = settings.apps.length;
  const granted = grantedCount(perms);
  const notifsOn = NOTIF_KINDS - (settings.quiet?.length ?? 0);
  let notifsSub = `${notifsOn} sur ${NOTIF_KINDS} allumées`;
  if (notifsOn === NOTIF_KINDS) notifsSub = 'Toutes allumées';
  else if (notifsOn === 0) notifsSub = 'Toutes coupées';
  const taps = useRef(0);
  const onVersion = () => {
    taps.current += 1;
    if (taps.current >= DEV_TAPS) showDevTools();
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Réglages" onClose={onClose} closeLabel="Fermer les réglages" />
        <ListRow
          icon="applis"
          title="Mes applis"
          sub={n ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}` : 'Aucune appli choisie'}
          subTone={n ? 'dim' : 'loss'}
          onPress={onApps}
        />
        <SectionLabel>Limite du jour</SectionLabel>
        <Choices options={LIMITS.map((l) => ({ value: l, label: minutes(l) }))} value={settings.limit} onChange={setLimit} />
        <T v="caption" tone="dim" center>Au-delà, une calamité approche de ta cité.</T>
        {guardAvailable && (
          <ListRow
            icon="cadenas"
            title="Autorisations"
            sub={perms ? `${granted} sur 3 accordées` : ' '}
            subTone={perms && granted < 3 ? 'loss' : 'dim'}
            onPress={onPerms}
          />
        )}
        <ListRow icon="cloche" title="Notifications" sub={notifsSub} subTone={notifsOn === 0 ? 'loss' : 'dim'} onPress={onNotifs} />
        <ListRow icon="tour" title="Comment ça marche" sub="Le temps, le focus, le scroll" onPress={onHow} />
        <ListRow icon="population" title="Ton avis" sub="Ce qui te plaît, ce qui te gêne" onPress={onFeedback} />
        <ListRow icon="solidite" title="Confidentialité" sub="Ta cité et tes applis restent chez toi" onPress={onPrivacy} />
        {DEV_TOOLS && (__DEV__ || settings.devTools) && <SecondaryButton label="Outils de test" onPress={onDev} />}
        <T v="caption" tone="dim" center onPress={onVersion} suppressHighlighting accessibilityRole="text">
          {`Calamity ${appVersion}`}
        </T>
      </Sheet>
    </View>
  );
}
