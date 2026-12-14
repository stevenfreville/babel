// La fiche d'un bâtiment : on l'a touché dans la cité, la caméra est venue sur lui. La vue par défaut
// n'affiche rien au-dessus des bâtiments (docs/ui-guidelines.md, la première règle) : c'est ici qu'on lit
// son état, sa solidité et ce qu'il rapporte, et qu'on agit.
// Intact : « Améliorer » ouvre la fiche d'amélioration (s'il a un cran au-dessus ; un atelier a toujours un niveau
// de plus à prendre, et sa fiche dit celui qu'il a).
// En chantier : « Bloquer mes applis » le fait passer en tête de file, pour ce qu'il lui reste (siteFirst).
// Abîmé ou en ruines : « Réparer » ou « Relever » répare toute la cité d'un coup, lui d'abord (repairAll).
// Pas de durée à choisir : le blocage dure le temps du chantier, écrit sous le bouton (Steven, 14 décembre).
// En tête, dans les coins (Steven, 14 décembre) : la flèche pour sortir à gauche, l'anneau « Déplacer » à droite
// (gratuit, MoveSheet). En bas, seulement le bouton doré, quand il y a quelque chose à lancer.

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, Kingdom, building, hpLeft, isDamaged, levelOf, rebuildMinutes, repairMinutes, repairsWork, sessionMinutes,
  upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { t } from '@/i18n';
import { Amount, PrimaryButton, Progress, Sheet, SheetHead, T } from './kit';
import { space } from './theme';
import { buildingIcon, buildingName, focusNum, minutes, ownGain, stateText, theName } from './words';

export function BuildingSheet({ kingdom, id, onBack, onUpgrade, onStart, onMove, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  /** intact et améliorable : la fiche d'amélioration */
  onUpgrade: () => void;
  /** en chantier : il passe en tête de file et le blocage part ; abîmé ou en ruines : toute la cité se répare, lui d'abord */
  onStart: () => void;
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

  if (!b) return null;
  const def = BUILDINGS[b.type];
  const hurt = isDamaged(b) || b.state === 'ruin';
  const gain = ownGain(b);
  const up = b.state === 'built' && !isDamaged(b) ? upgradeSpec(b.type) : null;
  const the = theName(b.type);

  // Le temps du blocage : ce qu'il reste à ce chantier, ou à toutes les réparations de la cité (elles se font d'un coup).
  const fixes = repairsWork(kingdom);
  const rebuilds = b.state === 'ruin' || (q?.kind === 'building' && q.rebuild);
  const fixing = rebuilds || isDamaged(b);
  const length = sessionMinutes(fixing ? fixes.left : work?.left ?? 0);

  let primary: string;
  let hint: string;
  if (fixing) {
    primary = t(rebuilds ? 'action.rebuild' : 'action.repair');
    hint = fixes.count > 1 ? t('will.repairs') : t('will.finish', the, b.type, rebuilds ? 'rebuilt' : 'repaired');
  } else {
    primary = t('action.startFocus');
    hint = t('will.finish', the, b.type, 'finished');
  }

  const hp = hpLeft(b);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      <Sheet onLayout={(e) => setSheetTop(e.nativeEvent.layout.y)}>
        <SheetHead
          onBack={onBack}
          action={{ icon: 'deplacer', label: t('action.move'), onPress: onMove }}
          icon={buildingIcon(b.type)}
          ring={hurt ? 'loss' : 'plain'}
          title={buildingName(b.type)}
          sub={(
            <>
              <T v="caption" tone={hurt ? 'loss' : 'dim'}>
                {def.makes ? `${t('name.level', levelOf(b))} · ${stateText(b)}` : stateText(b)}
              </T>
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
            <T v="caption" tone="dim" center>{hint}</T>
            <PrimaryButton
              label={primary}
              // « Bloquer mes applis » dit déjà le blocage : dessous, sa durée seule.
              sub={fixing ? t('action.blocksFor', minutes(length)) : minutes(length)}
              onPress={onStart}
            />
          </>
        )}
        {!work && up && (
          <PrimaryButton
            label={t('action.upgrade')}
            sub={up.level ? t('name.level', levelOf(b) + 1) : buildingName(up.to)}
            onPress={onUpgrade}
          />
        )}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  work: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  grow: { flex: 1 },
});
