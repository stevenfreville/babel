// Les états d'un atelier à niveau, pour vérifier le branchement dans une copie du jeu : debout, en chantier (les
// trois étapes), abîmé. Deux cités par type d'atelier. Lit les règles du dépôt, n'y écrit rien. Chaque atelier porte
// un champ « shot » (le nom de son image) que le jeu ignore et que le banc d'essai (banc.py) lit.
import {
  BUILDINGS, BuildingType, Kingdom, applyFocus, nearestFree, newKingdom, startBuild,
} from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules';
import { HOME_ANGLE, fanCenter, fanFits, fanLotsNearFirst, fanPlaceError, fanOccupied } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules/fan';
import { setLang } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/i18n';
import { citySnapshot } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/city/snapshot';

setLang('fr');
const T0 = Date.UTC(2026, 11, 8, 8);
const OUT = 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/594037229401/scratchpad/niveaux/samples';

type Etat = { nom: string; lvl: number; site?: number; coups?: number };
const CITES: Record<string, Etat[]> = {
  debout: [{ nom: 'n1', lvl: 1 }, { nom: 'n2', lvl: 2 }, { nom: 'n3', lvl: 3 }, { nom: 'n2-abime', lvl: 2, coups: 1 }, { nom: 'n3-tres-abime', lvl: 3, coups: 9 }],
  chantier: [{ nom: 'n2-fondations', lvl: 2, site: 0.15 }, { nom: 'n2-murs', lvl: 2, site: 0.5 }, { nom: 'n3-murs', lvl: 3, site: 0.5 },
    { nom: 'n3-toit', lvl: 3, site: 0.9 }, { nom: 'n5', lvl: 5 }],
};

function city(type: BuildingType, etats: Etat[]): { k: Kingdom; names: Map<number, string> } {
  const k = newKingdom(T0, 20261207);
  k.res = { wood: 1e6, brick: 1e6, marble: 1e6 };
  k.tier = 3;
  k.floors = 55;
  (k as unknown as { floorsBest: number }).floorsBest = 55;
  const rings = 3;
  const deep = BUILDINGS[type].d === 2;
  const picked: [number, number][] = [];
  const ids: number[] = [];
  for (const [i, j] of fanLotsNearFirst(rings)) {
    if (ids.length === etats.length) break;
    if (deep ? j % 2 !== 0 : j % 2 !== 1) continue;
    if (!fanFits(type, i, j)) continue;
    if (fanPlaceError(type, i, j, { occ: fanOccupied(k.buildings), rings })) continue;
    const [x, z] = fanCenter(type, i, j);
    if (Math.cos(Math.atan2(z, x) - HOME_ANGLE) < (deep ? 0.3 : 0.5)) continue;
    if (picked.some(([px, pz]) => Math.hypot(px - x, pz - z) < (deep ? 9 : 7))) continue;
    const r = startBuild(k, type, i, j);
    if (!r.ok) continue;
    applyFocus(k, 2000);
    picked.push([x, z]);
    ids.push(r.id!);
  }
  const names = new Map<number, string>();
  ids.forEach((id, n) => {
    const b = k.buildings.find((q) => q.id === id)!;
    const e = etats[n];
    b.lvl = e.lvl;
    names.set(id, e.nom);
    if (e.site !== undefined) {
      b.state = 'site';
      k.queue.push({ kind: 'building', id, minutesLeft: (1 - e.site) * 100, minutesTotal: 100, rebuild: false, upgrade: true });
    }
    if (e.coups) (b as unknown as { damage: number }).damage = Math.min(e.coups, BUILDINGS[type].hp - 1);
  });
  for (let n = 0; n < 12; n++) {
    const t: BuildingType = n % 4 === 3 ? 'garden' : 'house';
    const at = nearestFree(k, t);
    if (!at) break;
    startBuild(k, t, at.i, at.j);
  }
  return { k, names };
}

describe('etats', () => {
  it('écrit les cités', async () => {
    const fsName = 'node:fs';
    const fs = (await import(/* @vite-ignore */ fsName)) as { writeFileSync(path: string, data: string): void; mkdirSync(p: string, o: object): void };
    fs.mkdirSync(OUT, { recursive: true });
    const notes: string[] = [];
    for (const type of ['sawmill', 'brickworks', 'quarry'] as BuildingType[]) {
      for (const [cite, etats] of Object.entries(CITES)) {
        const { k, names } = city(type, etats);
        const s = citySnapshot(k) as unknown as { buildings: { id: number; lvl?: number; state: string; hp?: number; shot?: string }[] };
        for (const b of s.buildings) if (names.has(b.id)) b.shot = `${type}-${names.get(b.id)}`;
        fs.writeFileSync(`${OUT}/etats-${cite}-${type}.json`, JSON.stringify(s));
        notes.push(`${type} ${cite}: ` + s.buildings.filter((b) => b.shot).map((b) => `${b.shot}=${b.state}/lvl${b.lvl ?? 1}${b.hp !== undefined ? '/hp' + b.hp : ''}`).join(' '));
      }
    }
    fs.writeFileSync(`${OUT}/etats.txt`, notes.join('\n'));
    expect(notes.join(' ')).not.toMatch(/undefined/);
  });
});
