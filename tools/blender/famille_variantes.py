"""Des variantes de la famille (essai du 13 décembre) : mêmes pièces, mêmes teintes que famille.py, d'autres silhouettes.

Pour que deux maisons voisines ne soient pas des clones : une maison haute, une maison à escalier, une maison de
brique à l'étage en retrait, une villa à tourelle, un palais à deux coupoles, un palais à kiosque. Et trois jardins :
la palmeraie et son puits, le bassin et sa treille, le verger et sa rigole.

Lancer (jamais dans game/ tant que rien n'est choisi) :
  blender -b --factory-startup -P tools/blender/famille_variantes.py -- --out <dossier> [--only maison-b,jardin-bassin]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famille as F  # noqa: E402
import models as T  # noqa: E402

ONLY = [n for n in T.arg("--only", "").split(",") if n]


def pieces_de(f):
    """Les pièces d'un bâtiment de famille.py, sans le cuire : on lui en ajoute, on lui en retire."""
    pris = []
    vrai = F.finir
    F.finir = lambda p, nom: pris.append(p)
    try:
        f()
    finally:
        F.finir = vrai
    return pris[0]


def sans(pieces, *noms):
    return [o for o in pieces if o.name.split(".")[0] not in noms]


# --- Les maisons -----------------------------------------------------------------------------------

def maison_b():
    """La maison haute : le même cube, un demi-étage de plus, une fenêtre de grenier au-dessus de la porte."""
    M = F.matieres()
    lh = F.LH
    F.LH = 1.95
    try:
        p = F._logis(M)
    finally:
        F.LH = lh
    F.fenetre(p[0], 0.0, 1.22, (F.LY[0], -1), 1, larg=0.2, haut=0.3, cintre=True, M=M)
    for x in F.LX:
        F.fenetre(p[0], 0.45, 1.25, (x, x), 0, larg=0.18, haut=0.26, cintre=True, M=M)
    F.finir(p, "famille-maison-b")


def maison_c():
    """La maison à escalier : des marches le long du mur de droite montent au toit, où sèche une toile."""
    M = F.matieres()
    p = F._logis(M)
    n = 6
    x0, x1 = F.LX[1] - 0.02, F.LX[1] + 0.3
    y0, y1 = -0.1, 1.0
    top = F.LH - 0.2
    for k in range(n):
        ya = y0 + (y1 - y0) * k / n
        p.append(F.bloc("marche", (x0, x1), (ya, y1 if k < n - 1 else y1), (-0.1, top * (k + 1) / n), M["argile"], rond=0.03, seg=2, cuts=1, amp=0.006))
    z = F.LH - 0.11
    ay = (0.25, 0.95)
    p.append(F.auvent((-0.78, -0.05), ay, (z + 0.62, z + 0.5), M))
    for x in (-0.78, -0.05):
        for y in ay:
            p.append(F.perche(x, y + (0.03 if y == ay[0] else -0.03), z - 0.05, z + (0.64 if x < -0.5 else 0.52), M))
    F.finir(p, "famille-maison-c")


def maison_brique_b():
    """La maison de brique à l'étage en retrait : une pièce sur toute la largeur du fond, la terrasse devant."""
    M = F.matieres()
    p = F._logis(M, brique=True)
    z = F.LH - 0.11
    cx, cy, h = (-0.74, 0.74), (0.3, 0.94), 0.74
    ch = F.bloc("chambre", cx, cy, (z - 0.05, z + h - 0.08), M["argile"], rond=0.045, seg=2, fruit=0.02, cuts=1, amp=0.006)
    F.fenetre(ch, -0.42, z + 0.26, (cy[0], -1), 1, larg=0.17, haut=0.26, cintre=True, M=M)
    F.fenetre(ch, 0.42, z + 0.26, (cy[0], -1), 1, larg=0.17, haut=0.26, cintre=True, M=M)
    F.fenetre(ch, 0.0, z, (cy[0], -1), 1, larg=0.3, haut=0.5, mat="door", M=M)
    p.append(ch)
    p += F._petit_toit(cx, cy, z + h, M)
    for x in (-0.6, 0.6):
        p += F.buisson((x, -0.02, z - 0.02), 0.13, M)
    F.finir(p, "famille-maison-brique-b")


# --- Les grandes -----------------------------------------------------------------------------------

def villa_b():
    """La villa à tourelle : une pièce haute au fond à droite, une toile sur la terrasse."""
    M = F.matieres()
    p = pieces_de(F.villa)
    z = F.VH - 0.14
    cx, cy, h = (0.45, 1.62), (0.75, 1.9), 0.95
    t = F.bloc("tourelle", cx, cy, (z - 0.05, z + h - 0.08), M["argile"], rond=0.05, seg=2, fruit=0.02, cuts=1, amp=0.006)
    F.fenetre(t, (cx[0] + cx[1]) / 2, z + 0.34, (cy[0], -1), 1, larg=0.2, haut=0.32, cintre=True, M=M)
    F.fenetre(t, cy[0] + 0.55, z + 0.34, (cx[1], 1), 0, larg=0.2, haut=0.32, cintre=True, M=M)
    F.fenetre(t, cy[0] + 0.55, z, (cx[0], -1), 0, larg=0.32, haut=0.56, mat="door", M=M)
    p.append(t)
    p += F._petit_toit(cx, cy, z + h, M)
    ay = (0.8, 1.75)
    p.append(F.auvent((cx[0] - 0.02, -0.75), ay, (z + h - 0.2, z + 0.58), M))
    p += [F.perche(-0.75, ay[0] + 0.03, z - 0.05, z + 0.6, M), F.perche(-0.75, ay[1] - 0.03, z - 0.05, z + 0.6, M)]
    F.finir(p, "famille-villa-b")


def _coupole(c, R, z, M, drum=None):
    iv = M["ivoire"]
    d = drum or R + 0.075
    out = [F.tourne("tambour", [(d, z - 0.03), (d, z + 0.15), (d - 0.015, z + 0.185), (d - 0.05, z + 0.2), (d - 0.14, z + 0.2)], c, iv, 24)]
    out.append(F.tourne("dome", [(R * math.cos(a) * (1 + 0.04 * math.sin(2 * a)), z + 0.17 + R * 1.02 * math.sin(a))
                                 for a in [math.pi / 2 * k / 8 for k in range(9)]], c, M["or"], 24))
    h = z + 0.17 + R * 1.02
    s = R / 0.565
    out.append(F.tourne("epi", [(0.075 * s, h - 0.02), (0.055 * s, h + 0.02), (0.02 * s, h + 0.04), (0.036 * s, h + 0.08), (0.02 * s, h + 0.115), (0.0, h + 0.19 * s)], c, M["or"], 8))
    return out


def palais_b():
    """Le palais à deux coupoles : une au fond de chaque côté, plus petites que la grande."""
    M = F.matieres()
    p = sans(pieces_de(F.palais), "tambour", "dome", "epi")
    z = F.VH - 0.14
    for x in (-1.0, 1.0):
        p += _coupole((x, 1.25), 0.43, z, M)
    F.finir(p, "famille-palais-b")


def palais_c():
    """Le palais à kiosque : pas de coupole, un pavillon d'ivoire ouvert au milieu de la terrasse, son petit dôme d'or."""
    M = F.matieres()
    iv = M["ivoire"]
    p = sans(pieces_de(F.palais), "tambour", "dome", "epi")
    z = F.VH - 0.14
    c = (0.0, 1.0)
    a, hk = 0.62, 0.78
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(F.bloc("pilier", (c[0] + sx * a - 0.075, c[0] + sx * a + 0.075), (c[1] + sy * a - 0.075, c[1] + sy * a + 0.075),
                            (z - 0.05, z + hk), iv, rond=0.02, seg=1, cuts=0, amp=0))
    p.append(F.bloc("dalle", (c[0] - a - 0.16, c[0] + a + 0.16), (c[1] - a - 0.16, c[1] + a + 0.16), (z + hk - 0.02, z + hk + 0.13), iv, rond=0.035, seg=2, cuts=1, amp=0.004))
    p += _coupole(c, 0.4, z + hk + 0.1, M, drum=0.46)
    F.finir(p, "famille-palais-c")


# --- Les jardins -----------------------------------------------------------------------------------

D = 1.1     # le demi-côté de l'enclos, comme le jardin de famille.py


def _rond_de_terre(c, r, M):
    """Un rond de terre bordé d'argile, où le jeu plante un palmier."""
    return [F.tourne("bordure", [(r + 0.07, -0.04), (r + 0.07, 0.09), (r + 0.03, 0.125), (r, 0.1), (r, 0.02)], c, M["argile"], 16),
            F.tourne("terre", [(r, 0.07), (0.0, 0.085)], c, M["terre"], 16)]


def jardin_palmeraie():
    """La palmeraie : un puits rond au milieu, trois ronds de terre pour les palmiers (posés par le jeu), des agaves."""
    M = F.matieres()
    p = [F.enclos(D, F.MURET, M)]
    c = (0.12, -0.1)
    p.append(F.tourne("puits", [(0.3, -0.04), (0.31, 0.3), (0.28, 0.345), (0.22, 0.345), (0.2, 0.3), (0.2, 0.12)], c, M["argile"], 18))
    p.append(F.tourne("eau", [(0.2, 0.2), (0.0, 0.2)], c, M["eau"], 18))
    # La potence du puits : deux perches et une traverse, un seau.
    for x in (c[0] - 0.36, c[0] + 0.36):
        p.append(F.rondin((x, c[1], -0.02), (x, c[1], 0.78), 0.028, M, 7))
    p.append(F.rondin((c[0] - 0.42, c[1], 0.74), (c[0] + 0.42, c[1], 0.74), 0.024, M, 7))
    p.append(F.tourne("seau", [(0.05, 0.42), (0.065, 0.54), (0.055, 0.54), (0.045, 0.44)], c, M["bois"], 8))
    for q in PALMS["famille-jardin-palmeraie"]:
        p += _rond_de_terre((q[0], -q[1]), 0.2, M)
    for x, y, r, h, a in ((-0.62, -0.62, 0.2, 0.26, 0.4), (0.78, 0.1, 0.19, 0.25, 1.1), (-0.2, 0.74, 0.2, 0.27, 0.2), (0.3, -0.72, 0.17, 0.22, 0.9)):
        p.append(F.agave((x, y, 0.0), r, h, M, 8, "feuille", a))
    F.finir(p, "famille-jardin-palmeraie")


def jardin_bassin():
    """Le bassin : un long miroir d'eau, quatre buissons aux angles, une treille de toile au fond."""
    M = F.matieres()
    p = [F.enclos(D, F.MURET, M)]
    p.append(F.bassin((-0.5, 0.5), (-0.62, 0.3), M, bord="argile"))
    for x in (-0.74, 0.74):
        for y in (-0.5, 0.2):
            p += F.buisson((x, y, 0.0), 0.15, M)
    ay = (0.42, 0.9)
    ax = (-0.82, 0.82)
    toile = F.auvent((ax[0], 0.0), ay, (0.92, 0.84), M, creux=0.04)
    toile2 = F.auvent((ax[1], 0.0), ay, (0.92, 0.84), M, creux=0.04)
    p += [toile, toile2]
    for x in (ax[0], 0.0, ax[1]):
        for y in ay:
            p.append(F.perche(x, y, -0.03, 0.95 if x else 0.87, M))
    # Un banc d'argile sous la treille.
    p.append(F.bloc("banc", (-0.5, 0.5), (0.6, 0.86), (-0.05, 0.2), M["argile"], rond=0.04, seg=2, cuts=1, amp=0.005))
    F.finir(p, "famille-jardin-bassin")


def jardin_verger():
    """Le verger : cinq petits arbres en rangs, une rigole d'eau entre les deux rangs."""
    M = F.matieres()
    p = [F.enclos(D, F.MURET, M)]
    p.append(F.bassin((-0.86, 0.86), (-0.02, 0.2), M, bord="argile"))
    k = 0
    for y in (-0.52, 0.62):
        for x in (-0.62, 0.0, 0.62):
            if y < 0 and x == 0.0:
                continue   # l'allée qui vient de l'entrée
            h = 0.4 + 0.05 * math.sin(k * 2.3)
            p.append(F.rondin((x, y, -0.03), (x + 0.015, y, h), 0.04, M, 7))
            r = 0.27 + 0.03 * math.cos(k * 1.7)
            p += F.buisson((x, y, h - 0.04), r, M, "feuille" if k % 2 else "feuille2")
            p += _rond_de_terre((x, y), 0.15, M)
            k += 1
    F.finir(p, "famille-jardin-verger")


## Où le jeu plante les palmiers de chaque jardin, dans le repère du jeu (x, z ; la porte vers +z), et leur taille.
PALMS = {
    "famille-jardin-palmeraie": [(-0.6, -0.55, 0.56), (0.66, -0.6, 0.5), (-0.62, 0.42, 0.46)],
    "famille-jardin-bassin": [],
    "famille-jardin-verger": [],
}

TOUS = {"maison-b": maison_b, "maison-c": maison_c, "maison-brique-b": maison_brique_b, "villa-b": villa_b,
        "palais-b": palais_b, "palais-c": palais_c,
        "jardin-palmeraie": jardin_palmeraie, "jardin-bassin": jardin_bassin, "jardin-verger": jardin_verger}

if __name__ == "__main__":
    for nom, f in TOUS.items():
        if not ONLY or nom in ONLY:
            T.reset()
            F._graine[0] = 0.0
            F._vitre[0] = 0
            f()
