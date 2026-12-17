// Le fleuve envoyé à Godot n'est qu'un fond (Steven, 14 décembre) : quelle que soit la taille de la cité, il passe
// derrière le rempart, qui ne le touche jamais. Avant, il restait à 36 m et le mur le coupait dès trois anneaux.

import { describe, expect, it } from 'vitest';
import { CREEK_HALF, Kingdom, creekOf, creekOffset, newKingdom, townFree, zoneRings } from '../../rules';
import { citySnapshot } from '../snapshot';

const T0 = Date.UTC(2026, 11, 14, 8);

/** Une cité dont une maison est contre le `rings`-ième rempart : il est donc juste derrière. */
function cityOf(seed: number, rings: number): Kingdom {
  const k = newKingdom(T0, seed);
  k.tier = 3;
  const last = townFree('house', { seed, placed: [], rings }).at(-1)!;
  k.buildings.push({ id: 900, type: 'house', i: last.i, j: last.j, state: 'built' });
  return k;
}

describe('le fleuve reste un fond', () => {
  it('passe à 36 m derrière une petite cité, puis recule avec le rempart', () => {
    for (const seed of [1, 7, 20261207]) {
      const small = citySnapshot(cityOf(seed, 1));
      for (let rings = 1; rings <= 12; rings++) {
        const k = cityOf(seed, rings);
        expect(zoneRings(k)).toBe(rings);
        const s = citySnapshot(k);
        expect(s.creek).toEqual(creekOf(seed, s.plan.wall));
        // Le premier rempart laisse le fleuve où il a toujours été. Au-delà, il a bougé.
        if (rings === 1) expect(s.creek).toEqual(small.creek);
        else expect(s.creek).not.toEqual(small.creek);
      }
    }
  });

  it('ne touche ni le rempart, ni ses portes, ni un bâtiment, à aucune taille', () => {
    for (const seed of [1, 7, 20261207]) {
      for (let rings = 1; rings <= 12; rings++) {
        const s = citySnapshot(cityOf(seed, rings));
        const dry = (x: number, z: number) => Math.abs(creekOffset(s.creek, x, z)) - CREEK_HALF;
        // Le mur, et un mètre au-delà pour les tours des portes : au moins 5 m de sable avant l'eau.
        for (let a = 0; a < Math.PI * 2; a += 0.01) {
          const r = s.plan.wall + 1;
          expect(dry(Math.cos(a) * r, Math.sin(a) * r), `graine ${seed}, ${rings} anneaux`).toBeGreaterThan(5);
        }
        for (const b of s.buildings) expect(dry(b.pol[0], b.pol[1]), `graine ${seed}, ${b.type}`).toBeGreaterThan(5);
      }
    }
  });
});
