// La fiche d'un bâtiment : on l'a touché dans la cité, la caméra est venue sur lui. La vue par défaut
// n'affiche rien au-dessus des bâtiments (docs/ui-guidelines.md, la première règle) : c'est ici qu'on lit
// son état, sa solidité et ce qu'il rapporte, et qu'on agit.
// Intact : « Améliorer » ouvre la fiche d'amélioration (s'il a un cran au-dessus).
// Abîmé, en ruines ou en chantier : la durée du focus, puis « Réparer », « Relever » ou « Lancer le focus »,
// qui le fait passer en tête de file (putFirst) avant de lancer le focus.
// Toujours : « Déplacer », gratuit, sur toute la largeur au-dessus des boutons du bas (MoveSheet).

import { useEffect, useMemo, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, FOCUS_DURATIONS, Kingdom, building, hpLeft, isDamaged, previewFocus, putFirst, rebuildMinutes,
  repairMinutes, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { t } from '@/i18n';
import { ActionRow, Amount, Choices, Progress, SecondaryButton, SectionLabel, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { buildingIcon, buildingName, focusNum, minutes, ownGain, stateText, theName } from './words';

export function BuildingSheet({ kingdom, id, onBack, onUpgrade, onStart, onMove, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  /** intact et améliorable : la fiche d'amélioration */
  onUpgrade: () => void;
  /** abîmé, en ruines ou en chantier : le faire passer en tête de file, puis lancer un focus de tant de minutes */
  onStart: (focusMinutes: number) => void;
  /** le changer de place, gratuitement */
  onMove: () => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  useEffect(() => {
    if (rootH > 0 && sheetTop > 0) onBand({ top: insets.top + space.lg, bottom: rootH - sheetTop });
  }, [rootH, sheetTop, insets.top, onBand]);

  const b = building(kingdom, id);
  const q = kingdom.queue.find((x) => x.kind === 'building' && x.id === id);
  // Ce qu'il reste à faire de focus sur lui : son chantier en file, sinon sa réparation ou sa reconstruction.
  const work = !b ? null
    : q ? { left: q.minutesLeft, total: q.minutesTotal }
      : b.state === 'ruin' ? { left: rebuildMinutes(b.type), total: rebuildMinutes(b.type) }
        : isDamaged(b) ? { left: repairMinutes(b.type, b.damage ?? 0), total: repairMinutes(b.type, b.damage ?? 0) }
          : null;
  const [chosen, setChosen] = useState<number>(
    () => FOCUS_DURATIONS.find((d) => d >= (work?.left ?? 0) - 1e-6) ?? FOCUS_DURATIONS.at(-1)!,
  );

  // Ce que donnerait chaque durée, en le faisant passer en tête de file sur une copie du royaume.
  const hasWork = work !== null;
  const finishes = useMemo(() => {
    if (!hasWork) return null;
    const copy = structuredClone(kingdom);
    if (!putFirst(copy, id).ok) return null;
    const out = new Map<number, boolean>();
    for (const d of FOCUS_DURATIONS) {
      out.set(d, previewFocus(copy, d).report.done.some((x) => x.kind === 'building' && x.id === id));
    }
    return out;
  }, [kingdom, id, hasWork]);

  if (!b) return null;
  const def = BUILDINGS[b.type];
  const hurt = isDamaged(b) || b.state === 'ruin';
  const gain = ownGain(b);
  const up = b.state === 'built' && !isDamaged(b) ? upgradeSpec(b.type) : null;
  const the = theName(b.type);

  let primary: string;
  let hint: string;
  let hintLoss = false;
  if (b.state === 'ruin' || (q?.kind === 'building' && q.rebuild)) {
    primary = t('action.rebuild');
    hint = finishes?.get(chosen) ? t('will.finish', the, b.type, 'rebuilt') : t('will.part');
  } else if (isDamaged(b)) {
    primary = t('action.repair');
    hint = finishes?.get(chosen) ? t('will.finish', the, b.type, 'repaired') : t('will.part');
  } else {
    primary = t('action.startFocus');
    hint = finishes?.get(chosen) ? t('will.finish', the, b.type, 'finished') : t('will.part');
  }
  if (work && !finishes) {
    hint = t('queue.full');
    hintLoss = true;
  }

  const hp = hpLeft(b);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead
          icon={buildingIcon(b.type)}
          ring={hurt ? 'loss' : 'plain'}
          title={buildingName(b.type)}
          sub={(
            <>
              <T v="caption" tone={hurt ? 'loss' : 'dim'}>{stateText(b)}</T>
              {b.state !== 'site' && !def.spared && (
                <View accessible accessibilityLabel={t('building.durability', hp, def.hp)}>
                  <Amount icon="solidite" text={`${hp}/${def.hp}`} tone={hurt ? 'loss' : 'dim'} />
                </View>
              )}
              <View accessible accessibilityLabel={gain.said}>
                <Amount icon={gain.icon} text={gain.text} tone={gain.full ? 'gain' : 'loss'} />
              </View>
            </>
          )}
        />

        {work && (
          <>
            <View style={s.work} accessible accessibilityLabel={t('focus.leftSaid', minutes(work.left))}>
              <Progress value={1 - work.left / work.total} style={s.grow} />
              <Amount icon="temps" text={focusNum(work.left)} />
            </View>
            {finishes && (
              <>
                <SectionLabel>{t('focus.length')}</SectionLabel>
                <Choices options={FOCUS_DURATIONS.map((d) => ({ value: d, label: minutes(d) }))} value={chosen} onChange={setChosen} />
              </>
            )}
            <T v="caption" tone={hintLoss ? 'loss' : 'dim'} center>{hint}</T>
            <SecondaryButton label={t('action.move')} onPress={onMove} />
            {finishes ? (
              <ActionRow
                secondary={{ label: t('action.back'), onPress: onBack }}
                // « Bloquer mes applis » dit déjà le blocage : dessous, ce qu'il rapporte.
                primary={{
                  label: primary,
                  sub: t(primary === t('action.startFocus') ? 'action.siteMoves' : 'action.blocksApps'),
                  onPress: () => onStart(chosen),
                }}
              />
            ) : (
              <SecondaryButton label={t('action.back')} onPress={onBack} />
            )}
          </>
        )}
        {!work && <SecondaryButton label={t('action.move')} onPress={onMove} />}
        {!work && (up ? (
          <ActionRow
            secondary={{ label: t('action.back'), onPress: onBack }}
            primary={{ label: t('action.upgrade'), sub: buildingName(up.to), onPress: onUpgrade }}
          />
        ) : (
          <SecondaryButton label={t('action.back')} onPress={onBack} />
        ))}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  work: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  grow: { flex: 1 },
});
