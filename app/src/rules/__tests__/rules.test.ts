import { describe, expect, it } from 'vitest';
import {
  BuildingType, Fact, Kingdom, advance, applyCalamity, applyFocus, nearestFree, newKingdom, placeError, population, previewFocus,
  placeContext, nightCap, ratesPerHour, startBuild, strikesAhead, startFloor, startRebuild, zoneRings,
  building, buildingAt, damageable, standingCount, startUpgrade, upgradeError, upgradeSpec, tierUnlocks, settle,
  closeSites, repairMinutes, rebuildMinutes, moveBuilding, moveError, EMBELLISH, embellishLevel, floorRecord, nextEmbellish,
  embellishProgress, embellishSteps, BUILDINGS, buildingOn, isTower, pickAt, townCenter, townFree, townStart,
  LEVEL_PRICE, collect, nextFloor, nextRampart, storeCap, workshopToLevel, workshopsNeeded,
  CHARM_REACH, HOME_POP, charmsAround, demolish, demolishError, homeLevel, homeLevelAt, homesAround, homesRaised, popOf, wallAt,
  floorNeed, floorSpec, hasSite, levelOf, needCount, needHelp, repairAll, repairsWork, sessionMinutes, toFix,
} from '../index';

const HOUR = 3_600_000;
const T0 = Date.UTC(2026, 11, 8, 8);

function rich(k: Kingdom): Kingdom {
  k.res = { wood: 10_000, brick: 10_000, marble: 10_000 };
  return k;
}

/** Lance un chantier de ce type à la place libre la plus proche de la tour. */
function put(k: Kingdom, type: BuildingType) {
  const at = nearestFree(k, type)!;
  return startBuild(k, type, at.i, at.j);
}

/** Un bâtiment debout tout de suite, à la place libre la plus proche de la tour. */
function stand(k: Kingdom, type: BuildingType, more: object = {}): number {
  const at = nearestFree(k, type)!;
  k.buildings.push({ id: k.nextId++, type, i: at.i, j: at.j, state: 'built', ...more });
  return k.nextId - 1;
}

/** La place libre la plus proche d'un bâtiment, de milieu à milieu, au-delà de `beyond` mètres. */
function beside(k: Kingdom, type: BuildingType, id: number, beyond = 0): { i: number; j: number } {
  const b = building(k, id)!;
  const [x, z] = townCenter(k.seed, b.type, b.i, b.j)!;
  const far = (p: { x: number; z: number }) => Math.hypot(p.x - x, p.z - z);
  return townFree(type, placeContext(k)).filter((p) => far(p) > beyond).sort((a, b2) => far(a) - far(b2))[0]!;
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
      { id: k.nextId++, type: 'market', i: -4, j: 4, state: 'built' },
    );
    const n = standingCount(k);
    expect(n).toMatchObject({ house: 2, sawmill: 1, brickworks: 1, market: 1, fountain: 0, quarry: 0, statue: 0 });
  });
});

describe('lancer un chantier', () => {
  it('paie tout de suite, et le bâtiment attend le focus', () => {
    const k = newKingdom(T0, 1);
    const r = put(k, 'house');
    expect(r.ok).toBe(true);
    expect(k.res.wood).toBe(120);
    expect(population(k)).toBe(10);
    applyFocus(k, 24);
    expect(population(k)).toBe(10);
    applyFocus(k, 1);
    expect(population(k)).toBe(15);
  });

  it('refuse ce qui manque, ce qui est verrouillé, une place prise ou hors du rempart', () => {
    const k = newKingdom(T0, 1);
    const first = nearestFree(k, 'sawmill')!;
    expect(startBuild(k, 'sawmill', first.i, first.j)).toEqual({ ok: true, id: 5 });
    applyFocus(k, BUILDINGS.sawmill.focusMin);
    k.res.wood = 10;
    const at = nearestFree(k, 'house')!;
    expect(startBuild(k, 'house', at.i, at.j)).toEqual({ ok: false, error: 'cost' });
    rich(k);
    expect(startBuild(k, 'market', at.i, at.j)).toEqual({ ok: false, error: 'locked' });
    expect(startBuild(k, 'sawmill', first.i, first.j)).toEqual({ ok: false, error: 'taken' });
    // Un emplacement qui n'existe que derrière le rempart suivant.
    const beyond = townFree('house', { ...placeContext(k), rings: 2 }).at(-1)!;
    expect(startBuild(k, 'house', beyond.i, beyond.j)).toEqual({ ok: false, error: 'outside' });
    expect(startBuild(k, 'house', -1, -1)).toEqual({ ok: false, error: 'street' });
    expect(startBuild(k, 'house', at.i, at.j).ok).toBe(true);
  });

  it('lit le doigt sur le sol : la place libre la plus proche, la place de la tour, ou le dehors', () => {
    const k = newKingdom(T0, 1);
    const at = nearestFree(k, 'house')!;
    const [x, z] = townCenter(k.seed, 'house', at.i, at.j)!;
    const pick = pickAt(k, 'house', x, z);
    expect(pick.err).toBe(null);
    expect(placeError(k, 'house', pick.i, pick.j)).toBe(null);
    // La parcelle qu'on touche, pas une autre.
    expect(pick).toEqual({ ...at, err: null });
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    const [sx, sz] = townCenter(k.seed, 'sawmill', saw.i, saw.j)!;
    expect(buildingOn(k, sx, sz)).toBe(saw);
    expect(buildingOn(k, 0, 3)).toBeUndefined();
    // La place reste libre, et rien ne se pose au-delà du rempart.
    expect(pickAt(k, 'house', 0, 3)).toEqual({ i: -1, j: -1, err: 'tower' });
    expect(pickAt(k, 'house', 500, 0)).toEqual({ i: -1, j: -1, err: 'outside' });
    // La tour répond (-1, -1) quand on la touche : ce n'est la place de personne.
    expect(isTower(-1, -1)).toBe(true);
    expect(isTower(saw.i, saw.j)).toBe(false);
    expect(buildingAt(k, -1, -1)).toBeUndefined();
    expect(buildingAt(k, saw.i, saw.j)).toBe(saw);
  });

  it("l'étage n coûte 20 + 10 n briques et 30 + 5 n minutes", () => {
    const k = rich(newKingdom(T0, 1));
    for (const minutes of [35, 40]) {
      startFloor(k);
      expect(k.queue.map((q) => q.minutesTotal)).toEqual([minutes]);
      applyFocus(k, minutes);
    }
    expect(k.res.brick).toBe(10_000 - 30 - 40);
    expect(k.floors).toBe(2);
    expect(population(k)).toBe(20);
  });

  it('le socle de départ borde la place, et une carrière trouve sa place à côté', () => {
    for (let seed = 1; seed <= 60; seed++) {
      const k = newKingdom(T0, seed);
      expect(k.plan).toBe('lots');
      expect(k.buildings.map((b) => ({ type: b.type, i: b.i, j: b.j }))).toEqual(townStart(seed));
      expect(k.buildings).toHaveLength(4);
      expect(settle(k)).toBe(false);
      for (const b of k.buildings) {
        const [x, z] = townCenter(seed, b.type, b.i, b.j)!;
        expect(Math.hypot(x, z), `${b.type}, graine ${seed}`).toBeLessThan(19);
        expect(placeError(k, b.type, b.i, b.j, placeContext(k, b.id)), b.type).toBe(null);
      }
      expect(nearestFree(k, 'quarry'), `graine ${seed}`).not.toBeNull();
    }
  });
});

describe('une maison évolue seule', () => {
  /** Un royaume riche au dernier palier, et l'une de ses maisons de départ, là où il y a le plus de place autour d'elle. */
  function town(): { k: Kingdom; home: number } {
    const k = rich(newKingdom(T0, 1));
    k.tier = 3;
    const home = k.buildings.find((b) => b.type === 'house')!;
    const free = townFree('garden', placeContext(k));
    const room = (p: { x: number; z: number }) => free.filter((o) => Math.hypot(o.x - p.x, o.z - p.z) < CHARM_REACH).length;
    const best = free.reduce((a, b) => (room(b) > room(a) ? b : a));
    Object.assign(home, { i: best.i, j: best.j });
    return { k, home: home.id };
  }
  const next = (k: Kingdom, type: BuildingType, id: number) => {
    const at = beside(k, type, id);
    k.buildings.push({ id: k.nextId++, type, i: at.i, j: at.j, state: 'built' });
    return k.buildings.at(-1)!;
  };

  it('un niveau de plus par belle chose différente à côté d’elle, jusqu’à cinq', () => {
    const { k, home } = town();
    const b = building(k, home)!;
    expect([homeLevel(k, b), popOf(k, b)]).toEqual([1, 5]);
    (['garden', 'market', 'fountain', 'statue'] as const).forEach((type, n) => {
      next(k, type, home);
      expect(charmsAround(k, b)).toHaveLength(n + 1);
      expect([homeLevel(k, b), popOf(k, b)]).toEqual([n + 2, HOME_POP[n + 1]]);
    });
    expect(charmsAround(k, b)).toEqual(['garden', 'market', 'fountain', 'statue']);
  });

  it('deux jardins ne comptent que pour un', () => {
    const { k, home } = town();
    next(k, 'garden', home);
    next(k, 'garden', home);
    expect(homeLevel(k, building(k, home)!)).toBe(2);
  });

  it('trop loin, une belle chose ne fait rien', () => {
    const { k, home } = town();
    const at = beside(k, 'garden', home, CHARM_REACH);
    k.buildings.push({ id: k.nextId++, type: 'garden', i: at.i, j: at.j, state: 'built' });
    expect(homeLevel(k, building(k, home)!)).toBe(1);
  });

  it('une belle chose en chantier ou en ruines ne compte pas, abîmée elle compte', () => {
    const { k, home } = town();
    const b = building(k, home)!;
    const market = next(k, 'market', home);
    market.state = 'site';
    expect(homeLevel(k, b)).toBe(1);
    market.state = 'ruin';
    expect(homeLevel(k, b)).toBe(1);
    market.state = 'built';
    market.damage = 1;
    expect(homeLevel(k, b)).toBe(2);
  });

  it('abîmée, une maison évoluée loge moitié moins ; en ruines, personne', () => {
    const { k, home } = town();
    const b = building(k, home)!;
    next(k, 'garden', home);
    next(k, 'market', home);
    expect(popOf(k, b)).toBe(20);
    b.damage = 1;
    expect(popOf(k, b)).toBe(10);
    b.state = 'ruin';
    expect(popOf(k, b)).toBe(0);
  });

  it('dit avant de poser ce que l’endroit change', () => {
    const { k, home } = town();
    const garden = next(k, 'garden', home);
    expect(homesAround(k, garden).map((b) => b.id)).toContain(home);
    // Une maison à côté du jardin naît au niveau 2.
    const at = beside(k, 'house', garden.id);
    expect(homeLevelAt(k, at.i, at.j)).toBe(2);
    // Un second jardin ne lui apporterait rien, un marché si.
    const g2 = beside(k, 'garden', home);
    expect(homesRaised(k, 'garden', g2.i, g2.j).map((b) => b.id)).not.toContain(home);
    const m = beside(k, 'market', home);
    expect(homesRaised(k, 'market', m.i, m.j).map((b) => b.id)).toContain(home);
    expect(homesRaised(k, 'house', at.i, at.j)).toEqual([]);
    // Déplacer le jardin là où il est déjà : il compte toujours pour elle.
    expect(homesRaised(k, 'garden', garden.i, garden.j, garden.id).map((b) => b.id)).toContain(home);
  });

  it('la dernière belle chose peut faire passer un palier, et la déplacer aussi', () => {
    const { k, home } = town();
    k.tier = 0;
    k.floors = 9;
    k.floorsBest = 9;
    expect(population(k)).toBe(55);
    for (const type of ['market', 'fountain', 'statue'] as const) next(k, type, home);
    const far = beside(k, 'garden', home, CHARM_REACH + 4);
    k.buildings.push({ id: k.nextId++, type: 'garden', i: far.i, j: far.j, state: 'built' });
    const garden = k.buildings.at(-1)!;
    const before = population(k);
    const at = beside(k, 'garden', home);
    expect(moveBuilding(k, garden.id, at.i, at.j).ok).toBe(true);
    expect(population(k)).toBeGreaterThan(before);
    expect(k.tier).toBe(population(k) >= 100 ? 1 : 0);
    expect(population(k)).toBeGreaterThanOrEqual(100);
  });
});

describe('démolir', () => {
  it('fait de la place, ne rend rien, et retire la réparation en file', () => {
    const k = rich(newKingdom(T0, 1));
    const id = stand(k, 'house', { damage: 1 });
    const b = building(k, id)!;
    repairAll(k);
    expect(k.queue).toHaveLength(1);
    const res = { ...k.res };
    expect(demolish(k, id)).toEqual({ ok: true, id });
    expect(building(k, id)).toBeUndefined();
    expect(k.queue).toEqual([]);
    expect(k.res).toEqual(res);
    expect(placeError(k, 'house', b.i, b.j)).toBe(null);
  });

  it('une ruine aussi, mais ni le socle, ni un chantier', () => {
    const k = rich(newKingdom(T0, 1));
    const ruin = stand(k, 'sawmill', { state: 'ruin' });
    expect(demolishError(k, ruin)).toBe(null);
    expect(demolish(k, k.buildings[0]!.id)).toEqual({ ok: false, error: 'base' });
    const r = put(k, 'house');
    expect(demolish(k, r.ok ? r.id! : 0)).toEqual({ ok: false, error: 'busy' });
    expect(demolish(k, 999)).toEqual({ ok: false, error: 'notBuilt' });
    expect(k.buildings).toHaveLength(6);
  });
});

describe('donner un niveau', () => {
  it('un atelier ou un jardin prend un niveau, au prix de deux neufs ; le reste n’en a pas', () => {
    expect(LEVEL_PRICE).toBe(2);
    expect(upgradeSpec('sawmill')).toEqual({ cost: { wood: 80 }, focusMin: 50 });
    expect(upgradeSpec('brickworks')).toEqual({ cost: { wood: 120 }, focusMin: 90 });
    expect(upgradeSpec('quarry')).toEqual({ cost: { wood: 160, brick: 120 }, focusMin: 120 });
    for (const type of ['house', 'market', 'fountain', 'statue'] as const) expect(upgradeSpec(type)).toBe(null);
  });

  it('refuse un chantier, une maison et un inconnu', () => {
    const k = rich(newKingdom(T0, 1));
    expect(upgradeError(k, k.buildings.find((b) => b.type === 'house')!.id)).toBe('top');
    const r = put(k, 'house');
    expect(upgradeError(k, r.ok ? r.id! : 0)).toBe('notBuilt');
    expect(upgradeError(k, 999)).toBe('notBuilt');
  });
});

describe('ce qu’un étage demande à la cité', () => {
  /** La tour juste sous l'étage n, sans y avoir jamais été. */
  const under = (n: number) => {
    const k = rich(newKingdom(T0, 1));
    k.floors = n - 1;
    return k;
  };
  const add = (k: Kingdom, type: BuildingType) => {
    const r = put(k, type);
    expect(r.ok).toBe(true);
    applyFocus(k, 1000);
    return r.ok ? r.id! : 0;
  };

  it('l’étage 3 demande un jardin, les étages sans marche ne demandent rien', () => {
    const k = under(3);
    expect(floorNeed(k, 2)).toBe(null);
    expect(floorNeed(k, 4)).toBe(null);
    expect(floorNeed(k, 3)).toEqual({ kind: 'garden', count: 1, have: 0, soon: 0, met: false });
    expect(startFloor(k)).toEqual({ ok: false, error: 'need' });
    // En chantier, il ne compte pas encore ; fini, l'étage peut se bâtir.
    const at = nearestFree(k, 'garden')!;
    startBuild(k, 'garden', at.i, at.j);
    expect(floorNeed(k, 3)).toMatchObject({ have: 0, soon: 1, met: false });
    applyFocus(k, 1000);
    expect(floorNeed(k, 3)).toMatchObject({ have: 1, soon: 0, met: true });
    expect(startFloor(k).ok).toBe(true);
  });

  it('un étage que la tour a déjà eu ne redemande rien', () => {
    const k = under(3);
    k.floorsBest = 3;
    expect(floorNeed(k, 3)).toBe(null);
    expect(startFloor(k).ok).toBe(true);
  });

  it('les ruines comptent, et une maison qu’on relève reste une maison', () => {
    const k = under(7);
    k.tier = 1;
    const id = add(k, 'house');
    expect(needCount(k, 'home')).toEqual({ have: 3, soon: 0 });
    building(k, id)!.state = 'ruin';
    expect(needCount(k, 'home').have).toBe(3);
    expect(startRebuild(k, id).ok).toBe(true);
    expect(needCount(k, 'home')).toEqual({ have: 3, soon: 0 });
    expect(put(k, 'house').ok).toBe(true);
    expect(needCount(k, 'home')).toEqual({ have: 3, soon: 1 });
  });

  it('un niveau de jardin vaut un jardin de plus, au prix de deux', () => {
    expect(upgradeSpec('garden')).toEqual({ cost: { wood: 80 }, focusMin: 90 });
    const k = under(12);
    const id = add(k, 'garden');
    expect(floorNeed(k, 12)).toMatchObject({ count: 2, have: 1, met: false });
    expect(startUpgrade(k, id).ok).toBe(true);
    expect(needCount(k, 'garden')).toEqual({ have: 1, soon: 1 });
    applyFocus(k, 1000);
    expect(levelOf(building(k, id)!)).toBe(2);
    expect(floorNeed(k, 12)?.met).toBe(true);
  });

  it('les belles maisons : deux belles choses différentes autour, en chantier elles arrivent', () => {
    const k = under(22);
    k.tier = 3;
    const home = k.buildings.find((b) => b.type === 'house')!;
    expect(needCount(k, 'fineHome')).toEqual({ have: 0, soon: 0 });
    for (const type of ['garden', 'market'] as const) {
      const at = beside(k, type, home.id);
      expect(startBuild(k, type, at.i, at.j).ok).toBe(true);
      if (type === 'garden') applyFocus(k, 1000);
    }
    const { have, soon } = needCount(k, 'fineHome');
    expect(have).toBe(0);
    expect(soon).toBeGreaterThan(0);
    applyFocus(k, 1000);
    expect(needCount(k, 'fineHome')).toEqual({ have: soon, soon: 0 });
    // Une maison plus belle encore compte toujours.
    const at = beside(k, 'fountain', home.id);
    startBuild(k, 'fountain', at.i, at.j);
    applyFocus(k, 1000);
    expect(needCount(k, 'fineHome').have).toBeGreaterThanOrEqual(soon);
    // En ruines, la maison compte encore : une calamité ne reprend rien.
    home.state = 'ruin';
    expect(needCount(k, 'fineHome').have).toBeGreaterThanOrEqual(soon);
  });

  it('dit quoi bâtir, et laisse passer ce que plus rien ne permet', () => {
    const k = under(22);
    expect(needHelp(k, 'garden')).toEqual({ type: 'garden' });
    expect(needHelp(k, 'home')).toEqual({ type: 'house' });
    // Une belle maison veut deux belles choses : d'abord le jardin, le marché attend le palier Bourg.
    expect(needHelp(k, 'fineHome')).toEqual({ type: 'garden' });
    for (const b of k.buildings.filter((x) => x.type === 'house')) {
      const at = beside(k, 'garden', b.id);
      k.buildings.push({ id: k.nextId++, type: 'garden', i: at.i, j: at.j, state: 'built' });
    }
    // Le marché est verrouillé : il reste à loger du monde pour l'ouvrir.
    expect(needHelp(k, 'fineHome')).toEqual({ type: 'house' });
    k.tier = 1;
    expect(needHelp(k, 'fineHome')).toEqual({ type: 'market' });
    // Plus de place : la tour monte sans condition, sauf pour les jardins, qui prennent un niveau.
    while (nearestFree(k, 'sawmill')) stand(k, 'sawmill');
    while (nearestFree(k, 'statue')) stand(k, 'statue');
    expect(needHelp(k, 'fineHome')).toBe(null);
    expect(floorNeed(k, 22)).toBe(null);
    expect(needHelp(k, 'garden')).toMatchObject({ type: 'garden', id: expect.any(Number) });
  });
});

describe('le focus', () => {
  it('bâtit le chantier lancé, puis ce qui reste va aux réparations', () => {
    const k = rich(newKingdom(T0, 1));
    const hurt = stand(k, 'sawmill', { damage: 1 });
    const id = (put(k, 'house') as { id: number }).id;
    applyFocus(k, 24);
    expect(building(k, id)?.state).toBe('site');
    expect(building(k, hurt)?.damage).toBe(1);
    applyFocus(k, 1 + repairMinutes('sawmill', 1));
    expect(building(k, id)?.state).toBe('built');
    expect(building(k, hurt)?.damage).toBeUndefined();
    expect(k.queue).toEqual([]);
  });

  it('compte les minutes perdues quand la file est vide', () => {
    const k = newKingdom(T0, 1);
    expect(applyFocus(k, 25).wasted).toBe(25);
  });

  it('annonce les paliers atteints, et un palier reste acquis', () => {
    const k = rich(newKingdom(T0, 1));
    // Une tour qui a déjà eu ces étages : elle remonte sans rien demander à la cité.
    k.floorsBest = 18;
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
    expect(tierUnlocks(1)).toEqual({ types: ['market'] });
    expect(tierUnlocks(2)).toEqual({ types: ['fountain'] });
    expect(tierUnlocks(3)).toEqual({ types: ['quarry', 'statue'] });
  });

  it("l'aperçu ne change rien au royaume", () => {
    const k = rich(newKingdom(T0, 1));
    put(k, 'house');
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

  it('épargnent toujours les jardins : 40 bois, 45 min de focus, personne dedans', () => {
    const k = rich(newKingdom(T0, 7));
    const gardens: number[] = [];
    for (let n = 0; n < 4; n++) {
      const at = nearestFree(k, 'garden')!;
      const r = startBuild(k, 'garden', at.i, at.j);
      expect(r.ok).toBe(true);
      if (r.ok && r.id != null) gardens.push(r.id);
      applyFocus(k, 45);
    }
    expect(k.res.wood).toBe(10_000 - 160);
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
    const r = applyCalamity(k, 2, 'c1', T0);
    expect(r.ruined.length + r.damaged.length).toBe(2);
  });

  describe('un soir ne touche jamais plus d’un tiers de la cité', () => {
    /** Une ville de 20 maisons, la population qu'il faut pour que chaque frappe en touche beaucoup. */
    function town(): Kingdom {
      const k = rich(newKingdom(T0, 7));
      k.floors = k.floorsBest = 60;
      for (let n = 0; n < 20; n++) {
        const at = nearestFree(k, 'house')!;
        startBuild(k, 'house', at.i, at.j);
        applyFocus(k, 25);
      }
      return k;
    }
    const hit = (k: Kingdom, level: number, id: string, at: number) => {
      const r = applyCalamity(k, level, id, at);
      return [...r.ruined, ...r.damaged].map((b) => b.id);
    };

    it('toutes frappes comprises : au-delà, elles reprennent ceux qu’elles ont déjà touchés', () => {
      const k = town();
      const cap = nightCap(k);
      expect(cap).toBe(Math.floor(k.buildings.length / 3));
      const touched = new Set<number>();
      for (let level = 1; level <= 5; level++) for (const id of hit(k, level, `soir-${level}`, T0 + level * HOUR / 4)) touched.add(id);
      expect(touched.size).toBe(cap);
      expect(k.buildings.filter((b) => b.damage || b.state !== 'built')).toHaveLength(cap);
    });

    it('le compte repart à zéro le lendemain', () => {
      const k = town();
      const first = new Set([1, 2, 3].flatMap((l) => hit(k, l, `soir-${l}`, T0)));
      const second = new Set([1, 2, 3].flatMap((l) => hit(k, l, `demain-${l}`, T0 + 24 * HOUR)));
      expect(second.size).toBeGreaterThan(0);
      expect([...second].some((id) => !first.has(id))).toBe(true);
      expect(second.size).toBeLessThanOrEqual(nightCap(k));
    });

    it('une petite cité peut toujours perdre un bâtiment', () => {
      const k = newKingdom(T0, 3);
      k.buildings = k.buildings.slice(0, 2);
      expect(nightCap(k)).toBe(1);
    });

    it('les notifications annoncent le compte exact des frappes à venir', () => {
      const k = town();
      const id = (l: number) => `cal-x-${l}`;
      const said = strikesAhead(k, [1, 2, 3, 4], T0, id);
      const before = JSON.stringify(k);
      expect([1, 2, 3, 4].map((l) => hit(k, l, id(l), T0).length)).toEqual(said);
      expect(before).not.toBe(JSON.stringify(k));
      k.doneFacts.push(id(1));
      expect(strikesAhead(k, [1], T0, id)).toEqual([0]);
    });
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
    // 14 étages : quatre marches acquises (1, 3, 7, 12), les champs de l'étage 16 sont le but, à mi-chemin.
    k.floors = 14;
    const steps = embellishSteps(k);
    expect(steps.map((s) => s.level)).toEqual(EMBELLISH.map((_, n) => n + 1));
    expect(steps.filter((s) => s.state === 'done').map((s) => s.floor)).toEqual([1, 3, 7, 12]);
    expect(steps.find((s) => s.state === 'next')).toMatchObject({ level: 5, floor: 16, name: EMBELLISH[4].name });
    // Un seul se dévoile après le prochain (son nom) ; les autres restent cachés.
    expect(steps.filter((s) => s.state === 'soon').map((s) => s.floor)).toEqual([22]);
    expect(steps.filter((s) => s.state === 'hidden').map((s) => s.floor)).toEqual([30, 45, 60, 80, 100]);
    // Seuls ces deux-là disent ce que leur étage demande.
    expect(steps.filter((s) => s.need).map((s) => [s.need!.kind, s.need!.count])).toEqual([['garden', 3], ['fineHome', 10]]);
    expect(embellishProgress(k)).toBeCloseTo(0.5);
    // Un étage perdu : la marche reste acquise (le record), l'avancée compte les étages debout.
    k.floorsBest = 16;
    k.floors = 15;
    expect(embellishSteps(k).find((s) => s.state === 'next')?.floor).toBe(22);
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
    const k = rich(newKingdom(T0, 7));
    const id = stand(k, 'sawmill');
    const [hit] = applyCalamity(k, 1, 'c1', T0).damaged;
    expect(hit!.id).toBe(id);
    applyFocus(k, 0);
    expect(startUpgrade(k, id).ok).toBe(true);
    expect(k.queue.filter((q) => q.kind === 'building' && q.id === id)).toHaveLength(1);
    expect(building(k, id)?.damage).toBeUndefined();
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
    put(k, 'house');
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

  const stop = (min: number): Fact => ({ kind: 'focus', id: 'f1', start: T0 - min * 60_000, end: T0, stopped: true });

  it('une session arrêtée annule le chantier : la cité est comme avant, matériaux compris', () => {
    const k = rich(newKingdom(T0, 1));
    const before = structuredClone(k);
    const at = nearestFree(k, 'house')!;
    expect(startBuild(k, 'house', at.i, at.j).ok).toBe(true);
    expect(k.res.wood).toBeLessThan(before.res.wood);
    const r = advance(k, [stop(10)], T0);
    expect(r).toMatchObject({ lost: 10, refunded: true, done: [] });
    expect(k.queue).toEqual([]);
    expect(k.buildings).toEqual(before.buildings);
    expect(k.res).toEqual(before.res);
    // Et on peut tout de suite en lancer un autre.
    expect(nearestFree(k, 'house')).toEqual(at);
    expect(startFloor(k).ok).toBe(true);
  });

  it('un étage arrêté est annulé aussi : le suivant reste le même', () => {
    const k = rich(newKingdom(T0, 1));
    k.floors = 3;
    const brick = k.res.brick;
    expect(nextFloor(k).n).toBe(4);
    expect(startFloor(k).ok).toBe(true);
    advance(k, [stop(30)], T0);
    expect(k.queue).toEqual([]);
    expect(k.res.brick).toBe(brick);
    expect(nextFloor(k).n).toBe(4);
  });

  it('une amélioration arrêtée rend le niveau et les dégâts d’avant', () => {
    const k = rich(newKingdom(T0, 1));
    const id = stand(k, 'sawmill', { damage: 1 });
    const before = structuredClone(k);
    expect(startUpgrade(k, id).ok).toBe(true);
    advance(k, [stop(5)], T0);
    expect(building(k, id)).toEqual(building(before, id));
    expect(k.res).toEqual(before.res);
    const high = stand(k, 'brickworks', { lvl: 3 });
    startUpgrade(k, high);
    expect(building(k, high)?.lvl).toBe(4);
    advance(k, [{ ...stop(5), id: 'f2' } as Fact], T0);
    expect(building(k, high)).toMatchObject({ lvl: 3, state: 'built' });
  });

  it('une réparation arrêtée repart de zéro, et reste à faire', () => {
    const k = rich(newKingdom(T0, 1));
    const id = stand(k, 'house', { state: 'ruin' });
    const left = repairAll(k);
    const r = advance(k, [stop(5)], T0);
    expect(r.lost).toBe(5);
    expect(r.refunded).toBeUndefined();
    expect(repairsWork(k).left).toBe(left);
    // Elle n'empêche ni de bâtir, ni de démolir la ruine.
    const at = nearestFree(k, 'house')!;
    expect(startBuild(k, 'house', at.i, at.j).ok).toBe(true);
    expect(demolish(k, id).ok).toBe(true);
  });

  it('ce que la session a fini avant l’arrêt reste fini', () => {
    const k = rich(newKingdom(T0, 1));
    const ruin = stand(k, 'house', { state: 'ruin' });
    const hurt = stand(k, 'sawmill', { damage: 2 });
    repairAll(k);
    const r = advance(k, [stop(rebuildMinutes('house') + 2)], T0);
    expect(r.done).toHaveLength(1);
    expect(r.lost).toBe(2);
    expect(building(k, ruin)?.state).toBe('built');
    expect(building(k, hurt)?.damage).toBe(2);
  });

  it('un chantier fini à l’heure n’est ni annulé ni remboursé', () => {
    const k = rich(newKingdom(T0, 1));
    const id = (put(k, 'house') as { id: number }).id;
    const { res } = structuredClone(k);
    const r = advance(k, [{ ...stop(25), stopped: false } as Fact], T0);
    expect(r.refunded).toBeUndefined();
    expect(building(k, id)?.state).toBe('built');
    expect(k.res).toEqual(res);
  });
});

describe('la zone constructible', () => {
  /** Des maisons partout où il en tient une, des scieries dans ce qui reste : pleine jusqu'au rempart. Rend le nombre de maisons. */
  function fill(k: Kingdom): number {
    let n = 0;
    for (; nearestFree(k, 'house'); n++) stand(k, 'house');
    while (nearestFree(k, 'sawmill')) stand(k, 'sawmill');
    return n;
  }

  it('la tour pousse le rempart : il recule à chaque étage de RAMPART_FLOORS, pour de bon', () => {
    const k = rich(newKingdom(T0, 5));
    expect(zoneRings(k)).toBe(1);
    expect(nextRampart(k)).toBe(12);
    // Les paliers n'ouvrent plus rien.
    k.tier = 3;
    expect(zoneRings(k)).toBe(1);
    k.floors = 11;
    expect(zoneRings(k)).toBe(1);
    k.floors = 12;
    expect(zoneRings(k)).toBe(2);
    expect(nextRampart(k)).toBe(24);
    // Un étage perdu sous une calamité ne ramène pas le mur.
    applyCalamity(k, 3, 'c-rempart', T0);
    expect(k.floors).toBe(11);
    expect(zoneRings(k)).toBe(2);
    k.floors = 100;
    expect(zoneRings(k)).toBe(7);
    expect(nextRampart(k)).toBe(130);
  });

  it('une cité pleine n’ouvre rien : elle attend la tour', () => {
    const k = rich(newKingdom(T0, 5));
    // Derrière le premier rempart, une vingtaine de maisons.
    expect(fill(k)).toBeGreaterThan(14);
    expect(zoneRings(k)).toBe(1);
    expect(nearestFree(k, 'brickworks')).toBeNull();
    expect(nearestFree(k, 'house')).toBeNull();
    k.floors = 12;
    expect(nearestFree(k, 'house')).not.toBeNull();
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

describe('une sauvegarde d’avant les parcelles', () => {
  type Old = [string, number, number];
  // Le socle et une ville d'avant le 14 décembre, en cases : la tour en (0, 0), les rues en carré.
  const grid: Old[] = [
    ['house', -1, 4], ['house', 4, -1], ['sawmill', -4, 3], ['brickworks', 3, -3],
    ['house', 2, 4], ['house', 1, -4], ['brickHouse', -5, 2], ['villa', 4, 3], ['villa', -6, -4],
    ['quarry', -1, -7], ['palace', 5, -4], ['garden', 2, 5], ['house', 6, 1], ['house', 7, 2], ['sawmill', -7, 4],
  ];
  // Une ville de la 1.1.0, en éventail : j le rang, i la place dans le rang.
  const fan: Old[] = [
    ['house', 0, 0], ['house', 29, 0], ['sawmill', 3, 0], ['brickworks', 25, 0],
    ['house', 1, 0], ['brickHouse', 0, 1], ['villa', 5, 0], ['palace', 10, 0], ['garden', 2, 1], ['quarry', 15, 0], ['sawmill', 20, 1],
  ];
  const BECOMES: Record<string, [BuildingType, number | undefined]> = { brickHouse: ['house', 2], villa: ['house', 4], palace: ['house', 5] };

  // Une ville en quartiers, telle qu'elle était le 17 décembre au matin (graine 9) : le socle, des maisons, et de belles
  // choses contre elles.
  const quarters: Old[] = [
    ['house', 229, 23], ['house', 121, 20], ['sawmill', 320, 24], ['brickworks', 122, 16],
    ['garden', 240, 22], ['fountain', 246, 28], ['house', 324, 18], ['house', 133, 20],
    ['statue', 130, 27], ['market', 124, 12], ['quarry', 31, 24], ['sawmill', 407, 16],
    ['house', 319, 28],
  ];

  function saved(old: Old[], plan?: 'fan' | 'quarters'): Kingdom {
    const k = newKingdom(T0, 9);
    k.tier = 3;
    k.buildings = old.map(([type, i, j], n) => (
      { id: n + 1, type: type as BuildingType, i, j, state: 'built' as const, ...(n < 4 ? { base: true } : {}) }));
    k.nextId = old.length + 1;
    if (plan) k.plan = plan;
    else delete k.plan;
    return k;
  }

  it.each([['du quadrillage', grid, undefined], ['en éventail', fan, 'fan'], ['en quartiers', quarters, 'quarters']] as const)(
    '%s passe sur les parcelles une fois : tout y tient, sans chevauchement, et personne ne perd de maison', (_name, old, plan) => {
      const k = saved([...old], plan);
      k.buildings[4]!.damage = 1;
      k.buildings[5]!.state = 'ruin';
      expect(settle(k)).toBe(true);
      expect(k.plan).toBe('lots');
      expect(k.buildings).toHaveLength(old.length);
      const wall = wallAt(zoneRings(k));
      old.forEach(([type], n) => {
        const b = building(k, n + 1)!;
        const [now, lvl] = BECOMES[type] ?? [type, undefined];
        expect(b.type).toBe(now);
        if (plan !== 'quarters') expect(b.lvl).toBe(lvl);
        expect(placeError(k, b.type, b.i, b.j, placeContext(k, b.id)), `${type} ${n + 1}`).toBe(null);
        const [x, z] = townCenter(k.seed, b.type, b.i, b.j)!;
        expect(Math.hypot(x, z)).toBeLessThan(wall);
      });
      if (plan !== 'quarters') {
        // Un palais loge toujours 60 personnes, une villa au moins ses 30.
        expect(popOf(k, k.buildings.find((b) => b.lvl === 5)!)).toBe(60);
        expect(popOf(k, k.buildings.find((b) => b.lvl === 4)!)).toBeGreaterThanOrEqual(30);
      }
      // Rien d'autre ne change : ni l'état, ni les dégâts, ni le socle.
      expect(k.buildings[4]).toMatchObject({ state: 'built', damage: 1 });
      expect(k.buildings[5]).toMatchObject({ state: 'ruin' });
      expect(k.buildings.filter((b) => b.base)).toHaveLength(4);
    });

  it('un chantier d’avant, annulé, rend ce qu’il avait coûté et laisse la maison comme elle était', () => {
    const open = (n: number, upgrade: boolean) => {
      const k = saved(grid);
      k.res = { wood: 0, brick: 0, marble: 0 };
      k.buildings[n]!.state = 'site';
      k.queue = [{ kind: 'building', id: n + 1, minutesLeft: 10, minutesTotal: 20, rebuild: false, ...(upgrade && { upgrade: true as const }) }];
      settle(k);
      expect(closeSites(k)).toBe(true);
      return { k, b: building(k, n + 1) };
    };
    const at = (type: string) => grid.findIndex(([t]) => t === type);
    const brick = open(at('brickHouse'), true);
    expect(brick.k.res).toEqual({ wood: 0, brick: 30, marble: 0 });
    expect(brick.b).toMatchObject({ type: 'house', state: 'built' });
    expect(brick.b!.lvl).toBeUndefined();
    const palace = open(at('palace'), true);
    expect(palace.k.res).toEqual({ wood: 0, brick: 20, marble: 60 });
    expect(palace.b).toMatchObject({ type: 'house', state: 'built', lvl: 4 });
    const villa = open(at('villa'), false);
    expect(villa.k.res).toEqual({ wood: 100, brick: 80, marble: 0 });
    expect(villa.b).toBeUndefined();
  });

  it('chacun reste près de là où il était', () => {
    const k = saved(grid);
    settle(k);
    const size: Record<string, number> = { sawmill: 2, brickworks: 2, villa: 2, palace: 2, quarry: 3 };
    const deep: Record<string, number> = { villa: 2, palace: 2, quarry: 2 };
    const gaps = grid.map(([type, i, j], n) => {
      const b = building(k, n + 1)!;
      const [x, z] = townCenter(k.seed, b.type, b.i, b.j)!;
      return Math.hypot(x - (i + ((size[type] ?? 1) - 1) / 2) * 2.5, z - (j + ((deep[type] ?? 1) - 1) / 2) * 2.5);
    });
    expect(Math.max(...gaps)).toBeLessThan(14);
  });

  it('dans les quartiers, chaque bâtiment est retrouvé où il était, et aucune maison ne perd son niveau', () => {
    const k = saved(quarters, 'quarters');
    k.buildings[8]!.lvl = 5;
    settle(k);
    // Le milieu de chacun dans la ville en quartiers, en mètres, et le niveau qu'y avaient les maisons.
    const was = [
      [6.46, 15.43], [11.52, 6.25], [-2.26, 13.62], [12.71, 2.95], [8.36, 18.62], [5.64, 21.01], [0.24, 15.5], [15.12, 6.24], [13.94, 9.54], [13, 0.55], [11.02, -6.62], [-9.76, 6.14], [-4.94, 11.35],
    ];
    const had: Record<number, number> = { 1: 4, 2: 3, 7: 3, 8: 3, 13: 1 };
    was.forEach(([x, z], n) => {
      const b = building(k, n + 1)!;
      const [nx, nz] = townCenter(k.seed, b.type, b.i, b.j)!;
      expect(Math.hypot(nx - x!, nz - z!), `${b.type} ${n + 1}`).toBeLessThan(12);
      if (b.type === 'house') expect(homeLevel(k, b), `maison ${n + 1}`).toBeGreaterThanOrEqual(had[n + 1]!);
    });
    expect(k.buildings[8]!.lvl).toBe(5);
    // Rangée, elle ne bouge plus.
    const once = structuredClone(k);
    expect(settle(k)).toBe(false);
    expect(k).toEqual(once);
  });

  it('posée au pas près, la cité du 17 décembre à midi trouve sa parcelle tout près, et garde ses niveaux', () => {
    const k = newKingdom(T0, 1_850_214_507);
    const old: Old[] = [['house', 0, 105], ['house', 0, 84], ['sawmill', 3, 113], ['brickworks', 0, 175], ['house', 0, 40],
      ['house', 0, 56], ['house', 3, 80], ['quarry', 0, 143], ['sawmill', 2, 114], ['garden', 0, 11]];
    k.buildings = old.map(([type, i, j], n) => ({ id: n + 1, type: type as BuildingType, i, j, state: 'built' as const }));
    k.floorsBest = 12;
    k.plan = 'streets';
    expect(settle(k)).toBe(true);
    const was = [[-11.95, -1.89], [-10.67, 5.86], [-3.24, 17.01], [8.26, -8.26], [3.78, 11.63], [-2.29, 12.01], [5.54, 15.64], [-2.8, -12.54], [-4.15, 21.24], [11.36, 4.09]];
    was.forEach(([x, z], n) => {
      const b = building(k, n + 1)!;
      const [nx, nz] = townCenter(k.seed, b.type, b.i, b.j)!;
      expect(Math.hypot(nx - x!, nz - z!), `${b.type} ${n + 1}`).toBeLessThan(3.5);
    });
    // Les deux maisons que touchait le jardin.
    for (const id of [5, 7]) expect(homeLevel(k, building(k, id)!)).toBe(2);
  });

  it('un chantier en file continue, et un bâtiment plus abîmé que sa nouvelle solidité reste debout', () => {
    const k = saved(fan, 'fan');
    // Une maison qu'on passait en brique, et un palais (6 points de solidité) à un point de la ruine.
    k.buildings[5]!.state = 'site';
    k.queue = [{ kind: 'building', id: 6, minutesLeft: 8, minutesTotal: 20, rebuild: false, upgrade: true }];
    k.buildings[7]!.damage = 5;
    settle(k);
    expect(k.queue).toHaveLength(1);
    expect(k.buildings[7]).toMatchObject({ type: 'house', lvl: 5, state: 'built', damage: 1 });
    applyFocus(k, 8);
    expect(k.buildings[5]).toMatchObject({ type: 'house', lvl: 2, state: 'built' });
    expect(popOf(k, k.buildings[5]!)).toBeGreaterThanOrEqual(10);
  });

  it('ne range qu’une fois : rouverte, la cité ne bouge plus, et elle donne toujours le même rangement', () => {
    const k = saved(fan, 'fan');
    settle(k);
    const after = JSON.stringify(k.buildings);
    expect(settle(k)).toBe(false);
    expect(JSON.stringify(k.buildings)).toBe(after);
    const again = saved(fan, 'fan');
    settle(again);
    expect(JSON.stringify(again.buildings)).toBe(after);
  });
});

describe('un seul chantier à la fois', () => {
  /** La file d'une sauvegarde d'avant le 17 décembre : un étage à moitié fait, une maison, un deuxième étage. */
  function old(): { k: Kingdom; house: number; res: Kingdom['res'] } {
    const k = rich(newKingdom(T0, 4));
    k.floors = 100;
    k.floorsBest = 100;
    for (let n = 0; n < 14; n++) stand(k, 'garden');
    const res = { ...k.res };
    const p = nearestFree(k, 'house')!;
    const house = k.nextId++;
    k.buildings.push({ id: house, type: 'house', i: p.i, j: p.j, state: 'site' });
    const floor = (n: number, left = floorSpec(n).focusMin) =>
      ({ kind: 'floor' as const, minutesLeft: left, minutesTotal: floorSpec(n).focusMin });
    k.queue = [floor(101, 321.25), { kind: 'building', id: house, minutesLeft: 25, minutesTotal: 25, rebuild: false }, floor(102)];
    k.res.brick -= floorSpec(101).cost.brick! + floorSpec(102).cost.brick!;
    for (const m of ['wood', 'brick', 'marble'] as const) k.res[m] -= BUILDINGS.house.cost[m] ?? 0;
    return { k, house, res };
  }

  it('une file d’avant ne bloque plus rien : tout est annulé et remboursé', () => {
    const { k, house, res } = old();
    expect(nextFloor(k).n).toBe(103);
    expect(hasSite(k)).toBe(true);
    expect(closeSites(k)).toBe(true);
    expect(k.queue).toEqual([]);
    expect(building(k, house)).toBeUndefined();
    expect(k.res).toEqual(res);
    expect(nextFloor(k).n).toBe(101);
    expect(closeSites(k)).toBe(false);
  });

  it('lancer un chantier annule celui qui traînait', () => {
    const { k, res } = old();
    expect(startFloor(k).ok).toBe(true);
    expect(k.queue).toHaveLength(1);
    expect(k.queue[0]).toMatchObject({ kind: 'floor', minutesLeft: floorSpec(101).focusMin });
    expect(k.res.brick).toBe(res.brick - floorSpec(101).cost.brick!);
  });

  it('il passe devant les réparations, qui restent à faire', () => {
    const k = rich(newKingdom(T0, 4));
    const hurt = stand(k, 'house', { damage: 1 });
    repairAll(k);
    const id = (put(k, 'house') as { id: number }).id;
    expect(k.queue.map((q) => (q.kind === 'building' ? q.id : 0))).toEqual([id, hurt]);
    closeSites(k);
    expect(k.queue).toHaveLength(1);
    expect(k.queue[0]).toMatchObject({ id: hurt, repair: true });
  });
});

describe('déplacer un bâtiment', () => {
  const at = (k: Kingdom, id: number) => ({ i: building(k, id)!.i, j: building(k, id)!.j });

  it('gratuit : rien ne se paie, et sa place d’avant se libère', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    const res = { ...k.res }, from = at(k, saw.id);
    const to = nearestFree(k, 'sawmill')!;
    expect(moveBuilding(k, saw.id, to.i, to.j)).toEqual({ ok: true, id: saw.id });
    expect(at(k, saw.id)).toEqual(to);
    expect(k.res).toEqual(res);
    expect(buildingAt(k, to.i, to.j)?.id).toBe(saw.id);
    expect(buildingAt(k, from.i, from.j)).toBeUndefined();
    expect(placeError(k, 'house', from.i, from.j)).toBe(null);
    expect(ratesPerHour(k)).toEqual({ wood: 3, brick: 2, marble: 0 });
  });

  it('refuse une place prise, le dehors et un bâtiment inconnu', () => {
    const k = newKingdom(T0, 1);
    const saw = k.buildings.find((b) => b.type === 'sawmill')!;
    const works = k.buildings.find((b) => b.type === 'brickworks')!;
    const from = at(k, saw.id);
    expect(moveBuilding(k, saw.id, works.i, works.j)).toEqual({ ok: false, error: 'taken' });
    const beyond = townFree('sawmill', { ...placeContext(k), rings: 2 }).at(-1)!;
    expect(moveBuilding(k, saw.id, beyond.i, beyond.j)).toEqual({ ok: false, error: 'outside' });
    const free = nearestFree(k, 'sawmill')!;
    expect(moveBuilding(k, 999, free.i, free.j)).toEqual({ ok: false, error: 'notBuilt' });
    expect(at(k, saw.id)).toEqual(from);
    expect(moveError(k, saw.id, free.i, free.j)).toBe(null);
  });

  it('un chantier garde sa place en file et son avancée', () => {
    const k = newKingdom(T0, 1);
    const id = (put(k, 'house') as { id: number }).id;
    applyFocus(k, 10);
    const to = nearestFree(k, 'house')!;
    expect(moveBuilding(k, id, to.i, to.j).ok).toBe(true);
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
    const to = nearestFree(k, 'house')!;
    expect(moveBuilding(k, a!.id, to.i, to.j).ok).toBe(true);
    const then = nearestFree(k, 'house')!;
    expect(moveBuilding(k, b!.id, then.i, then.j).ok).toBe(true);
    expect(building(k, a!.id)).toMatchObject({ ...to, state: 'built', damage: 1 });
    expect(building(k, b!.id)).toMatchObject({ ...then, state: 'ruin', struck: 'fire' });
  });
});

describe('le blocage dure le temps du chantier', () => {
  it('en minutes entières, arrondies vers le haut, sans plafond', () => {
    expect(sessionMinutes(25)).toBe(25);
    expect(sessionMinutes(6.25)).toBe(7);
    expect(sessionMinutes(floorSpec(50).focusMin)).toBe(280);
    expect(sessionMinutes(0)).toBe(1);
  });

  it('le blocage finit pile le chantier lancé', () => {
    const k = rich(newKingdom(T0, 3));
    const id = (put(k, 'house') as { id: number }).id;
    const r = applyFocus(k, sessionMinutes(k.queue[0]!.minutesLeft));
    expect(r.done).toEqual([{ kind: 'building', id, rebuild: false, upgrade: false, repair: false }]);
    expect(r.wasted).toBe(0);
  });
});

describe('tout réparer d’un coup', () => {
  function struck(): { k: Kingdom; ruin: number; hurt: number; other: number } {
    const k = rich(newKingdom(T0, 5));
    const add = (type: BuildingType, more: object) => {
      const at = nearestFree(k, type)!;
      k.buildings.push({ id: k.nextId++, type, i: at.i, j: at.j, state: 'built', ...more });
      return k.buildings.at(-1)!.id;
    };
    const hurt = add('sawmill', { damage: 1 });
    const ruin = add('house', { state: 'ruin' });
    const other = add('brickworks', { damage: 2 });
    return { k, ruin, hurt, other };
  }

  it('compte ce qu’il reste, en file ou pas encore', () => {
    const { k } = struck();
    const all = rebuildMinutes('house') + repairMinutes('sawmill', 1) + repairMinutes('brickworks', 2);
    expect(repairsWork(k)).toEqual({ left: all, total: all, count: 3 });
    applyFocus(k, 0);
    expect(repairsWork(k)).toEqual({ left: all, total: all, count: 3 });
  });

  it('montre les mêmes bâtiments dans la cité, les ruines d’abord, en file ou pas encore', () => {
    const { k, ruin, hurt, other } = struck();
    expect(toFix(k).map((b) => b.id)).toEqual([ruin, other, hurt]);
    repairAll(k, hurt);
    expect(toFix(k).map((b) => b.id)).toEqual([hurt, ruin, other]);
    applyFocus(k, sessionMinutes(repairsWork(k).left));
    expect(toFix(k)).toEqual([]);
  });

  it('met tout en file, les ruines d’abord, et le blocage répare toute la cité', () => {
    const { k, ruin, hurt, other } = struck();
    const left = repairAll(k);
    expect(left).toBe(repairsWork(k).left);
    expect(k.queue[0]).toMatchObject({ id: ruin, rebuild: true });
    expect(building(k, ruin)!.state).toBe('site');
    const r = applyFocus(k, sessionMinutes(left));
    expect(r.done.map((d) => d.kind === 'building' && d.id).sort()).toEqual([ruin, hurt, other].sort());
    expect(repairsWork(k).count).toBe(0);
    expect(damageable(k).every((b) => !b.damage)).toBe(true);
    expect(k.queue).toEqual([]);
  });

  it('le bâtiment qu’on a touché passe tout devant', () => {
    const { k, hurt } = struck();
    repairAll(k, hurt);
    expect(k.queue[0]).toMatchObject({ id: hurt, repair: true });
  });

  it('une heure bloquée qui n’a pas suffi garde son avancée', () => {
    const { k } = struck();
    const left = repairAll(k);
    applyFocus(k, 5);
    expect(repairsWork(k).left).toBeCloseTo(left - 5);
    expect(repairAll(k)).toBeCloseTo(left - 5);
  });
});
