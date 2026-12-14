// Outils de test : un panneau d'actions rapides, ouvert depuis Réglages (« Outils de test »). Coupé dans
// la version du Play Store (DEV_TOOLS).
// Quatre onglets (Cité, Royaume, Calamités, Appli) et, en haut, l'état du royaume en direct.

import { type ReactNode, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, useWindowDimensions, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, CalamityKind, FLOOR_LOSS_LEVEL, Fact, Kingdom, MATERIALS, MENACE, QUEUE_MAX, Report, TIERS,
  building, calamityOfDay, fanLotsNearFirst, forceCalamityKind, forcedCalamityKind, menacePhase, nextFloor, placeContext,
  placeError, population, queueFull, tierForPop,
} from '@/rules';
import { catchUp, getKingdom, resetKingdom, update, useKingdom } from '@/kingdom/store';
import { clearFinished, noteFinished } from '@/kingdom/finished';
import { noteStruck } from '@/kingdom/struck';
import { cityHour, cityPaused, pauseCity, playCalamity, playFete, quake, resumeCity } from '@/city/godot';
import { addScrollMinutes, getMenace, resetScroll, setScrollMinutes, useMenace } from '@/kingdom/menace';
import { promoteNow, replayPlusMoments, setPlusDev, useSettings } from '@/kingdom/settings';
import { plusOn, plusReady } from '@/plus';
import { checkStormNow, setFocusDone, setFocusLive, startFocusGuard, stopFocusGuard, widgetPreview } from '@/guard';
import { takeCityPhoto } from '@/city/photo';
import { getFocus } from '@/kingdom/focus';
import { calamityName, siteWhat } from '@/ui/words';
import { pullStorm } from '@/guard/storm';
import { colors, font, setThemeMode, useThemeMode } from '@/ui/theme';
import { Icon, type IconName } from '@/ui/kit';
import { KitGallery } from '@/ui/KitGallery';
import { feelFocus, feelPlace, feelStrike } from '@/feel';
import { reviewNow } from '@/review';
import { statsFromDev, statsFromDevOn, statsReady } from '@/stats';

/**
 * Les outils de test : dans la version de développement, et dans une version de sortie compilée exprès
 * avec EXPO_PUBLIC_DEV_TOOLS=1 (pour essayer sur un téléphone). Jamais dans celle du Play Store.
 */
export const DEV_TOOLS = __DEV__ || process.env.EXPO_PUBLIC_DEV_TOOLS === '1';

const HOUR = 3_600_000;
const BTN = 48;

const s = (n: number) => (n > 1 ? 's' : '');

type Tab = 'cite' | 'royaume' | 'calamites' | 'appli';
const TABS: [Tab, string][] = [['cite', 'Cité'], ['royaume', 'Royaume'], ['calamites', 'Calamités'], ['appli', 'Appli']];

/** La calamité de tous les soirs : le tirage du jour, ou l'une des quatre imposée (en mémoire seulement). */
type KindChoice = CalamityKind | 'tirage';
const KINDS: [KindChoice, string][] = [['tirage', 'Tirage'], ['fire', 'Feu'], ['sand', 'Sable'], ['quake', 'Séisme'], ['flood', 'Crue']];

/** Les seuils des phases (docs/calamites.md), en minutes selon la limite. */
const PHASES: [string, (limit: number) => number][] = [
  ['Calme', () => 0],
  ['Ombre', (l) => l * MENACE.skyDark],
  ['Approche', (l) => l * MENACE.omen],
  ['Présage', (l) => l],
  ['Frappe', (l) => l + MENACE.firstCalamityAfter],
  ['Tour', (l) => l + MENACE.firstCalamityAfter + (FLOOR_LOSS_LEVEL - 1) * MENACE.calamityEvery],
];

const tonight = () => calamityName(calamityOfDay(Date.now())).toLowerCase();

/** Le scroll du jour passe au seuil d'une phase. La calamité ne frappe pas pour autant : le natif seul la note. */
function jumpTo(label: string, at: (limit: number) => number): string {
  const { limit } = getMenace();
  const n = Math.ceil(at(limit));
  setScrollMinutes(n);
  const p = menacePhase(n, limit);
  return `${label} : ${n} min sur ${limit}, avancée ${p.approach.toFixed(2)}, ce soir ${tonight()}`;
}

function tierText(r: Report): string {
  return r.tierUps.length ? ', palier atteint !' : '';
}

/** Les habitants gagnés d'un coup (étages, bâtiments, réparations) font monter le palier, comme à la fin d'un focus. */
function raiseTier(k: Kingdom): void {
  k.tier = Math.max(k.tier, tierForPop(population(k)));
}

function focus(minutes: number): string {
  const now = Date.now();
  const fact: Fact = { kind: 'focus', id: `dev-focus-${now}`, start: now - minutes * 60_000, end: now, stopped: false };
  const before = population(getKingdom());
  const r = catchUp([fact], now);
  noteFinished(r, population(getKingdom()) - before, minutes);
  const n = r.done.length;
  const wasted = Math.round(r.wasted);
  return `Blocage ${minutes} min : ${n} chantier${s(n)} fini${s(n)}${wasted > 0 ? `, ${wasted} min perdues` : ''}${tierText(r)}`;
}

/** Toute la file finie d'un coup, réparations et ruines comprises : un focus aussi long qu'il le faut. */
function finishAll(): string {
  const now = Date.now();
  const fact: Fact = { kind: 'focus', id: `dev-finish-${now}`, start: now - 100_000 * 60_000, end: now, stopped: false };
  const before = population(getKingdom());
  const r = catchUp([fact], now);
  noteFinished(r, population(getKingdom()) - before, 25);
  const n = r.done.length;
  return n ? `${n} chantier${s(n)} fini${s(n)}${tierText(r)}` : 'Aucun chantier en file';
}

/**
 * La dernière brique rejouée, sans rien finir pour de vrai : sur le dernier bâtiment debout, sur le dernier étage, ou
 * sur trois chantiers d'un coup. L'accueil la joue en fermant le panneau.
 */
function lastBrick(what: 'building' | 'floor' | 'many'): string {
  const k = getKingdom();
  const ids = k.buildings.filter((b) => b.state === 'built' && !b.base).map((b) => b.id).reverse();
  const on = (id: number): Report['done'][number] => ({ kind: 'building', id, rebuild: false, upgrade: false, repair: false });
  const floor: Report['done'] = k.floors > 0 ? [{ kind: 'floor', floors: k.floors }] : [];
  const done = what === 'floor' ? floor : what === 'building' ? ids.slice(0, 1).map(on) : [...floor, ...ids.slice(0, 2).map(on)];
  if (!done.length) return what === 'floor' ? 'La tour n’a pas encore d’étage' : 'Aucun bâtiment à toi debout';
  noteFinished({ calamities: [], tierUps: [], done, wasted: 0 }, 5 * done.length, 25);
  return 'Ferme le panneau : la dernière brique t’attend';
}

/** La tour gagne ou perd des étages tout de suite, sans file ni matériaux. */
function addFloors(n: number): string {
  return update((k) => {
    if (n < 0 && k.floors === 0) return 'La tour n’a plus d’étage';
    k.floors = Math.max(0, k.floors + n);
    raiseTier(k);
    return `Tour : ${k.floors} étage${s(k.floors)}`;
  });
}

/**
 * L'étage en chantier, mis en tête de file et gratuit, avance d'un quart à chaque appui : on voit l'échafaudage
 * et le mur monter. Au quatrième appui, il est fini.
 */
function floorStep(): string {
  return update((k) => {
    const at = k.queue.findIndex((q) => q.kind === 'floor');
    if (at < 0) {
      if (queueFull(k)) return 'File pleine : « Tout finir » d’abord';
      const f = nextFloor(k);
      k.queue.unshift({ kind: 'floor', minutesLeft: f.focusMin, minutesTotal: f.focusMin });
      return `Étage ${k.floors + 1} en chantier : 0 %`;
    }
    const q = k.queue.splice(at, 1)[0]!;
    q.minutesLeft = Math.max(0, q.minutesLeft - q.minutesTotal / 4);
    if (q.minutesLeft <= 1e-9) {
      k.floors++;
      raiseTier(k);
      return `Étage ${k.floors} fini`;
    }
    k.queue.unshift(q);
    return `Étage ${k.floors + 1} en chantier : ${Math.round(100 * (1 - q.minutesLeft / q.minutesTotal))} %`;
  });
}

/** Des bâtiments debout tout de suite, d'un type débloqué tiré au hasard, sur une place libre près de la tour. */
function addBuildings(count: number): string {
  return update((k) => {
    const types = (Object.keys(BUILDINGS) as BuildingType[]).filter((t) => BUILDINGS[t].tier <= k.tier);
    let n = 0;
    for (let x = 0; x < count; x++) {
      const type = types[Math.floor(Math.random() * types.length)]!;
      const ctx = placeContext(k);
      // parmi les premières places libres : la cité pousse autour de la tour, sans être tirée au cordeau
      const spots = fanLotsNearFirst(ctx.rings).filter(([i, j]) => placeError(k, type, i, j, ctx) === null).slice(0, 8);
      const spot = spots[Math.floor(Math.random() * spots.length)];
      if (!spot) continue;
      k.buildings.push({ id: k.nextId++, type, i: spot[0], j: spot[1], state: 'built' });
      n++;
    }
    raiseTier(k);
    return `${n} bâtiment${s(n)} posé${s(n)}`;
  });
}

/** Tout est relevé et réparé d'un coup, sans focus : ruines, reconstructions en file, bâtiments abîmés. */
function repairAll(): string {
  return update((k) => {
    let n = 0;
    const fix = (id: number) => {
      const b = building(k, id);
      if (!b) return;
      b.state = 'built';
      delete b.damage;
      delete b.struck;
      n++;
    };
    k.queue = k.queue.filter((q) => {
      if (q.kind !== 'building' || !(q.rebuild || q.repair)) return true;
      fix(q.id);
      return false;
    });
    for (const b of k.buildings) if (b.state === 'ruin' || (b.damage ?? 0) > 0) fix(b.id);
    raiseTier(k);
    return n ? `${n} bâtiment${s(n)} relevé${s(n)} ou réparé${s(n)}` : 'Rien à réparer';
  });
}

function addResources(n: number): string {
  update((k) => {
    for (const m of MATERIALS) k.res[m] += n;
  });
  return `+${n} bois, briques et marbre`;
}

function emptyResources(): string {
  update((k) => {
    for (const m of MATERIALS) k.res[m] = 0;
  });
  return 'Plus aucun matériau';
}

/** Change de palier sans attendre les habitants. Redescendre puis remonter rejoue la fête. */
function shiftTier(d: number): string {
  return update((k) => {
    k.tier = Math.min(Math.max(k.tier + d, 0), TIERS.length - 1);
    return `Palier : ${TIERS[k.tier]!.name}${d < 0 ? ' (+1 rejoue la fête)' : ''}`;
  });
}

/** Du revenu passif : on recule l'horloge du royaume, puis on rattrape. */
function skipHours(h: number): string {
  update((k) => {
    k.clock -= h * HOUR;
  });
  const r = catchUp();
  return `${h} h de revenu ajoutée${s(h)}${tierText(r)}`;
}

function calamity(level: number): string {
  const now = Date.now();
  const r = catchUp([{ kind: 'calamity', id: `dev-calamity-${now}`, at: now, level }], now);
  const c = r.calamities[0];
  if (!c) return `Calamité ${level} : rien ne s'est passé`;
  playCalamity(c);
  const n = c.ruined.length;
  const d = c.damaged.length;
  return `${calamityName(calamityOfDay(now))} ${level} : ${n} ruine${s(n)}, ${d} abîmé${s(d)}${c.floorLost ? ', un étage perdu' : ''}`;
}

/**
 * Le retour après une frappe (lot 2), sans attendre le natif : des calamités notées comme s'il les avait vues,
 * racontées par l'accueil en fermant le panneau. `yesterday` : niveaux 1 à 3 hier soir (« Reconstruire »),
 * sinon une frappe maintenant (« Bloquer 1 h » tant qu'elle rôde).
 */
function struckReturn(yesterday: boolean): string {
  const now = Date.now();
  const eve = new Date(now - 24 * HOUR);
  eve.setHours(21, 0, 0, 0);
  const facts: Fact[] = yesterday
    ? [1, 2, 3].map((level) => ({ kind: 'calamity', id: `dev-struck-${now}-${level}`, at: eve.getTime() + (level - 1) * 30 * 60_000, level }))
    : [{ kind: 'calamity', id: `dev-struck-${now}`, at: now, level: 1 }];
  const before = population(getKingdom());
  const r = catchUp(facts, now);
  noteStruck(r.calamities, before - population(getKingdom()));
  return `${r.calamities.length} frappe${s(r.calamities.length)}, racontée${s(r.calamities.length)} en fermant le panneau`;
}

/** La vérification que le natif fait toutes les 15 min, tout de suite, puis ce qu'elle a noté est rejoué. */
async function stormNow(): Promise<string> {
  const what = await checkStormNow();
  const n = await pullStorm(() => {});
  return `Orage : ${what}${n ? ` · ${n} frappe${s(n)}, racontée${s(n)} en fermant le panneau` : ''}`;
}

/**
 * La notification du focus en direct (lot 6), deux minutes, sans focus ni chantier : rien ne bouge dans la cité.
 * Les applis suivies sont bloquées pendant ces deux minutes, comme pendant un vrai focus.
 */
function liveTest(): string {
  if (getFocus()) return 'Un vrai blocage court déjà';
  const start = Date.now();
  const end = start + 2 * 60_000;
  startFocusGuard(start, end).catch(() => {});
  setFocusDone(end, 'Test fini', 'Rien n’a changé dans ta cité.').catch(() => {});
  setFocusLive(end, siteWhat(getKingdom()) ?? 'Blocage en cours').catch(() => {});
  return 'Notification du blocage pour 2 min';
}

export function DevMenu({ fps, open, onClose, onIntro }: {
  fps: number | null; open: boolean; onClose: () => void;
  /** revoir le premier lancement, sur le royaume tel qu'il est */
  onIntro: () => void;
}) {
  const insets = useSafeAreaInsets();
  const win = useWindowDimensions();
  const k = useKingdom();
  const menace = useMenace();
  const settings = useSettings();
  const [wasOpen, setWasOpen] = useState(false);
  const [paused, setPaused] = useState(false);
  const themeMode = useThemeMode();
  const [tab, setTab] = useState<Tab>('royaume');
  const [kind, setKind] = useState<KindChoice>(() => forcedCalamityKind() ?? 'tirage');
  const [kit, setKit] = useState(false);
  const [note, setNote] = useState('');
  const [confirmReset, setConfirmReset] = useState(false);
  const [statsDev, setStatsDev] = useState(statsFromDevOn);

  if (!DEV_TOOLS) return null;

  if (open !== wasOpen) {
    setWasOpen(open);
    if (open) {
      setPaused(cityPaused());
      setNote('');
      setConfirmReset(false);
    }
  }

  const togglePause = () => {
    if (paused) resumeCity();
    else pauseCity();
    setPaused(!paused);
    setNote(paused ? 'Cité relancée' : 'Cité en pause');
  };

  const reset = () => {
    if (!confirmReset) {
      setConfirmReset(true);
      setNote('Toucher encore pour tout effacer');
      return;
    }
    resetKingdom();
    clearFinished();
    setConfirmReset(false);
    setNote('Nouveau royaume');
  };

  const pickKind = (v: KindChoice) => {
    forceCalamityKind(v === 'tirage' ? null : v);
    setKind(v);
    setNote(`Ce soir : ${tonight()}${v === 'tirage' ? ' (le tirage du jour)' : ''}`);
  };

  const fpsText = fps != null ? `${fps} img/s` : '';
  const standing = k.buildings.filter((b) => b.state === 'built').length;
  const hurt = k.buildings.filter((b) => b.state === 'ruin' || (b.damage ?? 0) > 0).length;

  if (!open) return null;

  return (
    // Plus haut que l'écran une fois toutes ses rangées : il s'arrête sous la marge du haut et ses rangées défilent,
    // la tête (et sa croix) reste visible.
    <View style={[styles.sheet, { paddingBottom: insets.bottom + 16, maxHeight: win.height - insets.top - 8 }]}>
      <View style={styles.head}>
        <Text style={styles.title}>Outils de test</Text>
        <Text style={styles.fps}>{fpsText}</Text>
        <Pressable style={({ pressed }) => [styles.close, pressed && styles.pressed]} hitSlop={8} onPress={onClose}>
          <Text style={styles.closeText}>✕</Text>
        </Pressable>
      </View>

      {/* Le royaume en direct : on voit chaque bouton agir sans fermer le panneau. */}
      <View style={styles.status}>
        <Fig icon="palier" value={TIERS[k.tier]!.name} />
        <Fig icon="population" value={population(k)} />
        <Fig icon="tour" value={k.floors} />
        <Fig icon="chantier" value={`${k.queue.length}/${QUEUE_MAX}`} />
        <Fig icon="bois" value={Math.floor(k.res.wood)} />
        <Fig icon="briques" value={Math.floor(k.res.brick)} />
        <Fig icon="marbre" value={Math.floor(k.res.marble)} />
      </View>

      <View style={styles.row}>
        {TABS.map(([t, label]) => (
          <Btn key={t} text={label} on={tab === t} onPress={() => setTab(t)} />
        ))}
      </View>

      <Text style={styles.note} numberOfLines={2}>{note || ' '}</Text>

      <ScrollView style={styles.scroll} showsVerticalScrollIndicator={false}>
        {tab === 'cite' && (
          <>
            <Row label="Heure (interface et cité)">
              {(['auto', 'day', 'night'] as const).map((m) => (
                <Btn
                  key={m}
                  text={m === 'auto' ? "À l'heure" : m === 'day' ? 'Jour' : 'Nuit'}
                  on={themeMode === m}
                  onPress={() => {
                    setThemeMode(m);
                    // midi pour le jour, la pleine nuit des captures pour la nuit, sinon l'heure du téléphone
                    void cityHour(m === 'auto' ? null : m === 'day' ? 0.5 : 0.93);
                  }}
                />
              ))}
            </Row>
            <Row label="Scène (le royaume ne change pas)">
              <Btn text="Séisme" onPress={() => { quake(); setNote('Séisme dans la cité'); }} />
              <Btn text="Fête" onPress={() => { playFete(); setNote('Fontaines et gerbes d\'étincelles, sans la carte du palier'); }} />
              <Btn text={paused ? 'Reprendre' : 'Pause'} on={paused} onPress={togglePause} />
            </Row>
            <Row label="Dernière brique (rejouée en fermant le panneau)">
              <Btn text="Bâtiment" onPress={() => setNote(lastBrick('building'))} />
              <Btn text="Étage" onPress={() => setNote(lastBrick('floor'))} />
              <Btn text="Trois d’un coup" onPress={() => setNote(lastBrick('many'))} />
            </Row>
            <Row label="Vibrations">
              <Btn text="Pose" onPress={feelPlace} />
              <Btn text="Blocage" onPress={feelFocus} />
              <Btn text="Frappe" onPress={feelStrike} />
            </Row>
          </>
        )}

        {tab === 'royaume' && (
          <>
            <Row label={`Tour · ${k.floors} étage${s(k.floors)} · « Chantier » avance d'un quart`}>
              <Btn text="−1" onPress={() => setNote(addFloors(-1))} />
              <Btn text="+1" onPress={() => setNote(addFloors(1))} />
              <Btn text="+5" onPress={() => setNote(addFloors(5))} />
              <Btn text="Chantier" onPress={() => setNote(floorStep())} />
            </Row>
            <Row label={`Chantiers · file ${k.queue.length}/${QUEUE_MAX}`}>
              <Btn text="Blocage 25" onPress={() => setNote(focus(25))} />
              <Btn text="Blocage 60" onPress={() => setNote(focus(60))} />
              <Btn text="Tout finir" onPress={() => setNote(finishAll())} />
            </Row>
            <Row label={`Bâtiments · ${standing} debout${hurt ? `, ${hurt} touché${s(hurt)}` : ''}`}>
              <Btn text="+5 au hasard" onPress={() => setNote(addBuildings(5))} />
              <Btn text="Tout réparer" onPress={() => setNote(repairAll())} />
            </Row>
            <Row label="Matériaux (bois, briques et marbre)">
              <Btn text="+100" onPress={() => setNote(addResources(100))} />
              <Btn text="+1000" onPress={() => setNote(addResources(1000))} />
              <Btn text="Vider" onPress={() => setNote(emptyResources())} />
            </Row>
            <Row label={`Palier · ${TIERS[k.tier]!.name} · −1 puis +1 rejoue la fête`}>
              <Btn text="Palier −1" onPress={() => setNote(shiftTier(-1))} />
              <Btn text="Palier +1" onPress={() => setNote(shiftTier(1))} />
            </Row>
            <Row label="Revenu passif, royaume">
              <Btn text="+1 h" onPress={() => setNote(skipHours(1))} />
              <Btn text="+8 h" onPress={() => setNote(skipHours(8))} />
              <Btn text={confirmReset ? 'Sûr ?' : 'Recommencer'} danger onPress={reset} />
            </Row>
          </>
        )}

        {tab === 'calamites' && (
          <>
            <Row label={`Calamité du soir · ${tonight()}`}>
              {KINDS.map(([v, label]) => (
                <Btn key={v} text={label} on={kind === v} onPress={() => pickKind(v)} />
              ))}
            </Row>
            <Row label="Frapper maintenant">
              {[1, 2, 3].map((l) => (
                <Btn key={l} text={`Niveau ${l}`} onPress={() => setNote(calamity(l))} />
              ))}
            </Row>
            <Row label={`Scroll du jour · ${menace.minutes} min sur ${menace.limit}`}>
              <Btn text="+15 min" onPress={() => { addScrollMinutes(15); setNote('15 min de scroll en plus'); }} />
              <Btn text="Remettre à 0" onPress={() => { resetScroll(); setNote('Scroll remis à zéro'); }} />
            </Row>
            <Row label="Phase (le scroll saute au seuil)">
              {PHASES.slice(0, 3).map(([label, at]) => (
                <Btn key={label} text={label} onPress={() => setNote(jumpTo(label, at))} />
              ))}
            </Row>
            <Row label="">
              {PHASES.slice(3).map(([label, at]) => (
                <Btn key={label} text={label} onPress={() => setNote(jumpTo(label, at))} />
              ))}
            </Row>
            <Row label="Retour après une frappe (en fermant le panneau)">
              <Btn text="Ce soir" onPress={() => setNote(struckReturn(false))} />
              <Btn text="Hier soir ×3" onPress={() => setNote(struckReturn(true))} />
            </Row>
            <Row label="Orage (vrai compteur, sans attendre les 15 min)">
              <Btn text="Vérifier maintenant" onPress={() => { stormNow().then(setNote, (e) => setNote(String(e))); }} />
            </Row>
          </>
        )}

        {tab === 'appli' && (
          <>
            <Row label="Premier lancement, réglages de demain">
              <Btn text="1er lancement" onPress={onIntro} />
              <Btn
                text="Passer à minuit"
                onPress={() => setNote(promoteNow() ? 'La limite et les applis de demain comptent déjà' : 'Rien de changé pour demain')}
              />
            </Row>
            <Row label="Notification du blocage (2 min, sans rien changer à la cité)">
              <Btn text="Montrer" onPress={() => setNote(liveTest())} />
              <Btn text="Couper" onPress={() => { if (!getFocus()) stopFocusGuard().catch(() => {}); setNote('Notification coupée'); }} />
            </Row>
            <Row label="Photo de la cité (widget, écran verrouillé)">
              <Btn text="Photo" onPress={() => { takeCityPhoto(); setNote('Photo prise'); }} />
              <Btn text="Widget 4×2" onPress={() => { widgetPreview(320, 160).then((p) => setNote(p || 'Pas de module'), (e) => setNote(String(e))); }} />
              <Btn text="2×2" onPress={() => { widgetPreview(160, 160).then((p) => setNote(p || 'Pas de module'), (e) => setNote(String(e))); }} />
            </Row>
            <Row label="Statistiques (PostHog), note du store">
              <Btn
                text={statsDev ? 'Stats : envoi on' : 'Stats : envoi off'}
                on={statsDev}
                onPress={() => {
                  if (!statsReady) { setNote('Aucun projet PostHog branché (clé absente de app/.env)'); return; }
                  statsFromDev(!statsDev);
                  setStatsDev(!statsDev);
                  setNote(statsDev ? 'La version de test n’envoie plus rien' : 'Les événements partent vers PostHog');
                }}
              />
              <Btn text="Note du store" onPress={() => { reviewNow().then(setNote, (e) => setNote(String(e))); }} />
            </Row>
            <Row label={`Calamity+ · ${plusOn(settings) ? 'ouvert' : 'fermé'}${settings.plusDev === undefined ? ' (Google Play)' : ' (forcé ici)'}${plusReady ? '' : ' · achats non branchés'}`}>
              <Btn text="Ouvert" on={settings.plusDev === true} onPress={() => { setPlusDev(true); setNote('Calamity+ forcé ouvert'); }} />
              <Btn text="Fermé" on={settings.plusDev === false} onPress={() => { setPlusDev(false); setNote('Calamity+ forcé fermé'); }} />
              <Btn text="Google Play" on={settings.plusDev === undefined} onPress={() => { setPlusDev(null); setNote('Calamity+ suit Google Play'); }} />
            </Row>
            <Row label="Moments de vente (1re maison, seuil de la Ville)">
              <Btn text="Les revoir" onPress={() => { replayPlusMoments(); setNote('Ils se rouvriront au prochain retour sur la cité'); }} />
            </Row>
            <Row label="Kit de l'interface">
              <Btn text="Voir le kit" onPress={() => setKit(true)} />
            </Row>
          </>
        )}
      </ScrollView>
      {kit && <KitGallery onClose={() => setKit(false)} />}
    </View>
  );
}

/** Une icône et un chiffre de la ligne d'état, aux couleurs fixes du panneau (il reste sombre de jour). */
function Fig({ icon, value }: { icon: IconName; value: string | number }) {
  return (
    <View style={styles.fig}>
      <Icon name={icon} size={16} color={colors.textDim} />
      <Text style={styles.figText}>{value}</Text>
    </View>
  );
}

function Row({ label, children }: { label: string; children: ReactNode }) {
  return (
    <View style={styles.section}>
      {label ? <Text style={styles.label}>{label}</Text> : null}
      <View style={styles.row}>{children}</View>
    </View>
  );
}

/** `on` : le choix en cours (onglet, heure, calamité imposée), cerclé d'or. */
function Btn({ text, onPress, danger, on }: { text: string; onPress: () => void; danger?: boolean; on?: boolean }) {
  return (
    <Pressable
      style={({ pressed }) => [styles.btn, on && styles.on, danger && styles.danger, pressed && styles.pressed]}
      accessibilityRole="button"
      accessibilityState={on === undefined ? undefined : { selected: on }}
      onPress={onPress}
    >
      <Text style={[styles.btnText, on && styles.onText]} numberOfLines={1} adjustsFontSizeToFit minimumFontScale={0.75}>
        {text}
      </Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  sheet: {
    position: 'absolute', left: 0, right: 0, bottom: 0, paddingTop: 12, paddingHorizontal: 16,
    borderTopLeftRadius: 24, borderTopRightRadius: 24,
    backgroundColor: colors.glassSheet, borderTopWidth: 1, borderColor: colors.gold,
  },
  head: { flexDirection: 'row', alignItems: 'center', gap: 12 },
  title: { color: colors.text, fontSize: 20, fontFamily: font.heavy },
  fps: { flex: 1, color: colors.textDim, fontSize: 13 },
  close: {
    width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center',
    backgroundColor: colors.glassLight, borderWidth: 1, borderColor: colors.hairline,
  },
  closeText: { color: colors.text, fontSize: 18, fontFamily: font.bold },
  status: { flexDirection: 'row', flexWrap: 'wrap', columnGap: 14, rowGap: 4, marginTop: 6, marginBottom: 10 },
  fig: { flexDirection: 'row', alignItems: 'center', gap: 4 },
  figText: { color: colors.text, fontSize: 14, fontFamily: font.bold },
  note: { color: colors.jade, fontSize: 13, marginTop: 6, minHeight: 34 },
  scroll: { flexGrow: 0 },
  section: { marginTop: 8 },
  label: { color: colors.textDim, fontSize: 12, marginBottom: 6, fontFamily: font.bold },
  row: { flexDirection: 'row', gap: 8 },
  btn: {
    flex: 1, height: BTN, borderRadius: 14, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 6,
    backgroundColor: colors.glassLight, borderWidth: 1, borderColor: colors.hairline, borderTopColor: colors.gold,
  },
  on: { borderWidth: 1.5, borderColor: colors.goldBright, backgroundColor: colors.goldSoft },
  onText: { color: colors.goldLight },
  danger: { backgroundColor: 'rgba(240, 138, 75, 0.25)', borderColor: colors.ember },
  pressed: { opacity: 0.6 },
  btnText: { color: colors.text, fontSize: 15, fontFamily: font.bold },
});
