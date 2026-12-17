// La dernière brique (late.ts) : ce qui attend, dans quel ordre on le raconte, et ce qu'une calamité en retire.

import { describe, expect, it } from 'vitest';
import { Done, Kingdom, applyFocus, building, nearestFree, newKingdom, startBuild, startFloor, startUpgrade } from '../../rules';
import { citySnapshot } from '../../city/snapshot';
import { NOTHING_LATE, addLate, sameDone, sceneOrder, stillUp } from '../late';

const T0 = Date.UTC(2026, 11, 10, 8);

function rich(): Kingdom {
  const k = newKingdom(T0, 7);
  k.res = { wood: 1e4, brick: 1e4, marble: 1e4 };
  k.tier = 1;
  return k;
}

function build(k: Kingdom, type: 'house' | 'garden' | 'sawmill'): number {
  const at = nearestFree(k, type)!;
  const r = startBuild(k, type, at.i, at.j);
  if (!r.ok) throw new Error(r.error);
  return r.id!;
}

describe('ce qui attend sa dernière brique', () => {
  it('s’ajoute focus après focus, avec ses habitants, ses minutes et le palier', () => {
    const a: Done = { kind: 'building', id: 3, rebuild: false, upgrade: false, repair: false };
    const b: Done = { kind: 'floor', floors: 2 };
    expect(addLate(NOTHING_LATE, [], 0, 25)).toBe(NOTHING_LATE);
    const one = addLate(NOTHING_LATE, [a], 5, 25.4);
    expect(one).toEqual({ done: [a], pop: 5, minutes: 25 });
    expect(addLate(one, [b], 10, 45, 1)).toEqual({ done: [a, b], pop: 15, minutes: 70, tier: 1 });
    expect([sameDone(a, { ...a }), sameDone(a, b), sameDone(b, { kind: 'floor', floors: 3 })]).toEqual([true, false, false]);
  });

  it('raconte les étages de bas en haut, puis les bâtiments, puis les jardins', () => {
    const k = rich();
    const garden = build(k, 'garden');
    const all = applyFocus(k, 1000).done;
    const house = build(k, 'house');
    all.push(...applyFocus(k, 1000).done);
    for (let n = 0; n < 2; n++) {
      startFloor(k);
      all.push(...applyFocus(k, 1000).done);
    }
    expect(all.length).toBe(4);
    expect(sceneOrder(k, all).map((d) => (d.kind === 'floor' ? `étage ${d.floors}` : d.id))).toEqual(['étage 1', 'étage 2', house, garden]);
  });

  it('oublie ce qu’une calamité a abattu entre-temps', () => {
    const k = rich();
    const id = build(k, 'house');
    const { done } = applyFocus(k, 1000);
    building(k, id)!.state = 'ruin';
    expect(stillUp(k, done[0]!)).toBe(false);
    expect(sceneOrder(k, done)).toEqual([]);
    expect(citySnapshot(k, false, undefined, done).buildings.find((b) => b.id === id)?.state).toBe('ruin');
  });
});

describe('la cité, en attendant la brique', () => {
  it('garde le bâtiment fini dans son échafaudage, puis le montre avec sa palme', () => {
    const k = rich();
    const id = build(k, 'sawmill');
    const { done } = applyFocus(k, 1000);
    const of = (late: Done[], palms: number[] = []) => citySnapshot(k, false, undefined, late, palms).buildings.find((b) => b.id === id)!;
    expect([of(done).state, of(done).progress, of(done).palm]).toEqual(['site', 1, undefined]);
    expect([of([], [id]).state, of([], [id]).palm]).toEqual(['built', true]);
    // Amélioré ensuite : la palme s'en va avec l'ancien toit.
    expect(startUpgrade(k, id).ok).toBe(true);
    expect(of([], [id]).palm).toBeUndefined();
  });

  it('garde l’étage fini en chantier', () => {
    const k = rich();
    startFloor(k);
    const { done } = applyFocus(k, 1000);
    const held = citySnapshot(k, false, undefined, done);
    expect([held.floors, held.floorSite]).toEqual([0, 1]);
    const open = citySnapshot(k, false);
    expect([open.floors, open.floorSite]).toEqual([1, null]);
  });

  it('laisse ses dégâts à une réparation', () => {
    const k = rich();
    const id = build(k, 'house');
    applyFocus(k, 1000);
    const b = citySnapshot(k, false, undefined, [{ kind: 'building', id, rebuild: false, upgrade: false, repair: true }])
      .buildings.find((x) => x.id === id)!;
    expect([b.state, b.hp, b.hpMax]).toEqual(['built', 1, 2]);
  });
});
