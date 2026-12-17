"""L'échelle des logements, en prototypes (Steven, 16 décembre) : du cabanon mal fichu au grand domaine, pour que le
temps de blocage se voie dans la cité.

Mêmes pièces et mêmes teintes que la famille (famille.py) et sa couche émaillée (babylone.py), plus deux choses :
  - en bas de l'échelle, des matières pauvres (roseau, planches grises, torchis) et rien de droit ;
  - en haut, du vert et des fleurs : le jardin est la récompense.
Rien n'est branché : on cuit dans une copie du jeu.
  blender -b --factory-startup -P tools/blender/logis.py -- --out <copie>/models [--only cabanon-a,domaine] [--samples 24]
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import babylone as B  # noqa: E402
import famille as F  # noqa: E402
import famille_variantes as V  # noqa: E402
import models as T  # noqa: E402

ONLY = [n for n in T.arg("--only", "").split(",") if n]
T.BAKE_DIR = os.path.join(os.path.dirname(T.BAKE_DIR), "logis")
TEX = T.TEX


def matieres():
    M = F.matieres()
    f = F.matiere
    M.update({
        "roseau": f("roseau", "#a8935f", grain=0.12, scale=9.0, ao=0.35),
        "paille": f("paille", "#bda066", grain=0.14, scale=8.0, ao=0.4),
        "paille2": f("paille2", "#9a8353", grain=0.14, scale=8.0, ao=0.4),
        "vieux": f("vieux", "#84725c", grain=0.14, scale=9.0, ao=0.35),
        "vieux2": f("vieux2", "#6d5c49", grain=0.14, scale=9.0, ao=0.35),
        "torchis": f("torchis", "#a97f57", grain=0.13, scale=4.0, ao=0.5, pied=0.4),
        "haillon": f("haillon", "#a89a80", grain=0.08, scale=6.0, ao=0.35),
        "herbe": f("herbe", "#a3b26c", grain=0.07, scale=5.0, ao=0.25, ao_min=0.6, pied=0.001),
        "vert": f("vert", "#93aa62", grain=0.09, scale=5.0, ao=0.3, ao_min=0.5, pied=0.001),
        "vert2": f("vert2", "#7d985a", grain=0.09, scale=5.0, ao=0.3, ao_min=0.5, pied=0.001),
        "rose": f("rose", "#cf8f92", grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "creme": f("creme", "#ecdfc0", grain=0.03, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "lilas": f("lilas", "#a897bd", grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
    })
    M["lapis"] = B.emaille("lapis", 0.08)
    return M


# --- Les plantes -------------------------------------------------------------------------------------

def boule(c, r, mat, subdiv=2, plat=1.0, bosses=0.16):
    """Une motte de feuillage : une boule bosselée, un peu aplatie."""
    F._graine[0] += 3.7
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    g = Vector((F._graine[0], 0, 0))
    for v in bm.verts:
        k = 1.0 + bosses * 2.2 * noise.noise(v.co * 2.1 + g)
        v.co = Vector((v.co.x * r * k, v.co.y * r * k, v.co.z * r * k * plat)) + Vector(c)
    ob = T.new_object("feuillage", bm)
    ob.data.materials.append(mat)
    return ob


def fleurs(c, r, mat, n=7, taille=0.04, rnd=None):
    """Des fleurs semées sur une motte de rayon r centrée en c."""
    rnd = rnd or random.Random(int(c[0] * 971 + c[1] * 577))
    out = []
    for _ in range(n):
        a, h = rnd.uniform(0, math.tau), rnd.uniform(0.15, 0.95)
        q = math.sqrt(1 - h * h)
        p = (c[0] + r * q * math.cos(a), c[1] + r * q * math.sin(a), c[2] + r * h)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=taille * rnd.uniform(0.8, 1.25))
        bmesh.ops.translate(bm, verts=bm.verts, vec=p)
        ob = T.new_object("fleur", bm)
        ob.data.materials.append(mat)
        out.append(ob)
    return out


def massif(x, y, M, couleurs=("rose", "creme"), z=0.0, pas=0.34, r=0.17, bord="ivoire"):
    """Une plate-bande : sa bordure, sa terre, des mottes fleuries serrées."""
    p = [F.bloc("bordure", x, y, (z - 0.05, z + 0.09), M[bord], rond=0.02, seg=1, cuts=0, amp=0),
         F.bloc("terre", (x[0] + 0.04, x[1] - 0.04), (y[0] + 0.04, y[1] - 0.04), (z, z + 0.105), M["terre"], rond=0, cuts=0, amp=0)]
    long_x = x[1] - x[0] >= y[1] - y[0]
    a, b = (x if long_x else y)
    m = sum(y if long_x else x) / 2
    n = max(round((b - a - 0.1) / pas), 1)
    rnd = random.Random(int(x[0] * 131 + y[0] * 17))
    for k in range(n):
        u = a + (b - a) * (k + 0.5) / n
        q = r * rnd.uniform(0.85, 1.15)
        c = (u, m, z + 0.13) if long_x else (m, u, z + 0.13)
        p.append(boule(c, q, M["vert" if k % 2 else "vert2"], plat=0.85))
        if k % 3 != 2:
            p += fleurs(c, q * 1.02, M[couleurs[k % len(couleurs)]], 6, rnd=rnd)
    return p


def arbre(c, h, r, M, fruits=None):
    """Un arbre rond : un tronc, trois mottes de feuillage."""
    x, y, z = c
    p = [F.rondin((x, y, z - 0.03), (x + 0.03, y + 0.01, z + h), 0.05, M, 7)]
    t = z + h + r * 0.45
    p.append(boule((x, y, t), r, M["vert2"], plat=0.86))
    p.append(boule((x + r * 0.55, y - r * 0.3, t - r * 0.2), r * 0.66, M["vert"], plat=0.9))
    p.append(boule((x - r * 0.5, y - r * 0.35, t + r * 0.12), r * 0.6, M["vert"], plat=0.9))
    if fruits:
        p += fleurs((x, y - r * 0.15, t - r * 0.05), r * 1.02, M[fruits], 10, 0.045)
    return p


def cypres(c, h, r, M):
    prof = [(r * 0.35, c[2]), (r * 0.85, c[2] + h * 0.16), (r, c[2] + h * 0.34), (r * 0.8, c[2] + h * 0.6), (r * 0.42, c[2] + h * 0.84), (0.0, c[2] + h)]
    return F.tourne("cypres", prof, (c[0], c[1]), M["vert2"], 9)


def cascade(a, b, z, chute, dehors, M, n=8, r=0.13, couleur="rose", graine=1):
    """Des plantes qui débordent d'un toit : de a à b le long du bord (x, y), elles tombent du côté `dehors`."""
    rnd = random.Random(graine)
    p = []
    for k in range(n):
        u = (k + 0.5 + rnd.uniform(-0.25, 0.25)) / n
        x, y = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
        long = chute * rnd.uniform(0.45, 1.0)
        m = max(int(long / (r * 1.15)), 1)
        p.append(boule((x, y, z + r * 0.3), r * 1.1, M["vert" if k % 2 else "vert2"], plat=0.8))
        for i in range(m):
            q = r * (1.0 - 0.5 * (i + 1) / (m + 1))
            p.append(boule((x + dehors[0] * 0.13 + rnd.uniform(-0.03, 0.03), y + dehors[1] * 0.13, z - r * 0.2 - i * r * 1.1), q,
                           M["vert2" if (i + k) % 2 else "vert"], subdiv=1, plat=1.15))
        if couleur and k % 2 == 0:
            p += fleurs((x + dehors[0] * 0.08, y + dehors[1] * 0.08, z - r * 0.3), r * 1.2, M[couleur], 4, 0.034, rnd)
    return p


def pelouse(x, y, M, z=0.035):
    return F.bloc("pelouse", x, y, (-0.05, z), M["herbe"], rond=0.02, seg=1, cuts=2, amp=0.004)


def allee(x, y, M, pas=0.34, mat="ivoire", z=0.05):
    """Une allée de dalles, en rangs le long de son grand côté."""
    out = []
    long_x = x[1] - x[0] >= y[1] - y[0]
    a, b = (x if long_x else y)
    n = max(round((b - a) / pas), 1)
    for k in range(n):
        u0, u1 = a + (b - a) * k / n + 0.012, a + (b - a) * (k + 1) / n - 0.012
        xx, yy = ((u0, u1), y) if long_x else (x, (u0, u1))
        out.append(F.planche(xx, yy, (-0.04, z + 0.004 * math.sin(k * 2.1)), M, mat, 0.0, rond=0.012))
    return out


def muret(x, y0, y1, xo, ouverture, haut, M, mat, rond=0.045, bas=-0.08, deb=0.0):
    """F.cour, avec l'ouverture où l'on veut (xo)."""
    x = (x[0] - deb, x[1] + deb)
    y1 -= deb
    g = ouverture / 2 - deb
    e = F.MUR + 2 * deb
    a = [(x[0], y0), (x[0], y1), (xo - g, y1), (xo - g, y1 + e), (x[0] + e, y1 + e), (x[0] + e, y0)]
    b = [(x[1], y0), (x[1] - e, y0), (x[1] - e, y1 + e), (xo + g, y1 + e), (xo + g, y1), (x[1], y1)]
    return [F.prisme("muret", q, (bas, haut), M[mat], rond, *((1, 1) if deb else (2, 1))) for q in (a, b)]


def jarre(c, M, k=1.0, mat="argile"):
    return F.tourne("jarre", [(r * k, c[2] + z * k) for r, z in ((0.05, -0.03), (0.11, 0.05), (0.14, 0.16), (0.11, 0.27), (0.065, 0.32), (0.085, 0.36), (0.06, 0.36), (0.045, 0.3))],
                    c[:2], M[mat], 12)


# --- 1. Les cabanons : ce qu'on bâtit en dix minutes --------------------------------------------------

def _lames(a, b, h, M, mats, larg, rnd, trous=0.0, ep=0.035, penche=2.5):
    """Des lames debout de a à b (x, y), inégales, un peu de travers ; trous : la part qui manque."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d = b - a
    n = max(round(d.length / larg), 1)
    ang = math.atan2(d.y, d.x)
    out = []
    for k in range(n):
        if rnd.random() < trous:
            continue
        c = a + d * ((k + 0.5) / n)
        hh = (h[0] + (h[1] - h[0]) * (k + 0.5) / n) * rnd.uniform(0.93, 1.04)
        ob = F.planche((-larg * 0.47, larg * 0.47), (-ep / 2, ep / 2), (-0.06, hh), M, rnd.choice(mats), 0.0, rond=0)
        ob.data.transform(Matrix.Translation(c) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Rotation(math.radians(rnd.uniform(-penche, penche)), 4, "Y") @ ob.matrix_world)
        ob.matrix_world = Matrix.Identity(4)
        out.append(ob)
    return out


def _chaume(x, ridge, egout, zr, ze, M, rnd, rangs=4, larg=0.075, mats=("paille", "paille2", "paille")):
    """Un pan de toit en paille : des rangs de lanières qui se recouvrent, de la faîtière (y, zr) à l'égout (y, ze)."""
    out = []
    n = round((x[1] - x[0]) / larg)
    sens = 1 if egout > ridge else -1
    pente = math.atan2(zr - ze, abs(egout - ridge))
    long = math.hypot(zr - ze, egout - ridge) / rangs * 1.45
    for r in range(rangs):
        t = (r + 0.42) / rangs
        for k in range(n):
            xx = x[0] + (x[1] - x[0]) * (k + 0.5) / n + rnd.uniform(-0.02, 0.02)
            L = long * rnd.uniform(0.75, 1.35)
            ob = T.box("planche", (0, 0, 0), (larg * 1.12, L, 0.035), M[rnd.choice(mats)])
            m = Matrix.Translation((xx, ridge + (egout - ridge) * t, zr + (ze - zr) * t + 0.035 - 0.012 * r + rnd.uniform(-0.02, 0.02))) \
                @ Matrix.Rotation(-sens * pente, 4, "X") @ Matrix.Rotation(math.radians(rnd.uniform(-9, 9)), 4, "Z")
            ob.data.transform(m @ ob.matrix_world)
            ob.matrix_world = Matrix.Identity(4)
            out.append(ob)
    return out


def _noir(x, y, z, M):
    """Le dedans, sombre : il se voit entre les planches."""
    return F.bloc("dedans", x, y, z, M["door"], rond=0, cuts=0, amp=0)


def cabanon_a():
    """La hutte de roseaux : quatre perches tordues, des nattes, un toit de paille qui s'affaisse."""
    M = matieres()
    r = random.Random(4)
    x, y, h = (-0.74, 0.7), (-0.32, 0.86), 0.86
    p = [_noir((x[0] + 0.05, x[1] - 0.05), (y[0] + 0.05, y[1] - 0.05), (-0.05, h - 0.02), M)]
    roseau = ("roseau", "paille2", "roseau")
    p += _lames((x[0], y[0]), (-0.2, y[0]), (h, h), M, roseau, 0.085, r)
    p += _lames((0.22, y[0]), (x[1], y[0]), (h, h), M, roseau, 0.085, r)
    for s in x:
        p += _lames((s, y[0]), (s, y[1]), (h, h), M, roseau, 0.085, r)
    p += _lames((x[0], y[1]), (x[1], y[1]), (h, h), M, roseau, 0.09, r)
    for z in (0.3, 0.68):
        p += [F.rondin((x[0] - 0.08, y[0] - 0.03, z), (-0.17, y[0] - 0.03, z + 0.03), 0.022, M, 6), F.rondin((0.2, y[0] - 0.03, z - 0.02), (x[1] + 0.07, y[0] - 0.03, z), 0.022, M, 6)]
        for s in (x[0] - 0.03, x[1] + 0.03):
            p.append(F.rondin((s, y[0] - 0.07, z), (s, y[1] + 0.05, z + 0.02), 0.022, M, 6))
    for k, (a, b) in enumerate(((x[0], y[0]), (x[1], y[0]), (x[0], y[1]), (x[1], y[1]))):
        p.append(F.rondin((a, b, -0.06), (a * 1.08 + 0.03 * math.sin(k * 3), b * 1.03, h + 0.16 + 0.07 * (k % 2)), 0.04, M, 7))
    ym = sum(y) / 2
    p += _chaume((x[0] - 0.16, x[1] + 0.16), ym, y[0] - 0.24, 1.32, 0.8, M, r)
    p += _chaume((x[0] - 0.16, x[1] + 0.16), ym, y[1] + 0.2, 1.32, 0.84, M, r)
    p.append(F.rondin((x[0] - 0.26, ym, 1.37), (x[1] + 0.24, ym + 0.03, 1.33), 0.045, M, 7))
    for s in (x[0] + 0.1, 0.0, x[1] - 0.1):
        p += [F.rondin((s, ym - 0.2, 1.24), (s + 0.04, ym + 0.14, 1.5), 0.018, M, 5), F.rondin((s + 0.05, ym + 0.2, 1.24), (s, ym - 0.14, 1.5), 0.018, M, 5)]
    M2 = dict(M, toile=M["haillon"])
    p.append(F.loque(((-0.22, y[0] - 0.05, 0.84), (0.24, y[0] - 0.05, 0.86)), ((-0.2, y[0] - 0.1, 0.2), (0.1, y[0] - 0.12, 0.28)), M2, creux=0.0, plis=0.03))
    p += _bazar(M, (0.62, -0.72), foyer=(-0.42, -0.78))
    F.finir(p, "logis-cabanon-a")


def _bazar(M, c, foyer=None):
    """Ce qui traîne devant : une jarre, des fagots, un foyer de pierres."""
    p = [jarre((c[0], c[1], 0.0), M, 0.8, "torchis")]
    for k, (dx, dy, t, l) in enumerate(((-0.34, 0.0, 20, 0.36), (-0.3, 0.1, 34, 0.3), (-0.38, -0.1, 8, 0.34), (-0.3, 0.03, 60, 0.28))):
        u = Vector((math.cos(math.radians(t)), math.sin(math.radians(t)), 0)) * l / 2
        z = 0.028 + 0.04 * (k == 3)
        p.append(F.rondin((c[0] + dx - u.x, c[1] + dy - u.y, z), (c[0] + dx + u.x, c[1] + dy + u.y, z + 0.01), 0.02, M, 5))
    if foyer:
        for k in range(7):
            a = math.tau * k / 7
            p.append(boule((foyer[0] + 0.17 * math.cos(a), foyer[1] + 0.17 * math.sin(a), 0.03), 0.055, M["vieux"], subdiv=1, plat=0.8))
        p.append(F.tourne("braise", [(0.13, 0.03), (0.0, 0.05)], foyer, M["suie"], 9))
        p += [F.rondin((foyer[0] - 0.1, foyer[1] - 0.04, 0.05), (foyer[0] + 0.1, foyer[1] + 0.05, 0.09), 0.022, M, 5),
              F.rondin((foyer[0] - 0.05, foyer[1] + 0.1, 0.05), (foyer[0] + 0.04, foyer[1] - 0.1, 0.1), 0.022, M, 5)]
    return p


def cabanon_b():
    """La cabane de planches : des lames récupérées, un toit en pente tenu par des pierres, un étai."""
    M = matieres()
    r = random.Random(9)
    x, y = (-0.8, 0.72), (-0.3, 0.84)
    hf, hb = 1.18, 0.86
    vieux = ("vieux", "vieux2", "vieux", "bois")
    p = [_noir((x[0] + 0.05, x[1] - 0.05), (y[0] + 0.05, y[1] - 0.05), (-0.05, hb - 0.03), M)]
    p += _lames((x[0], y[0]), (-0.42, y[0]), (hf, hf), M, vieux, 0.15, r)
    p += _lames((0.0, y[0]), (x[1], y[0]), (hf, hf), M, vieux, 0.15, r, 0.12)
    for s in x:
        p += _lames((s, y[0]), (s, y[1]), (hf, hb), M, vieux, 0.15, r, 0.1)
    p += _lames((x[0], y[1]), (x[1], y[1]), (hb, hb), M, vieux, 0.16, r)
    # La porte, une planche de guingois.
    porte = F.planche((-0.2, 0.2), (-0.02, 0.02), (0.0, 0.98), M, "bois", 0.0, rond=0.01)
    p += F.bouger([porte], (0, 4, -16), (-0.2, y[0] - 0.07, 0.02))
    for z, t in ((0.28, 5), (0.74, -7)):
        b = F.planche((-0.34, 0.34), (-0.015, 0.015), (-0.05, 0.05), M, "vieux2", 0.0, rond=0)
        p += F.bouger([b], (0, t, 0), (0.38, y[0] - 0.035, z))
    # Le toit : des planches en travers, un trou bouché d'une toile, trois pierres.
    n = 7
    pente = math.atan2(hf - hb, y[1] - y[0])
    for k in range(n):
        v = (k + 0.5) / n
        yy = y[0] - 0.16 + (y[1] - y[0] + 0.28) * v
        zz = hf + 0.06 - (hf - hb) * v
        ob = T.box("planche", (0, 0, 0), ((x[1] - x[0]) + 0.26 + r.uniform(-0.1, 0.12), 0.2, 0.035), M[r.choice(vieux)])
        ob.data.transform(Matrix.Translation(((x[0] + x[1]) / 2 + r.uniform(-0.05, 0.05), yy, zz + 0.012 * (k % 2))) @ Matrix.Rotation(-pente, 4, "X") @ Matrix.Rotation(math.radians(r.uniform(-2, 2)), 4, "Z") @ ob.matrix_world)
        ob.matrix_world = Matrix.Identity(4)
        p.append(ob)
    M2 = dict(M, toile=M["haillon"])
    p.append(F.loque(((0.0, 0.62, 1.0), (0.66, 0.5, 1.03)), ((0.04, -0.06, 1.2), (0.7, -0.14, 1.22)), M2, creux=0.0, plis=0.02))
    for c, e in (((-0.5, 0.0, 1.15), 0.1), ((0.35, 0.34, 1.1), 0.09), ((-0.3, 0.6, 0.99), 0.085)):
        p.append(boule(c, e, M["vieux"], subdiv=1, plat=0.7))
    p.append(F.rondin((x[1] + 0.36, 0.2, -0.05), (x[1] + 0.02, 0.28, 0.92), 0.035, M, 6))
    # Un bout de palissade qui penche, une caisse.
    for k in range(4):
        p.append(F.bouger([F.planche((-0.055, 0.055), (-0.018, 0.018), (-0.06, 0.42 - 0.05 * (k % 2)), M, vieux[k], 0.0, rond=0)], (6, 5 - 3 * k, 0), (-0.95 + 0.17 * k, -0.86, 0))[0])
    p.append(F.rondin((-1.05, -0.83, 0.22), (-0.36, -0.83, 0.27), 0.02, M, 5))
    p += _bazar(M, (0.6, -0.74))
    F.finir(p, "logis-cabanon-b")


def cabanon_c():
    """L'abri de torchis : des murs jamais finis, la paille posée sur trois perches, un coin à ciel ouvert."""
    M = matieres()
    M2 = dict(M, argile=M["torchis"])
    r = random.Random(2)
    x, y, e = (-0.78, 0.74), (-0.28, 0.9), 0.16
    mur = F.mur_casse([(0.2, y[0], 0.78), (0.5, y[0], 0.72), (x[1], y[0], 0.5), (x[1], 0.1, 0.44), (x[1], 0.5, 0.78), (x[1], y[1], 0.92),
                       (0.2, y[1], 0.96), (-0.4, y[1], 1.0), (x[0], y[1], 0.98), (x[0], 0.4, 1.0), (x[0], y[0], 0.96), (-0.45, y[0], 0.98), (-0.2, y[0], 0.95)],
                      e, "argile", M2)
    F.percer(mur, 0.45, 0.42, 0.2, 0.22, 0, (x[0], x[0] + e), M2, "argile")
    p = [F.arrondir(mur)]
    p.append(F.bloc("sol", (x[0] + 0.1, x[1] - 0.1), (y[0] + 0.1, y[1] - 0.1), (-0.06, 0.03), M["terre"], rond=0, cuts=0, amp=0))
    # Des briques crues à nu là où l'enduit est tombé.
    for k, (xx, z) in enumerate(((-0.66, 0.2), (-0.5, 0.2), (-0.58, 0.3), (0.42, 0.14), (0.56, 0.14), (0.49, 0.24))):
        p.append(F.planche((xx - 0.07, xx + 0.07), (y[0] - 0.025, y[0] + 0.05), (z, z + 0.085), M, "brique_unie", 0.0, rond=0.008))
    for k, yy in enumerate((-0.22, 0.28, 0.78)):
        p.append(F.rondin((x[0] - 0.2, yy, 1.04 + 0.02 * k), (0.42 + 0.14 * (k % 2), yy + 0.04, 0.99), 0.038, M, 7))
    p += _chaume((x[0] - 0.14, 0.34), 0.95, y[0] - 0.22, 1.14, 1.0, M, r, rangs=5, larg=0.08)
    M3 = dict(M, toile=M["haillon"])
    p.append(F.loque(((0.2, 0.9, 1.06), (0.2, 0.2, 1.04)), ((0.78, 0.86, 0.9), (0.7, 0.3, 0.76)), M3, creux=0.1, plis=0.03))
    p += F.gravats([(0.5, -0.5, 0.8), (0.72, -0.42), (0.9, 0.0, 0.7), (0.62, -0.66, 0.6)], M2, "argile", 0.13)
    p += _bazar(M, (-0.5, -0.78), foyer=(0.3, -0.86))
    F.finir(p, "logis-cabanon-c")


# --- 4. La villa et son jardin ------------------------------------------------------------------------

def _creneaux_bas(x, y, z, M, mat, graine):
    return B.creneaux(x, y, z, M[mat], 0.24, 0.21, 0.11, k=1.1, graine=graine)


def villa():
    """La villa à jardin : l'étage et son aile basse autour d'une pelouse, un bassin, des fleurs, une treille."""
    M = matieres()
    o = 0.018
    L = M["lapis"]
    X, Y, H = (-2.2, 0.62), (0.4, 2.22), 2.6          # le corps à étage
    W, Z, HW = (0.5, 2.2), (-0.12, 2.16), 1.5         # l'aile basse
    f, g = Y[0], Z[0]
    corps = F.bloc("corps", X, Y, (1.1, H - F.BORD * F.VK), M["argile"], rond=0.06, fruit=0.01)
    bas = F.bloc("bas", (X[0] - o, X[1] + o), (f - o, Y[1] + o), (-0.12, 1.13), M["brique"], rond=0.035, amp=0.008)
    for x in (-1.72, -0.8, 0.12):
        F.fenetre(corps, x, 1.5, (f, -1), 1, larg=0.26, haut=0.46, cintre=True, M=M)
    for x in (-1.66, 0.1):
        F.fenetre(bas, x, 0.4, (f - o, -1), 1, larg=0.26, haut=0.36, cintre=True, M=M)
    for y in (0.95, 1.7):
        F.fenetre(corps, y, 1.5, (X[0], -1), 0, larg=0.24, haut=0.42, cintre=True, M=M)
    p = [corps, F.sans_dessus(bas), F.bandeau(X, Y, (1.06, 1.22), L, o=0.075, rond=0.062)]
    p += F.toit(X, Y, H, M, creux=0.14, k=F.VK)
    p += F.poutres(X[0] + 0.3, X[1] - 0.3, f, H - (F.BORD + F.CORNICHE) * F.VK - 0.095, 6, M["bois"], F.VPOUTRE)
    p.append(B.creneaux(X, Y, H, M["argile"], 0.31, 0.29, 0.15, k=F.VK, graine=3))
    p += F.porte(-0.8, f - o, M, cadre="lapis")
    # L'aile : deux arcades ouvertes sur le jardin, une terrasse et sa treille.
    aile = F.bloc("corps", W, Z, (-0.12, HW - F.BORD * 1.1), M["argile"], rond=0.06, fruit=0.01)
    for x in (0.95, 1.74):
        T.cut(aile, F.profil("c_arc", F.arche(x, -0.2, 0.52, 1.12, True, 10), 1, g - 0.3, g + 0.3, M["door"]))
        p.append(F.encadre(x, -0.05, 0.52, 0.97, g, L, e=0.06, out=0.04))
    for y in (0.6, 1.4):
        F.fenetre(aile, y, 0.62, (W[1], 1), 0, larg=0.22, haut=0.36, cintre=True, M=M)
    p.append(aile)
    p += F.toit(W, Z, HW, M, k=1.1)
    p.append(_creneaux_bas(W, Z, HW, M, "argile", 5))
    z = HW - 0.11
    tx, ty = (0.86, 1.92), (0.35, 1.75)
    for x in tx:
        for y in (ty[0], sum(ty) / 2, ty[1]):
            p.append(F.perche(x, y, z - 0.05, z + 0.78, M, 0.03))
    for k in range(5):
        y = ty[0] - 0.08 + (ty[1] - ty[0] + 0.16) * k / 4
        p.append(F.rondin((tx[0] - 0.14, y, z + 0.79), (tx[1] + 0.14, y, z + 0.79), 0.026, M, 6))
    rnd = random.Random(8)
    for k in range(11):
        p.append(boule((tx[0] + (tx[1] - tx[0]) * rnd.random(), ty[0] + (ty[1] - ty[0]) * (k + 0.5) / 11, z + 0.84), rnd.uniform(0.13, 0.2), M["vert" if k % 2 else "vert2"], plat=0.6))
        if k % 2:
            p += fleurs((tx[0] + 0.5, ty[0] + (ty[1] - ty[0]) * (k + 0.5) / 11, z + 0.86), 0.34, M["lilas"], 4, 0.04, rnd)
    # Le jardin.
    E = (-2.24, 2.24)
    yc = -2.2
    p += muret(E, f + 0.06, yc, -0.8, 0.66, F.VMURET - 0.06, M, "brique", rond=0.03)
    p += muret(E, f + 0.06, yc, -0.8, 0.66, F.VMURET, M, "argile", bas=F.VMURET - 0.11, deb=0.025)
    for x in (-1.22, -0.38):
        p.append(F.bloc("pilier", (x - 0.12, x + 0.12), (yc - 0.05, yc + 0.21), (-0.08, 0.84), M["argile"], rond=0.03, seg=2, cuts=1, amp=0.004))
        p.append(F.bloc("chapeau", (x - 0.15, x + 0.15), (yc - 0.08, yc + 0.24), (0.8, 0.9), L, rond=0.02, seg=1, cuts=0, amp=0))
    p.append(pelouse((E[0] + 0.12, E[1] - 0.12), (yc + 0.12, f + 0.04), M))
    p += allee((-1.0, -0.6), (yc + 0.02, f - 0.1), M)
    p += allee((-0.6, 2.0), (-0.52, -0.22), M)
    p.append(F.bassin((0.05, 1.55), (-1.62, -0.78), M))
    p += massif((-2.06, -1.72), (-2.02, 0.2), M, ("rose", "creme", "lilas"))
    p += massif((-0.1, 2.06), (-2.06, -1.76), M, ("creme", "rose"))
    p += arbre((-1.36, -1.5, 0.03), 0.5, 0.36, M)
    p += cascade((-2.12, f - 0.02), (-1.2, f - 0.02), H - 0.32, 1.25, (0, -1), M, n=6, r=0.14, couleur="rose", graine=4)
    p += cascade((W[0] + 0.15, g - 0.02), (W[1] - 0.1, g - 0.02), HW - 0.1, 0.4, (0, -1), M, n=7, r=0.1, couleur="creme", graine=6)
    p += [jarre((-1.12, f - 0.2, 0.03), M, 0.9), jarre((-0.46, f - 0.2, 0.03), M, 0.8)]
    F.finir(p, "logis-villa")


# --- 5. Le palais suspendu ----------------------------------------------------------------------------

def palais():
    """Le palais suspendu : cinq arcs lapis, une terrasse plantée dont les fleurs débordent, l'étage aux lions, le dôme."""
    M = matieres()
    iv, L = M["ivoire"], M["lapis"]
    X, Y, H = (-2.28, 2.28), (-0.75, 2.26), 1.62
    f = Y[0]
    k = 1.3
    corps = F.bloc("corps", X, Y, (-0.12, H - F.BORD * k), iv, rond=0.06, fruit=0.008)
    p = []
    for x in (-1.72, -0.88, 0.0, 0.88, 1.72):
        w, h = (0.62, 1.1) if x == 0 else (0.54, 0.96)
        T.cut(corps, F.profil("c_niche", F.arche(x, -0.2, w, h + 0.2, True, 10), 1, f - 0.3, f + 0.22, iv))
        p.append(F.encadre(x, -0.05, w, h + 0.05, f, L, e=0.08, out=0.05))
        if x:
            F.fenetre(corps, x, 0.36, (f + 0.22, -1), 1, larg=0.24, haut=0.36, creux=0.07, cintre=True, M=M)
    for s in X:
        for y in (0.1, 1.0, 1.8):
            F.fenetre(corps, y, 0.6, (s, s), 0, larg=0.24, haut=0.42, cintre=True, M=M)
    p = [corps] + p
    p += F.porte_arc(0.0, f + 0.22, 0.56, 1.06, M)
    p += F.toit(X, Y, H, M, mur="ivoire", sol="toit_ivoire", creux=0.14, k=k)
    p.append(B.creneaux(X, Y, H, iv, 0.29, 0.25, 0.13, k=k, graine=2))
    # L'étage : la frise de lions, en retrait.
    z = H - 0.14
    U, W, HU = (-1.36, 1.36), (0.62, 2.1), 3.0
    haut = F.bloc("corps", U, W, (z - 0.05, HU - F.BORD * k), iv, rond=0.05, fruit=0.008)
    for x in (-0.9, 0.0, 0.9):
        F.fenetre(haut, x, z + 0.1, (W[0], -1), 1, larg=0.28 if x else 0.36, haut=0.6 if x else 0.72, cintre=True, M=M)
    for s in U:
        F.fenetre(haut, 1.3, z + 0.16, (s, s), 0, larg=0.26, haut=0.5, cintre=True, M=M)
    E = B.emaux(lions=(0.91, 0.44, z + 0.93, 1.35))
    B._peindre(haut, (z + 0.76, z + 1.1), E["frise"], "ivoire")
    p.append(haut)
    p += [F.bandeau(U, W, (z + 0.72, z + 0.78), iv, o=0.035, rond=0.025), F.bandeau(U, W, (z + 1.08, z + 1.14), iv, o=0.035, rond=0.025)]
    p += F.toit(U, W, HU, M, mur="ivoire", sol="toit_ivoire", creux=0.14, k=k)
    p.append(B.creneaux(U, W, HU, iv, 0.29, 0.25, 0.13, k=k, graine=7))
    p += V._coupole((0.0, 1.36), 0.5, HU - 0.14, M)
    # La terrasse plantée : des arbres aux angles, des fleurs qui débordent entre les arcs.
    for x in (-1.82, 1.82):
        p += arbre((x, 0.05, z), 0.34, 0.33, M, "creme")
        p += arbre((x, 1.3, z), 0.36, 0.34, M)
    p += massif((-1.5, -0.45), (-0.42, -0.12), M, ("rose", "lilas"), z=z)
    p += massif((0.45, 1.5), (-0.42, -0.12), M, ("lilas", "rose"), z=z)
    p += cascade((-2.2, f - 0.02), (-0.5, f - 0.02), H - 0.12, 0.85, (0, -1), M, n=8, r=0.13, couleur="rose", graine=11)
    p += cascade((0.5, f - 0.02), (2.2, f - 0.02), H - 0.12, 0.85, (0, -1), M, n=8, r=0.13, couleur="rose", graine=12)
    for s in (-1, 1):
        p += cascade((s * 2.3, -0.5), (s * 2.3, 2.0), H - 0.12, 0.7, (s, 0), M, n=8, r=0.12, couleur="creme", graine=13 + s)
    # La cour : des marches, deux miroirs d'eau, des pelouses.
    yc = -2.26
    G = (-2.3, 2.3)
    p += muret(G, f + 0.06, yc, 0.0, 0.9, 0.5, M, "ivoire", rond=0.04)
    for x in (-0.58, 0.58):
        p.append(F.bloc("pilier", (x - 0.14, x + 0.14), (yc - 0.06, yc + 0.22), (-0.08, 0.92), iv, rond=0.03, seg=2, cuts=1, amp=0.003))
        p.append(F.bloc("chapeau", (x - 0.17, x + 0.17), (yc - 0.09, yc + 0.25), (0.88, 0.99), L, rond=0.02, seg=1, cuts=0, amp=0))
        p.append(F.tourne("boule", [(0.09 * math.cos(a), 1.08 + 0.09 * math.sin(a)) for a in [-1.5 + 3.07 * q / 6 for q in range(7)]], (x, yc + 0.08), M["or"], 10))
    p.append(pelouse((G[0] + 0.12, G[1] - 0.12), (yc + 0.12, f + 0.04), M))
    p += allee((-0.36, 0.36), (yc + 0.02, f - 0.3), M)
    for q in range(2):
        p.append(F.bloc("marche", (-0.62 + 0.1 * q, 0.62 - 0.1 * q), (f - 0.34 + 0.16 * q, f + 0.1), (-0.04, 0.07 + 0.07 * q), iv, rond=0.02, seg=1, cuts=0, amp=0))
    for s in (-1, 1):
        x = sorted((s * 0.62, s * 1.72))
        p.append(F.bassin(x, (-1.72, -1.12), M))
        p += massif(sorted((s * 0.62, s * 1.75)), (-2.06, -1.82), M, ("creme", "rose"))
    F.finir(p, "logis-palais")


# --- 6. Le domaine : un îlot entier ---------------------------------------------------------------------

def _kiosque(c, M, a=0.4, h=0.95, R=0.36):
    iv = M["ivoire"]
    p = [F.bloc("socle", (c[0] - a - 0.14, c[0] + a + 0.14), (c[1] - a - 0.14, c[1] + a + 0.14), (-0.06, 0.12), iv, rond=0.025, seg=1, cuts=0, amp=0)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(F.bloc("pilier", (c[0] + sx * a - 0.065, c[0] + sx * a + 0.065), (c[1] + sy * a - 0.065, c[1] + sy * a + 0.065), (0.05, h), iv, rond=0.018, seg=1, cuts=0, amp=0))
    p.append(F.bloc("dalle", (c[0] - a - 0.14, c[0] + a + 0.14), (c[1] - a - 0.14, c[1] + a + 0.14), (h - 0.02, h + 0.12), M["lapis"], rond=0.025, seg=1, cuts=0, amp=0))
    return p + V._coupole(c, R, h + 0.09, M, drum=R + 0.06)


def domaine():
    """Le domaine : un pavillon à dôme, deux ailes à colonnade, un long bassin, des parterres, une porte d'émail."""
    M = matieres()
    iv, L = M["ivoire"], M["lapis"]
    k = 1.3
    p = []
    # Le pavillon du milieu et sa grande arche.
    X, Y, H = (-1.45, 1.45), (0.2, 2.1), 3.0
    f = Y[0]
    corps = F.bloc("corps", X, Y, (-0.12, H - F.BORD * k), iv, rond=0.06, fruit=0.008)
    T.cut(corps, F.profil("c_iwan", F.arche(0.0, -0.2, 1.06, 2.16, True, 14), 1, f - 0.3, f + 0.42, iv))
    p.append(F.encadre(0.0, -0.05, 1.06, 2.01, f, L, e=0.13, out=0.07, seg=14))
    p += F.porte_arc(0.0, f + 0.42, 0.66, 1.2, M)
    F.fenetre(corps, 0.0, 1.36, (f + 0.42, -1), 1, larg=0.34, haut=0.36, creux=0.07, cintre=True, M=M)
    for x in (-1.02, 1.02):
        F.fenetre(corps, x, 0.5, (f, -1), 1, larg=0.28, haut=0.56, cintre=True, M=M)
        F.fenetre(corps, x, 1.42, (f, -1), 1, larg=0.28, haut=0.5, cintre=True, M=M)
        p.append(F.encadre(x, 1.42, 0.28, 0.5, f + 0.01, L, e=0.05, out=0.035, appui=True, seg=6))
    E = B.emaux(lions=(0.97, 0.5, 2.3, 1.15))
    B._peindre(corps, (2.1, 2.5), E["frise"], "ivoire")
    p = [corps] + p
    p += [F.bandeau(X, Y, (2.05, 2.11), iv, o=0.035, rond=0.025), F.bandeau(X, Y, (2.49, 2.55), iv, o=0.035, rond=0.025)]
    p += F.toit(X, Y, H, M, mur="ivoire", sol="toit_ivoire", creux=0.14, k=k)
    p.append(B.creneaux(X, Y, H, iv, 0.3, 0.27, 0.14, k=k, graine=2))
    p += V._coupole((0.0, 1.15), 0.74, H - 0.14, M)
    # Les deux ailes : un mur percé, une colonnade devant, la terrasse plantée au-dessus.
    HA = 1.62
    for s in (-1, 1):
        ax = sorted((s * 1.38, s * 4.62))
        ay = (0.72, 2.06)
        aile = F.bloc("corps", ax, (ay[0] + 0.42, ay[1]), (-0.12, HA - F.BORD * k), iv, rond=0.05, fruit=0.0)
        for q in range(3):
            x = s * (2.0 + 0.96 * q)
            F.fenetre(aile, x, 0.0, (ay[0] + 0.42, -1), 1, larg=0.4, haut=0.95, cintre=True, mat="door" if q == 1 else "window", M=M)
        p.append(aile)
        p += F.toit(ax, ay, HA, M, mur="ivoire", sol="toit_ivoire", creux=0.14, k=k)
        p.append(F.bloc("linteau", (ax[0] + 0.02, ax[1] - 0.02), (ay[0] + 0.02, ay[1] - 0.2), (HA - 0.42, HA - 0.3), L, rond=0.015, seg=1, cuts=0, amp=0))
        p.append(B.creneaux(ax, ay, HA, iv, 0.29, 0.24, 0.13, k=k, graine=20 + s))
        for q in range(5):
            x = s * (1.62 + 0.72 * q)
            p.append(F.tourne("colonne", [(0.12, -0.05), (0.12, 0.06), (0.085, 0.1), (0.075, HA - 0.58), (0.12, HA - 0.48), (0.12, HA - 0.41)], (x, ay[0] + 0.13), iv, 10))
        z = HA - 0.14
        for q in range(3):
            p += arbre((s * (2.05 + 1.02 * q), 1.5, z), 0.3, 0.3, M, "creme" if q == 1 else None)
        p += cascade((ax[0] + 0.15, ay[0] - 0.02), (ax[1] - 0.15, ay[0] - 0.02), HA - 0.1, 0.5, (0, -1), M, n=11, r=0.12, couleur="rose", graine=30 + s)
        p += _kiosque((s * 4.0, -1.5), M)
    # Le jardin : pelouse, long bassin, parterres, cyprès.
    G, yc = (-4.68, 4.68), -2.2
    p.append(pelouse((G[0] + 0.1, G[1] - 0.1), (yc + 0.1, 0.9), M))
    p += allee((-0.95, 0.95), (yc + 0.05, f + 0.05), M, 0.42)
    p.append(F.bassin((-0.4, 0.4), (-1.62, -0.2), M))
    for s in (-1, 1):
        p += allee(sorted((s * 1.0, s * 4.5)), (-0.2, 0.14), M, 0.42)
        p += massif(sorted((s * 1.16, s * 3.2)), (-0.56, -0.28), M, ("rose", "creme"))
        p += massif(sorted((s * 1.16, s * 3.2)), (-2.0, -1.72), M, ("lilas", "creme"))
        for x in (1.14, 3.42):
            p.append(cypres((s * x, -1.14, 0.0), 1.1, 0.17, M))
        p += arbre((s * 2.25, -1.14, 0.03), 0.5, 0.42, M, "rose")
    # Le mur du devant et la porte d'émail.
    p += muret(G, 0.9, yc, 0.0, 1.3, 0.5, M, "ivoire", rond=0.04)
    for x in (-0.78, 0.78):
        t = F.bloc("tour", (x - 0.22, x + 0.22), (yc - 0.1, yc + 0.32), (-0.08, 1.5), M["lapis"], rond=0.02, seg=1, cuts=1, amp=0.002)
        p.append(t)
        p.append(F.bloc("bandeau", (x - 0.25, x + 0.25), (yc - 0.13, yc + 0.35), (1.46, 1.56), iv, rond=0.02, seg=1, cuts=0, amp=0))
        p.append(B.crete([(0, (x - 0.22, x + 0.22), yc - 0.1, yc + 0.02), (0, (x - 0.22, x + 0.22), yc + 0.2, yc + 0.32)], 1.56, iv, 0.19, 0.2, graine=41))
    arc = F.bloc("arc", (-0.6, 0.6), (yc - 0.02, yc + 0.24), (0.7, 1.4), M["lapis"], rond=0.0, cuts=0, amp=0)
    T.cut(arc, F.profil("c_porte", F.arche(0.0, -0.2, 0.94, 1.42, True, 12), 1, yc - 0.3, yc + 0.5, M["lapis"]))
    p.append(arc)
    p.append(F.bloc("bandeau", (-0.6, 0.6), (yc - 0.05, yc + 0.27), (1.36, 1.44), M["or"], rond=0.015, seg=1, cuts=0, amp=0))
    F.finir(p, "logis-domaine")


TOUS = {"cabanon-a": cabanon_a, "cabanon-b": cabanon_b, "cabanon-c": cabanon_c, "villa": villa, "palais": palais, "domaine": domaine}

if __name__ == "__main__":
    for cle, fait in TOUS.items():
        if ONLY and cle not in ONLY:
            continue
        T.reset()
        F._graine[0] = 0.0
        F._vitre[0] = 0
        T.bevel = B._biseau_net
        T.TEX = TEX * 2 if cle == "domaine" else TEX
        fait()
