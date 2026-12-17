// La dernière brique (proposition A, choisie le 10 décembre ; docs/derniere-brique.md). Un focus a fini un chantier :
// la cité l'attend encore dans son échafaudage, les maçons autour. « Pose la dernière brique » : le joueur maintient
// l'anneau, elle descend, elle touche, l'échafaudage tombe. Puis ce qui vient d'être bâti, ce qu'il rapporte et les
// minutes de focus, et la caméra recule jusqu'à l'accueil, où les habitants montent.
// Plusieurs chantiers finis d'un coup : la brique pour le premier, les suivants s'ouvrent tout seuls, 2 s chacun.
// « Passer » est toujours là et mène droit à la cité finie. La scène elle-même est dans Godot (kingdom/finish.gd).

import { useEffect, useRef, useState } from 'react';
import { BackHandler, StyleSheet, View } from 'react-native';
import Animated, { useAnimatedStyle, withTiming } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { type Band, endFinish, holdBrick, layBrick, stageFinish } from '@/city/godot';
import { getFinished, reveal } from '@/kingdom/finished';
import { SCENES_MAX, isSmall, sameDone, sceneOrder, stillUp } from '@/kingdom/late';
import { getKingdom } from '@/kingdom/store';
import { CHARMS, Done, building, homeLevel } from '@/rules';
import { t } from '@/i18n';
import { HoldRing, Layer, Progress, Scrim, SecondaryButton, Stat, T } from './kit';
import { size, space } from './theme';
import { useBand } from './useBand';
import { buildGain, doneHow, focusNum, ownGain, theName } from './words';

/** En ms après l'impact : le nom, ce qu'il rapporte, puis le départ de la caméra. */
const SOLO = { name: 900, gain: 1600, end: 4200 };
const FLOOR = { name: 900, gain: 1600, end: 4600 };
const SMALL = { name: 300, gain: 800, end: 2100 };
const CHAIN = { name: 250, gain: 600, end: 2000 };
/** La caméra glisse vers le chantier suivant, puis sa brique tombe. */
const NEXT_MS = 950;
/** Le retour à l'accueil : la glisse de la caméra, l'accueil qui se pose, le compteur qui monte, la fin. */
const FLY = { glide: 1900, hud: 1300, count: 2100, end: 2900 };
const SKIP = { glide: 700, hud: 350, count: 1100, end: 1900 };

/** Ce que rapporte ce qui vient d'être fini ; rien pour une réparation. */
function gainOf(d: Done) {
  if (d.kind === 'floor') return buildGain('floor');
  const k = getKingdom();
  const b = building(k, d.id);
  if (!b || d.repair) return null;
  if (d.upgrade) return buildGain(b.type, { level: true });
  // Une belle chose : les maisons qu'elle embellit. Une maison : le niveau que lui donne sa place.
  if (CHARMS.includes(b.type)) {
    const gain = ownGain(k, b);
    return gain.text === '0' ? null : gain;
  }
  return buildGain(b.type, { home: b.type === 'house' ? homeLevel(k, b) : 1 });
}

function titleOf(d: Done): string {
  if (d.kind === 'floor') return t('done.floor', theName('floor', d.floors));
  const type = building(getKingdom(), d.id)?.type ?? 'house';
  return t('done.building', theName(type), type, doneHow(d));
}

/**
 * `onFly` : la caméra rentre à l'accueil, en ms. `onHud` puis `onCount` : l'accueil peut se poser, puis compter les
 * nouveaux habitants. `onDone` : la scène est finie, l'accueil (ou la fête du palier) prend la suite. `more` : une
 * fête ou une calamité attend ; elle enchaîne dès que la caméra est rentrée.
 */
export function FinishView({ more, onFly, onHud, onCount, onDone }: {
  more: boolean; onFly: (ms: number) => void; onHud: () => void; onCount: () => void; onDone: () => void;
}) {
  const insets = useSafeAreaInsets();
  // Ce qu'on raconte, choisi une fois : la suite de la scène vide la liste au fur et à mesure.
  const [scenes] = useState(() => sceneOrder(getKingdom(), getFinished().late.done).slice(0, SCENES_MAX));
  const [minutes] = useState(() => getFinished().late.minutes);
  const [at, setAt] = useState(0);
  const [step, setStep] = useState<'wait' | 'fall' | 'name' | 'gain' | 'leave'>('wait');
  const [band, setBand] = useState<Band | null>(null);
  const zones = useBand(setBand);

  const go = useRef({ onFly, onHud, onCount, onDone });
  useEffect(() => {
    go.current = { onFly, onHud, onCount, onDone };
  }, [onFly, onHud, onCount, onDone]);
  const timers = useRef<ReturnType<typeof setTimeout>[]>([]);
  const later = (ms: number, what: () => void) => { timers.current.push(setTimeout(what, ms)); };
  const calm = () => {
    timers.current.forEach(clearTimeout);
    timers.current = [];
  };

  // La brique attend : la caméra vient dessus dès que la place laissée par les mots et l'anneau est connue.
  const waiting = useRef(true);
  const first = scenes[0];
  useEffect(() => {
    if (band && first && waiting.current) stageFinish(getKingdom(), first, isSmall(getKingdom(), first), false, band);
  }, [band, first]);
  useEffect(() => () => {
    timers.current.forEach(clearTimeout);
    timers.current = [];
    if (waiting.current) endFinish();   // un focus lancé d'une notification prend la place : la brique attendra
  }, []);

  /** Les bâtiments finis et leurs palmes, tels que la cité les montre une fois ceux-ci posés. */
  const open = (done: readonly Done[], draw: boolean) => {
    const k = getKingdom();
    const { late, palms } = getFinished();
    const planted = done.flatMap((d) => (d.kind === 'building' && stillUp(k, d) && !isSmall(k, d) ? [d.id] : []));
    if (draw) layBrick(k, late.done.filter((d) => !done.some((x) => sameDone(x, d))), [...palms.map((p) => p.id), ...planted]);
    reveal(done, planted);
  };

  const leave = (pace: typeof FLY) => {
    setStep('leave');
    go.current.onFly(pace.glide);
    later(pace.hud, () => go.current.onHud());
    later(pace.count, () => go.current.onCount());
    later(more ? pace.glide + 100 : pace.end, () => go.current.onDone());
  };

  const lay = (i: number) => {
    waiting.current = false;
    const cur = scenes[i]!;
    const last = i === scenes.length - 1;
    // Avec la dernière scène s'ouvre aussi tout ce qui n'en a pas.
    open(last ? getFinished().late.done : [cur], true);
    setStep('fall');
    const pace = i > 0 ? CHAIN : isSmall(getKingdom(), cur) ? SMALL : cur.kind === 'floor' ? FLOOR : SOLO;
    later(pace.name, () => setStep('name'));
    later(pace.gain, () => setStep('gain'));
    later(pace.end, () => {
      if (last) {
        leave(FLY);
        return;
      }
      setAt(i + 1);
      setStep('fall');
      const next = scenes[i + 1]!;
      if (band) stageFinish(getKingdom(), next, isSmall(getKingdom(), next), true, band);
      later(NEXT_MS, () => lay(i + 1));
    });
  };

  const skip = () => {
    if (step === 'leave') return;
    waiting.current = false;
    calm();
    endFinish();
    open(getFinished().late.done, false);
    leave(SKIP);
  };
  // Le bouton retour d'Android : « Passer ».
  const back = useRef(skip);
  useEffect(() => {
    back.current = skip;
  });
  useEffect(() => {
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      back.current();
      return true;
    });
    return () => sub.remove();
  }, []);

  // Le fil du haut, une fois la brique posée : combien il reste avant de retrouver la cité.
  const total = (scenes[0]?.kind === 'floor' ? FLOOR.end : first && isSmall(getKingdom(), first) ? SMALL.end : SOLO.end)
    + (scenes.length - 1) * (NEXT_MS + CHAIN.end);
  const started = step !== 'wait';
  // Les mots du haut s'effacent à l'impact, mais gardent leur place : la caméra ne bouge pas.
  const wordsStyle = useAnimatedStyle(() => ({ opacity: withTiming(started ? 0 : 1, { duration: 220 }) }));

  const cur = scenes[at];
  if (!cur) return null;
  const gain = gainOf(cur);
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={zones.onRoot}>
      {step !== 'leave' && (
        <Layer>
          <Scrim top={0.35} bottom={0.58} strong />
          <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={zones.onTop}>
            <View style={s.bar}>
              <View style={s.progress}>{started && <Progress hair run={total} />}</View>
              <SecondaryButton label={t('action.skip')} onPress={skip} />
            </View>
            <Animated.View style={[s.words, wordsStyle]} accessibilityLiveRegion="polite">
              <T v="label" tone="accent" onCity center>{t('finish.focusDone').toUpperCase()}</T>
              <T v="title" onCity center>{t('finish.lay')}</T>
            </Animated.View>
          </View>
          <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="box-none" onLayout={zones.onBottom} />
        </Layer>
      )}
      {step === 'wait' && (
        <Layer>
          <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="box-none">
            <HoldRing
              icon="briques"
              label={t('finish.hold')}
              accessibilityLabel={t('finish.holdSaid')}
              onHold={(on) => { holdBrick(on); }}
              onFull={() => lay(0)}
            />
          </View>
        </Layer>
      )}
      {(step === 'name' || step === 'gain') && (
        <Layer key={at}>
          <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="none" accessibilityLiveRegion="polite">
            <T v="title" onCity center>{titleOf(cur)}</T>
            <View style={s.gains}>
              {step === 'gain' && (
                <Layer>
                  <View style={s.gainLine}>
                    {gain && <Stat icon={gain.icon} value={gain.text} tone="gain" onCity accessibilityLabel={gain.said} />}
                    {at === 0 && minutes > 0 && (
                      <Stat icon="temps" value={focusNum(minutes)} onCity accessibilityLabel={t('finish.focusSaid', minutes)} />
                    )}
                  </View>
                </Layer>
              )}
            </View>
          </View>
        </Layer>
      )}
    </View>
  );
}

/** L'anneau et son nom, la place du bas ; les mots d'après se posent au même endroit. */
const BOTTOM_H = size.hold + space.sm + 2 + 15;

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.lg },
  bar: { flexDirection: 'row', alignItems: 'center', gap: space.lg },
  progress: { flex: 1 },
  words: { gap: space.sm, paddingHorizontal: space.sm },
  bottom: {
    position: 'absolute', left: space.lg, right: space.lg, height: BOTTOM_H, alignItems: 'center', justifyContent: 'center',
    gap: space.md,
  },
  gains: { alignSelf: 'stretch', height: 28 },
  gainLine: { flex: 1, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: space.xxl },
});
