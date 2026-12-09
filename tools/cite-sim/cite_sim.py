"""Simule des cités Calamity dans l'espace : qui bâtit quoi (personas-sim), et OÙ le joueur le pose.

Sort des royaumes au format de app/src/city/snapshot.ts, que Godot dessine (--sample=... --ksim=...).
python cite_sim.py <dossier_sortie>
"""
import copy
import importlib.util
import json
import math
import os
import random
import sys

REPO = "C:/Users/Steven-PC/WebstormProjects/calamities"


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    sys.modules[name] = m
    spec.loader.exec_module(m)
    return m


ps = load("ps", f"{REPO}/tools/personas-sim.py")
rs = ps.rs   # le même module que celui qu'appelle ps.run

TYPE = {"maison": "house", "scierie": "sawmill", "briqueterie": "brickworks", "maison_brique": "brickHouse",
        "villa": "villa", "carriere": "quarry", "palais": "palace"}
DIMS = {"house": (1, 1), "sawmill": (2, 1), "brickworks": (2, 1), "brickHouse": (1, 1), "villa": (2, 2),
        "quarry": (3, 2), "palace": (2, 2)}
UPGRADE_OF = {"brickHouse": "house", "palace": "villa"}
TIER_R = [5, 7, 9, 11]
TOWER_HALF = 2
ZONE_MAX_FILL = 0.6
SAMPLE = json.load(open(f"{REPO}/game/kingdom_sample.json", encoding="utf-8"))
HOME_YAW = 0.62
TOWARD = (math.sin(HOME_YAW), math.cos(HOME_YAW))      # vers le joueur, en (i, j)
RIGHT = (math.cos(HOME_YAW), -math.sin(HOME_YAW))      # vers la droite de l'image
KIND = ["fire", "sand", "quake", "flood"]

FAMILY = {"house": "logis", "brickHouse": "logis", "villa": "riche", "palace": "riche",
          "sawmill": "prod", "brickworks": "prod", "quarry": "prod"}


class City:
    """La cité dans l'espace : les bâtiments avec leurs cases, et la façon dont ce joueur les pose."""

    def __init__(self, strategy, rng):
        self.strategy = strategy
        self.rng = rng
        self.b = []
        self.next_id = 1
        self.tier = 0
        for t, i, j in [("house", -3, -1), ("house", -3, 1), ("sawmill", -2, 3), ("brickworks", 1, -3)]:
            self._add(t, i, j, "built", socle=True)

    def _add(self, t, i, j, state, socle=False):
        w, d = DIMS[t]
        b = {"id": self.next_id, "type": t, "i": i, "j": j, "w": w, "d": d, "state": state, "socle": socle}
        self.next_id += 1
        self.b.append(b)
        return b

    def occupied(self):
        occ = set()
        for b in self.b:
            for di in range(b["w"]):
                for dj in range(b["d"]):
                    occ.add((b["i"] + di, b["j"] + dj))
        return occ

    def radius(self):
        tower = (2 * TOWER_HALF + 1) ** 2
        need = math.sqrt((len(self.occupied()) / ZONE_MAX_FILL + tower) / math.pi)
        return max(TIER_R[self.tier], math.ceil(need))

    def spots(self, t):
        w, d = DIMS[t]
        r = self.radius()
        occ = self.occupied()
        out = []
        for i in range(-r, r + 1):
            for j in range(-r, r + 1):
                cells = [(i + a, j + c) for a in range(w) for c in range(d)]
                if all(ci * ci + cj * cj <= r * r and not (abs(ci) <= TOWER_HALF and abs(cj) <= TOWER_HALF)
                       and (ci, cj) not in occ for ci, cj in cells):
                    out.append((i, j))
        return out

    # --- Les façons de poser -------------------------------------------------------------------------
    def place(self, t):
        sp = self.spots(t)
        if not sp:
            raise RuntimeError("plus de place")
        w, d = DIMS[t]
        cx = lambda s: (s[0] + (w - 1) / 2, s[1] + (d - 1) / 2)
        dist = lambda s: math.hypot(*cx(s))
        rnd = self.rng.random
        st = self.strategy
        if st == "hasard":
            pick = self.rng.choice(sp)
        elif st == "proche":
            pick = min(sp, key=lambda s: dist(s) + rnd() * 0.9)
        elif st == "quartiers":
            # Les logis à gauche et devant, la richesse en avant face au joueur, la production derrière à droite.
            goal = {"logis": (-0.75, 0.2), "riche": (0.15, 1.0), "prod": (0.6, -0.8)}[FAMILY[t]]
            gx = goal[0] * RIGHT[0] + goal[1] * TOWARD[0]
            gz = goal[0] * RIGHT[1] + goal[1] * TOWARD[1]
            n = math.hypot(gx, gz)
            gx, gz = gx / n, gz / n

            def score(s):
                x, z = cx(s)
                r = math.hypot(x, z)
                cosang = (x * gx + z * gz) / max(r, 1e-6)
                same = self._neighbours_same(s, t)
                return r * 0.55 + (1 - cosang) * 7.0 - same * 0.8 + rnd() * 0.6
            pick = min(sp, key=score)
        elif st == "rues":
            # Une case sur trois reste libre en i et en j : des îlots de 2 x 2 séparés par des allées.
            def on_street(s):
                return any((ci % 3 == 0) or (cj % 3 == 0) for ci in range(s[0], s[0] + w) for cj in range(s[1], s[1] + d))
            good = [s for s in sp if not on_street(s)]
            pick = min(good or sp, key=lambda s: dist(s) + rnd() * 0.5)
        else:
            raise ValueError(st)
        return self._add(t, pick[0], pick[1], "site")

    def _neighbours_same(self, s, t):
        fam = FAMILY[t]
        n = 0
        for b in self.b:
            if FAMILY[b["type"]] == fam and abs(b["i"] - s[0]) <= 2 and abs(b["j"] - s[1]) <= 2:
                n += 1
        return n

    def upgrade(self, to):
        frm = UPGRADE_OF[to]
        pool = [b for b in self.b if b["type"] == frm and b["state"] == "built"]
        free = [b for b in pool if not b["socle"]] or pool
        if not free:
            return None
        # Le joueur améliore d'abord ce qui est près de la tour (ce qu'il voit le mieux).
        b = min(free, key=lambda b: math.hypot(b["i"], b["j"]) + self.rng.random() * 2)
        b["type"] = to
        b["state"] = "site"
        return b

    def ruin(self, t):
        pool = [b for b in self.b if b["type"] == t and b["state"] == "built" and not b["socle"]]
        if not pool:
            return None
        b = self.rng.choice(pool)
        b["state"] = "ruin"
        b["struck"] = self.rng.choice(KIND)
        return b

    def rebuild(self, t):
        pool = [b for b in self.b if b["type"] == t and b["state"] == "ruin"]
        if not pool:
            return None
        b = pool[0]
        b["state"] = "site"
        b.pop("struck", None)
        return b


def make_kingdom_class(city):
    class Logged(rs.Kingdom):
        def fill_queue(self):
            while len(self.queue) < rs.QUEUE_MAX:
                pick = self.choose()
                if not pick:
                    return
                name, cost, mins, rebuild = pick
                self.pay(cost)
                if rebuild:
                    self.ruins[name] -= 1
                socle = False
                frm = rs.UPGRADE_OF.get(name)
                if frm and not rebuild:
                    self.built[frm] -= 1
                    if self.built[frm] < self.socle.get(frm, 0):
                        self.socle[frm] -= 1
                        socle = True
                ref = None
                if name != "etage":
                    t = TYPE[name]
                    if rebuild:
                        ref = city.rebuild(t)
                    elif frm:
                        ref = city.upgrade(t)
                    else:
                        ref = city.place(t)
                self.queue.append([name, mins, rebuild, socle, ref, mins])

        def focus(self, minutes):
            self.fill_queue()
            while minutes > 0:
                if not self.queue:
                    self.fill_queue()
                    if not self.queue:
                        self.wasted += minutes
                        return
                q = self.queue[0]
                step = min(minutes, q[1])
                q[1] -= step
                minutes -= step
                if q[1] <= 0:
                    self.queue.pop(0)
                    if q[0] == "etage":
                        self.floors += 1
                    else:
                        self.built[q[0]] = self.built.get(q[0], 0) + 1
                        if q[3]:
                            self.socle[q[0]] = self.socle.get(q[0], 0) + 1
                        if q[4] is not None:
                            q[4]["state"] = "built"
                    self.update_tier()
                    city.tier = self.tier

        def calamity(self, level):
            k = min(rs.DAMAGE_CAP, max(1, self.pop() // rs.DAMAGE_PER)) * level
            for _ in range(k):
                pool = [b for b, n in self.built.items() for _ in range(max(0, n - self.socle.get(b, 0)))]
                if not pool:
                    break
                b = self.rng.choice(pool)
                self.built[b] -= 1
                self.ruins[b] = self.ruins.get(b, 0) + 1
                self.ruined_total += 1
                city.ruin(TYPE[b])
            if level >= 3 and self.floors > 0:
                self.floors -= 1
                self.floors_lost += 1
    return Logged


def snapshot(city, k):
    floor_site = None
    for q in k.queue:
        if q[0] == "etage":
            floor_site = round(1 - q[1] / q[5], 2) if q[5] else 0
            break
    prog = {id(q[4]): round(1 - q[1] / q[5], 2) for q in k.queue if q[4] is not None and q[5]}
    out = []
    for b in city.b:
        o = {kk: b[kk] for kk in ("id", "type", "i", "j", "w", "d", "state")}
        if b["state"] == "site":
            o["progress"] = prog.get(id(b), 0.0)
        if b["state"] == "ruin":
            o["struck"] = b.get("struck", "fire")
        out.append(o)
    return {"seed": SAMPLE["seed"], "radius": city.radius(), "creek": SAMPLE["creek"], "floors": k.floors,
            "floorSite": floor_site, "floorTag": None, "buildings": out}


def run(persona, strategy, seed, snap_days):
    rng = random.Random(seed)
    city = City(strategy, random.Random(seed * 31 + sum(map(ord, strategy))))
    rs_Kingdom = rs.Kingdom
    rs.Kingdom = make_kingdom_class(city)
    snaps = {}
    hours = [0]
    orig_income = rs.Kingdom.income

    def income(self, h):
        orig_income(self, h)
        hours[0] += h
        if hours[0] % 24 == 23 and (hours[0] + 1) // 24 in snap_days:
            # Le soir, juste avant les calamités : pris à 23 h pour voir les ruines du jour.
            pass
        if hours[0] % 24 == 0 and hours[0] // 24 in snap_days:
            snaps[hours[0] // 24] = (snapshot(city, self), self.pop(), rs.TIER_NAMES[self.tier], self.floors)
    rs.Kingdom.income = income
    try:
        ps.run(seed, ps.PERSONAS[persona], days=max(snap_days))
    finally:
        rs.Kingdom = rs_Kingdom
    return snaps


def median_seed(persona, n=21):
    """La graine dont la population au bout d'un an est la médiane : un joueur « typique » de ce profil."""
    res = []
    for s in range(1, n + 1):
        r = ps.run(s, ps.PERSONAS[persona], days=365)
        res.append((r[365]["pop"], s))
    res.sort()
    return res[len(res) // 2][1]


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    ps.SNAP_DAYS = (7, 30, 365)
    days = [1, 7, 30, 90, 365]
    plan = {
        "thomas": (["proche", "hasard", "quartiers", "rues"], days),
        "lea": (["proche"], [30, 365]),
        "sophie": (["proche", "quartiers"], [30, 90, 365]),
    }
    index = []
    for persona, (strats, ds) in plan.items():
        seed = median_seed(persona)
        for st in strats:
            snaps = run(persona, st, seed, set(ds))
            for d in ds:
                if d not in snaps:
                    continue
                s, pop, tier, floors = snaps[d]
                name = f"{persona}-{st}-j{d:03d}"
                with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
                    json.dump(s, f, indent=1)
                counts = {}
                for b in s["buildings"]:
                    key = b["type"] if b["state"] == "built" else b["state"]
                    counts[key] = counts.get(key, 0) + 1
                index.append({"name": name, "persona": persona, "strategy": st, "day": d, "pop": pop,
                              "tier": tier, "floors": floors, "radius": s["radius"], "counts": counts})
                print(name, pop, tier, floors, s["radius"], counts)
    with open(os.path.join(out, "index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, indent=1, ensure_ascii=False)
