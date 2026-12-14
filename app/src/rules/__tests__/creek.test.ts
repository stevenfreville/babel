import { describe, expect, it } from 'vitest';
import { CREEK_BEHIND, CREEK_HALF, Creek, creekOf, creekOffset } from '../creek';
import { MAX_RINGS, fanLotCenter, fanLotsNearFirst, fanWall } from '../fan';

const SEEDS = [1, 7, 42, 104_729, 20_261_214, 987_654_321];
/** Du rempart d'un village (17,7 m) à celui du plus grand plan (92,5 m), et au-delà. */
const WALLS = [0, 17.7, 24.5, 29.45, 31.3, 38.1, 44.9, 58.5, 72.1, 92.5, 110];

/** La vraie distance de la tour au milieu du fleuve, cherchée bien plus loin que ne le fait creekOf. */
function nearest(c: Creek): number {
  let near = Infinity;
  for (let s = -400; s <= 400; s += 0.05) {
    const w = c.a * Math.sin(s * c.f + c.ph) - c.b * s * s;
    near = Math.min(near, Math.hypot(c.px + c.dx * s + c.nx * w, c.pz + c.dz * s + c.nz * w));
  }
  return near;
}

describe('le fleuve reste derrière le rempart', () => {
  it('une petite cité garde son fleuve à 36 m', () => {
    for (const seed of SEEDS) {
      expect(creekOf(seed, 17.7)).toEqual(creekOf(seed));
      expect(creekOf(seed, 24.5)).toEqual(creekOf(seed));
      expect(nearest(creekOf(seed))).toBeCloseTo(36, 1);
    }
  });

  it('il recule avec le mur : toujours CREEK_BEHIND mètres entre le mur et le milieu de l\'eau', () => {
    for (const seed of SEEDS) {
      for (const wall of WALLS) {
        const near = nearest(creekOf(seed, wall));
        expect(near, `graine ${seed}, mur ${wall}`).toBeCloseTo(Math.max(36, wall + CREEK_BEHIND), 1);
        expect(near - CREEK_HALF, `graine ${seed}, mur ${wall}`).toBeGreaterThan(wall + 6);
      }
    }
  });

  it('aucun point du mur ni de la cité n\'est dans l\'eau', () => {
    for (const seed of SEEDS) {
      for (const wall of WALLS.filter((w) => w > 0)) {
        const c = creekOf(seed, wall);
        // Les tours des portes dépassent du mur de moins d'un mètre.
        for (const r of [wall * 0.5, wall, wall + 1]) {
          for (let a = 0; a < Math.PI * 2; a += 0.01) {
            const off = Math.abs(creekOffset(c, Math.cos(a) * r, Math.sin(a) * r));
            expect(off, `graine ${seed}, mur ${wall}, rayon ${r}`).toBeGreaterThan(CREEK_HALF + 4);
          }
        }
      }
    }
  });

  it('aucune parcelle n\'est dans l\'eau, d\'un anneau au plus grand plan : les règles n\'ont pas à connaître le fleuve', () => {
    for (const seed of SEEDS) {
      for (let rings = 1; rings <= MAX_RINGS; rings++) {
        const c = creekOf(seed, fanWall(rings));
        for (const [i, j] of fanLotsNearFirst(rings)) {
          const [x, z] = fanLotCenter(i, j)!;
          expect(Math.abs(creekOffset(c, x, z)), `graine ${seed}, ${rings} anneaux`).toBeGreaterThan(CREEK_HALF + 8);
        }
      }
    }
  });

  it('le même tracé à toutes les tailles : seul le recul change', () => {
    for (const seed of SEEDS) {
      const { px: _x, pz: _z, ...course } = creekOf(seed);
      for (const wall of WALLS) {
        const { px, pz, ...moved } = creekOf(seed, wall);
        expect(moved).toEqual(course);
        expect(Number.isFinite(px) && Number.isFinite(pz)).toBe(true);
      }
    }
  });
});
