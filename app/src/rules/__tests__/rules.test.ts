import { describe, expect, it } from 'vitest';
import {
  Fact, Kingdom, advance, applyCalamity, applyFocus, nearestFree, newKingdom, placeError, population, previewFocus,
  START, cellsNearFirst, creekOf, isCreek, placeContext, ratesPerHour, hitsFor, startBuild, startFloor, startRebuild, zoneRadius,
  building, buildingAt, damageable, standingCount, startUpgrade, upgradable, upgradeError, upgradeSpec, tierUnlocks, settle, footprint,
  putFirst, repairMinutes, rebuildMinutes, moveBuilding, moveError, EMBELLISH, embellishLevel, floorRecord, nextEmbellish,
  BUILDINGS, BUILD_MENU, ZONE_MAX_FILL, buildable, doorSide, inZone, isPlaza, occupied,
  planData, streetClass,
} from '../index';

const HOUR = 3_600_000;
const T0 = Date.UTC(2026, 11, 8, 8);

function rich(k: Kingdom): Kingdom {
  k.res = { wood: 10_000, brick: 10_000, marble: 10_000 };
  return k;
}

describe('le royaume de départ', () => {
  it('a 2 maisons, une scierie, une briqueterie, 10 habitants, 50 bois et 20 briques', () => {
    const k = newKingdom(T0, 1);
    expect(k.buildings.map((b) => b.type).sort()).toEqual(['brickworks', 'house', 'house', 'sawmill']);
    expect(k.buildings.every((b) => b.base)).toBe(true);
    expect(population(k)).toBe(10);
    expect(k.res).toEqual({ wood: 50, brick: 20, marble: 0 });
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
    const r = startBuild(k, 'house', 2, 4);
    expect(r.ok).toBe(true);
    expect(k.res.wood).toBe(10);
    expect(population(k)).toBe(10);
    applyFocus(k, 24);
    expect(population(k)).toBe(10);
    applyFocus(k, 1);
    expect(population(k)).toBe(15);
  });

  it('refuse ce qui manque, ce qui est verrouillé, une file pleine, une case prise, une rue, la place ou hors zone', () => {
    const k = newKingdom(T0, 1);
    expect(startBuild(k, 'sawmill', 2, 4)).toEqual({ ok: true, id: 5 });
    expect(startBuild(k, 'house', 1, 4)).toEqual({ ok: false, error: 'cost' });
    rich(k);
    expect(startBuild(k, 'villa', 2, 4)).toEqual({ ok: false, error: 'locked' });
    expect(startBuild(k, 'house', 3, 4)).toEqual({ ok: false, error: 'taken' });
    expect(startBuild(k, 'house', 1, 1)).toEqual({ ok: false, error: 'tower' });
    // La place autour de la tour reste libre, et on ne bâtit pas sur une avenue.
    expect(startBuild(k, 'house', 0, 3)).toEqual({ ok: false, error: 'tower' });
    expect(startBuild(k, 'house', -4, 0)).toEqual({ ok: false, error: 'street' });
    expect(startBuild(k, 'house', 4, 4)).toEqual({ ok: false, error: 'outside' });
    expect(startBuild(k, 'house', 1, -4).ok).toBe(true);
    expect(startFloor(k).ok).toBe(true);
    expect(startBuild(k, 'house', 3, 3)).toEqual({ ok: false, error: 'queueFull' });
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

  it('les grands bâtiments prennent 2 x 2 cases', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 2;
    expect(startBuild(k, 'villa', 2, 4).ok).toBe(true);
    expect(placeError(k, 'house', 3, 5)).toBe('taken');
    expect(placeError(k, 'house', 1, 4)).toBe(null);
  });

  it('pas dans le fleuve', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 3;
    const creek = creekOf(k.seed);
    // Le fleuve passe loin derrière la ville : hors de la zone de l'Empire, seule une zone qui a encore
    // grandi (bâtiments nombreux) l'atteint.
    expect(cellsNearFirst(11).some(([i, j]) => isCreek(creek, i, j))).toBe(false);
    const wet = cellsNearFirst(18).find(([i, j]) => isCreek(creek, i, j) && buildable(i, j))!;
    expect(wet).toBeDefined();
    expect(placeError(k, 'house', wet[0], wet[1], { ...placeContext(k), radius: 18 })).toBe('water');
  });

  it('le socle de départ est toujours au sec, quelle que soit la graine', () => {
    for (let seed = 0; seed < 3000; seed++) {
      const creek = creekOf(seed * 104_729);
      for (const b of START.base) expect(isCreek(creek, b.i, b.j), `graine ${seed}, ${b.type}`).toBe(false);
    }
  });

  it('le socle de départ tient sur le plan : hors de la place et des rues, chaque maison face à son avenue', () => {
    const k = newKingdom(T0, 1);
    expect(settle(k)).toBe(false);
    for (const b of k.buildings) {
      for (const [i, j] of footprint(b.type, b.i, b.j)) expect(buildable(i, j), `${b.type} en ${i}, ${j}`).toBe(true);
    }
    // Chaque maison a sa porte sur une des deux avenues de devant, sur une face que montre la vue d'accueil.
    expect(doorSide(-1, 4, 1, 1)).toEqual([1, 0]);
    expect(doorSide(4, -1, 1, 1)).toEqual([0, 1]);
    // Entre les deux avenues, trois cases sur deux restent libres pour une carrière.
    k.tier = 3;
    expect(placeError(k, 'quarry', 1, 4)).toBe(null);
  });
});

describe('améliorer sur place', () => {
  it('maison → maison de brique, villa → palais, pour la différence de prix et de focus', () => {
    expect(upgradeSpec('house')).toEqual({ to: 'brickHouse', cost: { brick: 30 }, focusMin: 20 });
    expect(upgradeSpec('villa')).toEqual({ to: 'palace', cost: { brick: 20, marble: 60 }, focusMin: 30 });
    expect(upgradeSpec('brickHouse')).toBe(null);
    expect(upgradeSpec('sawmill')).toBe(null);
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
    expect(house).toMatchObject({ type: 'brickHouse', state: 'site', base: true, i: -1, j: 4 });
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
    expect(buildingAt(k, -1, 4)?.type).toBe('house');
    expect(buildingAt(k, 0, 0)).toBeUndefined();
    k.res = { wood: 1e4, brick: 1e4, marble: 1e4 };
    k.tier = 2;
    const r = startBuild(k, 'villa', 2, 4);
    expect(buildingAt(k, 3, 5)?.id).toBe(r.ok ? r.id : -1);
  });

  it('les emprises en largeur × profondeur : une scierie prend deux cases le long de i, une carrière 3 × 2', () => {
    expect(footprint('sawmill', 4, 1)).toEqual([[4, 1], [5, 1]]);
    expect(footprint('quarry', 0, 0)).toHaveLength(6);
    const k = rich(newKingdom(T0, 1));
    const saw = startBuild(k, 'sawmill', 2, 4);
    expect(saw.ok).toBe(true);
    expect(buildingAt(k, 3, 4)?.type).toBe('sawmill');
    expect(placeError(k, 'house', 3, 4)).toBe('taken');
  });

  it("range une vieille sauvegarde où deux bâtiments se chevauchent : le plus récent bouge, au plus près", () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    // Avant le 8 décembre, la scierie faisait une case : une maison a pu être posée juste à côté.
    k.buildings.push({ id: k.nextId++, type: 'house', i: saw.i + 1, j: saw.j, state: 'built' });
    expect(settle(k)).toBe(true);
    const house = k.buildings[k.buildings.length - 1]!;
    expect([saw.i, saw.j]).toEqual([START.base[2]!.i, START.base[2]!.j]);
    expect(buildingAt(k, house.i, house.j)).toBe(house);
    expect(Math.abs(house.i - saw.i - 1) + Math.abs(house.j - saw.j)).toBeLessThanOrEqual(2);
    expect(settle(k)).toBe(false);
  });

  it('refuse un chantier, une ruine, un bâtiment sans suite et une file pleine', () => {
    const k = rich(newKingdom(T0, 1));
    k.tier = 1;
    const sawmill = k.buildings.find((b) => b.type === 'sawmill')!;
    expect(upgradeError(k, sawmill.id)).toBe('top');
    const r = startBuild(k, 'house', 2, 4);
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
    startBuild(k, 'house', 2, 4);
    startBuild(k, 'house', 1, -4);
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

  it('dit ce que chaque palier débloque : ses bâtiments et 2 cases de plus autour', () => {
    expect(tierUnlocks(0)).toEqual({ types: ['house', 'sawmill', 'brickworks', 'garden'], ring: 0 });
    expect(tierUnlocks(1)).toEqual({ types: ['brickHouse'], ring: 2 });
    expect(tierUnlocks(2)).toEqual({ types: ['villa'], ring: 2 });
    expect(tierUnlocks(3)).toEqual({ types: ['quarry', 'palace'], ring: 2 });
  });

  it("l'aperçu ne change rien au royaume", () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 2, 4);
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
  it('compte le revenu passif, sans plafond', () => {
    const k = newKingdom(T0, 1);
    advance(k, [], T0 + 10 * HOUR);
    expect(k.res.wood).toBeCloseTo(80);
    expect(k.res.brick).toBeCloseTo(40);
  });

  it('applique chaque fait une seule fois, dans l’ordre du temps', () => {
    const k = rich(newKingdom(T0, 1));
    startBuild(k, 'house', 2, 4);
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
    startBuild(k, 'house', 2, 4);
    advance(k, [{ kind: 'focus', id: 'f1', start: T0, end: T0 + 10 * 60_000, stopped: true }], T0 + HOUR);
    expect(k.queue[0]?.minutesLeft).toBe(15);
  });
});

describe('la zone constructible', () => {
  it('grandit à chaque palier, puis avec le royaume', () => {
    const k = newKingdom(T0, 1);
    expect(zoneRadius(k)).toBe(5);
    k.tier = 3;
    expect(zoneRadius(k)).toBe(11);
  });

  const free = (k: Kingdom, r: number) =>
    cellsNearFirst(r).filter(([i, j]) => buildable(i, j) && !isCreek(creekOf(k.seed), i, j)).length;

  it(`ne se remplit jamais à plus de ${ZONE_MAX_FILL * 100} % des cases où l'on peut bâtir, et garde une place pour chaque bâtiment de Bâtir`, () => {
    const k = rich(newKingdom(T0, 5));
    k.tier = 3;
    const types = ['house', 'house', 'garden', 'sawmill', 'house', 'villa', 'house', 'brickworks', 'quarry', 'villa'] as const;
    for (let n = 0; n < 90; n++) {
      const type = types[n % types.length]!;
      const at = nearestFree(k, type)!;
      expect(at, `${type} n° ${n}`).not.toBeNull();
      k.buildings.push({ id: k.nextId++, type, i: at.i, j: at.j, state: 'built' });
      const r = zoneRadius(k);
      expect(occupied(k).size).toBeLessThanOrEqual(ZONE_MAX_FILL * free(k, r));
      for (const b of k.buildings) {
        for (const [i, j] of footprint(b.type, b.i, b.j)) {
          expect(inZone(i, j, r)).toBe(true);
          expect(buildable(i, j)).toBe(true);
        }
      }
      for (const t of BUILD_MENU) expect(nearestFree(k, t), `plus de place pour ${t} après ${n + 1} bâtiments`).not.toBeNull();
    }
    expect(zoneRadius(k)).toBeGreaterThan(11);
  });
});

describe('le plan de rues', () => {
  it('ne change jamais : la place et les rues réservent les mêmes cases pour tous', () => {
    // La place : 45 cases autour de la tour. Quatre avenues en partent, dans les axes, vers les portes du rempart.
    expect(cellsNearFirst(11).filter(([i, j]) => isPlaza(i, j))).toHaveLength(45);
    expect(cellsNearFirst(5).filter(([i, j]) => buildable(i, j))).toHaveLength(28);
    expect(cellsNearFirst(11).filter(([i, j]) => buildable(i, j))).toHaveLength(192);
    expect(cellsNearFirst(18).filter(([i, j]) => buildable(i, j))).toHaveLength(548);
    expect(streetClass(-5, 0)).toBe(2);
    expect(streetClass(0, 4)).toBe(2);
    // Une enceinte à six cases de la tour, une ruelle en travers de l'îlot suivant, et rien dans un îlot.
    expect(streetClass(3, 6)).toBe(1);
    expect(streetClass(5, 7)).toBe(0);
    expect(streetClass(2, 4)).toBeUndefined();
  });

  it('se dessine avec la ville : les avenues toujours, une rue dès qu’un bâtiment la borde', () => {
    const k = newKingdom(T0, 1);
    const start = planData(occupied(k), zoneRadius(k));
    expect(start.exits).toHaveLength(4);
    expect(start.edges.some((e) => e[5] === 2)).toBe(true);
    // Les cases réservées couvrent la place et les rues de la zone : aucune case du socle n'en fait partie.
    const reserved = new Set(start.cells.map(([i, j]) => `${i},${j}`));
    expect(reserved.has('0,3')).toBe(true);
    expect(reserved.has('-5,0')).toBe(true);
    for (const cell of occupied(k)) expect(reserved.has(cell)).toBe(false);
    // Une maison contre la première enceinte : la rue qu'elle borde se trace, reliée à la place.
    const rings = (d: typeof start) => d.edges.filter((e) => e[5] === 1).length;
    k.tier = 1;
    k.buildings.push({ id: k.nextId++, type: 'house', i: 2, j: 5, state: 'built' });
    const later = planData(occupied(k), zoneRadius(k));
    expect(rings(later)).toBeGreaterThan(rings(start));
    expect(later.edges.length).toBeGreaterThan(start.edges.length);
  });

  it('range une cité d’avant le plan : ce qui est sur la place ou sur une rue va sur l’îlot le plus proche, une fois', () => {
    const k = newKingdom(T0, 9);
    k.tier = 3;
    // Le socle d'avant le 14 décembre, contre la tour, et une ville posée sans plan autour.
    const old: [typeof k.buildings[number]['type'], number, number][] = [
      ['house', -3, -1], ['house', -3, 1], ['sawmill', -2, 3], ['brickworks', 1, -3],
      ['house', 3, 0], ['house', 3, 1], ['house', 0, 4], ['brickHouse', -5, 0], ['villa', 4, 3], ['villa', -6, -4],
      ['quarry', -1, -6], ['palace', 5, -3], ['garden', 2, 5], ['house', 6, 0], ['house', 7, 2], ['sawmill', -7, 4],
    ];
    k.buildings = old.map(([type, i, j], n) => ({ id: n + 1, type, i, j, state: 'built' as const }));
    k.nextId = old.length + 1;
    const kept = k.buildings.filter((b) => footprint(b.type, b.i, b.j).every(([i, j]) => buildable(i, j))).map((b) => ({ ...b }));
    expect(kept.length).toBeGreaterThan(0);
    expect(kept.length).toBeLessThan(old.length);
    expect(settle(k)).toBe(true);
    const cells = k.buildings.flatMap((b) => footprint(b.type, b.i, b.j).map(([i, j]) => `${i},${j}`));
    expect(new Set(cells).size).toBe(cells.length);
    const r = zoneRadius(k);
    for (const b of k.buildings) {
      for (const [i, j] of footprint(b.type, b.i, b.j)) {
        expect(buildable(i, j), `${b.type} ${b.id} en ${i}, ${j}`).toBe(true);
        expect(inZone(i, j, r)).toBe(true);
      }
    }
    // Ceux qui étaient bien placés n'ont pas bougé, et personne ne va loin : au plus 4 cases.
    for (const b of kept) expect(building(k, b.id)).toMatchObject({ i: b.i, j: b.j });
    old.forEach(([type, i, j], n) => {
      const b = building(k, n + 1)!;
      expect(Math.hypot(b.i - i, b.j - j), `${type} ${n + 1}`).toBeLessThanOrEqual(4 + BUILDINGS[type].w);
    });
    expect(settle(k)).toBe(false);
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

  it('file pleine : sort une réparation pas entamée, jamais un chantier payé', () => {
    const k = rich(newKingdom(T0, 3));
    const houses = k.buildings.filter((x) => x.type === 'house');
    expect(houses.length).toBeGreaterThanOrEqual(1);
    for (let n = 0; n < 2; n++) {
      const at = nearestFree(k, 'house')!;
      startBuild(k, 'house', at.i, at.j);
    }
    const ruin = houses[0]!;
    ruin.state = 'ruin';
    putFirst(k, ruin.id);
    expect(k.queue.length).toBe(3);
    // Une autre maison abîmée : la reconstruction pas entamée cède sa place, la ruine redevient ruine.
    const at = nearestFree(k, 'house')!;
    k.buildings.push({ id: k.nextId++, type: 'house', i: at.i, j: at.j, state: 'built', damage: 1 });
    const hurt = k.buildings.at(-1)!;
    expect(putFirst(k, hurt.id).ok).toBe(true);
    expect(k.queue[0]).toMatchObject({ id: hurt.id, repair: true });
    expect(k.queue.some((q) => q.kind === 'building' && q.id === ruin.id)).toBe(false);
    expect(ruin.state).toBe('ruin');
    // Plus rien qu'on puisse sortir : trois chantiers payés.
    const k2 = rich(newKingdom(T0, 4));
    for (let n = 0; n < 3; n++) {
      const p = nearestFree(k2, 'house')!;
      startBuild(k2, 'house', p.i, p.j);
    }
    const p = nearestFree(k2, 'house')!;
    k2.buildings.push({ id: k2.nextId++, type: 'house', i: p.i, j: p.j, state: 'built', damage: 1 });
    expect(putFirst(k2, k2.buildings.at(-1)!.id)).toEqual({ ok: false, error: 'queueFull' });
  });

  it('un bâtiment intact n’a rien à faire passer', () => {
    const k = rich(newKingdom(T0, 3));
    expect(putFirst(k, k.buildings[0]!.id)).toEqual({ ok: false, error: 'intact' });
  });
});

describe('déplacer un bâtiment', () => {
  const at = (k: Kingdom, id: number) => ({ i: building(k, id)!.i, j: building(k, id)!.j });

  it('gratuit : rien ne se paie, et il peut glisser d’une case sur sa propre place', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    const res = { ...k.res };
    expect(moveBuilding(k, saw.id, 1, 4)).toEqual({ ok: true, id: saw.id });
    expect(moveBuilding(k, saw.id, 2, 4)).toEqual({ ok: true, id: saw.id });
    expect(k.res).toEqual(res);
    expect(at(k, saw.id)).toEqual({ i: 2, j: 4 });
    expect(buildingAt(k, 1, 4)).toBeUndefined();
    expect(buildingAt(k, 3, 4)?.id).toBe(saw.id);
    expect(ratesPerHour(k)).toEqual({ wood: 3, brick: 2, marble: 0 });
  });

  it('refuse une case prise, la tour, une rue, le hors zone et un bâtiment inconnu', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    expect(moveBuilding(k, saw.id, 3, -3)).toEqual({ ok: false, error: 'taken' });
    expect(moveBuilding(k, saw.id, 1, 1)).toEqual({ ok: false, error: 'tower' });
    expect(moveBuilding(k, saw.id, -5, 0)).toEqual({ ok: false, error: 'street' });
    expect(moveBuilding(k, saw.id, 4, 4)).toEqual({ ok: false, error: 'outside' });
    expect(moveBuilding(k, 999, 2, 4)).toEqual({ ok: false, error: 'notBuilt' });
    expect(at(k, saw.id)).toEqual({ i: -4, j: 3 });
    expect(moveError(k, saw.id, 2, 4)).toBe(null);
  });

  it('un chantier garde sa place en file et son avancée', () => {
    const k = newKingdom(T0, 1);
    const id = (startBuild(k, 'house', 2, 4) as { id: number }).id;
    applyFocus(k, 10);
    expect(moveBuilding(k, id, 1, -4).ok).toBe(true);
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
    expect(moveBuilding(k, a!.id, 2, 4).ok).toBe(true);
    expect(moveBuilding(k, b!.id, 1, -4).ok).toBe(true);
    expect(building(k, a!.id)).toMatchObject({ i: 2, j: 4, state: 'built', damage: 1 });
    expect(building(k, b!.id)).toMatchObject({ i: 1, j: -4, state: 'ruin', struck: 'fire' });
  });
});
