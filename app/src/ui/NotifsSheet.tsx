// Les notifications, ouvertes depuis Réglages (lot 4) : chaque type s'allume ou se coupe d'un toucher.
// Couper ne change rien au jeu : la calamité passe quand même, on ne la voit qu'en ouvrant l'appli.
// Le natif lit les types coupés dans les réglages de l'orage (`quiet`, guard/storm.ts).

import { StyleSheet, View } from 'react-native';
import { askNotifications } from '@/guard';
import { usePermissions } from '@/guard/usePermissions';
import { NotifKind, setNotif, useSettings } from '@/kingdom/settings';
import { Check, IconName, ListRow, Sheet, SheetHead } from './kit';

const KINDS: { kind: NotifKind; icon: IconName; title: string; sub: string }[] = [
  { kind: 'calamites', icon: 'calamite', title: 'Les calamités', sub: 'Quand une calamité approche, puis quand elle frappe' },
  { kind: 'signes', icon: 'menace', title: 'Les signes', sub: 'Sans bruit, quand quelque chose se lève à l’horizon' },
  { kind: 'chantiers', icon: 'chantier', title: 'Les chantiers finis', sub: 'Quand un focus finit, appli fermée' },
];

export function NotifsSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const { quiet = [] } = useSettings();
  const { perms, refresh } = usePermissions();
  const refused = perms != null && !perms.notifications;

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Notifications" onClose={onClose} closeLabel="Revenir aux réglages" />
        {refused && (
          <ListRow
            icon="cloche"
            title="Notifications refusées"
            sub="Touche pour les autoriser, sinon rien n’arrive."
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
              title={k.title}
              sub={k.sub}
              right={<Check on={on} />}
              selected={on}
              onPress={() => setNotif(k.kind, !on)}
              accessibilityLabel={`${k.title}, ${on ? 'allumées' : 'coupées'}`}
            />
          );
        })}
      </Sheet>
    </View>
  );
}
