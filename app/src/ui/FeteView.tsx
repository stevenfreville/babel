// La fête d'un palier (concept D, choisi le 8 décembre), le miroir de la calamité : le scroll a son orage
// rejoué, le focus a sa fête. Pendant que Godot allume les fontaines d'étincelles et fait partir les fusées (playFete),
// une phrase dit ce qui se passe, une barre fine montre le temps qui reste, et « Passer » mène au bilan.
// Rien d'autre à l'écran : pas de pilule du haut, pas de bouton Bâtir. À la fin, le fil de temps se referme en anneau
// autour de l'icône du bilan.

import { useCallback, useEffect, useRef } from 'react';
import { StyleSheet, View, type ViewInstance } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { TIERS } from '@/rules';
import { t } from '@/i18n';
import { Layer, Progress, Scrim, SecondaryButton, T, useLeaving, useRings } from './kit';
import { space } from './theme';

/** La fête dure le temps des gerbes (Fx.fete dans Godot), puis le bilan s'ouvre. */
export const FETE_MS = 5200;

/**
 * `tier` : le palier atteint. `running` : la cité a lancé la fête (Godot prêt) ; le temps ne compte qu'à
 * partir de là, sinon la fête finirait avant d'avoir commencé à l'ouverture de l'appli.
 */
export function FeteView({ tier, running, onDone }: { tier: number; running: boolean; onDone: () => void }) {
  const insets = useSafeAreaInsets();
  const rings = useRings();
  const line = useRef<ViewInstance>(null);
  const leaving = useLeaving();
  // Le fil de temps devient l'anneau du bilan (kit/Travel.tsx).
  const close = useCallback(() => {
    rings?.from('or', rings.boxOf(line.current), { tone: 'line' });
    onDone();
  }, [rings, onDone]);
  const done = useRef(close);
  useEffect(() => {
    done.current = close;
  }, [close]);

  useEffect(() => {
    if (!running || leaving) return;
    const timer = setTimeout(() => done.current(), FETE_MS);
    return () => clearTimeout(timer);
  }, [running, leaving]);

  return (
    <Layer>
      <Scrim top={0.35} bottom={null} />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none">
        <View style={s.bar}>
          <View ref={line} collapsable={false} style={s.progress}>
            <Progress hair run={running ? FETE_MS : null} />
          </View>
          <SecondaryButton label={t('action.skip')} onPress={close} />
        </View>
        <View style={s.words} accessibilityLiveRegion="polite">
          <T v="title" onCity center>{t('fete.title', TIERS[tier]!.pop)}</T>
          {tier > 0 && (
            <T v="body" onCity center>{t('tier.becomes', tier)}</T>
          )}
        </View>
      </View>
    </Layer>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.xl },
  bar: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  progress: { flex: 1, alignSelf: 'center' },
  words: { gap: space.xs, paddingHorizontal: space.sm },
});
