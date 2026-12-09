// « Comment ça marche », ouvert depuis Réglages (lot 3, tutoriel C) : les trois gestes du jeu en trois lignes,
// pour qui veut relire. Rien d'autre : le reste s'apprend en jouant, avec les bulles des premières fois.

import { StyleSheet, View } from 'react-native';
import { t } from '@/i18n';
import { IconName, ListRow, Sheet, SheetHead } from './kit';

const LINES = [
  { icon: 'temps', title: 'how.time', text: 'how.timeText' },
  { icon: 'batir', title: 'how.focus', text: 'how.focusText' },
  { icon: 'menace', title: 'how.scroll', text: 'how.scrollText' },
] as const satisfies readonly { icon: IconName; title: string; text: string }[];

export function HowSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label={t('how.title')} onClose={onClose} />
        {LINES.map((l) => <ListRow key={l.title} icon={l.icon} title={t(l.title)} sub={t(l.text)} />)}
      </Sheet>
    </View>
  );
}
