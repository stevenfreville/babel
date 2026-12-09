// Mes applis : une seule liste, les applis qui attirent les calamités et qui se bloquent pendant le focus.
// Les plus utilisées de la semaine en tête (c'est là que sont les applis de scroll), celles déjà suivies avant
// tout. L'ordre est fixé à l'ouverture : une rangée ne saute pas sous le doigt quand on la coche.
// Chaque toucher est gardé tout de suite ; le bouton crème ne fait que refermer. Un changement ne compte qu'à
// partir de demain (kingdom/tomorrow.ts) : les coches montrent la liste de demain, et une ligne dit ce qui change.
// Au premier lancement (`onNext`), pas de croix : « Continuer » mène à l'étape suivante.

import { useCallback, useEffect, useMemo, useState } from 'react';
import { AppState, FlatList, StyleSheet, View } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { InstalledApp, guardAvailable, installedApps, openUsageAccess } from '@/guard';
import { usePermissions } from '@/guard/usePermissions';
import { appsTomorrow, getSettings, toggleApp, useSettings } from '@/kingdom/settings';
import { Check, ListRow, PrimaryButton, SearchField, Sheet, SheetHead, T } from './kit';
import { space, useColors, veil } from './theme';
import { minutes, plural } from './words';

/** Ce qui ne s'écrit pas pareil partout : majuscules et accents (« Télé » ≈ « tele »). */
const fold = (t: string) => t.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

function weekText(ms: number): string | undefined {
  const min = Math.round(ms / 60_000);
  return min >= 1 ? `${minutes(min)} cette semaine` : undefined;
}

/** Les suivies d'abord (aujourd'hui ou demain), puis les plus utilisées de la semaine, puis par nom. */
function order(apps: InstalledApp[]): InstalledApp[] {
  const s = getSettings();
  const chosen = new Set([...s.apps, ...appsTomorrow(s)].map((a) => a.pkg));
  return [...apps].sort((a, b) =>
    Number(chosen.has(b.pkg)) - Number(chosen.has(a.pkg)) || b.weekMs - a.weekMs || a.name.localeCompare(b.name));
}

export function AppsSheet({ onClose, onNext }: { onClose: () => void; onNext?: () => void }) {
  const c = useColors();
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

  // Les coches montrent les applis de demain : un changement ne compte qu'à minuit (kingdom/tomorrow.ts).
  const tomorrow = appsTomorrow(settings);
  const chosen = useMemo(() => new Set(tomorrow.map((a) => a.pkg)), [tomorrow]);
  const today = useMemo(() => new Set(settings.apps.map((a) => a.pkg)), [settings.apps]);
  const shown = useMemo(() => {
    const q = fold(query.trim());
    return apps && q ? apps.filter((a) => fold(a.name).includes(q)) : apps ?? [];
  }, [apps, query]);
  const n = tomorrow.length;
  const changed = settings.next?.apps !== undefined;

  let empty = 'Chargement de tes applis…';
  if (!guardAvailable) empty = 'La liste des applis arrive avec la prochaine version installée.';
  else if (apps && query) empty = 'Aucune appli à ce nom.';
  else if (apps) empty = 'Aucune appli trouvée.';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet tall>
        <SheetHead
          label="Mes applis"
          onClose={onNext ? undefined : onClose}
          sub="Elles attirent les calamités et se bloquent pendant le focus."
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
        <View style={s.list}>
          <FlatList
            data={shown}
            keyExtractor={(a) => a.pkg}
            style={s.fill}
            contentContainerStyle={s.listContent}
            keyboardShouldPersistTaps="handled"
            initialNumToRender={12}
            ListEmptyComponent={<T v="body" tone="dim" center style={s.empty}>{empty}</T>}
            renderItem={({ item }) => {
              const on = chosen.has(item.pkg);
              let when: string | undefined;
              if (on && !today.has(item.pkg)) when = 'Suivie dès demain';
              else if (!on && today.has(item.pkg)) when = 'Suivie jusqu’à ce soir';
              return (
                <ListRow
                  image={item.icon}
                  title={item.name}
                  sub={when ?? weekText(item.weekMs)}
                  subTone={when ? 'accent' : 'dim'}
                  selected={on}
                  right={<Check on={on} />}
                  onPress={() => toggleApp({ pkg: item.pkg, name: item.name })}
                  accessibilityLabel={`${item.name}${on ? ', suivie' : ''}${when ? `, ${when}` : ''}`}
                />
              );
            }}
          />
          {/* Le bas de la liste se fond dans le voile : pas de rangée coupée net au-dessus du bouton. */}
          <LinearGradient pointerEvents="none" colors={[veil(c, 0), veil(c, 0.95)]} style={s.fade} />
        </View>
        <PrimaryButton
          label={onNext ? 'Continuer' : 'C’est fait'}
          sub={n
            ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}${changed ? ' dès demain' : ''}`
            : `Aucune appli suivie ${changed ? 'dès demain' : 'pour l’instant'}`}
          onPress={onNext ?? onClose}
        />
      </Sheet>
    </View>
  );
}

/** La hauteur du fondu en bas de la liste. */
const FADE = space.xxl * 2;

const s = StyleSheet.create({
  // La liste défile de bord à bord : on reprend la marge du panneau.
  list: { flex: 1, marginHorizontal: -space.xxl },
  fill: { flex: 1 },
  // La dernière rangée remonte au-dessus du fondu quand on arrive en bas.
  listContent: { gap: space.sm, paddingHorizontal: space.xxl, paddingBottom: FADE },
  fade: { position: 'absolute', left: 0, right: 0, bottom: 0, height: FADE },
  empty: { marginTop: space.xxl, paddingHorizontal: space.xl },
});
