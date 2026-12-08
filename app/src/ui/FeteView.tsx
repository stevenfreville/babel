// La fête d'un palier (concept D, choisi le 8 décembre), le miroir de la calamité : le scroll a son orage
// rejoué, le focus a sa fête. Pendant que Godot fait monter les lanternes et partir les fusées (playFete),
// une phrase dit ce qui se passe, une barre fine montre le temps qui reste, et « Passer » mène au bilan.
// Rien d'autre à l'écran : pas de pilule du haut, pas de bouton Bâtir.

import { useEffect, useRef, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import { TIERS } from '@/rules';
import { Progress, SecondaryButton, T } from './kit';
import { space, useColors } from './theme';
import { capitalize, tierName } from './words';

/** La fête dure le temps des gerbes (Fx.fete dans Godot), puis le bilan s'ouvre. */
export const FETE_MS = 5200;

/**
 * `tier` : le palier atteint. `running` : la cité a lancé la fête (Godot prêt) ; le temps ne compte qu'à
 * partir de là, sinon la fête finirait avant d'avoir commencé à l'ouverture de l'appli.
 */
export function FeteView({ tier, running, onDone }: { tier: number; running: boolean; onDone: () => void }) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const [elapsed, setElapsed] = useState(0);
  const done = useRef(onDone);
  useEffect(() => {
    done.current = onDone;
  }, [onDone]);

  useEffect(() => {
    if (!running) return;
    const start = Date.now();
    const timer = setInterval(() => {
      const t = Date.now() - start;
      setElapsed(t);
      if (t >= FETE_MS) {
        clearInterval(timer);
        done.current();
      }
    }, 100);
    return () => clearInterval(timer);
  }, [running]);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)']}
        locations={[0, 0.35]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none">
        <View style={s.bar}>
          <Progress value={elapsed / FETE_MS} style={s.progress} />
          <SecondaryButton label="Passer" onPress={onDone} />
        </View>
        <View style={s.words} accessibilityLiveRegion="polite">
          <T v="title" onCity center>Ta cité fête ses {TIERS[tier]!.pop} habitants</T>
          {tier > 0 && (
            <T v="body" onCity center>{capitalize(tierName(tier - 1, 'le'))} devient {tierName(tier, 'un')}</T>
          )}
        </View>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.xl },
  bar: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  progress: { flex: 1, alignSelf: 'center' },
  words: { gap: space.xs, paddingHorizontal: space.sm },
});
