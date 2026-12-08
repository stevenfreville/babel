// Autorisations : une rangée par autorisation, ce qu'elle permet en une phrase. Toucher une rangée ouvre
// le bon réglage d'Android ; en revenant, la rangée passe à « Accordée » toute seule (usePermissions).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { askNotifications, openOverlay, openUsageAccess, Permissions } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { Badge, IconButton, IconName, ListRow, Sheet, SheetHead } from './kit';

const ITEMS: { key: keyof Permissions; icon: IconName; title: string; why: string }[] = [
  { key: 'usage', icon: 'temps', title: 'Accès à l’usage', why: 'Pour compter le temps passé sur tes applis.' },
  {
    key: 'overlay', icon: 'applis', title: 'Par-dessus les applis',
    why: 'Pour te ramener à ta cité si tu ouvres une appli bloquée pendant un focus.',
  },
  { key: 'notifications', icon: 'cloche', title: 'Notifications', why: 'Pour les calamités qui approchent et tes chantiers finis.' },
];

export function PermsSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const { perms, refresh } = usePermissions();
  const all = grantedCount(perms) === 3;

  const ask = (key: keyof Permissions) => {
    if (key === 'usage') openUsageAccess();
    else if (key === 'overlay') openOverlay();
    else void askNotifications().then(refresh);
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead
          icon="cadenas"
          title="Autorisations"
          sub={all ? 'Tout est en place.' : 'Calamity en a besoin pour compter et bloquer tes applis.'}
          right={<IconButton glyph="close" label="Fermer" onPress={onClose} />}
        />
        {ITEMS.map((it) => {
          const on = perms?.[it.key] ?? false;
          return (
            <ListRow
              key={it.key}
              icon={it.icon}
              title={it.title}
              sub={it.why}
              onPress={on || !perms ? undefined : () => ask(it.key)}
              right={perms ? <Badge icon={on ? 'coche' : undefined} text={on ? 'Accordée' : 'Autoriser'} tone={on ? 'gain' : 'neutral'} /> : null}
            />
          );
        })}
      </Sheet>
    </View>
  );
}
