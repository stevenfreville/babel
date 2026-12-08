// Pendant le focus (maquette « A · Focus ») : la cité en gros plan sur le chantier (citySite), la pilule du
// haut dit jusqu'à quand, une ligne courte dit quel chantier, le cadenas dit quelles applis sont bloquées,
// et en bas le temps qui reste, en grand et léger, avec « Arrêter » en pilule neutre.
// Quand on ouvre une appli bloquée, Calamity revient ici et un panneau la nomme, avec « Retour » (le
// chantier continue) et « Arrêter le chantier ».

import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import type { Band } from '@/city/godot';
import { Kingdom, building } from '@/rules';
import { FocusSession, focusEnd } from '@/kingdom/focus';
import type { TrackedApp } from '@/kingdom/settings';
import { Blocked, Permissions, openOverlay, openUsageAccess } from '@/guard';
import { ActionRow, Badge, Icon, ListRow, Pill, Progress, SecondaryButton, Sheet, SheetHead, T } from './kit';
import { iconSize, size, space, useColors } from './theme';
import { useBand } from './useBand';
import { minutes, ownName } from './words';

function clock(ms: number): string {
  const s = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h > 0 ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

/** « 22 h 40 » */
function hour(ms: number): string {
  const d = new Date(ms);
  return `${d.getHours()} h ${String(d.getMinutes()).padStart(2, '0')}`;
}

/** « Instagram bloquée », « Instagram et TikTok bloquées », « 4 applis bloquées ». */
function lockedText(apps: TrackedApp[]): string {
  if (apps.length === 1) return `${apps[0]!.name} bloquée`;
  if (apps.length === 2) return `${apps[0]!.name} et ${apps[1]!.name} bloquées`;
  return `${apps.length} applis bloquées`;
}

/** Le blocage du focus : les applis suivies et les autorisations ; null sans le module natif (iPhone). */
export interface FocusGuard {
  apps: TrackedApp[];
  perms: Permissions | null;
  /** l'appli qu'on vient d'ouvrir et qui attend, s'il y en a une */
  blocked: Blocked | null;
  /** « Retour » : le panneau se ferme, le chantier continue */
  onBack: () => void;
}

/** Sous la ligne du chantier : ce qui est bloqué, ou ce qui manque pour bloquer (à toucher pour le régler). */
function LockLine({ guard }: { guard: FocusGuard }) {
  const { apps, perms } = guard;
  if (!apps.length) return <View style={s.center}><Badge icon="cadenas" text="Aucune appli bloquée" /></View>;
  if (perms && !perms.usage) {
    return (
      <ListRow icon="cadenas" title="Rien n’est bloqué" sub="Autorise l’accès à l’usage" subTone="loss"
        onPress={openUsageAccess} />
    );
  }
  if (perms && !perms.overlay) {
    return (
      <ListRow icon="cadenas" title="Rien n’est bloqué" sub="Autorise la superposition" subTone="loss"
        onPress={openOverlay} />
    );
  }
  return <View style={s.center}><Badge icon="cadenas" text={lockedText(apps)} /></View>;
}

/**
 * `kingdom` : le royaume tel qu'il serait avec le focus déjà fait (previewFocus).
 * `onBand` : la cité visible entre la ligne du haut et le bloc du bas, pour y centrer la tour.
 */
export function FocusView({ session, kingdom, now, onStop, onBand, guard }: {
  session: FocusSession; kingdom: Kingdom; now: number; onStop: () => void; onBand?: (band: Band) => void;
  guard?: FocusGuard | null;
}) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const band = useBand(onBand);
  const end = focusEnd(session);
  const left = end - now;
  const done = 1 - left / (session.minutes * 60_000);
  const blocked = guard?.blocked ?? null;

  // « Étage 6 en chantier », « Ta maison en chantier », « Ta villa se relève », « Ta scierie en réparation ».
  const q = kingdom.queue[0];
  let what = 'Aucun chantier en file : ce focus ne bâtit rien';
  if (q?.kind === 'floor') {
    what = `Étage ${kingdom.floors + 1} en chantier`;
  } else if (q) {
    const name = ownName(building(kingdom, q.id)?.type ?? 'house');
    what = `${name.charAt(0).toUpperCase()}${name.slice(1)} ${q.repair ? 'en réparation' : q.rebuild ? 'se relève' : 'en chantier'}`;
  }
  // Un voile dense derrière le chrono : il se lit sur le sable comme sur la nuit.
  const veil = c.dark ? 'rgba(12, 14, 32, 0.9)' : 'rgba(255, 247, 234, 0.9)';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={band.onRoot}>
      <LinearGradient
        pointerEvents="none"
        colors={[c.scrimTop, 'rgba(0,0,0,0)', 'rgba(0,0,0,0)', veil]}
        locations={[0, 0.24, 0.55, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        {/* Les gestes passent à la cité à travers la pilule et la ligne ; seul ce qui manque se touche. */}
        <View style={s.topText} pointerEvents="none">
          <Pill style={s.bar}>
            <Icon name="temps" size={iconSize.bar} />
            <T v="value" numberOfLines={1} style={s.barText}>
              Focus en cours<T v="value" tone="dim">{` · jusqu’à ${hour(end)}`}</T>
            </T>
          </Pill>
          <T v="body" onCity center numberOfLines={2} style={s.what}>{what}</T>
        </View>
        {guard && !blocked && (
          <View pointerEvents="box-none"><LockLine guard={guard} /></View>
        )}
      </View>
      {blocked ? (
        <Sheet onLayout={band.onBottom}>
          <SheetHead icon="cadenas" title={`${blocked.name} attendra`}
            sub={`Elle rouvre à ${hour(end)}, à la fin du chantier.`} />
          <ActionRow
            secondary={{ label: 'Arrêter le chantier', onPress: onStop }}
            primary={{ label: 'Retour', sub: `encore ${clock(left)} de chantier`, onPress: guard!.onBack }}
          />
        </Sheet>
      ) : (
        <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="box-none" onLayout={band.onBottom}>
          <T v="display" onCity style={s.clock}>{clock(left)}</T>
          <T v="body" tone="dim" onCity>restantes sur {minutes(session.minutes)}</T>
          <Progress value={done} width={220} style={s.progress} />
          <SecondaryButton label="Arrêter le chantier" onPress={onStop} style={s.stop} />
        </View>
      )}
    </View>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.md },
  topText: { gap: space.md },
  bar: { height: size.bar, paddingHorizontal: space.lg + 2, gap: space.sm, justifyContent: 'center' },
  barText: { flexShrink: 1 },
  what: { paddingHorizontal: space.md },
  // Le badge du kit se cale à gauche : on le centre sous la ligne du chantier.
  center: { alignSelf: 'center' },
  bottom: { position: 'absolute', left: space.xxl, right: space.xxl, alignItems: 'center', gap: 2 },
  clock: { fontVariant: ['tabular-nums'], letterSpacing: 1 },
  progress: { marginTop: space.md, marginBottom: space.lg },
  stop: { alignSelf: 'stretch', marginHorizontal: space.xxl * 2 },
});
