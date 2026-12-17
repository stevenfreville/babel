// Les rues qui poussent : aucun plan d'avance. Un bâtiment se range au bord d'un chemin, la porte vers lui ; quand il n'y
// a plus de place au bord, il se pose un peu plus loin et le chemin le plus court part de sa porte vers le réseau.
import type { BuildingType } from '../../../../app/src/rules/defs';
import { FRONT, type Edge, type P, PLAZA, type Plan, type Pose, type Rect, TAU, avenues, hash, inside, nearest, poseOf, rim, rng, sizeOf, touch } from './geo';

const STREET = 0.46, STEP = 0.45;
/** Un passage reste libre tous les GAP points de chemin (une douzaine de mètres), de chaque côté : un chemin pourra en partir. */
const GAP = 28, GAP_AT = 15;
/** un point de chemin : sa tangente, sa demi-largeur, son chemin */
interface Net { x: number; z: number; tx: number; tz: number; half: number; s: number }
type Grown = Pose & { path?: P[]; open?: boolean };

export function branches(seed: number): Plan {
  const av = avenues(seed), net: Net[] = [], strokes: P[][] = [], built: Pose[] = [];
  for (let k = 0; k < 132; k++) {
    const a = (TAU * k) / 132;
    net.push({ x: PLAZA * Math.cos(a), z: PLAZA * Math.sin(a), tx: -Math.sin(a), tz: Math.cos(a), half: 0.55, s: -1 });
  }
  for (let n = 0; n < 3; n++) {
    for (let r = PLAZA + 0.5; r < 92; r += STEP) {
      const a = av(n, r), b = av(n, r + 0.1), x = r * Math.cos(a), z = r * Math.sin(a);
      const dx = (r + 0.1) * Math.cos(b) - x, dz = (r + 0.1) * Math.sin(b) - z, l = Math.hypot(dx, dz);
      net.push({ x, z, tx: dx / l, tz: dz / l, half: 0.9, s: -2 - n });
    }
  }
  const grid = new Map<number, number[]>();
  const cell = (x: number, z: number) => Math.floor((x + 200) / 3) * 1000 + Math.floor((z + 200) / 3);
  const index = (n: number) => { const c = cell(net[n]!.x, net[n]!.z), l = grid.get(c); if (l) l.push(n); else grid.set(c, [n]); };
  net.forEach((_, n) => index(n));
  /** Les passages gardés, et combien de points a chaque chemin. */
  const holes: { x: number; z: number; n: number }[] = [], count = new Map<number, number>(), mouths = new Set<number>();
  const keep = (n: number) => {
    const p = net[n]!, c = count.get(p.s) ?? 0;
    count.set(p.s, c + 1);
    if (p.s === -1 || c % GAP !== (GAP_AT + (p.s < -1 ? Math.abs(p.s) * 5 : 0)) % GAP) return;
    mouths.add(n);
    for (const side of [1, -1]) for (let l = 1; l <= 4.6; l += 0.6) holes.push({ x: p.x - p.tz * side * l, z: p.z + p.tx * side * l, n });
  };
  net.forEach((_, n) => keep(n));
  const netNear = (x: number, z: number, r: number): number[] => {
    const out: number[] = [];
    for (let a = -Math.ceil(r / 3); a <= Math.ceil(r / 3); a++) for (let b = -Math.ceil(r / 3); b <= Math.ceil(r / 3); b++) for (const n of grid.get(cell(x + a * 3, z + b * 3)) ?? []) if (Math.hypot(net[n]!.x - x, net[n]!.z - z) <= r) out.push(n);
    return out;
  };
  const free = (rect: Rect, wall: number): boolean => {
    const edge = rim(rect);
    if (edge.some((p) => { const r = Math.hypot(p[0], p[1]); return r < FRONT - 0.05 || r > wall - 1.7; })) return false;
    if (built.some((b) => touch(b.rect, rect, 0.28))) return false;
    const reach = Math.hypot(rect[3], rect[4]) / 2 + 1;
    if (holes.some((h) => Math.abs(h.x - rect[0]) < reach && Math.abs(h.z - rect[1]) < reach && inside(rect, h.x, h.z, STREET + 0.1))) return false;
    return !netNear(rect[0], rect[1], Math.hypot(rect[3], rect[4]) / 2 + 1).some((n) => inside(rect, net[n]!.x, net[n]!.z, net[n]!.half + 0.08));
  };
  /** La maison au bord du point p, du côté `side` : la porte vers le chemin. */
  const beside = (p: { x: number; z: number; tx: number; tz: number; half: number }, side: number, type: BuildingType, back: number): Rect => {
    const [w, d] = sizeOf(type), nx = -p.tz * side, nz = p.tx * side, h = p.half + back + d / 2;
    return [p.x + nx * h, p.z + nz * h, Math.atan2(-nx, -nz), w, d];
  };
  const along = (type: BuildingType, wall: number): Grown[] => {
    const out: Grown[] = [];
    net.forEach((p, n) => {
      const r = Math.hypot(p.x, p.z);
      if (r > wall - 2) return;
      for (const side of [1, -1]) {
        if (p.s === -1 && -p.tz * side * p.x + p.tx * side * p.z < 0) continue;
        const luck = hash(`${seed}:${p.s}:${side}:${Math.floor(n / 13)}`);
        for (const back of [0.2 + (luck % 40) / 100, 0.95]) {
          const rect = beside(p, side, type, p.s === -1 ? Math.max(back, 0.25) : back);
          if (!free(rect, wall)) continue;
          out.push(poseOf(type, rect, luck >> 3));
          break;
        }
      }
    });
    return out;
  };
  /** Un bâtiment loin de tout chemin : là où la place manque, des points tirés au sort, la porte vers le chemin voisin. */
  const openings = (type: BuildingType, wall: number): Grown[] => {
    const out: Grown[] = [], [w, d] = sizeOf(type), r = rng(hash(`${seed}:neuf:${built.length}`));
    for (let k = 0; k < 420; k++) {
      const a = r() * TAU, rad = FRONT + 2.5 + r() * (wall - 5 - FRONT - 2.5), x = rad * Math.cos(a), z = rad * Math.sin(a), turn = r();
      if (netNear(x, z, d / 2 + 2.4).length) continue;
      const close = netNear(x, z, 13);
      if (!close.length) continue;
      const n = close.reduce((m, q) => (Math.hypot(net[q]!.x - x, net[q]!.z - z) < Math.hypot(net[m]!.x - x, net[m]!.z - z) ? q : m));
      const yaw = Math.atan2(net[n]!.x - x, net[n]!.z - z) + (turn < 0.4 ? 0 : turn < 0.7 ? 1.1 : -1.1) + (r() - 0.5) * 0.5;
      const rect: Rect = [x, z, yaw, w, d];
      if (free(rect, wall)) out.push({ ...poseOf(type, rect, k), open: true });
    }
    return out;
  };
  /** Le chemin le plus court d'une porte au réseau, sans traverser un bâtiment, puis adouci. */
  const route = (rect: Rect, wall: number): P[] | null => {
    const G = 0.5, R = wall + 2, N = Math.ceil((2 * R) / G) + 1, dx = Math.sin(rect[2]), dz = Math.cos(rect[2]);
    const at = (c: number): P => [(c % N) * G - R, Math.floor(c / N) * G - R], cellOf = (x: number, z: number) => Math.round((z + R) / G) * N + Math.round((x + R) / G);
    const all = [...built.map((b) => b.rect), rect], memo = new Map<number, number>();
    const cost = (c: number): number => {
      const known = memo.get(c);
      if (known !== undefined) return known;
      const [x, z] = at(c);
      let g = Math.hypot(x, z) > wall - 1.9 ? 99 : 0;
      for (const b of all) if (Math.abs(b[0] - x) < 6 && Math.abs(b[1] - z) < 6) { if (inside(b, x, z, STREET + 0.08)) { g = 99; break; } if (inside(b, x, z, 1.1)) g = Math.max(g, 0.5); }
      memo.set(c, g);
      return g;
    };
    const ends = new Map<number, number>();
    net.forEach((p, n) => { if (Math.hypot(p.x, p.z) < wall - 1.5) { const c = cellOf(p.x, p.z); if (!ends.has(c)) ends.set(c, n); } });
    const door: P = [rect[0] + dx * (rect[4] / 2 + 0.75), rect[1] + dz * (rect[4] / 2 + 0.75)], from = cellOf(...door);
    if (cost(from) >= 99) return null;
    const dist = new Map<number, number>([[from, 0]]), prev = new Map<number, number>(), heap: [number, number][] = [[0, from]];
    const push = (v: [number, number]) => { let i = heap.push(v) - 1; while (i) { const q = (i - 1) >> 1; if (heap[q]![0] <= v[0]) break; heap[i] = heap[q]!; i = q; } heap[i] = v; };
    const pop = () => { const top = heap[0]!, v = heap.pop()!; if (heap.length) { let i = 0; for (;;) { let c = 2 * i + 1; if (c >= heap.length) break; if (c + 1 < heap.length && heap[c + 1]![0] < heap[c]![0]) c++; if (heap[c]![0] >= v[0]) break; heap[i] = heap[c]!; i = c; } heap[i] = v; } return top; };
    const steps: [number, number][] = [];
    for (let a = -2; a <= 2; a++) for (let b = -2; b <= 2; b++) if ((a || b) && !(a % 2 === 0 && b % 2 === 0)) steps.push([b * N + a, Math.hypot(a, b) * G]);
    let end = -1;
    while (heap.length) {
      const [d, c] = pop();
      if (d > dist.get(c)! + 1e-9) continue;
      if (d > 34) break;
      if (ends.has(c)) { end = c; break; }
      for (const [s, l] of steps) { const n = c + s, g = cost(n); if (g >= 99) continue; const nd = d + l * (1 + g); if (nd < (dist.get(n) ?? Infinity) - 1e-9) { dist.set(n, nd); prev.set(n, c); push([nd, n]); } }
    }
    if (end < 0) return null;
    const cells = [end];
    while (cells.at(-1) !== from) cells.push(prev.get(cells.at(-1)!)!);
    const o = net[ends.get(end)!]!;
    let pts: P[] = [[o.x, o.z], ...cells.slice(1, -1).map(at), door];
    // Le chemin longe la façade, jusqu'au bout du bâtiment : pas de coude à la porte.
    for (let k = 0; k < 120; k++) pts = pts.map((p, i) => { if (!i || i === pts.length - 1) return p; const m: P = [(pts[i - 1]![0] + 2 * p[0] + pts[i + 1]![0]) / 4, (pts[i - 1]![1] + 2 * p[1] + pts[i + 1]![1]) / 4]; return cost(cellOf(...m)) < 99 ? m : p; });
    return pts;
  };
  const lay = (path: P[], s: number) => {
    for (let i = 1; i < path.length; i++) {
      const a = path[i - 1]!, b = path[i]!, l = Math.hypot(b[0] - a[0], b[1] - a[1]);
      if (l < 1e-6) continue;
      net.push({ x: b[0], z: b[1], tx: (b[0] - a[0]) / l, tz: (b[1] - a[1]) / l, half: STREET, s });
      index(net.length - 1);
      keep(net.length - 1);
    }
  };
  const places = (type: BuildingType, wall: number): Grown[] => [...along(type, wall), ...openings(type, wall)];
  return {
    built, places,
    near: (type, x, z, wall, within) => nearest(places(type, wall), x, z, within, (p) => (built.some((b) => touch(b.rect, p.rect, 0.8)) ? 0.8 : 0) - ((p as Grown).open ? 1.2 : 0)),
    ready: (p, wall) => {
      const g = p as Grown;
      if (g.open && !g.path) g.path = route(p.rect, wall) ?? undefined;
      return !g.open || !!g.path;
    },
    add: (p) => {
      built.push(p);
      const g = p as Grown;
      if (!g.path) return;
      strokes.push([...g.path]);
      lay(g.path, strokes.length - 1);
    },
    edges: (wall) => {
      const out: Edge[] = [];
      for (let n = 0; n < 3; n++) {
        let prev: P | undefined;
        for (let r = PLAZA - 0.2; r < wall + 2.4; r += 1.3) { const a = av(n, r), q: P = [r * Math.cos(a), r * Math.sin(a)]; if (prev) out.push([...prev, ...q, 0.78, 2]); prev = q; }
      }
      for (const s of strokes) for (let i = 0; i + 1 < s.length; i += 2) out.push([...s[i]!, ...s[Math.min(i + 2, s.length - 1)]!, STREET, 1]);
      return out;
    },
  };
}
