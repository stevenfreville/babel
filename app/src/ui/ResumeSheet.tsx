// Reprendre : le chantier en tête de file et ce qu'il lui reste (« encore 19 min »). Le blocage dure ce temps-là,
// écrit sous le bouton : plus de durée à choisir (Steven, 14 décembre). Arrêter ne perd rien, on reprend ici.
// Quand il n'y a que des réparations à lancer, elles se font toutes d'un coup : « Réparer la cité » (repairAll).
// On y arrive par le bouton doré de Bâtir ; la flèche du coin y ramène.

import { StyleSheet, View } from 'react-native';
import { Kingdom, repairsDue, repairsWork, sessionMinutes } from '@/rules';
import { t } from '@/i18n';
import { Amount, PrimaryButton, Progress, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { focusNum, headSite, minutes, theName } from './words';

export function ResumeSheet({ kingdom, onStart, onClose, onHeight }: {
  kingdom: Kingdom;
  onStart: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const head = headSite(kingdom);
  const fixes = repairsWork(kingdom);
  const fixing = repairsDue(kingdom);
  if (!head && !fixing) return null;

  const left = fixing ? fixes.left : head!.left;
  const total = fixing ? fixes.total : head!.total;
  // Ce qui attend derrière : après les réparations, les chantiers payés ; sinon, tout ce qui suit celui de tête.
  const after = fixing
    ? kingdom.queue.filter((q) => !(q.kind === 'building' && (q.rebuild || q.repair)))
    : kingdom.queue.slice(1);
  const others = after.length;
  const then = after.reduce((t, q) => t + q.minutesLeft, 0);
  const the = fixing ? t('resume.repairs') : theName(head!.type, head!.floor);
  const hint = fixing ? t('will.repairs') : t('will.finish', the, head!.type, 'finished');

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          onBack={onClose}
          icon={fixing ? 'solidite' : head!.icon}
          ring="primary"
          title={the}
          sub={(
            <View accessible accessibilityLabel={t('focus.leftSaid', minutes(left))}>
              <Amount icon="temps" text={focusNum(left)} />
            </View>
          )}
        />
        <View style={s.progress}>
          <Progress value={1 - left / total} />
          {others > 0 && (
            <View style={[s.then, s.centered]} accessible accessibilityLabel={t('resume.thenSaid', others, minutes(then))}>
              <T v="caption" tone="dim">{t('resume.then', others)}</T>
              <Amount icon="temps" text={focusNum(then)} />
            </View>
          )}
        </View>
        <T v="caption" tone="dim" center style={s.hint}>{hint}</T>
        <PrimaryButton label={t('action.startFocus')} sub={minutes(sessionMinutes(left))} onPress={onStart} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  progress: { gap: space.sm },
  then: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  centered: { justifyContent: 'center' },
  hint: { minHeight: 20 },
});
