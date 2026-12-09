// Reprendre : le chantier en tête de file, ce qu'il lui reste (« encore 19 min »), la durée du focus
// et ce qu'elle finira. Un chantier se fait en plusieurs focus : arrêter ne perd rien, on reprend ici.
// On y arrive par le bouton crème de Bâtir ; « Retour » y ramène.

import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { FOCUS_DURATIONS, Kingdom, previewFocus } from '@/rules';
import { t } from '@/i18n';
import { ActionRow, Amount, Choices, Progress, SectionLabel, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { focusNum, headSite, minutes, theName } from './words';

export function ResumeSheet({ kingdom, onStart, onClose, onHeight }: {
  kingdom: Kingdom;
  onStart: (focusMinutes: number) => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {

  const head = headSite(kingdom);
  const [chosen, setChosen] = useState<number>(
    () => FOCUS_DURATIONS.find((d) => d >= (head?.left ?? 0) - 1e-6) ?? FOCUS_DURATIONS.at(-1)!,
  );
  if (!head) return null;

  const others = kingdom.queue.length - 1;
  const all = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const done = previewFocus(kingdom, chosen).report.done.length;
  const the = theName(head.type, head.floor);
  let hint: string;
  if (done > 1) hint = t('will.many', done);
  else if (done === 1) hint = t('will.finish', the, head.type, 'finished');
  else hint = t('will.part');

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          icon={head.icon}
          ring="primary"
          title={the}
          sub={(
            <View accessible accessibilityLabel={t('focus.leftSaid', minutes(head.left))}>
              <Amount icon="temps" text={focusNum(head.left)} />
            </View>
          )}
        />
        <View style={s.progress}>
          <Progress value={1 - head.left / head.total} />
          {others > 0 && (
            <View style={[s.then, s.centered]} accessible accessibilityLabel={t('resume.thenSaid', others, minutes(all - head.left))}>
              <T v="caption" tone="dim">{t('resume.then', others)}</T>
              <Amount icon="temps" text={focusNum(all - head.left)} />
            </View>
          )}
        </View>
        <SectionLabel>{t('focus.length')}</SectionLabel>
        <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
        <T v="caption" tone="dim" center style={s.hint}>{hint}</T>
        <ActionRow
          secondary={{ label: t('action.back'), onPress: onClose }}
          primary={{ label: t('action.startFocus'), sub: t('action.blocksApps'), onPress: () => onStart(chosen) }}
        />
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
