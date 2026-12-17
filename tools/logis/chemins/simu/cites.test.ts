// Les cités des plans de chemins, prêtes pour Godot : une vraie cité du jeu (CITES_BASE, écrite par cites.test.ts de
// l'appli) dont on remplace les bâtiments et les chemins par ceux du plan. CITES_OUT, SUITE_OUT, JOURS=14,60,365.
import { it } from 'vitest';
import { CHARMS, CHARM_REACH } from '../../../../app/src/rules/defs';
import { hash, avenues, corners, inside, type Plan } from './geo';
import { replay, type Suite } from './joueur';
import { quartiers } from './existants';
import { rondes } from './rondes';
import { branches } from './branches';
const ENV = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env;
const r3 = (v: number) => Math.round(v * 1000) / 1000;
it.skipIf(!ENV.CITES_OUT)('écrit les cités', async () => {
  const name = 'node:fs';
  const fs = (await import(/* @vite-ignore */ name)) as { writeFileSync(p: string, d: string): void; readFileSync(p: string, e: string): string };
  for (const who of (ENV.WHO ?? 'thomas,sophie').split(',')) {
    const suite = JSON.parse(fs.readFileSync(`${ENV.SUITE_OUT}/${who}.json`, 'utf8')) as Suite;
    const make: Record<string, () => Plan> = { quartiers: () => quartiers(suite.seed), branches: () => branches(suite.seed), rondes: () => rondes(suite.seed) };
    for (const id of (ENV.ONLY ?? 'quartiers,branches,rondes').split(',')) {
      for (const day of ENV.JOURS!.split(',').map(Number)) {
        const j = String(day).padStart(3, '0');
        const base = JSON.parse(fs.readFileSync(`${ENV.CITES_BASE}/${who}-j${j}.json`, 'utf8')) as { buildings: Record<string, unknown>[]; plan: Record<string, unknown>; floorTag: unknown };
        const plan = make[id]!(), max = suite.steps.filter((s) => s.day <= day).length, done = replay(plan, suite, undefined, max);
        const wall = done.wallOf.at(-1)!, like = new Map(base.buildings.map((b) => [b.type as string, b]));
        base.buildings = done.poses.map((p, n) => {
          const b: Record<string, unknown> = { ...(like.get(p.type) ?? { fit: 1, w: 1, d: 1 }), id: n + 1, i: 2 * (hash(`${id}${n}`) % 900), j: n % 48, type: p.type, state: 'built', rect: p.rect.map(r3), pol: p.pol.map(r3) };
          for (const k of ['tag', 'hp', 'damage', 'yard', 'lvl']) delete b[k];
          if (p.yard) b.yard = p.yard.map(r3);
          const c = corners(p.rect);
          b.box = [Math.min(...c.map((q) => q[0])), Math.min(...c.map((q) => q[1])), Math.max(...c.map((q) => q[0])), Math.max(...c.map((q) => q[1]))].map(r3);
          if (p.type === 'house') {
            const near = CHARMS.filter((t) => done.poses.some((o) => o.type === t && Math.hypot(o.rect[0] - p.rect[0], o.rect[1] - p.rect[1]) <= CHARM_REACH));
            b.home = 1 + near.length;
            b.near = near.reduce((bits, t) => bits | (1 << CHARMS.indexOf(t)), 0);
          }
          return b;
        });
        const edges = plan.edges(wall), av = avenues(suite.seed);
        const fields = (base.plan.fields as number[][]).filter((f) => !done.poses.some((p) => inside(p.rect, f[0]!, f[1]!, 2.6)) && !edges.some((e) => Math.hypot((e[0] + e[2]) / 2 - f[0]!, (e[1] + e[3]) / 2 - f[1]!) < 2.8));
        base.plan = { ...base.plan, edges: edges.map((e) => [...e.slice(0, 5).map(r3), e[5] === 2 ? 2 : 1]), exits: [0, 1, 2].map((n) => av(n, wall)), wall, fields };
        base.floorTag = null;
        fs.writeFileSync(`${ENV.CITES_OUT}/${who}-j${j}-${id}.json`, JSON.stringify(base));
        console.log(who, id, day, 'bâtiments', done.poses.length, 'rempart', wall);
      }
    }
  }
}, 600_000);
