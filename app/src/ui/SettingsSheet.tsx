// Réglages, ouvert par le disque de l'accueil : les applis suivies, la limite du jour, les autorisations, et
// « Comment ça marche ». Mes applis, Autorisations et Comment ça marche s'ouvrent par-dessus et ramènent ici. Les outils de test restent au bout,
// tant qu'ils existent (DEV_TOOLS).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { guardAvailable } from '@/guard';
import { grantedCount, usePermissions } from '@/guard/usePermissions';
import { LIMITS, setLimit, useSettings } from '@/kingdom/settings';
import { DEV_TOOLS } from './DevMenu';
import { Choices, IconButton, ListRow, SecondaryButton, SectionLabel, Sheet, SheetHead, T } from './kit';
import { minutes, plural } from './words';

export function SettingsSheet({ onApps, onPerms, onHow, onDev, onClose, onHeight }: {
  onApps: () => void;
  onPerms: () => void;
  onHow: () => void;
  onDev: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const settings = useSettings();
  const { perms } = usePermissions();
  const n = settings.apps.length;
  const granted = grantedCount(perms);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead icon="reglages" title="Réglages" right={<IconButton glyph="close" label="Fermer" onPress={onClose} />} />
        <ListRow
          icon="applis"
          title="Mes applis"
          sub={n ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}` : 'Aucune appli choisie'}
          subTone={n ? 'dim' : 'loss'}
          onPress={onApps}
        />
        <SectionLabel>Limite du jour</SectionLabel>
        <Choices options={LIMITS.map((l) => ({ value: l, label: minutes(l) }))} value={settings.limit} onChange={setLimit} />
        <T v="caption" tone="dim">Au-delà, une calamité approche de ta cité.</T>
        {guardAvailable && (
          <ListRow
            icon="cadenas"
            title="Autorisations"
            sub={perms ? `${granted} sur 3 accordées` : ' '}
            subTone={perms && granted < 3 ? 'loss' : 'dim'}
            onPress={onPerms}
          />
        )}
        <ListRow icon="tour" title="Comment ça marche" sub="Le temps, le focus, le scroll" onPress={onHow} />
        {DEV_TOOLS && <SecondaryButton label="Outils de test" onPress={onDev} />}
      </Sheet>
    </View>
  );
}
