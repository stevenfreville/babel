// Mes applis : une seule liste, les applis qui attirent les calamités et qui se bloquent pendant le focus.
// Les plus utilisées de la semaine en tête (c'est là que sont les applis de scroll), celles déjà suivies avant
// tout. L'ordre est fixé à l'ouverture : une rangée ne saute pas sous le doigt quand on la coche.
// Chaque toucher est gardé tout de suite ; le bouton crème ne fait que refermer.
// Au premier lancement (`onNext`), pas de croix : « Continuer » mène à l'étape suivante.

import { useCallback, useEffect, useMemo, useState } from 'react';
import { AppState, FlatList, StyleSheet, View } from 'react-native';
import { InstalledApp, guardAvailable, installedApps, openUsageAccess } from '@/guard';
import { usePermissions } from '@/guard/usePermissions';
import { getSettings, toggleApp, useSettings } from '@/kingdom/settings';
import { Check, IconButton, ListRow, PrimaryButton, SearchField, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { minutes, plural } from './words';

/** Ce qui ne s'écrit pas pareil partout : majuscules et accents (« Télé » ≈ « tele »). */
const fold = (t: string) => t.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

function weekText(ms: number): string | undefined {
  const min = Math.round(ms / 60_000);
  return min >= 1 ? `${minutes(min)} cette semaine` : undefined;
}

/** Les suivies d'abord, puis les plus utilisées de la semaine, puis par nom. */
function order(apps: InstalledApp[]): InstalledApp[] {
  const chosen = new Set(getSettings().apps.map((a) => a.pkg));
  return [...apps].sort((a, b) =>
    Number(chosen.has(b.pkg)) - Number(chosen.has(a.pkg)) || b.weekMs - a.weekMs || a.name.localeCompare(b.name));
}

export function AppsSheet({ onClose, onNext }: { onClose: () => void; onNext?: () => void }) {
  const settings = useSettings();
  const { perms } = usePermissions();
  const [apps, setApps] = useState<InstalledApp[] | null>(null);
  const [query, setQuery] = useState('');

  const load = useCallback(() => {
    installedApps()
      .then((list) => setApps(order(list)))
      .catch((e) => {
        console.warn('Liste des applis illisible', e);
        setApps([]);
      });
  }, []);

  // Relue en revenant des réglages d'Android : avec l'accès à l'usage, les temps de la semaine arrivent.
  useEffect(() => {
    load();
    const sub = AppState.addEventListener('change', (s) => {
      if (s === 'active') load();
    });
    return () => sub.remove();
  }, [load]);

  const chosen = useMemo(() => new Set(settings.apps.map((a) => a.pkg)), [settings.apps]);
  const shown = useMemo(() => {
    const q = fold(query.trim());
    return apps && q ? apps.filter((a) => fold(a.name).includes(q)) : apps ?? [];
  }, [apps, query]);
  const n = settings.apps.length;

  let empty = 'Chargement de tes applis…';
  if (!guardAvailable) empty = 'La liste des applis arrive avec la prochaine version installée.';
  else if (apps && query) empty = 'Aucune appli à ce nom.';
  else if (apps) empty = 'Aucune appli trouvée.';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet tall>
        <SheetHead
          icon="applis"
          title="Mes applis"
          sub="Elles attirent les calamités et se bloquent pendant le focus."
          right={onNext ? undefined : <IconButton glyph="close" label="Fermer" onPress={onClose} />}
        />
        {perms && !perms.usage && (
          <ListRow
            icon="temps"
            title="Voir tes applis les plus utilisées"
            sub="Autorise l’accès à l’usage : elles passeront en tête."
            subTone="loss"
            onPress={openUsageAccess}
          />
        )}
        <SearchField value={query} onChange={setQuery} placeholder="Chercher une appli" />
        <FlatList
          data={shown}
          keyExtractor={(a) => a.pkg}
          style={s.list}
          contentContainerStyle={s.listContent}
          keyboardShouldPersistTaps="handled"
          initialNumToRender={12}
          ListEmptyComponent={<T v="body" tone="dim" center style={s.empty}>{empty}</T>}
          renderItem={({ item }) => {
            const on = chosen.has(item.pkg);
            return (
              <ListRow
                image={item.icon}
                title={item.name}
                sub={weekText(item.weekMs)}
                selected={on}
                right={<Check on={on} />}
                onPress={() => toggleApp({ pkg: item.pkg, name: item.name })}
                accessibilityLabel={`${item.name}${on ? ', suivie' : ''}`}
              />
            );
          }}
        />
        <PrimaryButton
          label={onNext ? 'Continuer' : 'C’est fait'}
          sub={n ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}` : 'Aucune appli suivie pour l’instant'}
          onPress={onNext ?? onClose}
        />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  list: { flex: 1, marginHorizontal: -space.xl },
  listContent: { gap: space.sm, paddingHorizontal: space.xl, paddingBottom: space.sm },
  empty: { marginTop: space.xxl, paddingHorizontal: space.xl },
});
