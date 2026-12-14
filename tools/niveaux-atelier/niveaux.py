"""Essais : comment un atelier montre son niveau. Les pièces des pistes A et B, avec le kit de famille.py et les
arêtes nettes de babylone.py. Rien ne va dans le dépôt : tout sort dans une copie du jeu.

  blender -b --factory-startup -P niveaux.py -- --out C:/dev/niveaux-game/models [--only cours-briques,grue]

A, « la cour se remplit » : la cour de chaque atelier aux niveaux 2, 3, 5 et 8 (le niveau 1 est celle du jeu).
B, « des machines en plus » : la briqueterie à 2 et 3 fours, la scierie à 2 et 3 lames, sur tout leur lot de
5 × 2,5 m (l'origine au milieu du lot), et la grue de la carrière seule, que le jeu pose une 2e et une 3e fois.
"""
import math
import os
import sys

import bmesh
import bpy

REPO = "C:/Users/Steven-PC/WebstormProjects/calamities"
sys.path.insert(0, os.path.join(REPO, "tools", "blender"))
import babylone as B  # noqa: E402
import carriere as C  # noqa: E402
import famille as F  # noqa: E402
import models as T  # noqa: E402

ONLY = [n for n in T.arg("--only", "").split(",") if n]
T.BAKE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "bakes")
NIVEAUX = (2, 3, 5, 8)


# --- A : la cour se remplit --------------------------------------------------------------------------

def cour_briques(n, M):
    """Une pile de briques cuites par niveau, colonne par colonne depuis la droite ; ce qui reste de la cour
    garde ses briques crues qui sèchent."""
    xs, ys = (0.85, 0.3, -0.25, -0.8), (0.0, 0.66, -0.66)
    places = [(x, y) for x in xs for y in ys]
    piles = min(n, 9)
    hauts = (7, 6, 7, 6, 7, 5, 7, 6, 6)
    p = []
    for k in range(piles):
        h = hauts[k]
        p += F.pile_briques(places[k], 2, 5, (h, h - k % 2), M)
    limite = xs[math.ceil(piles / 3) - 1] - 0.42
    k = 0
    while -0.9 + k * 0.34 < limite:
        x = -0.9 + k * 0.34
        for rang in range(4):
            y = (rang - 1.5) * 0.42
            p.append(F.planche((x - 0.115, x + 0.115), (y - 0.06, y + 0.06), (-0.01, 0.11), M, "argile",
                               0.07 * math.sin(k * 3 + rang * 5), rond=0.02))
        k += 1
    return p


def _pile_planches(x, y, rangs, M, long=1.0):
    p = []
    for c in (-0.36, 0.36):
        p.append(F.planche((x - 0.3, x + 0.3), (y + c - 0.035, y + c + 0.035), (-0.02, 0.05), M, "bois"))
    for k in range(rangs):
        for j in range(3):
            o = x + (j - 1) * 0.2 + 0.008 * math.sin(k * 3 + j * 2 + x * 5)
            dy = 0.03 * math.sin(k * 2.1 + j * 1.3 + y * 3)
            p.append(F.planche((o - 0.099, o + 0.099), (y - long / 2 + dy, y + long / 2 + dy),
                               (0.05 + k * 0.055, 0.1 + k * 0.055), M, "coupe", rond=0.012 if k == rangs - 1 else 0))
    return p


def cour_bois(n, M):
    """Une pile de planches de plus par niveau jusqu'à quatre, puis elles montent ; les grumes suivent."""
    places = [(-0.05, -0.56), (-0.72, -0.56), (-0.05, 0.56), (-0.72, 0.56)]
    piles = min(n + 1, 4)
    plus = min(max(n - 3, 0), 5)
    p = []
    for k in range(piles):
        p += _pile_planches(places[k][0], places[k][1], (7, 5, 6, 7)[k] + plus + (k % 2 if plus else 0), M)
    if n < 5:
        p += F.tas_rondins((0.72, 0.05), 3, 1.05, 0.092, M)
    else:
        for y in (-0.58, 0.58):
            p += F.tas_rondins((0.72, y), 4 if n >= 8 else 3, 0.98, 0.092, M)
    return p


def cour_marbre(n, M):
    """Deux blocs de plus par niveau, rangés au sol, puis posés dessus."""
    xs = (-0.82, 0.0, -1.65, 0.82, 1.65)
    places = [(x, y) for x in xs for y in (-0.48, 0.48)]
    sol = min(2 + 2 * n, 10)
    haut = min(max(2 * n - 8, 0), 10)
    p = []
    for k in range(sol + haut):
        i = k % 10
        etage = k // 10 if k >= sol else 0
        if k >= sol:
            i, etage = k - sol, 1
        x, y = places[i]
        t = (0.72 + 0.05 * math.sin(i * 3.1), 0.66 + 0.05 * math.cos(i * 2.3), 0.5 + 0.04 * math.sin(i * 5.0))
        if etage:
            z = t[2]
            t = (t[0] * 0.86, t[1] * 0.86, 0.44 + 0.04 * math.cos(i * 4.0))
            p.append(F.cube((x + 0.03 * math.sin(i * 7.0), y + 0.03 * math.cos(i * 6.0), z), t, 0.22 * math.sin(i * 2.9 + 1.0), M))
        else:
            p.append(F.cube((x + 0.04 * math.sin(i * 3.7), y + 0.03 * math.cos(i * 2.1), 0.0), t, 0.2 * math.sin(i * 1.7), M))
    return p


def cours(nom, f):
    M = F.matieres()
    F.finir_lot({"%s_%d" % (nom, n): f(n, M) for n in NIVEAUX}, "niveaux-" + nom.replace("_", "-"))


# --- B : des machines en plus ------------------------------------------------------------------------

def _brique_ronde(c, r, nom):
    """La brique ronde du four, autour de c et non de l'origine."""
    m = F.matiere(nom, F.TEINTES["brique"], briques=True, rond=r)
    nt = m.node_tree
    liens = [(q.from_socket, q.to_socket) for q in nt.links if q.from_node.type == "TEX_COORD" and q.from_socket.name == "Object"]
    for de, vers in liens:
        s = nt.nodes.new("ShaderNodeVectorMath")
        s.operation = "SUBTRACT"
        s.inputs[1].default_value = (c[0], c[1], 0.0)
        nt.links.new(de, s.inputs[0])
        nt.links.new(s.outputs[0], vers)
    return m


def four(c, k, M, nom):
    """Le four en ruche de F.briqueterie, à la taille k, posé en c, la bouche vers l'avant."""
    R = F.FOUR_R * k
    h = F.RANG * max(round(4 * k), 3)
    socle = F.tourne("socle", [(0, -0.1), (R, -0.1), (R, h - 0.05), (R - 0.035, h), (0, h)], c, _brique_ronde(c, R, nom), 28)
    T.cut(socle, F.profil("c_bouche", F.arche(c[0], -0.06, 0.36 * k, min(0.45 * k, h - 0.09), True, 8), 1,
                          c[1] - R - 0.2, c[1] - R + 0.3, M["braise"]))
    r, d = 0.61 * k, 0.7 * k
    dome = F.tourne("dome", [(r * math.cos(a) ** 0.8, h - 0.02 + d * math.sin(a)) for a in [1.4 * q / 8 for q in range(9)]]
                    + [(0.0, h - 0.02 + d * math.sin(1.4))], c, M["argile"], 24)
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    F._bouge(bm, 0.022)
    bm.to_mesh(dome.data)
    bm.free()
    z = h + d * 0.955
    col = F.tourne("col", [(0.165 * k, z - 0.06), (0.155 * k, z + 0.05), (0.125 * k, z + 0.065), (0.1 * k, z + 0.05), (0.095 * k, z)],
                   c, M["argile"], 14)
    fond = F.tourne("fond", [(0.1 * k, z + 0.012), (0.0, z + 0.012)], c, M["suie"], 14)
    return [socle, dome, col, fond]


def enclos_long(dx, dy, portes, M, haut=F.MURET, bas=-0.08, rond=0.065):
    """L'enclos de la briqueterie sur tout le lot : ouvert devant chaque four (portes : (milieu, largeur))."""
    e = F.MUR
    g0 = portes[0][0] - portes[0][1] / 2
    g1 = portes[-1][0] + portes[-1][1] / 2
    pts = [(g0, -dy), (g0, -dy + e), (-dx + e, -dy + e), (-dx + e, dy - e), (dx - e, dy - e), (dx - e, -dy + e), (g1, -dy + e), (g1, -dy),
           (dx, -dy), (dx, dy), (-dx, dy), (-dx, -dy)]
    p = [F.prisme("muret", pts[::-1], (bas, haut), M["argile"], rond, 2, 2)]
    for a, b in zip(portes, portes[1:]):
        p.append(F.bloc("muret", (a[0] + a[1] / 2, b[0] - b[1] / 2), (-dy, -dy + e), (bas, haut), M["argile"], rond=rond, seg=2, cuts=2))
    return p


def briqueterie(n, nom):
    M = F.matieres()
    k = 1.0 if n == 2 else 0.9
    xs = (-1.2, 1.2) if n == 2 else (-1.5, 0.0, 1.5)
    p = enclos_long(2.35, 1.1, [(x, 0.84 * k) for x in xs], M)
    for i, x in enumerate(xs):
        p += four((x, 0.06), k, M, "brique_ronde_%d" % i)
    if n == 2:
        p += F.pile_briques((0.0, 0.62), 2, 3, (5, 3), M)
        p += F.pile_briques((0.06, 0.05), 1, 2, (2,), M)
        p += F.pile_briques((2.03, 0.72), 1, 2, (3,), M)
        p += F.pile_briques((-2.0, 0.7), 2, 2, (4, 2), M)
    else:
        p += F.pile_briques((-0.75, 0.7), 2, 3, (5, 3), M)
        p += F.pile_briques((0.75, 0.72), 2, 3, (4, 5), M)
    F.finir(p, nom)


def scierie(n, nom):
    """Le mur du fond de F.scierie sur tout le lot, son auvent, et une fente par lame."""
    M = F.matieres()
    w, y = 2.37, 0.9
    xs = (-1.18, 1.18) if n == 2 else (-1.56, 0.0, 1.56)
    p = [F.bloc("corps", (-w, w), (y, y + 0.22), (-0.12, 1.62), M["argile"], rond=0.055, seg=2, fruit=0.015),
         F.bloc("boudin", (-w - 0.055, w + 0.055), (y - 0.05, y + 0.27), (1.55, 1.78), M["argile"], rond=0.08, seg=3, cuts=3)]
    p += F.poutres(-w + 0.2, w - 0.2, y, 1.42, 11, M["bois"], 0.064)
    z0, z1, y0, y1 = 1.27, 0.92, y + 0.03, -0.24
    pente = math.atan2(z0 - z1, y0 - y1)
    long = math.hypot(z0 - z1, y0 - y1)
    a = w - 0.2
    nb = 23
    for q in range(nb):
        x = -a + 2 * a * (q + 0.5) / nb
        d = 0.035 * math.sin(q * 2.3)
        ob = T.box("planche", (x, (y0 + y1) / 2 - d / 2, (z0 + z1) / 2 + 0.006 * math.sin(q * 4.1)), (2 * a / nb - 0.006, long + d, 0.045), M["bois"])
        ob.rotation_euler = (pente, 0, 0.012 * math.sin(q * 3.7))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        T.bevel(ob, 0.012, 1, 50.0)
        T.apply_all(ob)
        p.append(ob)
    yp = y1 + 0.13
    p.append(T.beam("poutre", (-a - 0.01, yp, 0.9), (a + 0.01, yp, 0.9), 0.075, M["bois"]))
    poteaux = [-a + 0.12, a - 0.12] + [(u + v) / 2 for u, v in zip(xs, xs[1:])]
    for x in poteaux:
        p.append(T.beam("poteau", (x, yp, -0.05), (x, yp, 0.88), 0.095, M["bois"]))
    f = F.SCIE_Y
    for x in xs:
        for s in (-1, 1):
            p.append(F.planche((x - 0.62, x + 0.62), (f + s * 0.085 - 0.05, f + s * 0.085 + 0.05), (-0.03, 0.05), M, "bois"))
        p.append(F.planche((x - 0.6, x + 0.6), (f - 0.04, f + 0.04), (-0.03, 0.012), M, "suie", rond=0))
    # Les grumes attendent sous l'auvent, entre les lames ; à deux lames, les planches sortent aux deux bouts.
    for u, v in zip(xs, xs[1:]):
        m = (u + v) / 2
        r = 0.088
        for rang in range(2):
            for q in range(2 - rang):
                yy = 0.36 + (q - (1 - rang) / 2) * r * 2.04
                p.append(F.rondin((m - 0.46, yy, r * 0.94 + rang * r * 1.74), (m + 0.46, yy, r * 0.94 + rang * r * 1.74), r, M))
    p.append(B.crete([(0, (-w - 0.045, w + 0.045), y + 0.04, y + 0.18)], 1.78, M["argile"], 0.25, 0.22, graine=4))
    F.finir(p, nom)


def grue(nom):
    """La grue de la carrière sans la fosse ni ce qui bouge (flèche, corde, bloc : le jeu les a déjà)."""
    C.STEP_H, C.LEDGE, C.STEPS, C.DEPTH = F.GRADIN, F.MARCHE, 3, F.GRADIN * 3
    M = F.matieres()
    G = {"wood": M["bois"], "plank_light": M["bois"], "rope": M["bois"], "iron": M["suie"], "stone": M["argile"],
         "marble": M["ivoire"], "marble2": M["ivoire"], "torch": T.material("torch", "#ffb15a", grain=0.0, ao_min=1.0)}
    bouge = ("fleche", "hauban", "poulie", "corde", "bloc_leve", "crochet")
    fixes = []
    for o in C.crane(G):
        if o.name.split(".")[0] in bouge:
            bpy.data.objects.remove(o, do_unlink=True)
        else:
            fixes.append(o)
    F.finir(fixes, nom)


TOUS = {
    "cours-briques": lambda: cours("cour_briqueterie", cour_briques),
    "cours-bois": lambda: cours("cour_scierie", cour_bois),
    "cours-marbre": lambda: cours("cour_carriere", cour_marbre),
    "briqueterie-2": lambda: briqueterie(2, "niveaux-briqueterie-2"),
    "briqueterie-3": lambda: briqueterie(3, "niveaux-briqueterie-3"),
    "scierie-2": lambda: scierie(2, "niveaux-scierie-2"),
    "scierie-3": lambda: scierie(3, "niveaux-scierie-3"),
    "grue": lambda: grue("niveaux-grue"),
}

if __name__ == "__main__":
    for cle, f in TOUS.items():
        if not ONLY or cle in ONLY:
            T.reset()
            F._graine[0] = 0.0
            F._vitre[0] = 0
            T.bevel = B._biseau_net
            f()
            print("[niveaux] fait :", cle)
