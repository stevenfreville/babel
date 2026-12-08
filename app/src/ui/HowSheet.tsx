// « Comment ça marche », ouvert depuis Réglages (lot 3, tutoriel C) : les trois gestes du jeu en trois lignes,
// pour qui veut relire. Rien d'autre : le reste s'apprend en jouant, avec les bulles des premières fois.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { IconButton, IconName, ListRow, Sheet, SheetHead } from './kit';

const LINES: { icon: IconName; title: string; text: string }[] = [
  { icon: 'temps', title: 'Le temps donne', text: 'Ta cité produit, même appli fermée.' },
  { icon: 'batir', title: 'Le focus bâtit', text: 'Un chantier avance pendant que tes applis sont bloquées.' },
  { icon: 'menace', title: 'Le scroll détruit', text: 'Au-delà de ta limite, une calamité approche.' },
];

export function HowSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead icon="tour" title="Comment ça marche" right={<IconButton glyph="close" label="Fermer" onPress={onClose} />} />
        {LINES.map((l) => <ListRow key={l.title} icon={l.icon} title={l.title} sub={l.text} />)}
      </Sheet>
    </View>
  );
}
