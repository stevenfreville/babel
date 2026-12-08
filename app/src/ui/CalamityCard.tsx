// La carte après la scène rejouée d'une calamité (lot 2, docs/calamites.md « Le retour après une frappe »),
// au même format que celle des paliers : son icône et son nom, quand elle a frappé, puis en icône + chiffre
// ce qu'elle a fait (bâtiments en ruines, abîmés, habitants perdus, étages, minutes d'applis au-delà de la
// limite). Tant qu'elle rôde, le bouton crème est « Bloquer 1 h » : un focus, qui arrête l'escalade et relève
// les ruines d'un seul geste. Le lendemain, « Reconstruire » : les bâtiments touchés en tête de file, puis le
// focus. Toujours « Voir ma cité ».

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { calamityOfDay } from '@/rules';
import { Struck, struckTally } from '@/kingdom/struck';
import { Badge, BadgeRow, PrimaryButton, SecondaryButton, Sheet, SheetHead, T } from './kit';
import { CALAMITY_ICON, CALAMITY_NAME, minutes, plural, struckWhen } from './words';

export function CalamityCard({ struck, prowling, over, hurt, onBlock, onRebuild, onClose, onHeight }: {
  struck: Struck;
  /** elle rôde encore (le soir même, au-delà de la limite) : « Bloquer 1 h » plutôt que « Reconstruire » */
  prowling: boolean;
  /** minutes d'applis au-delà de la limite */
  over: number;
  /** des bâtiments touchés attendent encore d'être relevés ou réparés */
  hurt: boolean;
  onBlock: () => void;
  onRebuild: () => void;
  onClose: () => void;
  /** la hauteur du panneau, pour cadrer la cité au-dessus */
  onHeight?: (h: number) => void;
}) {
  const [rootH, setRootH] = useState(0);
  const [sheetY, setSheetY] = useState(0);
  useEffect(() => {
    if (onHeight && rootH > 0 && sheetY > 0) onHeight(rootH - sheetY);
  }, [rootH, sheetY, onHeight]);

  const last = struck.cals[struck.cals.length - 1]!;
  const kind = calamityOfDay(last.at);
  const { ruined, damaged, floors } = struckTally(struck.cals);
  const r = ruined.length;
  const d = damaged.length;
  const p = Math.round(struck.popLost);
  const hits = struck.cals.length;
  const when = struckWhen(last.at);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetY(e.nativeEvent.layout.y)}>
        <SheetHead
          icon={CALAMITY_ICON[kind]}
          iconTone="loss"
          title={CALAMITY_NAME[kind]}
          sub={hits > 1 ? `${when}, ${hits} frappes` : when}
        />

        {r + d + p + floors + over > 0 && (
          <BadgeRow>
            {r > 0 && <Badge icon="ruine" tone="loss" text={String(r)} accessibilityLabel={`${r} bâtiment${plural(r, '', 's')} en ruines`} />}
            {d > 0 && <Badge icon="solidite" tone="loss" text={String(d)} accessibilityLabel={`${d} bâtiment${plural(d, '', 's')} abîmé${plural(d, '', 's')}`} />}
            {p > 0 && <Badge icon="population" tone="loss" text={`−${p}`} accessibilityLabel={`${p} habitant${plural(p, '', 's')} perdu${plural(p, '', 's')}`} />}
            {floors > 0 && <Badge icon="etage" tone="loss" text={`−${floors}`} accessibilityLabel={`La tour perd ${floors} étage${plural(floors, '', 's')}`} />}
            {over > 0 && <Badge icon="applis" text={`+${minutes(over)}`} accessibilityLabel={`${minutes(over)} d’applis au-delà de ta limite`} />}
          </BadgeRow>
        )}
        {r + d + floors === 0 && <T v="caption" tone="dim">Ta cité a tenu bon.</T>}

        {prowling ? (
          <PrimaryButton label="Bloquer 1 h" sub={hurt ? 'Elle s’éloigne, tes ruines se relèvent' : 'Elle s’éloigne'} onPress={onBlock} />
        ) : hurt ? (
          <PrimaryButton label="Reconstruire" onPress={onRebuild} />
        ) : null}
        <SecondaryButton label="Voir ma cité" onPress={onClose} />
      </Sheet>
    </View>
  );
}
