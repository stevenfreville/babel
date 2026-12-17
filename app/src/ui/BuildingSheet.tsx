// La fiche d'un bâtiment : on l'a touché dans la cité, la caméra est venue sur lui. La vue par défaut
// n'affiche rien au-dessus des bâtiments (docs/ui-guidelines.md, la première règle) : c'est ici qu'on lit
// son état, sa solidité et ce qu'il rapporte, et qu'on agit.
// Intact : un atelier ou un jardin a toujours un niveau de plus à prendre (« Améliorer »). Une maison évolue seule :
// sa fiche montre les quatre belles choses qui la font monter, celles qu'elle a à côté et celles qui lui manquent.
// « Détruire » fait de la place (Steven, 16 décembre) : rien n'est rendu, et le bouton demande une confirmation.
// Abîmé ou en ruines : « Réparer » ou « Relever » répare toute la cité d'un coup, lui d'abord (repairAll).
// Pas de durée à choisir : le blocage dure le temps du chantier, écrit sous le bouton (Steven, 14 décembre).
// En tête, dans les coins (Steven, 14 décembre) : la flèche pour sortir à gauche, l'anneau « Déplacer » à droite
// (gratuit, MoveSheet). En bas, le bouton doré quand il y a quelque chose à lancer, et « Détruire ».

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  BUILDINGS, CHARMS, HOME_POP, Kingdom, building, charmsAround, demolishError, hasLevels, homeLevel, hpLeft, isDamaged,
  levelOf, rebuildMinutes, repairMinutes, repairsWork, sessionMinutes, upgradeSpec,
} from '@/rules';
import type { Band } from '@/city/godot';
import { t } from '@/i18n';
import { ActionRow, Amount, Icon, PrimaryButton, Progress, SecondaryButton, Sheet, SheetHead, T } from './kit';
import { iconSize, space } from './theme';
import { buildingIcon, buildingName, focusNum, minutes, ownGain, stateText, theName } from './words';

export function BuildingSheet({ kingdom, id, onBack, onUpgrade, onStart, onMove, onDemolish, onBand }: {
  kingdom: Kingdom;
  id: number;
  onBack: () => void;
  /** intact et améliorable : la fiche d'amélioration */
  onUpgrade: () => void;
  /** abîmé ou en ruines : le blocage part, toute la cité se répare, lui d'abord */
  onStart: () => void;
  /** le changer de place, gratuitement */
  onMove: () => void;
  /** le démolir, une fois confirmé */
  onDemolish: () => void;
  /** la bande de cité que l'interface laisse visible, en dp depuis le haut et le bas de l'écran */
  onBand: (band: Band) => void;
}) {
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [sheetTop, setSheetTop] = useState(0);
  const [razing, setRazing] = useState(false);
  useEffect(() => {
    if (rootH > 0 && sheetTop > 0) onBand({ top: insets.top + space.lg, bottom: rootH - sheetTop });
  }, [rootH, sheetTop, insets.top, onBand]);

  const b = building(kingdom, id);
  const q = kingdom.queue.find((x) => x.kind === 'building' && x.id === id && (x.rebuild || x.repair === true));
  // Ce qu'il reste à faire de focus sur lui : sa réparation ou sa reconstruction, déjà entamée ou pas.
  const work = !b ? null
    : q ? { left: q.minutesLeft, total: q.minutesTotal }
      : b.state === 'ruin' ? { left: rebuildMinutes(b.type), total: rebuildMinutes(b.type) }
        : isDamaged(b) ? { left: repairMinutes(b.type, b.damage ?? 0), total: repairMinutes(b.type, b.damage ?? 0) }
          : null;

  if (!b) return null;
  const def = BUILDINGS[b.type];
  const hurt = isDamaged(b) || b.state === 'ruin';
  const gain = ownGain(kingdom, b);
  const up = b.state === 'built' && !isDamaged(b) ? upgradeSpec(b.type) : null;

  // Le temps du blocage : ce qu'il reste à toutes les réparations de la cité (elles se font d'un coup).
  const fixes = repairsWork(kingdom);
  const rebuilds = b.state === 'ruin' || (q?.kind === 'building' && q.rebuild);
  const hint = fixes.count > 1 ? t('will.repairs') : t('will.finish', theName(b.type), b.type, rebuilds ? 'rebuilt' : 'repaired');

  const hp = hpLeft(b);
  const level = b.type === 'house' ? homeLevel(kingdom, b) : hasLevels(b.type) ? levelOf(b) : null;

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
                {level != null && b.state !== 'site' ? `${t('name.level', level)} · ${stateText(b)}` : stateText(b)}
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

        {razing && (
          <>
            <T v="caption" tone="dim" center>{t('demolish.hint')}</T>
            <ActionRow
              secondary={{ label: t('action.keep'), onPress: () => setRazing(false) }}
              primary={{ label: t('action.demolish'), onPress: onDemolish }}
            />
          </>
        )}
        {!razing && work && (
          <>
            <View style={s.work} accessible accessibilityLabel={t('focus.leftSaid', minutes(work.left))}>
              <Progress value={1 - work.left / work.total} style={s.grow} />
              <Amount icon="temps" text={focusNum(work.left)} />
            </View>
            <T v="caption" tone="dim" center>{hint}</T>
            <PrimaryButton
              label={t(rebuilds ? 'action.rebuild' : 'action.repair')}
              sub={t('action.blocksFor', minutes(sessionMinutes(fixes.left)))}
              onPress={onStart}
            />
          </>
        )}
        {!razing && !work && b.type === 'house' && <HomeCharms kingdom={kingdom} id={id} />}
        {!razing && !work && up && (
          <PrimaryButton label={t('action.upgrade')} sub={t('name.level', levelOf(b) + 1)} onPress={onUpgrade} />
        )}
        {!razing && demolishError(kingdom, id) === null && (
          <SecondaryButton label={t('action.demolish')} onPress={() => setRazing(true)} />
        )}
      </Sheet>
    </View>
  );
}

/** Ce qui fait évoluer une maison : les quatre belles choses, vives si elles sont à côté d'elle, et son prochain niveau. */
function HomeCharms({ kingdom, id }: { kingdom: Kingdom; id: number }) {
  const b = building(kingdom, id)!;
  const has = charmsAround(kingdom, b);
  const level = homeLevel(kingdom, b);
  const missing = CHARMS.find((type) => !has.includes(type));
  // Une maison d'avant peut être déjà plus haut que ce qui l'entoure : une belle chose de plus ne lui ferait rien.
  const next = missing && has.length + 2 > level ? t('building.homeNext', missing, level + 1) : null;
  return (
    <>
      <View style={s.charms}>
        {CHARMS.map((type) => {
          const on = has.includes(type);
          return (
            <View
              key={type}
              style={[s.charm, !on && s.away]}
              accessible
              accessibilityLabel={t('building.charmSaid', buildingName(type), on)}
            >
              <Icon name={buildingIcon(type)} size={iconSize.card} />
              <T v="caption" tone={on ? 'text' : 'dim'} center numberOfLines={1}>{buildingName(type)}</T>
            </View>
          );
        })}
      </View>
      {(next ?? level === HOME_POP.length) && <T v="caption" tone="dim" center>{next ?? t('building.homeTop')}</T>}
    </>
  );
}

const s = StyleSheet.create({
  charms: { flexDirection: 'row' },
  charm: { flex: 1, alignItems: 'center', gap: 2 },
  away: { opacity: 0.4 },
  work: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  grow: { flex: 1 },
});
