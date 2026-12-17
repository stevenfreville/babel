// L'état envoyé à Godot. Avec WRITE_SAMPLE=1, ce test écrit aussi game/kingdom_sample.json et kingdom_start.json :
// les royaumes que la cité montre quand on la lance sur ordinateur, sans l'appli.

import { describe, expect, it } from 'vitest';
import {
  BUILDINGS, BuildingType, Kingdom, applyCalamity, applyFocus, homesRaised, nearestFree, newKingdom, placeContext, startBuild,
  startFloor, startUpgrade, townFree, wallAt,
} from '../../rules';
import { focusNum, siteTag } from '../../ui/words';
import { setLang } from '../../i18n';
import { citySnapshot } from '../snapshot';

// Les textes vérifiés ici sont les français (l'anglais a son propre test, src/i18n/__tests__).
setLang('fr');

const T0 = Date.UTC(2026, 11, 8, 8);

/** Un royaume de quelques semaines : des maisons qui ont évolué, des ateliers, une tour de 7 étages, un chantier, des ruines, des bâtiments abîmés. */
function sample(): Kingdom {
  const k = newKingdom(T0, 20261207);
  k.res = { wood: 1e5, brick: 1e5, marble: 1e5 };
  k.tier = 3;
  // Une belle chose va là où elle embellit le plus de maisons, parmi les places près de la tour ; le reste au plus près.
  const build = (type: BuildingType) => {
    const near = townFree(type, placeContext(k)).slice(0, 400);
    const at = near.reduce((a, b) => (homesRaised(k, type, b.i, b.j).length > homesRaised(k, type, a.i, a.j).length ? b : a));
    startBuild(k, type, at.i, at.j);
    applyFocus(k, 1000);
  };
  // Une tour qui a déjà eu ces étages : ils ne demandent rien à la cité (floorNeed).
  k.floorsBest = 7;
  for (let n = 0; n < 7; n++) {
    startFloor(k);
    applyFocus(k, 1000);
  }
  for (const t of ['house', 'house', 'sawmill', 'house', 'garden', 'house', 'brickworks', 'market', 'house', 'fountain',
    'house', 'statue', 'house', 'quarry', 'house'] as BuildingType[]) build(t);
  // Un chantier à moitié, puis une calamité qui redouble.
  const at = nearestFree(k, 'house')!;
  startBuild(k, 'house', at.i, at.j);
  applyFocus(k, 12);
  applyCalamity(k, 1, 'sample', T0);
  applyCalamity(k, 2, 'sample-2', T0);
  return k;
}

describe('l’état de la cité', () => {
  it('dit le focus qu’il reste sur un chantier', () => {
    expect(focusNum(30)).toBe('30');
    expect(focusNum(0.4)).toBe('1');
    expect(focusNum(90)).toBe('90');
    // Dans une phrase, la durée garde son unité.
    expect(siteTag(30, 60)).toBe('30 min');
    expect(siteTag(90, 90)).toBe('1 h 30');
  });

  it('donne les bâtiments, les chantiers avec leur avancée, la tour et le ruisseau', async () => {
    const k = sample();
    const s = citySnapshot(k);
    expect(s.floors).toBe(7);
    // Sept étages : la tour n'a pas encore repoussé le rempart.
    expect(s.plan.wall).toBeCloseTo(wallAt(1));
    expect(s.radius).toBe(10);
    expect(s.plan.exits).toHaveLength(3);
    expect(s.plan.edges.length).toBeGreaterThan(3);
    // Chaque bâtiment arrive avec sa place et son emprise en mètres : Godot ne connaît pas les rues.
    for (const b of s.buildings) {
      expect(b.pol).toHaveLength(6);
      expect(b.rect[3]).toBeGreaterThanOrEqual(b.rect[4]);
      expect(b.fit).toBeGreaterThan(0);
      expect(Math.hypot(b.pol[0], b.pol[1])).toBeLessThan(s.plan.wall);
      expect(b.box[2]).toBeGreaterThan(b.box[0]);
    }
    expect(s.buildings.filter((b) => b.yard).map((b) => b.type).sort()).toEqual(
      k.buildings.filter((b) => BUILDINGS[b.type].core).map((b) => b.type).sort());
    expect(s.creek.a).toBeGreaterThan(0);
    expect(s.buildings.length).toBe(k.buildings.length);
    const sites = s.buildings.filter((b) => b.state === 'site');
    expect(sites.length).toBeGreaterThan(0);
    for (const b of sites) expect(b.progress).toBeGreaterThanOrEqual(0);
    // Une seule étiquette : le chantier (la maison à moitié faite), pas les réparations derrière.
    expect(sites.filter((b) => b.tag).map((b) => b.tag)).toEqual(['13']);
    expect(s.floorTag).toBeNull();
    // Les maisons ont évolué, chacune à son niveau, et chaque belle chose autour d’elles se compte.
    const homes = s.buildings.filter((b) => b.home);
    expect(homes).toHaveLength(k.buildings.filter((b) => b.type === 'house').length);
    // Un seul type : Godot assemble chaque maison avec son id, son niveau et ce qui l'entoure.
    expect(homes.every((b) => b.type === 'house' && b.fit === 1)).toBe(true);
    const bits = (n: number) => [1, 2, 4, 8].filter((q) => n & q).length;
    expect(homes.every((b) => b.home! >= 1 + bits(b.near!))).toBe(true);
    expect(s.buildings.some((b) => b.state === 'ruin')).toBe(true);
    // Abîmés : les points qu'il leur reste, sur leur solidité ; rien sur les bâtiments intacts.
    const hurt = s.buildings.filter((b) => b.hp !== undefined);
    expect(hurt.length).toBeGreaterThan(0);
    for (const b of hurt) expect([b.state, b.hp! > 0, b.hp! < b.hpMax!]).toEqual(['built', true, true]);
    expect(s.buildings.filter((b) => b.state === 'built' && b.hp === undefined).length).toBeGreaterThan(3);
    // Sans les types de Node dans l'appli : on passe par globalThis et un import par nom.
    const env = (globalThis as { process?: { env: Record<string, string | undefined> } }).process?.env;
    if (env?.WRITE_SAMPLE) {
      const fsName = 'node:fs';
      const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(path: string, data: string): void };
      fs.writeFileSync('../game/kingdom_sample.json', JSON.stringify(s, null, 1));
      // Et le royaume du premier lancement (Godot --path game res://kingdom.tscn -- --sample=res://kingdom_start.json).
      fs.writeFileSync('../game/kingdom_start.json', JSON.stringify(citySnapshot(newKingdom(T0, 20261207)), null, 1));
    }
  });

  it('montre l’étage en chantier', () => {
    const k = newKingdom(T0, 1);
    k.res.brick = 100;
    expect(citySnapshot(k).floorSite).toBe(null);
    startFloor(k);
    applyFocus(k, 7);
    expect(citySnapshot(k).floorSite).toBeCloseTo(0.2);
  });

  it('montre un embellissement à venir sans rien changer d’autre (l’aperçu de la fiche de la tour)', () => {
    const k = sample();
    const real = citySnapshot(k);
    const seen = citySnapshot(k, true, undefined, [], [], 8);
    expect(real.embellish).toBeLessThan(8);
    expect(seen).toEqual({ ...real, embellish: 8 });
  });

  it('fait reculer le rempart avec la dernière brique de l’étage qui l’ouvre, pas avant', () => {
    const k = newKingdom(T0, 3);
    k.floors = 12;
    expect(citySnapshot(k).plan.wall).toBeCloseTo(wallAt(2));
    // Le focus a fini l'étage 12, sa brique reste à poser : la cité se montre encore dans son premier rempart.
    const waiting = citySnapshot(k, true, undefined, [{ kind: 'floor', floors: 12 }]);
    expect(waiting.floors).toBe(11);
    expect(waiting.plan.wall).toBeCloseTo(wallAt(1));
    // Un étage déjà perdu sous une calamité : la place qu'il avait ouverte reste.
    k.floorsBest = 12;
    k.floors = 11;
    expect(citySnapshot(k).plan.wall).toBeCloseTo(wallAt(2));
  });

  it('une belle chose qui attend sa dernière brique ne fait pas encore évoluer les maisons', () => {
    const k = newKingdom(T0, 3);
    k.res = { wood: 1e5, brick: 1e5, marble: 1e5 };
    const home = k.buildings.find((b) => b.type === 'house')!;
    const at = townFree('garden', placeContext(k)).find((p) => homesRaised(k, 'garden', p.i, p.j).includes(home))!;
    const r = startBuild(k, 'garden', at.i, at.j);
    const done = applyFocus(k, 45).done;
    expect(done).toHaveLength(1);
    const seen = (late: typeof done) => citySnapshot(k, true, undefined, late).buildings.find((b) => b.id === home.id)!;
    expect(r.ok).toBe(true);
    expect(seen(done)).toMatchObject({ home: 1, near: 0, type: 'house' });
    // Le jardin posé : un niveau de plus, et Godot sait que c'est lui (charmBits).
    expect(seen([])).toMatchObject({ home: 2, near: 1, type: 'house' });
  });

  it('envoie le niveau d’un atelier amélioré, en chantier comme debout', () => {
    const k = newKingdom(T0, 20261207);
    k.res = { wood: 1e5, brick: 1e5, marble: 1e5 };
    k.tier = 3;
    const at = nearestFree(k, 'sawmill')!;
    const r = startBuild(k, 'sawmill', at.i, at.j);
    const id = r.ok ? r.id! : -1;
    applyFocus(k, 1000);
    const seen = () => citySnapshot(k).buildings.find((b) => b.id === id)!;
    expect(seen().lvl).toBeUndefined();
    expect(startUpgrade(k, id).ok).toBe(true);
    // En chantier, il a déjà le niveau qu'il prend : Godot bâtit le nouveau modèle.
    expect(seen()).toMatchObject({ state: 'site', lvl: 2 });
    applyFocus(k, 1000);
    expect(seen()).toMatchObject({ state: 'built', lvl: 2 });
    // Seuls les ateliers ont un niveau.
    expect(citySnapshot(k).buildings.filter((b) => b.type === 'house').every((b) => b.lvl === undefined)).toBe(true);
  });
});
