// Bâtir (maquette « Ligne et cadran », art/ui/ui-raffinee, choisie le 8 décembre) : le panneau du kit, un voile
// qui monte du bas, et au milieu un choix à la fois. Le choix au centre est un grand anneau doré,
// ses voisins plus petits de chaque côté ; on fait glisser pour passer de l'un à l'autre, on touche un voisin
// pour l'amener au centre, on touche le centre pour le lancer. Dessous, son nom, son prix et ce qu'il rapporte.
// L'ordre : l'étage suivant de la tour, les améliorations, les bâtiments débloqués, puis ceux du palier suivant,
// pâles. La cité reste visible et touchable au-dessus, avec les marques des bâtiments à améliorer.
// Quand la cité est pleine jusqu'au rempart (la tour le repousse, RAMPART_FLOORS), un bâtiment sans parcelle libre
// est pâle et dit l'étage qui fera de la place ; un atelier, lui, propose de prendre un niveau.
// Tout se dit en icônes et en nombres : le prix, la durée au sablier (« 20 »), le gain en jade (« [population] +5 »).
// Le bouton du bas reprend les chantiers en file quand il y en a (il n'y a pas de « Reprendre » sur l'accueil) ;
// sinon il lance le choix du centre.
// L'anneau du centre est Bâtir, qui vient de l'accueil ; touché, il part en tête de la pose avec l'icône choisie.

import { useMemo, useRef, useState } from 'react';
import { Animated, ScrollViewInstance, StyleSheet, useWindowDimensions, View, type ViewInstance } from 'react-native';
import {
  BUILDINGS, BUILD_MENU, BuildingType, Cost, Kingdom, TIERS, isUnlocked, levelOf, missing, nearestFree,
  nextEmbellish, nextFloor, nextRampart, queueFull, repairsDue, upgradable, upgradeSpec, workshopToLevel,
} from '@/rules';
import { t } from '@/i18n';
import { Amount, CostLine, GainLine, IconName, PrimaryButton, RingButton, Sheet, SheetHead, T, UpMark } from './kit';
import { size, space } from './theme';
import { Gain, atTier, buildGain, buildingIcon, buildingName, focusNum, headSite, minutes, ownName, storeHint } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
const capital = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

/** La place d'un choix dans la rangée : le centre fait size.ringBig, ses voisins size.ringSmall. */
const SLOT = 112;
const SIDE = size.ringSmall / size.ringBig;

/** Un choix de la rangée. `act` le lance ; absent, on ne peut pas (trop cher, file pleine, pas encore débloqué). */
interface Choice {
  key: string;
  icon: IconName;
  name: string;
  sub?: string;
  /** la ligne du dessous dit un manque (plus de place) : en braise */
  subLoss?: boolean;
  cost?: Cost;
  focusMin?: number;
  gain?: Gain;
  upgrade?: boolean;
  /** pâle : trop cher, file pleine, ou pas encore débloqué */
  off: boolean;
  /** pas encore débloqué : au palier `tier`, à `pop` habitants (ou en améliorant) */
  locked?: { tier: number; pop?: number };
  act?: () => void;
  said: string;
}

export function BuildSheet({ kingdom, start, onPick, onUpgrade, onResume, onClose, onHeight }: {
  kingdom: Kingdom;
  /** le choix au centre en ouvrant : celui d'où l'on revient (son type, ou « floor ») */
  start?: string;
  onPick: (type: BuildingType | 'floor') => void;
  /** ouvre la fiche d'amélioration de ce bâtiment (la caméra va vers lui) */
  onUpgrade: (id: number) => void;
  /** ouvre la fiche qui lance le focus sur les chantiers en file */
  onResume: () => void;
  onClose: () => void;
  /** hauteur du tiroir en dp, pour que la cité se cadre au-dessus */
  onHeight?: (h: number) => void;
}) {
  const rowW = useWindowDimensions().width;
  const row = useRef<ScrollViewInstance>(null);
  const center = useRef<ViewInstance>(null);

  const full = queueFull(kingdom);
  const ready = upgradable(kingdom);
  const queued = kingdom.queue.length;
  const left = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  // Le chantier en tête de file : entamé, on le reprend ; sinon on lance la file.
  const head = headSite(kingdom);
  const started = head != null && head.left < head.total - 1e-6;
  // Des bâtiments touchés et aucun chantier payé devant : le bouton doré mène aux réparations, toutes d'un coup.
  const fixing = repairsDue(kingdom);

  const choices = useMemo<Choice[]>(() => {
    const list: Choice[] = [];
    const floor = nextFloor(kingdom);
    const floorLack = Object.keys(missing(kingdom, floor.cost)).length > 0;
    const floorGain = buildGain('floor');
    // Ce que la tour donnera à la cité, et à quel étage : la prochaine marche des embellissements (EMBELLISH), ou
    // le rempart qui recule (RAMPART_FLOORS) s'il vient avant.
    const emb = nextEmbellish(kingdom);
    const wall = nextRampart(kingdom);
    const embSub = wall != null && (!emb || wall < emb.floor) ? t('build.rampart', wall === floor.n, wall)
      : emb ? t('build.embellish', emb.floor === floor.n, emb.floor, t('name.embellish', emb.name)) : undefined;
    list.push({
      key: 'floor', icon: 'etage', name: t('name.floor', floor.n), sub: embSub, cost: floor.cost, focusMin: floor.focusMin, gain: floorGain,
      off: full || floorLack, act: full || floorLack ? undefined : () => onPick('floor'),
      said: t('build.floorSaid', floor.n, minutes(floor.focusMin), floorGain.said, embSub),
    });
    // Les améliorations débloquées : la fiche s'ouvre sur un bâtiment à améliorer, même trop chère (elle dit ce qui manque).
    for (const to of TYPES.filter((t) => BUILDINGS[t].upgradeOf && isUnlocked(kingdom, t))) {
      const from = BUILDINGS[to].upgradeOf!;
      const target = ready.find((b) => b.type === from)
        ?? kingdom.buildings.find((b) => b.type === from && b.state === 'built');
      const spec = upgradeSpec(from)!;
      const gain = buildGain(to, from);
      const sub = t('build.upSub', !!target, from);
      list.push({
        key: to, icon: buildingIcon(to), name: buildingName(to), sub, cost: spec.cost, focusMin: spec.focusMin, gain,
        upgrade: true, off: full || !target, act: target && !full ? () => onUpgrade(target.id) : undefined,
        said: t('build.upSaid', buildingName(to), sub, minutes(spec.focusMin), gain.said),
      });
    }
    for (const type of BUILD_MENU.filter((t) => isUnlocked(kingdom, t))) {
      const d = BUILDINGS[type];
      const gain = buildGain(type);
      if (!nearestFree(kingdom, type)) {
        // Plus une parcelle pour lui. Un atelier debout prend un niveau à la place (sa fiche dit ce qui manque, comme
        // les autres améliorations) ; le reste attend que la tour repousse le rempart.
        const target = workshopToLevel(kingdom, type);
        const spec = target ? upgradeSpec(type) : null;
        if (target && spec) {
          const sub = t('build.levelSub', levelOf(target) + 1);
          list.push({
            key: type, icon: buildingIcon(type), name: buildingName(type), sub, cost: spec.cost, focusMin: spec.focusMin, gain,
            upgrade: true, off: full, act: full ? undefined : () => onUpgrade(target.id),
            said: t('build.upSaid', buildingName(type), sub, minutes(spec.focusMin), gain.said),
          });
        } else {
          const sub = t('build.noRoom', nextRampart(kingdom));
          list.push({
            key: type, icon: buildingIcon(type), name: buildingName(type), sub, subLoss: true, cost: d.cost, focusMin: d.focusMin, gain,
            off: true, said: `${t('build.said', buildingName(type), minutes(d.focusMin), gain.said)}, ${sub}`,
          });
        }
        continue;
      }
      const off = full || Object.keys(missing(kingdom, d.cost)).length > 0;
      list.push({
        key: type, icon: buildingIcon(type), name: buildingName(type), cost: d.cost, focusMin: d.focusMin, gain,
        off, act: off ? undefined : () => onPick(type),
        said: t('build.said', buildingName(type), minutes(d.focusMin), gain.said),
      });
    }
    const nextTier = kingdom.tier + 1;
    if (nextTier < TIERS.length) {
      for (const type of TYPES.filter((t) => BUILDINGS[t].tier === nextTier)) {
        const d = BUILDINGS[type];
        const pop = TIERS[nextTier]!.pop;
        const how = d.upgradeOf ? t('build.byUpgrading', d.upgradeOf) : t('build.atPop', pop);
        list.push({
          key: type, icon: buildingIcon(type), name: buildingName(type), sub: d.upgradeOf ? t('build.on', d.upgradeOf) : undefined,
          off: true, locked: { tier: nextTier, pop: d.upgradeOf ? undefined : pop },
          said: t('build.lockedSaid', buildingName(type), nextTier, how),
        });
      }
    }
    return list;
  }, [kingdom, full, ready, onPick, onUpgrade]);

  const [first] = useState(() => Math.max(0, choices.findIndex((ch) => ch.key === start)));
  const [at, setAt] = useState(first);
  const [scrollX] = useState(() => new Animated.Value(first * SLOT));
  const i = Math.min(at, choices.length - 1);
  const pick = choices[i]!;
  const lack = pick.cost ? missing(kingdom, pick.cost) : {};
  // Ce prix dépasse ce que les ateliers gardent : attendre ne suffira pas, il faut un atelier de plus.
  const store = pick.cost && !pick.locked ? storeHint(kingdom, pick.cost) : null;
  const goTo = (n: number) => row.current?.scrollTo({ x: n * SLOT, animated: true });
  const pad = Math.max(0, (rowW - SLOT) / 2);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead
          label={t('action.build')}
          onBack={onClose}
          backLabel={t('build.close')}
          sub={queued > 0 ? (
            <View style={s.queue} accessible accessibilityLabel={t('build.queueSaid', queued, minutes(left))}>
              <Amount icon="chantier" text={queued} />
              <Amount icon="temps" text={focusNum(left)} />
            </View>
          ) : undefined}
        />

        {full ? (
          <T v="caption" tone="dim" center>{t('queue.full')}</T>
        ) : ready.length > 0 ? (
          <View style={s.hint}>
            <UpMark size={26} />
            <T v="caption" tone="dim">{t('build.markHint')}</T>
          </View>
        ) : null}

        <View style={s.rowWrap}>
          <Animated.ScrollView
            ref={row}
            horizontal
            showsHorizontalScrollIndicator={false}
            snapToInterval={SLOT}
            decelerationRate="fast"
            contentContainerStyle={{ paddingHorizontal: pad }}
            contentOffset={{ x: first * SLOT, y: 0 }}
            scrollEventThrottle={16}
            onScroll={Animated.event([{ nativeEvent: { contentOffset: { x: scrollX } } }], {
              useNativeDriver: true,
              listener: (e: { nativeEvent: { contentOffset: { x: number } } }) => {
                const n = Math.max(0, Math.min(choices.length - 1, Math.round(e.nativeEvent.contentOffset.x / SLOT)));
                if (n !== at) setAt(n);
              },
            })}
          >
            {choices.map((ch, n) => {
              const near = [(n - 1) * SLOT, n * SLOT, (n + 1) * SLOT];
              const scale = scrollX.interpolate({ inputRange: near, outputRange: [SIDE, 1, SIDE], extrapolate: 'clamp' });
              const fade = scrollX.interpolate({ inputRange: near, outputRange: [0.8, 1, 0.8], extrapolate: 'clamp' });
              const centered = n === i;
              return (
                <Animated.View key={ch.key} style={[s.slot, { opacity: fade, transform: [{ scale }] }]}>
                  <RingButton
                    icon={ch.icon}
                    d={size.ringBig}
                    tone={centered && !ch.locked ? 'primary' : ch.upgrade ? 'dashed' : 'plain'}
                    off={ch.off}
                    travel={centered ? 'or' : undefined}
                    group="batir"
                    anchor={center}
                    onPress={centered ? ch.act : () => goTo(n)}
                    accessibilityLabel={centered ? ch.said : t('build.center', ch.name)}
                  />
                </Animated.View>
              );
            })}
          </Animated.ScrollView>
          {/* Le milieu de la rangée, là où l'anneau se pose, même quand elle défile encore. */}
          <View ref={center} collapsable={false} pointerEvents="none" style={[s.center, { left: (rowW - size.ringBig) / 2 }]} />
        </View>

        <View style={s.detail} accessible accessibilityLabel={store ? `${pick.said}, ${store}` : pick.said}>
          <T v="title" center numberOfLines={1}>{pick.name}</T>
          {/* La ligne reste là même vide : le tiroir ne change pas de hauteur (la cité ne saute pas). */}
          <T v="caption" tone={store || pick.subLoss ? 'loss' : 'dim'} center numberOfLines={1}>{store ?? pick.sub ?? ' '}</T>
          {pick.locked ? (
            <View style={s.line}>
              <T v="caption" tone="dim">{atTier(pick.locked.tier)}</T>
              {pick.locked.pop != null && <Amount icon="population" text={pick.locked.pop} />}
            </View>
          ) : (
            <View style={s.line}>
              {pick.cost && <CostLine cost={pick.cost} lack={lack} focusMin={pick.focusMin} tone="text" />}
              {pick.gain && <GainLine gain={pick.gain} />}
            </View>
          )}
        </View>

        {fixing ? (
          <PrimaryButton label={t('resume.repairs')} onPress={onResume} />
        ) : head ? (
          <PrimaryButton
            label={started ? t('action.resume') : t('action.startFocus')}
            sub={started ? capital(ownName(head.type, head.floor)) : undefined}
            onPress={onResume}
          />
        ) : (
          <PrimaryButton
            label={pick.upgrade ? t('action.upgrade') : t('action.build')}
            sub={pick.name}
            disabled={!pick.act}
            onPress={() => pick.act?.()}
          />
        )}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  queue: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  hint: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: space.sm },
  // La rangée défile de bord à bord : on reprend la marge du panneau.
  rowWrap: { marginHorizontal: -space.xxl, height: size.ringBig },
  center: { position: 'absolute', top: 0, width: size.ringBig, height: size.ringBig },
  slot: { width: SLOT, height: size.ringBig, alignItems: 'center', justifyContent: 'center' },
  detail: { alignItems: 'center', gap: 3 },
  line: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', flexWrap: 'wrap', columnGap: space.md, rowGap: 2 },
});
