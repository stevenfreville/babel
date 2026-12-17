// Les rues rondes : la ville tourne autour de la tour. Des rues qui font le tour, jamais tout à fait rondes, et des
// ruelles d'une rue à l'autre. Un bâtiment se range au bord de la rue, la porte vers elle, et prend la façade qu'il lui
// faut ; derrière, dos à dos, il en vient un autre, tourné vers la rue suivante. Une rue ne se trace que jusqu'au dernier
// bâtiment qui la borde. Avec `spiral`, il n'y a qu'une rue, qui s'enroule vers le dehors comme la rampe de la tour.
import type { BuildingType } from '../../../../app/src/rules/defs';
import { FRONT, HOME_ANGLE, type Edge, type P, PLAZA, type Plan, type Pose, type Rect, TAU, avenues, diff, hash, nearest, poseOf, rim, rng, sizeOf, touch } from './geo';

const PITCH = 9.6, RINGS = 8, STREET = 0.46, LANE = 0.36, AVENUE = 0.78;
interface Spot { k: number; a: number; side: 1 | -1; reach: number; pose: Pose }

export function rondes(seed: number, spiral = false): Plan {
  const av = avenues(seed);
  const r0 = rng(hash(`${seed}:rondes`));
  const waves = [[2, 0.62], [3, 0.5], [5, 0.26]].map(([n, amp]) => ({ n: n!, amp: amp!, p: r0() * TAU, turn: (0.25 + r0() * 0.35) * (r0() < 0.5 ? -1 : 1) }));
  const start = HOME_ANGLE + 0.12;
  /** la part du tour faite à cet angle, depuis l'avenue de devant */
  const turnOf = (a: number) => (((a - start) % TAU) + TAU) % TAU / TAU;
  const radius = (k: number, a: number) => {
    if (!spiral && k <= 0) return PLAZA;
    const wob = waves.reduce((s, w) => s + w.amp * Math.sin(w.n * a + w.p + w.turn * (k + (spiral ? turnOf(a) : 0))), 0);
    const t = spiral ? k - 1 + turnOf(a) : k;
    return PLAZA + PITCH * t + wob * Math.min(1, t * 0.75);
  };
  // Les ruelles de chaque bande, entre la rue k et la rue k + 1 : de quoi ne jamais longer plus d'une quinzaine de mètres.
  const lanes: { k: number; a: number; b: number; pa: P; pb: P }[][] = [];
  for (let k = 0; k < RINGS; k++) {
    const r = rng(hash(`${seed}:ruelles:${k}`)), rm = PLAZA + PITCH * (k + 0.5), list: (typeof lanes)[number] = [];
    for (let s = 0; s < 3; s++) {
      const a0 = av(s, rm), n = Math.max(2, Math.round(((TAU / 3) * rm) / 17));
      for (let j = 1; j < n; j++) {
        const a = a0 + ((TAU / 3) * (j + (r() - 0.5) * 0.36)) / n, slant = ((r() - 0.5) * 2.4) / rm;
        const x = a - slant, y = a + slant, ra = radius(k, x), rb = radius(k + 1, y);
        list.push({ k, a: x, b: y, pa: [ra * Math.cos(x), ra * Math.sin(x)], pb: [rb * Math.cos(y), rb * Math.sin(y)] });
      }
    }
    lanes.push(list);
  }
  const offSeg = (x: number, z: number, a: P, b: P) => {
    const dx = b[0] - a[0], dz = b[1] - a[1], t = Math.max(0, Math.min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)));
    return Math.hypot(x - a[0] - dx * t, z - a[1] - dz * t);
  };
  /** Le point est sur une rue, une ruelle ou une avenue. */
  const paved = (x: number, z: number): boolean => {
    const r = Math.hypot(x, z), a = Math.atan2(z, x);
    for (let n = 0; n < 3; n++) if (Math.abs(diff(a - av(n, r))) * r < AVENUE + 0.35) return true;
    const near = Math.round((r - PLAZA) / PITCH);
    for (let k = Math.max(1, near - 1); k <= near + 2; k++) if (Math.abs(r - radius(k, a)) < STREET + 0.12) return true;
    for (let k = Math.max(0, near - 2); k <= Math.min(RINGS - 1, near + 1); k++) {
      for (const l of lanes[k]!) if (offSeg(x, z, l.pa, l.pb) < LANE + 0.16) return true;
    }
    return false;
  };
  const spots = new Map<BuildingType, Spot[]>();
  /** Toutes les places du plan pour ce type, une tous les 30 cm de rue, de chaque côté. */
  const spotsOf = (type: BuildingType): Spot[] => {
    const known = spots.get(type);
    if (known) return known;
    const [w, d] = sizeOf(type), out: Spot[] = [];
    for (let k = 0; k <= RINGS - 1; k++) {
      const n = Math.round((TAU * (PLAZA + PITCH * k)) / 0.3);
      for (const side of [1, -1] as const) {
        if (k === 0 && side < 0) continue;
        for (let m = 0; m < n; m++) {
          const a = (TAU * m) / n, r = radius(k, a), e = 0.6 / r;
          // Deux maisons voisines ne sont pas au cordeau : le recul change tous les six mètres environ.
          const luck = hash(`${seed}:${k}:${side}:${Math.floor((a * r) / 6)}`);
          const back = (k === 0 ? FRONT - PLAZA : STREET + 0.22) + ((luck % 100) / 100) * 0.5;
          const A: P = [radius(k, a - e) * Math.cos(a - e), radius(k, a - e) * Math.sin(a - e)];
          const B: P = [radius(k, a + e) * Math.cos(a + e), radius(k, a + e) * Math.sin(a + e)];
          const l = Math.hypot(B[0] - A[0], B[1] - A[1]);
          if (l > 3) continue; // la couture de la spirale
          let nx = (B[1] - A[1]) / l, nz = -(B[0] - A[0]) / l;
          if (nx * Math.cos(a) + nz * Math.sin(a) < 0) [nx, nz] = [-nx, -nz];
          nx *= side; nz *= side;
          const h = back + d / 2, x = r * Math.cos(a) + nx * h, z = r * Math.sin(a) + nz * h;
          const rect: Rect = [x, z, Math.atan2(-nx, -nz) + (((luck >> 8) % 100) / 100 - 0.5) * 0.09, w, d];
          const edge = rim(rect), far = edge.map((p) => Math.hypot(p[0], p[1]));
          if (Math.min(...far) < FRONT - 0.05 || edge.some((p) => paved(p[0], p[1]))) continue;
          out.push({ k, a, side, reach: Math.max(...far), pose: { ...poseOf(type, rect, luck >> 4), key: `${k},${a}` } });
        }
      }
    }
    spots.set(type, out);
    return out;
  };
  const built: Pose[] = [];
  const places = (type: BuildingType, wall: number) => spotsOf(type)
    .filter((s) => s.reach <= wall - 1.7 && !built.some((b) => touch(b.rect, s.pose.rect, 0.28))).map((s) => s.pose);

  // Les rues : un réseau de points, et le plus court chemin de chaque porte à la place.
  const nodes: { x: number; z: number; r: number }[] = [];
  const links: { a: number; b: number; w: number; half: number; cls: number; lane?: number }[] = [];
  const ringNodes: number[][] = [];
  const node = (r: number, a: number) => nodes.push({ x: r * Math.cos(a), z: r * Math.sin(a), r }) - 1;
  const link = (a: number, b: number, k: number, half: number, cls: number, lane?: number) =>
    void links.push({ a, b, w: Math.hypot(nodes[a]!.x - nodes[b]!.x, nodes[a]!.z - nodes[b]!.z) * k, half, cls, lane });
  const starts: number[] = [];
  const avNodes: number[][] = [0, 1, 2].map((n) => {
    const out: number[] = [];
    for (let r = PLAZA - 0.2; r < 92; r += 1.3) {
      out.push(node(r, av(n, r)));
      if (out.length > 1) link(out.at(-2)!, out.at(-1)!, 0.7, AVENUE, 2);
    }
    starts.push(out[0]!);
    return out;
  });
  const closest = (list: number[], x: number, z: number) => list.reduce((b, n) => (Math.hypot(nodes[n]!.x - x, nodes[n]!.z - z) < Math.hypot(nodes[b]!.x - x, nodes[b]!.z - z) ? n : b), list[0]!);
  for (let k = 0; k < RINGS; k++) {
    const n = Math.round((TAU * (PLAZA + PITCH * k)) / 1.1);
    const list = Array.from({ length: n }, (_, m) => { const a = start + (TAU * (m + 0.5)) / n; return node(radius(k, a), a); });
    ringNodes.push(list);
    if (k === 0) { starts.push(...list.filter((m) => nodes[m]!.r <= PLAZA + 0.8)); }
    if (k > 0) list.forEach((m, i) => { if (i + 1 < n || !spiral) link(m, list[(i + 1) % n]!, 1, STREET, 1); });
    if (spiral && k > 0) link(ringNodes[k - 1]!.at(-1)!, list[0]!, 1, STREET, 1);
    for (const line of avNodes) {
      let best: [number, number] = [list[0]!, line[0]!], near = Infinity;
      for (const a of line) for (const m of list) { const d = Math.hypot(nodes[a]!.x - nodes[m]!.x, nodes[a]!.z - nodes[m]!.z); if (d < near) [best, near] = [[m, a], d]; }
      link(best[0], best[1], 0.1, 0, -1);
    }
  }
  const laneInfo: { ends: [number, number]; pa: P; pb: P }[] = [];
  for (const l of lanes.flat()) {
    if (!ringNodes[l.k + 1]) continue;
    const id = laneInfo.length, ends: [number, number] = [closest(ringNodes[l.k]!, ...l.pa), closest(ringNodes[l.k + 1]!, ...l.pb)];
    const steps = 6;
    let prev = -1;
    for (let i = 0; i <= steps; i++) {
      const x = l.pa[0] + ((l.pb[0] - l.pa[0]) * i) / steps, z = l.pa[1] + ((l.pb[1] - l.pa[1]) * i) / steps;
      const m = nodes.push({ x, z, r: Math.hypot(x, z) }) - 1;
      if (i === 0) link(ends[0], m, 1, 0, -1);
      else link(prev, m, 1.15, LANE, 1, id);
      prev = m;
    }
    link(prev, ends[1], 1, 0, -1);
    laneInfo.push({ ends, pa: l.pa, pb: l.pb });
  }
  // Pour chaque rue, le bout qui suit chaque point ; pour chaque ruelle, ses bouts.
  const pair = new Map<number, number>();
  const laneLinks: number[][] = laneInfo.map(() => []);
  links.forEach((l, i) => { if (l.lane !== undefined) laneLinks[l.lane]!.push(i); else if (l.cls === 1) pair.set(l.a * 1e5 + l.b, i); });
  const ownLinks = ringNodes.map((list) => list.map((m, i) => pair.get(m * 1e5 + list[(i + 1) % list.length]!) ?? -1));
  const around: [number, number][][] = nodes.map(() => []);
  links.forEach((l, i) => { around[l.a]!.push([l.b, i]); around[l.b]!.push([l.a, i]); });
  const dist = nodes.map(() => Infinity), back: ([number, number] | null)[] = nodes.map(() => null);
  {
    const todo = new Set<number>(starts);
    starts.forEach((s) => (dist[s] = 0));
    while (todo.size) {
      let n = -1;
      for (const m of todo) if (n < 0 || dist[m]! < dist[n]!) n = m;
      todo.delete(n);
      for (const [o, i] of around[n]!) if (dist[n]! + links[i]!.w < dist[o]! - 1e-9) { dist[o] = dist[n]! + links[i]!.w; back[o] = [n, i]; todo.add(o); }
    }
  }
  const edges = (wall: number): Edge[] => {
    const on = new Set<number>();
    const home = (n: number) => { for (let s = back[n]; s && !on.has(s[1]); s = back[s[0]]) on.add(s[1]); };
    for (const b of built) {
      const [k, a] = b.key!.split(',').map(Number) as [number, number];
      if (k === 0 && !spiral) continue;
      const list = ringNodes[k]!, span = (b.rect[3] / 2 + 0.3) / radius(k, a);
      const door = list.filter((m) => Math.abs(diff(Math.atan2(nodes[m]!.z, nodes[m]!.x) - a)) <= span);
      ownLinks[k]!.forEach((i) => { if (i >= 0 && door.includes(links[i]!.a) && door.includes(links[i]!.b)) on.add(i); });
      door.forEach(home);
    }
    const used = new Set<number>();
    on.forEach((i) => { used.add(links[i]!.a); used.add(links[i]!.b); });
    // Un bout de rue qui manque entre deux bouts tracés se trace aussi : pas d'impasse à trois mètres d'une autre.
    ownLinks.forEach((own, k) => {
      if (k === 0) return;
      const n = own.length;
      if (!own.some((i) => on.has(i))) return;
      const first = own.findIndex((i) => on.has(i));
      let gap: number[] = [];
      for (let s = 1; s <= n; s++) {
        const i = own[(first + s) % n]!;
        if (i < 0) { gap = Array(99).fill(0); continue; }
        if (!on.has(i)) { gap.push(i); continue; }
        if (gap.length * 1.1 <= 8) gap.forEach((g) => on.add(g));
        gap = [];
      }
    });
    laneInfo.forEach((l, id) => {
      if (!used.has(l.ends[1]) || !(used.has(l.ends[0]) || nodes[l.ends[0]]!.r <= PLAZA + 0.8)) return;
      const mx = (l.pa[0] + l.pb[0]) / 2, mz = (l.pa[1] + l.pb[1]) / 2;
      if (built.filter((b) => Math.hypot(b.rect[0] - mx, b.rect[1] - mz) < 5).length < 2) return;
      laneLinks[id]!.forEach((i) => on.add(i));
    });
    links.forEach((l, i) => { if (l.cls === 2 && Math.max(nodes[l.a]!.r, nodes[l.b]!.r) < wall + 2.6) on.add(i); else if (l.cls === 2) on.delete(i); });
    return [...on].map((i) => links[i]!).filter((l) => l.cls > 0 && (l.cls === 2 || Math.max(nodes[l.a]!.r, nodes[l.b]!.r) < wall - 0.9))
      .map((l): Edge => [nodes[l.a]!.x, nodes[l.a]!.z, nodes[l.b]!.x, nodes[l.b]!.z, l.half, l.cls]);
  };
  return {
    built, places, edges,
    near: (type, x, z, wall, within) => nearest(places(type, wall), x, z, within, (p) => (built.some((b) => touch(b.rect, p.rect, 0.8)) ? 0.8 : 0)),
    add: (p) => void built.push(p),
  };
}
