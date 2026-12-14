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
 * maximum 160 et 60). Rien à ramasser pour autant : un stock plein ne se vide qu'en lançant un chantier.
 * Simulé sur Léa, Thomas et Sophie : les paliers et la tour gardent leur rythme.
 */
export const STORE: Record<Material, number> = { wood: 200, brick: 100, marble: 100 };

/**
 * Un atelier s'améliore sur place (Steven, 14 décembre : on ne démolit rien) : chaque niveau lui fait produire et
 * garder autant qu'un atelier de plus, sur la même parcelle. C'est la sortie d'une cité pleine : la briqueterie de
 * départ peut toujours prendre un niveau, donc la tour n'est jamais bloquée pour de bon. Un niveau coûte LEVEL_PRICE
 * fois un atelier neuf, en matériaux et en blocage : tant qu'il reste une place, bâtir un atelier de plus vaut mieux
 * (au même prix, plus personne n'en bâtirait un deuxième). Pas de niveau maximum.
 */
export const LEVEL_PRICE = 2;

/** Ordre d'affichage dans Bâtir. Les bâtiments qu'on n'obtient qu'en améliorant n'y sont pas. */
export const BUILD_MENU: readonly BuildingType[] = ['house', 'sawmill', 'brickworks', 'garden', 'villa', 'quarry'];

/** Paliers du royaume : habitants pour l'atteindre. Ils débloquent des bâtiments ; la place, c'est la tour qui la donne. */
export const TIERS = [
  { name: 'Village', pop: 0 },
  { name: 'Bourg', pop: 100 },
  { name: 'Ville', pop: 250 },
  { name: 'Empire', pop: 500 },
] as const;

/**
 * La tour pousse le rempart (Steven, 14 décembre) : la cité part avec un anneau de parcelles (fan.ts), et chaque
 * étage de cette liste en ouvre un de plus, pour de bon (le record de la tour, comme les embellissements). Plus rien
 * d'autre n'en ouvre : ni les paliers, ni une cité pleine. Les cinq premiers sont les étages où une cité qui alterne
 * tour et maisons en ouvrait d'elle-même avec l'ancienne règle (pleine à 85 %) : simulée, elle ne manque jamais de
 * place. Une cité tout en maisons, elle, doit monter sa tour pour s'étendre. Personne ne démolit : faute de place,
 * un atelier prend un niveau (LEVEL_PRICE). Onze seuils, pour les douze anneaux du plan (MAX_RINGS).
 */
export const RAMPART_FLOORS = [18, 52, 88, 132, 172, 215, 260, 310, 365, 425, 490] as const;

/**
 * Une cité du quadrillage qu'on range sur les parcelles (fanFromGrid) prend assez d'anneaux pour ne pas les remplir
 * à plus de cette part. C'était la règle de la zone avant RAMPART_FLOORS ; elle ne sert plus qu'à ce rangement.
 */
export const ZONE_MAX_FILL = 0.85;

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

/**
 * Le royaume de départ. Ses quatre bâtiments (deux maisons, une scierie, une briqueterie : fanStart, dans fan.ts)
 * forment le socle : ils ne tombent jamais. Le stock paie un bâtiment de chaque (maison, scierie, briqueterie,
 * jardin) et le premier étage, 2 h 25 de chantiers avant d'attendre (Steven, 14 décembre ; avant : 50 bois et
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
