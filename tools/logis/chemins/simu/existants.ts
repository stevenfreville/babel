// Les deux plans déjà faits dans le jeu : les anneaux (jusqu'au 16 décembre) et les quartiers (aujourd'hui).
import { RAMPART_FLOORS, type BuildingType } from '../../../../app/src/rules/defs';
import { townFree, townOccupied, townPlan, townPose, wallAt, type Placed } from './quartiers-defs';
import * as fan from './anneaux';
import { BUILDINGS as LOTS } from './anneaux-defs';
import { type Edge, type Plan, type Pose, type Rect, nearest } from './geo';

export const ringsOf = (floors: number) => 1 + RAMPART_FLOORS.filter((f) => floors >= f).length;
const ringsAt = (wall: number) => Math.round((wall - wallAt(1)) / (wallAt(2) - wallAt(1))) + 1;
type Put = Pose & { at: Placed };

export function quartiers(seed: number): Plan {
  const built: Put[] = [];
  const places = (type: BuildingType, wall: number): Pose[] => townFree(type, { seed, occ: townOccupied(built.map((b) => b.at)), rings: ringsAt(wall) })
    .map((p): Put => {
      const t = townPose(seed, type, p.i, p.j);
      return { type, rect: t.rect, pol: t.pol, yard: t.yard, at: { type, i: p.i, j: p.j } };
    });
  return {
    built, places,
    near: (type, x, z, wall, within) => nearest(places(type, wall), x, z, within, () => 0),
    add: (p) => void built.push(p as Put),
    edges: (wall) => townPlan(seed, built.map((b) => b.at), ringsAt(wall)).edges as Edge[],
  };
}

/** Les anneaux d'avant : leur rempart n'est pas le même, on garde leurs rangs jusqu'au rempart d'aujourd'hui. */
export function anneaux(): Plan {
  const built: Put[] = [];
  const bands = (wall: number) => { let n = 1; while (fan.fanWall(n + 1) <= wall + 0.6) n++; return n; };
  const places = (type: BuildingType, wall: number): Pose[] => {
    const occ = fan.fanOccupied(built.map((b) => b.at)), rings = bands(wall), out: Put[] = [];
    for (const [i, j] of fan.fanLotsNearFirst(rings)) {
      if (fan.fanPlaceError(type, i, j, { occ, rings }) !== null) continue;
      const t = fan.fanPose(type, i, j, i + j), [x, z] = fan.fanCenter(type, i, j), { w, d } = LOTS[type];
      const rect: Rect = [x, z, t.pol[2], w * 2.5 - 0.25, d * 2.5 - 0.3];
      out.push({ type, rect, pol: t.pol, yard: t.yard, at: { type, i, j } });
    }
    return out;
  };
  return {
    built, places,
    near: (type, x, z, wall, within) => nearest(places(type, wall), x, z, within, () => 0),
    add: (p) => void built.push(p as Put),
    edges: (wall) => fan.fanPlan(built.map((b, id) => ({ ...b.at, id, sound: true })), bands(wall)).edges as Edge[],
  };
}
