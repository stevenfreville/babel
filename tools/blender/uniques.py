"""Des maisons toutes différentes (prototype, 16 décembre) : « un blocage, une maison ». Une graine donne une suite de
gestes (une pièce de plus, un étage de plus, un jardin) ; un blocage plus long en fait plus. La même graine, arrêtée
plus ou moins loin, donne donc la même maison qui grandit.

  blender -b --factory-startup -P tools/blender/uniques.py -- --out <copie>/models --fiches <dossier> --only u-1-5,puits
Un modèle s'appelle u-<graine>-<gestes>. Rien n'est branché dans le jeu.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import babylone as B  # noqa: E402
import famille as F  # noqa: E402
import famille_variantes as V  # noqa: E402
import logis as L  # noqa: E402
import models as T  # noqa: E402

T.BAKE_DIR = os.path.join(os.path.dirname(T.BAKE_DIR), "uniques")
FICHES = T.arg("--fiches", "")
TEX = T.TEX


def matieres():
    M = L.matieres()
    f = F.matiere
    M.update({
        "ocre": f("ocre", "#cf9d66"), "chaux": f("chaux", "#dcc59c", grain=0.04), "rosee": f("rosee", "#bb7c5d"), "sable": f("sable", "#d3a878"),
        "toile_r": f("toile_r", "#b27b67", grain=0.03, ao=0.3, ao_min=0.6), "toile_b": f("toile_b", "#8494ab", grain=0.03, ao=0.3, ao_min=0.6),
        "toile_s": f("toile_s", "#a3a877", grain=0.03, ao=0.3, ao_min=0.6),
    })
    return M


# --- La suite de gestes ---------------------------------------------------------------------------------

def gestes(seed, n, nx=4, ny=3):
    """Les cases bâties {(i, j): niveaux} et s'il y a un jardin, après n gestes. j = 0 : la rue."""
    r = random.Random(seed * 7919)
    h = {(1, 1): 1}
    jardin = False
    for k in range(n - 1):
        t = r.random()
        if k == 6 and not jardin:
            jardin = True
            continue
        libres = {}
        for (i, j) in h:
            for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if 0 <= a < nx and 0 <= b < ny and (a, b) not in h:
                    libres[(a, b)] = libres.get((a, b), 0) + 1
        if libres and (t < 0.58 or k == 0):
            c = sorted(libres)
            h[r.choices(c, [libres[q] * (1.4 if q[1] else 1.0) for q in c])[0]] = 1
        else:
            haut = 2 if n < 6 else 3 if n < 13 else 4
            c = [q for q in sorted(h) if h[q] < haut] or sorted(h)
            h[r.choices(c, [(1 + 1.3 * q[1]) * (2.2 if h[q] > 1 else 1) for q in c])[0]] += 1
    return h, jardin


def _rects(h, r):
    """Les cases de même hauteur réunies en volumes d'une ou deux cases."""
    reste, out = dict(h), []
    for q in sorted(h, key=lambda q: (-h[q], q)):
        if q not in reste:
            continue
        lv = reste.pop(q)
        i0, i1, j0, j1 = q[0], q[0], q[1], q[1]
        voisins = [p for p in ((q[0] + 1, q[1]), (q[0], q[1] + 1), (q[0] - 1, q[1])) if reste.get(p) == lv]
        if voisins and r.random() < 0.72:
            p = r.choice(voisins)
            reste.pop(p)
            i0, i1, j0, j1 = min(i0, p[0]), max(i1, p[0]), min(j0, p[1]), max(j1, p[1])
        out.append((i0, i1, j0, j1, lv))
    return out


# --- Ce qui vit sur les toits ------------------------------------------------------------------------------

def _treille(x, y, z, M, r):
    p = [F.perche(a, b, z - 0.05, z + 0.72, M, 0.026) for a in x for b in y]
    for k in range(4):
        b = y[0] + (y[1] - y[0]) * k / 3
        p.append(F.rondin((x[0] - 0.1, b, z + 0.73), (x[1] + 0.1, b, z + 0.73), 0.022, M, 6))
    for k in range(6):
        p.append(L.boule((r.uniform(*x), y[0] + (y[1] - y[0]) * (k + 0.5) / 6, z + 0.78), r.uniform(0.12, 0.18), M["vert" if k % 2 else "vert2"], plat=0.6))
    p += L.fleurs((sum(x) / 2, sum(y) / 2, z + 0.74), 0.32, M[r.choice(("rose", "creme", "lilas"))], 8, 0.04, r)
    return p


def _linge(x, y, z, M, r):
    p = [F.perche(x[0], y, z - 0.05, z + 0.62, M), F.perche(x[1], y, z - 0.05, z + 0.62, M), F.rondin((x[0], y, z + 0.58), (x[1], y, z + 0.58), 0.008, M, 4)]
    u = x[0] + 0.08
    while u < x[1] - 0.2:
        w = r.uniform(0.14, 0.24)
        p.append(F.bloc("linge", (u, u + w), (y - 0.008, y + 0.008), (z + r.uniform(0.2, 0.32), z + 0.58), M[r.choice(("toile", "toile_r", "toile_b", "toile"))], rond=0, cuts=1, amp=0.01))
        u += w + r.uniform(0.04, 0.1)
    return p


def _toile(x, y, z, M, r):
    c = r.choice(("toile", "toile_r", "toile_b", "toile_s"))
    return [F.auvent(x, y, (z + 0.66, z + 0.52), dict(M, toile=M[c]))] + [F.perche(a, b, z - 0.05, z + (0.66 if a == x[0] else 0.52), M) for a in x for b in y]


def _dome(c, R, z, M, mat):
    prof = [(R + 0.05, z - 0.03), (R + 0.05, z + 0.1), (R, z + 0.13)] + [(R * math.cos(a), z + 0.13 + R * 0.9 * math.sin(a)) for a in [math.pi / 2 * k / 7 for k in range(1, 8)]]
    return [F.tourne("dome", prof, c, M[mat], 20)]


def _escalier(x, y0, y1, h, M, mat):
    """Un escalier plein, le long d'un mur, de la rue (y0) au toit (y1)."""
    n = max(round(h / 0.17), 3)
    pts = [(y0, -0.08)]
    for k in range(n):
        a = y0 + (y1 - y0) * k / n
        pts += [(a, h * (k + 1) / n), (y0 + (y1 - y0) * (k + 1) / n, h * (k + 1) / n)]
    pts += [(y1, -0.08)]
    return [F.profil("escalier", pts, 0, x[0], x[1], M[mat])]


# --- La maison -----------------------------------------------------------------------------------------------

def unique(seed, n, voisin=""):
    """voisin : ce que la maison prend de ses voisins (v un jardin, e l'eau, m le marché) ; p : elle grandit sur place,
    en hauteur, dans une parcelle de trois cases sur deux."""
    place = voisin == "p"
    voisin = "" if place else voisin
    M = matieres()
    r = random.Random(seed * 104729)
    cols = [r.uniform(1.0, 1.5) for _ in range(4)]
    rangs = [r.uniform(1.05, 1.45) for _ in range(3)]
    X = [sum(cols[:i]) for i in range(5)]
    Y = [sum(rangs[:j]) for j in range(4)]
    h, jardin = gestes(seed, n, *((3, 2) if place else ()))
    fond = r.choice(("argile", "ocre", "sable", "rosee", "chaux", "argile"))
    autre = r.choice([m for m in ("argile", "ocre", "chaux", "sable", "brique") if m != fond])
    riche = n >= 9
    if n >= 15 and r.random() < 0.75:
        fond = "ivoire"
    grand = max(h.values())
    saut = {q: r.uniform(-0.1, 0.16) for q in [(i, j) for i in range(4) for j in range(3)]}
    blocs = []
    for i0, i1, j0, j1, lv in _rects(h, random.Random(seed * 31 + n)):
        dx = [0.04 + 0.05 * abs(saut[(i0, j0)]) / 0.16, 0.04]
        blocs.append(dict(x=(X[i0] - dx[0], X[i1 + 1] + dx[1]), y=(Y[j0] - saut[(i0, j0)] * 0.9, Y[j1 + 1] + 0.03),
                          h=1.12 + (lv - 1) * 0.92 + saut[(i0, j0)], lv=lv, mat=autre if r.random() < 0.28 else fond))
    # Au milieu, la façade vers -y.
    ax0, ax1 = min(b["x"][0] for b in blocs), max(b["x"][1] for b in blocs)
    ay0, ay1 = min(b["y"][0] for b in blocs), max(b["y"][1] for b in blocs)
    jd = r.uniform(1.0, 1.35) if jardin and place else r.uniform(1.3, 1.9) if jardin else 0.0
    cx, cy = (ax0 + ax1) / 2, (ay0 - jd + ay1) / 2
    centre = (round(cx, 3), round(cy, 3))
    for b in blocs:
        b["x"], b["y"] = tuple(v - cx for v in b["x"]), tuple(v - cy for v in b["y"])
    ax0, ax1, ay0, ay1 = ax0 - cx, ax1 - cx, ay0 - cy, ay1 - cy

    def pris(x, y, z, sauf=None):
        return any(b is not sauf and b["x"][0] - 0.02 < x < b["x"][1] + 0.02 and b["y"][0] - 0.02 < y < b["y"][1] + 0.02 and z < b["h"] + 0.1 for b in blocs)

    p, reprise = [], []
    devant = min((b for b in blocs if not pris((b["x"][0] + b["x"][1]) / 2, b["y"][0] - 0.3, 0.5, b)), key=lambda b: (b["y"][0] + 0.5 * abs(sum(b["x"]) / 2)), default=blocs[0])
    px = sum(devant["x"]) / 2 + r.uniform(-0.1, 0.1)
    k = 1.15 if riche else 1.0
    tour = max(blocs, key=lambda b: (b["lv"], b["h"]))
    for b in blocs:
        x, y, H = b["x"], b["y"], b["h"]
        mat = b["mat"]
        corps = F.bloc("corps", x, y, (-0.12, H - F.BORD * k), M[mat], rond=0.05, seg=2, fruit=0.012)
        for axe, u, mur in ((1, x, (y[0], -1)), (1, x, (y[1], 1)), (0, y, (x[0], -1)), (0, y, (x[1], 1))):
            long = u[1] - u[0]
            m = max(round(long / 0.85), 1)
            for e in range(b["lv"]):
                z0 = 0.44 + e * 0.92
                if z0 + 0.5 > H - 0.3 and e:
                    continue
                for q in range(m):
                    c = u[0] + long * (q + 0.5) / m
                    d = mur[0] + mur[1] * 0.25
                    if pris(*((c, d) if axe == 1 else (d, c)), z0, b) or r.random() > (0.86 if mur[1] < 0 and axe == 1 else 0.62):
                        continue
                    if b is devant and axe == 1 and mur[1] < 0 and e == 0 and abs(c - px) < 0.52:
                        continue
                    grande = riche and e > 0
                    F.fenetre(corps, c, z0 - (0.06 if grande else 0), mur, axe, larg=0.26 if grande else r.choice((0.18, 0.22)), haut=0.46 if grande else r.uniform(0.26, 0.38),
                              cintre=riche or r.random() < 0.5, M=M)
        p.append(corps)
        sol = "toit_ivoire" if mat in ("ivoire", "chaux") else "toit"
        p += F.toit(x, y, H, M, mur=mat, sol=sol, k=k)
        larg, prof = x[1] - x[0], y[1] - y[0]
        z = H - 0.11
        face = not pris(sum(x) / 2, y[0] - 0.25, H - 0.4, b)
        if face and r.random() < 0.6:
            p += F.poutres(x[0] + 0.22, x[1] - 0.22, y[0], H - (F.BORD + F.CORNICHE) * k - 0.09, max(round(larg / 0.36), 2), M["bois"], 0.05)
        if b is tour and riche:
            p.append(F.bandeau(x, y, (H - 0.62, H - 0.5), M["lapis"], o=0.045, rond=0.035))
            p.append(B.creneaux(x, y, H, M[mat], 0.29, 0.26, 0.14, k=k, graine=seed))
            if n >= 14:
                R = min(larg, prof) / 2 - 0.3
                p += V._coupole((sum(x) / 2, sum(y) / 2), R, z, M)
            continue
        if riche and b["lv"] == grand - 1 and r.random() < 0.5:
            p.append(B.creneaux(x, y, H, M[mat], 0.27, 0.22, 0.13, k=k, graine=seed + 3))
        ix, iy = (x[0] + 0.28, x[1] - 0.28), (y[0] + 0.28, y[1] - 0.28)
        choix = r.choice(("treille", "linge", "toile", "jarres", "dome", "treille", "toile", "jarres", "rien") if min(larg, prof) > 1.0 else ("jarres", "rien", "linge"))
        if choix == "treille" and n >= 4:
            p += _treille(ix, iy, z, M, r)
        elif choix == "linge":
            p += _linge(ix, sum(y) / 2, z, M, r)
        elif choix == "toile":
            p += _toile(ix, (iy[0], iy[0] + min(0.9, iy[1] - iy[0])), z, M, r)
        elif choix == "dome":
            p += _dome((sum(x) / 2, sum(y) / 2), min(larg, prof) / 2 - 0.26, z, M, "chaux" if mat != "chaux" else "ocre")
        elif choix == "jarres":
            p += [L.jarre((ix[0] + 0.05, iy[1], z), M, 0.85), L.jarre((ix[0] + 0.34, iy[1] - 0.06, z), M, 0.65, "terre")]
        if riche and face and r.random() < 0.55:
            p += L.cascade((x[0] + 0.1, y[0] - 0.02), (x[1] - 0.1, y[0] - 0.02), H - 0.06, min(0.8, H * 0.4), (0, -1), M, n=max(round(larg / 0.28), 2), r=0.11,
                           couleur=r.choice(("rose", "creme", "lilas")), graine=seed + int(H * 100))
    p += F.porte(px, devant["y"][0], M, cadre="lapis" if riche else devant["mat"])
    # L'escalier du côté, quand un toit bas donne sur dehors.
    for b in blocs:
        if b["lv"] == 1 and n >= 4 and b["y"][1] - b["y"][0] > 1.0 and not pris(b["x"][1] + 0.2, sum(b["y"]) / 2, 0.3, b) and not pris(b["x"][1] + 0.2, b["y"][0] + 0.1, 0.3, b):
            p += _escalier((b["x"][1] - 0.02, b["x"][1] + 0.32), b["y"][0] + 0.05, b["y"][0] + 1.05, b["h"] - 0.1, M, b["mat"])
            ax1 = max(ax1, b["x"][1] + 0.32)
            break
    palmes = []
    bas = ay0
    if jardin:
        y1 = ay0 - jd
        bas = y1
        g = (ax0 + 0.02, ax1 - 0.02)
        dos = min(b["y"][0] for b in blocs) + 1.0
        p += L.muret(g, dos, y1, max(min(px, g[1] - 0.6), g[0] + 0.6), 0.6, 0.42, M, fond if fond != "ivoire" else "ivoire", rond=0.035)
        p.append(L.pelouse((g[0] + 0.1, g[1] - 0.1), (y1 + 0.1, dos), M))
        p += L.allee((px - 0.2, px + 0.2), (y1 + 0.02, devant["y"][0]), M, mat="chaux")
        cote = 1 if px < (g[0] + g[1]) / 2 else -1
        bx = sorted((px + cote * 0.42, (g[1] - 0.3) if cote > 0 else (g[0] + 0.3)))
        if bx[1] - bx[0] > 0.9:
            p.append(F.bassin((bx[0], min(bx[1], bx[0] + 1.5)), (y1 + 0.5, y1 + 1.05), M))
            p += L.massif((bx[0], bx[1]), (y1 + 0.16, y1 + 0.4), M, r.choice((("rose", "creme"), ("lilas", "creme"), ("creme", "rose"))))
        ox = g[0] + 0.42 if cote > 0 else g[1] - 0.42
        if abs(ox - px) > 0.5:
            p += L.arbre((ox, y1 + 0.55, 0.03), 0.42, 0.3, M, r.choice((None, "rose", "creme")))
        palmes.append([round(g[1] - 0.3 if cote > 0 else g[0] + 0.3, 2), round(-(y1 + 0.35), 2), round(r.uniform(0.42, 0.62), 2)])
    if voisin:
        for b in blocs:
            x, y, H = b["x"], b["y"], b["h"]
            face = not pris(sum(x) / 2, y[0] - 0.25, H - 0.4, b)
            if voisin == "v" and face:
                p += L.cascade((x[0] + 0.08, y[0] - 0.02), (x[1] - 0.08, y[0] - 0.02), H - 0.05, H * 0.45, (0, -1), M, n=max(round((x[1] - x[0]) / 0.24), 2), r=0.12, couleur="rose", graine=int(H * 91))
            if voisin == "v" and x[1] - x[0] > 0.9:
                p += L.arbre((x[0] + 0.38, y[1] - 0.4, H - 0.12), 0.26, 0.26, M, "creme")
            if voisin == "e" and face:
                p.append(F.bandeau(x, y, (H - 0.6, H - 0.46), M["lapis"], o=0.045, rond=0.03))
        if voisin == "v":
            p += L.massif((px + 0.4, ax1 - 0.05), (ay0 - 0.42, ay0 - 0.14), M, ("rose", "lilas"))
        if voisin == "e":
            p.append(F.bassin((px + 0.45, ax1 + 0.1), (ay0 - 0.85, ay0 - 0.2), M, bord="chaux"))
            p += L.massif((ax0, px - 0.4), (ay0 - 0.42, ay0 - 0.14), M, ("creme", "lilas"))
        if voisin == "m":
            for a, c in ((sorted((px + 0.36, ax1)), "toile_r"), (sorted((ax0, px - 0.36)), "toile")):
                if a[1] - a[0] < 0.6:
                    continue
                y = ay0 - 0.75
                p.append(F.auvent(a, (y, ay0 + 0.06), (1.12, 1.08), dict(M, toile=M[c])))
                p += [F.perche(q, y + 0.03, 0, 1.12, M, 0.026) for q in a]
                p.append(F.bloc("table", (a[0] + 0.1, a[1] - 0.1), (y + 0.1, y + 0.42), (0, 0.36), M["coupe"], rond=0.02, seg=1, cuts=0, amp=0))
                for q in range(int((a[1] - a[0] - 0.2) / 0.16)):
                    p.append(L.boule((a[0] + 0.2 + 0.16 * q, y + 0.26, 0.41), 0.075, M[("rose", "creme", "vert", "rosee")[q % 4]], subdiv=1))
                p += [L.jarre((a[1] + 0.12, y + 0.2, 0), M, 0.75)]
    elif not jardin and n >= 3:
        p.append(L.jarre((px + 0.42, devant["y"][0] - 0.14, 0), M, 0.8))
    return p, dict(w=round(ax1 - ax0, 2), d=round(ay1 - bas, 2), n=n, seed=seed, palms=palmes, centre=centre)


# --- Les coins de la ville ---------------------------------------------------------------------------------

def puits():
    M = matieres()
    p = [F.tourne("margelle", [(0.52, -0.05), (0.5, 0.4), (0.46, 0.44), (0.36, 0.44), (0.34, 0.4), (0.34, 0.1)], (0, 0), M["chaux"], 18),
         F.tourne("eau", [(0.35, 0.2), (0.0, 0.2)], (0, 0), M["eau"], 18)]
    p += [F.perche(-0.46, 0, 0, 1.1, M, 0.035), F.perche(0.46, 0, 0, 1.1, M, 0.035), F.rondin((-0.56, 0, 1.08), (0.56, 0, 1.08), 0.035, M, 7), F.rondin((0, 0, 1.06), (0, 0, 0.4), 0.008, M, 4)]
    p += [L.jarre((0.72, -0.25, 0), M, 0.9), L.jarre((0.82, 0.08, 0), M, 0.7, "terre")]
    return p, dict(w=1.9, d=1.5, n=0, seed=0, palms=[])


def marche():
    M = matieres()
    r = random.Random(5)
    p = []
    for k, (x, y, c) in enumerate(((-1.35, 0.35, "toile_r"), (0.05, 0.5, "toile"), (1.4, 0.3, "toile_b"))):
        a, b = (x - 0.55, x + 0.55), (y - 0.45, y + 0.45)
        p.append(F.auvent(b if False else a, b, (1.12, 0.92), dict(M, toile=M[c])))
        p += [F.perche(i, j, 0, 1.12 if i == a[0] else 0.92, M, 0.026) for i in a for j in b]
        p.append(F.bloc("table", (x - 0.42, x + 0.42), (y - 0.3, y + 0.05), (0.0, 0.38), M["coupe"], rond=0.02, seg=1, cuts=0, amp=0))
        for q in range(5):
            p.append(L.boule((x - 0.32 + 0.16 * q, y - 0.13 + 0.05 * (q % 2), 0.43), 0.075, M[r.choice(("rose", "creme", "vert", "rosee"))], subdiv=1))
        p.append(L.jarre((x + 0.62, y - 0.45, 0), M, 0.7))
    return p, dict(w=4.1, d=1.6, n=0, seed=0, palms=[])


def verger():
    M = matieres()
    p = [L.pelouse((-1.3, 1.3), (-1.0, 1.0), M, 0.03)]
    for k, (x, y, r, c) in enumerate(((-0.7, 0.4, 0.4, "rose"), (0.5, 0.5, 0.34, "creme"), (0.0, -0.5, 0.36, None), (0.95, -0.4, 0.28, "rose"), (-0.95, -0.55, 0.26, None))):
        p += L.arbre((x, y, 0.02), 0.45, r, M, c)
    return p, dict(w=2.7, d=2.1, n=0, seed=0, palms=[])


def mare():
    M = matieres()
    p = [L.pelouse((-1.5, 1.5), (-1.05, 1.05), M, 0.03), F.bassin((-0.95, 0.95), (-0.6, 0.6), M, bord="chaux")]
    p += L.massif((-1.4, -1.12), (-0.8, 0.8), M, ("lilas", "creme")) + L.massif((1.12, 1.4), (-0.8, 0.8), M, ("rose", "creme"))
    return p, dict(w=3.1, d=2.2, n=0, seed=0, palms=[[-1.2, 0.9, 0.7], [1.15, -0.9, 0.6], [1.35, 0.95, 0.5]])


def jardin():
    M = matieres()
    p = [L.pelouse((-1.9, 1.9), (-1.5, 1.5), M, 0.035)]
    p += L.allee((-1.9, 1.9), (-0.2, 0.2), M, mat="chaux") + L.allee((-0.2, 0.2), (-1.5, 1.5), M, mat="chaux")
    p.append(F.tourne("rond", [(0.62, -0.02), (0.62, 0.07), (0.0, 0.07)], (0, 0), M["chaux"], 20))
    for x, y, q, c in ((-1.25, 0.95, 0.42, "rose"), (1.2, 0.95, 0.46, "creme"), (-1.2, -0.95, 0.34, "creme"), (1.25, -0.95, 0.36, "rose")):
        p += L.arbre((x, y, 0.02), 0.5, q, M, c)
    for s in (-1, 1):
        p += L.massif(sorted((s * 0.35, s * 1.8)), (-1.45, -1.2), M, ("rose", "lilas")) + L.massif(sorted((s * 0.35, s * 0.9)), (0.32, 0.56), M, ("lilas", "creme"))
    p += [L.cypres((x, y, 0), 1.25, 0.18, M) for x, y in ((-0.45, 1.3), (0.45, 1.3))]
    return p, dict(w=3.9, d=3.1, n=0, seed=0, palms=[[-1.7, -1.3, 0.75], [1.7, -1.2, 0.68]])


def fontaine():
    M = matieres()
    iv, o = M["ivoire"], (0, 0)
    p = [F.tourne("socle", [(1.35, -0.05), (1.35, 0.06), (1.2, 0.07)], o, M["chaux"], 28),
         F.tourne("vasque", [(1.06, 0.0), (1.08, 0.36), (1.02, 0.42), (0.9, 0.42), (0.88, 0.36), (0.88, 0.1)], o, iv, 28),
         F.tourne("filet", [(1.085, 0.2), (1.11, 0.22), (1.11, 0.3), (1.085, 0.32)], o, M["lapis"], 28),
         F.tourne("eau", [(0.9, 0.31), (0.0, 0.31)], o, M["eau"], 24),
         F.tourne("pied", [(0.24, 0.2), (0.14, 0.4), (0.12, 0.78), (0.2, 0.86), (0.52, 0.98), (0.55, 1.04), (0.46, 1.04), (0.4, 0.98)], o, iv, 20),
         F.tourne("eau", [(0.47, 1.0), (0.0, 1.0)], o, M["eau"], 18),
         F.tourne("haut", [(0.1, 0.95), (0.07, 1.22), (0.13, 1.3), (0.15, 1.4), (0.0, 1.54)], o, M["or"], 14)]
    for k in range(6):
        a = math.tau * k / 6
        p.append(F.rondin((0.5 * math.cos(a), 0.5 * math.sin(a), 1.0), (0.62 * math.cos(a), 0.62 * math.sin(a), 0.32), 0.022, dict(M, bois=M["eau"]), 5))
    return p, dict(w=2.8, d=2.8, n=0, seed=0, palms=[])


def statue():
    """Un roi bâtisseur, taillé comme les habitants : une robe en cône, la barbe, la tiare, une tablette dans les mains."""
    M = matieres()
    iv, o = M["ivoire"], (0, 0)
    p = [F.bloc("marche", (-0.95, 0.95), (-0.95, 0.95), (-0.05, 0.12), M["chaux"], rond=0.025, seg=1, cuts=0, amp=0),
         F.bloc("marche", (-0.74, 0.74), (-0.74, 0.74), (0.1, 0.26), M["chaux"], rond=0.025, seg=1, cuts=0, amp=0),
         F.bloc("pied", (-0.52, 0.52), (-0.52, 0.52), (0.24, 1.14), M["lapis"], rond=0.02, seg=1, cuts=0, amp=0)]
    for z in ((0.22, 0.34), (1.08, 1.22)):
        p.append(F.bloc("bandeau", (-0.6, 0.6), (-0.6, 0.6), z, iv, rond=0.03, seg=1, cuts=0, amp=0))
    z = 1.2
    p += [F.tourne("robe", [(0.42, z), (0.4, z + 0.1), (0.25, z + 0.95), (0.27, z + 1.18), (0.16, z + 1.32), (0.1, z + 1.36)], o, iv, 14),
          F.tourne("ourlet", [(0.43, z + 0.1), (0.45, z + 0.12), (0.43, z + 0.2), (0.4, z + 0.21)], o, M["or"], 14),
          F.tourne("tete", [(0.1, z + 1.3), (0.17, z + 1.42), (0.18, z + 1.54), (0.15, z + 1.64)], o, iv, 12),
          F.tourne("tiare", [(0.19, z + 1.58), (0.2, z + 1.62), (0.17, z + 1.86), (0.08, z + 1.94), (0.0, z + 1.97)], o, M["or"], 12),
          F.bloc("barbe", (-0.09, 0.09), (-0.24, -0.1), (z + 1.14, z + 1.48), iv, rond=0.03, seg=1, cuts=0, amp=0),
          F.bloc("tablette", (-0.17, 0.17), (-0.43, -0.35), (z + 0.72, z + 1.02), M["or"], rond=0.015, seg=1, cuts=0, amp=0)]
    for s in (-1, 1):
        p.append(F.rondin((s * 0.25, 0.0, z + 1.14), (s * 0.3, -0.12, z + 0.86), 0.075, dict(M, bois=iv), 8))
        p.append(F.rondin((s * 0.3, -0.1, z + 0.87), (s * 0.12, -0.37, z + 0.86), 0.065, dict(M, bois=iv), 8))
    return p, dict(w=2.0, d=2.0, n=0, seed=0, palms=[])


def anneau():
    """La portée d’une belle chose, tracée au sol : 10 m, quatre cases."""
    M = matieres()
    return [F.tourne("portee", [(9.92, 0.02), (9.92, 0.07), (10.08, 0.07), (10.08, 0.02)], (0, 0), M["or"], 120)], dict(w=20, d=20, n=0, seed=0, palms=[])


COINS = {"jardin": jardin, "fontaine": fontaine, "statue": statue, "anneau": anneau, "puits": puits, "marche": marche, "verger": verger, "mare": mare}

if __name__ == "__main__":
    for cle in T.arg("--only", "").split(","):
        T.reset()
        F._graine[0] = 0.0
        F._vitre[0] = 0
        T.bevel = B._biseau_net
        T.TEX = TEX
        if cle in COINS:
            pieces, fiche = COINS[cle]()
        else:
            _, s, n, *v = cle.split("-")
            pieces, fiche = unique(int(s), int(n), *v)
        F.finir(pieces, "logis-" + cle)
        os.makedirs(FICHES, exist_ok=True)
        json.dump(dict(fiche, nom="logis-" + cle), open(os.path.join(FICHES, cle + ".json"), "w"))
