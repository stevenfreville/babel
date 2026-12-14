// La cité des films : le royaume d'exemple du test snapshot, sur les parcelles en éventail d'aujourd'hui.
//   cd app && npx vite-node ../art/habitants/batisseurs/cite.ts
// Écrit city.json à côté de ce fichier (rien dans game/).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  BUILDINGS, BuildingType, Kingdom, applyFocus, nearestFree, newKingdom, startBuild, startFloor, startUpgrade,
} from '../../../app/src/rules';
import { setLang } from '../../../app/src/i18n';
import { citySnapshot } from '../../../app/src/city/snapshot';

setLang('fr');
const T0 = Date.UTC(2026, 11, 8, 8);

function sample(): Kingdom {
  const k = newKingdom(T0, 20261207);
  k.res = { wood: 1e5, brick: 1e5, marble: 1e5 };
  k.tier = 3;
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
  // Un chantier à moitié et l'étage suivant entamé. Pas de calamité : on regarde les bâtisseurs.
  const at = nearestFree(k, 'house')!;
  startBuild(k, 'house', at.i, at.j);
  startFloor(k);
  applyFocus(k, 12);
  return k;
}

const here = path.dirname(fileURLToPath(import.meta.url));
const s = citySnapshot(sample());
fs.writeFileSync(path.join(here, 'city.json'), JSON.stringify(s, null, 1));
const sites = s.buildings.filter((b) => b.state === 'site');
console.log('bâtiments', s.buildings.length, 'chantiers', JSON.stringify(sites), 'étage', s.floorSite);
