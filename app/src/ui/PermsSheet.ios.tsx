// Autorisations, sur iPhone : Temps d'écran et les notifications (rien à accorder pour bloquer, l'écran de
// blocage est celui d'Apple). Toucher une rangée ouvre la fenêtre d'iOS ; la rangée se relit quand elle se
// ferme. Le badge dit « Continuer » et pas « Autoriser » : c'est la fenêtre d'Apple qui demande (règle 5.1.1).
// Au premier lancement (`onNext`), pas de croix : « Continuer » mène à la première maison, même s'il en manque.

import { StyleSheet, View } from 'react-native';
import { askNotifications, openUsageAccess } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { t } from '@/i18n';
import { Badge, IconName, ListRow, PrimaryButton, Sheet, SheetHead } from './kit';

const ITEMS = [
  { key: 'usage', icon: 'temps', title: 'perms.screenTime', why: 'perms.screenTimeWhy' },
  { key: 'notifications', icon: 'cloche', title: 'perms.notifs', why: 'perms.notifsWhy' },
] as const satisfies readonly { key: 'usage' | 'notifications'; icon: IconName; title: string; why: string }[];

export function PermsSheet({ onClose, onNext, onHeight }: {
  onClose: () => void;
  onNext?: () => void;
  onHeight?: (h: number) => void;
}) {

  const { perms, refresh } = usePermissions();
  // `overlay` est toujours vrai sur iPhone : trois sur trois, c'est tout.
  const all = grantedCount(perms) === 3;

  const ask = (key: 'usage' | 'notifications') => {
    const open = key === 'usage' ? openUsageAccess() : askNotifications();
    void open.then(refresh, refresh);
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          label={t('perms.title')}
          onBack={onNext ? undefined : onClose}
          sub={all ? t('perms.allSet') : t('perms.need')}
        />
        {ITEMS.map((it) => {
          const on = perms?.[it.key] ?? false;
          return (
            <ListRow
              key={it.key}
              icon={it.icon}
              title={t(it.title)}
              sub={t(it.why)}
              subLines={4}
              onPress={on || !perms ? undefined : () => ask(it.key)}
              right={perms ? <Badge icon={on ? 'coche' : undefined} text={on ? t('perms.allowed') : t('action.continue')} tone={on ? 'gain' : 'neutral'} /> : null}
            />
          );
        })}
        {onNext && <PrimaryButton label={t('action.continue')} sub={all ? undefined : t('perms.later')} onPress={onNext} />}
      </Sheet>
    </View>
  );
}
