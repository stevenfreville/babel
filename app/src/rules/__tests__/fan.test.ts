// L'éventail (rules/fan.ts) : le plan en anneaux de parcelles. Ce que le royaume en fait est dans rules.test.ts.
import { describe, expect, it } from 'vitest';
import { BUILDINGS, BUILD_MENU, BuildingType, CELL_M, HOME_YAW, RAMPART_FLOORS } from '../index';
import {
  FanPlaced, FanStanding, HOME_ANGLE, MAX_RINGS, fanBand, fanCenter, fanFits, fanFootprint, fanFromGrid, fanLotCenter, fanLots,
  fanArc, fanLotsNearFirst, fanNearestFree, fanOccupied, fanPlaceError, fanPlan, fanPose, fanRings, fanRuns, fanSpotAt, fanStart, fanWall,
} from '../fan';

const TYPES = Object.keys(BUILDINGS) as BuildingType[];
const ctxOf = (buildings: readonly FanPlaced[], rings: number) => ({ occ: fanOccupied(buildings), rings });

describe('les anneaux de parcelles', () => {
  it('compte 60, 156, 276 puis 432 parcelles, le rempart à 17,7 m puis un anneau de 6,8 m à chaque fois', () => {
    expect([1, 2, 3, 4].map(fanLots)).toEqual([60, 156, 276, 432]);
    expect([1, 2, 3, 4].map((n) => Math.round(fanWall(n) * 10) / 10)).toEqual([17.7, 24.5, 31.3, 38.1]);
  });

  it('donne à chaque parcelle à peu près une case de large, et à chaque îlot de quoi poser une carrière', () => {
    for (let q = 0; q < MAX_RINGS; q++) {
      const band = fanBand(q);
      for (const block of band.blocks) {
        expect(block.lots, `anneau ${q}`).toBeGreaterThanOrEqual(BUILDINGS.quarry.w);
        for (const r of band.rows) {
          expect(block.da * r, `anneau ${q}`).toBeGreaterThan(2);
          expect(block.da * r, `anneau ${q}`).toBeLessThan(2.8);
        }
      }
    }
  });

  it('laisse la bande d’un rayon entre deux îlots : une avenue, 2,2 m ; une ruelle, 1,4 m', () => {
    for (let q = 0; q < 6; q++) {
      const band = fanBand(q);
      band.blocks.forEach((block, s) => {
        const next = band.blocks[(s + 1) % band.blocks.length]!;
        const turn = s + 1 === band.blocks.length ? Math.PI * 2 : 0;
        const gap = (next.a0 + turn - (block.a0 + block.lots * block.da)) * (band.rIn + 2.5);
        expect([1.4, 2.2].some((w) => Math.abs(gap - w) < 1e-6), `anneau ${q}, îlot ${s} : ${gap}`).toBe(true);
      });
    }
  });

  it('ne pose un bâtiment que dans un seul îlot, et un bâtiment de deux rangs depuis le rang du dedans', () => {
    const block = fanBand(0).blocks[0]!;
    expect(fanFits('house', 0, 0)).toBe(true);
    expect(fanFits('sawmill', block.lots - 2, 0)).toBe(true);
    expect(fanFits('sawmill', block.lots - 1, 0), 'à cheval sur un rayon').toBe(false);
    expect(fanFits('villa', 0, 0)).toBe(true);
    expect(fanFits('villa', 0, 1), 'à cheval sur une rue ronde').toBe(false);
    expect(fanFits('quarry', block.lots - 3, 0)).toBe(true);
    expect(fanFits('house', fanBand(0).lots, 0), 'après la dernière part du rang').toBe(false);
    expect(fanFits('house', 0, -1)).toBe(false);
    expect(fanFits('house', 0, 2 * MAX_RINGS)).toBe(false);
    expect(fanFootprint('quarry', 2, 4)).toEqual([[2, 4], [3, 4], [4, 4], [2, 5], [3, 5], [4, 5]]);
  });

  it('retrouve l’emplacement sous le doigt, pour chaque type et chaque parcelle', () => {
    for (const type of TYPES) {
      for (const [i, j] of fanLotsNearFirst(5)) {
        if (!fanFits(type, i, j)) continue;
        const [x, z] = fanCenter(type, i, j);
        expect(fanSpotAt(x, z, type), `${type} en ${i},${j}`).toEqual({ i, j });
      }
    }
  });

  it('pousse l’emprise dans l’îlot quand le doigt est près d’un rayon, et choisit le rang le plus proche sur une rue', () => {
    const band = fanBand(1);
    const block = band.blocks[0]!;
    const at = (r: number, a: number, type: BuildingType) => fanSpotAt(r * Math.cos(a), r * Math.sin(a), type);
    // Sur le rayon lui-même, juste avant le premier îlot : la première part.
    expect(at(band.rows[0], HOME_ANGLE + 0.001, 'sawmill')).toEqual({ i: 0, j: 2 });
    // Sur la dernière part d'un îlot, une carrière recule de deux parts.
    expect(at(band.rows[0], block.a0 + (block.lots - 0.5) * block.da, 'quarry')).toEqual({ i: block.lots - 3, j: 2 });
    // Sur la rue ronde entre le premier et le deuxième anneau : le rang du dehors de l'un, puis le rang du dedans de l'autre.
    expect(at(fanBand(0).street - 0.3, block.a0 + 0.01, 'house')).toEqual({ i: 0, j: 1 });
    expect(at(fanBand(0).street + 0.3, block.a0 + 0.01, 'house')).toEqual({ i: 0, j: 2 });
    // Une villa prend toute la profondeur : le rang du dehors renvoie à celui du dedans.
    expect(at(band.rows[1], block.a0 + 0.01, 'villa')).toEqual({ i: 0, j: 2 });
    expect(at(5, 1, 'house')).toBe('tower');
    expect(at(200, 1, 'house')).toBe('outside');
  });
});

describe('la pose d’un bâtiment sur sa parcelle', () => {
  it('tourne un rang simple vers sa rue : le rang du dedans vers la tour, celui du dehors vers le rempart', () => {
    for (const [i, j] of fanLotsNearFirst(3)) {
      const { pol } = fanPose('house', i, j, 1);
      const [x, z, yaw, , , sgn] = pol;
      // La porte d'un modèle regarde +z ; tourné de `yaw`, elle regarde (sin, cos).
      const out = (Math.sin(yaw) * x + Math.cos(yaw) * z) / Math.hypot(x, z);
      expect(sgn).toBe(j % 2 ? 1 : -1);
      expect(out).toBeCloseTo(sgn, 3);
      const c = fanLotCenter(i, j)!;
      expect(Math.hypot(x - c[0], z - c[1])).toBeLessThan(0.002);
    }
  });

  it('tourne un bâtiment de deux rangs vers la vue d’accueil', () => {
    const toward = [Math.sin(HOME_YAW), Math.cos(HOME_YAW)] as const;
    for (const [i, j] of fanLotsNearFirst(3)) {
      if (!fanFits('villa', i, j)) continue;
      const [, , yaw] = fanPose('villa', i, j, 1).pol;
      expect(Math.sin(yaw) * toward[0] + Math.cos(yaw) * toward[1], `villa en ${i},${j}`).toBeGreaterThanOrEqual(-1e-3);
    }
  });

  it('met la cour d’un atelier à côté de son modèle, d’un côté ou de l’autre selon son numéro', () => {
    const even = fanPose('sawmill', 0, 0, 2), odd = fanPose('sawmill', 0, 0, 3);
    const lot0 = fanLotCenter(0, 0)!, lot1 = fanLotCenter(1, 0)!;
    const near = (p: readonly number[], c: readonly number[]) => Math.hypot(p[0]! - c[0]!, p[1]! - c[1]!) < 0.002;
    expect(near(even.pol, lot0) && near(even.yard!, lot1)).toBe(true);
    expect(near(odd.pol, lot1) && near(odd.yard!, lot0)).toBe(true);
    expect(fanPose('villa', 0, 0, 1).yard).toBeUndefined();
    // Une carrière : le modèle sur deux parts, la cour sur la troisième, toute la profondeur.
    const quarry = fanPose('quarry', 0, 0, 2);
    expect(quarry.yard![4]).toBe(5);
    const [x0, z0, x1, z1] = quarry.box;
    for (const [i, j] of fanFootprint('quarry', 0, 0)) {
      const [x, z] = fanLotCenter(i, j)!;
      expect(x > x0 && x < x1 && z > z0 && z < z1).toBe(true);
    }
  });
});

describe('la zone en anneaux', () => {
  it('ouvre un anneau au départ, puis un de plus à chaque étage de RAMPART_FLOORS', () => {
    expect(RAMPART_FLOORS).toHaveLength(MAX_RINGS - 1);
    expect(fanRings(0, fanStart())).toBe(1);
    expect(fanRings(17, fanStart())).toBe(1);
    expect(fanRings(18, fanStart())).toBe(2);
    expect(fanRings(51, fanStart())).toBe(2);
    expect(fanRings(52, fanStart())).toBe(3);
    expect(fanRings(172, fanStart())).toBe(6);
    expect(fanRings(100_000, fanStart())).toBe(MAX_RINGS);
  });

  it('pose le socle de départ sur des parcelles libres, de part et d’autre de l’avenue de devant', () => {
    const start = fanStart();
    expect(start.map((b) => b.type)).toEqual(['house', 'house', 'sawmill', 'brickworks']);
    expect(fanOccupied(start).size).toBe(6);
    start.forEach((b, n) => {
      const others = start.filter((_, m) => m !== n);
      expect(fanPlaceError(b.type, b.i, b.j, ctxOf(others, 1)), b.type).toBeNull();
    });
    // Les deux maisons bordent l'avenue qui descend vers la vue d'accueil, une de chaque côté.
    const side = start.slice(0, 2).map((b) => {
      const [x, z] = fanCenter(b.type, b.i, b.j);
      return Math.sin(Math.atan2(z, x) - HOME_ANGLE);
    });
    expect(side[0]! * side[1]!).toBeLessThan(0);
    expect(Math.max(...side.map(Math.abs))).toBeLessThan(0.25);
  });

  it('ne grandit pas en se remplissant : pleine, la cité attend la tour, et aucun bâtiment ne reste dehors', () => {
    const city: FanPlaced[] = [...fanStart()];
    const types = ['house', 'house', 'garden', 'sawmill', 'house', 'villa', 'house', 'brickworks', 'quarry', 'villa'] as const;
    // On pose tout ce qui tient dans le premier anneau, jusqu'à ce que plus rien n'y entre.
    for (let n = 0, missed = 0; missed < types.length; n++) {
      const type = types[n % types.length]!;
      const at = fanNearestFree(type, ctxOf(city, fanRings(0, city)));
      if (at) city.push({ type, i: at.i, j: at.j });
      missed = at ? 0 : missed + 1;
    }
    expect(fanRings(0, city)).toBe(1);
    expect(fanOccupied(city).size).toBe(fanLots(1));
    for (const b of city) expect(b.j + BUILDINGS[b.type].d).toBeLessThanOrEqual(2);
    // Aucun chevauchement : autant de parcelles prises que la somme des emprises.
    expect(fanOccupied(city).size).toBe(city.reduce((n, b) => n + BUILDINGS[b.type].w * BUILDINGS[b.type].d, 0));
    // La tour ouvre le deuxième anneau. Et une cité rangée plus loin que sa tour ne le permet garde ses anneaux.
    expect(fanNearestFree('house', ctxOf(city, fanRings(18, city)))?.j).toBe(2);
    expect(fanRings(0, [...city, { type: 'villa', i: 0, j: 4 }])).toBe(3);
  });

  it('refuse une parcelle prise, un rayon, et ce qui est hors du rempart', () => {
    const city = fanStart();
    const ctx = ctxOf(city, 1);
    expect(fanPlaceError('house', city[0]!.i, 0, ctx)).toBe('taken');
    expect(fanPlaceError('house', 1, 0, ctx)).toBeNull();
    expect(fanPlaceError('house', 0, 2, ctx)).toBe('outside');
    expect(fanPlaceError('villa', 1, 1, ctx)).toBe('street');
    expect(fanPlaceError('sawmill', fanBand(0).blocks[1]!.first - 1, 1, ctx)).toBe('street');
    // Le fleuve n'est pas un refus : il recule avec le rempart (creek.test.ts). Tout ce qui est ouvert et libre se bâtit.
    for (const rings of [3, 6, MAX_RINGS]) {
      for (const [i, j] of fanLotsNearFirst(rings)) expect(fanPlaceError('house', i, j, ctxOf([], rings))).toBeNull();
    }
  });
});

describe('l’écran de pose', () => {
  it('donne la part d’anneau d’une emprise : son milieu est celui de l’emprise', () => {
    for (const type of ['house', 'sawmill', 'villa', 'quarry'] as const) {
      for (const [i, j] of fanLotsNearFirst(3)) {
        if (!fanFits(type, i, j)) continue;
        const [r0, r1, a0, a1] = fanArc(type, i, j);
        const [x, z] = fanCenter(type, i, j);
        expect(r1 - r0).toBe(BUILDINGS[type].d * 2.5);
        expect(Math.hypot(x - ((r0 + r1) / 2) * Math.cos((a0 + a1) / 2), z - ((r0 + r1) / 2) * Math.sin((a0 + a1) / 2))).toBeLessThan(0.002);
        expect(fanPose(type, i, j, 1).arc).toEqual([r0, r1, a0, a1]);
      }
    }
  });

  it('montre toutes les parcelles libres pour une maison, et seulement celles où une villa tient', () => {
    const city = fanStart();
    const ctx = ctxOf(city, 1);
    const lots = (type: BuildingType) => fanRuns(type, ctx).reduce((n, run) => n + run[4], 0);
    expect(lots('house')).toBe(60 - 6);
    // Une villa prend deux parts sur les deux rangs : devant, le socle ne lui laisse que deux parts côte à côte par îlot.
    expect(lots('villa')).toBe(4 * 10 + 2 * 4);
    expect(lots('quarry')).toBe(4 * 10);
    // Une suite ne passe jamais un rayon : au plus les parts d'un îlot.
    for (const run of fanRuns('house', ctx)) expect(run[4]).toBeLessThanOrEqual(5);
    // Plus aucune place dans une cité pleine.
    const full = fanLotsNearFirst(1).map(([i, j]) => ({ type: 'house' as const, i, j }));
    expect(fanRuns('house', ctxOf(full, 1))).toEqual([]);
  });
});

// Une cité du quadrillage, en cases (la tour en 0, 0), telle que les règles d'avant le 14 décembre la donnaient :
// le socle de départ, puis 70 bâtiments posés au plus près de la tour (graine 7). Une lettre par type, puis i, j.
const GRID_TYPES: Record<string, BuildingType> = {
  h: 'house', s: 'sawmill', b: 'brickworks', g: 'garden', H: 'brickHouse', v: 'villa', q: 'quarry', p: 'palace',
};
const GRID_CITY = (
  'h-1,4 h4,-1 s-4,3 b3,-3 h-1,-4 h1,-4 g-4,-1 s4,1 H-4,1 v1,4 h-3,-3 b3,3 q3,4 p-3,4 h-2,-4 h2,-4 g-4,-2 s4,-2 ' +
  'H-4,2 v3,-5 h4,2 b1,-5 q-5,-5 p-5,4 h-4,-3 h-1,-5 g-5,-1 s1,-7 H5,-1 v7,1 h-5,1 b7,-1 q1,7 p-2,7 h-1,5 ' +
  'h-2,-5 g-5,-2 s-2,-7 H-5,2 v7,-3 h5,2 b3,-7 q6,7 p7,3 h-5,-3 h5,-3 g-5,3 s1,-8 H5,3 v-8,1 h5,-4 b-4,-7 q6,-8 ' +
  'p-4,7 h5,-5 h-7,-1 g-7,-2 s7,-4 H-7,-3 v-8,3 h-1,-8 b-3,-8 q1,10 p-7,7 h-7,-4 h-8,-1 g4,7 s3,-8 H-8,-2 v10,1 ' +
  'h-8,-3 b7,-6 q-3,10 p10,-2'
).split(' ').map((word, n) => {
  const [i, j] = word.slice(1).split(',').map(Number);
  return { id: n + 1, type: GRID_TYPES[word[0]!]!, i: i!, j: j! };
});

describe('ranger une cité du quadrillage sur les parcelles', () => {
  const centerOf = (b: FanPlaced) =>
    [(b.i + (BUILDINGS[b.type].w - 1) / 2) * CELL_M, (b.j + (BUILDINGS[b.type].d - 1) / 2) * CELL_M] as const;

  it('garde le socle de départ au bord de la place', () => {
    const base = GRID_CITY.slice(0, 4);
    const to = fanFromGrid(base);
    expect(to.size).toBe(4);
    const city = base.map((b) => ({ ...b, ...to.get(b.id)! }));
    expect(fanOccupied(city).size).toBe(6);
    for (const b of city) expect(b.j).toBe(0);
    expect(fanRings(0, city)).toBe(1);
  });

  it('pose chaque bâtiment près de là où il était, sans chevauchement, et toujours le même résultat', () => {
    expect(GRID_CITY).toHaveLength(74);
    const to = fanFromGrid(GRID_CITY);
    expect(to.size).toBe(GRID_CITY.length);
    const city = GRID_CITY.map((b) => ({ ...b, ...to.get(b.id)! }));
    for (const b of city) expect(fanFits(b.type, b.i, b.j), `${b.type} ${b.id}`).toBe(true);
    expect(fanOccupied(city).size).toBe(city.reduce((n, b) => n + BUILDINGS[b.type].w * BUILDINGS[b.type].d, 0));
    const moved = GRID_CITY.map((b, n) => {
      const [x, z] = centerOf(b);
      const [fx, fz] = fanCenter(b.type, city[n]!.i, city[n]!.j);
      return Math.hypot(fx - x, fz - z);
    });
    // La cité se resserre, mais personne ne traverse la ville : en moyenne moins d'une case et demie, jamais plus de cinq.
    expect(moved.reduce((a, b) => a + b, 0) / moved.length).toBeLessThan(1.5 * CELL_M);
    expect(Math.max(...moved)).toBeLessThan(5 * CELL_M);
    expect([...fanFromGrid(GRID_CITY)]).toEqual([...to]);
    // La cité rangée tient dans ses anneaux, et il reste de la place pour bâtir.
    const rings = fanRings(0, city);
    for (const t of BUILD_MENU) expect(fanNearestFree(t, ctxOf(city, rings))).not.toBeNull();
  });
});

describe('les rues de l’éventail', () => {
  const standing = (list: readonly FanPlaced[]): FanStanding[] => list.map((b, n) => ({ ...b, id: n + 1, sound: true }));

  it('trace les trois avenues jusqu’à leur porte dès le départ, et une rue quand un bâtiment la borde', () => {
    const start = fanPlan(standing(fanStart()), 1);
    expect(start.exits).toHaveLength(3);
    expect(start.exits[0]).toBeCloseTo(HOME_ANGLE, 9);
    expect(start.wall).toBeCloseTo(17.7, 6);
    const reach = (plan: typeof start, cls: number) => Math.max(...plan.edges.filter((e) => e[5] === cls).map((e) => Math.hypot(e[2], e[3])));
    expect(reach(start, 2)).toBeGreaterThan(start.wall);
    for (const e of start.edges.filter((e) => e[5] < 2)) expect(Math.hypot(e[0], e[1]), 'aucune rue hors du rempart').toBeLessThan(start.wall);
    // Une maison au rang du dehors, loin du socle : sa rue ronde apparaît, reliée à la place.
    const far = fanBand(0).blocks[3]!.first + 2;
    const later = fanPlan(standing([...fanStart(), { type: 'house', i: far, j: 1 }]), 1);
    expect(later.edges.filter((e) => e[5] === 1).length).toBeGreaterThan(start.edges.filter((e) => e[5] === 1).length);
    // Toute rue tracée est reliée à la place par des rues tracées.
    const id = (x: number, z: number) => `${Math.round(x * 100)},${Math.round(z * 100)}`;
    const next = new Map<string, string[]>();
    for (const [ax, az, bx, bz] of later.edges) {
      next.set(id(ax, az), [...(next.get(id(ax, az)) ?? []), id(bx, bz)]);
      next.set(id(bx, bz), [...(next.get(id(bx, bz)) ?? []), id(ax, az)]);
    }
    const seen = new Set<string>();
    let todo = later.edges.flatMap(([ax, az]) => (Math.hypot(ax, az) <= 10 ? [id(ax, az)] : []));
    while (todo.length) {
      const n = todo.pop()!;
      if (seen.has(n)) continue;
      seen.add(n);
      todo = todo.concat(next.get(n) ?? []);
    }
    expect(seen.size).toBe(next.size);
  });

  it('dresse un mur entre deux maisons voisines intactes, et sème des champs sur le dernier anneau, loin des maisons', () => {
    const row: FanStanding[] = [0, 1, 2].map((i) => ({ id: i + 1, type: 'house', i, j: 3, sound: i < 2 }));
    const plan = fanPlan(row, 2);
    expect(plan.walls).toHaveLength(1);
    expect(plan.fields.length).toBeGreaterThan(40);
    for (const [x, z] of plan.fields) {
      expect(Math.hypot(x, z)).toBeGreaterThan(fanBand(1).rIn);
      for (const b of row) {
        const c = fanLotCenter(b.i, b.j)!;
        expect(Math.hypot(x - c[0], z - c[1])).toBeGreaterThan(2.6);
      }
    }
    expect(fanPlan(standing(fanStart()), 1).fields).toHaveLength(0);
  });
});
