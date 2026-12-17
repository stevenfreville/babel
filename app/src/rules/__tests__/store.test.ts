// Les ateliers stockent (Steven, 14 décembre) : chaque atelier debout garde STORE de sa matière, la production
// s'arrête quand ils sont pleins, et un prix plus gros que leur réserve demande un atelier de plus.
import { describe, expect, it } from 'vitest';
import {
  BUILDINGS, STORE, applyFocus, collect, floorSpec, levelOf, nearestFree, newKingdom, ratesPerHour, startBuild, startFloor, storeCap, workshopsNeeded,
} from '../index';

const HOUR = 3_600_000;
const T0 = Date.UTC(2026, 11, 14, 8);

describe('les ateliers stockent', () => {
  it('au départ : une scierie et une briqueterie, 200 bois et 100 briques de réserve', () => {
    const k = newKingdom(T0, 1);
    expect(STORE).toEqual({ wood: 200, brick: 100, marble: 100 });
    expect(storeCap(k)).toEqual({ wood: 200, brick: 100, marble: 0 });
  });

  it('la production s’arrête quand les ateliers sont pleins', () => {
    const k = newKingdom(T0, 1);
    collect(k, T0 + 10 * HOUR);
    expect(k.res).toEqual({ wood: 190, brick: 50, marble: 0 });
    collect(k, T0 + 1000 * HOUR);
    expect(k.res).toEqual({ wood: 200, brick: 100, marble: 0 });
  });

  it('la dernière heure ne dépasse pas la réserve', () => {
    const k = newKingdom(T0, 1);
    k.res.brick = 99;
    collect(k, T0 + HOUR);
    expect(k.res.brick).toBe(100);
    expect(k.res.wood).toBe(163);
  });

  it('un stock déjà au-dessus n’est jamais coupé, il attend seulement', () => {
    const k = newKingdom(T0, 1);
    k.res = { wood: 5000, brick: 30, marble: 12 };
    collect(k, T0 + 1000 * HOUR);
    expect(k.res).toEqual({ wood: 5000, brick: 100, marble: 12 });
  });

  it('un atelier de plus, une réserve de plus, une fois debout', () => {
    const k = newKingdom(T0, 1);
    k.res.wood = 200;
    const at = nearestFree(k, 'brickworks')!;
    expect(startBuild(k, 'brickworks', at.i, at.j).ok).toBe(true);
    expect(storeCap(k).brick).toBe(100);
    applyFocus(k, 45);
    expect(storeCap(k).brick).toBe(200);
    collect(k, T0 + 1000 * HOUR);
    expect(k.res.brick).toBe(200);
  });

  it('abîmé, un atelier garde autant ; en ruines, plus rien', () => {
    const k = newKingdom(T0, 1);
    const works = k.buildings.find((b) => b.type === 'brickworks')!;
    works.damage = 1;
    expect(storeCap(k).brick).toBe(100);
    works.state = 'ruin';
    expect(storeCap(k).brick).toBe(0);
  });

  it('un niveau de plus sur un atelier : la réserve et la production d’un atelier de plus, à la même place', () => {
    const k = newKingdom(T0, 1);
    const works = k.buildings.find((b) => b.type === 'brickworks')!;
    expect(levelOf(works)).toBe(1);
    works.lvl = 3;
    expect(storeCap(k).brick).toBe(300);
    expect(ratesPerHour(k).brick).toBe(6);
    // Trois niveaux comptent comme trois briqueteries pour le prix d'un étage.
    expect(workshopsNeeded(k, floorSpec(28).cost)).toEqual({});
    expect(workshopsNeeded(k, floorSpec(29).cost)).toEqual({ brick: 1 });
    // Abîmé, il garde autant et produit moitié moins.
    works.damage = 1;
    expect(storeCap(k).brick).toBe(300);
    expect(ratesPerHour(k).brick).toBe(3);
    // Une maison n'a pas de niveau.
    const house = k.buildings.find((b) => b.type === 'house')!;
    house.lvl = 5;
    expect(levelOf(house)).toBe(1);
  });

  it('la tour demande une briqueterie de plus tous les 10 étages', () => {
    const k = newKingdom(T0, 1);
    // L'étage 8 coûte 100 briques : une briqueterie suffit. L'étage 9 en coûte 110.
    expect(workshopsNeeded(k, floorSpec(8).cost)).toEqual({});
    expect(workshopsNeeded(k, floorSpec(9).cost)).toEqual({ brick: 1 });
    expect(workshopsNeeded(k, floorSpec(18).cost)).toEqual({ brick: 1 });
    expect(workshopsNeeded(k, floorSpec(19).cost)).toEqual({ brick: 2 });
    expect(workshopsNeeded(k, floorSpec(98).cost)).toEqual({ brick: 9 });
  });

  it('un stock d’avant la règle paie encore, sans atelier de plus', () => {
    const k = newKingdom(T0, 1);
    k.res.brick = 500;
    expect(workshopsNeeded(k, floorSpec(30).cost)).toEqual({});
    k.floors = 29;
    // Un étage déjà atteint : il ne demande pas de jardins (floorNeed).
    k.floorsBest = 30;
    expect(startFloor(k).ok).toBe(true);
    expect(k.res.brick).toBe(180);
    // La suite, elle, demande des briqueteries : 330 briques, une seule de 100.
    expect(workshopsNeeded(k, floorSpec(31).cost)).toEqual({ brick: 3 });
  });

  it('sans carrière, la statue demande une carrière ; le bois ne demande jamais rien', () => {
    const k = newKingdom(T0, 1);
    expect(workshopsNeeded(k, BUILDINGS.statue.cost)).toEqual({ marble: 1 });
    expect(workshopsNeeded(k, { wood: 100 })).toEqual({});
  });
});
