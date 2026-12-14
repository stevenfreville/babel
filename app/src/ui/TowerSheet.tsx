// La fiche de la tour (idée de Steven, 14 décembre) : on l'a touchée dans la cité. Ses étages, et tout ce qu'elle
// donne à la cité en montant (EMBELLISH, rules/defs.ts) : les embellissements déjà là, le prochain, ceux qui
// viendront. On voit le chemin d'un coup d'œil, et on a envie du suivant.
// Pour la curiosité (Steven, 14 décembre), tout n'est pas dévoilé : seul le prochain se touche et se montre dans la
// cité quelques secondes (TowerPreview), puis la fiche revient. Celui d'après ne donne que son nom, les suivants
// restent des points d'interrogation. Une seule carte dans la liste : ce qu'on peut toucher.
// La liste se lit en descendant, du premier au dernier. Dix lignes ne tiennent pas sur tous les téléphones : la fiche
// monte jusqu'en haut (comme Mes applis), la liste défile entre le titre et le bouton, qui ne bougent pas.
// La caméra ne bouge pas : la fiche couvre la cité, l'aperçu la rend telle qu'on la regardait.

import { useRef, useState } from 'react';
import { LayoutChangeEvent, ScrollView, type ScrollViewInstance, StyleSheet, View } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { type EmbellishStep, Kingdom, embellishProgress, embellishSteps, nextEmbellish, nextFloor } from '@/rules';
import { t } from '@/i18n';
import { Amount, Card, Fade, Icon, PrimaryButton, Progress, STEP, Sheet, SheetHead, StepDisc, T } from './kit';
import { iconSize, size, space, useColors, veil } from './theme';

/** L'écart entre deux embellissements : le trait du chemin le traverse. */
const GAP = space.sm;
/** La colonne des jalons. */
const RAIL = STEP.here;
/** Le trait s'arrête un peu avant chaque jalon. */
const EDGE = 3;
/** Le nom d'un embellissement qu'on ne dévoile pas encore. */
const HIDDEN = '? ? ?';
/** La hauteur d'une rangée : une ligne déjà acquise est plus basse, son jalon est plus petit. */
const rowH = (s: EmbellishStep) => (s.state === 'done' ? STEP.next : size.secondary);
const discD = (s: EmbellishStep) => (s.state === 'done' ? STEP.done : STEP.next);
/** La colonne des étages : assez large pour « 100 », les icônes restent l'une sous l'autre. */
const FLOOR_W = size.secondary;
/** La hauteur du fondu, là où la liste continue (en haut ou en bas). */
const FADE = space.xxl * 2;

export function TowerSheet({ kingdom, onSee, onBuild, onBack }: {
  kingdom: Kingdom;
  /** montrer la cité à la prochaine marche (son rang dans EMBELLISH, de 1 à 10) */
  onSee: (level: number) => void;
  /** ouvrir Bâtir sur le prochain étage */
  onBuild: () => void;
  onBack: () => void;
}) {
  const steps = embellishSteps(kingdom);
  const next = nextEmbellish(kingdom);
  const toNext = embellishProgress(kingdom);
  const floor = nextFloor(kingdom);
  // La tour a perdu un étage sous une calamité : un embellissement acquis est alors plus haut qu'elle.
  const kept = steps.some((s) => s.state === 'done' && s.floor > kingdom.floors);
  const c = useColors();

  // Sur la plupart des téléphones, tout tient. Sinon la liste défile : elle s'ouvre sur le prochain embellissement
  // (celui d'avant encore visible au-dessus), et se fond dans le voile du côté où elle continue.
  const list = useRef<ScrollViewInstance>(null);
  const at = useRef({ y: 0, box: 0, inner: 0, placed: false });
  const [above, setAbove] = useState(false);
  const [below, setBelow] = useState(false);
  const mark = () => {
    const { y, box, inner } = at.current;
    setAbove(y > 1);
    setBelow(box > 0 && inner - box - y > 1);
  };
  const shown = steps.find((st) => st.state === 'next')?.level ?? steps.length;
  const place = (e: LayoutChangeEvent) => {
    const box = e.nativeEvent.layout.height;
    at.current.box = box;
    // Une seule fois, quand la liste prend sa place : ensuite c'est le doigt qui décide.
    if (!at.current.placed) {
      at.current.placed = true;
      const top = steps.slice(0, shown - 1).reduce((y, st) => y + rowH(st) + GAP, 0);
      const all = steps.reduce((y, st) => y + rowH(st), 0) + GAP * (steps.length - 1);
      if (top + rowH(steps[shown - 1]!) > box) {
        const before = steps.slice(0, Math.max(0, shown - 2)).reduce((y, st) => y + rowH(st) + GAP, 0);
        at.current.y = Math.min(before, Math.max(0, all - box));
        list.current?.scrollTo({ y: at.current.y, animated: false });
      }
    }
    mark();
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet tall>
        <SheetHead
          onBack={onBack}
          icon="tour"
          title={t('tower.title')}
          sub={(
            <View accessible accessibilityLabel={t('tower.floorsSaid', kingdom.floors, next?.floor)}>
              <Amount icon="etage" text={next ? `${kingdom.floors}/${next.floor}` : kingdom.floors} />
            </View>
          )}
        />
        <T v="caption" tone="dim" center>{t(kept ? 'tower.kept' : next ? 'tower.hint' : 'tower.all')}</T>

        <View style={s.list}>
          <ScrollView
            ref={list}
            style={s.fill}
            contentContainerStyle={s.path}
            showsVerticalScrollIndicator={false}
            overScrollMode="never"
            scrollEventThrottle={32}
            onLayout={place}
            onContentSizeChange={(_w, h) => { at.current.inner = h; mark(); }}
            onScroll={(e) => { at.current.y = e.nativeEvent.contentOffset.y; mark(); }}
          >
            {steps.map((step, n) => {
              const below = steps[n + 1];
              const h = rowH(step);
              const d = discD(step);
              const name = t('name.embellish', step.name);
              const said = t('tower.stepSaid', name, step.floor, step.state);
              // Le trait qui descend vers l'embellissement suivant : plein s'il est acquis, à mesure de la tour
              // jusqu'au prochain, vide au-delà.
              const fill = !below ? 0 : below.state === 'done' ? 1 : below.state === 'next' ? toNext : 0;
              const reach = below ? (h - d) / 2 + GAP + (rowH(below) - discD(below)) / 2 - 2 * EDGE : 0;
              return (
                <View key={step.level} style={[s.row, { height: h }]}>
                  <View style={s.rail}>
                    <StepDisc state={step.state === 'done' ? 'done' : 'next'} />
                    {below && (
                      <Progress vertical down value={fill} style={[s.line, { top: (h + d) / 2 + EDGE, height: reach }]} />
                    )}
                  </View>
                  {step.state === 'next' ? (
                    <Card selected onPress={() => onSee(step.level)} style={s.body} accessibilityLabel={said}>
                      <T v="heading" numberOfLines={1} style={s.name}>{name}</T>
                      <View style={s.floor}><Amount icon="etage" text={step.floor} /></View>
                      <Icon name="fleche" size={iconSize.badge} />
                    </Card>
                  ) : (
                    <View style={[s.body, s.plain]} accessible accessibilityLabel={said}>
                      <T v="heading" tone={step.state === 'done' ? 'text' : 'dim'} numberOfLines={1} style={s.name}>
                        {step.state === 'hidden' ? HIDDEN : name}
                      </T>
                      <View style={s.floor}><Amount icon="etage" text={step.floor} /></View>
                    </View>
                  )}
                </View>
              );
            })}
          </ScrollView>
          {/* Là où la liste continue, elle se fond dans le voile : pas de ligne coupée net. */}
          <Fade on={above} pointerEvents="none" style={[s.fade, s.top]}>
            <LinearGradient colors={[veil(c, 0.95), veil(c, 0)]} style={StyleSheet.absoluteFill} />
          </Fade>
          <Fade on={below} pointerEvents="none" style={[s.fade, s.bottom]}>
            <LinearGradient colors={[veil(c, 0), veil(c, 0.95)]} style={StyleSheet.absoluteFill} />
          </Fade>
        </View>

        <PrimaryButton label={t('action.build')} sub={t('name.floor', floor.n)} onPress={onBuild} />
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  // La liste défile de bord à bord : on reprend la marge de la fiche.
  list: { flex: 1, marginHorizontal: -space.xxl },
  fill: { flex: 1 },
  path: { gap: GAP, paddingHorizontal: space.xxl },
  fade: { position: 'absolute', left: 0, right: 0, height: FADE },
  top: { top: 0 },
  bottom: { bottom: 0 },
  row: { flexDirection: 'row', alignItems: 'stretch', gap: space.md },
  rail: { width: RAIL, alignItems: 'center', justifyContent: 'center' },
  line: { position: 'absolute', left: (RAIL - 4) / 2 },
  // La carte et les lignes rangent leurs pièces pareil : le nom, l'étage, puis la flèche de la carte.
  body: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: space.md, paddingVertical: 0 },
  // Sans carte autour : la même marge qu'elle (son bord compris), et la place de sa flèche à droite.
  plain: { paddingLeft: space.md + 1, paddingRight: space.md + 1 + iconSize.badge + space.md },
  name: { flex: 1 },
  floor: { width: FLOOR_W },
});
