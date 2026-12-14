// Le plan de la cité : les rues existent avant les bâtiments, et on ne bâtit pas dessus.
// Plan carré, place ronde. Steven avait choisi le rond le 14 décembre, puis l'a quitté le jour même : des rues courbes
// sur des cases carrées laissaient du sable entre les maisons et peu de place aux gros bâtiments
// (art/progression/plans-de-ville). La place suit toujours la tour ; autour, des enceintes de rues droites, et quatre
// avenues dans les axes vers les portes. Le même pour tous les royaumes : il ne dépend de rien.
// Une rue ne se dessine qu'une fois bordée d'un bâtiment (planData), mais sa place est réservée dès le départ.
// Godot ne refait pas ce calcul : il reçoit les cases et les bouts de rue dans l'état de la cité (city/snapshot.ts).

import { CELL_M } from './creek';

/** 2 : une avenue, de la place à une porte du rempart ; 1 : une rue d'enceinte ; 0 : une ruelle, entre deux enceintes. */
export type StreetClass = 0 | 1 | 2;

/** Le plan est tracé jusqu'à ce rayon, en cases : bien au-delà de ce qu'une cité atteint (une quinzaine en un an d'assidu). */
export const PLAN_RADIUS = 40;
/** Rayon de la place, en cases² : les cases dont le centre est à 3,6 cases de la tour au plus. */
const PLAZA_R2 = 13;
/** La première enceinte passe à tant de cases de la tour, puis une toutes les trois cases : des îlots de deux cases de fond. */
const RING_FIRST = 6;
const RING_STEP = 3;
/** Une ruelle coupe les îlots toutes les tant de cases, de part et d'autre de chaque avenue : jamais une rangée sans fin. */
const LANE_EVERY = 5;
/** Demi-largeur dessinée, en mètres : avenue, rue, ruelle. */
const HALF_WIDTH: Record<StreetClass, number> = { 2: 0.78, 1: 0.55, 0: 0.42 };
/** Le rempart passe à tant de cases au-delà de la zone (Rampart.MARGIN dans Godot) : aucune rue ne se trace dehors. */
const WALL_MARGIN = 0.78;
/** Les quatre avenues, celle qui descend vers la vue d'accueil d'abord (Godot y cale la piste du désert). */
const AXES: [number, number][] = [[0, 1], [1, 0], [-1, 0], [0, -1]];

const key = (i: number, j: number) => `${i},${j}`;

interface Net {
  /** case réservée par une rue -> sa classe */
  street: Map<string, StreetClass>;
  /** les carrefours, en mètres : le centre de chaque case de rue */
  nodes: [number, number][];
  edges: { a: number; b: number; cls: StreetClass }[];
  /** par où une rue rejoint la place : le voisin et le bout de rue qui y mènent, pour chaque carrefour */
  toPlaza: ({ node: number; edge: number } | null)[];
  /** angles des quatre avenues : les portes du rempart */
  exits: number[];
}

let net: Net | undefined;

function build(): Net {
  const nodes: [number, number][] = [];
  const nodeAt = new Map<string, number>();
  const edges: Net['edges'] = [];
  const street = new Map<string, StreetClass>();
  const node = (i: number, j: number) => {
    const k = key(i, j);
    let n = nodeAt.get(k);
    if (n === undefined) {
      n = nodes.length;
      nodes.push([i * CELL_M, j * CELL_M]);
      nodeAt.set(k, n);
    }
    return n;
  };
  /** Une rue qui suit des cases voisines : elle passe par leurs centres et les réserve (sauf celles de la place). */
  const line = (cells: [number, number][], cls: StreetClass) => {
    let prev = -1;
    for (const [i, j] of cells) {
      if (!isPlaza(i, j)) street.set(key(i, j), Math.max(cls, street.get(key(i, j)) ?? 0) as StreetClass);
      const n = node(i, j);
      if (prev >= 0) edges.push({ a: prev, b: n, cls });
      prev = n;
    }
  };

  // Les avenues partent de sous les dalles de la place, une case avant son bord.
  for (const [di, dj] of AXES) {
    line(Array.from({ length: PLAN_RADIUS - 2 }, (_, n): [number, number] => [di * (n + 3), dj * (n + 3)]), 2);
  }
  for (let k = RING_FIRST; k <= PLAN_RADIUS; k += RING_STEP) {
    // L'enceinte : le tour du carré de côté 2k, fermé.
    const ring: [number, number][] = [];
    for (let i = -k; i <= k; i++) ring.push([i, k]);
    for (let j = k - 1; j >= -k; j--) ring.push([k, j]);
    for (let i = k - 1; i >= -k; i--) ring.push([i, -k]);
    for (let j = -k + 1; j <= k; j++) ring.push([-k, j]);
    line(ring, 1);
    // Les ruelles : en travers de l'îlot qui la sépare de l'enceinte d'avant. Le premier îlot, court, n'en a pas.
    if (k === RING_FIRST) continue;
    for (let c = LANE_EVERY; c <= k - RING_STEP; c += LANE_EVERY) {
      for (const side of [c, -c]) {
        for (const [di, dj] of AXES) {
          line(Array.from({ length: RING_STEP + 1 }, (_, n): [number, number] => {
            const depth = k - RING_STEP + n;
            return [di * depth - dj * side, dj * depth + di * side];
          }), 0);
        }
      }
    }
  }

  // De chaque carrefour, le plus court chemin de rues vers la place : une rue dessinée y est toujours reliée.
  const around: { node: number; edge: number }[][] = nodes.map(() => []);
  edges.forEach((e, n) => {
    around[e.a]!.push({ node: e.b, edge: n });
    around[e.b]!.push({ node: e.a, edge: n });
  });
  const toPlaza: Net['toPlaza'] = nodes.map(() => null);
  const seen = nodes.map(([x, z]) => isPlaza(Math.round(x / CELL_M), Math.round(z / CELL_M)));
  let todo = nodes.flatMap((_, n) => (seen[n] ? [n] : []));
  while (todo.length) {
    const next: number[] = [];
    for (const n of todo) {
      for (const o of around[n]!) {
        if (seen[o.node]) continue;
        seen[o.node] = true;
        toPlaza[o.node] = { node: n, edge: o.edge };
        next.push(o.node);
      }
    }
    todo = next;
  }
  return { street, nodes, edges, toPlaza, exits: AXES.map(([di, dj]) => Math.atan2(dj, di)) };
}

const plan = () => (net ??= build());

/** La place, tour comprise : elle reste libre. */
export function isPlaza(i: number, j: number): boolean {
  return i * i + j * j <= PLAZA_R2;
}

/** La classe de la rue qui réserve cette case, s'il y en a une. */
export function streetClass(i: number, j: number): StreetClass | undefined {
  return plan().street.get(key(i, j));
}

/** Une case où le plan laisse bâtir : ni la place, ni une rue. */
export function buildable(i: number, j: number): boolean {
  return !isPlaza(i, j) && !plan().street.has(key(i, j));
}

/**
 * Le côté de la porte d'un bâtiment posé en (i, j), de w cases sur d : vers la rue (ou la place) qui le borde,
 * de préférence une face que montre la vue d'accueil (+i, +j), puis la rue la plus large. null si aucune ne le borde.
 */
export function doorSide(i: number, j: number, w: number, d: number): [number, number] | null {
  let best: { rank: number; side: [number, number] } | null = null;
  const sides: [number, number][] = [[1, 0], [0, 1], [-1, 0], [0, -1]];
  sides.forEach(([di, dj], n) => {
    let cls = -1;
    for (let c = 0; c < (di ? d : w); c++) {
      const ci = di ? i + (di > 0 ? w : -1) : i + c;
      const cj = di ? j + c : j + (dj > 0 ? d : -1);
      cls = Math.max(cls, isPlaza(ci, cj) ? 3 : (streetClass(ci, cj) ?? -1));
    }
    if (cls < 0) return;
    const rank = (n < 2 ? 0 : 10) - cls;
    if (!best || rank < best.rank) best = { rank, side: [di, dj] };
  });
  return (best as { side: [number, number] } | null)?.side ?? null;
}

/** Ce que Godot dessine du plan (TownGround._plan_paths). */
export interface PlanData {
  /** cases réservées par la place ou par une rue, autour de la zone : ni champ ni jardin n'y pousse */
  cells: [number, number][];
  /** bouts de rue à tracer, en mètres : ax, az, bx, bz, demi-largeur, classe */
  edges: [number, number, number, number, number, StreetClass][];
  /** angles des avenues : les portes du rempart */
  exits: number[];
}

let last: { sig: string; data: PlanData } | undefined;

/**
 * Le plan tel qu'il se voit aujourd'hui : les avenues toujours, jusqu'à leur porte ; une rue dès qu'un bâtiment la
 * borde, avec le chemin qui la relie à la place, et jamais hors du rempart. `occ` : les cases bâties, « i,j ».
 */
export function planData(occ: ReadonlySet<string>, radius: number): PlanData {
  const sig = `${radius}|${[...occ].join(' ')}`;
  if (last?.sig === sig) return last.data;
  const p = plan();
  // Une avenue dépasse un peu sa porte : la piste du désert la prolonge.
  const gate = (radius + 1.5) * CELL_M;
  const wall = (radius + WALL_MARGIN) * CELL_M - 0.3;
  const on = new Set<number>();
  p.edges.forEach((e, n) => {
    const [ax, az] = p.nodes[e.a]!;
    const [bx, bz] = p.nodes[e.b]!;
    const mx = (ax + bx) / 2, mz = (az + bz) / 2;
    if (e.cls === 2) {
      if (Math.hypot(mx, mz) <= gate) on.add(n);
      return;
    }
    if (Math.hypot(ax, az) > wall || Math.hypot(bx, bz) > wall) return;
    let lined = false;
    for (let i = Math.ceil(mx / CELL_M - 1.3); i <= mx / CELL_M + 1.3 && !lined; i++) {
      for (let j = Math.ceil(mz / CELL_M - 1.3); j <= mz / CELL_M + 1.3; j++) if (occ.has(key(i, j))) lined = true;
    }
    if (!lined) return;
    on.add(n);
    for (const end of [e.a, e.b]) {
      for (let step = p.toPlaza[end]; step; step = p.toPlaza[step.node]) on.add(step.edge);
    }
  });
  const round = (v: number) => Math.round(v * 1000) / 1000;
  const edges: PlanData['edges'] = [];
  for (const n of [...on].sort((a, b) => a - b)) {
    const e = p.edges[n]!;
    const [ax, az] = p.nodes[e.a]!;
    const [bx, bz] = p.nodes[e.b]!;
    if (Math.hypot(ax, az) > gate + 0.6 && Math.hypot(bx, bz) > gate + 0.6) continue;
    edges.push([round(ax), round(az), round(bx), round(bz), HALF_WIDTH[e.cls], e.cls]);
  }
  const cells: [number, number][] = [];
  const lim = radius + 2;
  for (let j = -lim; j <= lim; j++) for (let i = -lim; i <= lim; i++) if (!buildable(i, j)) cells.push([i, j]);
  last = { sig, data: { cells, edges, exits: p.exits } };
  return last.data;
}
