import { describe, expect, it } from 'vitest';
import {
  BuildingType, Fact, Kingdom, advance, applyCalamity, applyFocus, nearestFree, newKingdom, placeError, population, previewFocus,
  placeContext, ratesPerHour, hitsFor, startBuild, startFloor, startRebuild, zoneRings,
  building, buildingAt, damageable, standingCount, startUpgrade, upgradable, upgradeError, upgradeSpec, tierUnlocks, settle, footprint,
  putFirst, repairMinutes, rebuildMinutes, moveBuilding, moveError, EMBELLISH, embellishLevel, floorRecord, nextEmbellish,
  embellishProgress, embellishSteps, BUILDINGS, buildingOn, fanCenter, fanFits, fanStart, isTower, pickAt,
  LEVEL_PRICE, collect, nextFloor, nextRampart, storeCap, workshopToLevel, workshopsNeeded,
  floorSpec, floorsFirst, queueFull, repairAll, repairsDue, repairsWork, sessionMinutes, siteFirst,
} from '../index';

const HOUR = 3_600_000;
const T0 = Date.UTC(2026, 11, 8, 8);

function rich(k: Kingdom): Kingdom {
  k.res = { wood: 10_000, brick: 10_000, marble: 10_000 };
  return k;
}

describe('le royaume de départ', () => {
  it('a 2 maisons, une scierie, une briqueterie, 10 habitants, 160 bois et 30 briques', () => {
    const k = newKingdom(T0, 1);
    expect(k.buildings.map((b) => b.type).sort()).toEqual(['brickworks', 'house', 'house', 'sawmill']);
    expect(k.buildings.every((b) => b.base)).toBe(true);
    expect(population(k)).toBe(10);
    expect(k.res).toEqual({ wood: 160, brick: 30, marble: 0 });
    expect(ratesPerHour(k)).toEqual({ wood: 3, brick: 2, marble: 0 });
  });
});

describe('le récap de la cité', () => {
  it('compte les bâtiments debout, sans les chantiers ni les ruines', () => {
    const k = newKingdom(T0, 1);
    k.buildings.push(
      { id: k.nextId++, type: 'sawmill', i: 4, j: 4, state: 'site' },
      { id: k.nextId++, type: 'house', i: 4, j: -4, state: 'ruin' },
      { id: k.nextId++, type: 'villa', i: -4, j: 4, state: 'built' },
    );
    const n = standingCount(k);
    expect(n).toMatchObject({ house: 2, sawmill: 1, brickworks: 1, villa: 1, brickHouse: 0, quarry: 0, palace: 0 });
  });
});

describe('lancer un chantier', () => {
  it('paie tout de suite, et le bâtiment attend le focus', () => {
    const k = newKingdom(T0, 1);
    const r = startBuild(k, 'house', 1, 0);
    expect(r.ok).toBe(true);
    expect(k.res.wood).toBe(120);
    expect(population(k)).toBe(10);
    applyFocus(k, 24);
    expect(population(k)).toBe(10);
    applyFocus(k, 1);
    expect(population(k)).toBe(15);
  });

  it('refuse ce qui manque, ce qui est verrouillé, une file pleine, une parcelle prise, un rayon ou hors zone', () => {
    const k = newKingdom(T0, 1);
    expect(startBuild(k, 'sawmill', 1, 0)).toEqual({ ok: true, id: 5 });
    k.res.wood = 10;
    expect(startBuild(k, 'house', 5, 0)).toEqual({ ok: false, error: 'cost' });
    rich(k);
    expect(startBuild(k, 'villa', 5, 0)).toEqual({ ok: false, error: 'locked' });
    expect(startBuild(k, 'house', 2, 0)).toEqual({ ok: false, error: 'taken' });
    // Un îlot fait cinq parcelles, de 5 à 9 : une scierie posée sur la dernière passerait sur le rayon.
    expect(startBuild(k, 'sawmill', 9, 0)).toEqual({ ok: false, error: 'street' });
    // Un seul anneau au départ : ses deux rangs, 0 et 1.
    expect(startBuild(k, 'house', 0, 2)).toEqual({ ok: false, error: 'outside' });
    expect(startBuild(k, 'house', 5, 0).ok).toBe(true);
    expect(startFloor(k).ok).toBe(true);
    expect(startBuild(k, 'house', 6, 0)).toEqual({ ok: false, error: 'queueFull' });
  });

  it('lit le doigt sur le sol : une parcelle, la place de la tour, ou le dehors du plan', () => {
    const k = newKingdom(T0, 1);
    // Au milieu d'une parcelle libre : c'est elle. Sur une parcelle prise : elle aussi, avec la raison.
    const [x, z] = fanCenter('house', 1, 0);
    expect(pickAt(k, 'house', x, z)).toEqual({ i: 1, j: 0, err: null });
    const [sx, sz] = fanCenter('house', 3, 0);
    expect(pickAt(k, 'house', sx, sz)).toEqual({ i: 3, j: 0, err: 'taken' });
    expect(buildingOn(k, sx, sz)?.type).toBe('sawmill');
    expect(buildingOn(k, x, z)).toBeUndefined();
    // La place reste libre, et rien ne se pose au-delà du dernier anneau ouvert ni du plan.
    expect(pickAt(k, 'house', 0, 3)).toEqual({ i: -1, j: -1, err: 'tower' });
    expect(buildingOn(k, 0, 3)).toBeUndefined();
    const [fx, fz] = fanCenter('house', 0, 2);
    expect(pickAt(k, 'house', fx, fz)).toEqual({ i: 0, j: 2, err: 'outside' });
    expect(pickAt(k, 'house', 500, 0)).toEqual({ i: -1, j: -1, err: 'outside' });
    // La tour répond (-1, -1) quand on la touche : ce n'est la parcelle de personne.
    expect(isTower(-1, -1)).toBe(true);
    expect(isTower(0, 0)).toBe(false);
    expect(buildingAt(k, -1, -1)).toBeUndefined();
  });

  it("l'étage n coûte 20 + 10 n briques et 30 + 5 n minutes", () => {
    const k = rich(newKingdom(T0, 1));
    startFloor(k);
    startFloor(k);
    expect(k.res.brick).toBe(10_000 - 30 - 40);
    expect(k.queue.map((q) => q.minutesTotal)).toEqual([35, 40]);
    applyFocus(k, 75);
    expect(k.floors).toBe(2);
    expect(population(k)).toBe(20);
  });

  it('les grands bâtiments prennent deux parcelles sur toute la profondeur de l’îlot, depuis le rang du dedans', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 2;
    expect(placeError(k, 'villa', 5, 1)).toBe('street');
    expect(startBuild(k, 'villa', 1, 0).ok).toBe(true);
    expect(placeError(k, 'house', 2, 1)).toBe('taken');
    expect(placeError(k, 'house', 0, 1)).toBe(null);
  });

  it('le socle de départ tient sur les parcelles, au bord de la place, et une carrière y garde sa place', () => {
    const k = newKingdom(T0, 1);
    expect(k.plan).toBe('fan');
    expect(k.buildings.map((b) => ({ type: b.type, i: b.i, j: b.j }))).toEqual(fanStart());
    expect(settle(k)).toBe(false);
    for (const b of k.buildings) {
      expect(b.j, b.type).toBe(0);
      expect(placeError(k, b.type, b.i, b.j, placeContext(k, b.id)), b.type).toBe(null);
    }
    k.tier = 3;
    expect(nearestFree(k, 'quarry')).toEqual({ i: 5, j: 0 });
  });
});

describe('améliorer sur place', () => {
  it('maison → maison de brique, villa → palais, pour la différence de prix et de focus', () => {
    expect(upgradeSpec('house')).toEqual({ to: 'brickHouse', cost: { brick: 30 }, focusMin: 20 });
    expect(upgradeSpec('villa')).toEqual({ to: 'palace', cost: { brick: 20, marble: 60 }, focusMin: 30 });
    expect(upgradeSpec('brickHouse')).toBe(null);
    expect(upgradeSpec('garden')).toBe(null);
  });

  it('un atelier prend un niveau, au prix de deux ateliers neufs', () => {
    expect(LEVEL_PRICE).toBe(2);
    expect(upgradeSpec('sawmill')).toEqual({ to: 'sawmill', cost: { wood: 80 }, focusMin: 50, level: true });
    expect(upgradeSpec('brickworks')).toEqual({ to: 'brickworks', cost: { wood: 120 }, focusMin: 90, level: true });
    expect(upgradeSpec('quarry')).toEqual({ to: 'quarry', cost: { wood: 160, brick: 120 }, focusMin: 120, level: true });
  });

  it('les flèches ne marquent pas les ateliers, même quand leur niveau est payable', () => {
    const k = rich(newKingdom(T0, 1));
    expect(upgradeError(k, k.buildings.find((b) => b.type === 'sawmill')!.id)).toBe(null);
    expect(upgradable(k)).toEqual([]);
  });

  it('la maison de brique et le palais ne se construisent pas directement', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 3;
    expect(startBuild(k, 'brickHouse', 0, 3)).toEqual({ ok: false, error: 'upgradeOnly' });
    expect(startBuild(k, 'palace', -5, 2)).toEqual({ ok: false, error: 'upgradeOnly' });
  });

  it('attend le Bourg, paie la différence, et la maison passe en chantier jusqu’à la fin du focus', () => {
    const k = newKingdom(T0, 1);
    const house = k.buildings.find((b) => b.type === 'house')!;
    expect(upgradeError(k, house.id)).toBe('locked');
    k.tier = 1;
    k.res.brick = 29;
    expect(upgradeError(k, house.id)).toBe('cost');
    k.res.brick = 30;
    expect(upgradeError(k, house.id)).toBe(null);
    expect(startUpgrade(k, house.id)).toEqual({ ok: true, id: house.id });
    expect(k.res.brick).toBe(0);
    expect(house).toMatchObject({ type: 'brickHouse', state: 'site', base: true, i: 0, j: 0 });
    // Pendant les travaux : elle ne loge personne et aucune calamité ne la touche.
    expect(population(k)).toBe(5);
    expect(damageable(k).some((b) => b.id === house.id)).toBe(false);
    const report = applyFocus(k, 20);
    expect(report.done).toEqual([{ kind: 'building', id: house.id, rebuild: false, upgrade: true, repair: false }]);
    expect(house.state).toBe('built');
    expect(population(k)).toBe(17);
    expect(upgradeError(k, house.id)).toBe('top');
  });

  it('les flèches : les bâtiments améliorables maintenant, et le bâtiment sous une case', () => {
    const k = newKingdom(T0, 1);
    expect(upgradable(k)).toEqual([]);
    k.tier = 1;
    k.res.brick = 30;
    expect(upgradable(k).map((b) => b.type)).toEqual(['house', 'house']);
    expect(buildingAt(k, 0, 0)?.type).toBe('house');
    expect(buildingAt(k, 1, 0)).toBeUndefined();
    k.res = { wood: 1e4, brick: 1e4, marble: 1e4 };
    k.tier = 2;
    const r = startBuild(k, 'villa', 1, 0);
    expect(buildingAt(k, 2, 1)?.id).toBe(r.ok ? r.id : -1);
  });

  it('les emprises en largeur × profondeur : une scierie prend deux parcelles le long du rang, une carrière 3 × 2', () => {
    expect(footprint('sawmill', 4, 1)).toEqual([[4, 1], [5, 1]]);
    expect(footprint('quarry', 0, 0)).toHaveLength(6);
    const k = rich(newKingdom(T0, 1));
    const saw = startBuild(k, 'sawmill', 1, 0);
    expect(saw.ok).toBe(true);
    expect(buildingAt(k, 2, 0)?.type).toBe('sawmill');
    expect(placeError(k, 'house', 2, 0)).toBe('taken');
  });

  it("range une sauvegarde où deux bâtiments se chevauchent : le plus récent bouge, vers la place libre la plus proche de la tour", () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    // Une maison sur la seconde parcelle de la scierie : ça ne devrait pas arriver, mais rien ne doit rester à cheval.
    k.buildings.push({ id: k.nextId++, type: 'house', i: saw.i + 1, j: saw.j, state: 'built' });
    expect(settle(k)).toBe(true);
    const house = k.buildings[k.buildings.length - 1]!;
    expect([saw.i, saw.j]).toEqual([3, 0]);
    expect([house.i, house.j]).toEqual([1, 0]);
    expect(buildingAt(k, house.i, house.j)).toBe(house);
    expect(settle(k)).toBe(false);
  });

  it('refuse un chantier, une ruine, un bâtiment sans suite et une file pleine', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 1;
    k.buildings.push({ id: k.nextId++, type: 'garden', i: 3, j: 1, state: 'built' });
    expect(upgradeError(k, k.nextId - 1)).toBe('top');
    const r = startBuild(k, 'house', 1, 0);
    expect(upgradeError(k, r.ok ? r.id! : 0)).toBe('notBuilt');
    expect(upgradeError(k, 999)).toBe('notBuilt');
    const [a, b] = k.buildings.filter((x) => x.type === 'house' && x.state === 'built');
    expect(startUpgrade(k, a!.id).ok).toBe(true);
    expect(startFloor(k).ok).toBe(true);
    expect(startUpgrade(k, b!.id)).toEqual({ ok: false, error: 'queueFull' });
  });
});

describe('le focus', () => {
  it('fait avancer la file dans l’ordre et garde la progression entre deux sessions', () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 1, 0);
    startBuild(k, 'house', 5, 0);
    applyFocus(k, 30);
    expect(population(k)).toBe(15);
    expect(k.queue[0]?.minutesLeft).toBe(20);
    applyFocus(k, 20);
    expect(population(k)).toBe(20);
  });

  it('compte les minutes perdues quand la file est vide', () => {
    const k = newKingdom(T0, 1);
    expect(applyFocus(k, 25).wasted).toBe(25);
  });

  it('annonce les paliers atteints, et un palier reste acquis', () => {
    const k = rich(newKingdom(T0, 1));
    for (let n = 0; n < 18; n++) {
      startFloor(k);
      applyFocus(k, 1000);
    }
    expect(population(k)).toBe(100);
    expect(k.tier).toBe(1);
    applyCalamity(k, 3, 'c1', T0);
    expect(population(k)).toBeLessThan(100);
    expect(k.tier).toBe(1);
  });

  it('dit ce que chaque palier débloque : ses bâtiments (la place, c’est la tour qui la donne)', () => {
    expect(tierUnlocks(0)).toEqual({ types: ['house', 'sawmill', 'brickworks', 'garden'] });
    expect(tierUnlocks(1)).toEqual({ types: ['brickHouse'] });
    expect(tierUnlocks(2)).toEqual({ types: ['villa'] });
    expect(tierUnlocks(3)).toEqual({ types: ['quarry', 'palace'] });
  });

  it("l'aperçu ne change rien au royaume", () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 1, 0);
    const { kingdom } = previewFocus(k, 25);
    expect(population(kingdom)).toBe(15);
    expect(population(k)).toBe(10);
  });
});

describe('les calamités', () => {
  function village(): Kingdom {
    const k = rich(newKingdom(T0, 7));
    for (let n = 0; n < 6; n++) {
      const at = nearestFree(k, 'house')!;
      startBuild(k, 'house', at.i, at.j);
      applyFocus(k, 25);
    }
    return k;
  }

  it('épargnent toujours les jardins : 20 bois, 15 min de focus, personne dedans', () => {
    const k = rich(newKingdom(T0, 7));
    const gardens: number[] = [];
    for (let n = 0; n < 4; n++) {
      const at = nearestFree(k, 'garden')!;
      const r = startBuild(k, 'garden', at.i, at.j);
      expect(r.ok).toBe(true);
      if (r.ok && r.id != null) gardens.push(r.id);
      applyFocus(k, 15);
    }
    expect(k.res.wood).toBe(10_000 - 80);
    expect(population(k)).toBe(10);
    expect(gardens.every((id) => building(k, id)?.state === 'built')).toBe(true);
    expect(damageable(k).some((b) => b.type === 'garden')).toBe(false);
    for (let n = 0; n < 5; n++) applyCalamity(k, 3, `g${n}`, T0);
    expect(gardens.every((id) => building(k, id)?.state === 'built' && !building(k, id)?.damage)).toBe(true);
  });

  it('ne touchent jamais le socle', () => {
    const k = rich(newKingdom(T0, 1));
    const r = applyCalamity(k, 2, 'c1', T0);
    expect(r.ruined).toEqual([]);
    expect(k.buildings.every((b) => b.state === 'built')).toBe(true);
  });

  it('touchent 1 bâtiment par tranche de 75 habitants (au moins 1), fois le niveau', () => {
    const k = village();
    expect(population(k)).toBe(40);
    expect(hitsFor(k, 1)).toBe(1);
    expect(hitsFor(k, 2)).toBe(2);
    const r = applyCalamity(k, 2, 'c1', T0);
    expect(r.ruined.length + r.damaged.length).toBe(2);
  });

  it('au niveau 1, un coup retire un seul point : une maison (2 points) est abîmée, pas en ruines', () => {
    const k = village();
    const r = applyCalamity(k, 1, 'c1', T0);
    expect(r.ruined).toEqual([]);
    const [hit] = r.damaged;
    expect(hit).toEqual({ id: hit!.id, type: 'house', hpLeft: 1 });
    expect(building(k, hit!.id)?.damage).toBe(1);
  });

  it('un bâtiment abîmé loge et produit moitié moins', () => {
    const k = village();
    applyCalamity(k, 1, 'c1', T0);
    expect(population(k)).toBe(40 - 3);
    k.buildings.find((b) => b.type === 'sawmill')!.damage = 1;
    expect(ratesPerHour(k).wood).toBe(1.5);
  });

  it('un bâtiment abîmé qui reprend un coup tombe en ruines', () => {
    const k = village();
    const [hit] = applyCalamity(k, 1, 'c1', T0).damaged;
    for (const b of k.buildings) if (b.id !== hit!.id) b.base = true;
    const r = applyCalamity(k, 1, 'c2', T0);
    expect(r.ruined).toEqual([{ id: hit!.id, type: 'house' }]);
    expect(building(k, hit!.id)?.state).toBe('ruin');
  });

  it('plus elle est forte, plus un coup peut détruire d’un coup', () => {
    let fell1 = 0;
    let fell3 = 0;
    for (let n = 0; n < 40; n++) {
      fell1 += applyCalamity(village(), 1, `f${n}`, T0).ruined.length;
      fell3 += applyCalamity(village(), 3, `f${n}`, T0).ruined.length;
    }
    expect(fell1).toBe(0);
    expect(fell3).toBeGreaterThan(0);
  });

  it('dès le niveau 3, la tour perd son dernier étage, jamais plus', () => {
    const k = village();
    startFloor(k);
    applyFocus(k, 100);
    expect(k.floors).toBe(1);
    expect(applyCalamity(k, 3, 'c1', T0).floorLost).toBe(true);
    expect(k.floors).toBe(0);
    expect(applyCalamity(k, 3, 'c2', T0).floorLost).toBe(false);
    expect(k.floors).toBe(0);
  });

  it('un étage perdu ne reprend pas les embellissements : la cité suit le record de la tour', () => {
    const k = rich(village());
    for (let n = 0; n < EMBELLISH[0].floor; n++) {
      startFloor(k);
      applyFocus(k, 1000);
    }
    expect(k.floors).toBe(EMBELLISH[0].floor);
    expect(embellishLevel(k)).toBe(1);
    expect(nextEmbellish(k)).toBe(EMBELLISH[1]);
    applyCalamity(k, 3, 'c1', T0);
    expect(k.floors).toBe(EMBELLISH[0].floor - 1);
    expect(floorRecord(k)).toBe(EMBELLISH[0].floor);
    expect(embellishLevel(k)).toBe(1);
  });

  it('une sauvegarde sans record garde ses étages quand une calamité en prend un', () => {
    const k = village();
    k.floors = 12;
    delete k.floorsBest;
    applyCalamity(k, 3, 'c1', T0);
    expect(k.floors).toBe(11);
    expect(floorRecord(k)).toBe(12);
  });

  it('la fiche de la tour range les embellissements : acquis, le prochain, celui d’après, puis cachés', () => {
    const k = village();
    k.floors = 0;
    delete k.floorsBest;
    expect(embellishSteps(k).map((s) => s.state)).toEqual(['next', 'soon', ...EMBELLISH.slice(2).map(() => 'hidden')]);
    expect(embellishProgress(k)).toBe(0);
    // 12 étages : trois marches acquises (3, 6, 10), la fontaine de l'étage 15 est le but, à deux cinquièmes du chemin.
    k.floors = 12;
    const steps = embellishSteps(k);
    expect(steps.map((s) => s.level)).toEqual(EMBELLISH.map((_, n) => n + 1));
    expect(steps.filter((s) => s.state === 'done').map((s) => s.floor)).toEqual([3, 6, 10]);
    expect(steps.find((s) => s.state === 'next')).toMatchObject({ level: 4, floor: 15, name: EMBELLISH[3].name });
    // Un seul se dévoile après le prochain (son nom) ; les autres restent cachés.
    expect(steps.filter((s) => s.state === 'soon').map((s) => s.floor)).toEqual([20]);
    expect(steps.filter((s) => s.state === 'hidden').map((s) => s.floor)).toEqual([30, 45, 60, 80, 100]);
    expect(embellishProgress(k)).toBeCloseTo(0.4);
    // Un étage perdu : la marche reste acquise (le record), l'avancée compte les étages debout.
    k.floorsBest = 15;
    k.floors = 14;
    expect(embellishSteps(k).find((s) => s.state === 'next')?.floor).toBe(20);
    expect(embellishProgress(k)).toBe(0);
    k.floors = EMBELLISH.at(-1)!.floor;
    expect(embellishSteps(k).every((s) => s.state === 'done')).toBe(true);
    expect(embellishProgress(k)).toBe(1);
  });

  it('une ruine se relève sur place sans matériaux, avec la moitié du focus', () => {
    const k = village();
    applyCalamity(k, 1, 'c1', T0);
    const [ruined] = applyCalamity(k, 3, 'c2', T0).ruined;
    const wood = k.res.wood;
    expect(startRebuild(k, ruined!.id).ok).toBe(true);
    expect(k.res.wood).toBe(wood);
    expect(k.queue[0]?.minutesTotal).toBe(12.5);
    applyFocus(k, 12.5);
    expect(k.buildings.find((b) => b.id === ruined!.id)?.state).toBe('built');
    expect(k.buildings.find((b) => b.id === ruined!.id)?.damage).toBeUndefined();
  });

  it('le focus relève les ruines et répare les bâtiments abîmés, même sans les avoir choisis', () => {
    const k = village();
    applyCalamity(k, 2, 'c1', T0);
    applyCalamity(k, 2, 'c2', T0);
    expect(k.buildings.some((b) => b.state === 'ruin' || b.damage)).toBe(true);
    applyFocus(k, 120);
    expect(k.buildings.every((b) => b.state === 'built' && !b.damage)).toBe(true);
    expect(population(k)).toBe(40);
  });

  it('réparer un point coûte sa part de la reconstruction, et le bâtiment reste debout pendant les travaux', () => {
    const k = village();
    const [hit] = applyCalamity(k, 1, 'c1', T0).damaged;
    applyFocus(k, 0);
    expect(k.queue).toEqual([{ kind: 'building', id: hit!.id, minutesLeft: 6.25, minutesTotal: 6.25, rebuild: false, repair: true }]);
    expect(building(k, hit!.id)?.state).toBe('built');
    expect(applyFocus(k, 6.25).done).toEqual([{ kind: 'building', id: hit!.id, rebuild: false, upgrade: false, repair: true }]);
    expect(building(k, hit!.id)?.damage).toBeUndefined();
  });

  it('un coup pendant la réparation l’allonge, et la change en reconstruction s’il tombe', () => {
    const k = village();
    const [hit] = applyCalamity(k, 1, 'c1', T0).damaged;
    applyFocus(k, 2);
    for (const b of k.buildings) if (b.id !== hit!.id) b.base = true;
    applyCalamity(k, 1, 'c2', T0);
    expect(building(k, hit!.id)?.state).toBe('site');
    expect(k.queue[0]).toEqual({ kind: 'building', id: hit!.id, minutesLeft: 10.5, minutesTotal: 12.5, rebuild: true });
  });

  it('améliorer un bâtiment abîmé le remet à neuf et retire sa réparation', () => {
    const k = village();
    k.tier = 1;
    const [hit] = applyCalamity(k, 1, 'c1', T0).damaged;
    applyFocus(k, 0);
    expect(startUpgrade(k, hit!.id).ok).toBe(true);
    expect(k.queue.filter((q) => q.kind === 'building' && q.id === hit!.id)).toHaveLength(1);
    expect(building(k, hit!.id)?.damage).toBeUndefined();
  });

  it('donnent toujours les mêmes ruines pour le même fait', () => {
    const a = village();
    const b = village();
    expect(applyCalamity(a, 2, 'soir-1', T0).ruined).toEqual(applyCalamity(b, 2, 'soir-1', T0).ruined);
  });
});

describe('advance : rejouer les faits du natif', () => {
  it('compte le revenu passif', () => {
    const k = newKingdom(T0, 1);
    advance(k, [], T0 + 10 * HOUR);
    expect(k.res.wood).toBeCloseTo(190);
    expect(k.res.brick).toBeCloseTo(50);
  });

  it('applique chaque fait une seule fois, dans l’ordre du temps', () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 1, 0);
    const facts: Fact[] = [
      { kind: 'calamity', id: 'c1', at: T0 + 5 * HOUR, level: 1 },
      { kind: 'focus', id: 'f1', start: T0 + HOUR, end: T0 + HOUR + 25 * 60_000, stopped: false },
    ];
    const r1 = advance(k, facts, T0 + 6 * HOUR);
    expect(r1.done).toHaveLength(1);
    expect(r1.calamities).toHaveLength(1);
    expect(r1.calamities[0]?.damaged).toHaveLength(1);
    const r2 = advance(k, facts, T0 + 7 * HOUR);
    expect(r2.done).toHaveLength(0);
    expect(r2.calamities).toHaveLength(0);
  });

  it('garde pour plus tard un fait daté dans le futur', () => {
    const k = newKingdom(T0, 1);
    const facts: Fact[] = [{ kind: 'calamity', id: 'c1', at: T0 + 2 * HOUR, level: 1 }];
    expect(advance(k, facts, T0 + HOUR).calamities).toHaveLength(0);
    expect(advance(k, facts, T0 + 3 * HOUR).calamities).toHaveLength(1);
  });

  it('une session arrêtée compte quand même ses minutes', () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 1, 0);
    advance(k, [{ kind: 'focus', id: 'f1', start: T0, end: T0 + 10 * 60_000, stopped: true }], T0 + HOUR);
    expect(k.queue[0]?.minutesLeft).toBe(15);
  });
});

describe('la zone constructible', () => {
  /** Des maisons partout où il en tient une : la cité est pleine jusqu'au rempart. Rend leur nombre. */
  function fill(k: Kingdom): number {
    let n = 0;
    for (let at = nearestFree(k, 'house'); at; at = nearestFree(k, 'house')) {
      k.buildings.push({ id: k.nextId++, type: 'house', i: at.i, j: at.j, state: 'built' });
      n++;
    }
    return n;
  }

  it('la tour pousse le rempart : un anneau au départ, un de plus à chaque étage de RAMPART_FLOORS, pour de bon', () => {
    const k = rich(newKingdom(T0, 5));
    expect(zoneRings(k)).toBe(1);
    expect(nextRampart(k)).toBe(18);
    // Les paliers n'ouvrent plus rien.
    k.tier = 3;
    expect(zoneRings(k)).toBe(1);
    k.floors = 17;
    expect(zoneRings(k)).toBe(1);
    k.floors = 18;
    expect(zoneRings(k)).toBe(2);
    expect(nextRampart(k)).toBe(52);
    // Un étage perdu sous une calamité ne reprend pas l'anneau.
    applyCalamity(k, 3, 'c-rempart', T0);
    expect(k.floors).toBe(17);
    expect(zoneRings(k)).toBe(2);
    k.floors = 172;
    expect(zoneRings(k)).toBe(6);
    expect(nextRampart(k)).toBe(215);
  });

  it('une cité pleine n’ouvre rien : elle attend la tour', () => {
    const k = rich(newKingdom(T0, 5));
    // 60 parcelles dans le premier anneau, 6 prises par le socle.
    expect(fill(k)).toBe(54);
    expect(zoneRings(k)).toBe(1);
    expect(nearestFree(k, 'brickworks')).toBeNull();
    expect(startBuild(k, 'house', 0, 2)).toEqual({ ok: false, error: 'outside' });
    k.floors = 18;
    expect(nearestFree(k, 'house')?.j).toBe(2);
  });

  it('pleine, elle n’est jamais bloquée : faute de place pour une briqueterie, celle de départ prend un niveau', () => {
    const k = newKingdom(T0, 5);
    fill(k);
    k.floors = 8;
    k.res = { wood: 200, brick: 100, marble: 0 };
    // L'étage 9 coûte 110 briques, la briqueterie n'en garde que 100 : attendre ne suffit pas.
    expect(startFloor(k)).toEqual({ ok: false, error: 'cost' });
    expect(workshopsNeeded(k, nextFloor(k).cost)).toEqual({ brick: 1 });
    expect(nearestFree(k, 'brickworks')).toBeNull();
    const works = workshopToLevel(k, 'brickworks')!;
    expect(works.base).toBe(true);
    expect(startUpgrade(k, works.id)).toEqual({ ok: true, id: works.id });
    expect(k.res.wood).toBe(80);
    // Pendant les travaux, elle ne produit et ne garde rien.
    expect(ratesPerHour(k).brick).toBe(0);
    expect(storeCap(k).brick).toBe(0);
    applyFocus(k, 90);
    expect(works).toMatchObject({ type: 'brickworks', state: 'built', lvl: 2, base: true });
    expect(ratesPerHour(k).brick).toBe(4);
    expect(storeCap(k).brick).toBe(200);
    collect(k, k.clock + 5 * HOUR);
    expect(k.res.brick).toBe(120);
    expect(startFloor(k).ok).toBe(true);
    // Le niveau suivant va au plus petit atelier : ici le même, puisqu'il est seul.
    expect(workshopToLevel(k, 'brickworks')).toBe(works);
    expect(workshopToLevel(k, 'house')).toBeUndefined();
  });
});

describe('une sauvegarde du quadrillage', () => {
  // Le socle et une ville d'avant le 14 décembre, en cases : la tour en (0, 0), les rues en carré.
  const old: [BuildingType, number, number][] = [
    ['house', -1, 4], ['house', 4, -1], ['sawmill', -4, 3], ['brickworks', 3, -3],
    ['house', 2, 4], ['house', 1, -4], ['brickHouse', -5, 2], ['villa', 4, 3], ['villa', -6, -4],
    ['quarry', -1, -7], ['palace', 5, -4], ['garden', 2, 5], ['house', 6, 1], ['house', 7, 2], ['sawmill', -7, 4],
  ];
  function saved(): Kingdom {
    const k = newKingdom(T0, 9);
    k.tier = 3;
    k.buildings = old.map(([type, i, j], n) => ({ id: n + 1, type, i, j, state: 'built' as const, ...(n < 4 ? { base: true } : {}) }));
    k.nextId = old.length + 1;
    delete k.plan;
    return k;
  }

  it('passe sur les parcelles une fois : chaque bâtiment y tient, sans chevauchement, près de là où il était', () => {
    const k = saved();
    k.buildings[4]!.damage = 1;
    k.buildings[5]!.state = 'ruin';
    expect(settle(k)).toBe(true);
    expect(k.plan).toBe('fan');
    const lots = k.buildings.flatMap((b) => footprint(b.type, b.i, b.j).map(([i, j]) => `${i},${j}`));
    expect(new Set(lots).size).toBe(lots.length);
    const rings = zoneRings(k);
    old.forEach(([type, i, j], n) => {
      const b = building(k, n + 1)!;
      expect(b.type).toBe(type);
      expect(fanFits(b.type, b.i, b.j), `${type} ${n + 1}`).toBe(true);
      expect(b.j + BUILDINGS[type].d).toBeLessThanOrEqual(2 * rings);
      // Du milieu de ses cases au milieu de sa parcelle : jamais plus de quelques maisons de distance.
      const [x, z] = fanCenter(b.type, b.i, b.j);
      const { w, d } = BUILDINGS[type];
      const far = Math.hypot(x - (i + (w - 1) / 2) * 2.5, z - (j + (d - 1) / 2) * 2.5);
      expect(far, `${type} ${n + 1}`).toBeLessThan(12);
    });
    // Rien d'autre ne change : ni l'état, ni les dégâts, ni le socle.
    expect(k.buildings[4]).toMatchObject({ state: 'built', damage: 1 });
    expect(k.buildings[5]).toMatchObject({ state: 'ruin' });
    expect(k.buildings.filter((b) => b.base)).toHaveLength(4);
  });

  it('ne range qu’une fois : rouverte, la cité ne bouge plus, et elle donne toujours le même rangement', () => {
    const k = saved();
    settle(k);
    const after = JSON.stringify(k.buildings);
    expect(settle(k)).toBe(false);
    expect(JSON.stringify(k.buildings)).toBe(after);
    const again = saved();
    settle(again);
    expect(JSON.stringify(again.buildings)).toBe(after);
  });
});

describe('la fiche d’un bâtiment : ce bâtiment d’abord', () => {
  function withSites(): { k: Kingdom; a: number; b: number } {
    const k = rich(newKingdom(T0, 3));
    const ids: number[] = [];
    for (let n = 0; n < 2; n++) {
      const at = nearestFree(k, 'house')!;
      ids.push((startBuild(k, 'house', at.i, at.j) as { id: number }).id);
    }
    return { k, a: ids[0]!, b: ids[1]! };
  }

  it('fait passer un chantier en tête de file, sans perdre l’avancée de celui qu’il double', () => {
    const { k, a, b } = withSites();
    applyFocus(k, 10);
    expect(putFirst(k, b).ok).toBe(true);
    expect(k.queue.map((q) => (q.kind === 'building' ? q.id : 0))).toEqual([b, a]);
    expect(k.queue[1]!.minutesLeft).toBe(15);
  });

  it('met en file la réparation d’un bâtiment abîmé, en tête', () => {
    const { k, a } = withSites();
    const house = k.buildings.find((x) => x.state === 'built' && !x.base) ?? k.buildings.find((x) => x.type === 'house')!;
    house.base = undefined;
    house.damage = 1;
    expect(putFirst(k, house.id).ok).toBe(true);
    expect(k.queue[0]).toMatchObject({ kind: 'building', id: house.id, repair: true, minutesLeft: repairMinutes('house', 1) });
    expect(k.queue[1]).toMatchObject({ id: a });
  });

  it('relève une ruine en tête de file', () => {
    const { k } = withSites();
    const house = k.buildings.find((x) => x.type === 'house')!;
    house.state = 'ruin';
    expect(putFirst(k, house.id).ok).toBe(true);
    expect(house.state).toBe('site');
    expect(k.queue[0]).toMatchObject({ id: house.id, rebuild: true, minutesLeft: rebuildMinutes('house') });
  });

  it('relever et réparer ne prennent pas de place : la file n’est pleine que de chantiers payés', () => {
    const k = rich(newKingdom(T0, 4));
    for (let n = 0; n < 3; n++) {
      const p = nearestFree(k, 'house')!;
      startBuild(k, 'house', p.i, p.j);
    }
    expect(queueFull(k)).toBe(true);
    // Trois chantiers payés : une réparation entre quand même, en tête.
    const p = nearestFree(k, 'house')!;
    k.buildings.push({ id: k.nextId++, type: 'house', i: p.i, j: p.j, state: 'built', damage: 1 });
    const hurt = k.buildings.at(-1)!;
    expect(putFirst(k, hurt.id).ok).toBe(true);
    expect(k.queue[0]).toMatchObject({ id: hurt.id, repair: true });
    expect(k.queue.length).toBe(4);
    // Et des réparations en file ne bloquent pas un nouveau chantier.
    const k2 = rich(newKingdom(T0, 4));
    for (let n = 0; n < 3; n++) {
      const at = nearestFree(k2, 'house')!;
      k2.buildings.push({ id: k2.nextId++, type: 'house', i: at.i, j: at.j, state: 'ruin' });
    }
    repairAll(k2);
    expect(k2.queue.length).toBe(3);
    expect(queueFull(k2)).toBe(false);
    const at = nearestFree(k2, 'house')!;
    expect(startBuild(k2, 'house', at.i, at.j).ok).toBe(true);
  });

  it('un bâtiment intact n’a rien à faire passer', () => {
    const k = rich(newKingdom(T0, 3));
    expect(putFirst(k, k.buildings[0]!.id)).toEqual({ ok: false, error: 'intact' });
  });
});

describe('déplacer un bâtiment', () => {
  const at = (k: Kingdom, id: number) => ({ i: building(k, id)!.i, j: building(k, id)!.j });

  it('gratuit : rien ne se paie, et il peut glisser d’une parcelle sur sa propre place', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    const res = { ...k.res };
    expect(moveBuilding(k, saw.id, 5, 0)).toEqual({ ok: true, id: saw.id });
    expect(moveBuilding(k, saw.id, 6, 0)).toEqual({ ok: true, id: saw.id });
    expect(k.res).toEqual(res);
    expect(at(k, saw.id)).toEqual({ i: 6, j: 0 });
    expect(buildingAt(k, 5, 0)).toBeUndefined();
    expect(buildingAt(k, 7, 0)?.id).toBe(saw.id);
    expect(ratesPerHour(k)).toEqual({ wood: 3, brick: 2, marble: 0 });
  });

  it('refuse une parcelle prise, un rayon, le hors zone et un bâtiment inconnu', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    expect(moveBuilding(k, saw.id, 25, 0)).toEqual({ ok: false, error: 'taken' });
    expect(moveBuilding(k, saw.id, 9, 0)).toEqual({ ok: false, error: 'street' });
    expect(moveBuilding(k, saw.id, 0, 2)).toEqual({ ok: false, error: 'outside' });
    expect(moveBuilding(k, 999, 1, 0)).toEqual({ ok: false, error: 'notBuilt' });
    expect(at(k, saw.id)).toEqual({ i: 3, j: 0 });
    expect(moveError(k, saw.id, 1, 0)).toBe(null);
  });

  it('un chantier garde sa place en file et son avancée', () => {
    const k = newKingdom(T0, 1);
    const id = (startBuild(k, 'house', 1, 0) as { id: number }).id;
    applyFocus(k, 10);
    expect(moveBuilding(k, id, 5, 0).ok).toBe(true);
    expect(building(k, id)!.state).toBe('site');
    expect(k.queue[0]).toMatchObject({ kind: 'building', id, minutesLeft: 15 });
    applyFocus(k, 15);
    expect(building(k, id)!.state).toBe('built');
    expect(population(k)).toBe(15);
  });

  it('une ruine ou un bâtiment abîmé garde ses dégâts', () => {
    const k = newKingdom(T0, 1);
    const [a, b] = k.buildings.filter((x) => x.type === 'house');
    a!.damage = 1;
    b!.state = 'ruin';
    b!.struck = 'fire';
    expect(moveBuilding(k, a!.id, 1, 0).ok).toBe(true);
    expect(moveBuilding(k, b!.id, 5, 0).ok).toBe(true);
    expect(building(k, a!.id)).toMatchObject({ i: 1, j: 0, state: 'built', damage: 1 });
    expect(building(k, b!.id)).toMatchObject({ i: 5, j: 0, state: 'ruin', struck: 'fire' });
  });
});

describe('le blocage dure le temps du chantier', () => {
  it('en minutes entières, arrondies vers le haut, sans plafond', () => {
    expect(sessionMinutes(25)).toBe(25);
    expect(sessionMinutes(6.25)).toBe(7);
    expect(sessionMinutes(floorSpec(50).focusMin)).toBe(280);
    expect(sessionMinutes(0)).toBe(1);
  });

  it('le chantier lancé passe devant ceux qui attendent, et le blocage le finit pile', () => {
    const k = rich(newKingdom(T0, 3));
    const at = nearestFree(k, 'brickworks')!;
    startBuild(k, 'brickworks', at.i, at.j);
    const p = nearestFree(k, 'house')!;
    const house = (startBuild(k, 'house', p.i, p.j) as { id: number }).id;
    const left = siteFirst(k, house);
    expect(left).toBe(BUILDINGS.house.focusMin);
    const r = applyFocus(k, sessionMinutes(left));
    expect(r.done).toEqual([{ kind: 'building', id: house, rebuild: false, upgrade: false, repair: false }]);
    expect(r.wasted).toBe(0);
    // La briqueterie attend toujours, entière.
    expect(k.queue[0]).toMatchObject({ minutesLeft: BUILDINGS.brickworks.focusMin });
  });

  it('un étage passe devant, après ceux qui attendaient déjà', () => {
    const k = rich(newKingdom(T0, 3));
    const p = nearestFree(k, 'house')!;
    startBuild(k, 'house', p.i, p.j);
    startFloor(k);
    startFloor(k);
    const left = floorsFirst(k);
    expect(left).toBe(floorSpec(1).focusMin + floorSpec(2).focusMin);
    expect(k.queue.map((q) => q.kind)).toEqual(['floor', 'floor', 'building']);
    applyFocus(k, sessionMinutes(left));
    expect(k.floors).toBe(2);
    expect(k.queue[0]).toMatchObject({ kind: 'building', minutesLeft: BUILDINGS.house.focusMin });
  });
});

describe('tout réparer d’un coup', () => {
  function struck(): { k: Kingdom; paid: number; ruin: number; hurt: number; other: number } {
    const k = rich(newKingdom(T0, 5));
    const p = nearestFree(k, 'house')!;
    const paid = (startBuild(k, 'house', p.i, p.j) as { id: number }).id;
    const add = (type: BuildingType, more: object) => {
      const at = nearestFree(k, type)!;
      k.buildings.push({ id: k.nextId++, type, i: at.i, j: at.j, state: 'built', ...more });
      return k.buildings.at(-1)!.id;
    };
    const hurt = add('sawmill', { damage: 1 });
    const ruin = add('house', { state: 'ruin' });
    const other = add('brickworks', { damage: 2 });
    return { k, paid, ruin, hurt, other };
  }

  it('compte ce qu’il reste, en file ou pas encore', () => {
    const { k } = struck();
    const all = rebuildMinutes('house') + repairMinutes('sawmill', 1) + repairMinutes('brickworks', 2);
    expect(repairsWork(k)).toEqual({ left: all, total: all, count: 3 });
    // Un chantier payé est en tête : les réparations ne passent pas devant d'elles-mêmes.
    expect(repairsDue(k)).toBe(false);
    k.queue.length = 0;
    expect(repairsDue(k)).toBe(true);
  });

  it('met tout en file devant les chantiers payés, les ruines d’abord, et le blocage répare toute la cité', () => {
    const { k, paid, ruin, hurt, other } = struck();
    const left = repairAll(k);
    expect(left).toBe(repairsWork(k).left);
    expect(k.queue[0]).toMatchObject({ id: ruin, rebuild: true });
    expect(k.queue.at(-1)).toMatchObject({ id: paid });
    expect(building(k, ruin)!.state).toBe('site');
    const r = applyFocus(k, sessionMinutes(left));
    expect(r.done.map((d) => d.kind === 'building' && d.id).sort()).toEqual([ruin, hurt, other].sort());
    expect(repairsWork(k).count).toBe(0);
    expect(damageable(k).every((b) => !b.damage)).toBe(true);
    // Le chantier payé n'a reçu que les miettes de l'arrondi.
    expect(k.queue.length).toBe(1);
    expect(k.queue[0]!.minutesLeft).toBeGreaterThan(BUILDINGS.house.focusMin - 1);
  });

  it('le bâtiment qu’on a touché passe tout devant', () => {
    const { k, hurt } = struck();
    repairAll(k, hurt);
    expect(k.queue[0]).toMatchObject({ id: hurt, repair: true });
  });

  it('arrêté en route, il reprend où il en était', () => {
    const { k } = struck();
    const left = repairAll(k);
    applyFocus(k, 5);
    expect(repairsWork(k).left).toBeCloseTo(left - 5);
    expect(repairAll(k)).toBeCloseTo(left - 5);
    expect(repairsDue(k)).toBe(true);
  });
});
