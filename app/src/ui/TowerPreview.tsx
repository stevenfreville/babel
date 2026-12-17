// L'aperçu d'un embellissement, depuis la fiche de la tour : la cité se montre quelques secondes telle qu'elle sera à
// cette marche (l'accueil envoie à Godot le royaume avec ce niveau d'embellissement), puis la fiche revient.
// Une scène, comme la fête d'un palier : rien d'autre à l'écran que le fil de temps, « Retour », et deux lignes qui
// disent ce qu'on regarde. On peut tourner autour de la cité pendant ce temps. À la fin, le fil de temps se referme
// en anneau sur la tête de la fiche.
// La tour garde sa vraie hauteur : seuls les embellissements changent.

import { useCallback, useEffect, useRef } from 'react';
import { StyleSheet, View, type ViewInstance } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { EMBELLISH } from '@/rules';
import { t } from '@/i18n';
import { Layer, Progress, Scrim, SecondaryButton, T, useLeaving, useRings } from './kit';
import { space } from './theme';

/** Le temps de regarder la cité, avant que la fiche revienne. */
export const SEE_MS = 6000;

/** `level` : le rang de l'embellissement dans EMBELLISH, à partir de 1. */
export function TowerPreview({ level, onDone }: { level: number; onDone: () => void }) {
  const insets = useSafeAreaInsets();
  const rings = useRings();
  const line = useRef<ViewInstance>(null);
  const leaving = useLeaving();
  const step = EMBELLISH[level - 1];
  // Le fil de temps devient l'anneau de la fiche (kit/Travel.tsx).
  const close = useCallback(() => {
    rings?.from('fiche', rings.boxOf(line.current), { tone: 'line' });
    onDone();
  }, [rings, onDone]);
  const done = useRef(close);
  useEffect(() => {
    done.current = close;
  }, [close]);

  useEffect(() => {
    if (leaving) return;
    const timer = setTimeout(() => done.current(), SEE_MS);
    return () => clearTimeout(timer);
  }, [leaving]);

  if (!step) return null;
  return (
    <Layer>
      <Scrim top={0.35} bottom={null} />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none">
        <View style={s.bar}>
          <View ref={line} collapsable={false} style={s.progress}>
            <Progress hair run={SEE_MS} />
          </View>
          <SecondaryButton label={t('action.back')} onPress={close} />
        </View>
        <View style={s.words} accessibilityLiveRegion="polite">
          <T v="title" onCity center>{t('name.embellish', step.name)}</T>
          <T v="body" onCity center>{t('tower.atFloor', step.floor)}</T>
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
