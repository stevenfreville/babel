// « Comment ça marche », ouvert depuis Réglages (lot 3, tutoriel C) : les trois gestes du jeu en trois lignes,
// pour qui veut relire. Rien d'autre : le reste s'apprend en jouant, avec les bulles des premières fois.

import { StyleSheet, View } from 'react-native';
import { IconName, ListRow, Sheet, SheetHead } from './kit';

const LINES: { icon: IconName; title: string; text: string }[] = [
  { icon: 'temps', title: 'Le temps donne', text: 'Ta cité produit, même appli fermée.' },
  { icon: 'batir', title: 'Le focus bâtit', text: 'Un chantier avance pendant que tes applis sont bloquées.' },
  { icon: 'menace', title: 'Le scroll détruit', text: 'Au-delà de ta limite, une calamité approche.' },
];

export function HowSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Comment ça marche" onClose={onClose} />
        {LINES.map((l) => <ListRow key={l.title} icon={l.icon} title={l.title} sub={l.text} />)}
      </Sheet>
    </View>
  );
}
