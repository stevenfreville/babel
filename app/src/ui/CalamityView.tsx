// La scène rejouée d'une calamité (lot 2 de docs/pret-a-sortir.md, docs/calamites.md « Le retour après une
// frappe »), le miroir de la fête : en revenant dans l'appli après une frappe, la cité la rejoue, son nom écrit
// en haut, « Passer » toujours là, puis la carte. Plusieurs frappes dans la soirée s'enchaînent, 2 s chacune,
// celle qui touche la tour en dernier. Rien d'autre à l'écran : pas de pilule du haut, pas de bouton Bâtir.
// À la fin, le fil de temps se referme en anneau autour de l'icône de la carte.

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { StyleSheet, View, type ViewInstance } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { feelStrike } from '@/feel';
import { CalamityResult, calamityOfDay } from '@/rules';
import { t } from '@/i18n';
import { Layer, Progress, Scrim, SecondaryButton, T, useLeaving, useRings } from './kit';
import { space } from './theme';
import { calamityName } from './words';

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
  // La tour en dernier (la frappe qui lui prend un étage), sinon dans l'ordre de la soirée.
  const order = useMemo(() => [...cals].sort((a, b) => Number(a.floorLost) - Number(b.floorLost)), [cals]);
  const n = order.length;
  const [total, setTotal] = useState(() => (n > 1 ? n * CHAIN_MS + TAIL_MS : SINGLE_MS));
  const [shown, setShown] = useState(0);

  const rings = useRings();
  const line = useRef<ViewInstance>(null);
  const leaving = useLeaving();
  // Le fil de temps devient l'anneau de la carte (kit/Travel.tsx).
  const close = useCallback(() => {
    rings?.from('fiche', rings.boxOf(line.current), { tone: 'line' });
    onDone();
  }, [rings, onDone]);
  const done = useRef(close);
  useEffect(() => {
    done.current = close;
  }, [close]);

  // Le fil de la scène. Les refs survivent au double montage du mode strict : la scène reprend où elle en
  // était au lieu de rejouer la première frappe.
  const began = useRef<number | null>(null);
  const played = useRef(0);
  const end = useRef(total);
  const over = useRef(false);
  useEffect(() => {
    // « Passer » : la scène s'en va en fondu, elle ne lance plus rien.
    if (leaving) return;
    const startOf = (i: number) => (n > 1 ? i * CHAIN_MS : 0);
    const launch = (i: number) => {
      feelStrike();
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
      if (t >= end.current && !over.current) {
        over.current = true;
        done.current();
      }
    };
    tick();
    const timer = setInterval(tick, 100);
    return () => clearInterval(timer);
  }, [n, order, play, leaving]);

  const cur = order[Math.min(shown, n - 1)];
  if (!cur) return null;

  return (
    <Layer>
      <Scrim top={0.35} bottom={null} />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none">
        <View style={s.bar}>
          <View ref={line} collapsable={false} style={s.progress}>
            <Progress hair run={total} />
          </View>
          <SecondaryButton label={t('action.skip')} onPress={close} />
        </View>
        <View style={s.words} accessibilityLiveRegion="polite">
          <T v="title" onCity center>{calamityName(calamityOfDay(cur.at))}</T>
          {cur.floorLost && <T v="body" onCity center>{t('scene.lightning')}</T>}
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
