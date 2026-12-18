// Les chiffres du jeu, au même endroit pour les régler facilement.
// Ils viennent de docs/temps-ecran.md (section « Rythme ») et sont vérifiés par
// tools/rythme-sim.py et par les tests de rythme (rules/__tests__/rythme.test.ts).

export type Material = 'wood' | 'brick' | 'marble';
export const MATERIALS: readonly Material[] = ['wood', 'brick', 'marble'];
export type Cost = Partial<Record<Material, number>>;

export type BuildingType = 'house' | 'sawmill' | 'brickworks' | 'garden' | 'market' | 'fountain' | 'quarry' | 'statue';

export interface BuildingDef {
  name: string;
  cost: Cost;
  /** minutes de focus pour le bâtir */
  focusMin: number;
  /** habitants logés */
  pop: number;
  /** revenu passif */
  makes?: { material: Material; perHour: number };
  /** palier minimum (index dans TIERS) */
  tier: number;
  /** solidité : les points qu'il perd sous les coups des calamités avant de tomber en ruines */
  hp: number;
  /**
   * Emprise en pas de 0,6 m (STEP_M, streets.ts) : `w` le long de la façade, `d` en profondeur. Tout tient dans une
   * parcelle de 8 sur 6 ; plus large (la carrière), il en prend deux.
   */
  w: number;
  d: number;
  /** Un atelier : le côté du carré que prend son modèle, en pas ; le reste de son emprise est sa cour. */
  core?: number;
  /** Les calamités ne le touchent jamais (le jardin). */
  spared?: boolean;
}

export const BUILDINGS: Record<BuildingType, BuildingDef> = {
  // Une maison loge de plus en plus de monde à mesure qu'elle évolue : HOME_POP (`pop` : celle qu'on vient de bâtir).
  house: { name: 'Maison', cost: { wood: 40 }, focusMin: 25, pop: 5, tier: 0, hp: 2, w: 7, d: 6 },
  sawmill: { name: 'Scierie', cost: { wood: 40 }, focusMin: 25, pop: 0, makes: { material: 'wood', perHour: 3 }, tier: 0, hp: 2, w: 8, d: 4, core: 4 },
  brickworks: { name: 'Briqueterie', cost: { wood: 60 }, focusMin: 45, pop: 0, makes: { material: 'brick', perHour: 2 }, tier: 0, hp: 3, w: 8, d: 4, core: 4 },
  garden: { name: 'Jardin', cost: { wood: 40 }, focusMin: 45, pop: 0, tier: 0, hp: 1, w: 6, d: 6, spared: true },
  market: { name: 'Marché', cost: { wood: 80, brick: 40 }, focusMin: 90, pop: 0, tier: 1, hp: 3, w: 7, d: 4 },
  fountain: { name: 'Fontaine', cost: { brick: 100 }, focusMin: 120, pop: 0, tier: 2, hp: 3, w: 5, d: 5 },
  quarry: { name: 'Carrière de marbre', cost: { wood: 80, brick: 60 }, focusMin: 60, pop: 0, makes: { material: 'marble', perHour: 1 }, tier: 3, hp: 4, w: 12, d: 7, core: 7 },
  statue: { name: 'Statue', cost: { marble: 60 }, focusMin: 180, pop: 0, tier: 3, hp: 4, w: 4, d: 4 },
};

/**
 * Les maisons évoluent seules (Steven, 16 décembre, docs/temps-ecran.md) : on ne les améliore plus. Une maison gagne un
 * niveau par belle chose DIFFÉRENTE debout à moins de CHARM_REACH mètres d'elle (de milieu à milieu) ; deux jardins ne
 * comptent que pour un. Si la belle chose tombe ou part, la maison redescend. Simulé sur un an (tools/logis/rythme.py).
 */
export const CHARMS: readonly BuildingType[] = ['garden', 'market', 'fountain', 'statue'];
/**
 * Une vingtaine de parcelles autour d'elle (streets.ts) : à 11 m, il fallait une belle chose pour deux maisons, trop de
 * décoration pour trop peu (Steven, 18 décembre). Les paliers ont été relevés pour garder le rythme (TIERS).
 */
export const CHARM_REACH = 17;
/** Habitants d'une maison, du niveau 1 (rien autour) au niveau 5 (les quatre belles choses). */
export const HOME_POP: readonly number[] = [5, 10, 20, 35, 60];

/** L'atelier qui produit chaque matière. */
export const WORKSHOP: Record<Material, BuildingType> = { wood: 'sawmill', brick: 'brickworks', marble: 'quarry' };

/**
 * Les ateliers stockent (Steven, 14 décembre) : chaque atelier debout garde tant de sa matière. Quand ils sont
 * pleins, la production attend ; un stock déjà au-dessus n'est jamais coupé. Un prix plus gros que ce que les
 * ateliers peuvent garder demande un atelier de plus : les étages coûtent 10 briques de plus à chaque fois, donc
 * la tour demande une briqueterie de plus tous les 10 étages. Le bois et le marbre ne bloquent rien (prix
 * maximum 160 et 60). Rien à ramasser pour autant : un stock plein ne se vide qu'en lançant un chantier.
 * Simulé sur Léa, Thomas et Sophie : les paliers et la tour gardent leur rythme.
 */
export const STORE: Record<Material, number> = { wood: 200, brick: 100, marble: 100 };

/**
 * Un atelier s'améliore sur place (Steven, 14 décembre) : chaque niveau lui fait produire et garder autant qu'un
 * atelier de plus, sans prendre de place. C'est la sortie d'une cité pleine, avec la démolition : la briqueterie de
 * départ peut toujours prendre un niveau, donc la tour n'est jamais bloquée pour de bon. Un niveau coûte LEVEL_PRICE
 * fois un atelier neuf, en matériaux et en blocage : tant qu'il reste une place, bâtir un atelier de plus vaut mieux
 * (au même prix, plus personne n'en bâtirait un deuxième). Pas de niveau maximum.
 */
export const LEVEL_PRICE = 2;

/**
 * Les bâtiments qui prennent des niveaux sur place : les ateliers, et le jardin (16 décembre), qui compte alors comme
 * autant de jardins. Une cité pleine peut donc toujours donner les jardins qu'un étage demande.
 */
export function hasLevels(type: BuildingType): boolean {
  return BUILDINGS[type].makes != null || type === 'garden';
}

/** Ordre d'affichage dans Bâtir. */
export const BUILD_MENU: readonly BuildingType[] = ['house', 'garden', 'market', 'fountain', 'statue', 'sawmill', 'brickworks', 'quarry'];

/** Paliers du royaume : habitants pour l'atteindre. Ils débloquent des bâtiments ; la place, c'est la tour qui la donne. */
export const TIERS = [
  { name: 'Village', pop: 0 },
  { name: 'Bourg', pop: 100 },
  { name: 'Ville', pop: 300 },
  { name: 'Empire', pop: 700 },
] as const;

/**
 * La tour pousse le rempart (Steven, 14 décembre) : il part à 26 m de la tour (wallAt, streets.ts), et chaque étage
 * de cette liste le recule de 6,8 m, pour de bon (le record de la tour, comme les embellissements). Plus rien d'autre ne
 * le pousse. Les étages s'allongent sans plafond : qui bloque peu n'en fait qu'une douzaine en un an, donc les premiers
 * reculs viennent tôt (16 décembre, avant : 18, 52, 88, 132, 172...). Une cité pleine attend la tour, démolit une petite
 * maison pour une belle chose, ou donne un niveau à un atelier (LEVEL_PRICE).
 */
export const RAMPART_FLOORS = [12, 24, 38, 55, 75, 100, 130, 165, 205, 250, 300] as const;

/** Chaque étage loge des habitants. */
export const FLOOR_POP = 5;
/**
 * Ce qu'un étage demande à la cité avant de se bâtir (Steven, 16 décembre) : la verdure demande des jardins, les âges
 * des maisons de plus en plus belles. `home` compte toutes les maisons, `fineHome` celles de niveau FINE_HOME ou plus (deux
 * belles choses autour) ; un niveau de jardin vaut un jardin de plus.
 */
export type NeedKind = 'garden' | 'home' | 'fineHome';
export const FINE_HOME = 3;
export interface Need { kind: NeedKind; count: number }
export interface EmbellishDef { floor: number; name: string; need?: Need }

/**
 * Le désert reverdit et la cité change d'âge avec la tour (Steven, 16 décembre, art/progression/recompenses) : on part
 * d'une terre morte, et chaque marche s'obtient en atteignant son étage, pour toute la cité d'un coup. Elle ne se perd
 * plus (record de la tour). `need` : ce que demande cet étage-là, les autres restent libres (floorNeed, kingdom.ts).
 * Simulé sur Léa, Thomas et Sophie : personne ne reste coincé, et qui bâtit aussi sa ville perd au plus un étage par
 * an. Godot reçoit le nombre de marches franchies (CitySnapshot.embellish) et garde le même ordre (KingdomView.EMB_*).
 */
export const EMBELLISH = [
  { floor: 1, name: 'Le fleuve revient' },
  { floor: 3, name: 'L’herbe pousse', need: { kind: 'garden', count: 1 } },
  { floor: 7, name: 'L’âge du cuivre', need: { kind: 'home', count: 8 } },
  { floor: 12, name: 'Le canal', need: { kind: 'garden', count: 2 } },
  { floor: 16, name: 'Les champs', need: { kind: 'garden', count: 3 } },
  { floor: 22, name: 'L’âge du lapis', need: { kind: 'fineHome', count: 10 } },
  { floor: 30, name: 'Les vergers', need: { kind: 'garden', count: 5 } },
  { floor: 45, name: 'La forêt', need: { kind: 'garden', count: 7 } },
  { floor: 60, name: 'L’âge d’or', need: { kind: 'fineHome', count: 25 } },
  { floor: 80, name: 'Les collines vertes', need: { kind: 'garden', count: 10 } },
  { floor: 100, name: 'Les jardins suspendus', need: { kind: 'garden', count: 14 } },
] as const satisfies readonly EmbellishDef[];

/** Prix et focus de l'étage n (le premier est l'étage 1). */
export function floorSpec(n: number): { cost: Cost; focusMin: number } {
  return { cost: { brick: 20 + 10 * n }, focusMin: 30 + 5 * n };
}

/** Les réparations qui rejoignent la file d'elles-mêmes pendant un blocage, au plus à la fois. */
export const REPAIRS_AHEAD = 3;
/**
 * Réparer : aucun matériau, seulement du focus, selon les points de solidité perdus. Relever une ruine
 * (tous ses points perdus) demande cette part du focus qu'il a fallu pour le bâtir ; un point, sa part.
 */
export const REBUILD_FOCUS = 0.5;

/**
 * Dégâts : 1 bâtiment touché par tranche de DAMAGE_PER habitants (au moins 1, au plus DAMAGE_CAP), fois le niveau.
 * Chaque coup retire 1 point de solidité au niveau 1, de 1 à 2 au niveau 2, de 1 à 3 au niveau 3 et au-delà.
 * Un bâtiment abîmé loge et produit moitié moins ; à 0 point, il tombe en ruines.
 */
// 75 et 10 avec la solidité (8 déc.) : un coup n'abat plus tout de suite, il en faut plus pour le même enjeu.
// Avant : 150 et 4, quand chaque coup mettait en ruines.
export const DAMAGE_PER = 75;
export const DAMAGE_CAP = 10;
/**
 * Un soir ne touche jamais plus que cette part des bâtiments de la cité, toutes frappes comprises (Steven, 17 décembre) : une
 * fois atteinte, les frappes suivantes ne s'acharnent que sur ceux déjà touchés. Sans ça, un mauvais soir à la troisième
 * frappe abîmait les deux tiers d'une cité d'un mois, et coûtait la journée du lendemain en réparations.
 */
export const NIGHT_SHARE = 1 / 3;
/** Le plus de points qu'un seul coup peut retirer. */
export const HIT_MAX = 3;
/** Ce que loge et produit un bâtiment abîmé. */
export const DAMAGED_SHARE = 0.5;
/** À partir de ce niveau, la tour perd aussi son dernier étage. */
export const FLOOR_LOSS_LEVEL = 3;

/**
 * Le royaume de départ. Ses quatre bâtiments (deux maisons, une scierie, une briqueterie : townStart, streets.ts)
 * forment le socle : ils ne tombent jamais, et ne se démolissent pas. Le stock paie trois ou quatre petits chantiers et
 * le premier étage, plus de deux heures de blocage avant d'attendre (Steven, 14 décembre ; avant : 50 bois et
 * 20 briques, une maison puis plus rien). Simulé : Bourg au même jour, la tour un ou deux étages plus haut,
 * Empire 3 à 4 jours plus tard (le bot met plus dans la tour, un peu moins dans les habitants).
 */
export const START = {
  res: { wood: 160, brick: 30, marble: 0 } as Record<Material, number>,
};

/** Le scroll : seuils en minutes d'applis suivies dans la journée (pas en minutes d'horloge). */
export const MENACE = {
  /** part de la limite où le ciel commence à s'assombrir, et où une ombre naît à l'horizon */
  skyDark: 0.5,
  /** part de la limite où la calamité approche (notification silencieuse) */
  omen: 0.75,
  /** minutes au-delà de la limite avant la calamité de niveau 1 */
  firstCalamityAfter: 10,
  /** puis une calamité d'un niveau de plus toutes les N minutes */
  calamityEvery: 30,
  /** le bouton « Bloquer 1 h » */
  blockMinutes: 60,
} as const;

/**
 * Les calamités (docs/calamites.md) : une par soir, tirée au hasard (calamityOfDay), jamais la même que la
 * veille. Le type ne change que la mise en scène. Dès FLOOR_LOSS_LEVEL, la foudre s'y ajoute et vise la tour.
 */
export const CALAMITY_KINDS = ['fire', 'sand', 'quake', 'flood'] as const;
export type CalamityKind = (typeof CALAMITY_KINDS)[number];
