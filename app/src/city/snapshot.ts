// Ce que Godot doit savoir pour dessiner le royaume : un petit objet JSON, envoyé à chaque changement.
// Godot ne connaît pas les règles : il dessine ce qu'on lui donne (bâtiments, chantiers, ruines,
// étages, ruisseau, taille de l'île) et renvoie les touchers. Il ne connaît pas non plus le plan en éventail
// (rules/fan.ts) : chaque bâtiment arrive avec sa place en mètres et sa part d'anneau.

import {
  BUILDINGS, BuildingState, BuildingType, CELL_M, CalamityKind, Creek, Done, FanPlan, FanPose, Kingdom, creekOf,
  embellishLevel, fanPlan, fanPose, fanWall, floorRecord, hpLeft, isDamaged, levelOf, zoneRings,
} from '../rules';
import { focusNum } from '../ui/words';

export interface CityBuilding {
  id: number;
  type: BuildingType;
  /** sa parcelle d'origine : Godot la renvoie quand on le touche */
  i: number;
  j: number;
  /** emprise en parcelles, le long du rang et en profondeur */
  w: number;
  d: number;
  state: BuildingState;
  /** où va son modèle : x, z (m), lacet, rayon de son rang, courbure, sens de la porte (fanPose) */
  pol: FanPose['pol'];
  /** la cour d'un atelier, à côté du modèle : x, z, lacet, largeur, fond */
  yard?: FanPose['yard'];
  /** sa part d'anneau : du rayon r0 à r1, de l'angle a0 à a1 */
  arc: FanPose['arc'];
  /** la boîte droite qui tient cette part d'anneau : x0, z0, x1, z1 */
  box: FanPose['box'];
  /** le niveau d'un atelier, s'il dépasse 1 : Godot lui donne le modèle de ce niveau (KingdomView._level_mesh) */
  lvl?: number;
  /** avancée du chantier, de 0 à 1 (chantiers seulement) */
  progress?: number;
  /** l'étiquette au-dessus du chantier en tête de file : « 30 min sur 1 h » */
  tag?: string;
  /** abîmé par une calamité : les points de solidité qu'il lui reste, sur `hpMax` (absents s'il est intact) */
  hp?: number;
  hpMax?: number;
  /** une ruine : la calamité qui l'a abattue, dont elle garde la trace */
  struck?: CalamityKind;
  /** tout neuf : la palme des maçons sur le toit, jusqu'au lendemain (kingdom/finished.ts) */
  palm?: true;
}

export interface CitySnapshot {
  seed: number;
  /** rayon de la cité, en pas de 2,5 m, juste en deçà du rempart : l'île et la vue de pose le suivent */
  radius: number;
  /** le fleuve, un simple fond : toujours derrière le rempart, il recule quand la cité grandit (creekOf) */
  creek: Creek;
  /** le plan : les rues à tracer aujourd'hui, le rayon du rempart, les murs mitoyens et les champs (fanPlan) */
  plan: FanPlan;
  floors: number;
  /** avancée de l'étage en chantier, de 0 à 1, ou null s'il n'y en a pas en file */
  floorSite: number | null;
  /** l'étiquette de l'étage en chantier s'il est en tête de file, sinon null */
  floorTag: string | null;
  /** marches d'EMBELLISH franchies par le record de la tour (0 à EMBELLISH.length) */
  embellish: number;
  buildings: CityBuilding[];
}

/** Du dernier pas de la cité au milieu du rempart, en pas de 2,5 m (Rampart.MARGIN dans Godot). */
const WALL_MARGIN = 0.78;

const progress = (left: number, total: number) => (total > 0 ? Math.min(1, Math.max(0, 1 - left / total)) : 1);

/**
 * `tags` faux : pas d'étiquette de temps sur le chantier (pendant le focus, le grand chrono suffit).
 * `lift` : le bâtiment qu'on déplace, soulevé de la cité (son fantôme suit le doigt). L'île garde sa taille.
 * `late` : finis par le focus, mais la dernière brique reste à poser (kingdom/late.ts) : un bâtiment est encore dans
 * son échafaudage, l'étage derrière le sien, une réparation garde ses dégâts.
 * `palms` : les bâtiments qui portent la palme des maçons.
 * `embellish` : un aperçu depuis la fiche de la tour, la cité telle qu'elle sera à cette marche d'EMBELLISH.
 */
export function citySnapshot(
  k: Kingdom, tags = true, lift?: number, late: readonly Done[] = [], palms: readonly number[] = [], embellish?: number,
): CitySnapshot {
  const siteProgress = new Map<number, number>();
  let floorSite: number | null = null;
  for (const q of k.queue) {
    if (q.kind === 'building') siteProgress.set(q.id, progress(q.minutesLeft, q.minutesTotal));
    else if (floorSite === null) floorSite = progress(q.minutesLeft, q.minutesTotal);
  }
  const lateFloors = late.filter((d) => d.kind === 'floor' && d.floors <= k.floors).length;
  const floors = k.floors - lateFloors;
  if (lateFloors) floorSite = 1;
  const lateBuildings = new Map(late.flatMap((d) => (d.kind === 'building' ? [[d.id, d] as const] : [])));
  // Une seule étiquette, sur le chantier en tête de file : c'est le seul que le focus fait avancer,
  // donc le seul qui peut être à moitié fait. Plusieurs étiquettes se chevauchaient.
  const head = k.queue[0];
  // Le sablier et le nombre de minutes seul, « 19 » (Steven, 8 décembre).
  const headTag = head && tags ? focusNum(head.minutesLeft) : null;
  const floorTag = head?.kind === 'floor' ? headTag : null;
  const tagId = head?.kind === 'building' ? head.id : null;
  // Ce que l'étage donne à la cité attend sa dernière brique avec lui : l'embellissement, et le rempart qui recule.
  const shown = floorRecord(k) === k.floors ? { ...k, floors, floorsBest: floors } : k;
  const rings = zoneRings(shown);
  return {
    seed: k.seed,
    radius: Math.round(fanWall(rings) / CELL_M - WALL_MARGIN),
    // Le fleuve reste un fond : il recule avec le rempart, qui ne le touche jamais.
    creek: creekOf(k.seed, fanWall(rings)),
    // Le bâtiment qu'on déplace garde sa rue : le plan ne change pas sous le doigt.
    plan: fanPlan(k.buildings.map((b) => ({ id: b.id, type: b.type, i: b.i, j: b.j, sound: b.state === 'built' && !isDamaged(b) })), rings),
    floors,
    floorSite,
    floorTag,
    embellish: embellish ?? embellishLevel(shown),
    buildings: k.buildings.filter((b) => b.id !== lift).map((b) => {
      const { w, d } = BUILDINGS[b.type];
      const out: CityBuilding = { id: b.id, type: b.type, i: b.i, j: b.j, w, d, state: b.state, ...fanPose(b.type, b.i, b.j, b.id) };
      // Un atelier en chantier a déjà le niveau qu'il prend (startUpgrade) : Godot bâtit son nouveau modèle.
      if (levelOf(b) > 1) out.lvl = levelOf(b);
      if (b.state === 'site') out.progress = siteProgress.get(b.id) ?? 0;
      // Une réparation en tête de file a aussi son étiquette : le bâtiment reste debout pendant les travaux.
      if (b.id === tagId && headTag) out.tag = headTag;
      if (isDamaged(b)) {
        out.hp = hpLeft(b);
        out.hpMax = BUILDINGS[b.type].hp;
      }
      if (b.state === 'ruin' && b.struck) out.struck = b.struck;
      const waits = b.state === 'built' ? lateBuildings.get(b.id) : undefined;
      if (waits?.repair) {
        // Les dégâts d'avant ne sont plus notés : à moitié abîmé, ce que montre un bâtiment en réparation.
        out.hpMax = 2;
        out.hp = 1;
      } else if (waits) {
        out.state = 'site';
        out.progress = 1;
        delete out.hp;
        delete out.hpMax;
      } else if (b.state === 'built' && palms.includes(b.id)) out.palm = true;
      return out;
    }),
  };
}
