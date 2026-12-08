// Le panneau du présage (docs/calamites.md, « Les écrans ») : un panneau du bas, la cité visible au-dessus avec
// la masse sombre qui avance. Il s'ouvre quand on touche la petite pilule de la calamité, et tout seul à
// l'ouverture de l'appli pendant le présage. « Bloquer 1 h » lance un focus d'une heure : les applis se
// bloquent et la calamité s'éloigne. Jamais son nom : on ne sait laquelle c'est qu'une fois qu'elle a frappé.
// Le tout premier présage : une bulle dit que le scroll la rapproche et que le focus l'éloigne (useFirstTime).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import type { MenacePhase } from '@/rules';
import { useFirstTime } from '@/kingdom/settings';
import { ActionRow, Sheet, SheetHead, Tip } from './kit';
import { minutes } from './words';

/** Ce que disent la petite pilule et le panneau, selon la phase : avant la première frappe, puis après. */
export function omenTitle(phase: MenacePhase): string {
  return phase === 'frappe' ? 'La calamité rôde' : 'Une calamité approche';
}

export function OmenSheet({ phase, strikeIn, onBlock, onClose, onHeight }: {
  phase: MenacePhase;
  /** minutes d'applis avant la prochaine frappe */
  strikeIn: number;
  onBlock: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const firstOmen = useFirstTime('presage');
  const again = phase === 'frappe' ? ' encore' : '';
  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead
          icon="calamite"
          iconTone="loss"
          title={omenTitle(phase)}
          sub={`Encore ${minutes(strikeIn)} d'applis et elle frappe${again}.`}
        />
        {firstOmen && <Tip icon="menace" text="Le scroll détruit : chaque minute d’applis la rapproche, un focus l’éloigne." />}
        <ActionRow
          secondary={{ label: 'Plus tard', onPress: onClose }}
          primary={{ label: 'Bloquer 1 h', sub: "Elle s'éloigne", onPress: onBlock }}
        />
      </Sheet>
    </View>
  );
}
