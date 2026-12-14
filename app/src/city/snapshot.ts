// Ce que Godot doit savoir pour dessiner le royaume : un petit objet JSON, envoyé à chaque changement.
// Godot ne connaît pas les règles : il dessine ce qu'on lui donne (bâtiments, chantiers, ruines,
// étages, ruisseau, taille de l'île) et renvoie les touchers.

import {
  BUILDINGS, BuildingState, BuildingType, CalamityKind, Creek, Done, Kingdom, PlanData, creekOf, doorSide, embellishLevel,
  floorRecord, hpLeft, isDamaged, occupied, planData, zoneRadius,
} from '../rules';
import { focusNum } from '../ui/words';

export interface CityBuilding {
  id: number;
  type: BuildingType;
  i: number;
  j: number;
  /** emprise en cases, le long de i et de j */
  w: number;
  d: number;
  state: BuildingState;
  /** le côté de sa porte, vers la rue ou la place qui le borde (absent : aucune ne le borde, Godot choisit) */
  door?: [number, number];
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
  /** rayon de la zone constructible, en cases : l'île le suit */
  radius: number;
  creek: Creek;
  /** le plan de rues : les cases réservées et les rues à tracer aujourd'hui (rules/plan.ts) */
  plan: PlanData;
  floors: number;
  /** avancée de l'étage en chantier, de 0 à 1, ou null s'il n'y en a pas en file */
  floorSite: number | null;
  /** l'étiquette de l'étage en chantier s'il est en tête de file, sinon null */
  floorTag: string | null;
  /** marches d'EMBELLISH franchies par le record de la tour (0 à EMBELLISH.length) */
  embellish: number;
  buildings: CityBuilding[];
}

const progress = (left: number, total: number) => (total > 0 ? Math.min(1, Math.max(0, 1 - left / total)) : 1);

/**
 * `tags` faux : pas d'étiquette de temps sur le chantier (pendant le focus, le grand chrono suffit).
 * `lift` : le bâtiment qu'on déplace, soulevé de la cité (son fantôme suit le doigt). L'île garde sa taille.
 * `late` : finis par le focus, mais la dernière brique reste à poser (kingdom/late.ts) : un bâtiment est encore dans
 * son échafaudage, l'étage derrière le sien, une réparation garde ses dégâts.
 * `palms` : les bâtiments qui portent la palme des maçons.
 */
export function citySnapshot(
  k: Kingdom, tags = true, lift?: number, late: readonly Done[] = [], palms: readonly number[] = [],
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
  const radius = zoneRadius(k);
  return {
    seed: k.seed,
    radius,
    creek: creekOf(k.seed),
    // Le bâtiment qu'on déplace garde sa rue : le plan ne change pas sous le doigt.
    plan: planData(occupied(k), radius),
    floors,
    floorSite,
    floorTag,
    // L'embellissement de l'étage attend sa brique avec lui.
    embellish: embellishLevel(floorRecord(k) === k.floors ? { ...k, floors, floorsBest: floors } : k),
    buildings: k.buildings.filter((b) => b.id !== lift).map((b) => {
      const { w, d } = BUILDINGS[b.type];
      const out: CityBuilding = { id: b.id, type: b.type, i: b.i, j: b.j, w, d, state: b.state };
      const door = doorSide(b.i, b.j, w, d);
      if (door) out.door = door;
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
