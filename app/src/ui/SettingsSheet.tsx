// Réglages, ouvert par le disque de l'accueil : les applis suivies et la limite du jour (changées pour demain),
// les autorisations, les notifications, « Comment ça marche », « Ton avis » et « Confidentialité », chacun ouvert
// par-dessus et qui ramène ici. En bas, la version : 7 touchers dessus montrent les outils de test (toujours là dans la version de test),
// tant qu'ils existent (DEV_TOOLS).

import { useRef } from 'react';
import { StyleSheet, View } from 'react-native';
import { guardAvailable, photoAvailable, setLockCity } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { LIMITS, setLimit, setLockCityOn, showDevTools, useSettings } from '@/kingdom/settings';
import { PLUS_FOR_SALE, openPlusManage, usePlus } from '@/plus';
import { appVersion } from '@/stats';
import { DEV_TOOLS } from './DevMenu';
import { Check, Choices, ListRow, SecondaryButton, SectionLabel, Sheet, SheetHead, T } from './kit';
import { minutes, plural } from './words';

/** Les touchers sur la version qui montrent les outils de test. */
const DEV_TAPS = 7;
/** les types de notification (settings.ts, NotifKind) */
const NOTIF_KINDS = 3;

export function SettingsSheet({ onApps, onPerms, onNotifs, onHow, onFeedback, onPrivacy, onPlus, onDev, onClose, onHeight }: {
  onApps: () => void;
  onPerms: () => void;
  onNotifs: () => void;
  onHow: () => void;
  onFeedback: () => void;
  onPrivacy: () => void;
  /** l'offre de Calamity+, ou son état pour un abonné */
  onPlus: () => void;
  onDev: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const settings = useSettings();
  const { perms } = usePermissions();
  const n = settings.apps.length;
  // La limite et les applis ne changent qu'à minuit (kingdom/tomorrow.ts) : on montre le choix de demain.
  const nextLimit = settings.next?.limit;
  const nextApps = settings.next?.apps?.length;
  let appsSub = n ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}` : 'Aucune appli choisie';
  if (nextApps !== undefined) appsSub += `, ${nextApps} dès demain`;
  const granted = grantedCount(perms);
  const notifsOn = NOTIF_KINDS - (settings.quiet?.length ?? 0);
  let notifsSub = `${notifsOn} sur ${NOTIF_KINDS} allumées`;
  if (notifsOn === NOTIF_KINDS) notifsSub = 'Toutes allumées';
  else if (notifsOn === 0) notifsSub = 'Toutes coupées';
  const plus = usePlus();
  let plusSub = 'Les joyaux et le style de ta cité';
  if (plus.on) {
    const end = plus.cache?.trialEnd;
    plusSub = end ? `Essai jusqu’au ${new Date(end).toLocaleDateString('fr-FR', { day: 'numeric', month: 'long' })}` : 'Ouvert';
  }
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
          sub={appsSub}
          subTone={n || nextApps ? 'dim' : 'loss'}
          onPress={onApps}
        />
        <SectionLabel>Limite du jour</SectionLabel>
        <Choices
          options={LIMITS.map((l) => ({ value: l, label: minutes(l) }))}
          value={nextLimit ?? settings.limit}
          onChange={setLimit}
        />
        <T v="caption" tone={nextLimit !== undefined ? 'accent' : 'dim'} center>
          {nextLimit !== undefined
            ? `${minutes(nextLimit)} dès demain. Aujourd’hui, ça reste ${minutes(settings.limit)}.`
            : 'Au-delà, une calamité approche de ta cité.'}
        </T>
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
        {photoAvailable && (
          <ListRow
            icon="zone"
            title="Écran verrouillé"
            sub="Ta cité en fond, à jour à chaque visite"
            right={<Check on={!!settings.lockCity} />}
            selected={!!settings.lockCity}
            onPress={() => {
              const on = !settings.lockCity;
              setLockCityOn(on);
              setLockCity(on).catch((e) => console.warn('Écran verrouillé non changé', e));
            }}
            accessibilityLabel={`Ta cité sur l’écran verrouillé, ${settings.lockCity ? 'allumé' : 'coupé'}`}
          />
        )}
        {(PLUS_FOR_SALE || plus.on) && (
          <ListRow icon="palais" title="Calamity+" sub={plusSub} subTone={plus.on ? 'accent' : 'dim'} onPress={onPlus} />
        )}
        {/* La résiliation en ligne, à portée de main (obligatoire en France) : pour un abonnement, pas l'achat à vie. */}
        {plus.cache?.active && plus.cache.plan !== 'lifetime' && (
          <ListRow icon="fermer" title="Résilier mon abonnement" sub="Dans Google Play" onPress={openPlusManage} />
        )}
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
