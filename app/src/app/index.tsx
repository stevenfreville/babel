// Accueil : la cité en plein écran, et par-dessus, selon le moment : l'accueil, Bâtir, la pose
// d'un chantier, l'amélioration d'un bâtiment, le chemin des paliers, la fiche de la tour (ses embellissements, et
// l'aperçu de chacun sur la cité), la fête d'un palier, le panneau du présage
// (une calamité en vue), le retour après une frappe (la scène rejouée, puis sa carte), la dernière brique d'un chantier
// fini (docs/derniere-brique.md), le focus en cours,
// les réglages (et leurs Mes applis, Autorisations), ou le panneau Dev. Une seule vue Godot reste montée en dessous.
// À l'ouverture, l'écran de chargement couvre tout jusqu'à ce que la cité soit dessinée (LoadingView).
// L'accueil est cinématique et épuré (docs/ui-guidelines.md, la première règle) : rien ne flotte au-dessus des
// bâtiments. Toucher un bâtiment ouvre sa fiche ; les flèches dorées et le sablier du chantier sont dans Bâtir.
// D'un écran à l'autre (docs/ui-guidelines.md, « Le mouvement ») : l'anneau doré voyage (RingRoot), la caméra glisse
// avec lui, ce qui part reste le temps de se fondre (Stay).

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { AppState, BackHandler, Dimensions, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { RTNGodotView } from '@preeternal/react-native-godot';
import {
  BUILDINGS, BuildingType, Kingdom, MENACE, building, buildingAt, buildingOn, demolish, isTower, missing,
  moveBuilding, moveError, pickAt, nearestFree, placeContext, placeError, previewFocus, repairAll, repairsWork, toFix,
  MenacePhase, menacePhase, sessionMinutes, startBuild, startFloor, startUpgrade,
} from '@/rules';
import { catchUp, getKingdom, update, useKingdom } from '@/kingdom/store';
import { AwayGain, noteLeaving, takeAwayGain } from '@/kingdom/away';
import { dropOldPalms, getFinished, reveal, useFinished } from '@/kingdom/finished';
import { sceneOrder } from '@/kingdom/late';
import { closeIdleSites, finishFocusIfDone, focusElapsed, getFocus, startFocus, stopFocus, useFocus } from '@/kingdom/focus';
import { menaceLevel, useMenace, useMenaceWatch } from '@/kingdom/menace';
import { Struck, stillHurt, takeStruck, useStruck } from '@/kingdom/struck';
import { type PlusMoment, finishIntro, getSettings, markPlusSeen, musicOn, replayIntro, useSettings } from '@/kingdom/settings';
import { guardAvailable, otherMusic } from '@/guard';
import { dismissBlocked, useBlocked, useFocusGuard } from '@/guard/focusGuard';
import { usePermissions } from '@/guard/usePermissions';
import { useCityPhoto } from '@/city/photo';
import { citySnapshot } from '@/city/snapshot';
import { useStorm } from '@/guard/storm';
import {
  Band, cityFlyHome, cityHome, cityMarks, cityMenace, cityMusic, cityPaused, playCalamity, cityRecenter, citySite, citySounds, cityState, cityTower, listenCamera, listenTaps, pauseCity, playFete, resumeCity, showBuilding, showCursor, showKingdom,
  showPlacement, startCity,
} from '@/city/godot';
import { AppsSheet } from '@/ui/AppsSheet';
import { BuildSheet } from '@/ui/BuildSheet';
import { BuildingSheet } from '@/ui/BuildingSheet';
import { CalamityCard } from '@/ui/CalamityCard';
import { CalamityView } from '@/ui/CalamityView';
import { DevMenu } from '@/ui/DevMenu';
import { FeteView } from '@/ui/FeteView';
import { FinishView } from '@/ui/FinishView';
import { FocusView } from '@/ui/FocusView';
import { LoadingView } from '@/ui/LoadingView';
import { Bubble, Fade, MS, RingRoot, RingsOff, SecondaryButton, Stay, T, useStage } from '@/ui/kit';
import { CalamityLine, HomeHud, bubbleTop } from '@/ui/HomeHud';
import { OmenSheet, omenTitle } from '@/ui/OmenSheet';
import { checkGlass } from '@/ui/frost';
import { FeedbackSheet } from '@/ui/FeedbackSheet';
import { HowSheet } from '@/ui/HowSheet';
import { LimitSheet, PromiseView } from '@/ui/IntroView';
import { NotifsSheet } from '@/ui/NotifsSheet';
import { PermsSheet } from '@/ui/PermsSheet';
import { PlusFrom, PlusSheet } from '@/ui/PlusSheet';
import { PrivacySheet } from '@/ui/PrivacySheet';
import { MoveSheet } from '@/ui/MoveSheet';
import { Pick, PlaceSheet } from '@/ui/PlaceSheet';
import { RepairSheet } from '@/ui/RepairSheet';
import { SettingsSheet } from '@/ui/SettingsSheet';
import { TierCard } from '@/ui/TierCard';
import { TiersSheet } from '@/ui/TiersSheet';
import { TowerPreview } from '@/ui/TowerPreview';
import { TowerSheet } from '@/ui/TowerSheet';
import { UpgradeSheet } from '@/ui/UpgradeSheet';
import { colors, setCityNight, space } from '@/ui/theme';
import { buildingIcon, headSite, theName } from '@/ui/words';
import { t } from '@/i18n';
import { feelPlace } from '@/feel';
import { askReviewOnce } from '@/review';
import { startStats, track } from '@/stats';
import { plusMomentDue, startPlus } from '@/plus';

type Mode =
  | { kind: 'home' }
  /** `start` : le choix au centre en ouvrant, quand on revient d'une fiche */
  | { kind: 'build'; start?: string }
  | { kind: 'place'; type: BuildingType | 'floor' }
  /** la fiche d'un bâtiment touché dans la cité : son état, et ce qu'on peut y faire ; `back` : là où revenir */
  | { kind: 'detail'; id: number; back: 'home' | 'build' }
  /** déplacer ce bâtiment, depuis sa fiche : gratuit ; `back` : là où revenir une fois posé */
  | { kind: 'move'; id: number; back: 'home' | 'build' }
  /** la fiche d'amélioration d'un bâtiment ; `back` : là où revenir, `fromDetail` : ouverte depuis sa fiche */
  | { kind: 'upgrade'; id: number; back: 'home' | 'build'; fromDetail?: true }
  /** réparer toute la cité d'un coup : ce qu'il reste, puis on lance */
  | { kind: 'repair' }
  /** le chemin des paliers, ouvert depuis la pilule du palier */
  | { kind: 'tiers' }
  /**
   * la fiche de la tour, touchée dans la cité : ses embellissements. `see` : l'aperçu de l'un d'eux sur la cité (son
   * rang dans EMBELLISH, à partir de 1), la fiche revient ensuite ; `back` : là où revenir en fermant
   */
  | { kind: 'tower'; back: 'home' | 'build'; see: number | null }
  /**
   * un chantier fini attend sa dernière brique (scene) ; puis l'accueil revient (hud) et ses habitants montent (count).
   * `pop` : les habitants gagnés, que le compteur retient jusque-là.
   */
  | { kind: 'finish'; id: number; pop: number; phase: 'scene' | 'hud' | 'count' }
  /** un palier atteint : la fête sur la cité (show), puis son bilan (card). `id` : une fête par passage. */
  | { kind: 'fete'; id: number; tier: number; phase: 'show' | 'card' }
  /** une calamité a frappé pendant l'absence : la scène rejouée (show), puis sa carte (card) */
  | { kind: 'calamity'; id: number; struck: Struck; phase: 'show' | 'card' }
  /** le panneau du présage : une calamité en vue, « Bloquer 1 h » ou « Plus tard » */
  | { kind: 'omen' }
  /** les réglages, et ce qu'ils ouvrent par-dessus (on y revient) */
  | { kind: 'settings' }
  | { kind: 'apps' }
  | { kind: 'perms' }
  | { kind: 'how' }
  | { kind: 'notifs' }
  | { kind: 'feedback' }
  | { kind: 'privacy' }
  // Calamity+ (lot 7) : ouvert à un moment de vente ou depuis Réglages ; on revient d'où on vient
  | { kind: 'plus'; from: PlusFrom; back: 'home' | 'settings' }
  | { kind: 'dev' }
  /** le premier lancement (lot 3) : la promesse en plein écran, puis les applis, la limite, les autorisations */
  | { kind: 'intro'; step: IntroStep };

type IntroStep = 'promise' | 'apps' | 'limit' | 'perms';

const HOME: Mode = { kind: 'home' };
/** Le palier de la Ville (TIERS) : son seuil est un moment de vente de Calamity+. */
const VILLE = 2;
const INTRO: Mode = { kind: 'intro', step: 'promise' };

/** La taille de l'anneau qui naît autour d'un bâtiment touché, en dp. */
const TAP_RING = 44;

/** Un royaume tout neuf : rien que le socle, rien en file, aucun focus ni calamité encore. */
function freshKingdom(k: Kingdom): boolean {
  return k.queue.length === 0 && k.doneFacts.length === 0 && k.buildings.every((b) => b.base);
}

/** Après le premier dessin du royaume, le temps que Godot compile ses shaders, cadre la vue et floute le verre. */
const SETTLE_MS = 600;
/**
 * Si la cité ne dit jamais qu'elle est dessinée, l'écran de chargement s'en va quand même. Large : à 20 s, une
 * machine lente découvrait un désert vide à la place de sa cité. Un moteur en panne, lui, est dit tout de suite (failed).
 */
const LOAD_CAP_MS = 45_000;

const sameDay = (a: number, b: number) => new Date(a).toDateString() === new Date(b).toDateString();

/** Elle rôde encore : la dernière frappe est d'aujourd'hui et le scroll du jour est toujours au-delà du seuil. */
function prowling(struck: Struck, phase: MenacePhase): boolean {
  return phase === 'frappe' && sameDay(struck.cals[struck.cals.length - 1]!.at, Date.now());
}

/**
 * Les minutes d'applis au-delà de la limite : au moins le seuil de la plus forte frappe ; le jour même, le
 * compteur du moment s'il dit plus.
 */
function overLimit(struck: Struck, nowOver: number): number {
  const top = Math.max(...struck.cals.map((c) => c.level));
  const at = MENACE.firstCalamityAfter + MENACE.calamityEvery * (top - 1);
  const today = sameDay(struck.cals[struck.cals.length - 1]!.at, Date.now());
  return Math.round(today ? Math.max(at, nowOver) : at);
}

export default function Home() {
  const insets = useSafeAreaInsets();
  const kingdom = useKingdom();
  const focus = useFocus();
  // Le temps d'applis du jour, relu au retour dans l'appli et toutes les 30 s ; le ciel s'assombrit avec.
  useMenaceWatch();
  const menace = useMenace();
  // Pendant un focus, les applis suivies sont bloquées : ouvrir l'une d'elles ramène ici (étape 3 du lot 1).
  useFocusGuard();
  const blocked = useBlocked();
  const blockedRef = useRef(blocked);
  useEffect(() => {
    blockedRef.current = blocked;
  }, [blocked]);
  const settings = useSettings();
  const { apps } = settings;
  const { perms } = usePermissions();
  // Le premier lancement, sur un royaume tout neuf ; un joueur qui avait déjà une cité ne le voit pas.
  const [mode, setMode] = useState<Mode>(() => (!getSettings().introDone && freshKingdom(getKingdom()) ? INTRO : HOME));
  useEffect(() => {
    if (!getSettings().introDone && !freshKingdom(getKingdom())) finishIntro();
    startStats();
    startPlus();
  }, []);
  const [pick, setPick] = useState<Pick | null>(null);
  // ready : Godot répond (on peut lui parler). loaded : le royaume est dessiné et posé, l'écran de chargement
  // s'efface ; les scènes de l'ouverture (frappe rejouée, présage, fête) et les bulles attendent ce moment.
  const [ready, setReady] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const [loadGone, setLoadGone] = useState(false);
  const [fps, setFps] = useState<number | null>(null);
  // La cité n'a pas démarré : l'appli le dit, avec « Réessayer ». Le détail va dans le journal.
  const [failed, setFailed] = useState(false);
  const [toast, setToast] = useState<string | null>(null);
  // Ce que la cité a produit pendant l'absence, montré au retour (HomeHud).
  const [away, setAway] = useState<AwayGain | null>(null);
  // La cité que l'accueil ou le focus laisse visible : Godot y centre la tour.
  const [viewBand, setViewBand] = useState<Band | null>(null);
  // La hauteur du tiroir Bâtir : la cité se cadre au-dessus.
  const [trayH, setTrayH] = useState(0);
  const [now, setNow] = useState(() => Date.now());
  const listening = useRef(false);
  // La vue d'accueil déplacée au doigt : le disque « recentrer » apparaît à gauche de Bâtir.
  const [camMoved, setCamMoved] = useState(false);
  // L'anneau qui voyage d'un écran à l'autre.
  const stage = useStage();
  // Les chantiers finis qui attendent leur dernière brique, et les palmes des toits neufs (kingdom/finished.ts).
  const { late, palms } = useFinished();
  // Où en est le chantier suivant après un focus arrêté : dit une fois la dernière brique posée.
  const afterFinish = useRef<string | null>(null);
  // La fête d'un palier : le palier déjà fêté (celui d'avant, si une brique attend encore depuis la dernière fois),
  // la dernière fête lancée dans la cité et celle qui tourne (elle ne compte son temps qu'une fois lancée).
  const [seenTier, setSeenTier] = useState(() => {
    const due = getFinished().late.tier;
    return due !== undefined ? Math.min(due, kingdom.tier) - 1 : kingdom.tier;
  });
  const feteLaunched = useRef(0);
  const [feteRunning, setFeteRunning] = useState(0);
  // Le mode courant pour les rappels de Godot et du bouton retour, mis à jour après chaque rendu.
  const modeRef = useRef(mode);
  const focusRef = useRef(focus);
  const movedRef = useRef(camMoved);
  useEffect(() => {
    modeRef.current = mode;
    focusRef.current = focus;
    movedRef.current = camMoved;
  }, [mode, focus, camMoved]);

  // Un toucher sur la cité. Pendant la pose : la parcelle choisie, dorée si elle convient, braise sinon.
  // À l'accueil et dans Bâtir : un bâtiment (ruine et chantier compris) ouvre sa fiche. Fiche ouverte,
  // toucher un autre bâtiment passe à la sienne. La tour a la sienne aussi : ses embellissements.
  // Sur le sol, la cité donne le point touché (gx, gz, en mètres) : les règles en font une parcelle.
  const onTap = useCallback((i: number, j: number, x?: number, y?: number, gx?: number, gz?: number) => {
    const m = modeRef.current;
    const ground = gx !== undefined && gz !== undefined;
    if (m.kind === 'place' && m.type !== 'floor') {
      const k = getKingdom();
      const at = ground ? pickAt(k, m.type, gx, gz) : { i, j, err: placeError(k, m.type, i, j) };
      setPick(at);
      showCursor(k, m.type, at.i, at.j, at.err === null);
      return;
    }
    if (m.kind === 'move') {
      const k = getKingdom();
      const b = building(k, m.id);
      if (!b) return;
      // Sa propre place compte comme libre : on peut le décaler d'un cran.
      const at = ground ? pickAt(k, b.type, gx, gz, placeContext(k, m.id)) : { i, j, err: moveError(k, m.id, i, j) };
      if (at.err === 'notBuilt') return;
      setPick({ i: at.i, j: at.j, err: at.err });
      showCursor(k, b.type, at.i, at.j, at.err === null, b.id);
      return;
    }
    if ((m.kind === 'home' || m.kind === 'build' || m.kind === 'detail') && !focusRef.current) {
      const b = ground ? buildingOn(getKingdom(), gx, gz) : buildingAt(getKingdom(), i, j);
      if (!b && (ground || !isTower(i, j))) return;
      // L'anneau de la fiche part du doigt, et y retourne en fermant : la caméra revient à la vue d'où l'on a touché,
      // sauf si elle avait été déplacée. D'une fiche à l'autre, il reste en tête du panneau et change d'icône.
      if (m.kind === 'detail') stage.forget('fiche');
      else if (x !== undefined && y !== undefined) {
        const { width, height } = Dimensions.get('window');
        const box = { x: x * width - TAP_RING / 2, y: y * height - TAP_RING / 2, w: TAP_RING, h: TAP_RING };
        stage.from('fiche', box, { tone: 'glow', icon: b ? buildingIcon(b.type) : 'tour' }, !movedRef.current);
      }
      const back = m.kind === 'detail' ? m.back : m.kind;
      if (b) {
        setMode({ kind: 'detail', id: b.id, back });
        return;
      }
      // La tour : le cadre doré du bâtiment qu'on regardait s'en va, la caméra monte à son sommet.
      if (m.kind === 'detail') showBuilding(null);
      track('tower_sheet');
      setMode({ kind: 'tower', back, see: null });
    }
  }, [stage]);

  // Démarrage de Godot, puis un coup d'œil régulier : la cité est prête quand elle répond, chargée quand
  // elle a dessiné le royaume (son « ready »). Toutes les 250 ms au chargement, puis chaque seconde.
  const launchCity = useCallback(() => {
    startCity()
      .then((ok) => setFailed(!ok))
      .catch((e) => {
        console.warn('La cité ne démarre pas', e);
        setFailed(true);
      });
  }, []);
  useEffect(() => {
    launchCity();
    let drawn = false;
    let settle: ReturnType<typeof setTimeout> | undefined;
    const tick = () => {
      if (cityPaused()) return;
      cityState()
        .then((json) => {
          if (!json) return;
          const st = JSON.parse(json) as { fps: number; ready?: boolean; night?: number; glass?: number };
          setFps(st.fps);
          checkGlass(st.glass);
          if (typeof st.night === 'number') setCityNight(st.night > 0.5);
          setReady(true);
          if (!listening.current) {
            listening.current = true;
            listenTaps(onTap).catch((e) => console.warn('Touchers de la cité non écoutés', e));
            listenCamera(setCamMoved).catch((e) => console.warn('Caméra de la cité non écoutée', e));
          }
          if (st.ready && !drawn) {
            drawn = true;
            settle = setTimeout(() => setLoaded(true), SETTLE_MS);
            clearInterval(timer);
            timer = setInterval(tick, 1000);
          }
        })
        .catch((e) => console.warn('État de la cité illisible', e));
    };
    let timer = setInterval(tick, 250);
    const cap = setTimeout(() => setLoaded(true), LOAD_CAP_MS);
    return () => {
      clearInterval(timer);
      clearTimeout(settle);
      clearTimeout(cap);
    };
  }, [onTap, launchCity]);

  const finish = useCallback(() => {
    // Ce qu'il a fini attend sa dernière brique (finished.ts) ; sinon une simple bulle.
    const calm = getFocus()?.calm;
    const r = finishFocusIfDone();
    if (r && !r.done.length) setToast(t(calm ? 'home.calmDone' : 'home.focusDone'));
  }, []);

  // L'orage appli fermée (étape 4 du lot 1) : les calamités notées par le natif se rejouent à l'ouverture,
  // et un « Bloquer 1 h » lancé d'une notification devient le focus en cours.
  useStorm(kingdom, settings, finish);

  // Chaque retour dans l'appli (0 : l'ouverture) : le panneau du présage s'ouvre une fois par retour.
  const [awake, setAwake] = useState(0);

  // Revenu passif : on rattrape le temps à l'ouverture et chaque minute. Godot en pause en arrière-plan.
  useEffect(() => {
    // Au retour, la bulle « Pendant ton absence » ; un second « active » sans départ ne l'efface pas.
    const welcome = () => {
      const gain = takeAwayGain(getKingdom());
      if (gain) setAway(gain);
      dropOldPalms();
    };
    const first = setTimeout(() => {
      finish();
      catchUp();
      welcome();
      // Après le message de l'absence : ce qu'il rend n'a pas été produit par la cité.
      closeIdleSites();
    }, 0);
    const timer = setInterval(() => {
      catchUp();
      dropOldPalms();
    }, 60_000);
    const sub = AppState.addEventListener('change', (s) => {
      if (s === 'active') {
        resumeCity();
        finish();
        catchUp();
        welcome();
        setAwake((n) => n + 1);
      } else {
        pauseCity();
        noteLeaving(getKingdom());
        setAway(null);
      }
    });
    return () => {
      clearTimeout(first);
      clearInterval(timer);
      sub.remove();
    };
  }, [finish]);

  // Pendant le focus : l'horloge chaque seconde, et la fin du focus dès qu'elle arrive.
  useEffect(() => {
    if (!focus) return;
    const timer = setInterval(() => {
      setNow(Date.now());
      finish();
    }, 1000);
    return () => clearInterval(timer);
  }, [focus, finish]);

  // Le royaume montré : pendant un focus, les chantiers avancent déjà (par quart de minute).
  const step = focus ? Math.floor(focusElapsed(focus, now) * 4) / 4 : 0;
  const preview = useMemo(() => (focus ? previewFocus(kingdom, step) : null), [kingdom, focus, step]);
  const shown = preview?.kingdom ?? kingdom;
  // Ce qui est fini reste dans son échafaudage jusqu'à la dernière brique, même fini au milieu de ce focus.
  const held = useMemo(() => [...late.done, ...(preview?.report.done ?? [])], [late, preview]);
  const palmIds = useMemo(() => palms.map((p) => p.id), [palms]);

  // Le sablier au-dessus de la réparation en cours : seulement dans Bâtir (et Réparer la cité) ; l'accueil reste nu.
  const tagsOn = !focus && (mode.kind === 'build' || mode.kind === 'repair');
  // Pendant un déplacement, le bâtiment est soulevé : seul son fantôme reste, là où le doigt le pose.
  const lifted = mode.kind === 'move' && !focus ? mode.id : undefined;
  // L'aperçu d'un embellissement (la fiche de la tour) : la cité se dessine à cette marche. Elle redevient la vraie
  // une fois le voile de la fiche retombé dessus, pour que le décor ne change pas à vue.
  const see = !focus && mode.kind === 'tower' ? mode.see : null;
  const [seen, setSeen] = useState<number | null>(null);
  useEffect(() => {
    const t = setTimeout(() => setSeen(see), see === null ? MS.veil : 0);
    return () => clearTimeout(t);
  }, [see]);
  useEffect(() => {
    if (ready) showKingdom(shown, tagsOn, lifted, held, palmIds, seen ?? undefined);
  }, [shown, ready, tagsOn, lifted, held, palmIds, seen]);

  // Trois moments peuvent attendre le joueur, un seul à la fois : la dernière brique, puis la fête du palier, puis la
  // calamité. Le reste (présage, bulles, note, photo) passe après.
  const lateDue = late.done.length > 0;
  const finishDue = lateDue && loaded && !focus && mode.kind === 'home';
  const tierDue = kingdom.tier > seenTier;
  const momentDue = lateDue || tierDue;
  useEffect(() => {
    if (!finishDue) return;
    const t = setTimeout(() => {
      const now = getFinished().late;
      // Une calamité a tout abattu entre-temps : plus rien à poser.
      if (sceneOrder(getKingdom(), now.done).length) setMode({ kind: 'finish', id: Date.now(), pop: now.pop, phase: 'scene' });
      else reveal(now.done);
    }, 0);
    return () => clearTimeout(t);
  }, [finishDue]);
  // Un focus lancé d'une notification pendant la scène : elle reprendra après lui.
  useEffect(() => {
    if (!focus || mode.kind !== 'finish') return;
    const t = setTimeout(() => setMode(HOME), 0);
    return () => clearTimeout(t);
  }, [focus, mode.kind]);

  // La calamité qui vient avec le scroll (docs/calamites.md) : la petite pilule dès qu'elle approche (aux trois
  // quarts de la limite), avec les minutes avant la frappe dès le présage. Jamais son nom. Le panneau du présage
  // ne reste ouvert que tant qu'elle est en vue (à minuit, elle part).
  const { phase, approach, strikeIn } = menacePhase(menace.minutes, menace.limit, menace.late, menace.calm);
  const inSight = phase === 'approche' || phase === 'presage' || phase === 'frappe';
  const calamity: CalamityLine | null = inSight
    ? { text: omenTitle(phase), strikeIn: phase === 'approche' ? null : strikeIn }
    : null;
  const omenOpen = mode.kind === 'omen' && inSight;
  // L'accès à l'usage coupé (Android peut le reprendre) : plus rien n'est compté ni bloqué, l'accueil le dit au lieu
  // d'afficher une Menace à 0.
  const blind = guardAvailable && perms !== null && !perms.usage && apps.length > 0;

  // Le retour après une frappe (lot 2) : dès que l'accueil est libre (cité prête, pas de focus, rien d'ouvert),
  // la scène rejouée puis la carte. Une dernière brique ou une fête passent d'abord.
  const pendingStruck = useStruck();
  useEffect(() => {
    if (!pendingStruck || !loaded || focus || mode.kind !== 'home' || momentDue) return;
    const t = setTimeout(() => {
      const struck = takeStruck();
      if (struck) setMode({ kind: 'calamity', id: Date.now(), struck, phase: 'show' });
    }, 0);
    return () => clearTimeout(t);
  }, [pendingStruck, loaded, focus, mode.kind, momentDue]);

  // Les bâtiments à réparer se montrent dans la cité, une petite pastille immobile au-dessus de chacun (Steven,
  // 17 décembre) : à l'accueil et dans Bâtir, une fois passé ce qui attend le joueur. Partout ailleurs, la cité est nue.
  const marksOn = !focus && !momentDue && !pendingStruck && (mode.kind === 'home' || mode.kind === 'build' || mode.kind === 'repair');
  const marks = useMemo(() => (marksOn ? toFix(kingdom) : []), [kingdom, marksOn]);
  useEffect(() => {
    if (ready) cityMarks(marks);
  }, [marks, ready]);

  // La vue d'accueil, cadrée dans la cité visible : au-dessus du tiroir quand Bâtir est ouvert.
  // Rappelée en revenant d'une fiche d'amélioration (la caméra était partie sur un bâtiment).
  const settingsOpen = mode.kind === 'settings' || mode.kind === 'apps' || mode.kind === 'perms' || mode.kind === 'how'
    || mode.kind === 'notifs' || mode.kind === 'feedback' || mode.kind === 'privacy';
  // La fiche de la tour : la caméra au sommet. L'aperçu d'un embellissement la ramène sur la cité. Entre les deux, elle
  // attend que la cité soit redessinée (`seen` rejoint `see`) : rien ne se fige au milieu de son trajet.
  const towerView = !focus && mode.kind === 'tower' && see === null && seen === null;
  const homeView = !focus && !finishDue && (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'repair'
    || mode.kind === 'tiers' || (mode.kind === 'tower' && see !== null && seen !== null) || mode.kind === 'fete' || mode.kind === 'calamity' || mode.kind === 'omen'
    || mode.kind === 'intro' || settingsOpen);
  // Au premier lancement, l'accueil n'a pas encore mesuré sa bande : une bande par défaut sous la barre d'état.
  const bandTop = viewBand?.top ?? insets.top + 16;
  const sheetOpen = (mode.kind === 'build' || mode.kind === 'repair' || mode.kind === 'tiers' || (mode.kind === 'tower' && see === null) || omenOpen
    || settingsOpen || ((mode.kind === 'fete' || mode.kind === 'calamity') && mode.phase === 'card')
    || (mode.kind === 'intro' && mode.step !== 'promise')) && !focus;
  // Un panneau fermé : le prochain ne part pas de sa hauteur, la caméra attend qu'il se mesure.
  const [hadSheet, setHadSheet] = useState(sheetOpen);
  if (hadSheet !== sheetOpen) {
    setHadSheet(sheetOpen);
    if (!sheetOpen) setTrayH(0);
  }
  const bandBottom = (sheetOpen && trayH > 0 ? trayH : viewBand?.bottom) ?? insets.bottom + 120;
  // Un panneau qui s'ouvre et ne s'est pas encore mesuré : la caméra l'attend. Sinon, de « Placer » à Bâtir, elle
  // partirait vers la vue d'accueil avant de remonter.
  const unmeasured = sheetOpen && trayH <= 0;
  // Pendant le focus, gros plan sur le chantier en tête de file ; il suit la file quand un chantier finit.
  const head = focus ? shown.queue[0] : undefined;
  const headB = head?.kind === 'building' ? building(shown, head.id) : undefined;
  const siteFloor = head?.kind === 'floor';
  const siteI = headB?.i ?? 0;
  const siteJ = headB?.j ?? 0;
  const siteType = headB?.type;
  // La caméra glisse à chaque changement, du même temps que l'anneau : plus long pour quitter le chantier d'un focus,
  // tout de suite tant que l'écran de chargement la cache.
  const loadedRef = useRef(loaded);
  const fromSite = useRef(false);
  useEffect(() => {
    loadedRef.current = loaded;
  }, [loaded]);
  const summitTop = insets.top + space.sm;
  useEffect(() => {
    if (!ready || bandTop <= 0 || bandBottom <= 0 || (unmeasured && loadedRef.current)) return;
    const band = { top: bandTop, bottom: bandBottom };
    if (focus && (siteFloor || siteType)) {
      fromSite.current = true;
      citySite(siteFloor || !siteType ? 'floor' : { i: siteI, j: siteJ, type: siteType }, band);
    } else if (towerView) {
      fromSite.current = false;
      cityTower({ top: summitTop, bottom: bandBottom }).catch((e) => console.warn('La caméra ne monte pas sur la tour', e));
    } else if (homeView || focus) {
      cityHome(band, !loadedRef.current ? 0 : fromSite.current ? MS.ringFar : MS.camera);
      fromSite.current = false;
    }
  }, [ready, bandTop, bandBottom, unmeasured, homeView, towerView, summitTop, focus, siteFloor, siteI, siteJ, siteType]);

  // La calamité qui vient avec le scroll : le ciel qui s'assombrit, et la masse qui marche vers la cité.
  const storm = menace.calm ? 0 : menaceLevel(menace.minutes, menace.limit);
  useEffect(() => {
    if (ready) void cityMenace(storm, approach, phase);
  }, [ready, storm, approach, phase]);

  // Les sons de la cité : elle se tait tant qu'on ne lui a rien dit, puis suit « Sons » dans Réglages.
  const soundsOn = !settings.mute;
  useEffect(() => {
    if (ready) citySounds(soundsOn).catch((e) => console.warn('Sons de la cité non réglés', e));
  }, [ready, soundsOn]);

  // Sa musique, réglée à part. Elle se tait si la personne écoute déjà quelque chose : on regarde à l'ouverture, et à
  // chaque retour dans l'appli (awake), parce que c'est ailleurs qu'on lance sa musique.
  const music = musicOn(settings);
  useEffect(() => {
    if (!ready) return;
    let here = true;
    (music ? otherMusic().catch(() => false) : Promise.resolve(true))
      .then((other) => (here ? cityMusic(music && !other) : false))
      .catch((e) => console.warn('Musique de la cité non réglée', e));
    return () => {
      here = false;
    };
  }, [ready, music, awake]);

  // La photo de la cité pour le widget et l'écran verrouillé : à l'accueil nu, caméra au repos (city/photo.ts).
  const look = useMemo(() => `${JSON.stringify(citySnapshot(shown, false, undefined, held, palmIds))}|${storm.toFixed(2)}|${approach.toFixed(2)}|${phase}`,
    [shown, held, palmIds, storm, approach, phase]);
  useCityPhoto(ready && loaded && !focus && mode.kind === 'home' && !momentDue && !camMoved, look);

  // Au présage, le panneau s'ouvre tout seul en revenant dans l'appli, une fois par retour, à l'accueil seulement.
  const omenSeen = useRef(-1);
  useEffect(() => {
    if (!loaded || focus || phase !== 'presage' || mode.kind !== 'home' || momentDue || omenSeen.current === awake) return;
    omenSeen.current = awake;
    setMode({ kind: 'omen' });
  }, [loaded, focus, phase, mode.kind, momentDue, awake]);

  // Les bulles attendent la fin du chargement, et de la dernière brique : leur temps ne compte qu'une fois visibles.
  const toastShown = loaded && !finishDue && mode.kind !== 'finish' ? toast : null;
  useEffect(() => {
    if (!toastShown) return;
    const t = setTimeout(() => setToast(null), 4000);
    return () => clearTimeout(t);
  }, [toastShown]);

  // La bulle de l'absence passe après les autres (fin du focus, calamité), à l'accueil seulement, puis s'en va.
  const awayShown = away && loaded && !toast && mode.kind === 'home' && !momentDue && !focus ? away : null;
  useEffect(() => {
    if (!awayShown) return;
    const t = setTimeout(() => setAway(null), 5000);
    return () => clearTimeout(t);
  }, [awayShown]);

  const goHome = useCallback(() => setMode(HOME), []);
  // La fiche de la tour : l'aperçu d'un embellissement sur la cité, le retour à la fiche, puis d'où l'on venait.
  const seeStep = useCallback((level: number) => {
    track('tower_preview', { level });
    setMode((m) => (m.kind === 'tower' ? { ...m, see: level } : m));
  }, []);
  const endSee = useCallback(() => setMode((m) => (m.kind === 'tower' ? { ...m, see: null } : m)), []);
  const closeTower = useCallback(() => setMode((m) => (m.kind === 'tower' ? { kind: m.back } : m)), []);
  const onLoadGone = useCallback(() => setLoadGone(true), []);
  const toSettings = useCallback(() => setMode({ kind: 'settings' }), []);
  const toRepairs = useCallback(() => setMode({ kind: 'repair' }), []);

  // Un palier de plus (fin d'un focus, ou le panneau Dev) : la cité fait la fête, une fois la dernière brique posée.
  // Le palier ne redescend jamais ; s'il recule (« Recommencer » du panneau Dev), on le note sans fête.
  const finishing = lateDue || mode.kind === 'finish';
  useEffect(() => {
    const tier = kingdom.tier;
    if (tier === seenTier || finishing) return;
    const t = setTimeout(() => {
      setSeenTier(tier);
      if (tier < seenTier) return;
      track('tier_reached', { tier });
      setMode({ kind: 'fete', id: Date.now(), tier, phase: 'show' });
    }, 0);
    return () => clearTimeout(t);
  }, [kingdom.tier, seenTier, finishing]);

  // La fin de la scène : si une fête ou une calamité attend, elle enchaîne sans montrer l'accueil entre les deux.
  const next = tierDue || !!pendingStruck;
  const flyHome = (ms: number) => { cityFlyHome({ top: bandTop, bottom: bandBottom }, ms); };
  const finishHud = () => { if (!next) setMode((m) => (m.kind === 'finish' ? { ...m, phase: 'hud' } : m)); };
  const finishCount = () => { if (!next) setMode((m) => (m.kind === 'finish' ? { ...m, phase: 'count' } : m)); };
  const finishEnd = () => {
    if (afterFinish.current && !next) setToast(afterFinish.current);
    afterFinish.current = null;
    setMode((m) => (m.kind === 'finish' ? HOME : m));
  };

  // Calamity+ : ouvert depuis Réglages, ou à un moment de vente, une fois chacun (en sommeil : PLUS_FOR_SALE).
  const openPlus = useCallback((from: PlusFrom, back: 'home' | 'settings') => {
    if (from === 'house' || from === 'ville') markPlusSeen(from);
    // Le seuil de la Ville passé, l'écran de la première maison n'a plus lieu d'être.
    if (from === 'ville') markPlusSeen('house');
    setMode({ kind: 'plus', from, back });
  }, []);
  const closePlus = useCallback(() => setMode((m) => {
    if (m.kind !== 'plus') return m;
    return m.back === 'settings' ? { kind: 'settings' } : HOME;
  }), []);
  // Les moments de vente (docs/pret-a-sortir.md) : la première maison bâtie par le joueur, puis le seuil de la Ville,
  // de retour sur la cité, une fois la bulle partie. Jamais dans la demi-heure d'une calamité, jamais pendant un focus.
  // Un seul écran de vente par visite : un autre moment attendra la prochaine ouverture.
  const calmUntil = useRef(0);
  const plusShown = useRef(false);
  useEffect(() => {
    if (mode.kind === 'calamity') calmUntil.current = Date.now() + 30 * 60_000;
    if (mode.kind === 'plus') plusShown.current = true;
  }, [mode.kind]);
  const plusDue: PlusMoment | null = !settings.introDone ? null
    : kingdom.tier >= VILLE ? (plusMomentDue('ville', settings) ? 'ville' : null)
      : kingdom.buildings.some((b) => b.type === 'house' && !b.base && b.state === 'built') && plusMomentDue('house', settings) ? 'house'
        : null;
  useEffect(() => {
    if (!plusDue || plusShown.current || mode.kind !== 'home' || momentDue || focus || !loaded || toast || Date.now() < calmUntil.current) return;
    // Un temps de pause : une calamité rejouée à l'ouverture passe devant.
    const t = setTimeout(() => openPlus(plusDue, 'home'), 1500);
    return () => clearTimeout(t);
  }, [plusDue, mode.kind, momentDue, focus, loaded, toast, openPlus]);

  // La note du store (review.ts) : une seule fois, de retour sur la cité après la carte d'un palier.
  const reviewDue = useRef(false);
  useEffect(() => {
    if (mode.kind === 'fete') reviewDue.current = true;
    else if (reviewDue.current && mode.kind === 'home' && !focus) {
      reviewDue.current = false;
      askReviewOnce();
    }
  }, [mode.kind, focus]);

  // La fête se lance dans la cité dès qu'elle est prête (à l'ouverture de l'appli, Godot démarre encore).
  useEffect(() => {
    if (mode.kind !== 'fete' || mode.phase !== 'show' || !loaded || focus || feteLaunched.current === mode.id) return;
    const id = mode.id;
    feteLaunched.current = id;
    playFete().then(() => setFeteRunning(id));
  }, [mode, loaded, focus]);

  const toFeteCard = useCallback(() => setMode((m) => (m.kind === 'fete' ? { ...m, phase: 'card' } : m)), []);
  const toCalamityCard = useCallback(() => setMode((m) => (m.kind === 'calamity' ? { ...m, phase: 'card' } : m)), []);

  const pickType = (type: BuildingType | 'floor') => {
    // La grille et la caméra viennent une fois le panneau mesuré (onBand) : un seul trajet, avec l'anneau.
    setPick(null);
    setMode({ kind: 'place', type });
  };

  // Le premier lancement, étape par étape. Sans le module natif (pas Android), pas d'applis à choisir :
  // de la promesse, on passe tout droit à la première maison, à poser avec un focus de 25 min proposé.
  const introNext = (step: IntroStep | 'house') => {
    track('intro_step', { step });
    if (step === 'house' || (step === 'apps' && !guardAvailable)) {
      finishIntro();
      pickType('house');
    } else setMode({ kind: 'intro', step });
  };
  const introBack = useCallback(() => {
    const m = modeRef.current;
    if (m.kind !== 'intro' || m.step === 'promise') return false;
    const back: Record<IntroStep, IntroStep> = { promise: 'promise', apps: 'promise', limit: 'apps', perms: 'limit' };
    setMode({ kind: 'intro', step: back[m.step] });
    return true;
  }, []);

  // Une fois le panneau de pose mesuré : la caméra cadre la zone dans la cité qui reste visible.
  const onBand = useCallback((band: Band) => {
    const m = modeRef.current;
    // Un étage n'a pas de case à choisir : la vue se cadre sur la tour, au-dessus du panneau.
    if (m.kind === 'place' && m.type === 'floor') cityHome(band);
    else if (m.kind === 'place') showPlacement(m.type, getKingdom(), band);
  }, []);

  const backToBuild = useCallback(() => {
    const m = modeRef.current;
    showPlacement(null, getKingdom());
    setPick(null);
    setMode({ kind: 'build', start: m.kind === 'place' ? m.type : undefined });
  }, []);

  // Le chantier qu'on vient de lancer est en tête : le blocage dure ce qu'il lui faut (Steven, 14 décembre : plus de
  // durée à choisir), et part avec lui (17 décembre : un chantier n'attend jamais).
  const blockForSite = () => startFocus(sessionMinutes(getKingdom().queue[0]!.minutesLeft));
  const confirm = () => {
    if (mode.kind !== 'place') return;
    const type = mode.type;
    const r = update((k) => (type === 'floor' ? startFloor(k) : pick ? startBuild(k, type, pick.i, pick.j) : null));
    if (!r?.ok) {
      setToast(t('home.buildCannot'));
      return;
    }
    showPlacement(null, getKingdom());
    setPick(null);
    setMode(HOME);
    blockForSite();
  };

  // La fiche d'amélioration, une fois mesurée : la caméra va sur le bâtiment, cerclé d'or. Pas de fantôme du
  // bâtiment suivant : posé sur l'ancien, il brouillait tout (la fiche montre déjà avant et après).
  const onUpgradeBand = useCallback((band: Band) => {
    const m = modeRef.current;
    if (m.kind !== 'upgrade') return;
    const b = building(getKingdom(), m.id);
    if (b) showBuilding(b, band);
  }, []);

  const closeUpgrade = useCallback(() => {
    const m = modeRef.current;
    if (m.kind === 'upgrade' && m.fromDetail) {
      setMode({ kind: 'detail', id: m.id, back: m.back });
      return;
    }
    showBuilding(null);
    if (m.kind !== 'upgrade') return setMode(HOME);
    const from = building(getKingdom(), m.id)?.type;
    setMode(m.back === 'build' ? { kind: 'build', start: from } : HOME);
  }, []);

  // La fiche d'un bâtiment, une fois mesurée : la caméra va sur lui, cerclé d'or.
  const onDetailBand = useCallback((band: Band) => {
    const m = modeRef.current;
    if (m.kind !== 'detail') return;
    const b = building(getKingdom(), m.id);
    if (b) showBuilding(b, band);
  }, []);

  const closeDetail = useCallback(() => {
    const m = modeRef.current;
    showBuilding(null);
    setMode(m.kind === 'detail' ? { kind: m.back } : HOME);
  }, []);

  // « Réparer » ou « Relever » : toute la cité se répare d'un coup, ce bâtiment d'abord.
  const startDetail = () => {
    if (mode.kind !== 'detail') return;
    const id = mode.id;
    const left = update((k) => repairAll(k, id));
    if (left <= 0) {
      setToast(t('home.buildCannot'));
      return;
    }
    showBuilding(null);
    setMode(HOME);
    startFocus(sessionMinutes(left));
  };

  // « Déplacer » dans la fiche : la grille dorée, le fantôme sur sa place actuelle, puis une case touchée.
  const startMove = (id: number, back: 'home' | 'build') => {
    const k = getKingdom();
    const b = building(k, id);
    if (!b) return;
    setPick(null);
    lifting.current = true;
    setMode({ kind: 'move', id, back });
  };

  // Le panneau mesuré : la grille, cadrée dans la cité visible, puis le fantôme sur sa place actuelle (une seule fois :
  // ensuite il reste où le doigt l'a posé).
  const lifting = useRef(false);
  const onMoveBand = useCallback((band: Band) => {
    const m = modeRef.current;
    if (m.kind !== 'move') return;
    const k = getKingdom();
    const b = building(k, m.id);
    if (!b) return;
    showPlacement(b.type, k, band, b.id);
    if (lifting.current) showCursor(k, b.type, b.i, b.j, true, b.id);
    lifting.current = false;
  }, []);

  // Retour : on revient à sa fiche, rien n'a bougé.
  const closeMove = useCallback(() => {
    const m = modeRef.current;
    showPlacement(null, getKingdom());
    setPick(null);
    setMode(m.kind === 'move' ? { kind: 'detail', id: m.id, back: m.back } : HOME);
  }, []);

  const confirmMove = () => {
    if (mode.kind !== 'move' || !pick) return;
    const { id, back } = mode;
    const r = update((k) => moveBuilding(k, id, pick.i, pick.j));
    if (!r.ok) {
      setToast(t('home.noFit'));
      return;
    }
    showPlacement(null, getKingdom());
    setPick(null);
    // Il n'est plus là où on l'avait touché : l'anneau rentre à Bâtir.
    stage.forget('fiche');
    setMode({ kind: back });
    feelPlace();
  };

  // « Détruire », confirmé dans la fiche : la place est libre, on revient d'où l'on venait.
  const demolishDetail = () => {
    if (mode.kind !== 'detail') return;
    const { id, back } = mode;
    const r = update((k) => demolish(k, id));
    if (!r.ok) return;
    showBuilding(null);
    // Il n'est plus là où on l'avait touché : l'anneau rentre à Bâtir.
    stage.forget('fiche');
    setMode({ kind: back });
    feelPlace();
  };

  const confirmUpgrade = () => {
    if (mode.kind !== 'upgrade') return;
    const id = mode.id;
    const r = update((k) => startUpgrade(k, id));
    if (!r.ok) {
      setToast(t('home.upgradeCannot'));
      return;
    }
    showBuilding(null);
    setMode(HOME);
    blockForSite();
  };

  // Arrêter annule le chantier en cours et rend ses matériaux (l'écran du focus a prévenu) : on le redit. Une réparation,
  // elle, repart de zéro.
  const stop = () => {
    const r = stopFocus();
    if (!r) return;
    const head = headSite(getKingdom());
    const where = r.refunded ? t('home.stopRefund')
      : head && (r.lost ?? 0) >= 1 ? t('home.stopZero', theName(head.type, head.floor)) : '';
    if (r.done.length) afterFinish.current = where.trim() || null;
    else setToast(`${t('home.stopped')}${where}`);
  };

  // Le bouton crème du bilan : tout droit à la pose du bâtiment débloqué s'il est payable, sinon Bâtir.
  const feteBuild = (type: BuildingType | null) => {
    const k = getKingdom();
    const d = type ? BUILDINGS[type] : null;
    // Sans place libre pour lui (cité pleine jusqu'au rempart), on passe par Bâtir, qui dit quoi faire.
    if (type && d && Object.keys(missing(k, d.cost)).length === 0 && nearestFree(k, type)) pickType(type);
    else setMode({ kind: 'build' });
  };

  // « Bloquer 1 h » du panneau du présage : un focus d'une heure, comme celui des notifications. La calamité s'éloigne
  // jusqu'à minuit ; avant la limite, il n'y a encore rien à écarter, elle s'arrête seulement en chemin.
  const block = () => {
    update((k) => repairAll(k));
    track('block_hour', { from: 'omen' });
    setMode(HOME);
    startFocus(MENACE.blockMinutes, phase === 'presage' || phase === 'frappe');
  };

  // La carte d'une calamité : tout ce qui est touché se répare, les ruines devant (repairAll).
  // « Bloquer 1 h » lance tout de suite le focus qui les relève ; « Reconstruire » ouvre Réparer la cité.
  const calamityBlock = () => {
    update((k) => repairAll(k));
    track('block_hour', { from: 'calamity' });
    setMode(HOME);
    startFocus(MENACE.blockMinutes, true);
  };
  const rebuild = () => {
    update((k) => repairAll(k));
    setMode(repairsWork(getKingdom()).left > 0 ? { kind: 'repair' } : { kind: 'build' });
  };

  // Réparer la cité : toutes les réparations d'un coup.
  const repairCity = () => {
    const left = update((k) => repairAll(k));
    setMode(HOME);
    if (left > 0) startFocus(sessionMinutes(left));
  };

  // Bouton retour d'Android : on remonte d'un cran.
  useEffect(() => {
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      const m = modeRef.current;
      if (blockedRef.current) dismissBlocked(); // le panneau de l'appli bloquée : comme « Retour »
      else if (m.kind === 'intro') return introBack();
      else if (m.kind === 'place') backToBuild();
      else if (m.kind === 'upgrade') closeUpgrade();
      else if (m.kind === 'move') closeMove();
      else if (m.kind === 'detail') closeDetail();
      else if (m.kind === 'tower' && m.see !== null) endSee();
      else if (m.kind === 'tower') closeTower();
      else if (m.kind === 'fete' && m.phase === 'show') toFeteCard();
      else if (m.kind === 'calamity' && m.phase === 'show') toCalamityCard();
      else if (m.kind === 'apps' || m.kind === 'perms' || m.kind === 'how' || m.kind === 'notifs' || m.kind === 'feedback'
        || m.kind === 'privacy') toSettings();
      else if (m.kind === 'plus') closePlus();
      else if (m.kind === 'build' || m.kind === 'dev' || m.kind === 'repair' || m.kind === 'tiers' || m.kind === 'fete' || m.kind === 'omen'
        || m.kind === 'calamity' || m.kind === 'settings') goHome();
      else return false;
      return true;
    });
    return () => sub.remove();
  }, [backToBuild, closeDetail, closeMove, closePlus, closeTower, closeUpgrade, endSee, goHome, introBack, toCalamityCard, toFeteCard,
    toSettings]);

  // L'accueil caché derrière la dernière brique, jusqu'à ce que la caméra y revienne ou que la fête prenne la suite.
  const veiled = finishDue || (mode.kind === 'finish' && mode.phase === 'scene') || (tierDue && mode.kind === 'home');
  return (
    <RingRoot stage={stage} style={styles.root}>
      <RTNGodotView style={StyleSheet.absoluteFill} />

      <Stay>
        {focus && (
          <FocusView session={focus} kingdom={shown} now={now} onStop={stop} onBand={setViewBand}
            guard={guardAvailable ? { apps, perms, blocked, onBack: dismissBlocked } : null} />
        )}
        {/* Mes applis monte jusqu'en haut : l'accueil se verrait à travers son voile, on le retire. La fiche de la tour
            aussi, pour laisser le haut de l'écran à son sommet. */}
        {!focus && (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'repair' || mode.kind === 'tiers'
            || mode.kind === 'omen' || mode.kind === 'settings' || mode.kind === 'perms' || mode.kind === 'how' || mode.kind === 'notifs'
            || mode.kind === 'feedback' || mode.kind === 'privacy' || mode.kind === 'plus' || mode.kind === 'finish') && (
          // Pendant la dernière brique, il est là sans se voir (il mesure sa place, ses anneaux ne voyagent pas), puis
          // se pose en fondu.
          <View
            key={veiled ? 'voile' : 'accueil'}
            style={[StyleSheet.absoluteFill, veiled && styles.veiled]}
            pointerEvents={veiled ? 'none' : 'box-none'}
            importantForAccessibility={veiled ? 'no-hide-descendants' : 'auto'}
          >
            <RingsOff off={veiled}>
              <HomeHud
                kingdom={kingdom}
                popHeld={finishDue ? late.pop : mode.kind === 'finish' && mode.phase !== 'count' ? mode.pop : 0}
                away={awayShown}
                onBuild={() => setMode({ kind: 'build' })}
                onSettings={toSettings}
                onTiers={() => setMode({ kind: 'tiers' })}
                onBand={setViewBand}
                bare={mode.kind === 'build' || mode.kind === 'repair' || mode.kind === 'tiers' || mode.kind === 'plus'
                  || omenOpen || settingsOpen}
                inSettings={settingsOpen}
                onRecenter={camMoved ? () => { cityRecenter(); } : undefined}
                calamity={calamity}
                onCalamity={() => setMode({ kind: 'omen' })}
                onBlind={blind ? () => setMode({ kind: 'perms' }) : undefined}
              />
            </RingsOff>
          </View>
        )}
        {!focus && omenOpen && (
          <OmenSheet phase={phase} strikeIn={strikeIn ?? 0} onBlock={block} onClose={goHome} onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'build' && (
          <BuildSheet
            kingdom={kingdom}
            start={mode.start}
            onPick={pickType}
            onUpgrade={(id) => setMode({ kind: 'upgrade', id, back: 'build' })}
            onRepair={toRepairs}
            onClose={goHome}
            onHeight={setTrayH}
          />
        )}
        {!focus && mode.kind === 'repair' && (
          <RepairSheet kingdom={kingdom} onStart={repairCity} onClose={() => setMode({ kind: 'build' })} onHeight={setTrayH} />
        )}
        {/* Dès le rendu où le focus finit, sans attendre le mode : l'anneau du chrono passe ainsi droit à celui de la brique. */}
        {!focus && (finishDue || mode.kind === 'finish') && (
          <FinishView more={next} onFly={flyHome} onHud={finishHud} onCount={finishCount} onDone={finishEnd} />
        )}
        {!focus && mode.kind === 'fete' && mode.phase === 'show' && (
          <FeteView tier={mode.tier} running={feteRunning === mode.id} onDone={toFeteCard} />
        )}
        {!focus && mode.kind === 'fete' && mode.phase === 'card' && (
          <TierCard kingdom={kingdom} tier={mode.tier} onBuild={feteBuild} onClose={goHome} onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'calamity' && mode.phase === 'show' && (
          <CalamityView key={mode.id} cals={mode.struck.cals} play={playCalamity} onDone={toCalamityCard} />
        )}
        {!focus && mode.kind === 'calamity' && mode.phase === 'card' && (
          <CalamityCard
            struck={mode.struck}
            prowling={prowling(mode.struck, phase)}
            over={overLimit(mode.struck, menace.minutes - menace.limit)}
            hurt={stillHurt(kingdom, mode.struck.cals).length > 0}
            onBlock={calamityBlock}
            onRebuild={rebuild}
            onClose={goHome}
            onHeight={setTrayH}
          />
        )}
        {!focus && mode.kind === 'tiers' && (
          <TiersSheet kingdom={kingdom} onBuild={() => setMode({ kind: 'build' })} onClose={goHome} onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'tower' && mode.see === null && (
          <TowerSheet kingdom={kingdom} onSee={seeStep} onBuild={(start) => setMode({ kind: 'build', start })} onBack={closeTower}
            onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'tower' && mode.see !== null && (
          <TowerPreview key={mode.see} level={mode.see} onDone={endSee} />
        )}
        {!focus && mode.kind === 'settings' && (
          <SettingsSheet
            onApps={() => setMode({ kind: 'apps' })}
            onPerms={() => setMode({ kind: 'perms' })}
            onNotifs={() => setMode({ kind: 'notifs' })}
            onHow={() => setMode({ kind: 'how' })}
            onFeedback={() => setMode({ kind: 'feedback' })}
            onPrivacy={() => setMode({ kind: 'privacy' })}
            onPlus={() => openPlus('settings', 'settings')}
            onDev={() => setMode({ kind: 'dev' })}
            onClose={goHome}
            onHeight={setTrayH}
          />
        )}
        {!focus && mode.kind === 'apps' && <AppsSheet onClose={toSettings} />}
        {!focus && mode.kind === 'intro' && mode.step === 'promise' && <PromiseView onStart={() => introNext('apps')} />}
        {!focus && mode.kind === 'intro' && mode.step === 'apps' && (
          <AppsSheet onClose={() => introNext('limit')} onNext={() => introNext('limit')} />
        )}
        {!focus && mode.kind === 'intro' && mode.step === 'limit' && <LimitSheet onNext={() => introNext('perms')} onHeight={setTrayH} />}
        {!focus && mode.kind === 'intro' && mode.step === 'perms' && (
          <PermsSheet onClose={() => introNext('house')} onNext={() => introNext('house')} onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'perms' && <PermsSheet onClose={toSettings} onHeight={setTrayH} />}
        {!focus && mode.kind === 'how' && <HowSheet onClose={toSettings} onHeight={setTrayH} />}
        {!focus && mode.kind === 'notifs' && <NotifsSheet onClose={toSettings} onHeight={setTrayH} />}
        {!focus && mode.kind === 'feedback' && <FeedbackSheet onClose={toSettings} onHeight={setTrayH} />}
        {!focus && mode.kind === 'privacy' && <PrivacySheet onClose={toSettings} onHeight={setTrayH} />}
        {!focus && mode.kind === 'plus' && (
          <PlusSheet key={mode.from} from={mode.from} kingdom={kingdom} onClose={closePlus} onHeight={setTrayH} />
        )}
        {!focus && mode.kind === 'detail' && (
          <BuildingSheet
            key={mode.id}
            kingdom={kingdom}
            id={mode.id}
            onBack={closeDetail}
            onUpgrade={() => setMode({ kind: 'upgrade', id: mode.id, back: mode.back, fromDetail: true })}
            onStart={startDetail}
            onMove={() => startMove(mode.id, mode.back)}
            onDemolish={demolishDetail}
            onBand={onDetailBand}
          />
        )}
        {!focus && mode.kind === 'move' && (
          <MoveSheet
            key={mode.id}
            kingdom={kingdom}
            id={mode.id}
            pick={pick}
            onBack={closeMove}
            onConfirm={confirmMove}
            onBand={onMoveBand}
          />
        )}
        {!focus && mode.kind === 'upgrade' && (
          <UpgradeSheet key={mode.id} kingdom={kingdom} id={mode.id} onBack={closeUpgrade} onConfirm={confirmUpgrade} onBand={onUpgradeBand} />
        )}
        {!focus && mode.kind === 'place' && (
          <PlaceSheet
            key={mode.type}
            kingdom={kingdom}
            type={mode.type}
            pick={pick}
            onBack={backToBuild}
            onConfirm={confirm}
            onBand={onBand}
          />
        )}
      </Stay>

      {/* La bulle, sous la pilule du palier (elle a la hauteur d'un bouton). */}
      <Stay>
        {toastShown && (
          <Fade
            ms={MS.bubble}
            out={MS.layerOut}
            style={[styles.toastWrap, { top: bubbleTop(insets.top, (!!calamity || blind) && mode.kind === 'home') }]}
            pointerEvents="none"
          >
            <Bubble text={toastShown} />
          </Fade>
        )}
      </Stay>
      {failed && (
        <View style={styles.failed} pointerEvents="box-none">
          <T v="body" onCity center>{t('home.cityError')}</T>
          <SecondaryButton label={t('home.retry')} onPress={launchCity} />
        </View>
      )}

      <RingsOff>
        <DevMenu fps={fps} open={mode.kind === 'dev'} onClose={goHome} onIntro={() => { replayIntro(); setMode(INTRO); }} />
      </RingsOff>

      {/* Une erreur au démarrage : l'écran de chargement s'en va pour la laisser lire. */}
      {!loadGone && <LoadingView done={loaded || failed} toBuild={mode.kind === 'home' && !focus} onGone={onLoadGone} />}
    </RingRoot>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.night },
  veiled: { opacity: 0 },
  toastWrap: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  failed: { position: 'absolute', left: space.xxl, right: space.xxl, top: '40%', gap: space.lg },
});
