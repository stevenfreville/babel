// Bâtir (maquette « Ligne et cadran », art/ui/ui-raffinee, choisie le 8 décembre) : pas de panneau de verre,
// un voile qui monte du bas, et au milieu un choix à la fois. Le choix au centre est un grand anneau doré,
// ses voisins plus petits de chaque côté ; on fait glisser pour passer de l'un à l'autre, on touche un voisin
// pour l'amener au centre, on touche le centre pour le lancer. Dessous, son nom, son prix et ce qu'il rapporte.
// L'ordre : l'étage suivant de la tour, les améliorations, les bâtiments débloqués, puis ceux du palier suivant,
// pâles. La cité reste visible et touchable au-dessus, avec les marques des bâtiments à améliorer.
// Tout se dit en icônes et en nombres : le prix, la durée au sablier (« 20 »), le gain en jade (« [population] +5 »).
// Le bouton du bas reprend les chantiers en file quand il y en a (il n'y a pas de « Reprendre » sur l'accueil) ;
// sinon il lance le choix du centre.

import { useEffect, useMemo, useRef, useState } from 'react';
import { Animated, ScrollViewInstance, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import {
  BUILDINGS, BUILD_MENU, BuildingType, Cost, Kingdom, TIERS, isUnlocked, missing,
  nextFloor, queueFull, upgradable, upgradeSpec,
} from '@/rules';
import { Amount, CostLine, GainLine, IconButton, IconName, PrimaryButton, RingButton, T, UpMark } from './kit';
import { size, space, useColors } from './theme';
import { Gain, aName, atTier, buildGain, buildingIcon, focusNum, headSite, minutes, ownName, plural } from './words';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
const capital = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

/** La place d'un choix dans la rangée : le centre fait size.ringBig, ses voisins SIDE (56 sur la maquette). */
const SLOT = 112;
const SIDE = 56 / size.ringBig;

/** Un choix de la rangée. `act` le lance ; absent, on ne peut pas (trop cher, file pleine, pas encore débloqué). */
interface Choice {
  key: string;
  icon: IconName;
  name: string;
  sub?: string;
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

export function BuildSheet({ kingdom, onPick, onUpgrade, onResume, onClose, onHeight }: {
  kingdom: Kingdom;
  onPick: (type: BuildingType | 'floor') => void;
  /** ouvre la fiche d'amélioration de ce bâtiment (la caméra va vers lui) */
  onUpgrade: (id: number) => void;
  /** ouvre la fiche qui lance le focus sur les chantiers en file */
  onResume: () => void;
  onClose: () => void;
  /** hauteur du tiroir en dp, pour que la cité se cadre au-dessus */
  onHeight?: (h: number) => void;
}) {
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [rootH, setRootH] = useState(0);
  const [trayY, setTrayY] = useState(0);
  const [rowW, setRowW] = useState(0);
  const [at, setAt] = useState(0);
  const [scrollX] = useState(() => new Animated.Value(0));
  const row = useRef<ScrollViewInstance>(null);
  useEffect(() => {
    if (onHeight && rootH > 0 && trayY > 0) onHeight(rootH - trayY);
  }, [rootH, trayY, onHeight]);

  const full = queueFull(kingdom);
  const ready = upgradable(kingdom);
  const queued = kingdom.queue.length;
  const left = kingdom.queue.reduce((t, q) => t + q.minutesLeft, 0);
  // Le chantier en tête de file : entamé, on le reprend ; sinon on lance la file.
  const head = headSite(kingdom);
  const started = head != null && head.left < head.total - 1e-6;

  const choices = useMemo<Choice[]>(() => {
    const list: Choice[] = [];
    const floor = nextFloor(kingdom);
    const floorLack = Object.keys(missing(kingdom, floor.cost)).length > 0;
    const floorGain = buildGain('floor');
    list.push({
      key: 'floor', icon: 'etage', name: `Étage ${floor.n}`, cost: floor.cost, focusMin: floor.focusMin, gain: floorGain,
      off: full || floorLack, act: full || floorLack ? undefined : () => onPick('floor'),
      said: `Étage ${floor.n}, ${minutes(floor.focusMin)} de focus, ${floorGain.said}`,
    });
    // Les améliorations débloquées : la fiche s'ouvre sur un bâtiment à améliorer, même trop chère (elle dit ce qui manque).
    for (const to of TYPES.filter((t) => BUILDINGS[t].upgradeOf && isUnlocked(kingdom, t))) {
      const from = BUILDINGS[to].upgradeOf!;
      const target = ready.find((b) => b.type === from)
        ?? kingdom.buildings.find((b) => b.type === from && b.state === 'built');
      const spec = upgradeSpec(from)!;
      const gain = buildGain(to, from);
      const sub = `${target ? 'sur' : 'il faut'} ${aName(from)}`;
      list.push({
        key: to, icon: buildingIcon(to), name: BUILDINGS[to].name, sub, cost: spec.cost, focusMin: spec.focusMin, gain,
        upgrade: true, off: full || !target, act: target && !full ? () => onUpgrade(target.id) : undefined,
        said: `${BUILDINGS[to].name}, ${sub}, ${minutes(spec.focusMin)} de focus, ${gain.said}`,
      });
    }
    for (const type of BUILD_MENU.filter((t) => isUnlocked(kingdom, t))) {
      const d = BUILDINGS[type];
      const gain = buildGain(type);
      const off = full || Object.keys(missing(kingdom, d.cost)).length > 0;
      list.push({
        key: type, icon: buildingIcon(type), name: d.name, cost: d.cost, focusMin: d.focusMin, gain,
        off, act: off ? undefined : () => onPick(type),
        said: `${d.name}, ${minutes(d.focusMin)} de focus, ${gain.said}`,
      });
    }
    const nextTier = kingdom.tier + 1;
    if (nextTier < TIERS.length) {
      for (const type of TYPES.filter((t) => BUILDINGS[t].tier === nextTier)) {
        const d = BUILDINGS[type];
        const pop = TIERS[nextTier]!.pop;
        const how = d.upgradeOf ? `en améliorant ${aName(d.upgradeOf)}` : `à ${pop} habitants`;
        list.push({
          key: type, icon: buildingIcon(type), name: d.name, sub: d.upgradeOf ? `sur ${aName(d.upgradeOf)}` : undefined,
          off: true, locked: { tier: nextTier, pop: d.upgradeOf ? undefined : pop },
          said: `${d.name}, se débloque ${atTier(nextTier).toLowerCase()}, ${how}`,
        });
      }
    }
    return list;
  }, [kingdom, full, ready, onPick, onUpgrade]);

  const i = Math.min(at, choices.length - 1);
  const pick = choices[i]!;
  const lack = pick.cost ? missing(kingdom, pick.cost) : {};
  const goTo = (n: number) => row.current?.scrollTo({ x: n * SLOT, animated: true });
  const pad = Math.max(0, (rowW - SLOT) / 2);

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none" onLayout={(e) => setRootH(e.nativeEvent.layout.height)}>
      {/* Le voile monte du bas, de transparent à presque plein, un peu au-dessus du tiroir. */}
      {trayY > 0 && (
        <LinearGradient
          pointerEvents="none"
          colors={[`rgba(${c.veilRgb}, 0)`, `rgba(${c.veilRgb}, 0.86)`, `rgba(${c.veilRgb}, 0.95)`]}
          locations={[0, 0.24, 1]}
          style={[s.veil, { top: trayY - VEIL_ABOVE }]}
        />
      )}
      <View style={[s.tray, { paddingBottom: insets.bottom + space.xl }]} onLayout={(e) => setTrayY(e.nativeEvent.layout.y)}>
        <View style={s.head}>
          <T v="label" style={s.title}>BÂTIR</T>
          {queued > 0 && (
            <View style={s.queue} accessible accessibilityLabel={`${queued} ${plural(queued, 'chantier', 'chantiers')} en file, ${minutes(left)} de focus`}>
              <Amount icon="chantier" text={queued} />
              <Amount icon="temps" text={focusNum(left)} />
            </View>
          )}
          <View style={s.close}>
            <IconButton glyph="close" label="Fermer Bâtir" onPress={onClose} />
          </View>
        </View>

        {full ? (
          <T v="caption" tone="dim" center>File pleine : lance un focus pour la vider.</T>
        ) : ready.length > 0 ? (
          <View style={s.hint}>
            <UpMark size={26} />
            <T v="caption" tone="dim">Touche un bâtiment marqué pour l’améliorer.</T>
          </View>
        ) : null}

        <View onLayout={(e) => setRowW(e.nativeEvent.layout.width)} style={s.rowWrap}>
          {rowW > 0 && (
            <Animated.ScrollView
              ref={row}
              horizontal
              showsHorizontalScrollIndicator={false}
              snapToInterval={SLOT}
              decelerationRate="fast"
              contentContainerStyle={{ paddingHorizontal: pad }}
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
                      onPress={centered ? ch.act : () => goTo(n)}
                      accessibilityLabel={centered ? ch.said : `${ch.name}, amener au centre`}
                    />
                  </Animated.View>
                );
              })}
            </Animated.ScrollView>
          )}
        </View>

        <View style={s.detail} accessible accessibilityLabel={pick.said}>
          <T v="title" center numberOfLines={1}>{pick.name}</T>
          {/* La ligne reste là même vide : le tiroir ne change pas de hauteur (la cité ne saute pas). */}
          <T v="caption" tone="dim" center numberOfLines={1}>{pick.sub ?? ' '}</T>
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

        {head ? (
          <PrimaryButton
            label={started ? 'Reprendre' : 'Lancer le focus'}
            sub={started ? capital(ownName(head.type, head.floor)) : undefined}
            onPress={onResume}
          />
        ) : (
          <PrimaryButton
            label={pick.upgrade ? 'Améliorer' : 'Bâtir'}
            sub={pick.name}
            disabled={!pick.act}
            onPress={() => pick.act?.()}
          />
        )}
      </View>
    </View>
  );
}

/** Le voile commence un peu au-dessus du tiroir, pour se fondre dans la cité. */
const VEIL_ABOVE = 90;

const s = StyleSheet.create({
  veil: { position: 'absolute', left: 0, right: 0, bottom: 0 },
  tray: { position: 'absolute', left: 0, right: 0, bottom: 0, paddingHorizontal: space.xxl, gap: space.md },
  head: { alignItems: 'center', justifyContent: 'center', minHeight: size.disc, gap: 2 },
  // L'espacement des lettres pousse le mot à gauche : on rend la même marge de l'autre côté.
  title: { paddingLeft: 3.3 },
  queue: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  close: { position: 'absolute', right: -space.xs, top: 0 },
  hint: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: space.sm },
  // La rangée défile de bord à bord : on reprend la marge du tiroir.
  rowWrap: { marginHorizontal: -space.xxl, height: size.ringBig },
  slot: { width: SLOT, height: size.ringBig, alignItems: 'center', justifyContent: 'center' },
  detail: { alignItems: 'center', gap: 3 },
  line: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', flexWrap: 'wrap', columnGap: space.md, rowGap: 2 },
});
