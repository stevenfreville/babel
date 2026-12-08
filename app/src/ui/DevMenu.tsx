// Outils de test : un panneau d'actions rapides, ouvert par le bouton réglages de l'accueil
// (en attendant le vrai écran Réglages). Visible aussi dans les builds de release (c'est ce qu'on
// installe sur le Pixel) : à couper avant la sortie.

import { type ReactNode, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Fact, Report, TIERS } from '@/rules';
import { catchUp, resetKingdom, update } from '@/kingdom/store';
import { cityHour, cityPaused, pauseCity, playCalamity, quake, resumeCity } from '@/city/godot';
import { addScrollMinutes, resetScroll } from '@/kingdom/menace';
import { colors, font, setThemeMode, useThemeMode } from '@/ui/theme';
import { KitGallery } from '@/ui/KitGallery';

export const DEV_TOOLS = true;

const HOUR = 3_600_000;
const BTN = 48;

const s = (n: number) => (n > 1 ? 's' : '');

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

export function DevMenu({ fps, open, onClose }: { fps: number | null; open: boolean; onClose: () => void }) {
  const insets = useSafeAreaInsets();
  const [wasOpen, setWasOpen] = useState(false);
  const [paused, setPaused] = useState(false);
  const themeMode = useThemeMode();
  const [kit, setKit] = useState(false);
  const [note, setNote] = useState('');
  const [confirmReset, setConfirmReset] = useState(false);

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
    <View style={[styles.sheet, { paddingBottom: insets.bottom + 16 }]}>
      <View style={styles.head}>
        <Text style={styles.title}>Outils de test</Text>
        <Text style={styles.fps}>{fpsText}</Text>
        <Pressable style={({ pressed }) => [styles.close, pressed && styles.pressed]} hitSlop={8} onPress={onClose}>
          <Text style={styles.closeText}>✕</Text>
        </Pressable>
      </View>
      <Text style={styles.note} numberOfLines={2}>{note || ' '}</Text>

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
      <Row label="Royaume">
        <Btn text="+100 de chaque" onPress={() => setNote(addResources())} />
        <Btn text="+1 h" onPress={() => setNote(skipHour())} />
        <Btn text={confirmReset ? 'Sûr ?' : 'Recommencer'} danger onPress={reset} />
      </Row>
      <Row label="Palier">
        <Btn text="Palier +1" onPress={() => setNote(nextTier())} />
      </Row>
    </View>
  );
}

function Row({ label, children }: { label: string; children: ReactNode }) {
  return (
    <View style={styles.section}>
      <Text style={styles.label}>{label}</Text>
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
