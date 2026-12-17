// Rejoue les deux joueurs sur les plans et écrit ce qu'il faut pour dessiner chaque étape : PLANS_OUT, SUITE_OUT.
import { it } from 'vitest';
import { replay, type Suite } from './joueur';
import { anneaux, quartiers } from './existants';
import { rondes } from './rondes';
import { branches } from './branches';
const ENV = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env;
it.skipIf(!ENV.PLANS_OUT)('rejoue', async () => {
  const name = 'node:fs';
  const fs = (await import(/* @vite-ignore */ name)) as { writeFileSync(p: string, d: string): void; readFileSync(p: string, e: string): string };
  for (const who of (ENV.WHO ?? 'thomas,sophie').split(',')) {
    const suite = JSON.parse(fs.readFileSync(`${ENV.SUITE_OUT}/${who}.json`, 'utf8')) as Suite;
    const plans = { anneaux: () => anneaux(), quartiers: () => quartiers(suite.seed), branches: () => branches(suite.seed), rondes: () => rondes(suite.seed), spirale: () => rondes(suite.seed, true) };
    for (const [id, make] of Object.entries(plans)) {
      if (ENV.ONLY && !ENV.ONLY.split(',').includes(id)) continue;
      const t = Date.now(), plan = make();
      const born = new Map<string, [number, number[]]>(), idx: number[] = [];
      let last = 0;
      const done = replay(plan, suite, (n, wall) => {
        idx.push(plan.built.length - last); last = plan.built.length;
        for (const e of plan.edges(wall)) { const k = e.map((v) => Math.round(v * 100)).join(); if (!born.has(k)) born.set(k, [n, e.map((v) => Math.round(v * 100) / 100)]); }
      });
      fs.writeFileSync(`${ENV.PLANS_OUT}/${who}-${id}.json`, JSON.stringify({ who, id, steps: suite.steps, idx, wall: done.wallOf, lost: done.lost, poses: done.poses, edges: [...born.values()] }, (_, v) => (typeof v === 'number' ? Math.round(v * 1000) / 1000 : v)));
      console.log(who, id, 'posés', done.poses.length, 'perdus', done.lost, 'bouts', born.size, Date.now() - t, 'ms');
    }
  }
}, 600_000);
