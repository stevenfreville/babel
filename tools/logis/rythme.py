"""Une année de jeu avec « les maisons évoluent seules » (Steven, 16 décembre, solution 2) : une maison gagne un niveau
par belle chose différente (jardin, marché, fontaine, statue) à moins de quatre cases. Rien n'est branché dans l'appli.

  python tools/logis/rythme.py            le tableau complet
  python tools/logis/rythme.py CLE=valeur change un réglage de R (ex. "POP=[5,8,12,20,30]")

Chaque chantier se fait d'une traite (arrêt = zéro) : un joueur ne lance que ce qui tient dans le temps qu'il accepte de
bloquer. `AUJOURD` joue les règles actuelles (maison de brique, villa, palais) avec le même modèle, pour comparer.
Les habitudes des joueurs sont des hypothèses, pas des mesures.
"""
import ast
import math
import random
import statistics as st
import sys

R = dict(
    POP=[5, 10, 20, 35, 60],  # habitants d'une maison, par niveau (5, 8, 12, 20, 30 : Empire au jour 80, Léa au jour 322)
    PORTEE=10.0,
    # coût, minutes, palier, solidité
    CHOSES=dict(jardin=(dict(bois=40), 45, 0, 99), marche=(dict(bois=80, brique=40), 90, 1, 3),
                fontaine=(dict(brique=100), 120, 2, 3), statue=(dict(marbre=60), 180, 3, 4)),
    SURFACE=4.6,            # écart entre deux parcelles, en mètres (30 m² environ, comme org-ville de ville.py)
    ETAGE_MAX=1000000,      # pas de plafond de durée : 30 + 5 n (Steven, 16 décembre ; 90 pour tester un plafond)
    BESOINS={3: ("jardin", 1), 7: ("maison", 8), 12: ("jardin", 2), 16: ("jardin", 3), 22: ("niveau2", 10), 30: ("jardin", 5),
             45: ("jardin", 7), 60: ("niveau2", 25), 80: ("jardin", 10), 100: ("jardin", 14)},
    BLOCS=(45, 90, 180), STYLES=("attentif",), COMPARE=0,
    REMPART=[12, 24, 38, 55, 75, 100, 130, 165, 205, 250, 300],  # dans l'appli : 18, 52, 88, 132, 172...
    ANNEAU0=2,              # le rempart de départ : 2 = 24,5 m, une trentaine de parcelles (1 n'en a que 12)
)
BESOINS_AUJ = {3: ("jardin", 1), 7: ("maison", 8), 12: ("jardin", 2), 16: ("jardin", 3), 22: ("brique", 6), 30: ("jardin", 5),
               45: ("jardin", 7), 60: ("palais", 4), 80: ("jardin", 10), 100: ("jardin", 14)}
BASE = dict(maison=(dict(bois=40), 25, 0, 2), scierie=(dict(bois=40), 25, 0, 2), briqueterie=(dict(bois=60), 45, 0, 3),
            carriere=(dict(bois=80, brique=60), 60, 3, 4))
AUJ = dict(jardin=(dict(bois=20), 15, 0, 99), villa=(dict(bois=100, brique=80), 90, 2, 3))
AMELIORE = dict(maison=("brique", dict(brique=30), 20, 1), villa=("palais", dict(brique=20, marbre=60), 30, 3))
POP_AUJ = dict(maison=5, brique=12, villa=30, palais=60)
SOLIDE = dict(brique=3, palais=4)
FAIT = dict(scierie=("bois", 3, 200), briqueterie=("brique", 2, 100), carriere=("marbre", 1, 100))
ATELIER = {m: a for a, (m, _, _) in FAIT.items()}
PALIERS = [0, 100, 250, 500]
COINS = ("jardin", "marche", "fontaine", "statue")

# minutes par semaine, limite dépassée (soirs par semaine, minutes) ; `blocs` : ce qu'il bloque d'un coup
JOUEURS = dict(lea=("Léa, 3 h par semaine", 180, 3, 35), typique=("Typique, 7 h par semaine", 420, 2, 25), sophie=("Sophie, 14 h par semaine", 840, 0.5, 15))


def mur(anneaux):
    return 17.7 + 6.8 * (anneaux - 1)


def parcelles(graine):
    """Des parcelles jetées au hasard jusqu'au 6e anneau, remplies depuis la place : (x, z, rayon), et les voisines."""
    r = random.Random(graine)
    P, pas, g = [], R["SURFACE"], {}
    for _ in range(26000):
        a, q = r.uniform(0, math.tau), math.sqrt(r.uniform(11.5 ** 2, mur(6) ** 2))
        x, z = q * math.cos(a), q * math.sin(a)
        c = (int(x // pas), int(z // pas))
        if all(math.hypot(x - u, z - v) >= pas for i in (-1, 0, 1) for j in (-1, 0, 1) for u, v in g.get((c[0] + i, c[1] + j), ())):
            g.setdefault(c, []).append((x, z))
            P.append((x, z, q))
    V = [[k for k, (u, v, _) in enumerate(P) if k != n and abs(u - x) < R["PORTEE"] and math.hypot(u - x, v - z) < R["PORTEE"]] for n, (x, z, _) in enumerate(P)]
    return P, V


TERRAINS = [parcelles(g) for g in range(6)]


class Cite:
    def __init__(self, graine, neuf, style):
        self.r, self.neuf, self.style = random.Random(graine), neuf, style
        self.P, self.V = TERRAINS[graine % len(TERRAINS)]
        self.res = dict(bois=160.0, brique=30.0, marbre=0.0)
        self.b = {}                      # parcelle -> [type, dégâts, socle]
        self.etages = self.record = self.palier = 0
        self.flip = False
        self.perdu = self.demoli = 0
        self.niv = {}                    # niveau des ateliers, quand la place manque
        self.gains = []                  # maisons qui montent d'un coup, à chaque belle chose
        self.reste = {}
        for t in ("maison", "maison", "scierie", "briqueterie"):
            self.b[self.ou(t)] = [t, 0, True]

    # --- lire
    def libres(self):
        # Les parcelles d'aujourd'hui sont petites : la place n'y manque jamais (docs/temps-ecran.md, 14 décembre).
        m = mur(R["ANNEAU0"] + sum(self.record >= f for f in R["REMPART"]) if self.neuf else 6) - 3.0
        return [n for n, p in enumerate(self.P) if p[2] < m and n not in self.b]

    def debout(self, n):
        return n in self.b and self.b[n][1] < self.solide(self.b[n][0])

    def solide(self, t):
        return (R["CHOSES"] if self.neuf else AUJ).get(t, BASE.get(t, (0, 0, 0, SOLIDE.get(t, 3))))[3]

    def autour(self, n):
        return {self.b[v][0] for v in self.V[n] if v in self.b and self.b[v][0] in COINS and self.debout(v)}

    def niveau(self, n):
        return len(self.autour(n))

    def maisons(self):
        return [n for n, b in self.b.items() if b[0] == "maison"]

    def pop(self):
        p = 5 * self.etages
        for n, (t, d, _) in self.b.items():
            if not self.debout(n):
                continue
            q = (R["POP"][self.niveau(n)] if t == "maison" else 0) if self.neuf else POP_AUJ.get(t, 0)
            p += q // 2 if d else q
        return p

    def compte(self, quoi):
        if quoi == "maison":
            return sum(b[0] in POP_AUJ for b in self.b.values())
        if quoi.startswith("niveau"):
            return sum(self.niveau(n) >= int(quoi[6]) for n in self.maisons())
        return sum(b[0] == quoi for b in self.b.values())

    def reserve(self, m):
        a = ATELIER[m]
        return FAIT[a][2] * sum(self.niv.get(n, 1) for n, b in self.b.items() if b[0] == a and self.debout(n))

    def heures(self, h):
        for a, (m, v, _) in FAIT.items():
            f = sum((0.5 if self.b[n][1] else 1) * self.niv.get(n, 1) for n, b in self.b.items() if b[0] == a and self.debout(n))
            self.res[m] += min(v * f * h, max(0, self.reserve(m) - self.res[m]))

    # --- choisir une place
    def gain(self, n, t):
        """Habitants gagnés si la belle chose t va en n, et maisons qui montent."""
        p = q = 0
        for v in self.V[n]:
            if v in self.b and self.b[v][0] == "maison":
                a = self.autour(v)
                if t not in a:
                    p += R["POP"][len(a) + 1] - R["POP"][len(a)]
                    q += 1
        return p, q

    def ou(self, t):
        L = self.libres()
        if not L:
            return None
        if self.style == "hasard":
            return min(self.r.sample(L, min(3, len(L))), key=lambda n: self.P[n][2])
        if t in COINS and self.neuf:
            return max(L, key=lambda n: (self.gain(n, t)[0] + 1.5 * sum(v not in self.b for v in self.V[n]), -self.P[n][2]))
        if t == "maison" and self.neuf:
            return max(L, key=lambda n: (self.niveau(n), -self.P[n][2]))
        if t in FAIT and self.neuf:
            return min(L, key=lambda n: (self.niveau(n), -self.P[n][2]))
        return min(L, key=lambda n: self.P[n][2])

    # --- bâtir
    def paye(self, c):
        return all(self.res[m] >= v for m, v in c.items())

    def spec(self, t):
        return (R["CHOSES"] if self.neuf else AUJ).get(t) or BASE[t]

    def manque(self, c):
        return next((m for m, v in c.items() if self.res[m] < v), None)

    def projets_ville(self, T):
        """Ce que le joueur a envie de bâtir en ville, le meilleur d'abord, parmi ce qui tient dans T minutes."""
        out = []
        if self.neuf:
            place = bool(self.libres())
            for t, (c, mn, pal, _) in R["CHOSES"].items():
                if pal <= self.palier and mn <= T and self.style != "maisons":
                    # Cité pleine : il rase la petite maison dont la place rapporte le plus (la démolition est permise).
                    n = self.ou(t) if place else max(self.vide(), key=lambda n: self.gain(n, t)[0] - R["POP"][self.niveau(n)], default=None)
                    if n is None:
                        continue
                    g, q = self.gain(n, t)
                    if not place:
                        g -= R["POP"][self.niveau(n)]
                        q = 0
                        if g <= 0:
                            continue
                    if g or q:
                        out.append((g / mn, t, c, mn, n))
            if place:
                n = self.ou("maison")
                out.append((R["POP"][self.niveau(n)] / 25, "maison", *BASE["maison"][:2], n))
        else:
            for t, (vers, c, mn, pal) in AMELIORE.items():
                n = next((n for n, b in self.b.items() if b[0] == t and not b[1]), None)
                if pal <= self.palier and mn <= T and n is not None:
                    out.append(((POP_AUJ[vers] - POP_AUJ[t]) / mn, vers, c, mn, n))
            if self.libres():
                for t, p in (("villa", 30), ("maison", 5)):
                    c, mn, pal, _ = self.spec(t)
                    if pal <= self.palier and mn <= T:
                        out.append((p / mn, t, c, mn, self.ou(t)))
        out.sort(key=lambda o: -o[0])
        return out

    def projet_tour(self, T):
        n = self.etages + 1
        b = (R["BESOINS"] if self.neuf else BESOINS_AUJ).get(n) if n > self.record else None
        if b and self.compte(b[0]) < b[1]:
            return self.sert(b[0], T)
        mn = min(30 + 5 * n, R["ETAGE_MAX"])
        return (0, "etage", dict(brique=20 + 10 * n), mn, None) if mn <= T else None

    def sert(self, quoi, T):
        """Ce que l'étage demande encore à la cité."""
        if quoi == "maison" or (quoi in ("brique", "palais") and not self.neuf):
            v = [p for p in self.projets_ville(T) if p[1] in ("maison", quoi, "villa" if quoi == "palais" else "maison")]
            return max(v, key=lambda p: p[1] == quoi) if v else None
        if quoi.startswith("niveau"):
            k, best = int(quoi[6]), None
            L = self.libres() or self.vide()
            for t, (c, mn, pal, _) in R["CHOSES"].items():
                if pal <= self.palier and mn <= T and L:
                    n = max(L, key=lambda n: sum(v in self.b and self.b[v][0] == "maison" and t not in (a := self.autour(v)) and len(a) < k for v in self.V[n]))
                    q = sum(v in self.b and self.b[v][0] == "maison" and t not in (a := self.autour(v)) and len(a) < k for v in self.V[n])
                    if q and (best is None or q / mn > best[0]):
                        best = (q / mn, t, c, mn, n)
            return best or next((p for p in self.projets_ville(T) if p[1] == "maison"), None)
        c, mn, pal, _ = self.spec(quoi)
        L = self.libres() or self.vide()
        return (0, quoi, c, mn, self.ou(quoi) if self.libres() else L[0]) if L and mn <= T and pal <= self.palier else None

    def vide(self):
        """Cité pleine : les petites maisons qu'on peut raser pour faire de la place (la démolition est permise)."""
        L = sorted((n for n in self.maisons() if not self.b[n][2]), key=lambda n: self.niveau(n))
        return L[:12]

    def choisit(self, T):
        """Réparer, puis la tour et la ville à tour de rôle, et un atelier de plus si une matière manque."""
        for n, (t, d, _) in self.b.items():
            if d:
                mn = max(1, round(0.5 * (self.spec(t)[1] if t not in SOLIDE else 60) * min(1, d / self.solide(t))))
                if mn <= T:
                    return ("repare", {}, mn, n)
        ville, tour = self.projets_ville(T), self.projet_tour(T)
        self.flip = not self.flip
        for k in ((0, 1) if self.flip else (1, 0)):
            for p in ville[:3] if k == 0 else [tour] if tour else []:
                if self.paye(p[2]):
                    return p[1:]
                m = self.manque(p[2])
                a = ATELIER[m]
                c, mn, pal, _ = BASE[a]
                # un atelier de plus quand la réserve est trop petite, ou qu'il faudrait attendre plus de deux jours
                vite = sum(self.niv.get(n, 1) for n, b in self.b.items() if b[0] == a) * FAIT[a][1] * 48
                if not self.libres():
                    # Plus de place : un atelier debout prend un niveau, pour le double (LEVEL_PRICE).
                    n = next((n for n, b in self.b.items() if b[0] == a and not b[1]), None)
                    c, mn = {m: 2 * v for m, v in c.items()}, 2 * mn
                    if n is not None and mn <= T and self.paye(c) and (self.reserve(m) < p[2][m] or self.res[m] + vite < p[2][m]):
                        return ("niveau+", c, mn, n)
                elif pal <= self.palier and mn <= T and (self.reserve(m) < p[2][m] or self.res[m] + vite < p[2][m]) and self.paye(c):
                    return (a, c, mn, self.ou(a))
        for p in ville:
            if self.paye(p[2]):
                return p[1:]
        return None

    def bloque(self, T, coupe=0.0):
        """Une plage de T minutes : des chantiers entiers, à la suite. Coupée en route : le chantier en cours est perdu."""
        fin = T * self.r.uniform(0.3, 0.9) if self.r.random() < coupe else T
        fait = 0
        while T - fait >= 12:
            p = self.choisit(T - fait)
            if not p:
                break
            t, c, mn, n = p
            for m, v in c.items():
                self.res[m] -= v
            if fait + mn > fin:
                for m, v in c.items():
                    self.res[m] += v             # payé, il reste en file : on ne repaie pas
                break
            fait += mn
            self.finit(t, n)
        self.perdu += T - fait

    def finit(self, t, n):
        if t == "etage":
            self.etages += 1
            self.record = max(self.record, self.etages)
        elif t == "repare":
            self.b[n][1] = 0
        elif t == "niveau+":
            self.niv[n] = self.niv.get(n, 1) + 1
        elif t in SOLIDE:
            self.b[n][0] = t
        else:
            if n in self.b:
                self.demoli += 1
            if t in COINS and self.neuf:
                self.gains.append(self.gain(n, t)[1])
            self.b[n] = [t, 0, False]
        p = self.pop()
        while self.palier < 3 and p >= PALIERS[self.palier + 1]:
            self.palier += 1

    def calamite(self, niv):
        L = [n for n, b in self.b.items() if not b[2] and b[0] != "jardin" and self.debout(n)]
        self.r.shuffle(L)
        for n in L[:min(10, max(1, self.pop() // 75)) * niv]:
            self.b[n][1] = min(self.solide(self.b[n][0]), self.b[n][1] + self.r.randint(1, min(3, niv)))
        if niv >= 3 and self.etages:
            self.etages -= 1


JOURS = (30, 90, 180, 365)


def partie(graine, joueur, bloc, neuf=True, style="attentif", jours=365):
    _, semaine, soirs, depasse = JOUEURS[joueur]
    k = Cite(graine, neuf, style)
    r = random.Random(graine * 77 + 5)
    log = dict(palier={}, un={})
    dette = 0.0
    for j in range(jours):
        dette += semaine / 7
        k.heures(19)
        while dette >= bloc:                     # même temps par semaine, en plages de `bloc` minutes
            dette -= bloc
            k.bloque(bloc, 0.08)
        k.heures(5)
        if r.random() < soirs / 7:
            over = max(0, r.gauss(depasse, depasse * 0.4))
            niv = 0 if over < 10 else 1 + int((over - 10) // 30)
            if r.random() < 0.3:
                k.bloque(60)
            elif niv:
                for n in range(1, niv + 1):
                    k.calamite(n)
        for p in range(1, 4):
            if k.palier >= p:
                log["palier"].setdefault(p, j + 1)
        if j + 1 in JOURS:
            L = [k.niveau(n) for n in k.maisons()] if neuf else []
            log[j + 1] = dict(pop=k.pop(), etages=k.etages, niv=[L.count(q) for q in range(5)], choses=[k.compte(c) for c in COINS], bat=len(k.b), perdu=k.perdu / (j + 1),
                              auj=[k.compte(c) for c in ("maison", "brique", "villa", "palais")], libres=len(k.libres()), demoli=k.demoli)
        if neuf:
            for q in range(1, max([k.niveau(n) for n in k.maisons()] or [0]) + 1):
                log["un"].setdefault(q, j + 1)
    log["gains"] = k.gains
    return log


def med(v):
    v = [x for x in v if x is not None]
    return st.median(v) if v else None


def montre(titre, **q):
    L = [partie(g, **q) for g in range(N)]
    pal = [med([l["palier"].get(p) for l in L]) if sum(p in l["palier"] for l in L) * 2 > N else None for p in (1, 2, 3)]
    print(f"\n{titre}\n  Bourg, Ville, Empire : jours {' / '.join('jamais' if p is None else f'{p:.0f}' for p in pal)}" + (f" ; 1re maison de niveau 1 à 4 : jours {' / '.join('jamais' if sum(q in l['un'] for l in L) * 2 <= N else f"{med([l['un'].get(q) for l in L]):.0f}" for q in (1, 2, 3, 4))}, une belle chose fait monter {st.mean([g for l in L for g in l['gains']] or [0]):.1f} maisons" if q.get("neuf", True) else ""))
    for j in JOURS:
        m = lambda f: med([f(l[j]) for l in L])
        s = f"  jour {j:3} : {m(lambda d: d['pop']):5.0f} hab, {m(lambda d: d['etages']):3.0f} étages, {m(lambda d: d['bat']):3.0f} bâtiments, {m(lambda d: d['libres']):3.0f} places, {m(lambda d: d['demoli']):.0f} rasés, {m(lambda d: d['perdu']):3.0f} min perdues/j"
        s += ", niveaux " + "/".join(f"{m(lambda d: d['niv'][q]):.0f}" for q in range(5)) + ", jardin-marché-fontaine-statue " + "/".join(f"{m(lambda d: d['choses'][q]):.0f}" for q in range(4)) if q.get("neuf", True) else \
            ", maisons/brique/villa/palais " + "/".join(f"{m(lambda d: d['auj'][q]):.0f}" for q in range(4))
        print(s)
    return L


N = 30
if __name__ == "__main__":
    for a in sys.argv[1:]:
        k, v = a.split("=", 1)
        R[k] = ast.literal_eval(v)
    TERRAINS[:] = [parcelles(g) for g in range(6)]
    sys.stdout.reconfigure(encoding="utf-8")
    print("parcelles par anneau :", [sum(p[2] < mur(n) - 3 for p in TERRAINS[0][0]) for n in range(1, 6)])
    for j, (nom, *_ ) in JOUEURS.items():
        for bloc in R["BLOCS"]:
            if R["COMPARE"]:
                montre(f"== {nom}, par plages de {bloc} min, AUJOURD'HUI", joueur=j, bloc=bloc, neuf=False)
            for style in R["STYLES"]:
                montre(f"== {nom}, par plages de {bloc} min, SOLUTION 2, {style}", joueur=j, bloc=bloc, style=style)
