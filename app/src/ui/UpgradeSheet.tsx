// Améliorer un bâtiment sur place : on l'a touché dans la cité (ou sa tuile dans Bâtir), la caméra est
// venue sur lui. Ce qu'il devient, ce que ça coûte (la différence), la durée du focus, puis
// « Améliorer » qui lance le focus, ou « Plus tard » (le chantier attend dans la file).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, BuildingType, FOCUS_DURATIONS, Kingdom, MATERIALS, QUEUE_MAX, TIERS, building, missing, previewFocus,
  startUpgrade, upgradeError, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import {
  Badge, BadgeRow, Choices, Icon, PrimaryButton, SecondaryButton, SectionLabel, Sheet, T, TopBar,
} from './kit';
import { iconSize, space } from './theme';
import { MAT_ICON, atTier, buildingIcon, costText, matName, minutes, ownName, theName } from './words';

/** « une maison de brique », « un palais de marbre » */
const aName = (t: BuildingType) => `${t === 'palace' ? 'un' : 'une'} ${BUILDINGS[t].name.toLowerCase()}`;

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

  const gain = BUILDINGS[to].pop - BUILDINGS[from].pop;
  const lack = up ? missing(kingdom, up.cost) : {};
  const tier = BUILDINGS[to].tier;
  const top = error === 'locked'
    ? `${atTier(tier)} (${TIERS[tier]!.pop} habitants), ${ownName(from)} pourra devenir ${aName(to)}.`
    : `${ownName(from).replace(/^t/, 'T')} peut devenir ${aName(to)}.`;

  const ready = to === 'palace' ? 'prêt' : 'prête';
  let hint: string;
  let hintLoss = false;
  if (error === 'cost') {
    hint = `Il manque ${costText(lack)}. Tes ateliers les produisent pendant que tu fais autre chose.`;
    hintLoss = true;
  } else if (error === 'queueFull') {
    hint = `${QUEUE_MAX} chantiers au plus. Lance un focus pour les finir, puis reviens.`;
    hintLoss = true;
  } else if (error === 'locked') {
    hint = 'Fais grandir ton royaume : chaque maison et chaque étage ajoutent des habitants.';
  } else if (error) {
    hint = 'Ce bâtiment ne peut pas être amélioré maintenant.';
    hintLoss = true;
  } else {
    const the = theName(to);
    const finished = finishes?.get(chosen) ?? chosen >= total - 1e-6;
    if (finished && total >= chosen - 0.5) hint = `${the} sera ${ready} à la fin du focus.`;
    else if (finished) hint = `${the} sera ${ready} en ${minutes(total)}, le reste fait avancer la file.`;
    else hint = `${the} sera ${ready} après ${minutes(total)} de focus en tout : ce focus en fait une partie.`;
    if (ahead > 0) hint += ' Les chantiers déjà en file passent avant.';
    hint += ' Pendant les travaux, personne n’y loge.';
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <TopBar
        text={top}
        onBack={onBack}
        top={insets.top + space.sm}
        onLayout={(e) => setBarBottom(e.nativeEvent.layout.y + e.nativeEvent.layout.height)}
      />
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <View style={s.what}>
          <Icon name={buildingIcon(from)} size={iconSize.hero} style={s.from} />
          <Icon name="fleche" size={iconSize.bar} />
          <Icon name={buildingIcon(to)} size={iconSize.hero} />
          <View style={s.names}>
            <T v="title" numberOfLines={1}>{BUILDINGS[to].name}</T>
            <T v="caption" tone="dim" numberOfLines={1}>à la place de {aName(from)}</T>
          </View>
        </View>

        {up && (
          <BadgeRow>
            {MATERIALS.filter((m) => (up.cost[m] ?? 0) > 0).map((m) => (
              <Badge
                key={m}
                icon={MAT_ICON[m]}
                text={String(up.cost[m])}
                tone={lack[m] != null ? 'loss' : 'neutral'}
                accessibilityLabel={`${up.cost[m]} ${matName(m, up.cost[m]!)}`}
              />
            ))}
            <Badge icon="temps" text={minutes(up.focusMin)} accessibilityLabel={`${minutes(up.focusMin)} de focus`} />
            <Badge icon="population" text={`+${gain}`} tone="gain" accessibilityLabel={`plus ${gain} habitants`} />
          </BadgeRow>
        )}

        {!error && (
          <>
            <SectionLabel>Durée du focus</SectionLabel>
            <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
          </>
        )}
        <T v="body" tone={hintLoss ? 'loss' : 'dim'}>{hint}</T>
        {!error && <PrimaryButton label={`Améliorer · ${minutes(chosen)}`} onPress={() => onConfirm(chosen)} />}
        <SecondaryButton label={error ? 'Retour' : 'Plus tard'} onPress={() => (error ? onBack() : onConfirm(null))} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  what: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  from: { opacity: 0.6 },
  names: { flex: 1, marginLeft: space.xs },
});
