// Les huit tailles côte à côte sur une rue ronde, face à la vue : CITES_BASE, CITES_OUT.
import { it } from 'vitest';
import type { BuildingType } from '../../../../app/src/rules/defs';
import { HOME_ANGLE, avenues, corners, diff, type Pose } from './geo';
import { rondes } from './rondes';
const ENV = (globalThis as unknown as { process: { env: Record<string, string | undefined> } }).process.env;
it.skipIf(!ENV.VITRINE)('écrit la vitrine', async () => {
  const name = 'node:fs';
  const fs = (await import(/* @vite-ignore */ name)) as { writeFileSync(p: string, d: string): void; readFileSync(p: string, e: string): string };
  const base = JSON.parse(fs.readFileSync(`${ENV.CITES_BASE}/thomas-j060.json`, 'utf8')) as { buildings: Record<string, unknown>[]; plan: Record<string, unknown>; floorTag: unknown };
  const all = JSON.parse(fs.readFileSync(`${ENV.CITES_BASE}/sophie-j365.json`, 'utf8')) as typeof base;
  const wall = 46.4, plan = rondes(11), ang = (p: Pose) => diff(Math.atan2(p.rect[1], p.rect[0]) - HOME_ANGLE);
  // De gauche à droite à l'image : les angles décroissent.
  const order: BuildingType[] = ['statue', 'fountain', 'garden', 'market', 'house', 'sawmill', 'brickworks', 'quarry'];
  let last = 0.78;
  for (const t of order) {
    const p = plan.places(t, wall).filter((q) => q.key!.startsWith('2,') && Math.hypot(q.rect[0], q.rect[1]) < 28 && ang(q) < last).sort((a, b) => ang(b) - ang(a))[0]!;
    plan.add(p);
    last = ang(p);
  }
  for (const t of ['house', 'garden', 'house', 'house', 'house', 'market', 'house', 'house', 'house', 'fountain', 'house', 'house'] as BuildingType[]) {
    const p = plan.places(t, wall).filter((q) => q.key!.startsWith('1,') && Math.hypot(q.rect[0], q.rect[1]) > 19 && Math.abs(ang(q)) < 0.95).sort((a, b) => Math.abs(ang(a)) - Math.abs(ang(b)))[0];
    if (p) plan.add(p);
  }
  const like = new Map(all.buildings.map((b) => [b.type as string, b]));
  base.buildings = plan.built.map((p, n) => {
    const b: Record<string, unknown> = { ...like.get(p.type)!, id: n + 1, i: 20 + n * 7, j: n % 40, type: p.type, state: 'built', rect: p.rect, pol: p.pol };
    for (const k of ['tag', 'hp', 'damage', 'yard', 'lvl']) delete b[k];
    if (p.yard) b.yard = p.yard;
    const c = corners(p.rect);
    b.box = [Math.min(...c.map((q) => q[0])), Math.min(...c.map((q) => q[1])), Math.max(...c.map((q) => q[0])), Math.max(...c.map((q) => q[1]))];
    if (p.type === 'house') { b.home = 1 + (n % 4); b.near = [0, 1, 3, 7][n % 4]; }
    return b;
  });
  const av = avenues(11);
  base.plan = { ...base.plan, edges: plan.edges(wall).map((e) => [...e.slice(0, 5), e[5] === 2 ? 2 : 1]), exits: [0, 1, 2].map((n) => av(n, wall)), wall, fields: [] };
  base.floorTag = null;
  fs.writeFileSync(`${ENV.CITES_OUT}/vitrine.json`, JSON.stringify(base));
  fs.writeFileSync(`${ENV.CITES_OUT}/../vitrine-ordre.json`, JSON.stringify(plan.built.slice(0, 8).map((p) => [p.type, p.rect])));
});
