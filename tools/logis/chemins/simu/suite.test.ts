// La suite des chantiers d'un joueur simulé sur les vraies règles : quel bâtiment, quel jour, la tour à quel étage.
// Les plans de chemins (plans.ts) rejouent tous cette même suite, pour être comparés à égalité.
//   SUITE_OUT=<dossier> npx vitest run --config ../tools/logis/vitest.config.mjs ../tools/logis/chemins/simu   (depuis app/)
import { it } from 'vitest';
import {
  BuildingType, CHARMS, Kingdom, collect, floorRecord, newKingdom, placeContext, population, rng, startBuild, townFreeNear, HOME_YAW,
} from '../../../../app/src/rules';
import { Bot, FOCUS_PER_DAY } from '../../../../app/src/rules/__tests__/bot';
import { setLang } from '../../../../app/src/i18n';

setLang('fr');
const OUT = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env.SUITE_OUT;
const RIGHT = [Math.cos(HOME_YAW), -Math.sin(HOME_YAW)] as const;
const TOWARD = [Math.sin(HOME_YAW), Math.cos(HOME_YAW)] as const;

function play(seed: number, focus: [number, number][], days: number) {
  const rand = rng(seed * 7919 + 1);
  const where = rng(seed * 31 + 7);
  const k: Kingdom = newKingdom(0, seed);
  const bot = new Bot(k, rand);
  type Build = (type: BuildingType, at?: { i: number; j: number } | null) => boolean;
  const open = bot as unknown as { build: Build };
  const usual: Build = open.build.bind(bot);
  open.build = (type, at) => {
    if (type === 'house' || CHARMS.includes(type)) return usual(type, at);
    const [a, b] = [12 + where() * 8, -10 + where() * 12];
    const spot = townFreeNear(type, RIGHT[0] * a + TOWARD[0] * b, RIGHT[1] * a + TOWARD[1] * b, placeContext(k));
    return !!spot && startBuild(k, type, spot.i, spot.j).ok;
  };
  const seen = new Set<number>();
  const steps: { day: number; type: BuildingType; floors: number }[] = [];
  const floors: number[] = [];
  const pop: number[] = [];
  for (let day = 0; day < days; day++) {
    for (let hour = 0; hour < 24; hour++) {
      collect(k, (day * 24 + hour + 1) * 3_600_000);
      for (const [h, mins] of focus) if (h === hour) bot.focus(mins);
    }
    for (const b of [...k.buildings].sort((x, y) => x.id - y.id)) {
      if (seen.has(b.id)) continue;
      seen.add(b.id);
      steps.push({ day: steps.length < 4 ? 0 : day + 1, type: b.type, floors: floorRecord(k) });
    }
    floors.push(floorRecord(k));
    pop.push(population(k));
  }
  return { seed, steps, floors, pop };
}

it.skipIf(!OUT)('écrit la suite des chantiers', async () => {
  const name = 'node:fs';
  const fs = (await import(/* @vite-ignore */ name)) as { writeFileSync(p: string, d: string): void };
  const write = (n: string, v: ReturnType<typeof play>) => {
    fs.writeFileSync(`${OUT}/${n}.json`, JSON.stringify(v));
    const c: Record<string, number> = {};
    for (const s of v.steps) c[s.type] = (c[s.type] ?? 0) + 1;
    console.log(n, v.steps.length, JSON.stringify(c), 'étages', v.floors.at(-1));
  };
  write('thomas', play(11, FOCUS_PER_DAY, 365));
  write('sophie', play(23, [[8, 60], [13, 45], [20, 60]], 365));
}, 300_000);
