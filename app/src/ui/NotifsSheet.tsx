// Les notifications, ouvertes depuis Réglages (lot 4) : chaque type s'allume ou se coupe d'un toucher.
// Couper ne change rien au jeu : la calamité passe quand même, on ne la voit qu'en ouvrant l'appli.
// Le natif lit les types coupés dans les réglages de l'orage (`quiet`, guard/storm.ts).

import { StyleSheet, View } from 'react-native';
import { askNotifications } from '@/guard';
import { usePermissions } from '@/guard/usePermissions';
import { NotifKind, setNotif, useSettings } from '@/kingdom/settings';
import { t } from '@/i18n';
import { Check, IconName, ListRow, Sheet, SheetHead } from './kit';

const KINDS = [
  { kind: 'calamites', icon: 'calamite', title: 'notifs.calamities', sub: 'notifs.calamitiesSub' },
  { kind: 'signes', icon: 'menace', title: 'notifs.signs', sub: 'notifs.signsSub' },
  { kind: 'chantiers', icon: 'chantier', title: 'notifs.builds', sub: 'notifs.buildsSub' },
] as const satisfies readonly { kind: NotifKind; icon: IconName; title: string; sub: string }[];

export function NotifsSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const { quiet = [] } = useSettings();
  const { perms, refresh } = usePermissions();
  const refused = perms != null && !perms.notifications;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label={t('notifs.title')} onClose={onClose} closeLabel={t('action.backToSettings')} />
        {refused && (
          <ListRow
            icon="cloche"
            title={t('notifs.refused')}
            sub={t('notifs.refusedSub')}
            subTone="loss"
            onPress={() => { askNotifications().then(refresh, refresh); }}
          />
        )}
        {KINDS.map((k) => {
          const on = !quiet.includes(k.kind);
          return (
            <ListRow
              key={k.kind}
              icon={k.icon}
              title={t(k.title)}
              sub={t(k.sub)}
              right={<Check on={on} />}
              selected={on}
              onPress={() => setNotif(k.kind, !on)}
              accessibilityLabel={t('a11y.onOff', t(k.title), on)}
            />
          );
        })}
      </Sheet>
    </View>
  );
}
