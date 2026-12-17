"""Une cité organique pour les prototypes (tools/blender/uniques.py) : des quartiers irréguliers, chacun avec son
orientation, des ruelles entre eux, et dedans des maisons de toutes tailles serrées les unes contre les autres.
Écrit des cités lisibles par la COPIE du jeu (patch_logis.py).

  python tools/logis/ville.py <dossier des fiches> <dossier des cités>   (après cites.test.ts, qui y écrit base-1, 2, 3)
"""
import glob
import json
import math
import os
import random
import sys

from scipy.spatial import Voronoi

FICHES, OUT = sys.argv[1:3]
F = {f["nom"][6:]: f for f in (json.load(open(p)) for p in glob.glob(FICHES + "/*.json"))}
for _n in "abc":
    F["cabanon-" + _n] = dict(nom="logis-cabanon-" + _n, w=2.0, d=2.1, n=1, seed=0, palms=[])
HOME = math.pi / 2 - 0.62          # l'angle d'où l'on regarde (x = cos, z = sin)
PLACE = 9.5


def coins(x, z, yaw, w, d, m=0.0):
    c, s = math.cos(yaw), math.sin(yaw)
    return [(x + c * a + s * b, z - s * a + c * b) for a, b in ((-w / 2 - m, -d / 2 - m), (w / 2 + m, -d / 2 - m), (w / 2 + m, d / 2 + m), (-w / 2 - m, d / 2 + m))]


def croise(p, q):
    for r in (p, q):
        for k in range(4):
            ax, az = r[(k + 1) % 4][0] - r[k][0], r[(k + 1) % 4][1] - r[k][1]
            u = [-az * x + ax * z for x, z in p]
            v = [-az * x + ax * z for x, z in q]
            if max(u) <= min(v) or max(v) <= min(u):
                return False
    return True


class Ville:
    def __init__(self, graine, anneaux, quartiers, etages):
        self.r = random.Random(graine)
        self.d = json.load(open(f"{OUT}/base-{anneaux}.json"))
        self.mur, self.id = self.d["plan"]["wall"], 10
        mur = self.mur
        self.d.update(floors=etages, buildings=[], embellish=0)
        self.sorties = self.d["plan"]["exits"]
        self.pris, self.bats = [], []
        r = self.r
        # Les quartiers : des points jetés dans l'anneau, loin les uns des autres.
        P = []
        while len(P) < quartiers:
            best = max(((math.sqrt(r.uniform(PLACE ** 2, mur ** 2)), r.uniform(0, math.tau)) for _ in range(14)),
                       key=lambda q: min([math.hypot(q[0] * math.cos(q[1]) - a, q[0] * math.sin(q[1]) - b) for a, b in P] or [0]))
            P.append((best[0] * math.cos(best[1]), best[0] * math.sin(best[1])))
        self.P = P
        self.tour = [math.atan2(b, a) + r.uniform(-0.42, 0.42) for a, b in P]
        self.rues = self._rues()
        pl = self.d["plan"]
        pl.update(edges=self.rues, walls=[], fields=[], cells=[])

    def avenue(self, a, t):
        """Une avenue ondule un peu entre la place et la porte."""
        u = (t - PLACE) / (self.mur - PLACE)
        b = a + 0.1 * math.sin(u * math.pi * 1.0) * math.sin(a * 7.0 + 1.0)
        return t * math.cos(b), t * math.sin(b)

    def _rues(self):
        out = []
        for a in self.sorties:
            n = 9
            q = [self.avenue(a, PLACE - 0.2 + (self.mur - PLACE) * k / n) for k in range(n + 1)]
            out += [[*q[k], *q[k + 1], 0.78, 2] for k in range(n)]
        loin = [(80 * math.cos(k), 80 * math.sin(k)) for k in range(7)]
        v = Voronoi(self.P + loin)
        for i, j in v.ridge_vertices:
            if i < 0 or j < 0:
                continue
            a, b = v.vertices[i], v.vertices[j]
            n = max(int(math.hypot(*(b - a)) / 1.6), 1)
            q = [a + (b - a) * k / n for k in range(n + 1)]
            q = [(x + 0.25 * math.sin(z * 0.9), z + 0.25 * math.sin(x * 0.8)) for x, z in q]
            for k in range(n):
                if all(PLACE - 0.4 < math.hypot(*e) < self.mur - 1.0 for e in (q[k], q[k + 1])):
                    out.append([*q[k], *q[k + 1], 0.34, 1])
        return [[round(float(x), 3) for x in e] for e in out]

    def libre(self, x, z, yaw, w, d, marge, rue=0.42):
        c = coins(x, z, yaw, w, d, marge)
        bord = c + [((c[k][0] + c[(k + 1) % 4][0]) / 2, (c[k][1] + c[(k + 1) % 4][1]) / 2) for k in range(4)]
        for a, b in bord:
            R = math.hypot(a, b)
            if R < PLACE + 0.1 or R > self.mur - 0.9:
                return False
            for x0, z0, x1, z1, e, t in self.rues:
                dx, dz = x1 - x0, z1 - z0
                u = max(0, min(1, ((a - x0) * dx + (b - z0) * dz) / (dx * dx + dz * dz + 1e-9)))
                if math.hypot(a - x0 - dx * u, b - z0 - dz * u) < (1.15 if t == 2 else rue):
                    return False
        return not any(math.hypot(x - q[1], z - q[2]) < 9 and croise(c, q[0]) for q in self.pris)

    def yaw(self, x, z, w, d):
        k = min(range(len(self.P)), key=lambda k: math.hypot(x - self.P[k][0], z - self.P[k][1]))
        a = self.tour[k]
        # La façade (z du modèle) regarde un des quatre côtés du quartier, plutôt vers celui qui regarde la ville.
        cotes = [a + q * math.pi / 2 for q in range(4)]
        poids = [math.exp(1.7 * math.cos(c - HOME)) for c in cotes]
        c = self.r.choices(cotes, poids)[0]
        return math.pi / 2 - c + self.r.uniform(-0.05, 0.05), k

    def pose(self, nom, essais=500, pres=None, marge=0.1, type_="house", w=None, d=None, rayon=None):
        f = F.get(nom) or dict(w=w, d=d, palms=[])
        best = None
        for _ in range(essais):
            if pres:
                a, R = self.r.uniform(0, math.tau), self.r.uniform(0, rayon or 7)
                x, z = pres[0] + R * math.cos(a), pres[1] + R * math.sin(a)
            else:
                a, R = self.r.uniform(0, math.tau), math.sqrt(self.r.uniform(PLACE ** 2, self.mur ** 2))
                x, z = R * math.cos(a), R * math.sin(a)
            yaw, k = self.yaw(x, z, f["w"], f["d"])
            if not self.libre(x, z, yaw, f["w"], f["d"], marge):
                continue
            # Serrées : près des voisines, et pas trop loin de la place.
            v = sorted(math.hypot(x - q[1], z - q[2]) - (q[3] + max(f["w"], f["d"])) / 2 for q in self.pris)[:3]
            s = sum(v) / max(len(v), 1) + 0.12 * (math.hypot(x, z) - PLACE) + (0.5 * math.hypot(x - pres[0], z - pres[1]) if pres else 0)
            if best is None or s < best[0]:
                best = (s, x, z, yaw)
        if not best:
            return None
        _, x, z, yaw = best
        self.pris.append((coins(x, z, yaw, f["w"], f["d"]), x, z, max(f["w"], f["d"])))
        self.id += 1
        m = self.r.randrange(2) if "nom" in f else 0
        b = dict(id=self.id, type=type_, i=200 + self.id * 5, j=200, w=1 if "nom" in f else 2, d=1, state="built", pol=[round(x, 3), round(z, 3), round(yaw, 4), math.hypot(x, z), 0, 1],
                 box=[x - 3, z - 3, x + 3, z + 3])
        if "nom" in f:
            b.update(skin=f["nom"], m=m, palms=[[-p[0] if m else p[0], *p[1:]] for p in f["palms"]])
        self.d["buildings"].append(b)
        return x, z

    def palmiers(self, n):
        """Des palmiers seuls dans les trous : accrochés au premier bâtiment, en coordonnées de celui-ci."""
        b = self.d["buildings"][0]
        x0, z0, yaw = b["pol"][:3]
        k = 0.94 + ((b["id"] * 31) % 10) * 0.012
        for _ in range(4000):
            if n <= 0:
                return
            a, R = self.r.uniform(0, math.tau), math.sqrt(self.r.uniform(PLACE ** 2, self.mur ** 2))
            x, z = R * math.cos(a), R * math.sin(a)
            if self.libre(x, z, 0, 0.7, 0.7, 0.0, 0.5):
                self.pris.append((coins(x, z, 0, 0.9, 0.9), x, z, 0.9))
                dx, dz = (x - x0) / k, (z - z0) / k
                b.setdefault("palms", []).append([dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw), self.r.uniform(0.5, 0.85)])
                n -= 1

    def ecrit(self, nom):
        json.dump(self.d, open(f"{OUT}/{nom}.json", "w"))
        s = [b.get("skin", b["type"]) for b in self.d["buildings"]]
        print(nom, len(s), "bâtiments,", len(set(s)), "modèles différents")


def tailles(a, b):
    return sorted(k for k, f in F.items() if k.startswith("u-") and k.count("-") == 2 and a <= f["n"] <= b)


def ateliers(v, n):
    for k in range(n):
        v.pose("", type_="sawmill" if k % 3 == 2 else "brickworks", w=4.8, d=2.4)


def journal(nom, graine, anneaux, quartiers, etages, plan, palmes=10, pres=None, rayon=None):
    """plan : (la plus petite, la plus grande suite de gestes, combien), de la plus grande à la plus petite."""
    v = Ville(graine, anneaux, quartiers, etages)
    for a, b, n in plan[:1]:
        for k in v.r.sample(tailles(a, b), min(n, len(tailles(a, b)))):
            v.pose(k, pres=pres, rayon=rayon)
    ateliers(v, 2 if pres else 4 if anneaux < 3 else 6)
    for c in ("mare", "marche", "puits", "verger") if not pres else ("puits",):
        v.pose(c, pres=pres, rayon=rayon)
    for a, b, n in plan[1:]:
        t = tailles(a, b)
        v.r.shuffle(t)
        for k in range(n):
            v.pose(t[k % len(t)], pres=pres, rayon=rayon)
    for _ in range(anneaux - 1):
        v.pose("verger")
        v.pose("puits")
    v.palmiers(palmes)
    v.ecrit(nom)
    return v


NIVEAUX = (2, 4, 7, 10, 14)        # les gestes de chaque niveau, sur une même parcelle (uniques.py, suffixe p)
PORTEE = 10.0                      # quatre cases


def quartier(graine=5, R=20.5):
    """Le quartier à essayer : des maisons posées une fois pour toutes, quatre belles choses à bâtir. Une maison gagne un
    niveau par belle chose différente à moins de quatre cases. Écrit les seize cas (q-jmfs, 0 ou 1) et le cas du verrou."""
    v = Ville(graine, 3, 22, 24)
    pl = v.d["plan"]
    v.sorties = pl["exits"] = [a + 1.05 for a in v.sorties]       # les avenues passent ailleurs
    v.rues = [e for e in v._rues() if math.hypot(e[0] - R * math.cos(HOME), e[1] - R * math.sin(HOME)) > 13]
    pl["edges"] = v.rues
    c = (R * math.cos(HOME), R * math.sin(HOME))
    droite, vers = (math.sin(HOME), -math.cos(HOME)), (math.cos(HOME), math.sin(HOME))

    def ici(u, w):
        return c[0] + droite[0] * u + vers[0] * w, c[1] + droite[1] * u + vers[1] * w

    fixes = {"jardin": (-5.2, 1.0, 0.1), "marche": (5.6, 2.4, -0.16), "fontaine": (0.2, 0.2, 0.0), "statue": (1.2, -5.6, 0.0)}
    for n, (u, w, t) in fixes.items():
        x, z = ici(u, w)
        yaw = math.pi / 2 - HOME + t
        fixes[n] = (x, z, yaw)
        v.pris.append((coins(x, z, yaw, F[n]["w"], F[n]["d"], 0.2), x, z, F[n]["w"]))
    # Les parcelles : l'emprise de la maison à tous ses niveaux.
    parcelles = []
    for g in range(30, 45):
        fs = [F[f"u-{g}-{n}-p"] for n in NIVEAUX]
        x0, x1 = min(f["centre"][0] - f["w"] / 2 for f in fs), max(f["centre"][0] + f["w"] / 2 for f in fs)
        y0, y1 = min(f["centre"][1] - f["d"] / 2 for f in fs), max(f["centre"][1] + f["d"] / 2 for f in fs)
        parcelles.append((g, x1 - x0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2))
    parcelles.sort(key=lambda p: -p[1] * p[2])
    maisons = []
    for g, w, d, ux, uy in parcelles:
        best = None
        for _ in range(1500):
            a, q = v.r.uniform(0, math.tau), 14.5 * math.sqrt(v.r.random())
            x, z = ici(q * math.cos(a), 0.72 * q * math.sin(a))
            yaw = math.pi / 2 - HOME + v.r.choice((0, 0, 0, math.pi / 2, -math.pi / 2)) + 0.16 * math.sin(x * 0.4 + z * 0.3) + v.r.uniform(-0.06, 0.06)
            if v.libre(x, z, yaw, w, d, 0.16):
                k = math.hypot(x - c[0], z - c[1])
                if best is None or k < best[0]:
                    best = (k, x, z, yaw)
        if best:
            _, x, z, yaw = best
            v.pris.append((coins(x, z, yaw, w, d), x, z, max(w, d)))
            maisons.append((g, x, z, yaw, ux, uy))
    print("quartier :", len(maisons), "maisons")

    def bat(k, nom, x, z, yaw, palmes=()):
        return dict(id=5 + 10 * k, type="house", i=200 + k * 5, j=200, w=1, d=1, state="built", pol=[round(x, 3), round(z, 3), round(yaw, 4), math.hypot(x, z), 0, 1],
                    box=[x - 3, z - 3, x + 3, z + 3], skin="logis-" + nom, m=0, palms=list(palmes))

    def scene(nom, ici_, niveau, anneaux=()):
        L = [bat(90 + k, n, *fixes[n], F[n]["palms"]) for k, n in enumerate(ici_)]
        L += [bat(80 + k, "anneau", fixes[n][0], fixes[n][1], 0) for k, n in enumerate(anneaux)]
        compte = [0] * 5
        for k, (g, x, z, yaw, ux, uy) in enumerate(maisons):
            lv = niveau(x, z, k)
            compte[lv] += 1
            f = F[f"u-{g}-{NIVEAUX[lv]}-p"]
            a, b = f["centre"][0] - ux, -(f["centre"][1] - uy)
            L.append(bat(k + 1, f["nom"][6:], x + a * math.cos(yaw) + b * math.sin(yaw), z - a * math.sin(yaw) + b * math.cos(yaw), yaw, f["palms"]))
        v.d["buildings"] = L
        json.dump(v.d, open(f"{OUT}/{nom}.json", "w"))
        return compte

    def pres(x, z, ici_):
        return [n for n in ici_ if math.hypot(x - fixes[n][0], z - fixes[n][1]) < PORTEE]

    comptes = {}
    for k in range(16):
        ici_ = [n for q, n in enumerate(("jardin", "marche", "fontaine", "statue")) if k >> q & 1]
        comptes["".join(str(k >> q & 1) for q in range(4))] = scene("q-" + "".join(str(k >> q & 1) for q in range(4)), ici_, lambda x, z, _: len(pres(x, z, ici_)))
    deux = ("jardin", "marche")
    # Le verrou : une villa seulement là où les deux portées se croisent ; ailleurs, des petites.
    comptes["verrou"] = scene("q-verrou", deux, lambda x, z, k: 3 if len(pres(x, z, deux)) == 2 else k % 2, deux)
    json.dump(comptes, open(f"{OUT}/quartier.json", "w"))
    print(comptes)


if __name__ == "__main__":
    if "quartier" in sys.argv:
        quartier()
        sys.exit()
    devant = (12.5 * math.cos(HOME), 12.5 * math.sin(HOME))
    journal("org-jeune", 4, 2, 15, 6, [(8, 9, 1), (5, 6, 2), (2, 4, 4)], 5, devant, 8)
    journal("org-ville", 7, 2, 17, 24, [(15, 18, 5), (9, 12, 8), (5, 8, 14), (2, 4, 20)], 14)
    journal("org-grande", 12, 3, 27, 60, [(15, 18, 5), (9, 12, 10), (10, 18, 6), (5, 8, 26), (2, 4, 36)], 24)
    # Des quartiers : une grande au milieu, ses petites autour.
    v = Ville(21, 2, 13, 24)
    grandes = tailles(15, 18)
    moyennes, petites = tailles(5, 10), tailles(2, 4)
    v.r.shuffle(moyennes), v.r.shuffle(petites)
    centres = sorted(range(len(v.P)), key=lambda k: -math.cos(math.atan2(v.P[k][1], v.P[k][0]) - HOME))
    m = p = 0
    for q, k in enumerate(centres):
        c = v.P[k]
        g = v.pose(grandes[q % len(grandes)], pres=c, rayon=3) if q % 2 == 0 and q < 10 else None
        g = g or v.pose(moyennes[(m := m + 1) % len(moyennes)], pres=c, rayon=3) or c
        for _ in range(2):
            v.pose(moyennes[(m := m + 1) % len(moyennes)], pres=g, rayon=7)
        for _ in range(4):
            v.pose(petites[(p := p + 1) % len(petites)], pres=g, rayon=7)
    v.palmiers(12)
    v.ecrit("org-quartiers")
