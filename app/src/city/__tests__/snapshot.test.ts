// L'état envoyé à Godot. Avec WRITE_SAMPLE=1, ce test écrit aussi game/kingdom_sample.json et kingdom_start.json :
// les royaumes que la cité montre quand on la lance sur ordinateur, sans l'appli.

import { describe, expect, it } from 'vitest';
import {
  BUILDINGS, BuildingType, Kingdom, applyCalamity, applyFocus, nearestFree, newKingdom, startBuild, startFloor, startUpgrade,
} from '../../rules';
import { focusNum, siteTag } from '../../ui/words';
import { setLang } from '../../i18n';
import { citySnapshot } from '../snapshot';

// Les textes vérifiés ici sont les français (l'anglais a son propre test, src/i18n/__tests__).
setLang('fr');

const T0 = Date.UTC(2026, 11, 8, 8);

/** Un royaume de quelques semaines : maisons, une villa, un palais, une tour de 7 étages, un chantier, des ruines, des bâtiments abîmés. */
function sample(): Kingdom {
  const k = newKingdom(T0, 20261207);
  k.res = { wood: 1e5, brick: 1e5, marble: 1e5 };
  k.tier = 3;
  // Maison de brique et palais s'obtiennent en améliorant : on bâtit d'abord la maison ou la villa, au même endroit.
  const build = (type: BuildingType) => {
    const first = BUILDINGS[type].upgradeOf ?? type;
    const at = nearestFree(k, first)!;
    const r = startBuild(k, first, at.i, at.j);
    applyFocus(k, 1000);
    if (first !== type && r.ok) {
      startUpgrade(k, r.id!);
      applyFocus(k, 1000);
    }
  };
  for (let n = 0; n < 7; n++) {
    startFloor(k);
    applyFocus(k, 1000);
  }
  for (const t of ['house', 'house', 'sawmill', 'house', 'brickHouse', 'house', 'brickworks', 'villa', 'house',
    'brickHouse', 'quarry', 'house', 'palace', 'house'] as BuildingType[]) build(t);
  // Un chantier à moitié et l'étage suivant entamé, puis une calamité qui redouble.
  const at = nearestFree(k, 'house')!;
  startBuild(k, 'house', at.i, at.j);
  startFloor(k);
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
    // Sept étages : la tour n'a pas encore repoussé le rempart. Un anneau, le mur à 17,7 m, la cité à 6 pas de 2,5 m.
    expect(s.plan.wall).toBeCloseTo(17.7);
    expect(s.radius).toBe(6);
    expect(s.plan.exits).toHaveLength(3);
    expect(s.plan.edges.length).toBeGreaterThan(3);
    // Chaque bâtiment arrive avec sa place en mètres et sa part d'anneau : Godot ne connaît pas les parcelles.
    for (const b of s.buildings) {
      expect(b.pol).toHaveLength(6);
      expect(b.arc[1]).toBeGreaterThan(b.arc[0]);
      expect(Math.hypot(b.pol[0], b.pol[1])).toBeLessThan(s.plan.wall);
      expect(b.box[2]).toBeGreaterThan(b.box[0]);
    }
    expect(s.buildings.filter((b) => b.yard).map((b) => b.type).sort()).toEqual(
      s.buildings.filter((b) => BUILDINGS[b.type].w > BUILDINGS[b.type].d).map((b) => b.type).sort());
    expect(s.creek.a).toBeGreaterThan(0);
    expect(s.buildings.length).toBe(k.buildings.length);
    const sites = s.buildings.filter((b) => b.state === 'site');
    expect(sites.length).toBeGreaterThan(0);
    for (const b of sites) expect(b.progress).toBeGreaterThanOrEqual(0);
    // Une seule étiquette : le chantier en tête de file (la maison à moitié faite), pas l'étage qui attend.
    expect(sites.filter((b) => b.tag).map((b) => b.tag)).toEqual(['13']);
    expect(s.floorTag).toBeNull();
    const palace = s.buildings.find((b) => b.type === 'palace');
    expect([palace?.w, palace?.d]).toEqual([2, 2]);
    expect(s.buildings.filter((b) => b.state === 'built' && b.type === 'house').length).toBeGreaterThan(3);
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
    k.floors = 18;
    expect(citySnapshot(k).plan.wall).toBeCloseTo(24.5);
    // Le focus a fini l'étage 18, sa brique reste à poser : la cité se montre encore dans son premier anneau.
    const waiting = citySnapshot(k, true, undefined, [{ kind: 'floor', floors: 18 }]);
    expect(waiting.floors).toBe(17);
    expect(waiting.plan.wall).toBeCloseTo(17.7);
    // Un étage déjà perdu sous une calamité : l'anneau qu'il avait ouvert reste.
    k.floorsBest = 18;
    k.floors = 17;
    expect(citySnapshot(k).plan.wall).toBeCloseTo(24.5);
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
