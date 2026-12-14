// L'anneau qui voyage (proposition C, choisie par Steven le 10 décembre) : le même anneau passe d'un écran à l'autre.
// Bâtir devient l'anneau du choix, puis la tête de la pose, puis le tour du chrono, et redevient Bâtir.
// Chaque anneau du kit est une place (useRing). Quand un écran en remplace un autre, la scène (RingRoot) voit quelle
// place part et laquelle arrive, et fait voler une copie de l'anneau de l'une à l'autre, au-dessus de tout. À
// l'arrivée, la copie s'éteint et la vraie s'allume, dans la même image. Entre deux trajets, il n'y a que les anneaux
// des écrans : ils défilent, respirent et se touchent comme d'habitude.
//
// Trois anneaux, jamais confondus :
// - « or » : Bâtir, ce qu'on lance, le chrono ;
// - « fiche » : la tête d'un panneau qui parle d'un bâtiment ou d'une calamité. Elle naît de ce qu'on touche
//   (le bâtiment, la pilule) et y retourne quand on ferme ;
// - « clair » : le disque des réglages, qui devient la flèche de son panneau.
// Quand l'un des deux premiers s'en va et que l'autre arrive, c'est le même anneau qui change de rôle.

import {
  createContext, type ReactNode, type RefObject, useContext, useEffect, useLayoutEffect, useRef, useState,
} from 'react';
import { type StyleProp, StyleSheet, View, type ViewInstance, type ViewStyle } from 'react-native';
import Animated, {
  Easing, interpolateColor, ReduceMotion, type SharedValue, useAnimatedStyle, useReducedMotion, useSharedValue, withDelay,
  withSequence, withTiming,
} from 'react-native-reanimated';
import { scheduleOnRN, scheduleOnUI } from 'react-native-worklets';
import { feelRing } from '@/feel';
import { type Palette, useColors, veil } from '../theme';
import { Icon, type IconName } from './Icon';
import { FIL, RowFade, SOFT, useLeaving } from './motion';
import { MS } from './ms';

export type RingName = 'or' | 'fiche' | 'clair';
/**
 * Ce à quoi ressemble l'anneau à une place. `dial` : le tour du chrono. `card` : un disque dans un panneau. Les autres
 * ne sont pas des anneaux, mais d'où il peut naître : `button` la pilule dorée, `line` un fil de temps, `glow` une
 * lueur (la tour de l'écran de chargement, un bâtiment).
 */
export type TravelTone = 'primary' | 'plain' | 'dashed' | 'loss' | 'card' | 'dial' | 'button' | 'line' | 'glow';
export interface RingLook { tone: TravelTone; icon?: IconName; iconPx?: number }
export interface Box { x: number; y: number; w: number; h: number }

/** Le filet et l'aplat d'un anneau, les mêmes que dans Button.tsx. */
export function ringColors(c: Palette, tone: TravelTone): { bg: string; edge: string; line: number } {
  switch (tone) {
    case 'primary': return { bg: c.accentFill, edge: c.icon, line: 1.5 };
    case 'dashed': return { bg: c.ringFill, edge: c.icon, line: 1.5 };
    case 'loss': return { bg: c.lossBg, edge: c.loss, line: 1.5 };
    case 'card': return { bg: c.card, edge: c.cardBorder, line: 1 };
    case 'dial': return { bg: veil(c, 0.72), edge: c.ring, line: 1 };
    case 'button': return { bg: c.primary, edge: c.primary, line: 0 };
    // Un trait de 3 : le filet le remplit, et en s'ouvrant il n'en reste que le contour, jamais une pilule pleine.
    case 'line': return { bg: veil(c, 0), edge: c.icon, line: 1.5 };
    case 'glow': return { bg: veil(c, 0), edge: c.icon, line: 1.5 };
    default: return { bg: c.ringFill, edge: c.ring, line: 1 };
  }
}

interface SlotOpts {
  /** ne prend l'anneau que s'il vient de la même place (la flèche d'un panneau) ; sinon il est là tout de suite */
  follow?: boolean;
  /** prend aussi l'anneau d'une fiche qui aurait dû retourner à son bâtiment (le chrono : c'est lui qui part) */
  grab?: boolean;
  /** des places voisines du même rang (les choix de Bâtir) : on passe de l'une à l'autre sans trajet */
  group?: string;
  /** le trajet long : vers le chrono, ou depuis lui */
  far?: boolean;
  /** une vibration légère quand l'anneau s'y pose */
  tick?: boolean;
  /** la vue qui marque l'endroit, à la place de l'anneau lui-même */
  anchor?: RefObject<ViewInstance | null>;
}

class Slot {
  /** où la mesurer ; lu au moment de mesurer, une vue voisine n'est pas encore montée quand la place s'annonce */
  at: RefObject<ViewInstance | null> | null = null;
  ring: RingName = 'or';
  look: RingLook = { tone: 'plain' };
  opts: SlotOpts = {};
  box: Box | null = null;
  /** `row` : le fondu de la rangée où elle est */
  constructor(readonly shown: SharedValue<number>, readonly row: SharedValue<number> | null) {}

  measure(): Box | null {
    const r = this.at?.current?.getBoundingClientRect();
    if (r && r.width > 0 && r.height > 0) this.box = { x: r.x, y: r.y, w: r.width, h: r.height };
    return this.box;
  }
}

interface Start { box: Box; look: RingLook; slot?: Slot }
interface Flight extends Start {
  id: number;
  to: Start;
  ms: number;
  tick: boolean;
}

/** Ce que la copie sait faire : voler, viser un peu à côté en route, s'éteindre. */
interface Pilot { fly: (f: Flight) => void; aim: (b: Box, ms: number) => void; stop: () => void }

interface RingState {
  /** la place qui porte l'anneau en ce moment */
  held: Slot | null;
  /** d'où il naîtra s'il arrive sans venir d'une autre place */
  origin: (Start & { at: number }) | null;
  /** ce qu'on a touché pour l'ouvrir : il y retourne en fermant */
  back: Start | null;
  flying: boolean;
}

/** Une origine donnée d'avance, ou un bouton touché, ne vaut que pour ce qui s'ouvre juste après. */
const FRESH_MS = 1000;
/** Un écran qui se mesure en deux temps pose sa place un peu après : on attend avant de croire l'anneau parti. */
const GRACE_MS = 48;

const TWIN: Record<RingName, RingName | null> = { or: 'fiche', fiche: 'or', clair: null };

/** Qui porte quel anneau, et les trajets. Une par écran (RingRoot) ; l'accueil la garde pour lui parler (useStage). */
export class Stage {
  private rings: Record<RingName, RingState> = {
    or: { held: null, origin: null, back: null, flying: false },
    fiche: { held: null, origin: null, back: null, flying: false },
    clair: { held: null, origin: null, back: null, flying: false },
  };
  private pilots = new Map<RingName, Pilot>();
  private came: Slot[] = [];
  private left: Slot[] = [];
  private free = new Map<RingName, Slot>();
  private planned = false;
  private timer: ReturnType<typeof setTimeout> | null = null;
  private pressed: (Start & { at: number }) | null = null;
  private count = 0;
  private root: ViewInstance | null = null;
  private still = false;

  // --- Les places -------------------------------------------------------------------------------

  arrive(slot: Slot, ring: RingName, at: RefObject<ViewInstance | null>, look: RingLook, opts: SlotOpts): void {
    slot.ring = ring;
    slot.at = at;
    slot.look = look;
    slot.opts = opts;
    const again = this.left.indexOf(slot);
    if (again >= 0) this.left.splice(again, 1);
    else this.came.push(slot);
    this.plan();
  }

  leave(slot: Slot): void {
    slot.measure();
    const at = this.came.indexOf(slot);
    if (at >= 0) this.came.splice(at, 1);
    else this.left.push(slot);
    this.plan();
  }

  dress(slot: Slot, look: RingLook): void {
    slot.look = look;
  }

  // --- D'où naît un anneau ----------------------------------------------------------------------

  /**
   * L'anneau va naître de là : le bâtiment qu'on touche, une pilule, un fil de temps. À appeler juste avant d'ouvrir.
   * S'il est déjà à l'écran, il y repart de là tout de suite. `back` : il y retourne quand on ferme.
   */
  from(ring: RingName, box: Box | null, look: RingLook, back = false): void {
    const r = this.rings[ring];
    r.back = null;
    if (!box) return;
    const start = { box, look };
    if (r.held && !back) {
      this.fly(ring, start, r.held);
      return;
    }
    r.origin = { ...start, at: Date.now() };
    if (back) r.back = start;
  }

  /** La boîte d'une vue à l'écran, pour `from`. */
  boxOf(node: ViewInstance | null): Box | null {
    const r = node?.getBoundingClientRect();
    if (!r || r.width <= 0) return null;
    return { x: r.x, y: r.y, w: r.width, h: Math.max(r.height, 2) };
  }

  /** Le bouton doré vient d'être touché : si l'anneau d'or arrive sans venir d'ailleurs, il naît de lui. */
  press(node: ViewInstance | null): void {
    const box = this.boxOf(node);
    this.pressed = box && { box, look: { tone: 'button' }, at: Date.now() };
  }

  /** L'endroit d'où venait la fiche n'est plus bon (le bâtiment a bougé, la vue aussi) : elle n'y retourne pas. */
  forget(ring: RingName): void {
    this.rings[ring].back = null;
    this.rings[ring].origin = null;
  }

  // --- Les trajets ------------------------------------------------------------------------------

  mount(root: ViewInstance | null, still: boolean): void {
    this.root = root;
    this.still = still;
  }

  pilot(ring: RingName, pilot: Pilot | null): void {
    if (pilot) this.pilots.set(ring, pilot);
    else this.pilots.delete(ring);
  }

  landed(ring: RingName, tick: boolean): void {
    this.rings[ring].flying = false;
    if (tick) feelRing();
  }

  private plan(): void {
    if (this.planned) return;
    this.planned = true;
    // Après tous les effets de ce rendu : ce qui part et ce qui arrive sont connus ensemble.
    queueMicrotask(() => {
      this.planned = false;
      this.settle();
    });
  }

  private settle(): void {
    const { came, left, rings, free } = this;
    this.came = [];
    this.left = [];
    for (const s of left) {
      if (rings[s.ring].held !== s) continue;
      rings[s.ring].held = null;
      free.set(s.ring, s);
    }
    for (const s of came) this.seat(s);
    if (this.timer) clearTimeout(this.timer);
    this.timer = free.size ? setTimeout(() => this.drop(), came.length ? 0 : GRACE_MS) : null;
  }

  /** Une place arrive : d'où lui vient son anneau ? */
  private seat(s: Slot): void {
    const r = this.rings[s.ring];
    const same = this.free.get(s.ring) ?? (s.opts.follow ? undefined : r.held ?? undefined);
    if (same && same !== s) {
      this.free.delete(s.ring);
      r.held = s;
      if (s.opts.group && s.opts.group === same.opts.group) {
        same.shown.set(1);
        s.shown.set(1);
        return;
      }
      r.origin = null;
      this.fly(s.ring, { box: same.box, look: same.look, slot: same }, s);
      return;
    }
    if (s.opts.follow) {
      s.shown.set(1);
      return;
    }
    r.held = s;
    const now = Date.now();
    const origin = r.origin && now - r.origin.at < FRESH_MS ? r.origin : null;
    r.origin = null;
    if (origin) {
      this.fly(s.ring, origin, s);
      return;
    }
    const twin = TWIN[s.ring];
    const other = twin && this.free.get(twin);
    if (twin && other && (s.opts.grab || !this.rings[twin].back)) {
      this.free.delete(twin);
      this.rings[twin].back = null;
      // L'autre copie était peut-être encore en l'air : elle s'éteint, celle-ci prend le relais.
      if (this.rings[twin].flying) this.pilots.get(twin)?.stop();
      this.fly(s.ring, { box: other.box, look: other.look, slot: other }, s);
      return;
    }
    const button = s.ring === 'or' && this.pressed && now - this.pressed.at < FRESH_MS ? this.pressed : null;
    this.pressed = null;
    if (button) {
      this.fly(s.ring, button, s);
      return;
    }
    this.appear(s);
  }

  /** Personne n'a repris l'anneau : il retourne à ce qu'on avait touché, ou s'efface avec son écran. */
  private drop(): void {
    this.timer = null;
    for (const [ring, s] of this.free) {
      const r = this.rings[ring];
      const back = r.back;
      r.back = null;
      if (back) this.fly(ring, { box: s.box ?? back.box, look: s.look, slot: s }, back);
      else if (r.flying) this.pilots.get(ring)?.stop();
    }
    this.free.clear();
  }

  private appear(s: Slot): void {
    s.shown.set(0);
    s.shown.set(withDelay(MS.appearAfter, withTiming(1, { duration: MS.appear, ...SOFT }), ReduceMotion.Never));
  }

  private fly(ring: RingName, from: Omit<Start, 'box'> & { box: Box | null }, to: Slot | Start): void {
    const slot = to instanceof Slot ? to : undefined;
    const box = slot ? slot.measure() : to.box;
    const pilot = this.pilots.get(ring);
    const start = from.box;
    if (!pilot || !box || !start || this.still) {
      if (slot) this.appear(slot);
      return;
    }
    const far = !!slot?.opts.far || !!from.slot?.opts.far || from.look.tone === 'glow' && start.w > box.w;
    this.rings[ring].flying = true;
    this.count += 1;
    const o = this.root?.getBoundingClientRect();
    const at = (b: Box): Box => ({ ...b, x: b.x - (o?.x ?? 0), y: b.y - (o?.y ?? 0) });
    const ms = far ? MS.ringFar : MS.ring;
    const id = this.count;
    // À mi-chemin, on revérifie où est la place : un panneau qui a grandi entre-temps l'a déplacée.
    if (slot) {
      setTimeout(() => {
        if (!this.rings[ring].flying || this.rings[ring].held !== slot || this.count < id) return;
        const now = slot.measure();
        if (now && Math.abs(now.x - box.x) + Math.abs(now.y - box.y) > 1) pilot.aim(at(now), ms * 0.45);
      }, ms * 0.5);
    }
    pilot.fly({
      id,
      box: at(start), look: from.look, slot: from.slot,
      to: { box: at(box), look: slot ? slot.look : to.look, slot },
      ms,
      // Le retour à Bâtir ne vibre qu'en revenant de loin (la fin d'un focus), pas à chaque panneau qu'on ferme.
      tick: !!slot?.opts.tick || (ring === 'or' && far && !!from.slot),
    });
  }
}

const StageContext = createContext<Stage | null>(null);

/** La scène d'un écran, à donner à RingRoot : pour dire d'où naît un anneau sans être dedans. */
export function useStage(): Stage {
  const [stage] = useState(() => new Stage());
  return stage;
}
/** La scène autour de soi, ou rien (la vitrine du kit). */
export const useRings = () => useContext(StageContext);

/**
 * Coupe les trajets de ce qu'il contient : les anneaux y sont simplement là (la vitrine du kit, l'accueil caché derrière
 * la dernière brique). `off` ne change pas en route : il faut une autre `key`.
 */
export function RingsOff({ off = true, children }: { off?: boolean; children?: ReactNode }) {
  const stage = useContext(StageContext);
  return <StageContext.Provider value={off ? null : stage}>{children}</StageContext.Provider>;
}

/** L'écran entier, et ses trois anneaux qui volent au-dessus. À poser une fois, en haut. */
export function RingRoot({ stage, style, children }: { stage: Stage; style?: StyleProp<ViewStyle>; children?: ReactNode }) {
  const root = useRef<ViewInstance>(null);
  const still = useReducedMotion();
  useLayoutEffect(() => {
    stage.mount(root.current, still);
    return () => stage.mount(null, still);
  }, [stage, still]);
  return (
    <StageContext.Provider value={stage}>
      <View ref={root} style={style} collapsable={false}>
        {children}
        <Traveller ring="clair" />
        <Traveller ring="fiche" />
        <Traveller ring="or" />
      </View>
    </StageContext.Provider>
  );
}

/**
 * La place d'un anneau : `ref` sur la vue qui a sa taille, `style` sur ce qui le dessine (éteint tant que la copie
 * vole, allumé quand elle se pose). `ring` nul : un anneau qui ne voyage pas. `on` faux : la place est cachée.
 */
export function useRing(ring: RingName | null | undefined, look: RingLook, on = true, opts: SlotOpts = {}): {
  ref: RefObject<ViewInstance | null>; style: ReturnType<typeof useAnimatedStyle>;
} {
  const stage = useContext(StageContext);
  const leaving = useLeaving();
  const ref = useRef<ViewInstance>(null);
  const name = stage ? ring ?? null : null;
  const shown = useSharedValue(name ? 0 : 1);
  const row = useContext(RowFade);
  const [slot] = useState(() => new Slot(shown, row));
  const { tone, icon, iconPx } = look;
  const { follow, grab, group, far, tick, anchor } = opts;
  const here = on && !leaving;

  useLayoutEffect(() => {
    if (!name) shown.set(1);
  }, [name, shown]);
  useLayoutEffect(() => {
    stage?.dress(slot, { tone, icon, iconPx });
  }, [stage, slot, tone, icon, iconPx]);
  // La teinte et l'icône changent sans que la place bouge : elles ne sont pas dans cette liste.
  const first = useRef(look);
  useLayoutEffect(() => {
    first.current = { tone, icon, iconPx };
  });
  useLayoutEffect(() => {
    if (!stage || !name || !here) return;
    stage.arrive(slot, name, anchor ?? ref, first.current, { follow, grab, group, far, tick });
    return () => stage.leave(slot);
  }, [stage, slot, name, here, follow, grab, group, far, tick, anchor]);

  const style = useAnimatedStyle(() => ({ opacity: shown.value, transform: [{ scale: 0.8 + 0.2 * shown.value }] }));
  return { ref, style };
}

/** Deux images : Android pose la taille après la place et la teinte, la copie attend d'être entière pour se montrer. */
const SEAT = 34;

/** La teinte d'un trajet : d'où il part, où il arrive. */
interface Skin { bg: [string, string]; edge: [string, string]; line: [number, number] }
const BARE: Skin = { bg: ['transparent', 'transparent'], edge: ['transparent', 'transparent'], line: [0, 0] };

/**
 * La copie qui vole : un rond (ou une pilule, un fil) qui change de place, de taille, de teinte et d'icône.
 * Elle part sans attendre React : l'écran qui s'en va commence déjà à s'effacer, un retard laisserait un trou.
 * Ses icônes, elles, se montent à l'image suivante ; l'anneau de départ garde la sienne jusque-là.
 */
function Traveller({ ring }: { ring: RingName }) {
  const stage = useContext(StageContext)!;
  const c = useColors();
  const colors = useRef(c);
  useLayoutEffect(() => {
    colors.current = c;
  }, [c]);
  const [flight, setFlight] = useState<Flight | null>(null);
  const x = useSharedValue(0);
  const y = useSharedValue(0);
  const w = useSharedValue(0);
  const h = useSharedValue(0);
  const skin = useSharedValue<Skin>(BARE);
  /** 0 à 1, sur la courbe de l'anneau : la teinte */
  const mix = useSharedValue(0);
  /** 0 à 1, régulier : le passage d'une icône à l'autre */
  const t = useSharedValue(0);
  const seen = useSharedValue(0);
  /** le trajet dont les icônes sont montées : celles d'avant ne se montrent pas dans le suivant */
  const iconsOf = useSharedValue(0);
  const busy = useRef(false);
  const stopped = useRef(false);

  useEffect(() => {
    const fly = (f: Flight) => {
      const { box: a, to, ms, tick } = f;
      const b = to.box;
      const one = ringColors(colors.current, f.look.tone);
      const two = ringColors(colors.current, to.look.tone);
      const dress: Skin = { bg: [one.bg, two.bg], edge: [one.edge, two.edge], line: [one.line, two.line] };
      // Reprise en vol : il repart d'où il est, sans revenir à sa place de départ.
      const flying = busy.current;
      busy.current = true;
      stopped.current = false;
      const dest = to.slot?.shown;
      const row = to.slot?.row;
      const rise = !f.slot && f.look.tone === 'glow';
      const landed = () => {
        busy.current = false;
        stage.landed(ring, tick && !stopped.current);
      };
      scheduleOnUI(() => {
        'worklet';
        const path = { duration: ms, easing: FIL };
        if (dest) dest.set(0);
        skin.set(dress);
        iconsOf.set(0);
        if (!flying) {
          x.set(a.x);
          y.set(a.y);
          w.set(a.w);
          h.set(a.h);
          seen.set(0);
        }
        mix.set(0);
        t.set(0);
        const show = flying || rise ? withTiming(1, { duration: ms * 0.3 }) : withDelay(SEAT, withTiming(1, { duration: 0 }));
        if (dest) seen.set(show);
        // Retour à ce qu'on avait touché : il s'éteint en y arrivant.
        else seen.set(withSequence(show, withDelay(ms * 0.55 - (flying || rise ? ms * 0.3 : SEAT), withTiming(0, { duration: ms * 0.4 }))));
        x.set(withTiming(b.x, path));
        y.set(withTiming(b.y, path));
        w.set(withTiming(b.w, path));
        h.set(withTiming(b.h, path));
        t.set(withTiming(1, { duration: ms, easing: Easing.linear }));
        mix.set(withTiming(1, path, (done) => {
          if (!done) return;
          // Posé : la vraie place s'allume et la copie s'éteint, dans la même image. Si la rangée n'a pas fini
          // d'arriver, la copie reste le temps qu'elle y soit : sans elle, l'anneau pâlirait juste après s'être posé.
          if (dest) dest.value = 1;
          const early = row ? 1 - row.value : 0;
          if (early > 0.02) seen.value = withDelay(early * MS.row, withTiming(0, { duration: MS.row }));
          else seen.value = 0;
          scheduleOnRN(landed);
        }));
      });
      setFlight(f);
    };
    stage.pilot(ring, {
      fly,
      aim: (b, ms) => {
        const path = { duration: ms, easing: Easing.out(Easing.cubic) };
        x.set(withTiming(b.x, path));
        y.set(withTiming(b.y, path));
      },
      stop: () => {
        busy.current = false;
        stopped.current = true;
        seen.set(withTiming(0, { duration: MS.out, ...SOFT }));
      },
    });
    return () => stage.pilot(ring, null);
  }, [stage, ring, seen, x, y, w, h, skin, mix, t, iconsOf]);

  // Les icônes du trajet sont là : elles se montrent, et l'anneau de départ s'éteint.
  useLayoutEffect(() => {
    if (!flight) return;
    const { id, slot } = flight;
    const from = slot?.shown;
    scheduleOnUI(() => {
      'worklet';
      iconsOf.set(id);
      if (from) from.set(withDelay(SEAT, withTiming(0, { duration: 0 })));
    });
  }, [flight, iconsOf]);

  const round = useAnimatedStyle(() => ({
    opacity: seen.value,
    width: w.value,
    height: h.value,
    borderRadius: Math.min(w.value, h.value) / 2,
    borderWidth: skin.value.line[0] + (skin.value.line[1] - skin.value.line[0]) * mix.value,
    borderColor: interpolateColor(mix.value, [0, 1], skin.value.edge),
    backgroundColor: interpolateColor(mix.value, [0, 1], skin.value.bg),
    transform: [{ translateX: x.value }, { translateY: y.value }],
  }));

  const id = flight?.id ?? -1;
  const a = flight?.look.icon;
  const b = flight?.to.look.icon;
  const same = a === b;
  const da = flight ? Math.min(flight.box.w, flight.box.h) : 1;
  const db = flight ? Math.min(flight.to.box.w, flight.to.box.h) : 1;
  const iconOut = useAnimatedStyle(() => ({
    opacity: iconsOf.value === id ? Math.max(0, 1 - t.value / 0.55) : 0,
    transform: [{ scale: Math.min(w.value, h.value) / da }],
  }));
  const iconIn = useAnimatedStyle(() => ({
    opacity: iconsOf.value !== id ? 0 : same ? 1 : Math.max(0, Math.min(1, (t.value - 0.3) / 0.5)),
    transform: [{ scale: Math.min(w.value, h.value) / db }],
  }));

  return (
    <Animated.View pointerEvents="none" importantForAccessibility="no-hide-descendants" style={[s.ring, round]}>
      {a && !same && (
        <Animated.View style={[s.icon, iconOut]}>
          <Icon name={a} size={flight!.look.iconPx ?? Math.round(da * 0.46)} color={flight!.look.tone === 'loss' ? c.loss : undefined} />
        </Animated.View>
      )}
      {b && (
        <Animated.View style={[s.icon, iconIn]}>
          <Icon name={b} size={flight!.to.look.iconPx ?? Math.round(db * 0.46)} color={flight!.to.look.tone === 'loss' ? c.loss : undefined} />
        </Animated.View>
      )}
    </Animated.View>
  );
}

const s = StyleSheet.create({
  ring: { position: 'absolute', left: 0, top: 0, alignItems: 'center', justifyContent: 'center' },
  icon: { position: 'absolute' },
});
