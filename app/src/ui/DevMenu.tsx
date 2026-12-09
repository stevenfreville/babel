// Outils de test : un panneau d'actions rapides, ouvert par le bouton réglages de l'accueil
// (en attendant le vrai écran Réglages). Visible aussi dans les builds de release (c'est ce qu'on
// installe sur le Pixel) : à couper avant la sortie.

import { type ReactNode, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, useWindowDimensions, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { FLOOR_LOSS_LEVEL, Fact, MENACE, Report, TIERS, calamityOfDay, menacePhase, population } from '@/rules';
import { catchUp, getKingdom, resetKingdom, update } from '@/kingdom/store';
import { noteStruck } from '@/kingdom/struck';
import { cityHour, cityPaused, pauseCity, playCalamity, quake, resumeCity } from '@/city/godot';
import { addScrollMinutes, getMenace, resetScroll, setScrollMinutes } from '@/kingdom/menace';
import { promoteNow } from '@/kingdom/settings';
import { checkStormNow } from '@/guard';
import { pullStorm } from '@/guard/storm';
import { colors, font, setThemeMode, useThemeMode } from '@/ui/theme';
import { KitGallery } from '@/ui/KitGallery';
import { feelFocus, feelPlace, feelStrike } from '@/feel';
import { reviewNow } from '@/review';
import { statsFromDev, statsFromDevOn, statsReady } from '@/stats';

export const DEV_TOOLS = true;

const HOUR = 3_600_000;
const BTN = 48;

const s = (n: number) => (n > 1 ? 's' : '');

/** Les seuils des phases (docs/calamites.md), en minutes selon la limite. */
const PHASES: [string, (limit: number) => number][] = [
  ['Calme', () => 0],
  ['Ombre', (l) => l * MENACE.skyDark],
  ['Approche', (l) => l * MENACE.omen],
  ['Présage', (l) => l],
  ['Frappe', (l) => l + MENACE.firstCalamityAfter],
  ['Tour', (l) => l + MENACE.firstCalamityAfter + (FLOOR_LOSS_LEVEL - 1) * MENACE.calamityEvery],
];

/** Le scroll du jour passe au seuil d'une phase. La calamité ne frappe pas pour autant : le natif seul la note. */
function jumpTo(label: string, at: (limit: number) => number): string {
  const { limit } = getMenace();
  const n = Math.ceil(at(limit));
  setScrollMinutes(n);
  const p = menacePhase(n, limit);
  return `${label} : ${n} min sur ${limit}, avancée ${p.approach.toFixed(2)}, ce soir ${calamityOfDay(Date.now())}`;
}

function tierText(r: Report): string {
  return r.tierUps.length ? ', palier atteint !' : '';
}

function focus(minutes: number): string {
  const now = Date.now();
  const fact: Fact = { kind: 'focus', id: `dev-focus-${now}`, start: now - minutes * 60_000, end: now, stopped: false };
  const r = catchUp([fact], now);
  const n = r.done.length;
  const wasted = Math.round(r.wasted);
  return `Focus ${minutes} min : ${n} chantier${s(n)} fini${s(n)}${wasted > 0 ? `, ${wasted} min perdues` : ''}${tierText(r)}`;
}

/** La vérification que le natif fait toutes les 15 min, tout de suite, puis ce qu'elle a noté est rejoué. */
async function stormNow(): Promise<string> {
  const what = await checkStormNow();
  const n = await pullStorm(() => {});
  return `Orage : ${what}${n ? ` · ${n} frappe${s(n)}, racontée${s(n)} en fermant le panneau` : ''}`;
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

function calamity(level: number): string {
  const now = Date.now();
  const r = catchUp([{ kind: 'calamity', id: `dev-calamity-${now}`, at: now, level }], now);
  const c = r.calamities[0];
  if (!c) return `Calamité ${level} : rien ne s'est passé`;
  playCalamity(c);
  const n = c.ruined.length;
  const d = c.damaged.length;
  return `Calamité ${level} : ${n} ruine${s(n)}, ${d} abîmé${s(d)}${c.floorLost ? ', un étage perdu' : ''}`;
}

function addResources(): string {
  update((k) => {
    k.res.wood += 100;
    k.res.brick += 100;
    k.res.marble += 100;
  });
  return '+100 bois, briques et marbre';
}

/** Une heure de revenu passif : on recule l'horloge du royaume, puis on rattrape. */
/** Monte d'un palier sans attendre les habitants (le palier ne redescend jamais). */
function nextTier(): string {
  let tier = 0;
  update((k) => {
    k.tier = Math.min(k.tier + 1, TIERS.length - 1);
    tier = k.tier;
  });
  return `Palier : ${TIERS[tier]!.name}`;
}

function skipHour(): string {
  update((k) => {
    k.clock -= HOUR;
  });
  const r = catchUp();
  return `1 h de revenu ajoutée${tierText(r)}`;
}

export function DevMenu({ fps, open, onClose, onIntro }: {
  fps: number | null; open: boolean; onClose: () => void;
  /** revoir le premier lancement, sur le royaume tel qu'il est */
  onIntro: () => void;
}) {
  const insets = useSafeAreaInsets();
  const win = useWindowDimensions();
  const [wasOpen, setWasOpen] = useState(false);
  const [paused, setPaused] = useState(false);
  const themeMode = useThemeMode();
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
    setConfirmReset(false);
    setNote('Nouveau royaume');
  };

  const fpsText = fps != null ? `${fps} img/s` : '';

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
      <Text style={styles.note} numberOfLines={2}>{note || ' '}</Text>
      <ScrollView style={styles.scroll} showsVerticalScrollIndicator={false}>

      <Row label="Heure (interface et cité)">
        {(['auto', 'day', 'night'] as const).map((m) => (
          <Btn
            key={m}
            text={`${themeMode === m ? '● ' : ''}${m === 'auto' ? "À l'heure" : m === 'day' ? 'Jour' : 'Nuit'}`}
            onPress={() => {
              setThemeMode(m);
              // midi pour le jour, la pleine nuit des captures pour la nuit, sinon l'heure du téléphone
              void cityHour(m === 'auto' ? null : m === 'day' ? 0.5 : 0.93);
            }}
          />
        ))}
      </Row>
      <Row label="Kit de l'interface">
        <Btn text="Voir le kit" onPress={() => setKit(true)} />
      </Row>
      {kit && <KitGallery onClose={() => setKit(false)} />}
      <Row label="Cité">
        <Btn text="Séisme" onPress={() => { quake(); setNote('Séisme dans la cité'); }} />
        <Btn text={paused ? 'Reprendre' : 'Pause'} onPress={togglePause} />
      </Row>
      <Row label="Focus">
        <Btn text="+25 min" onPress={() => setNote(focus(25))} />
        <Btn text="+60 min" onPress={() => setNote(focus(60))} />
      </Row>
      <Row label="Calamité">
        {[1, 2, 3].map((l) => (
          <Btn key={l} text={`Niveau ${l}`} onPress={() => setNote(calamity(l))} />
        ))}
      </Row>
      <Row label="Scroll du jour">
        <Btn text="+15 min" onPress={() => { addScrollMinutes(15); setNote('15 min de scroll en plus'); }} />
        <Btn text="Remettre à 0" onPress={() => { resetScroll(); setNote('Scroll remis à zéro'); }} />
      </Row>
      <Row label="Phase de la calamité (le scroll saute au seuil)">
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
      <Row label="Royaume">
        <Btn text="+100 de chaque" onPress={() => setNote(addResources())} />
        <Btn text="+1 h" onPress={() => setNote(skipHour())} />
        <Btn text={confirmReset ? 'Sûr ?' : 'Recommencer'} danger onPress={reset} />
      </Row>
      <Row label="Palier, premier lancement, réglages de demain">
        <Btn text="Palier +1" onPress={() => setNote(nextTier())} />
        <Btn text="1er lancement" onPress={onIntro} />
        <Btn
          text="Passer à minuit"
          onPress={() => setNote(promoteNow() ? 'La limite et les applis de demain comptent déjà' : 'Rien de changé pour demain')}
        />
      </Row>
      <Row label="Statistiques (PostHog), note du store">
        <Btn
          text={statsDev ? 'Stats : envoi on' : 'Stats : envoi off'}
          onPress={() => {
            if (!statsReady) { setNote('Aucun projet PostHog branché (clé absente de app/.env)'); return; }
            statsFromDev(!statsDev);
            setStatsDev(!statsDev);
            setNote(statsDev ? 'La version de test n’envoie plus rien' : 'Les événements partent vers PostHog');
          }}
        />
        <Btn text="Note du store" onPress={() => { reviewNow().then(setNote, (e) => setNote(String(e))); }} />
      </Row>
      <Row label="Vibrations (sans rien changer à la cité)">
        <Btn text="Pose" onPress={feelPlace} />
        <Btn text="Focus" onPress={feelFocus} />
        <Btn text="Frappe" onPress={feelStrike} />
      </Row>
      </ScrollView>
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

function Btn({ text, onPress, danger }: { text: string; onPress: () => void; danger?: boolean }) {
  return (
    <Pressable style={({ pressed }) => [styles.btn, danger && styles.danger, pressed && styles.pressed]} onPress={onPress}>
      <Text style={styles.btnText} numberOfLines={1}>{text}</Text>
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
  note: { color: colors.jade, fontSize: 13, marginTop: 6, minHeight: 34 },
  scroll: { flexGrow: 0 },
  section: { marginTop: 8 },
  label: { color: colors.textDim, fontSize: 12, marginBottom: 6, fontFamily: font.bold },
  row: { flexDirection: 'row', gap: 8 },
  btn: {
    flex: 1, height: BTN, borderRadius: 14, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 6,
    backgroundColor: colors.glassLight, borderWidth: 1, borderColor: colors.hairline, borderTopColor: colors.gold,
  },
  danger: { backgroundColor: 'rgba(240, 138, 75, 0.25)', borderColor: colors.ember },
  pressed: { opacity: 0.6 },
  btnText: { color: colors.text, fontSize: 15, fontFamily: font.bold },
});
