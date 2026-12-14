"""La cité en éventail (essai du 14 décembre) : les parcelles suivent les anneaux, les bâtiments se courbent.

python tools/cite-sim/eventail.py <cité.json> <sortie.json>

Reprend une cité simulée par cite_plans.py : les mêmes bâtiments, dans le même ordre, reposés sur des parcelles en
parts d'anneau. Un îlot = deux rangs dos à dos entre deux rues en anneau ; le rang du dedans regarde la rue du
dedans, celui du dehors la rue du dehors. Dans un îlot, les deux rangs ont les mêmes parts : un palais (2 x 2)
prend deux parts sur toute la profondeur.

La copie du jeu (C:/dev/eventail-game) lit par bâtiment :
  pol   [x, z, lacet, rayon, courbure, sens]   où va le modèle, et comment le courber (sens 1 : porte vers dehors)
  yard  [x, z, lacet, largeur, fond]           la cour d'un atelier, à côté
  box   [x0, z0, x1, z1]                       son emprise, pour le décor
et dans le plan : wall (rayon du rempart, m), walls (murs entre deux maisons), fields (champs sur les parts libres).
"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plans  # noqa: E402

CELL = plans.CELL
HOME = plans.HOME_ANGLE
HOME_YAW = plans.HOME_YAW
FRONT = 10.0        # le devant du premier rang, en mètres : la place (9 m) et la rue qui en fait le tour
ROW = 2.5           # le fond d'une parcelle
STRIP = float(os.environ.get("FAN_STRIP", 1.8))   # la bande d'une rue en anneau, entre deux îlots
PITCH = 2 * ROW + STRIP
GAP = {2: 2.2, 0: 1.4}   # la bande d'une avenue, d'une ruelle
WALL = 0.9          # de la dernière rue au milieu du rempart
FILL = float(os.environ.get("CITE_FILL", 0.85))
EXITS = [HOME + k * math.tau / 3 for k in range(3)]

DIMS = {"house": (1, 1), "sawmill": (2, 1), "brickworks": (2, 1), "brickHouse": (1, 1), "villa": (2, 2),
        "quarry": (3, 2), "palace": (2, 2), "garden": (1, 1)}
FAMILY = {"house": "logis", "brickHouse": "logis", "villa": "riche", "palace": "riche",
          "sawmill": "prod", "brickworks": "prod", "quarry": "prod", "garden": "logis"}
TOWARD = (math.sin(HOME_YAW), math.cos(HOME_YAW))
RIGHT = (math.cos(HOME_YAW), -math.sin(HOME_YAW))


def spokes(q):
    return 6 if q <= 1 else (12 if q <= 4 else 24)


def is_avenue(a):
    return any(abs(math.remainder(a - e, math.tau)) < 1e-6 for e in EXITS)


class Band:
    """Un anneau d'îlots : deux rangs de parcelles, coupés par les rayons."""

    def __init__(self, q):
        self.q = q
        self.r_in = FRONT + PITCH * q
        self.rows = [self.r_in + ROW * 0.5, self.r_in + ROW * 1.5]
        self.r_mid = self.r_in + ROW
        self.street = self.r_in + 2 * ROW + STRIP * 0.5     # la rue en anneau, dehors
        n = spokes(q)
        self.blocks = []     # (angle de départ, angle d'une part, nombre de parts)
        for s in range(n):
            a = HOME + math.tau * s / n
            b = HOME + math.tau * (s + 1) / n
            ga = GAP[2 if is_avenue(a) else 0] * 0.5 / self.r_mid
            gb = GAP[2 if is_avenue(b) else 0] * 0.5 / self.r_mid
            span = (b - gb) - (a + ga)
            lots = max(1, int(round(span * self.rows[1] / CELL)))   # une case de large au rang du dehors
            self.blocks.append((a + ga, span / lots, lots))

    def lots(self):
        return sum(2 * n for (_, _, n) in self.blocks)


def wall_of(q):
    return FRONT + PITCH * q + 2 * ROW + STRIP + WALL


class Fan:
    def __init__(self, seed):
        self.bands = [Band(0)]
        self.occ = {}       # (q, îlot, rang, part) -> bâtiment
        self.rng = random.Random(seed * 31 + 7)
        self.out = []

    def total(self):
        return sum(b.lots() for b in self.bands)

    def spots(self, w, d):
        out = []
        for band in self.bands:
            for s, (a0, da, n) in enumerate(band.blocks):
                for k in range(n - w + 1):
                    for row in ((0, 1) if d == 1 else (None,)):
                        rows = (row,) if d == 1 else (0, 1)
                        lots = [(band.q, s, r, k + t) for r in rows for t in range(w)]
                        if all(lot not in self.occ for lot in lots):
                            out.append((band, s, row, k, lots))
        return out

    def _near(self, lots):
        mine = set(lots)
        n = 0
        for (q, s, r, k) in lots:
            for o in ((q, s, r, k - 1), (q, s, r, k + 1), (q, s, 1 - r, k)):
                if o not in mine and o in self.occ:
                    n += 1
        return n

    def place(self, b):
        t = b["type"]
        w, d = DIMS[t]
        while len(self.occ) + w * d > FILL * self.total():
            self.bands.append(Band(len(self.bands)))
        sp = self.spots(w, d)
        while not sp:
            self.bands.append(Band(len(self.bands)))
            sp = self.spots(w, d)
        fam = FAMILY[t]
        goal = {"logis": (-0.5, 0.5), "riche": (0.3, 1.0), "prod": (0.7, -0.7)}[fam]
        gx = goal[0] * RIGHT[0] + goal[1] * TOWARD[0]
        gz = goal[0] * RIGHT[1] + goal[1] * TOWARD[1]
        n = math.hypot(gx, gz)
        gx, gz = gx / n, gz / n
        zone_w = {"logis": 1.2, "riche": 2.4, "prod": 4.0}[fam]
        rnd = self.rng.random

        def score(spot):
            band, s, row, k, lots = spot
            a0, da, _ = band.blocks[s]
            a = a0 + (k + w * 0.5) * da
            r = (band.r_mid if row is None else band.rows[row]) / CELL
            cosang = math.cos(a) * gx + math.sin(a) * gz
            near = self._near(lots)
            if t == "garden":
                return r * 0.5 - min(near, 2) * 1.2 + rnd() * 1.5
            return r * 0.7 - min(near, 3) * 0.55 + (1 - cosang) * zone_w + rnd() * 0.7

        band, s, row, k, lots = min(sp, key=score)
        for lot in lots:
            self.occ[lot] = b
        a0, da, _ = band.blocks[s]
        # Le cœur, où va le modèle : le carré de l'emprise ; le reste est la cour, d'un côté ou de l'autre selon l'id.
        core = min(w, d) if d == 2 else 1
        if w == d or (w == 1 and d == 1):
            core = w
        first = b["id"] % 2 == 0 or core == w
        c0 = k if first else k + w - core
        ac = a0 + (c0 + core * 0.5) * da
        if d == 1:
            rc = band.rows[row]
            sgn = -1 if row == 0 else 1
            r0, r1 = rc - ROW * 0.5, rc + ROW * 0.5
        else:
            rc = band.r_mid
            r0, r1 = band.r_in, band.r_in + 2 * ROW
            # Sur toute la profondeur : la porte vers la rue que voit la vue d'accueil.
            sgn = 1 if math.cos(ac - HOME) >= 0 else -1

        def yaw(a):
            return math.pi / 2 - a + (0.0 if sgn > 0 else math.pi)

        o = dict(b)
        o.pop("door", None)
        x, z = rc * math.cos(ac), rc * math.sin(ac)
        o["i"], o["j"] = int(round(x / CELL)), int(round(z / CELL))
        o["w"], o["d"] = w, d
        o["pol"] = [round(x, 3), round(z, 3), round(yaw(ac), 4), round(rc, 3), round(da / CELL, 6), sgn]
        if core < w:
            y0 = k + core if first else k
            ay = a0 + (y0 + (w - core) * 0.5) * da
            o["yard"] = [round(rc * math.cos(ay), 3), round(rc * math.sin(ay), 3), round(yaw(ay), 4),
                         round((w - core) * da * rc, 3), d * ROW]
        A0, A1 = a0 + k * da, a0 + (k + w) * da
        pts = [(r * math.cos(A0 + (A1 - A0) * u / 6), r * math.sin(A0 + (A1 - A0) * u / 6)) for r in (r0, r1) for u in range(7)]
        o["box"] = [round(min(p[0] for p in pts), 3), round(min(p[1] for p in pts), 3),
                    round(max(p[0] for p in pts), 3), round(max(p[1] for p in pts), 3)]
        o["lot"] = [band.q, s, -1 if row is None else row, k]
        self.out.append(o)
        return o

    # --- ce qui se dessine autour ---
    def walls(self):
        """Entre deux maisons voisines du même rang : un mur au ras des façades, un muret entre les cours."""
        out = []
        homes = ("house", "brickHouse")
        for band in self.bands:
            for s, (a0, da, n) in enumerate(band.blocks):
                for row in (0, 1):
                    for k in range(n - 1):
                        a = self.occ.get((band.q, s, row, k))
                        b = self.occ.get((band.q, s, row, k + 1))
                        if not a or not b or a is b:
                            continue
                        if any(v["type"] not in homes or v["state"] != "built" or "hp" in v for v in (a, b)):
                            continue
                        ang = a0 + (k + 1) * da
                        sgn = -1 if row == 0 else 1
                        r = band.rows[row]
                        out.append([round(r * math.cos(ang), 3), round(r * math.sin(ang), 3),
                                    round(sgn * math.cos(ang), 4), round(sgn * math.sin(ang), 4)])
        return out

    def fields(self):
        """Des champs sur les parts libres du dernier anneau, à un pas des maisons."""
        out = []
        band = self.bands[-1]
        if band.q < 1:
            return out
        for s, (a0, da, n) in enumerate(band.blocks):
            for row in (0, 1):
                for k in range(n):
                    lot = (band.q, s, row, k)
                    around = [lot, (band.q, s, row, k - 1), (band.q, s, row, k + 1), (band.q, s, 1 - row, k),
                              (band.q, s, 1 - row, k - 1), (band.q, s, 1 - row, k + 1)]
                    if any(o in self.occ for o in around):
                        continue
                    a = a0 + (k + 0.5) * da
                    r = band.rows[row]
                    plot = abs(hash((band.q, s, k // 2))) % 1000
                    out.append([round(r * math.cos(a), 3), round(r * math.sin(a), 3), round(math.pi / 2 - a, 4), plot,
                                round(da * r, 3)])
        return out

    def plan(self):
        """Les rues : un anneau entre deux bandes d'îlots, des rayons. Tracées quand un bâtiment les borde."""
        last = self.bands[-1].q
        wall = wall_of(last)
        p = plans.Plan("eventail", "round")
        p.exits = list(EXITS)

        def at(r, a):
            return (r * math.cos(a), r * math.sin(a))

        def line(pts, cls):
            prev = None
            for (x, z) in pts:
                n = p.node(x, z)
                if prev is not None:
                    p.edge(prev, n, cls)
                prev = n

        r_prev = 9.3
        for q in range(last + 2):
            band = Band(q)
            n = 24 * max(1, math.ceil(math.tau * band.street / 2.4 / 24))
            if q <= last:
                line([at(band.street, HOME + math.tau * (m % n) / n) for m in range(n + 1)], 1)
            count = spokes(q)
            for s in range(count):
                a = HOME + math.tau * s / count
                avenue = is_avenue(a)
                if q > last and not avenue:
                    continue
                steps = max(2, int(round((band.street - r_prev) / 2.2)))
                line([at(r_prev + (band.street - r_prev) * u / steps, a) for u in range(steps + 1)], 2 if avenue else 0)
            r_prev = band.street
        occ = set()
        for (q, s, row, k) in self.occ:
            band = self.bands[q]
            a0, da, _ = band.blocks[s]
            a = a0 + (k + 0.5) * da
            occ.add((band.rows[row] * math.cos(a) / CELL, band.rows[row] * math.sin(a) / CELL))
        width = {2: plans.W_AVENUE, 1: plans.W_STREET, 0: plans.W_LANE}
        edges = []
        for k in p.active_edges(occ, wall + 1.8):
            a, b, cls = p.edges[k]
            ax, az = p.nodes[a]
            bx, bz = p.nodes[b]
            if cls < 2 and (math.hypot(ax, az) > wall - 0.3 or math.hypot(bx, bz) > wall - 0.3):
                continue
            if math.hypot(ax, az) > wall + 2.4 and math.hypot(bx, bz) > wall + 2.4:
                continue
            edges.append([round(ax, 3), round(az, 3), round(bx, 3), round(bz, 3), width[cls], cls])
        return {"name": "eventail", "plaza": "round", "cells": [], "plazaCells": [], "edges": edges, "exits": p.exits,
                "wall": round(wall, 3), "walls": self.walls(), "fields": self.fields()}


def convert(src):
    fan = Fan(int(src.get("seed", 1)) % 100000)
    for b in sorted(src["buildings"], key=lambda v: v["id"]):
        fan.place(b)
    plan = fan.plan()
    out = dict(src)
    out["buildings"] = fan.out
    out["plan"] = plan
    out["radius"] = int(round(plan["wall"] / CELL - 0.78))
    return out, fan


def counts(bands=6):
    """Combien de parcelles par anneau : pour comparer avec le plan d'aujourd'hui."""
    total = 0
    rows = []
    for q in range(bands):
        b = Band(q)
        total += b.lots()
        widths = [da * r for (_, da, _) in b.blocks for r in b.rows]
        rows.append((q, b.lots(), total, round(wall_of(q), 1), round(min(widths), 2), round(max(widths), 2), spokes(q)))
    return rows


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if len(sys.argv) < 3:
        for q, n, tot, wall, lo, hi, sp in counts():
            print(f"anneau {q} : {n} parcelles ({tot} en tout), rempart à {wall} m ({wall / CELL:.1f} cases), "
                  f"largeur d'une parcelle de {lo} à {hi} m, {sp} rayons")
        sys.exit(0)
    data = json.load(open(sys.argv[1], encoding="utf-8"))
    out, fan = convert(data)
    json.dump(out, open(sys.argv[2], "w", encoding="utf-8"))
    print(os.path.basename(sys.argv[2]), len(out["buildings"]), "bâtiments,", len(fan.bands), "anneaux,",
          len(fan.occ), "parcelles prises sur", fan.total(), ", rempart à", out["plan"]["wall"], "m,",
          len(out["plan"]["edges"]), "bouts de rue,", len(out["plan"]["walls"]), "murs,", len(out["plan"]["fields"]), "champs")
