// Accueil : la cité en plein écran, et par-dessus, selon le moment : l'accueil, Bâtir, la pose
// d'un chantier, l'amélioration d'un bâtiment, le chemin des paliers, la fête d'un palier, le panneau du présage
// (une calamité en vue), le retour après une frappe (la scène rejouée, puis sa carte), le focus en cours,
// les réglages (et leurs Mes applis, Autorisations), ou le panneau Dev. Une seule vue Godot reste montée en dessous.
// À l'ouverture, l'écran de chargement couvre tout jusqu'à ce que la cité soit dessinée (LoadingView).
// L'accueil est cinématique et épuré (docs/ui-guidelines.md, la première règle) : rien ne flotte au-dessus des
// bâtiments. Toucher un bâtiment ouvre sa fiche ; les flèches dorées et le sablier du chantier sont dans Bâtir.

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { AppState, BackHandler, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { RTNGodotView } from '@preeternal/react-native-godot';
import {
  BUILDINGS, BuildingType, Kingdom, MENACE, Report, building, buildingAt, missing, moveBuilding, moveError, placeError, previewFocus,
  putFirst, queueFull,
  MenacePhase, menacePhase, startBuild, startFloor, startUpgrade, upgradable,
} from '@/rules';
import { catchUp, getKingdom, update, useKingdom } from '@/kingdom/store';
import { AwayGain, noteLeaving, takeAwayGain } from '@/kingdom/away';
import { finishFocusIfDone, focusElapsed, startFocus, stopFocus, useFocus } from '@/kingdom/focus';
import { menaceLevel, useMenace, useMenaceWatch } from '@/kingdom/menace';
import { Struck, stillHurt, takeStruck, useStruck } from '@/kingdom/struck';
import { type PlusMoment, finishIntro, getSettings, markPlusSeen, replayIntro, useSettings } from '@/kingdom/settings';
import { guardAvailable } from '@/guard';
import { dismissBlocked, useBlocked, useFocusGuard } from '@/guard/focusGuard';
import { usePermissions } from '@/guard/usePermissions';
import { useCityPhoto } from '@/city/photo';
import { citySnapshot } from '@/city/snapshot';
import { useStorm } from '@/guard/storm';
import {
  Band, cityHome, cityMenace, cityPaused, playCalamity, cityRecenter, citySite, cityState, listenCamera, listenTaps, pauseCity, playFete, resumeCity, showBuilding, showCursor, showKingdom,
  showMarks, showPlacement, startCity,
} from '@/city/godot';
import { AppsSheet } from '@/ui/AppsSheet';
import { BuildSheet } from '@/ui/BuildSheet';
import { BuildingSheet } from '@/ui/BuildingSheet';
import { CalamityCard } from '@/ui/CalamityCard';
import { CalamityView } from '@/ui/CalamityView';
import { DevMenu } from '@/ui/DevMenu';
import { FeteView } from '@/ui/FeteView';
import { FocusView } from '@/ui/FocusView';
import { LoadingView } from '@/ui/LoadingView';
import { Bubble } from '@/ui/kit';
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
import { ResumeSheet } from '@/ui/ResumeSheet';
import { SettingsSheet } from '@/ui/SettingsSheet';
import { TierCard } from '@/ui/TierCard';
import { TiersSheet } from '@/ui/TiersSheet';
import { UpgradeSheet } from '@/ui/UpgradeSheet';
import { colors, setCityNight, space } from '@/ui/theme';
import { headSite, siteTag, theName } from '@/ui/words';
import { feelPlace } from '@/feel';
import { askReviewOnce } from '@/review';
import { startStats, track } from '@/stats';
import { plusMomentDue, startPlus } from '@/plus';

type Mode =
  | { kind: 'home' }
  | { kind: 'build' }
  | { kind: 'place'; type: BuildingType | 'floor' }
  /** la fiche d'un bâtiment touché dans la cité : son état, et ce qu'on peut y faire ; `back` : là où revenir */
  | { kind: 'detail'; id: number; back: 'home' | 'build' }
  /** déplacer ce bâtiment, depuis sa fiche : gratuit ; `back` : là où revenir une fois posé */
  | { kind: 'move'; id: number; back: 'home' | 'build' }
  /** la fiche d'amélioration d'un bâtiment ; `back` : là où revenir, `fromDetail` : ouverte depuis sa fiche */
  | { kind: 'upgrade'; id: number; back: 'home' | 'build'; fromDetail?: true }
  /** reprendre le chantier en tête de file : durée du focus, puis on lance */
  | { kind: 'resume' }
  /** le chemin des paliers, ouvert depuis la pilule du palier */
  | { kind: 'tiers' }
  /** un palier atteint : la fête sur la cité (show), puis son bilan (card). `id` : une fête par passage. */
  | { kind: 'fete'; id: number; tier: number; phase: 'show' | 'card'; done: string | null }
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

/** Un royaume tout neuf : rien que le socle, rien en file, aucun focus ni calamité encore. */
function freshKingdom(k: Kingdom): boolean {
  return k.queue.length === 0 && k.doneFacts.length === 0 && k.buildings.every((b) => b.base);
}

/** Après le premier dessin du royaume, le temps que Godot compile ses shaders, cadre la vue et floute le verre. */
const SETTLE_MS = 600;
/** Si la cité ne dit jamais qu'elle est dessinée, l'écran de chargement s'en va quand même. */
const LOAD_CAP_MS = 20_000;

/** Ce que le focus a terminé, en une phrase pour la bulle (un palier atteint a sa fête, pas une phrase). */
function doneText(r: Report, k: Kingdom): string | null {
  const parts: string[] = [];
  for (const d of r.done) {
    if (d.kind === 'floor') parts.push(`${theName('floor', d.floors)} est bâti.`);
    else if (d.upgrade) {
      const type = building(k, d.id)?.type ?? 'brickHouse';
      parts.push(`${theName(type)} est ${type === 'palace' ? 'prêt' : 'prête'}.`);
    } else {
      const type = building(k, d.id)?.type ?? 'house';
      const fem = type !== 'palace';
      const what = d.repair ? 'réparé' : d.rebuild ? 'relevé' : 'debout';
      parts.push(`${theName(type)} est ${what}${what !== 'debout' && fem ? 'e' : ''}.`);
    }
  }
  if (parts.length > 2) return `${r.done.length} chantiers terminés.`;
  return parts.length ? parts.join(' ') : null;
}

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
  const [error, setError] = useState<string | null>(null);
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
  // La fête d'un palier : ce que le focus a fini en même temps (pour son bilan), le palier déjà vu,
  // la dernière fête lancée dans la cité et celle qui tourne (elle ne compte son temps qu'une fois lancée).
  const feteDone = useRef<string | null>(null);
  const seenTier = useRef(kingdom.tier);
  const feteLaunched = useRef(0);
  const [feteRunning, setFeteRunning] = useState(0);
  // Le mode courant pour les rappels de Godot et du bouton retour, mis à jour après chaque rendu.
  const modeRef = useRef(mode);
  const focusRef = useRef(focus);
  useEffect(() => {
    modeRef.current = mode;
    focusRef.current = focus;
  }, [mode, focus]);

  // Un toucher sur la cité. Pendant la pose : la case choisie, jade si elle convient, braise sinon.
  // À l'accueil et dans Bâtir : un bâtiment (ruine et chantier compris) ouvre sa fiche. Fiche ouverte,
  // toucher un autre bâtiment passe à la sienne.
  const onTap = useCallback((i: number, j: number) => {
    const m = modeRef.current;
    if (m.kind === 'place' && m.type !== 'floor') {
      const err = placeError(getKingdom(), m.type, i, j);
      setPick({ i, j, err });
      showCursor(m.type, i, j, err === null);
      return;
    }
    if (m.kind === 'move') {
      const k = getKingdom();
      const b = building(k, m.id);
      const err = moveError(k, m.id, i, j);
      if (!b || err === 'notBuilt') return;
      setPick({ i, j, err });
      showCursor(b.type, i, j, err === null);
      return;
    }
    if ((m.kind === 'home' || m.kind === 'build' || m.kind === 'detail') && !focusRef.current) {
      const b = buildingAt(getKingdom(), i, j);
      if (b) setMode({ kind: 'detail', id: b.id, back: m.kind === 'detail' ? m.back : m.kind });
    }
  }, []);

  // Démarrage de Godot, puis un coup d'œil régulier : la cité est prête quand elle répond, chargée quand
  // elle a dessiné le royaume (son « ready »). Toutes les 250 ms au chargement, puis chaque seconde.
  useEffect(() => {
    startCity()
      .then((ok) => { if (!ok) setError('La cité ne démarre pas (voir adb logcat)'); })
      .catch((e) => setError(String(e)));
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
            listenTaps(onTap).catch((e) => setError(String(e)));
            listenCamera(setCamMoved).catch((e) => setError(String(e)));
          }
          if (st.ready && !drawn) {
            drawn = true;
            settle = setTimeout(() => setLoaded(true), SETTLE_MS);
            clearInterval(timer);
            timer = setInterval(tick, 1000);
          }
        })
        .catch((e) => setError(String(e)));
    };
    let timer = setInterval(tick, 250);
    const cap = setTimeout(() => setLoaded(true), LOAD_CAP_MS);
    return () => {
      clearInterval(timer);
      clearTimeout(settle);
      clearTimeout(cap);
    };
  }, [onTap]);

  const finish = useCallback(() => {
    const r = finishFocusIfDone();
    if (r) {
      const text = doneText(r, getKingdom());
      if (r.tierUps.length) feteDone.current = text;
      else setToast(text ?? 'Focus terminé.');
    }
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
    };
    const first = setTimeout(() => {
      finish();
      catchUp();
      welcome();
    }, 0);
    const timer = setInterval(() => catchUp(), 60_000);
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
  const shown = useMemo(() => (focus ? previewFocus(kingdom, step).kingdom : kingdom), [kingdom, focus, step]);

  // Le sablier au-dessus du chantier en tête de file : seulement dans Bâtir (et Reprendre) ; l'accueil reste nu.
  const tagsOn = !focus && (mode.kind === 'build' || mode.kind === 'resume');
  // Pendant un déplacement, le bâtiment est soulevé : seul son fantôme reste, là où le doigt le pose.
  const lifted = mode.kind === 'move' && !focus ? mode.id : undefined;
  useEffect(() => {
    if (ready) showKingdom(shown, tagsOn, lifted);
  }, [shown, ready, tagsOn, lifted]);

  // La calamité qui vient avec le scroll (docs/calamites.md) : la petite pilule dès qu'elle approche (aux trois
  // quarts de la limite), avec les minutes avant la frappe dès le présage. Jamais son nom. Le panneau du présage
  // ne reste ouvert que tant qu'elle est en vue (à minuit, elle part).
  const { phase, approach, strikeIn } = menacePhase(menace.minutes, menace.limit);
  const inSight = phase === 'approche' || phase === 'presage' || phase === 'frappe';
  const calamity: CalamityLine | null = inSight
    ? { text: omenTitle(phase), strikeIn: phase === 'approche' ? null : strikeIn }
    : null;
  const omenOpen = mode.kind === 'omen' && inSight;

  // Le retour après une frappe (lot 2) : dès que l'accueil est libre (cité prête, pas de focus, rien d'ouvert),
  // la scène rejouée puis la carte. Une fête en cours passe d'abord.
  const pendingStruck = useStruck();
  useEffect(() => {
    if (!pendingStruck || !loaded || focus || mode.kind !== 'home') return;
    const t = setTimeout(() => {
      const struck = takeStruck();
      if (struck) setMode({ kind: 'calamity', id: Date.now(), struck, phase: 'show' });
    }, 0);
    return () => clearTimeout(t);
  }, [pendingStruck, loaded, focus, mode.kind]);

  // La vue d'accueil, cadrée dans la cité visible : au-dessus du tiroir quand Bâtir est ouvert.
  // Rappelée en revenant d'une fiche d'amélioration (la caméra était partie sur un bâtiment).
  const settingsOpen = mode.kind === 'settings' || mode.kind === 'apps' || mode.kind === 'perms' || mode.kind === 'how'
    || mode.kind === 'notifs' || mode.kind === 'feedback' || mode.kind === 'privacy';
  const homeView = !focus && (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'resume'
    || mode.kind === 'tiers' || mode.kind === 'fete' || mode.kind === 'calamity' || mode.kind === 'omen' || mode.kind === 'intro'
    || settingsOpen);
  // Au premier lancement, l'accueil n'a pas encore mesuré sa bande : une bande par défaut sous la barre d'état.
  const bandTop = viewBand?.top ?? insets.top + 16;
  const sheetOpen = (mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers' || omenOpen
    || settingsOpen || ((mode.kind === 'fete' || mode.kind === 'calamity') && mode.phase === 'card')
    || (mode.kind === 'intro' && mode.step !== 'promise')) && !focus;
  const bandBottom = (sheetOpen && trayH > 0 ? trayH : viewBand?.bottom) ?? insets.bottom + 120;
  // Pendant le focus, gros plan sur le chantier en tête de file ; il suit la file quand un chantier finit.
  const head = focus ? shown.queue[0] : undefined;
  const headB = head?.kind === 'building' ? building(shown, head.id) : undefined;
  const siteFloor = head?.kind === 'floor';
  const siteI = headB?.i ?? 0;
  const siteJ = headB?.j ?? 0;
  const siteW = headB ? BUILDINGS[headB.type].w : 0;
  const siteD = headB ? BUILDINGS[headB.type].d : 0;
  useEffect(() => {
    if (!ready || bandTop <= 0 || bandBottom <= 0) return;
    const band = { top: bandTop, bottom: bandBottom };
    if (focus && (siteFloor || siteW > 0)) citySite(siteFloor ? 'floor' : { i: siteI, j: siteJ, w: siteW, d: siteD }, band);
    else if (homeView || focus) cityHome(band);
  }, [ready, bandTop, bandBottom, homeView, focus, siteFloor, siteI, siteJ, siteW, siteD]);

  // La calamité qui vient avec le scroll : le ciel qui s'assombrit, et la masse qui marche vers la cité.
  const storm = menaceLevel(menace.minutes, menace.limit);
  useEffect(() => {
    if (ready) void cityMenace(storm, approach, phase);
  }, [ready, storm, approach, phase]);

  // La photo de la cité pour le widget et l'écran verrouillé : à l'accueil nu, caméra au repos (city/photo.ts).
  const look = useMemo(() => `${JSON.stringify(citySnapshot(shown, false))}|${storm.toFixed(2)}|${approach.toFixed(2)}|${phase}`,
    [shown, storm, approach, phase]);
  useCityPhoto(ready && loaded && !focus && mode.kind === 'home' && !camMoved, look);

  // Au présage, le panneau s'ouvre tout seul en revenant dans l'appli, une fois par retour, à l'accueil seulement.
  const omenSeen = useRef(-1);
  useEffect(() => {
    if (!loaded || focus || phase !== 'presage' || mode.kind !== 'home' || omenSeen.current === awake) return;
    omenSeen.current = awake;
    setMode({ kind: 'omen' });
  }, [loaded, focus, phase, mode.kind, awake]);

  // Les flèches dorées : dans Bâtir seulement, sur ce qu'on peut améliorer tout de suite (l'accueil reste nu).
  const marksOn = !focus && mode.kind === 'build';
  useEffect(() => {
    if (ready) showMarks(marksOn ? upgradable(kingdom) : []);
  }, [ready, marksOn, kingdom]);

  // Les bulles attendent la fin du chargement : leur temps ne compte qu'une fois visibles.
  useEffect(() => {
    if (!toast || !loaded) return;
    const t = setTimeout(() => setToast(null), 4000);
    return () => clearTimeout(t);
  }, [toast, loaded]);

  // La bulle de l'absence passe après les autres (fin du focus, calamité), à l'accueil seulement, puis s'en va.
  const awayShown = away && loaded && !toast && mode.kind === 'home' && !focus ? away : null;
  useEffect(() => {
    if (!awayShown) return;
    const t = setTimeout(() => setAway(null), 5000);
    return () => clearTimeout(t);
  }, [awayShown]);

  const goHome = useCallback(() => setMode(HOME), []);
  const onLoadGone = useCallback(() => setLoadGone(true), []);
  const toSettings = useCallback(() => setMode({ kind: 'settings' }), []);

  // Un palier de plus (fin d'un focus, ou le panneau Dev) : la cité fait la fête. Le palier ne redescend
  // jamais ; s'il recule (« Recommencer » du panneau Dev), on le note sans fête.
  useEffect(() => {
    if (kingdom.tier > seenTier.current) {
      track('tier_reached', { tier: kingdom.tier });
      const done = feteDone.current;
      feteDone.current = null;
      setMode({ kind: 'fete', id: Date.now(), tier: kingdom.tier, phase: 'show', done });
    }
    seenTier.current = kingdom.tier;
  }, [kingdom.tier]);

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
    if (!plusDue || plusShown.current || mode.kind !== 'home' || focus || !loaded || toast || Date.now() < calmUntil.current) return;
    // Un temps de pause : une calamité rejouée à l'ouverture passe devant.
    const t = setTimeout(() => openPlus(plusDue, 'home'), 1500);
    return () => clearTimeout(t);
  }, [plusDue, mode.kind, focus, loaded, toast, openPlus]);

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
    setPick(null);
    setMode({ kind: 'place', type });
    showPlacement(type, getKingdom());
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
    if (m.kind === 'place') showPlacement(m.type, getKingdom(), band);
  }, []);

  const backToBuild = useCallback(() => {
    showPlacement(null, getKingdom());
    setPick(null);
    setMode({ kind: 'build' });
  }, []);

  const confirm = (minutes: number | null) => {
    if (mode.kind !== 'place') return;
    const type = mode.type;
    const r = update((k) => (type === 'floor' ? startFloor(k) : pick ? startBuild(k, type, pick.i, pick.j) : null));
    if (!r?.ok) {
      setToast('Ce chantier ne peut pas être lancé.');
      return;
    }
    showPlacement(null, getKingdom());
    setPick(null);
    setMode(HOME);
    if (minutes != null) startFocus(minutes);
    else {
      feelPlace();
      setToast('Le chantier attend ton prochain focus.');
    }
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
    setMode(m.kind === 'upgrade' ? { kind: m.back } : HOME);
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

  // « Réparer », « Relever » ou « Lancer le focus » : ce bâtiment passe en tête de file, puis le focus.
  const startDetail = (minutes: number) => {
    if (mode.kind !== 'detail') return;
    const id = mode.id;
    const r = update((k) => putFirst(k, id));
    if (!r.ok) {
      setToast('File pleine : lance un focus pour la vider.');
      return;
    }
    showBuilding(null);
    setMode(HOME);
    startFocus(minutes);
  };

  // « Déplacer » dans la fiche : la grille dorée, le fantôme sur sa place actuelle, puis une case touchée.
  const startMove = (id: number, back: 'home' | 'build') => {
    const k = getKingdom();
    const b = building(k, id);
    if (!b) return;
    setPick(null);
    setMode({ kind: 'move', id, back });
    showPlacement(b.type, k, undefined, id);
    showCursor(b.type, b.i, b.j, true);
  };

  // Le panneau mesuré : la grille se recadre dans la cité visible (le fantôme reste où il est).
  const onMoveBand = useCallback((band: Band) => {
    const m = modeRef.current;
    if (m.kind !== 'move') return;
    const k = getKingdom();
    const b = building(k, m.id);
    if (b) showPlacement(b.type, k, band, b.id);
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
      setToast('Il ne tient pas ici.');
      return;
    }
    showPlacement(null, getKingdom());
    setPick(null);
    setMode({ kind: back });
    feelPlace();
  };

  const confirmUpgrade = (minutes: number | null) => {
    if (mode.kind !== 'upgrade') return;
    const id = mode.id;
    const r = update((k) => startUpgrade(k, id));
    if (!r.ok) {
      setToast('Cette amélioration ne peut pas être lancée.');
      return;
    }
    showBuilding(null);
    setMode(HOME);
    if (minutes != null) startFocus(minutes);
    else {
      feelPlace();
      setToast('L’amélioration attend ton prochain focus.');
    }
  };

  // Arrêter ne perd rien : on dit où en est le chantier, il reprendra au prochain focus.
  const stop = () => {
    const r = stopFocus();
    if (!r) return;
    const head = headSite(getKingdom());
    const where = head && head.left < head.total - 1e-6 ? ` ${theName(head.type, head.floor)} : encore ${siteTag(head.left)}.` : '';
    const done = doneText(r, getKingdom());
    if (r.tierUps.length) feteDone.current = done;
    else setToast(done ? `${done}${where}` : `Focus arrêté, rien n'est perdu.${where}`);
  };

  // Le bouton crème du bilan : tout droit à la pose du bâtiment débloqué s'il est payable, sinon Bâtir
  // (une amélioration part de Bâtir et de ses flèches dorées).
  const feteBuild = (type: BuildingType | null) => {
    const k = getKingdom();
    const d = type ? BUILDINGS[type] : null;
    if (type && d && !d.upgradeOf && !queueFull(k) && Object.keys(missing(k, d.cost)).length === 0) pickType(type);
    else setMode({ kind: 'build' });
  };

  // « Bloquer 1 h » du panneau du présage : un focus d'une heure, comme celui des notifications.
  const block = () => {
    track('block_hour', { from: 'omen' });
    setMode(HOME);
    startFocus(MENACE.blockMinutes);
  };

  // La carte d'une calamité : les bâtiments touchés passent en tête de file, la première ruine devant.
  // « Bloquer 1 h » lance tout de suite le focus qui les relève ; « Reconstruire » ouvre Reprendre.
  const hurtFirst = (struck: Struck) => {
    const ids = stillHurt(getKingdom(), struck.cals);
    if (ids.length) update((k) => { for (const id of [...ids].reverse()) putFirst(k, id); });
  };
  const calamityBlock = () => {
    if (mode.kind === 'calamity') hurtFirst(mode.struck);
    track('block_hour', { from: 'calamity' });
    setMode(HOME);
    startFocus(MENACE.blockMinutes);
  };
  const rebuild = () => {
    if (mode.kind === 'calamity') hurtFirst(mode.struck);
    setMode(headSite(getKingdom()) ? { kind: 'resume' } : { kind: 'build' });
  };

  const resume = (focusMin: number) => {
    setMode(HOME);
    startFocus(focusMin);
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
      else if (m.kind === 'fete' && m.phase === 'show') toFeteCard();
      else if (m.kind === 'calamity' && m.phase === 'show') toCalamityCard();
      else if (m.kind === 'apps' || m.kind === 'perms' || m.kind === 'how' || m.kind === 'notifs' || m.kind === 'feedback'
        || m.kind === 'privacy') toSettings();
      else if (m.kind === 'plus') closePlus();
      else if (m.kind === 'build' || m.kind === 'dev' || m.kind === 'resume' || m.kind === 'tiers' || m.kind === 'fete' || m.kind === 'omen'
        || m.kind === 'calamity' || m.kind === 'settings') goHome();
      else return false;
      return true;
    });
    return () => sub.remove();
  }, [backToBuild, closeDetail, closeMove, closePlus, closeUpgrade, goHome, introBack, toCalamityCard, toFeteCard, toSettings]);

  return (
    <View style={styles.root}>
      <RTNGodotView style={StyleSheet.absoluteFill} />

      {focus ? (
        <FocusView session={focus} kingdom={shown} now={now} onStop={stop} onBand={setViewBand}
          guard={guardAvailable ? { apps, perms, blocked, onBack: dismissBlocked } : null} />
      ) : (
        // Mes applis monte jusqu'en haut : l'accueil se verrait à travers son verre, on le retire.
        (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers'
          || mode.kind === 'omen' || mode.kind === 'settings' || mode.kind === 'perms' || mode.kind === 'how' || mode.kind === 'notifs'
          || mode.kind === 'feedback' || mode.kind === 'privacy' || mode.kind === 'plus') && (
          <HomeHud
            kingdom={kingdom}
            away={awayShown}
            onBuild={() => setMode({ kind: 'build' })}
            onSettings={toSettings}
            onTiers={() => setMode({ kind: 'tiers' })}
            onBand={setViewBand}
            bare={mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers' || mode.kind === 'plus' || omenOpen || settingsOpen}
            onRecenter={camMoved ? () => { cityRecenter(); } : undefined}
            calamity={calamity}
            onCalamity={() => setMode({ kind: 'omen' })}
          />
        )
      )}
      {!focus && omenOpen && (
        <OmenSheet phase={phase} strikeIn={strikeIn ?? 0} onBlock={block} onClose={goHome} onHeight={setTrayH} />
      )}
      {!focus && mode.kind === 'build' && (
        <BuildSheet
          kingdom={kingdom}
          onPick={pickType}
          onUpgrade={(id) => setMode({ kind: 'upgrade', id, back: 'build' })}
          onResume={() => setMode({ kind: 'resume' })}
          onClose={goHome}
          onHeight={setTrayH}
        />
      )}
      {!focus && mode.kind === 'resume' && (
        <ResumeSheet kingdom={kingdom} onStart={resume} onClose={() => setMode({ kind: 'build' })} onHeight={setTrayH} />
      )}
      {!focus && mode.kind === 'fete' && mode.phase === 'show' && (
        <FeteView tier={mode.tier} running={feteRunning === mode.id} onDone={toFeteCard} />
      )}
      {!focus && mode.kind === 'fete' && mode.phase === 'card' && (
        <TierCard kingdom={kingdom} tier={mode.tier} done={mode.done} onBuild={feteBuild} onClose={goHome} onHeight={setTrayH} />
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

      {/* La bulle, sous la pilule du palier (elle a la hauteur d'un bouton). */}
      {toast && (
        <View style={[styles.toastWrap, { top: bubbleTop(insets.top, !!calamity && mode.kind === 'home') }]} pointerEvents="none">
          <Bubble text={toast} />
        </View>
      )}
      {error && <Text style={[styles.error, { top: insets.top + 180 }]}>{error}</Text>}

      <DevMenu fps={fps} open={mode.kind === 'dev'} onClose={goHome} onIntro={() => { replayIntro(); setMode(INTRO); }} />

      {/* Une erreur au démarrage : l'écran de chargement s'en va pour la laisser lire. */}
      {!loadGone && <LoadingView done={loaded || !!error} onGone={onLoadGone} />}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.night },
  toastWrap: { position: 'absolute', left: space.lg, right: space.lg, alignItems: 'center' },
  error: { position: 'absolute', left: 12, right: 12, color: colors.ember, fontSize: 13 },
});
