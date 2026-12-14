"""Des plans de rues pour la cité (essais du 13 décembre) : les rues existent AVANT les bâtiments.

Un plan dit quelles cases sont réservées (place, avenues, rues) : on n'y bâtit pas. Il ne dépend que du nom
du plan, de la graine et du rayon ; les bâtiments n'y changent rien. Seul le dessin dépend d'eux : une rue ne
se trace qu'une fois bordée d'un bâtiment, les avenues toujours.

Trois plans, trois langages :
  carre   la tour sur une place carrée, des enceintes de rues carrées autour, quatre avenues dans les axes ;
  rond    la place ronde, des rues en anneaux, des rayons vers les portes ;
  medina  des îlots de tailles inégales, des ruelles en T, aucune rue ne traverse la ville.

Sortie (plan_data) : ce que la copie du jeu sait dessiner (TownGround._plan_paths) :
  {"name", "plaza": "square"|"round", "cells": [[i, j], ...], "edges": [[ax, az, bx, bz, demi_largeur, classe], ...],
   "exits": [angle, ...]}
"""
import math
import random

CELL = 2.5
TOWER_HALF = 2
HOME_YAW = 0.62
HOME_ANGLE = math.pi / 2 - HOME_YAW      # l'angle (x, z) d'où regarde la vue d'accueil
W_AVENUE, W_STREET, W_LANE = 0.78, 0.55, 0.42


class Plan:
    def __init__(self, name, plaza):
        self.name = name
        self.plaza_kind = plaza
        self.plaza = set()        # cases de la place (tour comprise)
        self.street = {}          # case -> classe (2 avenue, 1 rue, 0 ruelle)
        self.nodes = []           # (x, z) en mètres
        self.node_at = {}
        self.edges = []           # (a, b, classe)
        self.exits = []
        self.exit_lines = []      # (dx, dz, décalage en cases) : une rue droite décalée de l'axe, sa porte dépend du rayon

    # --- construction ---
    def node(self, x, z):
        key = (round(x, 2), round(z, 2))
        if key not in self.node_at:
            self.node_at[key] = len(self.nodes)
            self.nodes.append((x, z))
        return self.node_at[key]

    def edge(self, a, b, cls):
        if a != b:
            self.edges.append((a, b, cls))

    def cell_line(self, cells, cls):
        """Une rue qui suit des cases voisines : elle passe par leurs centres."""
        prev = None
        for c in cells:
            if c in self.plaza and prev is None:
                continue
            self.street[c] = max(cls, self.street.get(c, 0))
            n = self.node(c[0] * CELL, c[1] * CELL)
            if prev is not None:
                self.edge(prev, n, cls)
            prev = n

    def stubs(self):
        """Une rue qui arrive de face sur la place la rejoint : jusqu'au bord (place carrée) ou sous ses dalles (ronde)."""
        for (i, j), cls in list(self.street.items()):
            for di, dj in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                pz = (i + di, j + dj)
                if pz in self.plaza and ((i - di, j - dj) in self.street or cls == 2):
                    a = self.node(i * CELL, j * CELL)
                    k = 0.5 if self.plaza_kind == "square" else 1.0
                    b = self.node((i + di * k) * CELL, (j + dj * k) * CELL)
                    self.edge(a, b, cls)

    def reserved(self):
        return set(self.street) | self.plaza

    def buildable(self, i, j):
        return (i, j) not in self.street and (i, j) not in self.plaza

    # --- ce qui se dessine ---
    def active_edges(self, occ, r_wall):
        """Les avenues toujours ; une rue dès qu'un bâtiment la borde, reliée à la place par le plus court."""
        adj = {}
        for k, (a, b, cls) in enumerate(self.edges):
            adj.setdefault(a, []).append((b, k))
            adj.setdefault(b, []).append((a, k))
        # Les nœuds au bord de la place : d'où l'on part.
        src = [n for n, (x, z) in enumerate(self.nodes) if self._near_plaza(x, z)]
        parent = {n: None for n in src}
        todo = list(src)
        while todo:
            nxt = []
            for n in todo:
                for m, k in adj.get(n, []):
                    if m not in parent:
                        parent[m] = (n, k)
                        nxt.append(m)
            todo = nxt
        on = set()
        cells = [(i * CELL, j * CELL) for (i, j) in occ]
        for k, (a, b, cls) in enumerate(self.edges):
            ax, az = self.nodes[a]
            bx, bz = self.nodes[b]
            if cls == 2:
                if math.hypot((ax + bx) / 2, (az + bz) / 2) <= r_wall:
                    on.add(k)
                continue
            mx, mz = (ax + bx) / 2, (az + bz) / 2
            if any(abs(cx - mx) <= CELL * 1.3 and abs(cz - mz) <= CELL * 1.3 for cx, cz in cells):
                on.add(k)
                for n in (a, b):
                    while parent.get(n) is not None:
                        n, kk = parent[n]
                        on.add(kk)
        return sorted(on)

    def _near_plaza(self, x, z):
        if self.plaza_kind == "square":
            return max(abs(x), abs(z)) <= 4.05 * CELL
        return math.hypot(x, z) <= 4.3 * CELL

    def data(self, occ, radius):
        r_wall = (radius + 1.5) * CELL
        width = {2: W_AVENUE, 1: W_STREET, 0: W_LANE}
        edges = []
        for k in self.active_edges(occ, r_wall):
            a, b, cls = self.edges[k]
            ax, az = self.nodes[a]
            bx, bz = self.nodes[b]
            if math.hypot(ax, az) > r_wall + 0.6 and math.hypot(bx, bz) > r_wall + 0.6:
                continue
            inside = (radius + 0.78) * CELL - 0.3
            if cls < 2 and (math.hypot(ax, az) > inside or math.hypot(bx, bz) > inside):
                continue
            edges.append([round(ax, 3), round(az, 3), round(bx, 3), round(bz, 3), width[cls], cls])
        lim = radius + 2
        cells = sorted([list(c) for c in self.street if abs(c[0]) <= lim and abs(c[1]) <= lim])
        exits = list(self.exits)
        rg = (radius + 0.78) * CELL
        for dx, dz, off in self.exit_lines:
            o = off * CELL
            along = math.sqrt(max(rg * rg - o * o, 0.0))
            x, z = (o, along * dz) if dx == 0 else (along * dx, o)
            exits.append(math.atan2(z, x))
        return {"name": self.name, "plaza": self.plaza_kind, "cells": cells, "edges": edges, "exits": exits,
                "plazaCells": sorted([list(c) for c in self.plaza])}


def _tower(i, j):
    return abs(i) <= TOWER_HALF and abs(j) <= TOWER_HALF


# --- Plan carré ---------------------------------------------------------------------------------

def carre(rmax=20, round_plaza=False):
    """Place carrée de 7 cases, enceintes de rues à 6, 9, 12... cases, îlots de 2 cases de fond entre elles.
    Quatre avenues dans les axes, une ruelle en travers des longs îlots.
    round_plaza : la place ronde du jeu à la place (la même sans ses quatre coins), les rues restent droites."""
    p = Plan("carre-rond" if round_plaza else "carre", "round" if round_plaza else "square")
    for i in range(-3, 4):
        for j in range(-3, 4):
            if not round_plaza or i * i + j * j <= 13:
                p.plaza.add((i, j))
    # Les avenues, de la place vers les portes : +z d'abord (la plus proche de la vue d'accueil).
    for dx, dz in [(0, 1), (1, 0), (-1, 0), (0, -1)]:
        p.cell_line([(dx * k, dz * k) for k in range(3, rmax + 1)], 2)
        p.exits.append(math.atan2(dz, dx))
    k = 6
    while k <= rmax:
        ring = [(i, k) for i in range(-k, k + 1)] + [(k, j) for j in range(k - 1, -k - 1, -1)] \
            + [(i, -k) for i in range(k - 1, -k - 1, -1)] + [(-k, j) for j in range(-k + 1, k + 1)]
        p.cell_line(ring, 1)
        # Les ruelles : en travers de l'îlot d'avant (cases k-2, k-1), tous les 5 à 6 cases, des deux côtés de l'avenue.
        if k >= 9:
            cuts = [c for c in range(5, k - 2, 5)]
            for c in cuts:
                for s in (1, -1):
                    for dx, dz in [(0, 1), (1, 0), (-1, 0), (0, -1)]:
                        # le long du côté (dx, dz), à la case c de l'avenue
                        tx, tz = -dz, dx
                        cells = [(dx * d + tx * c * s, dz * d + tz * c * s) for d in range(k - 3, k + 1)]
                        p.cell_line(cells, 0)
        k += 3
    p.stubs()
    return p


# --- Plan rond ----------------------------------------------------------------------------------

def rond(rmax=20):
    """Place ronde, rues en anneaux, rayons vers les portes. Les cases que touche une rue sont réservées."""
    p = Plan("rond", "round")
    for i in range(-4, 5):
        for j in range(-4, 5):
            if i * i + j * j <= 13:
                p.plaza.add((i, j))
    rings = []
    r = 6.2
    while r <= rmax + 1:
        rings.append(r)
        r += 3.3
    # Trois portes comme aujourd'hui (devant, à gauche, vers le fleuve), plus leurs opposées : six rayons.
    base = HOME_ANGLE
    spokes0 = [base + k * math.pi / 3 for k in range(6)]
    p.exits = [spokes0[0], spokes0[2], spokes0[4]]
    segs = []   # (points, classe)
    n_spokes = 6
    for q, rr in enumerate(rings):
        n = 12 * (q + 2)
        pts = [(rr * CELL * math.cos(base + math.tau * k / n), rr * CELL * math.sin(base + math.tau * k / n)) for k in range(n + 1)]
        segs.append((pts, 1))
    r_in = 3.6
    for q, rr in enumerate(rings + [rmax + 3]):
        # Les rayons : six jusqu'au premier anneau, douze ensuite (les îlots restent courts), vingt-quatre plus loin.
        count = 6 if q == 0 else (12 if q <= 3 else 24)
        for k in range(count):
            a = base + math.tau * k / count
            main = k % (count // 3) == 0 and (k // (count // 3)) in (0, 1, 2) and False
            is_exit = any(abs(math.remainder(a - e, math.tau)) < 1e-6 for e in p.exits)
            steps = max(2, int(round(rr - r_in)))
            pts = [((r_in + (rr - r_in) * t / steps) * CELL * math.cos(a), (r_in + (rr - r_in) * t / steps) * CELL * math.sin(a)) for t in range(steps + 1)]
            segs.append((pts, 2 if is_exit else 0))
        r_in = rr
    for pts, cls in segs:
        prev = None
        for (x, z) in pts:
            n = p.node(x, z)
            if prev is not None:
                p.edge(prev, n, cls)
            prev = n
    # Les cases réservées : celles dont le centre est à moins de 0,6 case d'une rue.
    lim = rmax + 2
    for (a, b, cls) in p.edges:
        ax, az = p.nodes[a]
        bx, bz = p.nodes[b]
        i0, i1 = int(math.floor(min(ax, bx) / CELL)) - 1, int(math.ceil(max(ax, bx) / CELL)) + 1
        j0, j1 = int(math.floor(min(az, bz) / CELL)) - 1, int(math.ceil(max(az, bz) / CELL)) + 1
        for i in range(max(i0, -lim), min(i1, lim) + 1):
            for j in range(max(j0, -lim), min(j1, lim) + 1):
                if (i, j) in p.plaza:
                    continue
                d = _dist_seg(i * CELL, j * CELL, ax, az, bx, bz)
                if d < (0.62 if cls < 2 else 0.68) * CELL:
                    p.street[(i, j)] = max(cls, p.street.get((i, j), 0))
    return p


def _dist_seg(px, pz, ax, az, bx, bz):
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
    return math.hypot(px - ax - dx * t, pz - az - dz * t)


# --- Médina -------------------------------------------------------------------------------------

def medina(seed, rmax=20):
    """Des îlots inégaux : on coupe la ville en deux par une rue, puis chaque moitié, jusqu'à des îlots de 2 cases
    de fond. Les coupes ne s'alignent pas : des carrefours en T, des rues qui butent sur un îlot. Trois rues
    plus larges mènent aux portes, coudées."""
    rng = random.Random(seed * 7 + 3)
    p = Plan("medina", "round")
    for i in range(-4, 5):
        for j in range(-4, 5):
            if i * i + j * j <= 13:
                p.plaza.add((i, j))
    lines = []   # (cases, classe)

    def split(i0, i1, j0, j1, depth):
        w, h = i1 - i0 + 1, j1 - j0 + 1
        if w <= 2 and h <= 5 or h <= 2 and w <= 5:
            if max(w, h) <= 3 or rng.random() < 0.75:
                return
        if w <= 2 and h <= 2:
            return
        # Couper le long côté, à 2 cases au moins des bords (un îlot de 1 case de fond de temps en temps).
        vertical = w > h or (w == h and rng.random() < 0.5)
        if vertical and w < 4:
            vertical = False
        if not vertical and h < 4:
            vertical = True
            if w < 4:
                return
        if vertical:
            cand = [s for s in range(i0 + 2, i1 - 1)]
            if not cand:
                return
            # Plutôt vers le tiers que le milieu : des îlots inégaux.
            s = rng.choice(cand)
            lines.append(([(s, j) for j in range(j0, j1 + 1)], 1 if depth < 2 else 0))
            split(i0, s - 1, j0, j1, depth + 1)
            split(s + 1, i1, j0, j1, depth + 1)
        else:
            cand = [s for s in range(j0 + 2, j1 - 1)]
            if not cand:
                return
            s = rng.choice(cand)
            lines.append(([(i, s) for i in range(i0, i1 + 1)], 1 if depth < 2 else 0))
            split(i0, i1, j0, s - 1, depth + 1)
            split(i0, i1, s + 1, j1, depth + 1)

    # Quatre quartiers autour de la place, séparés par les rues des portes : une croix un peu décalée.
    ox, oz = rng.choice([-1, 0, 1]), rng.choice([-1, 0, 1])
    R = rmax
    main = [[(ox, j) for j in range(0, R + 1)], [(ox, j) for j in range(0, -R - 1, -1)],
            [(i, oz) for i in range(0, R + 1)], [(i, oz) for i in range(0, -R - 1, -1)]]
    for cells in main:
        lines.append((cells, 2))
    p.exit_lines = [(0, 1, ox), (1, 0, oz), (-1, 0, oz), (0, -1, ox)]
    split(ox + 1, R, oz + 1, R, 0)
    split(-R, ox - 1, oz + 1, R, 0)
    split(ox + 1, R, -R, oz - 1, 0)
    split(-R, ox - 1, -R, oz - 1, 0)
    for cells, cls in lines:
        # Une rue s'arrête à la place et reprend de l'autre côté.
        run = []
        for c in cells:
            if c in p.plaza:
                if run:
                    p.cell_line(run, cls)
                run = []
                # Le bout qui touche la place : relié à elle.
                continue
            run.append(c)
        if run:
            p.cell_line(run, cls)
    # Relier les croisements : deux cases de rue voisines se touchent (les coupes se font à angle droit).
    for (i, j) in list(p.street):
        for di, dj in [(1, 0), (0, 1)]:
            o = (i + di, j + dj)
            if o in p.street:
                a = p.node(i * CELL, j * CELL)
                b = p.node(o[0] * CELL, o[1] * CELL)
                if not any((e[0] == a and e[1] == b) or (e[0] == b and e[1] == a) for e in p.edges_from(a)):
                    p.edge(a, b, min(p.street[(i, j)], p.street[o]))
    p.stubs()
    return p


def _edges_from(self, n):
    if not hasattr(self, "_by_node") or self._by_node_len != len(self.edges):
        self._by_node = {}
        for e in self.edges:
            self._by_node.setdefault(e[0], []).append(e)
            self._by_node.setdefault(e[1], []).append(e)
        self._by_node_len = len(self.edges)
    return self._by_node.get(n, [])


Plan.edges_from = _edges_from


def make(name, seed=1, rmax=20):
    if name == "carre":
        return carre(rmax)
    if name == "carre-rond":
        return carre(rmax, round_plaza=True)
    if name == "rond":
        return rond(rmax)
    if name == "medina":
        return medina(seed, rmax)
    raise ValueError(name)


def ascii_map(plan, radius, occ=()):
    out = []
    for j in range(radius, -radius - 1, -1):
        row = ""
        for i in range(-radius, radius + 1):
            if _tower(i, j):
                ch = "T"
            elif (i, j) in occ:
                ch = "#"
            elif (i, j) in plan.plaza:
                ch = "o"
            elif (i, j) in plan.street:
                ch = "=+-"[2 - plan.street[(i, j)]] if False else {2: "=", 1: "+", 0: "-"}[plan.street[(i, j)]]
            elif i * i + j * j <= radius * radius:
                ch = "."
            else:
                ch = " "
            row += ch + " "
        out.append(row)
    return "\n".join(out)


if __name__ == "__main__":
    import sys
    for name in ["carre", "rond", "medina"]:
        pl = make(name, 3)
        r = int(sys.argv[1]) if len(sys.argv) > 1 else 11
        zone = [(i, j) for i in range(-r, r + 1) for j in range(-r, r + 1) if i * i + j * j <= r * r]
        free = [c for c in zone if pl.buildable(*c)]
        print(name, "rayon", r, ":", len(free), "cases à bâtir sur", len(zone), f"({100 * len(free) // len(zone)} %)")
        print(ascii_map(pl, r))
        print()
