// Les chiffres du jeu, au même endroit pour les régler facilement.
// Ils viennent de docs/temps-ecran.md (section « Rythme ») et sont vérifiés par
// tools/rythme-sim.py et par les tests de rythme (rules/__tests__/rythme.test.ts).

export type Material = 'wood' | 'brick' | 'marble';
export const MATERIALS: readonly Material[] = ['wood', 'brick', 'marble'];
export type Cost = Partial<Record<Material, number>>;

export type BuildingType = 'house' | 'sawmill' | 'brickworks' | 'garden' | 'brickHouse' | 'villa' | 'quarry' | 'palace';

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
   * Emprise en cases : `w` le long de i, `d` le long de j, posée depuis son coin (i, j). Jamais tournée ;
   * une amélioration garde l'emprise de ce qu'elle améliore.
   */
  w: number;
  d: number;
  /**
   * Ne se construit pas : on l'obtient en améliorant ce bâtiment, sur place.
   * L'amélioration coûte la différence de prix et de focus entre les deux.
   */
  upgradeOf?: BuildingType;
  /** Les calamités ne le touchent jamais (le jardin : il ne loge personne, il embellit). */
  spared?: boolean;
}

export const BUILDINGS: Record<BuildingType, BuildingDef> = {
  house: { name: 'Maison', cost: { wood: 40 }, focusMin: 25, pop: 5, tier: 0, hp: 2, w: 1, d: 1 },
  sawmill: { name: 'Scierie', cost: { wood: 40 }, focusMin: 25, pop: 0, makes: { material: 'wood', perHour: 3 }, tier: 0, hp: 2, w: 2, d: 1 },
  brickworks: { name: 'Briqueterie', cost: { wood: 60 }, focusMin: 45, pop: 0, makes: { material: 'brick', perHour: 2 }, tier: 0, hp: 3, w: 2, d: 1 },
  // Un petit chantier pour embellir (simulations de cités, 9 déc.) : une case, ne loge personne, ne tombe jamais.
  garden: { name: 'Jardin', cost: { wood: 20 }, focusMin: 15, pop: 0, tier: 0, hp: 1, w: 1, d: 1, spared: true },
  brickHouse: { name: 'Maison de brique', cost: { wood: 40, brick: 30 }, focusMin: 45, pop: 12, tier: 1, hp: 3, w: 1, d: 1, upgradeOf: 'house' },
  villa: { name: 'Villa', cost: { wood: 100, brick: 80 }, focusMin: 90, pop: 30, tier: 2, hp: 3, w: 2, d: 2 },
  quarry: { name: 'Carrière de marbre', cost: { wood: 80, brick: 60 }, focusMin: 60, pop: 0, makes: { material: 'marble', perHour: 1 }, tier: 3, hp: 4, w: 3, d: 2 },
  palace: { name: 'Palais de marbre', cost: { brick: 100, marble: 60 }, focusMin: 120, pop: 60, tier: 3, hp: 4, w: 2, d: 2, upgradeOf: 'villa' },
};

/** Ce que devient un bâtiment quand on l'améliore (Maison → Maison de brique, Villa → Palais). */
export const UPGRADE: Partial<Record<BuildingType, BuildingType>> = Object.fromEntries(
  (Object.keys(BUILDINGS) as BuildingType[]).filter((t) => BUILDINGS[t].upgradeOf).map((t) => [BUILDINGS[t].upgradeOf!, t]),
);

/** L'atelier qui produit chaque matière. */
export const WORKSHOP: Record<Material, BuildingType> = { wood: 'sawmill', brick: 'brickworks', marble: 'quarry' };

/**
 * Les ateliers stockent (Steven, 14 décembre) : chaque atelier debout garde tant de sa matière. Quand ils sont
 * pleins, la production attend ; un stock déjà au-dessus n'est jamais coupé. Un prix plus gros que ce que les
 * ateliers peuvent garder demande un atelier de plus : les étages coûtent 10 briques de plus à chaque fois, donc
 * la tour demande une briqueterie de plus tous les 10 étages. Le bois et le marbre ne bloquent rien (prix
 * maximum 100 et 60). Rien à ramasser pour autant : un stock plein ne se vide qu'en lançant un chantier.
 * Simulé sur Léa, Thomas et Sophie : les paliers et la tour gardent leur rythme.
 */
export const STORE: Record<Material, number> = { wood: 200, brick: 100, marble: 100 };

/** Ordre d'affichage dans Bâtir. Les bâtiments qu'on n'obtient qu'en améliorant n'y sont pas. */
export const BUILD_MENU: readonly BuildingType[] = ['house', 'sawmill', 'brickworks', 'garden', 'villa', 'quarry'];

/** Paliers du royaume : habitants pour l'atteindre, rayon de la zone constructible (en cases). */
export const TIERS = [
  { name: 'Village', pop: 0, radius: 5 },
  { name: 'Bourg', pop: 100, radius: 7 },
  { name: 'Ville', pop: 250, radius: 9 },
  { name: 'Empire', pop: 500, radius: 11 },
] as const;

/**
 * La zone grandit aussi d'elle-même pour que les bâtiments ne couvrent jamais plus que cette part des cases où l'on
 * peut bâtir (hors place, rues et fleuve). 0,6 de toute la zone avant le plan de rues ; 0,85 depuis (14 déc.) : les
 * rues donnent déjà de l'air, et les maisons se touchent en îlots.
 */
export const ZONE_MAX_FILL = 0.85;
/** La tour occupe les cases de -TOWER_HALF à +TOWER_HALF autour du centre. */
export const TOWER_HALF = 2;

/** Chaque étage loge des habitants. */
export const FLOOR_POP = 5;
/**
 * La cité s'embellit avec la tour (art/progression/embellissements, choisi le 9 décembre) : chaque marche
 * s'obtient en atteignant son étage, pour toute la ville d'un coup, et ne se perd plus (record de la tour).
 * Rien que du décor : aucune règle n'en dépend. Godot reçoit le nombre de marches franchies (CitySnapshot.embellish)
 * et garde le même ordre (KingdomView.EMB_*).
 */
export const EMBELLISH = [
  { floor: 3, name: 'Bordures de pierre' },
  { floor: 6, name: 'Fanions sur le rempart' },
  { floor: 10, name: 'Rues pavées' },
  { floor: 15, name: 'Fontaine sur la place' },
  { floor: 20, name: 'Braseros dans les rues' },
  { floor: 30, name: 'Rempart de pierre' },
  { floor: 45, name: 'Avenues et cyprès' },
  { floor: 60, name: 'Bannières sur la tour' },
  { floor: 80, name: 'Place de marbre' },
  { floor: 100, name: 'Coupoles dorées' },
] as const;

/** Prix et focus de l'étage n (le premier est l'étage 1). */
export function floorSpec(n: number): { cost: Cost; focusMin: number } {
  return { cost: { brick: 20 + 10 * n }, focusMin: 30 + 5 * n };
}

/** Chantiers en file, au plus. */
export const QUEUE_MAX = 3;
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
/** Le plus de points qu'un seul coup peut retirer. */
export const HIT_MAX = 3;
/** Ce que loge et produit un bâtiment abîmé. */
export const DAMAGED_SHARE = 0.5;
/** À partir de ce niveau, la tour perd aussi son dernier étage. */
export const FLOOR_LOSS_LEVEL = 3;

/** Le royaume de départ. Ces quatre bâtiments forment le socle : ils ne tombent jamais. */
export const START = {
  res: { wood: 50, brick: 20, marble: 0 } as Record<Material, number>,
  base: [
    // Au bord de la place, qui reste libre. Vus depuis l'accueil : une maison au bord de chacune des deux avenues
    // de devant, la porte sur l'avenue ; la scierie à gauche, la briqueterie à droite, tournées vers la place.
    // Entre les deux avenues, face au joueur, le sable reste libre : c'est là qu'il bâtit d'abord, et trois cases
    // sur deux (i de 1 à 3, j de 4 à 5) y attendent une carrière. Toujours sur une case du plan et hors du fleuve
    // (tests dans rules.test.ts).
    { type: 'house', i: -1, j: 4 },
    { type: 'house', i: 4, j: -1 },
    { type: 'sawmill', i: -4, j: 3 },
    { type: 'brickworks', i: 3, j: -3 },
  ] as { type: BuildingType; i: number; j: number }[],
};

/** Durées de focus proposées, en minutes. */
export const FOCUS_DURATIONS = [25, 60, 120] as const;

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
