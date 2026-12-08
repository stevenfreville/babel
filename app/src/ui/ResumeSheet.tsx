// Reprendre : le chantier en tête de file, ce qu'il lui reste (« encore 19 min »), la durée du focus
// et ce qu'elle finira. Un chantier se fait en plusieurs focus : arrêter ne perd rien, on reprend ici.
// On y arrive par le bouton crème de Bâtir ; « Retour » y ramène.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { FOCUS_DURATIONS, Kingdom, previewFocus } from '@/rules';
import { ActionRow, Amount, Badge, Choices, Progress, SectionLabel, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { focusNum, headSite, minutes, plural, theName } from './words';

export function ResumeSheet({ kingdom, onStart, onClose, onHeight }: {
  kingdom: Kingdom;
  onStart: (focusMinutes: number) => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const head = headSite(kingdom);
  const [chosen, setChosen] = useState<number>(
    () => FOCUS_DURATIONS.find((d) => d >= (head?.left ?? 0) - 1e-6) ?? FOCUS_DURATIONS.at(-1)!,
  );
  if (!head) return null;

  const others = kingdom.queue.length - 1;
  const all = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const done = previewFocus(kingdom, chosen).report.done.length;
  const the = theName(head.type, head.floor);
  const fem = head.type !== 'palace' && head.type !== 'floor';
  let hint: string;
  if (done > 1) hint = `${done} chantiers seront finis pendant ce focus.`;
  else if (done === 1) hint = `${the} sera ${fem ? 'finie' : 'fini'} pendant ce focus.`;
  else hint = 'Ce focus en fait une partie, rien ne se perd.';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead
          icon={head.icon}
          title={the}
          right={<Badge icon="temps" text={focusNum(head.left)} accessibilityLabel={`encore ${minutes(head.left)}`} />}
        />
        <View style={s.progress}>
          <Progress value={1 - head.left / head.total} />
          {others > 0 && (
            <View style={s.then} accessible accessibilityLabel={`Puis ${others} ${plural(others, 'autre chantier', 'autres chantiers')}, ${minutes(all - head.left)} de focus`}>
              <T v="caption" tone="dim">Puis {others} {plural(others, 'autre chantier', 'autres chantiers')}</T>
              <Amount icon="temps" text={focusNum(all - head.left)} />
            </View>
          )}
        </View>
        <SectionLabel>Durée du focus</SectionLabel>
        <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
        <T v="caption" tone="dim" style={s.hint}>{hint}</T>
        <ActionRow
          secondary={{ label: 'Retour', onPress: onClose }}
          primary={{ label: 'Lancer le focus', sub: 'Tes applis se bloquent', onPress: () => onStart(chosen) }}
        />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  progress: { gap: space.sm },
  then: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  hint: { minHeight: 20 },
});
