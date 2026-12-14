"""Le plan carré dans une enceinte carrée (essai du 14 décembre) : la zone est un carré, son rempart aussi.

python tools/cite-sim/cite_carre.py <dossier_sortie>
Les mêmes cités que cite_plans.py (mêmes personas, mêmes graines), sur le plan « carre-rond » : les rues droites,
la place ronde du jeu. La zone s'arrête juste après une rue d'enceinte (6, 9, 12... cases) : elle longe le rempart.
"""
import importlib.util
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("cp", os.path.join(HERE, "cite_plans.py"))
cp = importlib.util.module_from_spec(spec)
sys.modules["cp"] = cp
spec.loader.exec_module(cp)
cs, plans = cp.cs, cp.plans
CELL = plans.CELL
FILL = float(os.environ.get("CITE_FILL", 0.85))


def step(r):
    return 6 if r <= 6 else 6 + 3 * math.ceil((r - 6) / 3)


class SquareCity(cp.PlanCity):
    def _buildable_count(self, r):
        return sum(1 for i in range(-r, r + 1) for j in range(-r, r + 1) if self.plan.buildable(i, j))

    def radius(self):
        used = len(self.occupied())
        r = 6
        while used > FILL * self._buildable_count(r):
            r += 3
        return max(r, step(self.min_r))

    def spots(self, t):
        w, d = cs.DIMS.get(t, (1, 1))
        r = self.radius()
        occ = self.occupied()
        out = []
        for i in range(-r, r + 1):
            for j in range(-r, r + 1):
                cells = [(i + a, j + c) for a in range(w) for c in range(d)]
                if all(max(abs(ci), abs(cj)) <= r and self.plan.buildable(ci, cj) and (ci, cj) not in occ for ci, cj in cells):
                    out.append((i, j))
        return out


def square_data(plan, occ, radius):
    far = lambda x, z: max(abs(x), abs(z))
    half = (radius + 0.78) * CELL
    gate = (radius + 1.5) * CELL
    width = {2: plans.W_AVENUE, 1: plans.W_STREET, 0: plans.W_LANE}
    edges = []
    for k in plan.active_edges(occ, gate):
        a, b, cls = plan.edges[k]
        ax, az = plan.nodes[a]
        bx, bz = plan.nodes[b]
        if far(ax, az) > gate + 0.6 and far(bx, bz) > gate + 0.6:
            continue
        if cls < 2 and (far(ax, az) > half - 0.3 or far(bx, bz) > half - 0.3):
            continue
        edges.append([round(ax, 3), round(az, 3), round(bx, 3), round(bz, 3), width[cls], cls])
    lim = radius + 2
    cells = sorted([list(c) for c in plan.street if abs(c[0]) <= lim and abs(c[1]) <= lim])
    return {"name": "carre", "plaza": "round", "cells": cells, "edges": edges, "exits": list(plan.exits),
            "plazaCells": sorted([list(c) for c in plan.plaza]), "square": True}


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    cp.PlanCity = SquareCity
    cs.ps.SNAP_DAYS = (7, 30, 365)
    for persona, days in {"thomas": [7, 30, 90, 365], "sophie": [90, 365]}.items():
        seed = cs.median_seed(persona)
        snaps, city = cp.run("carre-rond", persona, seed, set(days))
        for d in days:
            if d not in snaps:
                continue
            s, pop, tier, floors = snaps[d]
            occ = set((b["i"] + a, b["j"] + c) for b in s["buildings"] for a in range(b["w"]) for c in range(b["d"]))
            s["plan"] = square_data(city.plan, occ, s["radius"])
            fn = f"enceinte-{persona}-j{d:03d}"
            json.dump(s, open(os.path.join(out, fn + ".json"), "w", encoding="utf-8"))
            print(fn, pop, tier, floors, "côté", s["radius"], len(s["buildings"]), "bâtiments", len(occ), "cases sur",
                  city._buildable_count(s["radius"]), len(s["plan"]["edges"]), "bouts de rue")
