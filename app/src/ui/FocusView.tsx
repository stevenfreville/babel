// Pendant le focus (maquette « A · Focus ») : la cité en gros plan sur le chantier (citySite), la pilule du
// haut dit jusqu'à quand, une ligne courte dit quel chantier, le cadenas dit quelles applis sont bloquées,
// et en bas le temps qui reste, en grand et léger, au milieu de l'anneau de Bâtir qui s'est ouvert (Dial) : son trait
// doré avance avec le focus, et il se referme sur Bâtir à la fin. Dessous, « Arrêter le chantier ».
// Quand on ouvre une appli bloquée, Calamity revient ici et un panneau la nomme, avec « Retour » (le
// chantier continue) et « Arrêter le chantier ».
// Arrêter annule le chantier en cours et rend ses matériaux (Steven, 17 décembre) ; une réparation repart de zéro. Dès
// qu'il y a une minute à perdre, un panneau dit combien, et le bouton doré est « Continuer ».
// « Bloquer 1 h » du présage ou d'une calamité n'a pas toujours de chantier : l'écran dit que la calamité s'éloigne, et
// l'arrêter la fait revenir.

import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import type { Band } from '@/city/godot';
import type { Kingdom } from '@/rules';
import { FocusSession, focusEnd } from '@/kingdom/focus';
import type { TrackedApp } from '@/kingdom/settings';
import { Blocked, Permissions, openOverlay, openUsageAccess } from '@/guard';
import { hour, t } from '@/i18n';
import { ActionRow, Badge, Dial, Fade, Icon, Layer, ListRow, Pill, Scrim, SecondaryButton, Sheet, SheetHead, Stay, T } from './kit';
import { iconSize, size, space } from './theme';
import { useBand } from './useBand';
import { headSite, minutes, theName, siteWhat } from './words';

function clock(ms: number): string {
  const s = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h > 0 ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

/** « Instagram bloquée », « Instagram et TikTok bloquées », « 4 applis bloquées ». */
function lockedText(apps: TrackedApp[]): string {
  // Sur iPhone, les applis suivies sont des jetons d'Apple, sans nom : on les compte.
  const named = apps.every((a) => a.name);
  if (named && apps.length === 1) return t('focus.lockedOne', apps[0]!.name);
  if (named && apps.length === 2) return t('focus.lockedTwo', apps[0]!.name, apps[1]!.name);
  return t('focus.lockedMany', apps.length);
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
  if (!apps.length) return <View style={s.center}><Badge icon="cadenas" text={t('focus.noneLocked')} /></View>;
  if (perms && !perms.usage) {
    return (
      <ListRow icon="cadenas" title={t('focus.nothingLocked')} sub={t('focus.allowUsage')} subTone="loss"
        onPress={openUsageAccess} />
    );
  }
  if (perms && !perms.overlay) {
    return (
      <ListRow icon="cadenas" title={t('focus.nothingLocked')} sub={t('focus.allowOverlay')} subTone="loss"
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
  const band = useBand(onBand);
  const end = focusEnd(session);
  const full = session.minutes * 60_000;
  // `now` date du dernier battement d'horloge, donc parfois d'avant le lancement : jamais plus que la durée choisie.
  const left = Math.min(end - now, full);
  const done = 1 - left / full;
  const blocked = guard?.blocked ?? null;
  const [asking, setAsking] = useState(false);
  // Ce que l'arrêt ferait perdre : les minutes du chantier en cours, pas celles de ce que la session a déjà fini.
  const head = headSite(kingdom);
  const lost = head ? Math.floor(head.total - head.left) : 0;
  const calm = session.calm === true;
  const askStop = () => (calm || lost >= 1 ? setAsking(true) : onStop());

  const site = siteWhat(kingdom);
  const what = calm ? [t('focus.calm'), site].filter(Boolean).join('\n') : site ?? t('focus.noSite');
  const stopLabel = calm || !site ? t('action.stopBlock') : t('action.stopBuilding');
  const backSub = t('focus.backSub', clock(left), !calm && site !== null);
  const cost = head && lost >= 1
    ? (head.fix ? t('focus.stopCost', theName(head.type, head.floor), minutes(lost)) : t('focus.stopRefund', minutes(lost)))
    : null;
  return (
    <Layer onLayout={band.onRoot}>
      {/* Un voile dense derrière le chrono : il se lit sur le sable comme sur la nuit. */}
      <Scrim top={0.24} bottom={0.55} strong />
      <View style={[s.top, { top: insets.top + space.sm }]} pointerEvents="box-none" onLayout={band.onTop}>
        {/* Les gestes passent à la cité à travers la pilule et la ligne ; seul ce qui manque se touche. */}
        <View style={s.topText} pointerEvents="none">
          <Pill style={s.bar}>
            <Icon name="temps" size={iconSize.bar} />
            <T v="body" numberOfLines={1} style={s.barText}>
              {t('focus.live')}<T v="body" tone="dim">{t('focus.until', hour(end))}</T>
            </T>
          </Pill>
          <T v="body" onCity center numberOfLines={3} style={s.what}>{what}</T>
        </View>
        {guard && !blocked && !asking && (
          <View pointerEvents="box-none"><LockLine guard={guard} /></View>
        )}
      </View>
      {/* L'appli bloquée : le tour du chrono se referme en tête du panneau, et se rouvre au retour. */}
      <Stay>
        {asking && (
          <Sheet key="stop" onLayout={band.onBottom}>
            <SheetHead icon={calm ? 'calamite' : head?.icon ?? 'cadenas'} ring={calm ? 'loss' : 'plain'}
              title={calm ? t('focus.stopBlockAsk') : t('focus.stopAsk')}
              sub={[calm ? t('focus.stopCalm') : null, cost].filter(Boolean).join(' ')} />
            <ActionRow
              secondary={{ label: t('focus.stopYes'), onPress: onStop }}
              primary={{ label: t('focus.stopNo'), sub: backSub, onPress: () => setAsking(false) }}
            />
          </Sheet>
        )}
        {blocked && !asking && (
          <Sheet onLayout={band.onBottom}>
            <SheetHead icon="cadenas" title={t('focus.wait', blocked.name)}
              sub={t('focus.reopens', hour(end), !calm && site !== null)} />
            <ActionRow
              secondary={{ label: stopLabel, onPress: askStop }}
              primary={{ label: t('action.back'), sub: backSub, onPress: guard!.onBack }}
            />
          </Sheet>
        )}
        {!blocked && !asking && (
          <View style={[s.bottom, { bottom: insets.bottom + space.xxl }]} pointerEvents="box-none" onLayout={band.onBottom}>
            <View pointerEvents="none">
              <Dial value={done}>
                <T v="clock" style={s.clock}>{clock(left)}</T>
                <T v="caption" tone="dim">{t('focus.leftOf', minutes(session.minutes))}</T>
              </Dial>
            </View>
            <Fade after={400} style={s.stop}>
              <SecondaryButton label={stopLabel} onPress={askStop} />
            </Fade>
          </View>
        )}
      </Stay>
    </Layer>
  );
}

const s = StyleSheet.create({
  top: { position: 'absolute', left: space.lg, right: space.lg, gap: space.md },
  topText: { gap: space.md },
  // Comme la consigne des écrans où l'on choisit dans la cité (TopBar) : 48 de haut, une icône, une ligne.
  bar: { alignSelf: 'center', minHeight: size.disc, paddingHorizontal: space.xl, gap: space.sm + 1 },
  barText: { flexShrink: 1 },
  what: { paddingHorizontal: space.md },
  // Le badge du kit se cale à gauche : on le centre sous la ligne du chantier.
  center: { alignSelf: 'center' },
  bottom: { position: 'absolute', left: space.xxl, right: space.xxl, alignItems: 'center', gap: space.xl },
  clock: { fontVariant: ['tabular-nums'], letterSpacing: 1 },
  stop: { alignSelf: 'stretch', marginHorizontal: space.xxl * 2 },
});
