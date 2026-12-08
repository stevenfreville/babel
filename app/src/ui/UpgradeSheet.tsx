// Améliorer un bâtiment sur place : on l'a touché dans la cité (ou sa tuile dans Bâtir), la caméra est
// venue sur lui. Ce qu'il devient, ce que ça coûte (la différence), la durée du focus, puis
// « Améliorer » qui lance le focus, ou « Plus tard » (le chantier attend dans la file).
// La toute première amélioration : une bulle dit qu'on ne paie que la différence (useFirstTime).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, FOCUS_DURATIONS, Kingdom, TIERS, building, missing, previewFocus,
  startUpgrade, upgradeError, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { useFirstTime } from '@/kingdom/settings';
import { ActionRow, Choices, CostLine, GainLine, Icon, SecondaryButton, SectionLabel, Sheet, T, Tip, TopBar } from './kit';
import { iconSize, space } from './theme';
import { atTier, buildGain, buildingIcon, minutes, ownName, theName } from './words';

export function UpgradeSheet({ kingdom, id, onBack, onConfirm, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  onConfirm: (focusMinutes: number | null) => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [barBottom, setBarBottom] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && barBottom > 0 && sheetTop > 0) onBand({ top: barBottom, bottom: rootH - sheetTop });
  }, [rootH, barBottom, sheetTop, onBand]);

  const b = building(kingdom, id);
  const from = b?.type ?? 'house';
  const up = upgradeSpec(from);
  const to = up?.to ?? 'brickHouse';
  const error = upgradeError(kingdom, id);
  const firstUp = useFirstTime('amelioration', !error);
  const ahead = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  const total = ahead + (up?.focusMin ?? 0);
  const [chosen, setChosen] = useState<number>(() => FOCUS_DURATIONS.find((d) => d >= total) ?? FOCUS_DURATIONS.at(-1)!);

  // Ce que donnerait chaque durée, en lançant l'amélioration sur une copie du royaume.
  const finishes = (() => {
    if (error) return null;
    const copy = structuredClone(kingdom);
    if (!startUpgrade(copy, id).ok) return null;
    const out = new Map<number, boolean>();
    for (const d of FOCUS_DURATIONS) {
      out.set(d, previewFocus(copy, d).report.done.some((x) => x.kind === 'building' && x.id === id));
    }
    return out;
  })();

  const gain = buildGain(to, from);
  const lack = up ? missing(kingdom, up.cost) : {};
  const tier = BUILDINGS[to].tier;
  const top = error === 'locked' ? `${atTier(tier)}, à ${TIERS[tier]!.pop} habitants` : `Améliorer ${ownName(from)}`;

  const ready = to === 'palace' ? 'prêt' : 'prête';
  let hint: string;
  let hintLoss = false;
  if (error === 'cost') {
    hint = 'Il manque des matériaux : tes ateliers les produisent.';
    hintLoss = true;
  } else if (error === 'queueFull') {
    hint = 'File pleine : lance un focus pour la vider.';
    hintLoss = true;
  } else if (error === 'locked') {
    hint = 'Il faut plus d’habitants : bâtis des maisons et des étages.';
  } else if (error) {
    hint = 'Ce bâtiment ne peut pas être amélioré maintenant.';
    hintLoss = true;
  } else {
    const the = theName(to);
    // Une ligne, sans chiffre : la durée est juste au-dessus (Steven, 8 décembre).
    const finished = finishes?.get(chosen) ?? chosen >= total - 1e-6;
    hint = finished ? `${the} sera ${ready} pendant ce focus.` : `Il faudra un autre focus pour ${to === 'palace' ? 'le' : 'la'} finir.`;
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        icon={buildingIcon(from)}
        onBack={onBack}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <View style={s.what}>
          <Icon name={buildingIcon(from)} size={iconSize.hero} style={s.from} />
          <Icon name="fleche" size={iconSize.badge} />
          <Icon name={buildingIcon(to)} size={iconSize.hero} />
          <View style={s.names}>
            <T v="title" numberOfLines={1}>{BUILDINGS[to].name}</T>
            <View style={s.sub}>
              {up && <CostLine cost={up.cost} lack={lack} focusMin={up.focusMin} />}
              <GainLine gain={gain} />
            </View>
          </View>
        </View>

        {!error && (
          <>
            {firstUp && <Tip icon="batir" text="Il s’améliore sur place : tu ne paies que la différence." />}
            <SectionLabel>Durée du focus</SectionLabel>
            <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
          </>
        )}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'}>{hint}</T>
        {error ? (
          <SecondaryButton label="Retour" onPress={onBack} />
        ) : (
          <ActionRow
            secondary={{ label: 'Plus tard', onPress: () => onConfirm(null) }}
            primary={{ label: 'Améliorer', sub: 'Tes applis se bloquent', onPress: () => onConfirm(chosen) }}
          />
        )}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  what: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  from: { opacity: 0.6 },
  names: { flex: 1, marginLeft: space.xs, gap: 1 },
  sub: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.md, rowGap: 2 },
});
