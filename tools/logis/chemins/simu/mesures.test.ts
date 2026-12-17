// Deux mesures par plan : les portes qui donnent sur un chemin, et ce qui tient derrière le rempart.
import { it } from 'vitest';
import { wallAt } from './quartiers-defs';
import { axes, type Plan, PLAZA } from './geo';
import { replay, type Suite } from './joueur';
import { anneaux, quartiers } from './existants';
import { rondes } from './rondes';
import { branches } from './branches';
const ENV = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env;
it.skipIf(!ENV.MESURES)('mesure', async () => {
  const name = 'node:fs';
  const fs = (await import(/* @vite-ignore */ name)) as { readFileSync(p: string, e: string): string };
  for (const who of ['thomas', 'sophie']) {
    const suite = JSON.parse(fs.readFileSync(`${ENV.SUITE_OUT}/${who}.json`, 'utf8')) as Suite;
    const make: Record<string, () => Plan> = { anneaux: () => anneaux(), quartiers: () => quartiers(suite.seed), branches: () => branches(suite.seed), rondes: () => rondes(suite.seed) };
    for (const [id, go] of Object.entries(make)) {
      const out: unknown[] = [];
      for (const day of [14, 60, 365]) {
        const plan = go(), d = replay(plan, suite, undefined, suite.steps.filter((s) => s.day <= day).length), wall = d.wallOf.at(-1)!, edges = plan.edges(wall);
        let ok = 0, long = 0;
        for (const p of d.poses) {
          const [, [bx, bz]] = axes(p.rect[2]), x = p.rect[0] + bx * p.rect[4] / 2, z = p.rect[1] + bz * p.rect[4] / 2;
          let near = Math.max(0, Math.hypot(x, z) - PLAZA - 0.3);
          for (const e of edges) { const dx = e[2] - e[0], dz = e[3] - e[1], t = Math.max(0, Math.min(1, ((x - e[0]) * dx + (z - e[1]) * dz) / (dx * dx + dz * dz || 1))); near = Math.min(near, Math.hypot(x - e[0] - dx * t, z - e[1] - dz * t) - e[4]); }
          if (near <= 1.3) ok++;
        }
        for (const e of edges) if (e[5] !== 2) long += Math.hypot(e[2] - e[0], e[3] - e[1]);
        out.push(`j${day} portes ${ok}/${d.poses.length} chemins ${Math.round(long)} m`);
      }
      const fill = (type: 'house' | 'quarry', wall: number) => { const p = go(); let n = 0; const base = p.places(type, wall); for (;;) { let best = null, r = Infinity; for (const q of p.places(type, wall)) { const h = Math.hypot(q.rect[0], q.rect[1]) + ((q as { open?: boolean }).open ? 4 : 0); if (h < r) [best, r] = [q, h]; } if (!best || n > 300) break; if (p.ready && !p.ready(best, wall)) break; p.add(best); n++; } return `${n} (${base.length} places)`; };
      console.log(who, id, out.join(' | '), '| maisons', fill('house', wallAt(1)), fill('house', wallAt(3)), '| carrières', fill('quarry', wallAt(1)), fill('quarry', wallAt(3)));
    }
  }
}, 600_000);
