// Les textes de l'appli en français, tels qu'ils étaient écrits dans les écrans avant la version anglaise
// (déplacés, pas réécrits). C'est la table de référence : en.ts doit avoir les mêmes clés.
// Un texte simple est une chaîne ; un texte qui dépend d'un nombre ou d'un nom est une fonction.

import { BUILDINGS, BuildingType, CalamityKind, FINE_HOME, Material, NeedKind, TIERS } from '../rules';
import { shortNum } from './short';

const plural = (n: number, one: string, many: string) => (n > 1 ? many : one);
/** « 1 jardin », « 8 maisons », « 10 maisons de niveau 3 » : ce qu'un étage demande. */
const needWhat = (kind: NeedKind, n: number) => `${n} ${{
  garden: plural(n, 'jardin', 'jardins'),
  home: plural(n, 'maison', 'maisons'),
  fineHome: `${plural(n, 'maison', 'maisons')} de niveau ${FINE_HOME}`,
}[kind]}`;
const capitalize = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

const MAT: Record<Material, { one: string; many: string }> = {
  wood: { one: 'bois', many: 'bois' },
  brick: { one: 'brique', many: 'briques' },
  marble: { one: 'marbre', many: 'marbre' },
};
const matName = (m: Material, n: number) => (n > 1 ? MAT[m].many : MAT[m].one);

/** « +3/h », « +1,5/h », « 0/h » (le nombre arrive déjà arrondi au dixième). */
const rate = (n: number) => (n > 0 ? `+${String(n).replace('.', ',')}/h` : '0/h');

/** « 25 min », « 1 h », « 1 h 05 » (les minutes arrivent déjà arrondies). */
function minutes(m: number): string {
  if (m < 60) return `${m} min`;
  const h = Math.floor(m / 60);
  const r = m % 60;
  return r === 0 ? `${h} h` : `${h} h ${String(r).padStart(2, '0')}`;
}

/** Avec l'article : « ta maison », « ton marché ». */
const OWN: Record<BuildingType, string> = {
  house: 'ta maison',
  sawmill: 'ta scierie',
  brickworks: 'ta briqueterie',
  garden: 'ton jardin',
  market: 'ton marché',
  fountain: 'ta fontaine',
  quarry: 'ta carrière',
  statue: 'ta statue',
};

const own = (type: BuildingType | 'floor', floor?: number) => (type === 'floor' ? `l'étage ${floor}` : OWN[type]);

/** « La maison », « Le marché » : en début de phrase. */
function the(type: BuildingType | 'floor', floor?: number): string {
  if (type === 'floor') return `L'étage ${floor}`;
  const o = OWN[type];
  return o.startsWith('ton ') ? `Le ${o.slice(4)}` : `La ${o.slice(3)}`;
}

/** Les ateliers au pluriel, pour « 3 briqueteries de plus ». */
const WORKSHOPS: Partial<Record<BuildingType, string>> = { sawmill: 'scieries', brickworks: 'briqueteries', quarry: 'carrières' };

/** Avec un article indéfini : « une maison », « un marché ». */
function a(type: BuildingType): string {
  const o = OWN[type];
  return o.startsWith('ton ') ? `un ${o.slice(4)}` : `une ${o.slice(3)}`;
}

/** « Au Bourg », « À la Ville », « À l'Empire ». */
function atTier(tier: number): string {
  const name = TIERS[tier]!.name;
  if (name === 'Bourg') return 'Au Bourg';
  if (name === 'Ville') return 'À la Ville';
  if (name === 'Empire') return "À l'Empire";
  return `Au ${name}`;
}

/** Un palier avec son article : « une ville » (un) ou « la ville » (le). */
const TIER_WORDS: Record<string, { un: string; le: string }> = {
  Village: { un: 'un village', le: 'le village' },
  Bourg: { un: 'un bourg', le: 'le bourg' },
  Ville: { un: 'une ville', le: 'la ville' },
  Empire: { un: 'un empire', le: "l'empire" },
};

function tierName(tier: number, article: 'un' | 'le'): string {
  const name = TIERS[tier]!.name;
  return TIER_WORDS[name]?.[article] ?? name.toLowerCase();
}

/** Le jardin, le marché et l'étage au masculin, les autres au féminin. */
const masc = (type: BuildingType | 'floor') => type === 'floor' || OWN[type].startsWith('ton ');

/** Ce qu'un focus finit : debout, prêt (amélioré), réparé, relevé. */
export type DoneHow = 'built' | 'ready' | 'repaired' | 'rebuilt';
/** Ce qu'un focus finira : fini, prêt, réparé, relevé. */
export type WillHow = 'finished' | 'ready' | 'repaired' | 'rebuilt';

const CALAMITY_NAME: Record<CalamityKind, string> = {
  fire: 'La pluie de feu', sand: 'La tempête de sable', quake: 'Le séisme', flood: 'La crue',
};

export const fr = {
  // --- Formats et noms ----------------------------------------------------------------------------
  'fmt.minutes': (m: number) => minutes(m),
  /** dans une rangée de choix, où la place manque (en anglais seulement : ici, le même) */
  'fmt.minutesShort': (m: number) => minutes(m),
  'fmt.rate': (n: number) => rate(n),
  /** une quantité de matière en court : « 950 », « 1,2K », « 12K », « 1,2M » ; `up` pour un prix (short.ts) */
  'fmt.amount': (n: number, up: boolean) => shortNum(n, ',', ['K', 'M', 'Md'], up),
  'name.mat': (m: Material, n: number) => matName(m, n),
  'name.building': (type: BuildingType): string => BUILDINGS[type].name,
  /** le niveau d'un atelier : dans sa fiche, et ce qu'il devient quand on l'améliore */
  'name.level': (n: number) => `Niveau ${n}`,
  'name.tier': (tier: number): string => TIERS[tier]!.name,
  /** un embellissement (EMBELLISH), d'après son nom français */
  'name.embellish': (name: string) => name,
  'name.floor': (n: number) => `Étage ${n}`,
  'name.own': (type: BuildingType | 'floor', floor?: number) => own(type, floor),
  'name.the': (type: BuildingType | 'floor', floor?: number) => the(type, floor),
  'name.a': (type: BuildingType) => a(type),
  'name.calamity': (kind: CalamityKind) => CALAMITY_NAME[kind],

  // --- Gains, états -------------------------------------------------------------------------------
  'gain.charm': 'les maisons à côté gagnent un niveau',
  'gain.charmNow': (n: number) => `${n} ${plural(n, 'maison embellie', 'maisons embellies')} à côté`,
  'gain.residents': (n: number) => `+${n} habitants`,
  'gain.residentsNow': (n: number) => `${n} habitants`,
  'gain.rateSaid': (n: number, m: Material) => `${rate(n).replace('/h', '')} ${matName(m, n)} par heure`,
  /** un jardin qui prend un niveau */
  'gain.garden': 'compte comme un jardin de plus',
  'cost.free': 'gratuit',
  'state.ruin': 'En ruines',
  'state.site': 'En chantier',
  'state.badly': (type: BuildingType) => `Très abîmé${masc(type) ? '' : 'e'}`,
  'state.damaged': (type: BuildingType) => `Abîmé${masc(type) ? '' : 'e'}`,
  'state.ok': 'En bon état',

  // --- Ce qu'un focus a fini, ce qu'il finira -------------------------------------------------------
  'done.floor': (subject: string) => `${subject} est bâti`,
  'done.building': (subject: string, type: BuildingType, how: DoneHow) => {
    const m = masc(type);
    const what = how === 'ready' ? (m ? 'prêt' : 'prête')
      : how === 'repaired' ? (m ? 'réparé' : 'réparée')
        : how === 'rebuilt' ? (m ? 'relevé' : 'relevée')
          : 'debout';
    return `${subject} est ${what}`;
  },
  // Un chantier fini attend sa dernière brique (docs/derniere-brique.md) : la notification, puis la scène.
  'done.brick': (own: string) => `Il manque une brique à ${own}`,
  'done.bricks': (n: number) => `${n} chantiers attendent leur dernière brique`,
  'done.layIt': 'Viens la poser.',
  'finish.focusDone': 'Blocage terminé',
  'finish.lay': 'Pose la dernière brique',
  'finish.hold': 'Maintiens',
  'finish.holdSaid': 'Maintiens pour poser la dernière brique',
  'finish.focusSaid': (n: number) => `${n} minutes de blocage`,
  'done.focus': 'Ton blocage est fini',
  'done.appsOpen': 'Tes applis sont rouvertes.',
  'done.comeSee': 'Viens voir ta cité.',
  'done.calm': 'La calamité s’est éloignée de ta cité.',
  'will.finish': (subject: string, type: BuildingType | 'floor', how: WillHow) => {
    const m = masc(type);
    const what = how === 'ready' ? (m ? 'prêt' : 'prête')
      : how === 'repaired' ? (m ? 'réparé' : 'réparée')
        : how === 'rebuilt' ? (m ? 'relevé' : 'relevée')
          : m ? 'fini' : 'finie';
    return `${subject} sera ${what} pendant ce blocage.`;
  },
  /** toutes les réparations d'un coup (repairAll) */
  'will.repairs': 'Tout sera réparé pendant ce blocage.',

  // --- Le chantier du focus, la pose -------------------------------------------------------------------
  'site.floor': (n: number) => `Étage ${n} en chantier`,
  'site.building': (name: string, how: 'repair' | 'rebuild' | 'site') =>
    `${name} ${how === 'repair' ? 'en réparation' : how === 'rebuild' ? 'se relève' : 'en chantier'}`,
  'place.taken': 'Cet endroit est déjà pris.',
  'place.tower': 'Cette place revient à la tour.',
  'place.outside': 'Hors de la zone où l’on bâtit.',
  'place.street': 'Pas de place ici : touche un des cadres.',
  'place.tapTile': 'Touche un endroit libre',
  /** l'endroit choisi pour un jardin, un marché, une fontaine, une statue : les maisons qui y gagnent un niveau */
  'place.charm': (n: number) => (n > 0 ? `Embellit ${n} ${plural(n, 'maison', 'maisons')} à côté.` : 'Aucune maison à côté.'),
  /** l'endroit choisi pour une maison : le niveau que lui donne ce qui l'entoure */
  'place.home': (level: number) => `Ici, ta maison sera de niveau ${level}.`,
  'place.charmTip': 'Une maison évolue seule quand un jardin, un marché, une fontaine ou une statue est à côté d’elle.',
  'place.topFloor': 'Au sommet de la tour',
  'place.noMaterials': 'Il manque des matériaux.',
  /** ce prix dépasse ce que les ateliers gardent (STORE) : il faut `more` ateliers de plus ; `has` : on en a déjà un */
  'store.need': (type: BuildingType, more: number, has: boolean) =>
    more > 1 ? `Il te faut ${more} ${WORKSHOPS[type] ?? ''} de plus.` : `Il te faut ${a(type)}${has ? ' de plus' : ''}.`,
  /** pour l'oreille, après une matière dont les ateliers sont pleins */
  'store.full': 'plein',
  'place.cannot': 'Impossible de lancer ce chantier maintenant.',
  'place.tip': 'Le blocage bâtit : ton chantier avance tant que tes applis sont bloquées. L’arrêter l’annule.',
  'move.free': 'Gratuit, rien ne se perd.',

  // --- Boutons qui reviennent ---------------------------------------------------------------------
  'action.back': 'Retour',
  'action.close': 'Fermer',
  'action.later': 'Plus tard',
  'action.continue': 'Continuer',
  'action.done': 'C’est fait',
  'action.skip': 'Passer',
  'action.build': 'Bâtir',
  'action.upgrade': 'Améliorer',
  'action.repair': 'Réparer',
  'action.rebuild': 'Relever',
  'action.move': 'Déplacer',
  'action.placeHere': 'Poser ici',
  'action.demolish': 'Détruire',
  'action.keep': 'Garder',
  'demolish.hint': 'Rien n’est rendu, la place redevient libre.',
  /** dessous, la durée seule : celle du chantier (« 25 min ») */
  'action.startFocus': 'Bloquer mes applis',
  /** sous Améliorer, Réparer, Relever : ce que le bouton lance aussi, et pour combien de temps */
  'action.blocksFor': (d: string) => `Bloque tes applis ${d}`,
  'action.stopBuilding': 'Arrêter le chantier',
  /** un blocage sans chantier : celui qui éloigne une calamité */
  'action.stopBlock': 'Arrêter le blocage',
  'action.seeCity': 'Voir ma cité',
  'action.block': 'Bloquer 1 h',
  'action.backToSettings': 'Revenir aux réglages',
  'focus.leftSaid': (d: string) => `encore ${d} de blocage`,
  'focus.ofSaid': (d: string) => `${d} de blocage`,
  'a11y.onOff': (title: string, on: boolean) => `${title}, ${on ? 'allumées' : 'coupées'}`,
  'kit.clearSearch': 'Effacer la recherche',
  'kit.pillSaid': (text: string, d: string) => `${text}, elle frappe dans ${d} d'applis`,

  // --- L'accueil ----------------------------------------------------------------------------------
  'home.cityError': 'Ta cité ne s’affiche pas. Ferme Calamity et rouvre-la.',
  'home.retry': 'Réessayer',
  /** l'accès à l'usage est coupé : rien n'est compté ni bloqué */
  'home.blind': 'Calamity ne voit plus tes applis',
  'home.calmDone': 'Blocage terminé. La calamité s’est éloignée.',
  'home.focusDone': 'Blocage terminé.',
  'home.buildCannot': 'Ce chantier ne peut pas être lancé.',
  'home.noFit': 'Il ne tient pas ici.',
  'home.upgradeCannot': 'Cette amélioration ne peut pas être lancée.',
  /** un chantier arrêté en route est annulé, ses matériaux reviennent */
  'home.stopRefund': ' Tes matériaux te reviennent.',
  /** une réparation arrêtée en route */
  'home.stopZero': (the: string) => ` ${the} repart de zéro.`,
  'home.stopped': 'Blocage arrêté.',
  'hud.recapSaid': (threat: number | null, mats: string, open: boolean) =>
    `${threat == null ? 'Menace inconnue' : `Menace ${threat} sur 100`}, ${mats}. ${open ? 'Fermer le récap de la cité' : 'Voir ce que rapporte ta cité'}`,
  'hud.tierSaid': (name: string, pop: number, next?: number) =>
    `${name}, ${pop}${next != null ? `/${next}` : ''} habitants. Voir les paliers`,
  'hud.away': 'Pendant ton absence',
  'hud.buildSaid': (n: number) => (n > 0 ? `Bâtir, ${n} ${plural(n, 'bâtiment', 'bâtiments')} à réparer` : 'Bâtir'),
  'hud.recenter': 'Recentrer sur la tour',

  // --- Bâtir ----------------------------------------------------------------------------------------
  'build.close': 'Fermer Bâtir',
  'build.center': (name: string) => `${name}, amener au centre`,
  'build.embellish': (now: boolean, floor: number, name: string) =>
    `${now ? 'Cet étage' : `Étage ${floor}`} : ${name.toLowerCase()}`,
  /** sous l'étage, en braise : ce qu'il demande encore à la cité */
  'build.need': (kind: NeedKind, have: number, n: number) => `Il faut ${needWhat(kind, n)}${have > 0 ? `, tu en as ${have}` : ''}`,
  /** sous le bouton qui mène à ce qui manque, dans la fiche de la tour */
  'build.needFor': (n: number) => `Pour l’étage ${n}`,
  /** sous l'étage, à la place de l'embellissement quand il vient avant : l'étage où le rempart recule (`now` : celui-ci) */
  'build.rampart': (now: boolean, floor: number) => (now ? 'Repousse le rempart' : `Étage ${floor} : le rempart recule`),
  /** plus de place pour ce bâtiment ; `floor` : l'étage où le rempart recule (absent : tout le plan est ouvert) */
  'build.noRoom': (floor?: number) => (floor != null ? `Plus de place avant l’étage ${floor}` : 'Plus de place'),
  /** un atelier sans place libre : à la place, celui qu'on a prend un niveau */
  'build.levelSub': (n: number) => `Plus de place : niveau ${n}`,
  'build.floorSaid': (n: number, d: string, gain: string, emb?: string) =>
    `Étage ${n}, ${d} de blocage, ${gain}${emb ? `. ${emb}` : ''}`,
  'build.upSaid': (name: string, sub: string, d: string, gain: string) => `${name}, ${sub}, ${d} de blocage, ${gain}`,
  'build.said': (name: string, d: string, gain: string) => `${name}, ${d} de blocage, ${gain}`,
  'build.atPop': (pop: number) => `à ${pop} habitants`,
  'build.lockedSaid': (name: string, tier: number, how: string) => `${name}, se débloque ${atTier(tier).toLowerCase()}, ${how}`,
  'build.lockedAt': (tier: number) => atTier(tier),

  // --- La fiche d'un bâtiment, l'amélioration, Réparer la cité -------------------------------------------
  'building.durability': (hp: number, max: number) => `Solidité ${hp} sur ${max}`,
  /** sous les quatre belles choses d'une maison : celle qui lui manque, et le niveau qu'elle donnera */
  'building.homeNext': (type: BuildingType, level: number) => `Avec ${a(type)} à côté, elle passe au niveau ${level}.`,
  'building.homeTop': 'Elle a tout ce qu’il lui faut.',
  'building.charmSaid': (type: BuildingType, on: boolean) =>
    `${BUILDINGS[type].name}, ${on ? 'à côté' : `il en manque ${masc(type) ? 'un' : 'une'} à côté`}`,
  'upgrade.lockedTop': (tier: number, pop: number) => `${atTier(tier)}, à ${pop} habitants`,
  'upgrade.top': (type: BuildingType) => `Améliorer ${own(type)}`,
  'upgrade.noMaterials': 'Il manque des matériaux : tes ateliers les produisent.',
  'upgrade.needResidents': 'Il faut plus d’habitants : bâtis des maisons et des étages.',
  'upgrade.cannot': 'Ce bâtiment ne peut pas être amélioré maintenant.',
  /** le premier niveau pris par un atelier */
  'upgrade.levelTip': (type: BuildingType) =>
    `Chaque niveau vaut un ${type === 'garden' ? 'jardin' : 'atelier'} de plus, sans prendre de place.`,
  /** toutes les réparations d'un coup : un choix de Bâtir, et sa fiche */
  'repair.city': 'Réparer la cité',
  'repair.count': (n: number) => `${n} ${plural(n, 'bâtiment touché', 'bâtiments touchés')}`,

  // --- Le focus ------------------------------------------------------------------------------------
  'focus.live': 'Blocage en cours',
  /** « Bloquer 1 h » du présage ou d'une calamité */
  'focus.calm': 'La calamité s’éloigne',
  'focus.until': (hour: string) => ` · jusqu’à ${hour}`,
  'focus.noSite': 'Aucun chantier : ce blocage ne bâtit rien',
  'focus.lockedOne': (app: string) => `${app} bloquée`,
  'focus.lockedTwo': (first: string, second: string) => `${first} et ${second} bloquées`,
  'focus.lockedMany': (n: number) => `${n} ${plural(n, 'appli bloquée', 'applis bloquées')}`,
  'focus.noneLocked': 'Aucune appli bloquée',
  'focus.nothingLocked': 'Rien n’est bloqué',
  'focus.allowUsage': 'Autorise l’accès à l’usage',
  'focus.allowOverlay': 'Autorise la superposition',
  'focus.wait': (app: string) => `${app} attendra`,
  'focus.waitAny': 'Cette appli attendra',
  'focus.reopens': (hour: string, site: boolean) => `Elle rouvre à ${hour}, à la fin du ${site ? 'chantier' : 'blocage'}.`,
  /** sous l'écran de blocage de l'iPhone, qui arrête sans redemander */
  'focus.stopZero': 'Arrêter, c’est repartir de zéro.',
  'focus.stopAsk': 'Arrêter le chantier ?',
  /** arrêter un chantier : il est annulé, rien n'est perdu que le temps */
  'focus.stopRefund': (d: string) => `Tu perds ${d}, tes matériaux te reviennent.`,
  /** arrêter une réparation */
  'focus.stopCost': (the: string, d: string) => `Tu perds ${d}. ${the} repart de zéro.`,
  /** arrêter le blocage qui éloigne la calamité */
  'focus.stopBlockAsk': 'Arrêter le blocage ?',
  'focus.stopCalm': 'La calamité reviendra.',
  'focus.stopYes': 'Arrêter',
  'focus.stopNo': 'Continuer',
  'focus.backSub': (clock: string, site: boolean) => `encore ${clock} de ${site ? 'chantier' : 'blocage'}`,
  'focus.leftOf': (d: string) => `restantes sur ${d}`,

  // --- La calamité --------------------------------------------------------------------------------
  'omen.coming': 'Une calamité approche',
  'omen.lingers': 'La calamité rôde',
  'omen.sub': (d: string, again: boolean) => `Encore ${d} d'applis et elle frappe${again ? ' encore' : ''}.`,
  'omen.tip': 'Le scroll détruit : chaque minute d’applis la rapproche, bloquer tes applis l’éloigne.',
  'omen.turnsAway': "Elle s'éloigne",
  /** avant la limite : bloquer l'arrête en chemin, sans l'écarter pour la soirée */
  'omen.holds': 'Elle n’avance plus',
  'calamity.when': (days: number) => (days <= 0 ? 'Aujourd’hui' : days === 1 ? 'Hier' : `Il y a ${days} jours`),
  'card.hits': (when: string, n: number) => `${when}, ${n} frappes`,
  'card.ruinedSaid': (n: number) => `${n} bâtiment${plural(n, '', 's')} en ruines`,
  'card.damagedSaid': (n: number) => `${n} bâtiment${plural(n, '', 's')} abîmé${plural(n, '', 's')}`,
  'card.lostSaid': (n: number) => `${n} habitant${plural(n, '', 's')} perdu${plural(n, '', 's')}`,
  'card.floorsSaid': (n: number) => `La tour perd ${n} étage${plural(n, '', 's')}`,
  'card.overSaid': (d: string) => `${d} d’applis au-delà de ta limite`,
  'card.held': 'Ta cité a tenu bon.',
  'card.turnsAway': 'Elle s’éloigne',
  'card.turnsAwayRebuild': 'Elle s’éloigne, ta cité se répare',
  'card.rebuild': 'Reconstruire',
  'scene.lightning': 'La foudre frappe ta tour',

  // --- Les paliers ----------------------------------------------------------------------------------
  'fete.title': (pop: number) => `Ta cité fête ses ${pop} habitants`,
  'tier.becomes': (tier: number) => `${capitalize(tierName(tier - 1, 'le'))} devient ${tierName(tier, 'un')}`,
  'tier.cardTitle': (tier: number) => `Ta cité devient ${tierName(tier, 'un')}`,
  'tier.new': 'Nouveau palier',
  'tier.buildA': (type: BuildingType) => `Bâtir ${a(type)}`,
  'tier.newBuilding': 'nouveau bâtiment',
  'tier.tip': 'Les paliers suivent tes habitants : loge-en plus pour atteindre le suivant.',
  'tier.next': (name: string) => `Prochain palier : ${name}`,
  'tiers.title': 'Paliers',
  'tiers.close': 'Fermer les paliers',
  'tiers.popSaid': (pop: number, next?: number) =>
    (next != null ? `${pop} habitants, prochain palier à ${next}` : `${pop} habitants, tous les paliers sont atteints`),
  'tiers.start': 'Le départ',
  'tiers.here': 'tu y es',

  // --- La fiche de la tour : ses embellissements, et l'aperçu de chacun dans la cité ----------------------
  'tower.title': 'La tour',
  'tower.floorsSaid': (n: number, next?: number) =>
    `${n} ${plural(n, 'étage', 'étages')}, ${next != null ? `prochain embellissement à l’étage ${next}` : 'tous les embellissements sont là'}`,
  'tower.hint': 'Touche le prochain pour le voir dans ta cité.',
  'tower.all': 'Ta cité a reçu tous ses embellissements.',
  /** la tour a perdu un étage sous une calamité : ce qu'elle avait donné reste */
  'tower.kept': 'Un étage perdu ne reprend rien à ta cité.',
  /** hidden : son nom ne se dit pas, il reste à découvrir */
  'tower.stepSaid': (name: string, floor: number, state: 'done' | 'next' | 'soon' | 'hidden') => (state === 'hidden'
    ? `Embellissement à découvrir, étage ${floor}`
    : `${name}, étage ${floor}${state === 'done' ? ', déjà dans ta cité' : state === 'next' ? ', le prochain. Voir dans ma cité' : ', celui d’après'}`),
  /** ce que demande l'étage d'un embellissement : celui d'après, puis le prochain, avec où on en est */
  'need.what': (kind: NeedKind, n: number) => needWhat(kind, n),
  'need.progress': (kind: NeedKind, have: number, n: number) => `${needWhat(kind, have)} sur ${n}`,
  /** le bouton doré quand l'étage attend autre chose que lui : bâtir ce type, ou (`up`) donner un niveau à celui qu'on a */
  'need.do': (type: BuildingType, up: boolean) => {
    if (type === 'garden') return up ? 'Améliorer un jardin' : 'Planter un jardin';
    return `Bâtir ${a(type)}`;
  },
  /** sous le nom de l'embellissement, pendant l'aperçu */
  'tower.atFloor': (n: number) => `À l’étage ${n}`,

  // --- Le récap de la cité -------------------------------------------------------------------------------
  'recap.title': 'Ta cité',
  'recap.close': 'Fermer le récap',
  'recap.rateSaid': (n: number) => `${rate(n)} par heure`,
  'recap.stockSaid': (stock: number, cap: number, m: Material) => `${stock} ${matName(m, stock)} sur ${cap}`,
  'recap.matsNote': 'Ça monte tout seul. Plus d’ateliers, plus de réserve.',
  /** les ateliers d'une matière sont pleins : à la place du gain par heure, et la ligne du dessous */
  'recap.full': 'plein',
  'recap.fullNote': 'Quand c’est plein, ça n’avance plus. Lance un chantier.',
  'recap.floorsSaid': (n: number) => `${n} étages`,
  'recap.homesNote': 'Chaque maison et chaque étage en loge.',

  // --- Le premier lancement, Comment ça marche -------------------------------------------------------
  // La promesse (14 déc. 2026). D'abord le concept en une phrase simple, celle de Steven : le geste et ce qu'il
  // rapporte. Puis ce que le scroll provoque, sans l'expliquer : la phrase (de Steven aussi) doit donner envie
  // d'en savoir plus. Version courte choisie par Steven le 14 décembre : sans « ta cité », qui est à l'écran juste
  // derrière, chaque phrase tient sur une ligne. Ailleurs (site, fiche), la phrase reste entière.
  'intro.rule1': 'Bloque tes applis pour bâtir.',
  'intro.rule2': 'Le scroll provoque la calamité.',
  'intro.start': 'Commencer',
  'limit.title': 'Ta limite du jour',
  'limit.sub': 'Le temps d’applis que tu t’accordes chaque jour.',
  'limit.past': 'Au-delà, une calamité approche de ta cité.',
  'how.title': 'Comment ça marche',
  'how.time': 'Le temps donne',
  'how.timeText': 'Ta cité produit, même appli fermée.',
  'how.focus': 'Le blocage bâtit',
  'how.focusText': 'Un chantier avance pendant que tes applis sont bloquées.',
  'how.scroll': 'Le scroll détruit',
  'how.scrollText': 'Au-delà de ta limite, une calamité approche.',

  // --- Réglages ------------------------------------------------------------------------------------
  'settings.title': 'Réglages',
  'settings.close': 'Fermer les réglages',
  'settings.myApps': 'Mes applis',
  'settings.noApps': 'Aucune appli choisie',
  'settings.appsTomorrow': (n: number) => `, ${n} dès demain`,
  'settings.notifsSome': (on: number, all: number) => `${on} sur ${all} allumées`,
  'settings.notifsAll': 'Toutes allumées',
  'settings.notifsNone': 'Toutes coupées',
  'settings.plusSub': 'Les joyaux et le style de ta cité',
  'settings.plusTrial': (date: string) => `Essai jusqu’au ${date}`,
  'settings.plusOn': 'Ouvert',
  'settings.limit': 'Limite du jour',
  'settings.limitTomorrow': (next: string, today: string) => `${next} dès demain. Aujourd’hui, ça reste ${today}.`,
  'settings.permsSub': (n: number) => `${n} sur 3 accordées`,
  'settings.sounds': 'Sons',
  'settings.soundsSub': 'Tes gestes, le vent, les calamités',
  'settings.soundsSaid': (on: boolean) => `Les sons de la cité, ${on ? 'allumés' : 'coupés'}`,
  'settings.music': 'Musique',
  'settings.musicSub': 'Se tait quand tu écoutes la tienne',
  'settings.musicSaid': (on: boolean) => `La musique de la cité, ${on ? 'allumée' : 'coupée'}`,
  'settings.lock': 'Écran verrouillé',
  'settings.lockSub': 'Ta cité en fond, à jour à chaque visite',
  'settings.lockSaid': (on: boolean) => `Ta cité sur l’écran verrouillé, ${on ? 'allumé' : 'coupé'}`,
  'settings.cancelPlus': 'Résilier mon abonnement',
  'settings.inPlay': 'Dans Google Play',
  'settings.howSub': 'Le temps, le blocage, le scroll',
  'settings.feedbackSub': 'Ce qui te plaît, ce qui te gêne',
  'settings.privacySub': 'Ta cité et tes applis restent chez toi',
  'settings.devTools': 'Outils de test',

  // --- Mes applis ----------------------------------------------------------------------------------
  'apps.tracked': (n: number) => `${n} ${plural(n, 'appli suivie', 'applis suivies')}`,
  'apps.week': (d: string) => `${d} cette semaine`,
  'apps.loading': 'Chargement de tes applis…',
  'apps.noGuard': 'La liste des applis arrive avec la prochaine version installée.',
  'apps.noMatch': 'Aucune appli à ce nom.',
  'apps.none': 'Aucune appli trouvée.',
  'apps.sub': 'Elles attirent les calamités. Tu les bloques pour bâtir.',
  'apps.seeMostUsed': 'Voir tes applis les plus utilisées',
  'apps.allowUsage': 'Autorise l’accès à l’usage : elles passeront en tête.',
  'apps.search': 'Chercher une appli',
  'apps.pick': 'Choisir les applis',
  'apps.fromTomorrow': 'Suivie dès demain',
  'apps.untilTonight': 'Suivie jusqu’à ce soir',
  'apps.trackedSaid': ', suivie',
  'apps.count': (n: number, changed: boolean) => (n
    ? `${n} ${plural(n, 'appli suivie', 'applis suivies')}${changed ? ' dès demain' : ''}`
    : `Aucune appli suivie ${changed ? 'dès demain' : 'pour l’instant'}`),

  // --- Autorisations, notifications ----------------------------------------------------------------------
  'perms.title': 'Autorisations',
  'perms.allSet': 'Tout est en place.',
  'perms.need': 'Calamity en a besoin pour compter et bloquer tes applis.',
  'perms.usage': 'Accès à l’usage',
  'perms.usageWhy': 'Pour compter le temps passé sur tes applis. Ça reste sur ton téléphone.',
  'perms.screenTime': 'Temps d’écran',
  'perms.screenTimeWhy': 'Pour compter et bloquer tes applis. Ton temps d’écran reste sur ton iPhone.',
  'perms.overlay': 'Par-dessus les applis',
  'perms.overlayWhy': 'Pour te ramener à ta cité quand une appli est bloquée.',
  'perms.notifs': 'Notifications',
  'perms.notifsWhy': 'Pour les calamités et tes chantiers finis.',
  'perms.allowed': 'Accordée',
  'perms.allow': 'Autoriser',
  'perms.later': 'Tu pourras y revenir dans Réglages',
  'notifs.title': 'Notifications',
  'notifs.refused': 'Notifications refusées',
  'notifs.refusedSub': 'Touche pour les autoriser, sinon rien n’arrive.',
  'notifs.calamities': 'Les calamités',
  'notifs.calamitiesSub': 'Quand une calamité approche, puis quand elle frappe',
  'notifs.signs': 'Les signes',
  'notifs.signsSub': 'Sans bruit, quand quelque chose se lève à l’horizon',
  'notifs.builds': 'Les chantiers finis',
  'notifs.buildsSub': 'Quand un blocage finit, appli fermée',

  // --- Ton avis, Confidentialité -------------------------------------------------------------------
  'feedback.title': 'Ton avis',
  'feedback.thanks': 'Merci ! On lit chaque avis.',
  'feedback.rating': 'Ta note',
  'feedback.scale': '1 : pas pour moi, 5 : j’adore.',
  'feedback.words': 'En quelques mots',
  'feedback.placeholder': 'Ce qui te plaît, ce qui te gêne, ce qui manque',
  'feedback.failed': 'Pas parti. Vérifie ta connexion et réessaie.',
  'feedback.later': 'L’envoi arrive avec la prochaine version.',
  'feedback.sending': 'Envoi…',
  'feedback.send': 'Envoyer',
  'privacy.title': 'Confidentialité',
  'privacy.stays': 'Reste sur ton téléphone',
  'privacy.staysSub': 'Ta cité, tes applis suivies, ton temps d’écran.',
  'privacy.stats': 'Statistiques anonymes',
  'privacy.statsSub': 'Ce que tu fais dans le jeu et les plantages, sans ton nom, pour améliorer Calamity.',
  'privacy.feedback': 'Ton avis ne part que si tu l’envoies.',
  'privacy.readAll': 'Tout lire',

  // --- Calamity+ (en sommeil, PLUS_FOR_SALE) --------------------------------------------------------
  'plus.close': 'Fermer Calamity+',
  'plus.houseTitle': 'Ta première maison est debout',
  'plus.houseSub': 'Avec Calamity+, donne à ta cité ton propre style.',
  'plus.villeSub': 'Donne-lui son cachet avec Calamity+.',
  'plus.settingsTitle': 'Le style de ta cité',
  'plus.settingsSub': 'Tout le jeu reste gratuit. Calamity+ ajoute les joyaux.',
  'plus.perYear': (price: string) => `${price} / an`,
  'plus.perMonth': (price: string) => `${price} / mois`,
  'plus.forLife': (price: string) => `${price} à vie`,
  'plus.termsLifetime': (price: string) => `${price} une seule fois, pour toujours. Pas d’abonnement.`,
  'plus.everyYear': 'par an, renouvelé chaque année',
  'plus.everyMonth': 'par mois, renouvelé chaque mois',
  'plus.cancel': 'Résilie quand tu veux dans Google Play',
  'plus.termsTrial': (date: string, price: string, every: string, cancel: string) =>
    `Gratuit jusqu’au ${date}, puis ${price} ${every}. ${cancel}, même pendant l’essai.`,
  'plus.terms': (price: string, every: string, cancel: string) => `${price} ${every}. ${cancel}.`,
  'plus.active': 'Actif, merci de soutenir Calamity.',
  'plus.lifetimeThanks': 'À vie, merci de soutenir Calamity.',
  'plus.trialUntil': (date: string) => `Essai gratuit jusqu’au ${date}.`,
  'plus.renews': (date: string) => `Renouvelé le ${date}.`,
  'plus.until': (date: string) => `Jusqu’au ${date}, sans renouvellement.`,
  'plus.isOn': 'Calamity+ est ouvert',
  'plus.manage': 'Gérer mon abonnement',
  'plus.subscribe': 'S’abonner',
  'plus.try': (days: number) => `Essayer ${days} jours`,
  'plus.buy': 'Acheter',
  'plus.bilanSaid': (houses: number, floors: number, pop: number) =>
    `Ta cité : ${houses} maisons, ${floors} étages, ${pop} habitants`,
  'plus.workshop': 'L’atelier à joyaux',
  'plus.workshopSub': 'Un bâtiment de plus, qui produit des joyaux',
  'plus.tower': 'Le style de ta tour',
  'plus.towerSub': 'D’autres tours, payées en joyaux',
  'plus.cachet': 'Le cachet de ta cité',
  'plus.cachetSub': 'Bâtiments, jardins, routes et remparts à ton goût',
  'plus.wait': 'Un instant…',
  'plus.thenPerYear': (price: string) => `puis ${price} par an`,
  'plus.loading': 'Chargement des offres…',
  'plus.closed': 'Les achats ne sont pas encore ouverts.',
  'plus.failed': 'Ça n’a pas marché. Vérifie ta connexion et réessaie.',
  'plus.none': 'Aucun achat de Calamity+ sur ce compte Google.',
  'plus.free': 'Continuer gratuitement',
  'plus.restore': 'Restaurer mes achats',
};

export type Strings = typeof fr;
