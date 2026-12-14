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
import { t } from '@/i18n';
import { ActionRow, Choices, CostLine, GainLine, SecondaryButton, SectionLabel, Sheet, SheetHead, T, Tip, TopBar } from './kit';
import { space } from './theme';
import { buildGain, buildingIcon, buildingName, minutes, storeHint, theName } from './words';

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
  const top = error === 'locked' ? t('upgrade.lockedTop', tier, TIERS[tier]!.pop) : t('upgrade.top', from);

  let hint: string;
  let hintLoss = false;
  if (error === 'cost') {
    hint = (up && storeHint(kingdom, up.cost)) ?? t('upgrade.noMaterials');
    hintLoss = true;
  } else if (error === 'queueFull') {
    hint = t('queue.full');
    hintLoss = true;
  } else if (error === 'locked') {
    hint = t('upgrade.needResidents');
  } else if (error) {
    hint = t('upgrade.cannot');
    hintLoss = true;
  } else {
    const the = theName(to);
    // Une ligne, sans chiffre : la durée est juste au-dessus (Steven, 8 décembre).
    const finished = finishes?.get(chosen) ?? chosen >= total - 1e-6;
    hint = finished ? t('will.finish', the, to, 'ready') : t('will.another', to);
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
        {/* Ce qu'il devient, dans l'anneau en pointillés des améliorations de Bâtir. */}
        <SheetHead
          icon={buildingIcon(to)}
          ring="dashed"
          title={buildingName(to)}
          sub={(
            <>
              {up && <CostLine cost={up.cost} lack={lack} focusMin={up.focusMin} />}
              <GainLine gain={gain} />
            </>
          )}
        />

        {!error && (
          <>
            {firstUp && <Tip icon="batir" text={t('upgrade.tip')} />}
            <SectionLabel>{t('focus.length')}</SectionLabel>
            <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
          </>
        )}
        <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center>{hint}</T>
        {error ? (
          <SecondaryButton label={t('action.back')} onPress={onBack} />
        ) : (
          <ActionRow
            secondary={{ label: t('action.later'), onPress: () => onConfirm(null) }}
            primary={{ label: t('action.upgrade'), sub: t('action.blocksApps'), onPress: () => onConfirm(chosen) }}
          />
        )}
      </Sheet>
    </View>
  );
}
