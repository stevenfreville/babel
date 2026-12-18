// Les assemblages qui reviennent d'un écran à l'autre, pour qu'ils soient partout les mêmes.

import { type ReactNode, useRef } from 'react';
import { Image, LayoutChangeEvent, StyleSheet, TextInput, View, type ViewInstance } from 'react-native';
import { Cost, MATERIALS } from '@/rules';
import { t } from '@/i18n';
import { iconSize, space, size, themed, type, useColors } from '../theme';
import { Gain, MAT_ICON, focusNum, matName, minutes, price } from '../words';
import { IconButton, PrimaryButton, Ring, RingTone, SecondaryButton } from './Button';
import { Icon, IconName } from './Icon';
import { Fade } from './motion';
import { Press } from './Press';
import { Card, Pill } from './Surface';
import { T, Tone } from './Text';
import { useRings } from './Travel';

/**
 * La tête d'un panneau, centrée comme celle de Bâtir (maquette « Ligne et cadran ») :
 * - `label` : le nom du panneau en capitales espacées (« RÉGLAGES ») ;
 * - `icon` : ce dont il parle, dans un anneau (`ring` : primary le chantier qu'on lance, dashed une amélioration,
 *   loss une calamité ou un bâtiment abîmé, plain sinon) ;
 * - `title` : son nom (« La maison ») ; `sub` : une ligne dessous, un texte ou des pièces (prix, gain).
 * Sans titre ni icône, une ligne de pièces (`sub` qui n'est pas un texte) se range sous le nom du panneau,
 * comme une durée. Tout est facultatif sauf le reste du panneau.
 * On sort d'un panneau par son coin gauche, partout (Steven, 14 décembre) : `onBack` y pose l'anneau à la flèche.
 * En face, dans le coin droit, `action` : un anneau pour ce qu'on fait rarement (« Déplacer » un bâtiment). Le bas
 * du panneau ne garde que ce qu'on lance. Les deux anneaux sont sur la ligne du nom du panneau ; sans nom, de part
 * et d'autre de l'anneau de tête.
 * L'anneau de tête est celui qui voyage : doré (primary), c'est Bâtir qui vient s'y poser ; sinon, ce qu'on a touché
 * (un bâtiment, la pilule de la calamité). Dans les réglages, la flèche est le disque des réglages (Travel.tsx).
 */
export function SheetHead({ label, onBack, backLabel = t('action.back'), action, icon, ring = 'plain', title, sub }: {
  label?: string; onBack?: () => void; backLabel?: string;
  action?: { icon: IconName; label: string; onPress: () => void };
  icon?: IconName; ring?: RingTone; title?: string; sub?: ReactNode;
}) {
  const inRow = !title && !icon && sub != null && typeof sub !== 'string';
  const line = sub == null || inRow ? null
    : typeof sub === 'string' ? <T v="caption" tone="dim" center style={s.wide}>{sub}</T> : <View style={s.center}>{sub}</View>;
  const corners = onBack != null || action != null;
  const onTop = !!label || !icon;
  const edge = corners && (
    <>
      {onBack && (
        <View style={[s.corner, s.cornerLeft, !onTop && s.byRing]}>
          {/* Le disque des réglages ne devient la flèche que d'un panneau à nom : une fiche garde son seul anneau. */}
          <IconButton glyph="back" label={backLabel} onPress={onBack} travel={icon ? undefined : 'clair'} follow />
        </View>
      )}
      {action && (
        <View style={[s.corner, s.cornerRight, !onTop && s.byRing]}>
          <IconButton glyph={action.icon} label={action.label} onPress={action.onPress} />
        </View>
      )}
    </>
  );
  return (
    <View style={s.head}>
      {(label || (corners && onTop)) && (
        <View style={[s.headTop, corners && s.headCorners]}>
          {label && <T v="label" style={s.caps}>{label.toUpperCase()}</T>}
          {inRow && <View style={s.center}>{sub}</View>}
          {edge}
        </View>
      )}
      {icon && <Ring icon={icon} tone={ring} travel={ring === 'primary' ? 'or' : 'fiche'} tick={ring === 'primary'} />}
      {!onTop && edge}
      {title && <T v="title" center numberOfLines={2} style={[s.wide, icon && s.underRing]}>{title}</T>}
      {line}
    </View>
  );
}

/** L'intitulé d'une rangée (« DURÉE DU FOCUS »), centré. */
export function SectionLabel({ children }: { children: string }) {
  return <T v="label" tone="dim" center style={s.label}>{children.toUpperCase()}</T>;
}

/** Une rangée de badges qui passe à la ligne si besoin. `center` : centrée (sous une tête de panneau). */
export function BadgeRow({ children, center }: { children: ReactNode; center?: boolean }) {
  return <View style={[s.row, center && s.rowCenter]}>{children}</View>;
}

/**
 * Une bulle posée sur la cité pour dire quelque chose un moment (« Pendant ton absence », un message) : la pilule
 * de verre, le contenu en colonne et centré. `text` : une phrase seule.
 */
export function Bubble({ text, children }: { text?: string; children?: ReactNode }) {
  return (
    <Pill style={s.bubble}>
      {text != null ? <T v="body" center style={s.bubbleText}>{text}</T> : children}
    </Pill>
  );
}

/**
 * Le haut d'un écran où l'on choisit dans la cité : au milieu de l'écran, une petite pilule avec une icône et une
 * consigne courte (« Touche une case libre »). On en sort par la flèche du panneau du bas, comme partout.
 */
export function TopBar({ text, icon, top, onLayout }: {
  text: string; icon?: IconName; top: number; onLayout?: (e: LayoutChangeEvent) => void;
}) {
  return (
    <Fade pointerEvents="box-none" style={[s.top, { top }]} onLayout={onLayout}>
      <View pointerEvents="box-none" style={s.middle}>
        <Pill style={s.hintPill}>
          {icon && <Icon name={icon} size={iconSize.bar} />}
          <T v="body" numberOfLines={2} style={s.hintText}>{text}</T>
        </Pill>
      </View>
    </Fade>
  );
}

/**
 * Le bas d'un panneau qui demande un choix : le bouton secondaire (« Garder », « Arrêter ») et, à côté, à la même
 * hauteur, le bouton principal avec sa ligne dessous (« encore 12:30 de chantier »). Jamais pour sortir : la flèche est dans le coin du panneau (`SheetHead onBack`). Une seule action :
 * le bouton principal seul, sur toute la largeur.
 */
export function ActionRow({ secondary, primary }: {
  secondary: { label: string; onPress: () => void; disabled?: boolean };
  primary: { label: string; sub?: string; onPress: () => void; disabled?: boolean };
}) {
  return (
    <View style={s.actions}>
      <SecondaryButton tall label={secondary.label} onPress={secondary.onPress} disabled={secondary.disabled} />
      <PrimaryButton {...primary} style={s.grow} />
    </View>
  );
}

/**
 * La petite pilule de la calamité, sous la pilule du palier (docs/calamites.md) : le verre au bord de braise, la
 * spirale, une ligne (« Une calamité approche »), puis dès le présage les minutes d'applis avant la frappe au
 * sablier (« 10 »). Jamais le nom de la calamité. On la touche : le panneau du présage, dont l'anneau part d'ici.
 */
export function CalamityPill({ text, strikeIn, onPress }: { text: string; strikeIn?: number | null; onPress: () => void }) {
  const c = useColors();
  const count = strikeIn != null ? focusNum(strikeIn) : null;
  const rings = useRings();
  const me = useRef<ViewInstance>(null);
  return (
    <Press
      ref={me}
      onPress={() => {
        // Le bout rond de la pilule, autour de la spirale, devient l'anneau du panneau, et y revient.
        const box = rings?.boxOf(me.current);
        if (box) rings?.from('fiche', { ...box, w: box.h }, { tone: 'loss', icon: 'calamite', iconPx: iconSize.bar }, true);
        onPress();
      }}
      edge={size.tap / 2}
      accessibilityRole="button"
      accessibilityLabel={count != null ? t('kit.pillSaid', text, minutes(strikeIn!)) : text}
    >
      <Pill tone="loss" style={s.calPill}>
        <Icon name="calamite" size={iconSize.bar} color={c.loss} />
        <T v="heading" numberOfLines={1} style={s.calText}>{text}</T>
        {count != null && <T v="heading" tone="dim">·</T>}
        {count != null && (
          <View style={s.amount}>
            <Icon name="temps" size={iconSize.badge} color={c.loss} />
            <T v="heading" tone="loss">{count}</T>
          </View>
        )}
      </Pill>
    </Press>
  );
}

/**
 * Une quantité : l'icône et le nombre, jamais le mot (Steven, 8 décembre). « [sablier] 20 », « [population] +7 ».
 * `tone` teinte l'icône et le nombre ensemble : jade pour un gain, braise pour un manque.
 */
export function Amount({ icon, text, tone = 'dim' }: {
  icon: IconName; text: string | number; tone?: 'text' | 'dim' | 'gain' | 'loss';
}) {
  const c = useColors();
  const color = tone === 'loss' ? c.loss : tone === 'gain' ? c.gain : undefined;
  return (
    <View style={s.amount}>
      <Icon name={icon} size={iconSize.badge} color={color} />
      <T v="caption" tone={tone} numberOfLines={1}>{text}</T>
    </View>
  );
}

/**
 * Un prix : chaque matière en icône et nombre (en braise s'il en manque), puis la durée de focus au sablier,
 * en minutes seules (« 20 »). Sur une ligne qui passe à la ligne si besoin.
 */
export function CostLine({ cost, lack = {}, focusMin, tone = 'dim' }: {
  cost: Cost; lack?: Cost; focusMin?: number; tone?: 'text' | 'dim';
}) {
  const mats = MATERIALS.filter((m) => (cost[m] ?? 0) > 0);
  const said = [
    ...mats.map((m) => `${cost[m]} ${matName(m, cost[m]!)}`),
    ...(focusMin != null ? [t('focus.ofSaid', minutes(focusMin))] : []),
  ];
  return (
    <View style={s.amounts} accessible accessibilityLabel={said.join(', ')}>
      {mats.map((m) => <Amount key={m} icon={MAT_ICON[m]} text={price(cost[m]!)} tone={lack[m] != null ? 'loss' : tone} />)}
      {focusMin != null && <Amount icon="temps" text={focusNum(focusMin)} tone={tone} />}
    </View>
  );
}

/** Ce que rapporte un chantier, en jade : « [population] +7 », « [bois] +3/h ». */
export function GainLine({ gain }: { gain: Gain }) {
  return (
    <View accessible accessibilityLabel={gain.said}>
      <Amount icon={gain.icon} text={gain.text} tone="gain" />
    </View>
  );
}

/**
 * Une rangée de liste dans un panneau (Réglages, Mes applis, Autorisations) : une carte de 64 de haut au moins,
 * avec à gauche une icône du kit ou l'image d'une appli, le titre, une ligne dessous, et à droite ce qu'on veut
 * (par défaut la flèche, qui dit qu'on va plus loin). Toute la rangée se touche.
 */
export function ListRow({ icon, image, title, sub, subTone = 'dim', subLines = 2, right, onPress, selected, accessibilityLabel }: {
  icon?: IconName; image?: string | null; title: string; sub?: string; subTone?: Tone; right?: ReactNode;
  /** les lignes que la phrase du dessous peut prendre : plus de 2 quand elle doit se lire en entier (Autorisations) */
  subLines?: number;
  onPress?: () => void; selected?: boolean; accessibilityLabel?: string;
}) {
  return (
    <Card onPress={onPress} selected={selected} style={s.listRow} accessibilityLabel={accessibilityLabel ?? (sub ? `${title}, ${sub}` : title)}>
      {image !== undefined
        ? (image ? <Image source={{ uri: image }} style={s.appIcon} /> : <View style={[s.appIcon, s.appIconEmpty]}><Icon name="applis" size={iconSize.bar} /></View>)
        : icon && <Icon name={icon} size={iconSize.card} />}
      <View style={s.listText}>
        <T v="heading" numberOfLines={1}>{title}</T>
        {sub != null && <T v="caption" tone={subTone} numberOfLines={subLines}>{sub}</T>}
      </View>
      {right !== undefined ? right : onPress && <Icon name="fleche" size={iconSize.badge} />}
    </Card>
  );
}

/**
 * La bulle d'une première fois, dans le panneau de ce qu'on est en train de faire (jamais sur la cité) :
 * une carte dorée, une icône, une ou deux lignes. Elle ne revient pas : rien à fermer.
 */
export function Tip({ icon, text }: { icon: IconName; text: string }) {
  return (
    <Card selected style={s.tip} accessibilityLabel={text}>
      <Icon name={icon} size={iconSize.bar} />
      <T v="caption" style={s.tipText}>{text}</T>
    </Card>
  );
}

/** Le champ de recherche d'une liste, dans un panneau : la loupe, puis le texte. 48 de haut. */
export function SearchField({ value, onChange, placeholder }: {
  value: string; onChange: (text: string) => void; placeholder: string;
}) {
  const f = useFieldStyles();
  const c = useColors();
  return (
    <View style={f.field}>
      <Icon name="loupe" size={iconSize.badge} />
      <TextInput
        value={value}
        onChangeText={onChange}
        placeholder={placeholder}
        placeholderTextColor={c.textDim}
        style={f.input}
        autoCorrect={false}
        autoCapitalize="none"
        returnKeyType="search"
        accessibilityLabel={placeholder}
      />
      {value.length > 0 && <IconButton glyph="close" label={t('kit.clearSearch')} onPress={() => onChange('')} />}
    </View>
  );
}

/**
 * Un texte à écrire sur quelques lignes, dans un panneau (l'avis) : la même carte que la recherche, plus haute.
 * `max` : le nombre de lettres permis.
 */
export function TextField({ value, onChange, placeholder, max = 1000 }: {
  value: string; onChange: (text: string) => void; placeholder: string; max?: number;
}) {
  const f = useFieldStyles();
  const c = useColors();
  return (
    <View style={[f.field, f.area]}>
      <TextInput
        value={value}
        onChangeText={onChange}
        placeholder={placeholder}
        placeholderTextColor={c.textDim}
        style={[f.input, f.areaInput]}
        multiline
        maxLength={max}
        textAlignVertical="top"
        accessibilityLabel={placeholder}
      />
    </View>
  );
}

const useFieldStyles = themed((c) => StyleSheet.create({
  field: {
    height: size.tap, borderRadius: size.tap / 2, flexDirection: 'row', alignItems: 'center', gap: space.sm,
    paddingLeft: space.lg, backgroundColor: c.card, borderWidth: 1, borderColor: c.cardBorder,
  },
  input: { flex: 1, ...type.body, color: c.text, paddingVertical: 0 },
  area: { height: undefined, minHeight: size.tap * 2.5, borderRadius: 22, alignItems: 'stretch', padding: space.md, paddingLeft: space.lg },
  areaInput: { minHeight: size.tap * 2.5 - space.md * 2 },
}));

const s = StyleSheet.create({
  listRow: { minHeight: size.row, flexDirection: 'row', alignItems: 'center', gap: space.md, paddingVertical: space.sm },
  listText: { flex: 1, gap: 1 },
  tip: { flexDirection: 'row', alignItems: 'center', gap: space.md, paddingVertical: space.sm },
  tipText: { flex: 1 },
  appIcon: { width: size.appIcon, height: size.appIcon, borderRadius: 10 },
  appIconEmpty: { alignItems: 'center', justifyContent: 'center' },
  head: { alignItems: 'center', gap: 3 },
  // Un texte mesuré au plus juste perd parfois son dernier mot sur Android (« YouTube can ») : toute la largeur.
  wide: { alignSelf: 'stretch' },
  // Le nom du panneau et les anneaux des coins : 48 de haut, le nom au milieu, la flèche à gauche, l'action à droite.
  headTop: { alignSelf: 'stretch', alignItems: 'center', justifyContent: 'center', gap: 2 },
  headCorners: { minHeight: size.disc, paddingHorizontal: size.disc + space.xs },
  // L'espacement des lettres pousse le mot à gauche : on rend la même marge de l'autre côté.
  caps: { paddingLeft: 3.3 },
  corner: { position: 'absolute', top: 0 },
  cornerLeft: { left: -space.xs },
  cornerRight: { right: -space.xs },
  // Sans nom de panneau : à la hauteur du milieu de l'anneau de tête.
  byRing: { top: (size.ringSmall - size.disc) / 2 },
  underRing: { marginTop: space.xs },
  center: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'center', columnGap: space.md, rowGap: 2 },
  label: { marginTop: space.xs, paddingLeft: 3.3 },
  row: { flexDirection: 'row', flexWrap: 'wrap', gap: space.sm },
  rowCenter: { justifyContent: 'center' },
  bubble: { flexDirection: 'column', paddingHorizontal: space.xxl, paddingVertical: space.sm + 2, gap: 2 },
  bubbleText: { flexShrink: 1 },
  amounts: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.md, rowGap: 2 },
  amount: { flexDirection: 'row', alignItems: 'center', gap: 4 },
  top: { position: 'absolute', left: space.lg, right: space.lg, flexDirection: 'row', alignItems: 'center', minHeight: size.disc },
  // La pilule reste au milieu de l'écran : elle laisse la place du disque des deux côtés.
  middle: { position: 'absolute', left: size.disc + space.sm, right: size.disc + space.sm, alignItems: 'center' },
  hintPill: { minHeight: size.disc, paddingHorizontal: space.xl, paddingVertical: space.xs, gap: space.sm + 1 },
  hintText: { flexShrink: 1 },
  calPill: { minHeight: size.tap, paddingLeft: space.md + 1, paddingRight: space.lg, gap: space.sm },
  calText: { flexShrink: 1 },
  actions: { flexDirection: 'row', gap: space.sm + 2 },
  grow: { flex: 1, paddingHorizontal: space.md },
});
