// La ville en rues rondes, bordées de parcelles (rules/streets.ts) : des emplacements vrais (ni sur la place, ni sur une rue, ni sur le rempart,
// ni les uns sur les autres), une porte sur la rue pour chacun, un plan qui ne bouge pas quand le rempart recule, et tout
// ce que Godot dessine d'après lui.

import { describe, expect, it } from 'vitest';
import {
  BUILDINGS, BuildingType, CHARM_REACH, MAX_RINGS, Placed, STEP_M, TownContext, TownPose, newKingdom, rng, townCenter, townFree,
  townFrom, townLot, townNearestFree, townOutline, townPick, townPlaceError, townPlan, townPose, townRings, wallAt,
} from '../index';

const SEEDS = [1, 7, 42, 104_729, 20_261_207, 1_850_214_507];
const TYPES = Object.keys(BUILDINGS) as BuildingType[];
type Rect = TownPose['rect'];

/** Les quatre coins d'une emprise. */
function corners([x, z, yaw, w, d]: Rect): [number, number][] {
  const c = Math.cos(yaw), s = Math.sin(yaw);
  return ([[-1, -1], [1, -1], [1, 1], [-1, 1]] as const).map(([a, b]) => [x + (c * a * w + s * b * d) / 2, z + (-s * a * w + c * b * d) / 2]);
}

/** Deux rectangles tournés se touchent-ils ? `slack` : ce qu'on laisse passer, en mètres. */
function overlap(a: Rect, b: Rect, slack = 0.02): boolean {
  const A = corners(a), B = corners(b);
  for (const yaw of [a[2], a[2] + Math.PI / 2, b[2], b[2] + Math.PI / 2]) {
    const on = (p: [number, number]) => p[0] * Math.cos(yaw) - p[1] * Math.sin(yaw);
    const [a0, a1, b0, b1] = [Math.min(...A.map(on)), Math.max(...A.map(on)), Math.min(...B.map(on)), Math.max(...B.map(on))];
    if (a1 - slack <= b0 || b1 - slack <= a0) return false;
  }
  return true;
}

/** La distance d'un point à un bout de rue. */
function off(x: number, z: number, [ax, az, bx, bz]: readonly number[]): number {
  const dx = bx! - ax!, dz = bz! - az!;
  const u = Math.max(0, Math.min(1, ((x - ax!) * dx + (z - az!) * dz) / (dx * dx + dz * dz)));
  return Math.hypot(x - ax! - dx * u, z - az! - dz * u);
}

/** Une ville au hasard : des bâtiments de tous les types, posés n'importe où. */
function scatter(seed: number, rings: number, n: number): Placed[] {
  const r = rng(seed + 99);
  const placed: Placed[] = [];
  for (let k = 0; k < n; k++) {
    const type = TYPES[Math.floor(r() * TYPES.length)]!;
    const free = townFree(type, { seed, placed, rings });
    const at = free[Math.floor(r() * free.length)];
    if (at) placed.push({ type, i: at.i, j: at.j });
  }
  return placed;
}

describe('les emplacements', () => {
  it('restent entre la place et le rempart', () => {
    for (const seed of SEEDS) {
      for (const rings of [1, 3]) {
        for (const type of TYPES) {
          const free = townFree(type, { seed, placed: [], rings });
          expect(free.length, `${type}, graine ${seed}`).toBeGreaterThan(0);
          for (const p of free.filter((_, n) => n % 17 === 0)) {
            const { rect, box } = townPose(seed, type, p.i, p.j);
            expect([rect[3], rect[4]]).toEqual([BUILDINGS[type].w * STEP_M, BUILDINGS[type].d * STEP_M]);
            for (const [x, z] of corners(rect)) {
              const r = Math.hypot(x, z);
              expect(r, `${type}, graine ${seed}`).toBeGreaterThan(9.5);
              expect(r, `${type}, graine ${seed}`).toBeLessThan(wallAt(rings) - 1);
              expect(x).toBeGreaterThan(box[0] - 0.01);
              expect(x).toBeLessThan(box[2] + 0.01);
              expect(z).toBeGreaterThan(box[1] - 0.01);
              expect(z).toBeLessThan(box[3] + 0.01);
            }
          }
        }
      }
    }
  });

  it('ne se chevauchent jamais, et ne mordent sur aucune rue tracée', () => {
    for (const seed of SEEDS) {
      const put = scatter(seed, 3, 90);
      const rects = put.map((b) => townPose(seed, b.type, b.i, b.j).rect);
      for (let a = 0; a < rects.length; a++) for (let b = 0; b < a; b++) expect(overlap(rects[a]!, rects[b]!), `graine ${seed}`).toBe(false);
      for (const [ax, az, bx, bz, half] of townPlan(seed, put, 3).edges) {
        const yaw = Math.atan2(-(bz - az), bx - ax);
        const road: Rect = [(ax + bx) / 2, (az + bz) / 2, yaw, Math.hypot(bx - ax, bz - az), half * 2];
        for (const r of rects) expect(overlap(road, r), `graine ${seed}, rue ${ax},${az}`).toBe(false);
      }
    }
  });

  it('chaque porte donne sur une rue tracée, ou sur la place', () => {
    for (const seed of SEEDS) {
      const put = scatter(seed, 3, 90);
      const { edges } = townPlan(seed, put, 3);
      for (const b of put) {
        const { rect } = townPose(seed, b.type, b.i, b.j);
        const step = rect[4] / 2 + 0.3;
        const x = rect[0] + Math.sin(rect[2]) * step, z = rect[1] + Math.cos(rect[2]) * step;
        const far = Math.min(Math.hypot(x, z) - 9.5, ...edges.map((e) => off(x, z, e) - e[4]));
        expect(far, `${b.type}, graine ${seed}`).toBeLessThan(0.9);
      }
    }
  });

  it('ce qui tient à côté d’un voisin y tient toujours, quel que soit l’ordre de la pose', () => {
    for (const seed of SEEDS) {
      const put = scatter(seed, 2, 60);
      const bad = put.filter((b) => townPlaceError(b.type, b.i, b.j, { seed, placed: put.filter((o) => o !== b), rings: 2 }) !== null);
      expect(bad, `graine ${seed}`).toEqual([]);
    }
  });

  it('ne bougent pas quand le rempart recule : ceux d’avant restent, d’autres s’ajoutent', () => {
    for (const seed of SEEDS.slice(0, 3)) {
      const key = (rings: number) => new Map(townFree('house', { seed, placed: [], rings }).map((p) => [`${p.i},${p.j}`, [p.x, p.z]]));
      let before = key(1);
      for (let rings = 2; rings <= MAX_RINGS; rings++) {
        const now = key(rings);
        expect(now.size).toBeGreaterThan(before.size);
        for (const [k, at] of before) expect(now.get(k)).toEqual(at);
        before = now;
      }
    }
  });

  it('il en tient une trentaine au départ, et au moins vingt de plus à chaque recul', () => {
    const rooms = SEEDS.map((seed) => [1, 2, 3, 4].map((rings) => {
      const placed: Placed[] = [...newKingdom(0, seed).buildings];
      for (let at = townNearestFree('house', { seed, placed, rings }); at; at = townNearestFree('house', { seed, placed, rings })) {
        placed.push({ type: 'house', ...at });
      }
      return placed.length;
    }));
    for (const [a, b, c, d] of rooms as [number, number, number, number][]) {
      expect(a).toBeGreaterThan(25);
      expect(b - a).toBeGreaterThan(19);
      expect(c - b).toBeGreaterThan(19);
      expect(d - c).toBeGreaterThan(19);
    }
  });

  it('sont les mêmes pour tous : une parcelle par bâtiment, quel que soit son type ; la carrière en prend deux', () => {
    for (const seed of SEEDS) {
      const ctx: TownContext = { seed, placed: [], rings: 2 };
      const keys = (type: BuildingType, c = ctx) => townFree(type, c).map((p) => `${p.i},${p.j}`).sort();
      const all = keys('house');
      for (const type of TYPES) if (type !== 'quarry') expect(keys(type), type).toEqual(all);
      for (const type of TYPES) {
        const at = townFree(type, ctx)[3]!;
        const left = keys('house', { ...ctx, placed: [{ type, i: at.i, j: at.j }] });
        if (type !== 'quarry') expect(left).toEqual(all.filter((k) => k !== `${at.i},${at.j}`));
        else {
          expect(left).not.toContain(`${at.i},${at.j}`);
          expect(left).not.toContain(`${at.i},${at.j + 1}`);
          // Un peu plus profonde, elle gêne au plus deux parcelles derrière elle.
          expect(all.length - left.length).toBeLessThanOrEqual(4);
        }
      }
    }
  });

  it('une carrière trouve sa place dans le premier rempart, même avec une dizaine de maisons au plus près', () => {
    for (let seed = 1; seed <= 60; seed++) {
      const placed: Placed[] = [...newKingdom(0, seed).buildings];
      while (placed.length < 14) placed.push({ type: 'house', ...townNearestFree('house', { seed, placed, rings: 1 })! });
      expect(townNearestFree('quarry', { seed, placed, rings: 1 }), `graine ${seed}`).not.toBeNull();
    }
  });

  it('une belle chose a toujours quelques parcelles autour d’elle, et souvent une dizaine', () => {
    for (const seed of SEEDS) {
      const all = townFree('house', { seed, placed: [], rings: 4 });
      const near = townFree('garden', { seed, placed: [], rings: 2 })
        .map((a) => all.filter((b) => (a.i !== b.i || a.j !== b.j) && Math.hypot(a.x - b.x, a.z - b.z) < CHARM_REACH).length).sort((a, b) => a - b);
      expect(near[0]).toBeGreaterThanOrEqual(2);
      expect(near[near.length >> 1]).toBeGreaterThanOrEqual(8);
    }
  });

  it('un atelier a son modèle d’un côté de son emprise et sa cour de l’autre, sans trou', () => {
    for (const seed of SEEDS) {
      for (const type of ['sawmill', 'brickworks', 'quarry'] as const) {
        const at = townNearestFree(type, { seed, placed: [], rings: 1 })!;
        const { rect, pol, yard } = townPose(seed, type, at.i, at.j);
        const core = BUILDINGS[type].core! * STEP_M;
        expect(yard![3] + core).toBeCloseTo(rect[3]);
        const model: Rect = [pol[0], pol[1], pol[2], core, core];
        expect(overlap(model, yard!)).toBe(false);
        for (const r of [model, yard!]) for (const [x, z] of corners(r)) {
          const dx = x - rect[0], dz = z - rect[1];
          expect(Math.abs(dx * Math.cos(rect[2]) - dz * Math.sin(rect[2]))).toBeLessThan(rect[3] / 2 + 0.01);
          expect(Math.abs(dx * Math.sin(rect[2]) + dz * Math.cos(rect[2]))).toBeLessThan(rect[4] / 2 + 0.01);
        }
      }
    }
  });
});

describe('le doigt', () => {
  it('trouve une place libre près de lui, ou dit pourquoi il n’y en a pas', () => {
    for (const seed of SEEDS) {
      const ctx: TownContext = { seed, placed: scatter(seed, 1, 12), rings: 1 };
      const r = rng(seed);
      for (let n = 0; n < 200; n++) {
        const a = r() * Math.PI * 2, far = r() * 34;
        const x = far * Math.cos(a), z = far * Math.sin(a);
        const at = townPick('house', x, z, ctx);
        if (at.err === null) {
          const [cx, cz] = townCenter(seed, 'house', at.i, at.j)!;
          expect(Math.hypot(cx - x, cz - z)).toBeLessThan(6);
          expect(townPlaceError('house', at.i, at.j, ctx)).toBe(null);
        } else if (far < 7) expect(at.err).toBe('tower');
        else if (far > 30) expect(at.err).toBe('outside');
      }
    }
  });

  it('derrière le rempart, presque partout où l’on touche, il y a une place', () => {
    for (const seed of SEEDS) {
      const r = rng(seed + 5);
      let missed = 0;
      for (let n = 0; n < 300; n++) {
        const a = r() * Math.PI * 2, far = 12 + r() * 24;
        if (townPick('house', far * Math.cos(a), far * Math.sin(a), { seed, placed: [], rings: 3 }).err !== null) missed++;
      }
      expect(missed, `graine ${seed}`).toBeLessThan(18);
    }
  });

  it('n’importe où sur une parcelle libre, c’est elle qu’il prend, au même endroit', () => {
    for (const seed of SEEDS) {
      const ctx: TownContext = { seed, placed: [], rings: 2 };
      for (const p of townFree('house', ctx)) {
        const [x, z, yaw, w, d] = townLot(seed, 'house', p.i, p.j)!;
        for (const [u, v] of [[0, 0], [-0.45, -0.45], [0.45, 0.45], [0.45, -0.45]] as const) {
          const gx = x + Math.cos(yaw) * w * u + Math.sin(yaw) * d * v, gz = z - Math.sin(yaw) * w * u + Math.cos(yaw) * d * v;
          expect(townPick('statue', gx, gz, ctx)).toEqual({ i: p.i, j: p.j, err: null });
        }
      }
    }
  });
});

describe('ranger une ville venue d’ailleurs', () => {
  it('garde tout le monde, même trop nombreux pour la tour : le rempart recule ce qu’il faut', () => {
    for (const seed of SEEDS.slice(0, 3)) {
      const r = rng(seed);
      const old = Array.from({ length: 160 }, (_, n) => {
        const a = r() * Math.PI * 2, far = 12 + r() * 30;
        return { id: n + 1, type: TYPES[n % TYPES.length]!, at: [far * Math.cos(a), far * Math.sin(a)] as [number, number] };
      });
      const to = townFrom(seed, 0, old);
      expect(to.size).toBe(old.length);
      const put = old.map((b) => ({ type: b.type, ...to.get(b.id)! }));
      const rects = put.map((b) => townPose(seed, b.type, b.i, b.j).rect);
      for (let a = 0; a < rects.length; a++) for (let b = 0; b < a; b++) expect(overlap(rects[a]!, rects[b]!)).toBe(false);
      const rings = townRings(seed, 0, put);
      expect(rings).toBeGreaterThan(1);
      expect(rings).toBeLessThanOrEqual(MAX_RINGS);
    }
  });
});

describe('ce qui se dessine', () => {
  it('les rues partent toutes de la place, et ne sortent du rempart que par ses portes', () => {
    for (const seed of SEEDS) {
      for (const rings of [1, 2, 3, 5, MAX_RINGS]) {
        const plan = townPlan(seed, scatter(seed, rings, 60), rings);
        expect(plan.exits).toHaveLength(3);
        expect(plan.wall).toBeCloseTo(wallAt(rings));
        const key = (x: number, z: number) => `${x.toFixed(2)},${z.toFixed(2)}`;
        const next = new Map<string, string[]>();
        const start: string[] = [];
        for (const [ax, az, bx, bz, half] of plan.edges) {
          const a = key(ax, az), b = key(bx, bz);
          next.set(a, [...(next.get(a) ?? []), b]);
          next.set(b, [...(next.get(b) ?? []), a]);
          for (const [k, x, z] of [[a, ax, az], [b, bx, bz]] as const) if (Math.hypot(x, z) < 9.6) start.push(k);
          const r = Math.max(Math.hypot(ax, az), Math.hypot(bx, bz));
          // Seule une avenue passe la porte.
          if (half < 0.6) expect(r).toBeLessThan(wallAt(rings) - 1);
        }
        const seen = new Set(start);
        for (let todo = start; todo.length;) todo = todo.flatMap((k) => next.get(k)!).filter((k) => !seen.has(k) && seen.add(k));
        expect(seen.size, `graine ${seed}, rempart ${rings}`).toBe(next.size);
      }
    }
  });

  it('une rue ne va pas plus loin que le dernier bâtiment qui la borde', () => {
    for (const seed of SEEDS) {
      const empty = townPlan(seed, [], 2).edges;
      expect(empty.every((e) => e[5] === 2)).toBe(true);
      const at = townFree('house', { seed, placed: [], rings: 3 }).at(-1)!;
      const one = townPlan(seed, [{ type: 'house', ...at }], 3).edges.filter((e) => e[5] === 1);
      expect(one.length).toBeGreaterThan(0);
      // Une seule maison au bout de la cité : le chemin qui y mène, pas tout le tour.
      expect(one.reduce((sum, e) => sum + Math.hypot(e[2] - e[0], e[3] - e[1]), 0)).toBeLessThan(60);
    }
  });

  it('les champs restent sur le sol libre', () => {
    for (const seed of SEEDS) {
      const put = scatter(seed, 3, 40);
      const rects = put.map((b) => townPose(seed, b.type, b.i, b.j).rect);
      const { fields } = townPlan(seed, put, 3);
      expect(fields.length).toBeGreaterThan(10);
      for (const [x, z, yaw, , w] of fields) {
        expect(Math.hypot(x, z)).toBeLessThan(wallAt(3));
        for (const r of rects) expect(overlap([x, z, yaw, w, w], r), `graine ${seed}`).toBe(false);
      }
    }
  });

  it('chaque parcelle libre a son cadre, et il n’y en a plus quand tout est pris', () => {
    for (const seed of SEEDS) {
      const ctx = { seed, placed: scatter(seed, 2, 20), rings: 2 };
      for (const type of ['house', 'quarry'] as const) expect(townOutline(type, ctx)).toHaveLength(4 * townFree(type, ctx).length);
    }
    const placed: Placed[] = [];
    for (let at = townNearestFree('statue', { seed: 1, placed, rings: 1 }); at; at = townNearestFree('statue', { seed: 1, placed, rings: 1 })) placed.push({ type: 'statue', ...at });
    expect(townOutline('house', { seed: 1, placed, rings: 1 })).toEqual([]);
  });
});
