// Le même joueur pour tous les plans : il reçoit la suite des chantiers (suite.test.ts) et choisit une place comme le bot
// du jeu. Une maison va près de ce qui l'embellit, un jardin près des maisons qui n'en ont pas, un atelier à l'écart.
import { CHARMS, CHARM_REACH, type BuildingType } from '../../../../app/src/rules/defs';
import { wallAt } from './quartiers-defs';
import { HOME_ANGLE, type Plan, type Pose, rng, touch } from './geo';
import { ringsOf } from './existants';

const WORK = ['sawmill', 'brickworks', 'quarry'];
const far = (a: Pose, b: Pose) => Math.hypot(a.rect[0] - b.rect[0], a.rect[1] - b.rect[1]);
export function pick(plan: Plan, type: BuildingType, wall: number, rand: () => number, first: boolean, bad = new Set<string>()): Pose | null {
  const all = plan.places(type, wall).filter((p) => !bad.has(p.rect.join())), built = plan.built;
  if (first) {
    // Le socle du jeu : deux maisons et deux ateliers au bord de la place, de part et d'autre de l'avenue de devant.
    const a = HOME_ANGLE + [0.34, -0.34, 0.85, -0.85][built.length]!, x = 13 * Math.cos(a), z = 13 * Math.sin(a);
    return all.reduce<Pose | null>((b, p) => (!b || Math.hypot(p.rect[0] - x, p.rect[1] - z) < Math.hypot(b.rect[0] - x, b.rect[1] - z) ? p : b), null);
  }
  const charms = built.filter((b) => CHARMS.includes(b.type)), homes = built.filter((b) => b.type === 'house'), work = built.filter((b) => WORK.includes(b.type));
  const tilt = rand() * 0.8 - 0.4;
  let best: Pose | null = null, top = -Infinity;
  for (const p of all) {
    const r = Math.hypot(p.rect[0], p.rect[1]), front = Math.cos(Math.atan2(p.rect[1], p.rect[0]) - HOME_ANGLE - tilt);
    let s = -0.32 * r + 1.6 * front - ((p as { open?: boolean }).open ? 1.2 : 0);
    if (type === 'house') s += 1.7 * new Set(charms.filter((c) => far(c, p) <= CHARM_REACH).map((c) => c.type)).size;
    else if (CHARMS.includes(type)) {
      const same = charms.filter((c) => c.type === type);
      const reached = homes.filter((h) => far(h, p) <= CHARM_REACH && !same.some((c) => far(c, h) <= CHARM_REACH)).length;
      s = s * 0.4 + 1.5 * reached;
    } else {
      s = -0.12 * Math.abs(r - wall * 0.66) - 3.2 * front;
      if (work.length) s -= 0.1 * Math.min(...work.map((w) => far(w, p)));
      s -= homes.filter((h) => far(h, p) < 5).length * 0.5;
    }
    if (s + 0.9 <= top) continue;
    if (built.some((b) => touch(b.rect, p.rect, 0.8))) s += 0.8;
    if (s > top) [best, top] = [p, s];
  }
  if (best && plan.ready && !plan.ready(best, wall)) return bad.size > 12 ? null : pick(plan, type, wall, rand, first, bad.add(best.rect.join()));
  return best;
}
export interface Suite { seed: number; steps: { day: number; type: BuildingType; floors: number }[]; floors: number[] }
export interface Played { poses: Pose[]; lost: number; wallOf: number[] }
/** Rejoue la suite jusqu'au bout ; `each` est appelé après chaque chantier. */
export function replay(plan: Plan, suite: Suite, each?: (n: number, wall: number) => void, max = Infinity): Played {
  const rand = rng(suite.seed * 13 + 5), wallOf: number[] = [];
  let lost = 0, n = 0;
  for (const st of suite.steps) {
    if (n >= max) break;
    const wall = wallAt(ringsOf(st.floors)), p = pick(plan, st.type, wall, rand, n < 4);
    if (p) plan.add(p); else lost++;
    wallOf.push(wall);
    each?.(n, wall);
    n++;
  }
  return { poses: plan.built, lost, wallOf };
}
