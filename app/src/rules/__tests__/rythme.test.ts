// Une année de jeu, 40 parties par profil : l'appli doit suivre le rythme validé par tools/rythme-sim.py.
// Les chiffres attendus viennent de docs/temps-ecran.md (« Ce que dit la simulation »).
// Le hasard n'est pas celui de Python : on compare des médianes, avec une marge.

import { describe, expect, it } from 'vitest';
import { SCROLL, SNAP_DAYS, median, run } from './bot';
import { TIERS } from '../index';

const SEEDS = Array.from({ length: 12 }, (_, i) => i + 1);

/**
 * Paliers (jours) et tour au jour 42, d'après la simulation Python (avec l'amélioration sur place, 8 décembre).
 * La solidité des bâtiments (8 décembre) a été réglée pour garder ces chiffres, vérifiés ici seulement.
 * Départ à 160 bois et 30 briques (14 décembre) : Ville 2 jours et Empire 3 à 4 jours plus tard, tour +1
 * (Python et ce bot ; avant : sage 7, 24, 42 ; typique 7, 21, 40 ; accro 7, 22, 45, tour 25, 25, 23).
 * Conditions d'étages (16 décembre) : les 8 maisons de l'étage 7 font venir la Ville 2 à 4 jours plus tôt, la tour ne
 * bouge pas (25 étages au jour 42 pour les trois).
 * Maisons qui évoluent seules (16 décembre) : bien entourées, elles logent plus de monde par minute de blocage. Les
 * paliers viennent 1 à 8 jours plus tôt, la tour ne bouge pas.
 * Un seul chantier à la fois (17 décembre) : sans file payée d'avance, l'Empire de la sage vient 2 jours plus tôt.
 * Rues rondes bordées de parcelles (17 décembre) : une petite chose y prend autant de place qu'une maison, mais elle
 * compte à 11 m au lieu de 10 (deux parcelles). Les paliers viennent 0 à 4 jours plus tôt que dans les
 * quartiers libres de la veille, la tour ne bouge pas.
 * Portée des belles choses à 17 m (18 décembre) : la Ville venait 3 jours plus tôt et l'Empire 10 ; Ville à 300 habitants
 * et Empire à 700 les remettent à leur jour (sage 6, 16, 30 ; typique 5, 15, 32 ; accro 5, 15, 37), la tour ne bouge pas.
 */
const EXPECTED = {
  sage: { tiers: [6, 16, 33], floors42: 25 },
  typique: { tiers: [6, 15, 32], floors42: 25 },
  accro: { tiers: [6, 15, 34], floors42: 24 },
} as const;

describe.each(Object.keys(SCROLL) as (keyof typeof SCROLL)[])('profil %s', (profile) => {
  const logs = SEEDS.map((s) => run(s, profile));
  const exp = EXPECTED[profile];

  it('suit le rythme de la simulation', () => {
    const lines = [`== ${profile} ==`];
    for (let t = 1; t < TIERS.length; t++) {
      const d = median(logs.map((l) => l.tierDay[t]));
      const reached = logs.filter((l) => l.tierDay[t] !== undefined).length;
      lines.push(`  ${TIERS[t]!.name.padEnd(8)} jour ${d?.toFixed(1) ?? 'jamais'} (${reached}/${logs.length})`);
    }
    for (const d of SNAP_DAYS) {
      lines.push(`  jour ${String(d).padStart(3)} : tour ${median(logs.map((l) => l.floors[d]))} étages, ` +
        `${median(logs.map((l) => l.pop[d]))} habitants, ${median(logs.map((l) => l.ruins[d]))} ruines, ${median(logs.map((l) => l.damaged[d]))} abîmés`);
    }
    lines.push(`  focus perdu : ${median(logs.map((l) => l.wastedPerDay))?.toFixed(0)} min/jour`);
    lines.push(`  1re maison dans la 1re session : ${logs.filter((l) => l.firstHouseInFirstSession).length}/${logs.length}`);
    console.log(lines.join('\n'));

    expect(logs.every((l) => l.firstHouseInFirstSession)).toBe(true);
    exp.tiers.forEach((day, i) => {
      expect(median(logs.map((l) => l.tierDay[i + 1]))).toBeGreaterThan(day - 3);
      expect(median(logs.map((l) => l.tierDay[i + 1]))).toBeLessThan(day + 3);
    });
    expect(Math.abs(median(logs.map((l) => l.floors[42]))! - exp.floors42)).toBeLessThanOrEqual(3);
  });
});
