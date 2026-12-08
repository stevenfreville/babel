// Accueil : la cité en plein écran, et par-dessus, selon le moment : l'accueil, Bâtir, la pose
// d'un chantier, l'amélioration d'un bâtiment, le chemin des paliers, la fête d'un palier, le focus en cours,
// les réglages (et leurs Mes applis, Autorisations), ou le panneau Dev. Une seule vue Godot reste montée en dessous. À l'accueil et dans Bâtir, des flèches
// dorées montrent ce qu'on peut améliorer : toucher un bâtiment ouvre sa fiche.

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { AppState, BackHandler, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { RTNGodotView } from '@preeternal/react-native-godot';
import {
  BUILDINGS, BuildingType, Kingdom, Report, UPGRADE, building, buildingAt, missing, placeError, previewFocus, queueFull,
  startBuild, startFloor, startUpgrade, upgradable,
} from '@/rules';
import { catchUp, getKingdom, update, useKingdom } from '@/kingdom/store';
import { AwayGain, noteLeaving, takeAwayGain } from '@/kingdom/away';
import { finishFocusIfDone, focusElapsed, startFocus, stopFocus, useFocus } from '@/kingdom/focus';
import { menaceLevel, useMenace, useMenaceWatch } from '@/kingdom/menace';
import { useSettings } from '@/kingdom/settings';
import { guardAvailable } from '@/guard';
import { dismissBlocked, useBlocked, useFocusGuard } from '@/guard/focusGuard';
import { usePermissions } from '@/guard/usePermissions';
import {
  Band, cityHome, cityMenace, cityPaused, cityRecenter, citySite, cityState, listenCamera, listenTaps, pauseCity, playFete, resumeCity, showBuilding, showCursor, showKingdom,
  showMarks, showPlacement, startCity,
} from '@/city/godot';
import { AppsSheet } from '@/ui/AppsSheet';
import { BuildSheet } from '@/ui/BuildSheet';
import { DevMenu } from '@/ui/DevMenu';
import { FeteView } from '@/ui/FeteView';
import { FocusView } from '@/ui/FocusView';
import { Pill, T } from '@/ui/kit';
import { HomeHud } from '@/ui/HomeHud';
import { checkGlass } from '@/ui/frost';
import { PermsSheet } from '@/ui/PermsSheet';
import { Pick, PlaceSheet } from '@/ui/PlaceSheet';
import { ResumeSheet } from '@/ui/ResumeSheet';
import { SettingsSheet } from '@/ui/SettingsSheet';
import { TierCard } from '@/ui/TierCard';
import { TiersSheet } from '@/ui/TiersSheet';
import { UpgradeSheet } from '@/ui/UpgradeSheet';
import { colors, setCityNight } from '@/ui/theme';
import { headSite, siteTag, theName } from '@/ui/words';

type Mode =
  | { kind: 'home' }
  | { kind: 'build' }
  | { kind: 'place'; type: BuildingType | 'floor' }
  /** la fiche d'amélioration d'un bâtiment ; `back` : là où revenir */
  | { kind: 'upgrade'; id: number; back: 'home' | 'build' }
  /** reprendre le chantier en tête de file : durée du focus, puis on lance */
  | { kind: 'resume' }
  /** le chemin des paliers, ouvert depuis la pilule du palier */
  | { kind: 'tiers' }
  /** un palier atteint : la fête sur la cité (show), puis son bilan (card). `id` : une fête par passage. */
  | { kind: 'fete'; id: number; tier: number; phase: 'show' | 'card'; done: string | null }
  /** les réglages, et ce qu'ils ouvrent par-dessus (on y revient) */
  | { kind: 'settings' }
  | { kind: 'apps' }
  | { kind: 'perms' }
  | { kind: 'dev' };

const HOME: Mode = { kind: 'home' };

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
  const { apps } = useSettings();
  const { perms } = usePermissions();
  const [mode, setMode] = useState<Mode>(HOME);
  const [pick, setPick] = useState<Pick | null>(null);
  const [ready, setReady] = useState(false);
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
  // À l'accueil et dans Bâtir : un bâtiment qui peut monter d'un cran ouvre sa fiche d'amélioration
  // (même trop cher ou pas encore débloqué : la fiche dit pourquoi).
  const onTap = useCallback((i: number, j: number) => {
    const m = modeRef.current;
    if (m.kind === 'place' && m.type !== 'floor') {
      const err = placeError(getKingdom(), m.type, i, j);
      setPick({ i, j, err });
      showCursor(m.type, i, j, err === null);
      return;
    }
    if ((m.kind === 'home' || m.kind === 'build') && !focusRef.current) {
      const b = buildingAt(getKingdom(), i, j);
      if (b && b.state === 'built' && UPGRADE[b.type]) setMode({ kind: 'upgrade', id: b.id, back: m.kind });
    }
  }, []);

  // Démarrage de Godot, puis un coup d'œil chaque seconde : la cité est prête quand elle répond.
  useEffect(() => {
    startCity()
      .then((ok) => { if (!ok) setError('La cité ne démarre pas (voir adb logcat)'); })
      .catch((e) => setError(String(e)));
    const timer = setInterval(() => {
      if (cityPaused()) return;
      cityState()
        .then((json) => {
          if (!json) return;
          const st = JSON.parse(json) as { fps: number; night?: number; glass?: number };
          setFps(st.fps);
          checkGlass(st.glass);
          if (typeof st.night === 'number') setCityNight(st.night > 0.5);
          setReady(true);
          if (!listening.current) {
            listening.current = true;
            listenTaps(onTap).catch((e) => setError(String(e)));
            listenCamera(setCamMoved).catch((e) => setError(String(e)));
          }
        })
        .catch((e) => setError(String(e)));
    }, 1000);
    return () => clearInterval(timer);
  }, [onTap]);

  const finish = useCallback(() => {
    const r = finishFocusIfDone();
    if (r) {
      const text = doneText(r, getKingdom());
      if (r.tierUps.length) feteDone.current = text;
      else setToast(text ?? 'Focus terminé.');
    }
  }, []);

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

  useEffect(() => {
    if (ready) showKingdom(shown, !focus);
  }, [shown, ready, focus]);

  // La vue d'accueil, cadrée dans la cité visible : au-dessus du tiroir quand Bâtir est ouvert.
  // Rappelée en revenant d'une fiche d'amélioration (la caméra était partie sur un bâtiment).
  const settingsOpen = mode.kind === 'settings' || mode.kind === 'apps' || mode.kind === 'perms';
  const homeView = !focus && (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'resume'
    || mode.kind === 'tiers' || mode.kind === 'fete' || settingsOpen);
  const bandTop = viewBand?.top ?? 0;
  const sheetOpen = (mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers' || settingsOpen
    || (mode.kind === 'fete' && mode.phase === 'card')) && !focus;
  const bandBottom = (sheetOpen && trayH > 0 ? trayH : viewBand?.bottom) ?? 0;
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

  // L'orage du scroll dans le ciel de la cité.
  const storm = menaceLevel(menace.minutes, menace.limit);
  useEffect(() => {
    if (ready) void cityMenace(storm);
  }, [ready, storm]);

  // Les flèches dorées : à l'accueil et dans Bâtir, sur ce qu'on peut améliorer tout de suite.
  const marksOn = !focus && (mode.kind === 'home' || mode.kind === 'build');
  useEffect(() => {
    if (ready) showMarks(marksOn ? upgradable(kingdom) : []);
  }, [ready, marksOn, kingdom]);

  useEffect(() => {
    if (!toast) return;
    const t = setTimeout(() => setToast(null), 4000);
    return () => clearTimeout(t);
  }, [toast]);

  // La bulle de l'absence passe après les autres (fin du focus, calamité), à l'accueil seulement, puis s'en va.
  const awayShown = away && !toast && mode.kind === 'home' && !focus ? away : null;
  useEffect(() => {
    if (!awayShown) return;
    const t = setTimeout(() => setAway(null), 5000);
    return () => clearTimeout(t);
  }, [awayShown]);

  const goHome = useCallback(() => setMode(HOME), []);
  const toSettings = useCallback(() => setMode({ kind: 'settings' }), []);

  // Un palier de plus (fin d'un focus, ou le panneau Dev) : la cité fait la fête. Le palier ne redescend
  // jamais ; s'il recule (« Recommencer » du panneau Dev), on le note sans fête.
  useEffect(() => {
    if (kingdom.tier > seenTier.current) {
      const done = feteDone.current;
      feteDone.current = null;
      setMode({ kind: 'fete', id: Date.now(), tier: kingdom.tier, phase: 'show', done });
    }
    seenTier.current = kingdom.tier;
  }, [kingdom.tier]);

  // La fête se lance dans la cité dès qu'elle est prête (à l'ouverture de l'appli, Godot démarre encore).
  useEffect(() => {
    if (mode.kind !== 'fete' || mode.phase !== 'show' || !ready || focus || feteLaunched.current === mode.id) return;
    const id = mode.id;
    feteLaunched.current = id;
    playFete().then(() => setFeteRunning(id));
  }, [mode, ready, focus]);

  const toFeteCard = useCallback(() => setMode((m) => (m.kind === 'fete' ? { ...m, phase: 'card' } : m)), []);

  const pickType = (type: BuildingType | 'floor') => {
    setPick(null);
    setMode({ kind: 'place', type });
    showPlacement(type, getKingdom());
  };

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
    else setToast('Le chantier attend ton prochain focus.');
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
    showBuilding(null);
    setMode(m.kind === 'upgrade' ? { kind: m.back } : HOME);
  }, []);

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
    else setToast('L’amélioration attend ton prochain focus.');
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

  const resume = (focusMin: number) => {
    setMode(HOME);
    startFocus(focusMin);
  };

  // Bouton retour d'Android : on remonte d'un cran.
  useEffect(() => {
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      const m = modeRef.current;
      if (m.kind === 'place') backToBuild();
      else if (m.kind === 'upgrade') closeUpgrade();
      else if (m.kind === 'fete' && m.phase === 'show') toFeteCard();
      else if (m.kind === 'apps' || m.kind === 'perms') toSettings();
      else if (m.kind === 'build' || m.kind === 'dev' || m.kind === 'resume' || m.kind === 'tiers' || m.kind === 'fete'
        || m.kind === 'settings') goHome();
      else return false;
      return true;
    });
    return () => sub.remove();
  }, [backToBuild, closeUpgrade, goHome, toFeteCard, toSettings]);

  return (
    <View style={styles.root}>
      <RTNGodotView style={StyleSheet.absoluteFill} />

      {focus ? (
        <FocusView session={focus} kingdom={shown} now={now} onStop={stop} onBand={setViewBand}
          guard={guardAvailable ? { apps, perms, blocked, onBack: dismissBlocked } : null} />
      ) : (
        // Mes applis monte jusqu'en haut : l'accueil se verrait à travers son verre, on le retire.
        (mode.kind === 'home' || mode.kind === 'dev' || mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers'
          || mode.kind === 'settings' || mode.kind === 'perms') && (
          <HomeHud
            kingdom={kingdom}
            away={awayShown}
            onBuild={() => setMode({ kind: 'build' })}
            onSettings={toSettings}
            onTiers={() => setMode({ kind: 'tiers' })}
            onBand={setViewBand}
            bare={mode.kind === 'build' || mode.kind === 'resume' || mode.kind === 'tiers' || settingsOpen}
            onRecenter={camMoved ? () => { cityRecenter(); } : undefined}
          />
        )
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
      {!focus && mode.kind === 'tiers' && (
        <TiersSheet kingdom={kingdom} onBuild={() => setMode({ kind: 'build' })} onClose={goHome} onHeight={setTrayH} />
      )}
      {!focus && mode.kind === 'settings' && (
        <SettingsSheet
          onApps={() => setMode({ kind: 'apps' })}
          onPerms={() => setMode({ kind: 'perms' })}
          onDev={() => setMode({ kind: 'dev' })}
          onClose={goHome}
          onHeight={setTrayH}
        />
      )}
      {!focus && mode.kind === 'apps' && <AppsSheet onClose={toSettings} />}
      {!focus && mode.kind === 'perms' && <PermsSheet onClose={toSettings} onHeight={setTrayH} />}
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
        <View style={[styles.toastWrap, { top: insets.top + 144 }]} pointerEvents="none">
          <Pill style={styles.toast}>
            <T v="body" center style={styles.toastText}>{toast}</T>
          </Pill>
        </View>
      )}
      {error && <Text style={[styles.error, { top: insets.top + 180 }]}>{error}</Text>}

      <DevMenu fps={fps} open={mode.kind === 'dev'} onClose={goHome} />
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.night },
  toastWrap: { position: 'absolute', left: 24, right: 24, alignItems: 'center' },
  toast: { paddingHorizontal: 18, paddingVertical: 11, borderRadius: 24 },
  toastText: { flexShrink: 1 },
  error: { position: 'absolute', left: 12, right: 12, color: colors.ember, fontSize: 13 },
});
