// Réglages, ouvert par le disque de l'accueil : les applis suivies et la limite du jour (changées pour demain),
// les autorisations, les notifications, « Comment ça marche », « Ton avis » et « Confidentialité », chacun ouvert
// par-dessus et qui ramène ici. En bas, la version : 7 touchers dessus montrent les outils de test (toujours là dans la version de test),
// tant qu'ils existent (DEV_TOOLS).

import { useRef } from 'react';
import { StyleSheet, View } from 'react-native';
import { guardAvailable, photoAvailable, setLockCity } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { LIMITS, musicOn, setLimit, setLockCityOn, setMusicOn, setSoundsOn, showDevTools, useSettings } from '@/kingdom/settings';
import { PLUS_FOR_SALE, openPlusManage, usePlus } from '@/plus';
import { appVersion } from '@/stats';
import { dayMonth, t } from '@/i18n';
import { DEV_TOOLS } from './DevMenu';
import { Check, Choices, ListRow, SecondaryButton, SectionLabel, Sheet, SheetHead, T } from './kit';
import { minutes, minutesShort } from './words';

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
  let appsSub = n ? t('apps.tracked', n) : t('settings.noApps');
  if (nextApps !== undefined) appsSub += t('settings.appsTomorrow', nextApps);
  const granted = grantedCount(perms);
  const notifsOn = NOTIF_KINDS - (settings.quiet?.length ?? 0);
  let notifsSub = t('settings.notifsSome', notifsOn, NOTIF_KINDS);
  if (notifsOn === NOTIF_KINDS) notifsSub = t('settings.notifsAll');
  else if (notifsOn === 0) notifsSub = t('settings.notifsNone');
  const plus = usePlus();
  let plusSub = t('settings.plusSub');
  if (plus.on) {
    const end = plus.cache?.trialEnd;
    plusSub = end ? t('settings.plusTrial', dayMonth(end)) : t('settings.plusOn');
  }
  const music = musicOn(settings);
  const taps = useRef(0);
  const onVersion = () => {
    taps.current += 1;
    if (taps.current >= DEV_TAPS) showDevTools();
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label={t('settings.title')} onBack={onClose} backLabel={t('settings.close')} />
        <ListRow
          icon="applis"
          title={t('settings.myApps')}
          sub={appsSub}
          subTone={n || nextApps ? 'dim' : 'loss'}
          onPress={onApps}
        />
        <SectionLabel>{t('settings.limit')}</SectionLabel>
        <Choices
          options={LIMITS.map((l) => ({ value: l, label: minutesShort(l) }))}
          value={nextLimit ?? settings.limit}
          onChange={setLimit}
        />
        <T v="caption" tone={nextLimit !== undefined ? 'accent' : 'dim'} center>
          {nextLimit !== undefined
            ? t('settings.limitTomorrow', minutes(nextLimit), minutes(settings.limit))
            : t('limit.past')}
        </T>
        {guardAvailable && (
          <ListRow
            icon="cadenas"
            title={t('perms.title')}
            sub={perms ? t('settings.permsSub', granted) : ' '}
            subTone={perms && granted < 3 ? 'loss' : 'dim'}
            onPress={onPerms}
          />
        )}
        <ListRow icon="cloche" title={t('notifs.title')} sub={notifsSub} subTone={notifsOn === 0 ? 'loss' : 'dim'} onPress={onNotifs} />
        <ListRow
          icon="son"
          title={t('settings.sounds')}
          sub={t('settings.soundsSub')}
          right={<Check on={!settings.mute} />}
          selected={!settings.mute}
          onPress={() => setSoundsOn(!!settings.mute)}
          accessibilityLabel={t('settings.soundsSaid', !settings.mute)}
        />
        <ListRow
          icon="musique"
          title={t('settings.music')}
          sub={t('settings.musicSub')}
          right={<Check on={music} />}
          selected={music}
          onPress={() => setMusicOn(!music)}
          accessibilityLabel={t('settings.musicSaid', music)}
        />
        {photoAvailable && (
          <ListRow
            icon="zone"
            title={t('settings.lock')}
            sub={t('settings.lockSub')}
            right={<Check on={!!settings.lockCity} />}
            selected={!!settings.lockCity}
            onPress={() => {
              const on = !settings.lockCity;
              setLockCityOn(on);
              setLockCity(on).catch((e) => console.warn('Écran verrouillé non changé', e));
            }}
            accessibilityLabel={t('settings.lockSaid', !!settings.lockCity)}
          />
        )}
        {(PLUS_FOR_SALE || plus.on) && (
          <ListRow icon="palais" title="Calamity+" sub={plusSub} subTone={plus.on ? 'accent' : 'dim'} onPress={onPlus} />
        )}
        {/* La résiliation en ligne, à portée de main (obligatoire en France) : pour un abonnement, pas l'achat à vie. */}
        {plus.cache?.active && plus.cache.plan !== 'lifetime' && (
          <ListRow icon="fermer" title={t('settings.cancelPlus')} sub={t('settings.inPlay')} onPress={openPlusManage} />
        )}
        <ListRow icon="tour" title={t('how.title')} sub={t('settings.howSub')} onPress={onHow} />
        <ListRow icon="population" title={t('feedback.title')} sub={t('settings.feedbackSub')} onPress={onFeedback} />
        <ListRow icon="solidite" title={t('privacy.title')} sub={t('settings.privacySub')} onPress={onPrivacy} />
        {DEV_TOOLS && (__DEV__ || settings.devTools) && <SecondaryButton label={t('settings.devTools')} onPress={onDev} />}
        <T v="caption" tone="dim" center onPress={onVersion} suppressHighlighting accessibilityRole="text">
          {`Calamity ${appVersion}`}
        </T>
      </Sheet>
    </View>
  );
}
