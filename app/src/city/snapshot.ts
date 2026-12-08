// Ce que Godot doit savoir pour dessiner le royaume : un petit objet JSON, envoyé à chaque changement.
// Godot ne connaît pas les règles : il dessine ce qu'on lui donne (bâtiments, chantiers, ruines,
// étages, ruisseau, taille de l'île) et renvoie les touchers.

import {
  BUILDINGS, BuildingState, BuildingType, Creek, Kingdom, creekOf, zoneRadius,
} from '../rules';

export interface CityBuilding {
  id: number;
  type: BuildingType;
  i: number;
  j: number;
  size: number;
  state: BuildingState;
  /** avancée du chantier, de 0 à 1 (chantiers seulement) */
  progress?: number;
}

export interface CitySnapshot {
  seed: number;
  /** rayon de la zone constructible, en cases : l'île le suit */
  radius: number;
  creek: Creek;
  floors: number;
  /** avancée de l'étage en chantier, de 0 à 1, ou null s'il n'y en a pas en file */
  floorSite: number | null;
  buildings: CityBuilding[];
}

const progress = (left: number, total: number) => (total > 0 ? Math.min(1, Math.max(0, 1 - left / total)) : 1);

export function citySnapshot(k: Kingdom): CitySnapshot {
  const siteProgress = new Map<number, number>();
  let floorSite: number | null = null;
  for (const q of k.queue) {
    if (q.kind === 'building') siteProgress.set(q.id, progress(q.minutesLeft, q.minutesTotal));
    else if (floorSite === null) floorSite = progress(q.minutesLeft, q.minutesTotal);
  }
  return {
    seed: k.seed,
    radius: zoneRadius(k),
    creek: creekOf(k.seed),
    floors: k.floors,
    floorSite,
    buildings: k.buildings.map((b) => {
      const out: CityBuilding = { id: b.id, type: b.type, i: b.i, j: b.j, size: BUILDINGS[b.type].size, state: b.state };
      if (b.state === 'site') out.progress = siteProgress.get(b.id) ?? 0;
      return out;
    }),
  };
}
