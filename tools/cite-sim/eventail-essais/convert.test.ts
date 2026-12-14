// Range des cités simulées sur le quadrillage avec les règles de l'éventail (app/src/rules/fan.ts), au format que lit
// la copie de rendu. FAN_IN : dossier des cités ; FAN_NAMES : noms séparés par des virgules ; sortie : regles-<nom>.json
import { it } from 'vitest';
import { readFileSync, writeFileSync } from 'node:fs';
import { BUILDINGS, BuildingType, creekOf } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules';
import { HOME_ANGLE, fanArc, fanBand, fanCenter, fanFromGrid, fanLotsNearFirst, fanOccupied, fanPlaceError, fanPlan, fanPose, fanRings, fanRuns, fanWall } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules/fan';

it('convertit', () => {
  const dir = process.env.FAN_IN!;
  const log: string[] = [];
  for (const name of process.env.FAN_NAMES!.split(',')) {
    const src = JSON.parse(readFileSync(`${dir}/carre-rond-${name}.json`, 'utf8'));
    const list = src.buildings as { id: number; type: BuildingType; i: number; j: number; state: string; hp?: number; door?: unknown }[];
    const to = fanFromGrid(list);
    const city = list.map((b) => ({ ...b, ...to.get(b.id)! }));
    const tier = city.some((b) => b.type === 'quarry' || b.type === 'palace') ? 3 : city.some((b) => b.type === 'villa') ? 2 : 1;
    const rings = fanRings(tier, city);
    const plan = fanPlan(city.map((b) => ({ ...b, sound: b.state === 'built' && b.hp === undefined })), rings);
    // L'écran de pose : où ce type peut aller, et l'emplacement sous le doigt (devant, un peu à droite).
    const type = (process.env.FAN_POSE ?? 'house') as BuildingType;
    const ctx = { occ: fanOccupied(city), rings };
    const aim = [fanBand(0).rows[1] * Math.cos(HOME_ANGLE - 0.3), fanBand(0).rows[1] * Math.sin(HOME_ANGLE - 0.3)];
    let spot: { i: number; j: number; far: number } | undefined;
    for (const [i, j] of fanLotsNearFirst(rings)) {
      if (fanPlaceError(type, i, j, ctx) !== null) continue;
      const [x, z] = fanCenter(type, i, j);
      const far = Math.hypot(x - aim[0]!, z - aim[1]!);
      if (!spot || far < spot.far) spot = { i, j, far };
    }
    const pose = spot && {
      type, w: BUILDINGS[type].w, d: BUILDINGS[type].d, runs: fanRuns(type, ctx), arc: fanArc(type, spot.i, spot.j),
      pol: fanPose(type, spot.i, spot.j, 0).pol.slice(0, 3),
    };
    const out = {
      ...src,
      pose,
      // Le fleuve recule avec le rempart : il faut lui donner son rayon.
      creek: creekOf(src.seed, fanWall(rings)),
      radius: Math.round(fanWall(rings) / 2.5 - 0.78),
      plan: { name: 'eventail', plaza: 'round', plazaCells: [], ...plan },
      buildings: city.map((b) => {
        const pose = fanPose(b.type, b.i, b.j, b.id);
        // FAN_ADDR : i et j sont la parcelle, comme l'appli les enverra ; sinon une case approchée, comme dans l'essai.
        const o: Record<string, unknown> = process.env.FAN_ADDR ? { ...b, ...pose } : { ...b, ...pose, lot: [b.i, b.j], i: Math.round(pose.pol[0] / 2.5), j: Math.round(pose.pol[1] / 2.5) };
        delete o.door;
        return o;
      }),
    };
    writeFileSync(`${dir}/${process.env.FAN_PREFIX ?? 'regles'}-${name}.json`, JSON.stringify(out));
    log.push(`${name} : ${city.length} bâtiments, ${rings} anneaux, rempart ${plan.wall} m, ${plan.edges.length} bouts de rue, ${plan.walls.length} murs, ${plan.fields.length} champs`);
  }
  writeFileSync(`${dir}/../fan/out.txt`, log.join('\n'));
});
