"""Les cités simulées de cite_sim.py, posées sur un plan de rues (plans.py) : on ne bâtit pas sur une rue.

python tools/cite-sim/cite_plans.py <dossier_sortie> [plans séparés par des virgules]
Sort <plan>-<persona>-j<jour>.json, que la copie du jeu dessine (--sample=... --ksim=...).
"""
import importlib.util
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    sys.modules[name] = m
    spec.loader.exec_module(m)
    return m


cs = load("cs", os.path.join(HERE, "cite_sim.py"))
plans = load("plans", os.path.join(HERE, "plans.py"))

EMBELLISH = [3, 6, 10, 15, 20, 30, 45, 60, 80, 100]
GARDEN_EVERY = 5     # un jardin posé tous les tant de bâtiments
# Essais : part des cases constructibles qu'on peut remplir (0,6 dans le jeu), goût pour les voisins, préfixe des fichiers.
FILL = float(os.environ.get("CITE_FILL", cs.ZONE_MAX_FILL))
NEAR = float(os.environ.get("CITE_NEAR", 1.2))
TAG = os.environ.get("CITE_TAG", "")
SIDES = [(1, 0), (0, 1), (-1, 0), (0, -1)]   # les deux faces que montre la vue d'accueil d'abord


class PlanCity(cs.City):
    def __init__(self, plan, rng):
        self.plan = plan
        self.strategy = "plan"
        self.rng = rng
        self.b = []
        self.next_id = 1
        self.tier = 0
        self.placed = 0
        self.min_r = 0
        for t in ["house", "house", "sawmill", "brickworks"]:
            b = self.place(t, start=True)
            b["state"] = "built"
            b["socle"] = True

    def _buildable_count(self, r):
        return sum(1 for i in range(-r, r + 1) for j in range(-r, r + 1)
                   if i * i + j * j <= r * r and self.plan.buildable(i, j))

    def radius(self):
        used = len(self.occupied())
        r = cs.TIER_R[self.tier]
        while used > FILL * self._buildable_count(r):
            r += 1
        return max(r, self.min_r)

    def spots(self, t):
        w, d = cs.DIMS.get(t, (1, 1))
        r = self.radius()
        occ = self.occupied()
        out = []
        for i in range(-r, r + 1):
            for j in range(-r, r + 1):
                cells = [(i + a, j + c) for a in range(w) for c in range(d)]
                if all(ci * ci + cj * cj <= r * r and self.plan.buildable(ci, cj) and (ci, cj) not in occ for ci, cj in cells):
                    out.append((i, j))
        return out

    def _around(self, s, w, d):
        cells = set((s[0] + a, s[1] + c) for a in range(w) for c in range(d))
        out = set()
        for (ci, cj) in cells:
            for di, dj in SIDES:
                o = (ci + di, cj + dj)
                if o not in cells:
                    out.add(o)
        return out

    def place(self, t, start=False):
        sp = self.spots(t)
        while not sp:
            # Aucun îlot assez grand dans la zone (la carrière, 3 x 2) : elle s'étend d'une case.
            self.min_r = self.radius() + 1
            sp = self.spots(t)
        w, d = cs.DIMS.get(t, (1, 1))
        occ = self.occupied()
        rnd = self.rng.random
        fam = cs.FAMILY.get(t, "logis")
        goal = {"logis": (-0.5, 0.5), "riche": (0.3, 1.0), "prod": (0.7, -0.7)}[fam]
        gx = goal[0] * cs.RIGHT[0] + goal[1] * cs.TOWARD[0]
        gz = goal[0] * cs.RIGHT[1] + goal[1] * cs.TOWARD[1]
        n = math.hypot(gx, gz)
        gx, gz = gx / n, gz / n
        zone_w = {"logis": 1.2, "riche": 2.4, "prod": 4.0}[fam]
        street = self.plan.street
        plaza = self.plan.plaza

        def score(s):
            x, z = s[0] + (w - 1) / 2, s[1] + (d - 1) / 2
            r = math.hypot(x, z)
            cosang = (x * gx + z * gz) / max(r, 1e-6)
            around = self._around(s, w, d)
            access = any(o in street or o in plaza for o in around)
            near = sum(1 for o in around if o in occ)
            return r * 0.7 + (0.0 if access else 5.0) - min(near, 3) * 0.55 + (1 - cosang) * zone_w + rnd() * 0.7

        pick = min(sp, key=score)
        b = self._add(t, pick[0], pick[1], "site")
        if not start and t != "garden":
            self.placed += 1
            if self.placed % GARDEN_EVERY == 0:
                self._garden()
        return b

    def _garden(self):
        sp = self.spots("garden")
        occ = self.occupied()
        homes = [b for b in self.b if cs.FAMILY.get(b["type"]) in ("logis", "riche")]
        if not sp or not homes:
            return

        def score(s):
            around = self._around(s, 1, 1)
            near = sum(1 for o in around if o in occ)
            r = math.hypot(*s)
            access = any(o in self.plan.street or o in self.plan.plaza for o in around)
            return r * 0.5 - min(near, 2) * NEAR + (0.0 if access else 3.0) + self.rng.random() * 1.5

        pick = min(sp, key=score)
        b = {"id": self.next_id, "type": "garden", "i": pick[0], "j": pick[1], "w": 1, "d": 1, "state": "built", "socle": True}
        self.next_id += 1
        self.b.append(b)

    def door(self, b):
        """Le côté de la porte : vers la rue qui borde le bâtiment, de préférence une face que voit l'accueil."""
        best = None
        for k, (di, dj) in enumerate(SIDES):
            if di:
                cells = [(b["i"] + (b["w"] if di > 0 else -1), b["j"] + c) for c in range(b["d"])]
            else:
                cells = [(b["i"] + a, b["j"] + (b["d"] if dj > 0 else -1)) for a in range(b["w"])]
            cls = max((self.plan.street.get(c, 3 if c in self.plan.plaza else -1) for c in cells), default=-1)
            if cls < 0:
                continue
            rank = (0 if k < 2 else 1, -cls)
            if best is None or rank < best[0]:
                best = (rank, [di, dj])
        return best[1] if best else None


def snapshot(city, k):
    s = cs.snapshot(city, k)
    by_id = {b["id"]: b for b in city.b}
    for o in s["buildings"]:
        d = city.door(by_id[o["id"]])
        if d:
            o["door"] = d
    s["embellish"] = sum(1 for f in EMBELLISH if k.floors >= f)
    s["plan"] = city.plan.data(city.occupied(), s["radius"])
    return s


def run(plan_name, persona, seed, snap_days):
    plan = plans.make(plan_name, seed)
    city_rng = random.Random(seed * 31 + 7)
    orig_city, orig_snap = cs.City, cs.snapshot
    made = []

    def factory(strategy, rng):
        c = PlanCity(plan, city_rng)
        made.append(c)
        return c

    cs.City = factory
    try:
        real_snapshot = cs.snapshot

        def snap(city, k):
            cs.snapshot = real_snapshot
            try:
                return snapshot(city, k)
            finally:
                cs.snapshot = snap
        cs.snapshot = snap
        return cs.run(persona, "plan", seed, snap_days), (made[-1] if made else None)
    finally:
        cs.City, cs.snapshot = orig_city, orig_snap


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    out = sys.argv[1]
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else ["carre", "rond", "medina"]
    os.makedirs(out, exist_ok=True)
    cs.ps.SNAP_DAYS = (7, 30, 365)
    todo = {"thomas": [7, 30, 90, 365], "sophie": [90, 365]}
    for persona, days in todo.items():
        seed = cs.median_seed(persona)
        for name in names:
            snaps, city = run(name, persona, seed, set(days))
            for d in days:
                if d not in snaps:
                    continue
                s, pop, tier, floors = snaps[d]
                fn = f"{TAG}{name}-{persona}-j{d:03d}"
                with open(os.path.join(out, fn + ".json"), "w", encoding="utf-8") as f:
                    json.dump(s, f)
                print(fn, pop, tier, floors, "rayon", s["radius"], len(s["buildings"]), "bâtiments", len(s["plan"]["edges"]), "bouts de rue")
            if "thomas" == persona and 90 in snaps:
                print(plans.ascii_map(city.plan, snaps[max(days)][0]["radius"], city.occupied()))
