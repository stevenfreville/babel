// La vitrine du kit : toutes les pièces de l'interface sur une page, de jour et de nuit, pour vérifier
// d'un coup d'œil qu'elles vont ensemble. Ouverte depuis le panneau de test (« Voir le kit »).

import { useState } from 'react';
import { Modal, ScrollView, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import {
  ActionRow, Amount, Badge, BadgeRow, Bubble, CalamityPill, Card, Check, Choices, CostLine, Dial, GainLine, Gauge, ICON_PATHS, Icon,
  IconButton, IconName, ListRow, Panel, Pill, PrimaryButton, Progress, Ring, RingButton, SearchField, SecondaryButton, SectionLabel,
  HoldRing, Sheet, SheetHead, Stat, StepDisc, T, TextField, Tip, UpMark,
} from './kit';
import { GlassOff } from './frost';
import { ThemeMode, TypeName, iconSize, setThemeMode, size, space, type, useColors, useThemeMode } from './theme';

const NAMES = Object.keys(ICON_PATHS) as IconName[];
const TYPES = Object.keys(type) as TypeName[];

export function KitGallery({ onClose }: { onClose: () => void }) {
  const insets = useSafeAreaInsets();
  const c = useColors();
  const mode = useThemeMode();
  const [dur, setDur] = useState(25);
  const [search, setSearch] = useState('');
  const [words, setWords] = useState('');
  const [picked, setPicked] = useState(true);
  const [held, setHeld] = useState(0);
  // Un fond qui rappelle la cité : ciel en haut, sable en bas.
  const city = c.dark ? ['#262B52', '#3C3354', '#4A3B48'] as const : ['#EADFF0', '#F1E2CF', '#E4C597'] as const;

  return (
    <Modal visible animationType="slide" onRequestClose={onClose} statusBarTranslucent>
      {/* La vitrine est une fenêtre par-dessus la cité : ses pièces ne floutent pas la cité dessous. */}
      <GlassOff>
      <View style={[s.root, { backgroundColor: c.dark ? '#141A33' : '#F4EADB', paddingTop: insets.top }]}>
        <ScrollView contentContainerStyle={{ paddingTop: space.lg, paddingBottom: insets.bottom + space.xxl }}>
          <View style={s.pad}>
            <View style={s.head}>
              <T v="title" style={s.flex}>Kit de l’interface</T>
              <IconButton glyph="close" label="Fermer la vitrine" onPress={onClose} />
            </View>
            <Choices<ThemeMode>
              options={[{ value: 'auto', label: 'À l’heure' }, { value: 'day', label: 'Jour' }, { value: 'night', label: 'Nuit' }]}
              value={mode}
              onChange={setThemeMode}
            />
          </View>

          <LinearGradient colors={city} style={[s.city, s.pad]}>
            <SectionLabel>Sur la cité</SectionLabel>
            <View style={s.row}>
              <Gauge value={0.34} text={34} />
              <Stat icon="bois" value={85} iconSize={iconSize.badge} onCity />
              <Stat icon="briques" value={1250} short iconSize={iconSize.badge} onCity />
              <Icon name="chevron" size={14} />
              <View style={s.flex} />
              <IconButton glyph="reglages" label="Réglages" onPress={() => {}} />
            </View>
            <Progress hair value={0.41} />
            <Panel>
              <View style={s.row}>
                <View style={s.flex}><Stat icon="bois" value={240} /></View>
                <Amount icon="scierie" text={1} />
                <T v="value" tone="gain">+3/h</T>
              </View>
              <T v="caption" tone="dim">Le récap, sous la pilule du haut.</T>
            </Panel>
            <View style={s.center}>
              <CalamityPill text="Une calamité approche" strikeIn={10} onPress={() => {}} />
            </View>
            <View style={s.center}>
              <Pill style={s.hintPill}>
                <Icon name="case" size={iconSize.bar} />
                <T v="body">Touche une case libre</T>
              </Pill>
            </View>
            <View style={s.center}>
              <Bubble text="La bulle d’un message, sous le palier." />
            </View>
            <T v="body" onCity center>Village · 64/100 habitants · 5 étages</T>
            <BadgeRow>
              <Badge icon="temps" text="19 min" />
              <Badge icon="population" text="+5" tone="gain" />
              <Badge icon="bois" text="20" tone="loss" />
              <Badge text="Sans icône" />
            </BadgeRow>
            <View style={s.row}>
              <IconButton glyph="back" label="Retour" onPress={() => {}} />
              <IconButton glyph="reglages" label="Réglages" onPress={() => {}} />
              <SecondaryButton label="Arrêter" tone="loss" onPress={() => {}} style={s.flex} />
            </View>
            <SecondaryButton label="Secondaire sur la cité" onPress={() => {}} />
            <View style={s.row}>
              <Gauge value={1} text={100} tone="loss" />
              <IconButton glyph="recentrer" label="Recentrer" onPress={() => {}} />
            </View>
            <View style={s.rings}>
              <RingButton icon="maison" tone="plain" d={56} accessibilityLabel="Anneau simple" />
              <RingButton icon="batir" label="Bâtir" count={2} onPress={() => {}} accessibilityLabel="Bâtir" />
              <RingButton icon="maisonBrique" tone="dashed" d={56} accessibilityLabel="Amélioration" />
              <UpMark size={28} />
            </View>
            <View style={s.center}>
              <Dial value={0.4}>
                <T v="clock">14:58</T>
                <T v="caption" tone="dim">restantes sur 25 min</T>
              </Dial>
            </View>
          </LinearGradient>

          <Sheet inline>
            <SheetHead label="Dans un panneau" onBack={() => {}} sub={<Amount icon="chantier" text={2} />} />
            <SheetHead
              icon="maison"
              ring="primary"
              title="Maison"
              sub={<><CostLine cost={{ wood: 40 }} focusMin={20} /><GainLine gain={{ icon: 'population', text: '+5', said: '5 habitants' }} /></>}
            />
            <SheetHead
              onBack={() => {}}
              action={{ icon: 'deplacer', label: 'Déplacer', onPress: () => {} }}
              icon="scierie"
              title="Scierie"
              sub="La flèche à gauche, l'action à droite."
            />
            <SheetHead icon="calamite" ring="loss" title="Une calamité approche" sub="Encore 10 min d'applis et elle frappe." />
            <View style={s.rings}>
              <Ring icon="etage" tone="primary" />
              <Ring icon="maisonBrique" tone="dashed" />
              <Ring icon="scierie" />
              <Ring icon="ruine" tone="loss" />
              <Ring icon="villa" off />
            </View>
            <BadgeRow>
              <Badge icon="bois" text="40" />
              <Badge icon="temps" text="25 min" />
              <Badge icon="population" text="+5" tone="gain" />
              <Badge icon="briques" text="30" tone="loss" />
            </BadgeRow>
            <Progress value={0.3} />
            <SectionLabel>Durée du blocage</SectionLabel>
            <Choices options={[25, 60, 120].map((d) => ({ value: d, label: d < 60 ? `${d} min` : `${d / 60} h` }))} value={dur} onChange={setDur} />
            <View style={s.hint}>
              <UpMark />
              <T v="caption" tone="dim" style={s.flex}>La marque des bâtiments à améliorer.</T>
            </View>
            <SectionLabel>Chemin des paliers</SectionLabel>
            <View style={s.steps}>
              <StepDisc state="done" />
              <Progress vertical value={1} style={s.stepLine} />
              <StepDisc state="here" />
              <Progress vertical value={0.4} style={s.stepLine} />
              <StepDisc state="next" />
            </View>
            <PrimaryButton label="Bloquer mes applis" sub="Tes applis se bloquent" onPress={() => {}} />
            <PrimaryButton label="Désactivé" disabled onPress={() => {}} />
            <ActionRow secondary={{ label: 'Plus tard', onPress: () => {} }} primary={{ label: 'Bâtir', onPress: () => {} }} />

            <SectionLabel>Anneau à maintenir</SectionLabel>
            <HoldRing key={held} icon="briques" label="Maintiens" accessibilityLabel="Maintiens pour poser la dernière brique"
              onFull={() => setTimeout(() => setHeld((n) => n + 1), 900)} />
            <T v="caption" tone="dim" center>La dernière brique d’un chantier : lâché trop tôt, il se vide.</T>

            <SectionLabel>Cartes</SectionLabel>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} style={s.cardsScroll} contentContainerStyle={s.cards}>
              <Card selected onPress={() => {}} style={s.card}>
                <Icon name="etage" size={iconSize.card} />
                <T v="heading">Choisie</T>
                <Stat icon="briques" value={30} iconSize={iconSize.badge} />
              </Card>
              <Card onPress={() => {}} style={s.card}>
                <Icon name="scierie" size={iconSize.card} />
                <T v="heading">Normale</T>
                <Badge icon="bois" text="+3/h" tone="gain" />
              </Card>
              <Card dashed onPress={() => {}} style={s.card}>
                <Icon name="maisonBrique" size={iconSize.card} />
                <T v="heading">Amélioration</T>
              </Card>
              <Card off onPress={() => {}} style={s.card}>
                <Icon name="villa" size={iconSize.card} />
                <T v="heading">Grisée</T>
              </Card>
            </ScrollView>

            <SectionLabel>Listes</SectionLabel>
            <SearchField value={search} onChange={setSearch} placeholder="Chercher une appli" />
            <TextField value={words} onChange={setWords} placeholder="Ce qui te plaît, ce qui te gêne, ce qui manque" />
            <ListRow icon="applis" title="Rangée qui mène plus loin" sub="5 applis suivies" onPress={() => {}} />
            <ListRow
              image={null}
              title="Rangée qu'on coche"
              sub="2 h 10 cette semaine"
              selected={picked}
              right={<Check on={picked} />}
              onPress={() => setPicked(!picked)}
            />
            <ListRow icon="cloche" title="Rangée avec un badge" sub="Pour les calamités." right={<Badge icon="coche" text="Accordée" tone="gain" />} />
            <Tip icon="chantier" text="La bulle d’une première fois : une ou deux lignes, une seule fois." />

            <SectionLabel>Textes</SectionLabel>
            {TYPES.filter((t) => t !== 'display').map((t) => (
              <T key={t} v={t}>{t} · {type[t].fontSize}</T>
            ))}
            <T v="display">Calamity</T>

            <SectionLabel>Icônes</SectionLabel>
            <View style={s.icons}>
              {NAMES.map((n) => (
                <View key={n} style={s.iconCell}>
                  <Icon name={n} size={iconSize.card} />
                  <T v="caption" tone="dim" numberOfLines={1}>{n}</T>
                </View>
              ))}
            </View>
            <View style={s.row}>
              {[iconSize.badge, iconSize.bar, iconSize.card, iconSize.hero, 64].map((z) => <Icon key={z} name="maison" size={z} />)}
            </View>
          </Sheet>
        </ScrollView>
      </View>
      </GlassOff>
    </Modal>
  );
}

const s = StyleSheet.create({
  root: { flex: 1 },
  pad: { paddingHorizontal: space.xl, gap: space.md },
  head: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  flex: { flex: 1 },
  center: { alignItems: 'center' },
  city: { marginTop: space.lg, paddingVertical: space.xl },
  hintPill: { minHeight: size.disc, paddingHorizontal: space.xl, gap: space.sm + 1 },
  row: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  rings: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-around' },
  hint: { flexDirection: 'row', alignItems: 'center', gap: space.sm },
  steps: { flexDirection: 'row', alignItems: 'center', gap: space.md },
  stepLine: { height: 40 },
  cardsScroll: { marginHorizontal: -space.xl },
  cards: { gap: space.sm + 2, paddingHorizontal: space.xl },
  card: { width: 128, minHeight: 140, gap: space.sm },
  icons: { flexDirection: 'row', flexWrap: 'wrap', rowGap: space.md },
  iconCell: { width: '25%', alignItems: 'center', gap: space.xs },
});
