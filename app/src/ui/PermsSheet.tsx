// Autorisations : une rangée par autorisation, ce qu'elle permet en une phrase. Toucher une rangée ouvre
// le bon réglage d'Android ; en revenant, la rangée passe à « Accordée » toute seule (usePermissions).
// Au premier lancement (`onNext`), pas de flèche : « Continuer » mène à la première maison, même s'il en manque.

import { StyleSheet, View } from 'react-native';
import { askNotifications, openOverlay, openUsageAccess, Permissions } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { t } from '@/i18n';
import { Badge, IconName, ListRow, PrimaryButton, Sheet, SheetHead } from './kit';

const ITEMS = [
  { key: 'usage', icon: 'temps', title: 'perms.usage', why: 'perms.usageWhy' },
  { key: 'overlay', icon: 'applis', title: 'perms.overlay', why: 'perms.overlayWhy' },
  { key: 'notifications', icon: 'cloche', title: 'perms.notifs', why: 'perms.notifsWhy' },
] as const satisfies readonly { key: keyof Permissions; icon: IconName; title: string; why: string }[];

export function PermsSheet({ onClose, onNext, onHeight }: {
  onClose: () => void;
  onNext?: () => void;
  onHeight?: (h: number) => void;
}) {

  const { perms, refresh } = usePermissions();
  const all = grantedCount(perms) === 3;

  const ask = (key: keyof Permissions) => {
    if (key === 'usage') openUsageAccess();
    else if (key === 'overlay') openOverlay();
    else void askNotifications().then(refresh);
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
              right={perms ? <Badge icon={on ? 'coche' : undefined} text={on ? t('perms.allowed') : t('perms.allow')} tone={on ? 'gain' : 'neutral'} /> : null}
            />
          );
        })}
        {onNext && <PrimaryButton label={t('action.continue')} sub={all ? undefined : t('perms.later')} onPress={onNext} />}
      </Sheet>
    </View>
  );
}
