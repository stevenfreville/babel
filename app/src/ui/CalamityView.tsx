// La scène rejouée d'une calamité (lot 2 de docs/pret-a-sortir.md, docs/calamites.md « Le retour après une
// frappe »), le miroir de la fête : en revenant dans l'appli après une frappe, la cité la rejoue, son nom écrit
// en haut, « Passer » toujours là, puis la carte. Plusieurs frappes dans la soirée s'enchaînent, 2 s chacune,
// celle qui touche la tour en dernier. Rien d'autre à l'écran : pas de pilule du haut, pas de bouton Bâtir.

import { useEffect, useMemo, useRef, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import { CalamityResult, calamityOfDay } from '@/rules';
import { Progress, SecondaryButton, T } from './kit';
import { space, useColors } from './theme';
import { CALAMITY_NAME } from './words';

/** Une seule frappe : le temps de la scène (Godot peut dire plus long, jusqu'à MAX_MS). */
const SINGLE_MS = 4500;
/** Plusieurs frappes : 2 s chacune, puis un temps pour que la poussière retombe. */
const CHAIN_MS = 2000;
const TAIL_MS = 1500;
const MAX_MS = 6000;

/**
 * `play` lance une frappe dans la cité ; s'il rend la durée de la scène en secondes, la dernière frappe dure
 * ce temps-là (6 s au plus). La cité est déjà prête : l'accueil n'ouvre la scène qu'une fois Godot lancé.
 */
export function CalamityView({ cals, play, onDone }: {
  cals: readonly CalamityResult[];
  play: (c: CalamityResult) => Promise<unknown>;
  onDone: () => void;
}) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  // La tour en dernier (la frappe qui lui prend un étage), sinon dans l'ordre de la soirée.
  const order = useMemo(() => [...cals].sort((a, b) => Number(a.floorLost) - Number(b.floorLost)), [cals]);
  const n = order.length;
  const [total, setTotal] = useState(() => (n > 1 ? n * CHAIN_MS + TAIL_MS : SINGLE_MS));
  const [elapsed, setElapsed] = useState(0);
  const [shown, setShown] = useState(0);

  const done = useRef(onDone);
  useEffect(() => {
    done.current = onDone;
  }, [onDone]);

  // Le fil de la scène. Les refs survivent au double montage du mode strict : la scène reprend où elle en
  // était au lieu de rejouer la première frappe.
  const began = useRef<number | null>(null);
  const played = useRef(0);
  const end = useRef(total);
  const over = useRef(false);
  useEffect(() => {
    const startOf = (i: number) => (n > 1 ? i * CHAIN_MS : 0);
    const launch = (i: number) => {
      play(order[i]!)
        .then((secs) => {
          if (i !== n - 1 || typeof secs !== 'number' || secs <= 0) return;
          const last = startOf(i) + Math.min(secs * 1000, MAX_MS) + (n > 1 ? TAIL_MS / 2 : 0);
          if (last > end.current) {
            end.current = last;
            setTotal(last);
          }
        })
        .catch((e) => console.warn('Scène de la calamité', e));
    };
    began.current ??= Date.now();
    const start = began.current;
    const tick = () => {
      const t = Date.now() - start;
      while (played.current < n && t >= startOf(played.current)) {
        const i = played.current++;
        setShown(i);
        launch(i);
      }
      setElapsed(t);
      if (t >= end.current && !over.current) {
        over.current = true;
        done.current();
      }
    };
    tick();
    const timer = setInterval(tick, 100);
    return () => clearInterval(timer);
  }, [n, order, play]);

  const cur = order[Math.min(shown, n - 1)];
  if (!cur) return null;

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
          <Progress value={elapsed / total} style={s.progress} />
          <SecondaryButton label="Passer" onPress={onDone} />
        </View>
        <View style={s.words} accessibilityLiveRegion="polite">
          <T v="title" onCity center>{CALAMITY_NAME[calamityOfDay(cur.at)]}</T>
          {cur.floorLost && <T v="body" onCity center>La foudre frappe ta tour</T>}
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
