"""Les pièces des maisons (Steven, 16 décembre : « un truc un peu plus organique et hétérogène ») : des pans de mur, des
fenêtres, des bords de toit, des escaliers, des toiles, des plantes, cuits une seule fois dans une seule texture. Le jeu
les assemble (game/scripts/kingdom/homes.gd) : chaque maison a sa forme, et grandit avec ce qui l'entoure.

Mêmes cotes et mêmes teintes que la famille (famille.py) et que le prototype validé (uniques.py).

  blender -b --factory-startup -P tools/blender/pieces.py -- [--out dossier] [--tex 2048] [--samples 48]

Une pièce de mur est debout dans le plan y = 0, dehors vers -y (+z dans le jeu), son pied en z = 0, son milieu en x = 0 ;
le jeu l'étire en largeur et en hauteur. Ce qui se teinte dans le jeu est cuit en blanc cassé (NEUTRE), et l'alpha de la
couleur de sommet dit comment : 0,75 la première teinte (le mur, la toile), 0,62 la seconde (le toit, les fleurs), 1 rien,
sous 0,5 une fenêtre qui s'allume (clay.gdshaderinc).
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
import carriere as C  # noqa: E402
import famille as F  # noqa: E402
import models as T  # noqa: E402

T.BAKE_DIR = os.path.join(os.path.dirname(T.BAKE_DIR), "pieces")
NEUTRE = "#f1f1f1"      # 0,945 : le jeu divise ses teintes par là (Homes.NEUTRAL)
PAN = (0.9, 1.0)        # un pan de mur : trois briques de large, huit rangs de haut
TEINTE_A = {"mur", "mur_b", "toile_t", "tapis_t"}
TEINTE_B = {"sol", "fleur_t"}


def matieres():
    M = F.matieres()
    f = F.matiere
    M.update({
        "mur": f("mur", NEUTRE, pied=0.001), "sol": f("sol", NEUTRE, grain=0.06, scale=5.0, pied=0.001),
        "mur_b": f("mur_b", "#ebebeb", briques=True, pied=0.001),
        "toile_t": f("toile_t", NEUTRE, grain=0.03, ao=0.3, ao_min=0.6, pied=0.001),
        "tapis_t": f("tapis_t", NEUTRE, grain=0.05, scale=8.0, ao=0.1, ao_min=0.8, pied=0.001),
        "fleur_t": f("fleur_t", NEUTRE, grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "toile_r": f("toile_r", "#b27b67", grain=0.03, ao=0.3, ao_min=0.6), "toile_b": f("toile_b", "#8494ab", grain=0.03, ao=0.3, ao_min=0.6),
        "herbe": f("herbe", "#a3b26c", grain=0.07, scale=5.0, ao=0.25, ao_min=0.6, pied=0.001),
        "vert": f("vert", "#93aa62", grain=0.09, scale=5.0, ao=0.3, ao_min=0.5, pied=0.001),
        "vert2": f("vert2", "#7d985a", grain=0.09, scale=5.0, ao=0.3, ao_min=0.5, pied=0.001),
        "palme": f("palme", "#9dab7e", grain=0.06, scale=6.0, ao=0.25, ao_min=0.55, pied=0.001),
        "rose": f("rose", "#cf8f92", grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "creme": f("creme", "#ecdfc0", grain=0.03, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "chaux": f("chaux", "#dcc59c", grain=0.04),
        "jarre": f("jarre", "#b9794f", grain=0.06, scale=5.0, ao=0.25),
    })
    M["lapis"] = B.emaille("lapis", 0.08)
    M["treillis"] = _treillis()
    return M


def _treillis():
    """Le bois ajouré d'un balcon fermé : un damier de trous sombres."""
    m = F.matiere("treillis", F.TEINTES["bois"], grain=0.08, scale=9.0, ao=0.2)
    n, l = m.node_tree.nodes, m.node_tree.links
    tc = n.new("ShaderNodeTexCoord")
    ck = n.new("ShaderNodeTexChecker")
    ck.inputs["Scale"].default_value = 17.0
    rot = n.new("ShaderNodeMapping")
    rot.inputs["Rotation"].default_value = (0, math.radians(45), math.radians(45))
    l.new(tc.outputs["Object"], rot.inputs["Vector"])
    l.new(rot.outputs[0], ck.inputs["Vector"])
    ck.inputs["Color1"].default_value = T.lin("#8a6143")
    ck.inputs["Color2"].default_value = T.lin("#4a3222")
    rgb = next(q for q in n if q.type == "RGB")
    for link in list(rgb.outputs[0].links):
        l.new(ck.outputs["Color"], link.to_socket)
    return m


# --- Des formes légères -------------------------------------------------------------------------------

def _objet(nom, bm, mat):
    ob = T.new_object(nom, bm)
    for m in (mat if isinstance(mat, list) else [mat]):
        ob.data.materials.append(m)
    return ob


def tige(a, b, r, mat, n=5, bout=False):
    """Un bâton de a à b, à `n` pans, sans bouts."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    bm = bmesh.new()
    rg = [[bm.verts.new(p + (u * math.cos(math.tau * k / n) + v * math.sin(math.tau * k / n)) * r) for k in range(n)] for p in (a, b)]
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((rg[0][k], rg[0][j], rg[1][j], rg[1][k]))
    if bout:
        bm.faces.new(rg[1])
        if bout != "un":
            bm.faces.new(rg[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _objet("tige", bm, mat)


def boite(x, y, z, mat, fond=False):
    """Une boîte aux arêtes vives, sans dessous."""
    bm = bmesh.new()
    v = [[bm.verts.new((a, b, c)) for a, b in ((x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1]))] for c in z]
    for k in range(4):
        j = (k + 1) % 4
        bm.faces.new((v[0][k], v[0][j], v[1][j], v[1][k]))
    bm.faces.new(v[1])
    if fond:
        bm.faces.new(v[0][::-1])
    return _objet("boite", bm, mat)


def boule(c, r, mat, subdiv=1, plat=1.0, bosses=0.16):
    F._graine[0] += 3.7
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    g = Vector((F._graine[0], 0, 0))
    for v in bm.verts:
        k = 1.0 + bosses * 2.2 * noise.noise(v.co * 2.1 + g)
        v.co = Vector((v.co.x * r * k, v.co.y * r * k, v.co.z * r * k * plat)) + Vector(c)
    return _objet("boule", bm, mat)


def fleur(c, r, mat):
    """Huit faces adoucies : de loin, une fleur."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=4, v_segments=2, radius=r)
    F._graine[0] += 3.7
    bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(F._graine[0], 3, "Z") @ Matrix.Rotation(0.5, 3, "X"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=c)
    return _objet("fleur", bm, mat)


def fruit(c, r, mat):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    bmesh.ops.translate(bm, verts=bm.verts, vec=c)
    return _objet("fruit", bm, mat)


def epure(objets, mur=None):
    """Retire d'un bouquet de boules les faces noyées dans une autre, et celles collées au mur (au-delà de y = `mur`)."""
    boules = []
    for o in objets:
        if o.name.startswith("boule"):
            c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices)
            boules.append((o, c, min((v.co - c).length for v in o.data.vertices)))
    for o, c, _ in boules:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        noye = [f for f in bm.faces if (mur is not None and all(v.co.y > mur for v in f.verts))
                or any(all((v.co - c2).length < r2 for v in f.verts) for o2, c2, r2 in boules if o2 is not o)]
        bmesh.ops.delete(bm, geom=noye, context="FACES")
        bm.to_mesh(o.data)
        bm.free()
    return objets


def fleurs(c, r, mat, n, rnd, taille=0.045):
    out = []
    for _ in range(n):
        a, h = rnd.uniform(0, math.tau), rnd.uniform(0.15, 0.95)
        q = math.sqrt(1 - h * h)
        out.append(fleur((c[0] + r * q * math.cos(a), c[1] + r * q * math.sin(a), c[2] + r * h), taille * rnd.uniform(0.85, 1.2), mat))
    return out


def toile(x, y, z, mat, creux=0.07, nx=3, ny=2):
    """Une toile tendue, plus haute en x[0] qu'en x[1], qui pend un peu au milieu ; deux faces."""
    bm = bmesh.new()
    g = {}
    for c, dz in enumerate((0.0, -0.02)):
        for i in range(nx + 1):
            for j in range(ny + 1):
                u, v = i / nx, j / ny
                h = z[0] + (z[1] - z[0]) * u - creux * 4 * u * (1 - u) * (0.55 + 0.45 * 4 * v * (1 - v)) - 0.03 * 4 * v * (1 - v)
                g[c, i, j] = bm.verts.new((x[0] + (x[1] - x[0]) * u, y[0] + (y[1] - y[0]) * v, h + dz))
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((g[0, i, j], g[0, i + 1, j], g[0, i + 1, j + 1], g[0, i, j + 1]))
            bm.faces.new((g[1, i, j], g[1, i, j + 1], g[1, i + 1, j + 1], g[1, i + 1, j]))
    tour = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]
    for a, b in zip(tour, tour[1:] + tour[:1]):
        bm.faces.new((g[1, *a], g[1, *b], g[0, *b], g[0, *a]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _objet("toile", bm, mat)


# --- Les murs --------------------------------------------------------------------------------------------

def pan(M, mat, trous=(), creux=0.09):
    """Un pan de mur percé. trous : (u, z0, largeur, hauteur, cintré, matière du fond, creux)."""
    w, h = PAN
    dalle = F.bloc("pan", (-w / 2, w / 2), (0, 0.6), (0, h), M[mat], rond=0, cuts=0, amp=0)
    for u, z0, lg, ht, cintre, fond, c in trous:
        T.cut(dalle, F.profil("c", F.arche(u, z0, lg, ht, cintre, 6), 1, -0.2, c or creux, M[fond]))
    bm = bmesh.new()
    bm.from_mesh(dalle.data)
    e = 1e-4
    def bord(f):
        c = f.calc_center_median()
        return abs(abs(c.x) - w / 2) < e or abs(c.z) < e or abs(c.z - h) < e or c.y > 0.6 - e
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if bord(f)], context="FACES")
    # Les bords du creux prennent la teinte du mur ; son fond garde la sienne.
    noms = [s.name for s in dalle.data.materials]
    for f in bm.faces:
        if abs(f.normal.y) < 0.5 and noms[f.material_index] != mat:
            f.material_index = noms.index(mat)
    bm.to_mesh(dalle.data)
    bm.free()
    return dalle


def linteau(u, z, lg, M, mat="bois"):
    return boite((u - lg / 2 - 0.07, u + lg / 2 + 0.07), (-0.03, 0.03), (z, z + 0.055), M[mat], True)


def volets(u, z, lg, ht, M):
    """Deux volets bleus, ouverts contre le mur."""
    return [boite((u + s * (lg / 2 + 0.02 + 0.055) - 0.055, u + s * (lg / 2 + 0.02 + 0.055) + 0.055), (-0.035, 0.02), (z - 0.01, z + ht + 0.01), M["porte"], True) for s in (-1, 1)]


def coin(M, mat, r=0.05, seg=2):
    """L'angle arrondi d'un volume : l'angle est à l'origine, le volume vers +x et +y."""
    bm = bmesh.new()
    rg = []
    for k in range(seg + 1):
        a = math.pi + math.pi / 2 * k / seg
        rg.append([bm.verts.new((r + r * math.cos(a), r + r * math.sin(a), z)) for z in (0, PAN[1])])
    for a, b in zip(rg, rg[1:]):
        bm.faces.new((a[0], b[0], b[1], a[1]))
    return _objet("coin", bm, M[mat])


# Le bord du toit, du mur à la terrasse : (vers le dehors, hauteur). Le haut des murs est en z = 0 ; la première marche
# descend de 12 cm sur le mur, pour l'ombre sous la corniche. BORD_H au-dessus du mur, et la terrasse à BORD_SOL.
BORD_H = 0.27
BORD_SOL = 0.16
PROFIL = [(0.003, -0.12), (0.003, 0.0), (0.05, 0.02), (0.055, 0.095), (0.016, 0.115), (0.016, 0.24), (-0.014, BORD_H), (-F.MUR, BORD_H), (-F.MUR, BORD_SOL - 0.01)]


def bord(M):
    """Un mètre de bord de toit, en façade."""
    bm = bmesh.new()
    rg = [[bm.verts.new((x, -d, z)) for x in (-0.5, 0.5)] for d, z in PROFIL]
    for a, b in zip(rg, rg[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return _objet("bord", bm, M["mur"])


def bord_coin(M):
    """L'angle du bord de toit, sur l'épaisseur du mur : l'angle du mur est à l'origine, le volume vers +x et +y."""
    r = 0.05
    bm = bmesh.new()
    rg = []
    for d, z in PROFIL:
        if d > -r:
            q = r + d
            pts = [(F.MUR, -d), (r, -d), (r - q * math.sin(math.pi / 4), r - q * math.cos(math.pi / 4)), (-d, r), (-d, F.MUR)]
        else:
            pts = [(F.MUR, -d)] + [(-d, -d)] * 3 + [(-d, F.MUR)]
        rg.append([bm.verts.new((x, y, z)) for x, y in pts])
    for a, b in zip(rg, rg[1:]):
        for k in range(4):
            bm.faces.new((a[k], b[k], b[k + 1], a[k + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return _objet("bord_coin", bm, M["mur"])


def quad(x, y, z, mat):
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((a, b, z)) for a, b in ((x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1]))])
    return _objet("quad", bm, mat)


def merlon(M):
    """Deux marches, comme les créneaux de la famille. Le haut du bord est en z = 0."""
    e = 0.062
    p = [boite((-0.13, 0.13), (-e, e), (-0.03, 0.12), M["mur"]), boite((-0.07, 0.07), (-e + 0.002, e - 0.002), (0.12, 0.22), M["mur"])]
    return p


def moucharabieh(M):
    """Un balcon de bois fermé, en encorbellement : son milieu en z = 0, contre le mur."""
    x, y = 0.27, -0.24
    p = [boite((-x, x), (y, 0.02), (-0.27, 0.27), M["treillis"])]
    p.append(boite((-x - 0.035, x + 0.035), (y - 0.035, 0.02), (-0.31, -0.25), M["bois"], True))
    p.append(boite((-x - 0.045, x + 0.045), (y - 0.05, 0.02), (0.25, 0.305), M["bois"], True))
    for s in (-1, 1):
        p.append(F.profil("console", [(0.02, -0.5), (0.02, -0.31), (y + 0.03, -0.31)], 0, s * 0.17 - 0.03, s * 0.17 + 0.03, M["bois"]))
        p.append(boite((s * x - 0.02, s * x + 0.02), (y - 0.012, y + 0.028), (-0.26, 0.26), M["bois"]))
    return p


def escalier(M):
    """Un mètre de haut sur un mètre de long, 32 cm de large : il monte vers +x, contre le mur (y = 0)."""
    n = 6
    pts = [(-0.5, 0)]
    for k in range(n):
        pts += [(-0.5 + k / n, (k + 1) / n), (-0.5 + (k + 1) / n, (k + 1) / n)]
    pts += [(0.5, 0)]
    ob = F.profil("escalier", pts, 1, -0.32, 0.01, M["mur"])
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y > 0.0], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return ob


# --- Ce qui vit autour ---------------------------------------------------------------------------------------

def treille(M, r):
    h = 0.72
    p = [tige((a, b, -0.02), (a, b, h), 0.026, M["bois"], 4) for a in (-0.46, 0.46) for b in (-0.46, 0.46)]
    p += [tige((-0.54, b, h), (0.54, b, h), 0.022, M["bois"], 4) for b in (-0.46, -0.15, 0.15, 0.46)]
    for k in range(6):
        c = (r.uniform(-0.42, 0.42), -0.42 + 0.84 * (k + 0.5) / 6, h + 0.05)
        p.append(boule(c, r.uniform(0.15, 0.22), M["vert" if k % 2 else "vert2"], plat=0.72))
        p += fleurs((c[0], c[1], c[2] - 0.02), 0.15, M["fleur_t"], 2, r, 0.05)
    p.append(boule((-0.46, -0.46, 0.48), 0.11, M["vert"], plat=1.5))
    return epure(p)


def linge(M, r):
    p = [tige((-0.5, 0, -0.02), (-0.5, 0, 0.62), 0.022, M["bois"], 4), tige((0.5, 0, -0.02), (0.5, 0, 0.62), 0.022, M["bois"], 4),
         tige((-0.5, 0, 0.58), (0.5, 0, 0.58), 0.008, M["bois"], 3)]
    for k, (a, w, m) in enumerate(((-0.42, 0.2, "toile"), (-0.17, 0.16, "toile_t"), (0.04, 0.2, "toile"), (0.28, 0.15, "toile_b"))):
        p.append(boite((a, a + w), (-0.007, 0.007), (0.22 + 0.06 * (k % 2), 0.585), M[m], True))
    return p


def jarre(c, M, k=1.0, mat="jarre"):
    return F.tourne("jarre", [(r * k, c[2] + z * k) for r, z in ((0.075, -0.01), (0.138, 0.12), (0.07, 0.31), (0.09, 0.355), (0.0, 0.31))], c[:2], M[mat], 7)


def cascade(M, r):
    """60 cm de plantes qui débordent d'un bord de toit et tombent sur 60 cm ; le haut du bord est en z = 0."""
    p = []
    for k in range(3):
        x = -0.2 + 0.2 * k + r.uniform(-0.03, 0.03)
        n = (1, 3, 2)[k]
        p.append(boule((x, -0.06, 0.02), 0.15, M["vert" if k % 2 else "vert2"], plat=0.75))
        for i in range(n):
            q = 0.13 * (1.0 - 0.4 * (i + 1) / (n + 1))
            p.append(boule((x + r.uniform(-0.03, 0.03), -0.13, -0.1 - i * 0.18), q, M["vert2" if (i + k) % 2 else "vert"], plat=1.45))
        p += fleurs((x, -0.13, -0.06), 0.135, M["fleur_t"], 2, r, 0.045)
    return epure(p, -0.085)


def arbre(M, r):
    p = [tige((0, 0, -0.03), (0.03, 0.01, 0.5), 0.05, M["bois"], 6)]
    for c, q, m, s in (((0, 0, 0.66), 0.36, "vert2", 2), ((0.2, -0.1, 0.6), 0.23, "vert", 1), ((-0.19, 0.08, 0.74), 0.22, "vert", 1), ((-0.06, -0.2, 0.56), 0.2, "vert2", 1)):
        p.append(boule(c, q, M[m], s, 0.88))
    return epure(p) + fleurs((0, -0.04, 0.64), 0.37, M["fleur_t"], 10, r, 0.058)


def buisson(M, r):
    p = [boule((-0.1, 0, 0.1), 0.17, M["vert2"], 1, 0.85), boule((0.12, -0.04, 0.09), 0.15, M["vert"], 1, 0.85), boule((0.0, 0.1, 0.13), 0.14, M["vert"], 1, 0.9)]
    return epure(p) + fleurs((0, 0, 0.1), 0.19, M["fleur_t"], 6, r, 0.048)


def massif(M, r):
    """Un mètre de plate-bande fleurie, 26 cm de profondeur."""
    p = [boite((-0.5, 0.5), (-0.13, 0.13), (-0.03, 0.08), M["chaux"])]
    for k in range(4):
        c = (-0.375 + 0.25 * k, 0, 0.12)
        p.append(boule(c, 0.15 * r.uniform(0.9, 1.1), M["vert" if k % 2 else "vert2"], 1, 0.85))
        p += fleurs(c, 0.15, M["fleur_t" if k % 2 else "creme"], 3, r, 0.048)
    return epure(p)


def palmier(M, r):
    """Un petit palmier de cour, deux mètres : un tronc un peu courbe, sept palmes pliées."""
    pts = [(0, 0, -0.03), (0.07, 0.01, 0.75), (0.19, 0.03, 1.5)]
    p = [tige(a, b, 0.07 - 0.008 * k, M["bois"], 5) for k, (a, b) in enumerate(zip(pts, pts[1:]))]
    h = Vector(pts[-1])
    bm = bmesh.new()
    n = 7
    for k in range(n):
        a = math.tau * (k + r.uniform(-0.2, 0.2)) / n
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-d.y, d.x, 0))
        long = r.uniform(0.72, 0.9)
        leve = r.uniform(0.16, 0.34)
        rg = []
        for u, w in ((0.0, 0.025), (0.34, 0.095), (0.7, 0.085), (1.0, 0.0)):
            z = leve * 4 * u * (1 - u) * 0.9 - 0.42 * u * u
            c = h + d * long * u + Vector((0, 0, z + 0.02))
            rg.append([c + s * w + Vector((0, 0, -w * 0.55)), c, c - s * w + Vector((0, 0, -w * 0.55))])
        for side, dz in ((1, 0.0), (-1, -0.012)):
            v = [[bm.verts.new(q + Vector((0, 0, dz))) for q in l] for l in rg]
            for a1, b1 in zip(v, v[1:]):
                for i in range(2):
                    q = (a1[i], a1[i + 1], b1[i + 1], b1[i])
                    if (q[2].co - q[3].co).length < 1e-6:
                        q = q[:3]
                    f = bm.faces.new(q)
                    f.normal_update()
                    if f.normal.z * side < 0:
                        f.normal_flip()
    p.append(_objet("palmes", bm, M["palme"]))
    p += [fruit((h.x + 0.07, h.y - 0.06, h.z - 0.06), 0.07, M["jarre"]), fruit((h.x - 0.06, h.y - 0.05, h.z - 0.05), 0.065, M["jarre"])]
    return p


def bassin(M):
    """Un mètre sur un demi-mètre."""
    x, y, e = 0.5, 0.25, 0.075
    p = [boite((-x, x), (-y, -y + e), (-0.03, 0.1), M["chaux"]), boite((-x, x), (y - e, y), (-0.03, 0.1), M["chaux"]),
         boite((-x, -x + e), (-y + e, y - e), (-0.03, 0.1), M["chaux"]), boite((x - e, x), (-y + e, y - e), (-0.03, 0.1), M["chaux"])]
    return p + [quad((-x + e, x - e), (-y + e, y - e), 0.055, M["eau"])]


def muret(M):
    """Un mètre de muret de cour, 13 cm d'épaisseur, 42 de haut, son milieu en y = 0."""
    e = 0.065
    pts = [(-e, -0.04), (-e, 0.385), (-e + 0.03, 0.42), (e - 0.03, 0.42), (e, 0.385), (e, -0.04)]
    bm = bmesh.new()
    rg = [[bm.verts.new((x, y, z)) for x in (-0.5, 0.5)] for y, z in pts]
    for a, b in zip(rg, rg[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return _objet("muret", bm, M["mur"])


def pilier(M):
    """Le bout ou l'angle d'un muret."""
    ob = boite((-0.09, 0.09), (-0.09, 0.09), (-0.04, 0.5), M["mur"])
    T.bevel(ob, 0.024, 1, 50.0)
    T.apply_all(ob)
    return ob


def etal(M, r):
    """Un étal contre la maison : sa toile teintée, ses perches, son comptoir et ses fruits. 1,1 m de long."""
    p = [toile((-0.55, 0.55), (-0.42, 0.42), (1.0, 1.0), M["toile_t"], creux=0.05)]
    p[0].data.transform(Matrix.Rotation(math.radians(-9), 4, "X") @ Matrix.Translation((0, 0, 0.05)))
    p += [tige((a, b, -0.02), (a, b, 1.03 + 0.155 * b), 0.024, M["bois"], 4) for a in (-0.52, 0.52) for b in (-0.39, 0.39)]
    p.append(boite((-0.45, 0.45), (-0.28, 0.02), (-0.02, 0.36), M["coupe"]))
    mats = ("rose", "creme", "vert", "jarre", "rose", "creme")
    for k in range(6):
        p.append(fruit((-0.36 + 0.145 * k, -0.17 + 0.07 * (k % 2), 0.4), 0.085, M[mats[k]]))
    p.append(jarre((0.36, 0.22, 0), M, 0.8))
    return p


def dalles(M):
    """Une allée d'un mètre, trois rangs de dalles."""
    return [boite((-0.2, 0.2), (-0.5 + k / 3 + 0.015, -0.5 + (k + 1) / 3 - 0.015), (-0.02, 0.045 + 0.004 * (k % 2)), M["chaux"]) for k in range(3)]


def dome(M, mat, fin=False):
    """Une coupole de 50 cm de rayon, posée sur une terrasse (z = 0)."""
    z = 0.12
    q = M["chaux"] if fin else M[mat]
    p = [F.tourne("tambour", [(0.53, -0.02), (0.53, z - 0.03), (0.5, z)], (0, 0), q, 14)]
    p.append(F.tourne("dome", [(0.5 * math.cos(a) * (1 + 0.04 * math.sin(2 * a)), z + 0.48 * math.sin(a)) for a in [math.pi / 2 * k / 4 for k in range(5)]], (0, 0), M[mat], 14))
    if fin:
        h = z + 0.48
        p.append(F.tourne("epi", [(0.055, h - 0.02), (0.02, h + 0.03), (0.04, h + 0.08), (0.0, h + 0.18)], (0, 0), M["or"], 6))
    return p


def porte(M, cadre, r=0.21, h=0.8):
    """La porte bleue et son cadre, contre un pan de mur."""
    c = 0.07
    pts = [(-r - c, 0), (-r, 0), (-r, h), (r, h), (r, 0), (r + c, 0), (r + c, h + c), (-r - c, h + c)]
    f = F.profil("cadre", pts, 1, -0.07, 0.02, M[cadre])
    T.bevel(f, 0.016, 1, 50.0)
    T.apply_all(f)
    p = [f]
    for k in range(3):
        p.append(boite((-r + k * 2 * r / 3 + 0.005, -r + (k + 1) * 2 * r / 3 - 0.005), (-0.034, 0.02), (0, h + 0.01), M["porte"]))
    p.append(fleur((r - 0.07, -0.045, h * 0.48), 0.024, M["bois"]))
    return p


def groupes(M):
    """{pièce: (objets, objets qui ne font que de l'ombre)}."""
    r = random.Random(12)
    W, H = PAN
    g = {}
    for s, mat in (("", "mur"), ("_b", "mur_b")):
        g["pan" + s] = ([pan(M, mat)], [])
        g["fen_rect" + s] = ([pan(M, mat, [(0, 0.45, 0.22, 0.27, False, "window_a", 0)]), linteau(0, 0.72, 0.22, M)], [])
        g["fen_arc" + s] = ([pan(M, mat, [(0, 0.42, 0.22, 0.38, True, "window_b", 0)])], [])
        g["fen_haute" + s] = ([pan(M, mat, [(0, 0.3, 0.28, 0.52, True, "window_c", 0)]), boite((-0.2, 0.2), (-0.035, 0.03), (0.25, 0.3), M[mat], True)], [])
        g["coin" + s] = ([coin(M, mat)], [])
    g["fen_double"] = ([pan(M, "mur", [(-0.14, 0.4, 0.17, 0.38, True, "window_d", 0), (0.14, 0.4, 0.17, 0.38, True, "window_a", 0)]),
                        boite((-0.28, 0.28), (-0.035, 0.03), (0.345, 0.4), M["mur"], True)], [])
    g["fen_volets"] = ([pan(M, "mur", [(0, 0.4, 0.24, 0.36, False, "window_b", 0)])] + volets(0, 0.4, 0.24, 0.36, M), [])
    g["fen_noble"] = ([pan(M, "mur", [(0, 0.28, 0.3, 0.52, True, "window_c", 0)]), F.encadre(0, 0.28, 0.3, 0.52, 0.0, M["chaux"], e=0.055, out=0.035, appui=True, seg=4)], [])
    g["trou"] = ([pan(M, "mur", [(0, 0.0, 0.36, 0.72, True, "window_d", 0.12)])], [])
    g["arcade"] = ([pan(M, "mur", [(0, 0.0, 0.64, 0.84, True, "mur", 0.34)])], [])
    g["porte"] = (porte(M, "mur"), [quad((-1, 1), (0.02, 0.03), 0, M["mur"])])
    g["porte_lapis"] = (porte(M, "lapis"), [])
    g["bord"] = ([bord(M)], [boite((-0.5, 0.5), (0.002, 0.5), (-0.6, 0.0), M["mur"]), quad((-0.5, 0.5), (F.MUR, 0.9), BORD_SOL, M["mur"])])
    g["bord_coin"] = ([bord_coin(M)], [boite((0.004, 0.6), (0.004, 0.6), (-0.6, 0.0), M["mur"]), quad((F.MUR, 0.9), (F.MUR, 0.9), BORD_SOL, M["mur"])])
    t = 0.5
    g["sol"] = ([quad((-t, t), (-t, t), 0.0, M["sol"])], [boite((-t - 0.1, t + 0.1), (s * t - (0.1 if s < 0 else 0), s * t + (0 if s < 0 else 0.1)), (-0.02, 0.11), M["mur"]) for s in (-1, 1)]
                + [boite((s * t - (0.1 if s < 0 else 0), s * t + (0 if s < 0 else 0.1)), (-t, t), (-0.02, 0.11), M["mur"]) for s in (-1, 1)])
    g["merlon"] = (merlon(M), [])
    g["bandeau"] = ([boite((-0.5, 0.5), (-0.035, 0.03), (0.0, 0.12), M["lapis"], True)], [])
    g["poutre"] = ([tige((0, 0.03, 0), (0, -0.11, 0), 0.05, M["bois"], 5, "un")], [])
    g["moucharabieh"] = (moucharabieh(M), [])
    g["escalier"] = ([escalier(M)], [])
    g["treille"] = (treille(M, r), [])
    g["toile"] = ([toile((-0.5, 0.5), (-0.5, 0.5), (0.7, 0.54), M["toile_t"])] + [tige((a, b, -0.02), (a, b, 0.69 if a < 0 else 0.54), 0.024, M["bois"], 4) for a in (-0.48, 0.48) for b in (-0.47, 0.47)], [])
    g["linge"] = (linge(M, r), [])
    g["jarres"] = ([jarre((-0.14, 0.02, 0), M, 0.9), jarre((0.15, -0.05, 0), M, 0.68, "chaux")], [])
    g["jarre"] = ([jarre((0, 0, 0), M, 1.0)], [])
    g["tapis"] = ([boite((-0.42, 0.42), (-0.28, 0.28), (0.0, 0.022), M["tapis_t"]), boite((-0.34, -0.26), (-0.28, 0.28), (0.0, 0.026), M["creme"]), boite((0.26, 0.34), (-0.28, 0.28), (0.0, 0.026), M["creme"])], [])
    g["cascade"] = (cascade(M, r), [])
    g["arbre"] = (arbre(M, r), [])
    g["buisson"] = (buisson(M, r), [])
    g["massif"] = (massif(M, r), [])
    g["palmier"] = (palmier(M, r), [])
    g["cypres"] = ([F.tourne("cypres", [(0.06, 0.0), (0.15, 0.2), (0.18, 0.42), (0.14, 0.78), (0.07, 1.06), (0.0, 1.25)], (0, 0), M["vert2"], 8)], [])
    g["pelouse"] = ([boite((-0.5, 0.5), (-0.5, 0.5), (-0.02, 0.035), M["herbe"])], [])
    g["dalles"] = (dalles(M), [])
    g["bassin"] = (bassin(M), [])
    g["muret"] = ([muret(M)], [])
    g["pilier"] = ([pilier(M)], [])
    g["etal"] = (etal(M, r), [])
    g["dome"] = (dome(M, "mur"), [])
    g["dome_or"] = (dome(M, "or", True), [])
    return g


PAS = 6.0       # entre deux pièces, à la cuisson : un nombre entier de briques


# La place des matières dans la texture : les murs la gardent toute, ce qui est petit ou uni la rend.
DOUX = {"vert", "vert2", "fleur_t", "rose", "creme", "jarre"}     # les feuillages, les fleurs, les fruits et les jarres : ronds
PLACE = {"fleur_t": 0.22, "rose": 0.25, "creme": 0.3, "vert": 0.42, "vert2": 0.42, "palme": 0.5, "bois": 0.45, "coupe": 0.5, "jarre": 0.5,
         "or": 0.6, "herbe": 0.3, "eau": 0.4, "toile": 0.5, "toile_b": 0.5, "toile_r": 0.5, "toile_t": 0.6, "tapis_t": 0.6, "porte": 0.8, "chaux": 0.6,
         "lapis": 0.8, "sol": 0.7}


def arrondir(ob):
    """Les boules : une seule normale par sommet, sans arête vive. Elles sont rondes, et pèsent moitié moins de sommets."""
    me = ob.data
    doux = [me.materials[f.material_index].name.split(".")[0] in DOUX for f in me.polygons]
    if not any(doux):
        return
    somme = {}
    for f, d in zip(me.polygons, doux):
        if d:
            f.use_smooth = True
            for v in f.vertices:
                somme[v] = somme.get(v, Vector()) + f.normal * f.area
    aretes = {e for f, d in zip(me.polygons, doux) if d for e in f.edge_keys}
    normales = [Vector(n.vector) for n in me.corner_normals]
    for e in me.edges:
        if e.key in aretes:
            e.use_edge_sharp = False
    for f, d in zip(me.polygons, doux):
        if d:
            for li in f.loop_indices:
                normales[li] = somme[me.loops[li].vertex_index].normalized()
    me.normals_split_custom_set(normales)


def ranger(ob):
    """Chaque île de la carte UV rapetisse selon sa matière, sur elle-même, puis tout se range au plus serré."""
    noms = [s.material.name.split(".")[0] for s in ob.material_slots]
    # Les boules en deux ou trois morceaux seulement : moins de coutures, moins de sommets à envoyer au téléphone.
    T.activate(ob)
    for f in ob.data.polygons:
        f.select = noms[f.material_index] in DOUX
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="FACE")
    bpy.ops.uv.smart_project(angle_limit=math.radians(88), island_margin=0.0)
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    bm.faces.ensure_lookup_table()
    pere = list(range(len(bm.faces)))

    def racine(k):
        while pere[k] != k:
            pere[k] = pere[pere[k]]
            k = pere[k]
        return k
    for e in bm.edges:
        if len(e.link_loops) == 2:
            a, b = e.link_loops
            if (a[uv].uv - b.link_loop_next[uv].uv).length < 1e-5 and (a.link_loop_next[uv].uv - b[uv].uv).length < 1e-5:
                pere[racine(a.face.index)] = racine(b.face.index)
    iles = {}
    for f in bm.faces:
        iles.setdefault(racine(f.index), []).append(f)
    for fs in iles.values():
        k = max(PLACE.get(noms[f.material_index], 1.0) for f in fs)
        pts = [l[uv].uv.copy() for f in fs for l in f.loops]
        c = sum(pts, pts[0] * 0) / len(pts)
        for f in fs:
            for l in f.loops:
                l[uv].uv = c + (l[uv].uv - c) * k
    bm.to_mesh(ob.data)
    bm.free()
    T.activate(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin=0.0022)
    bpy.ops.object.mode_set(mode="OBJECT")


def cuire(fichier="kit-maisons"):
    M = matieres()
    obs, total = [], 0
    g = groupes(M)
    for k, (nom, (pieces, ombres)) in enumerate(g.items()):
        ob = T.join(pieces, nom, origin=(0, 0, 0))
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        F.lisser(ob)
        if nom != "tapis":
            arrondir(ob)
        d = Matrix.Translation((k * PAS, 0, 0))
        ob.data.transform(d)
        ob.vertex_groups.new(name=nom).add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        ob.data.calc_loop_triangles()
        n = len(ob.data.loop_triangles)
        total += n
        print(f"[pieces] {nom} : {n} triangles")
        obs.append(ob)
        for o in ombres:
            o.data.transform(d)
    # Le sol de models.py assombrit le pied des pièces ; les murs du kit se posent n'importe où, il s'en va.
    bpy.data.objects.remove(bpy.data.objects["sol"], do_unlink=True) if "sol" in bpy.data.objects else None
    print(f"[pieces] {len(g)} pièces, {total} triangles")
    tout = T.join(obs, "lot", origin=(0, 0, 0))
    marque = T.mark_lamps

    def codes(ob, alphas):
        noms = [s.material.name.split(".")[0] for s in ob.material_slots]
        al = []
        for p, a in zip(ob.data.polygons, alphas):
            n = noms[p.material_index]
            al.append(0.75 if n in TEINTE_A else 0.62 if n in TEINTE_B else a * 0.48 if a < 1.0 else 1.0)
        me = ob.data
        col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        for p, a in zip(me.polygons, al):
            for li in p.loop_indices:
                col.data[li].color = (1.0, 1.0, 1.0, a)
        me.color_attributes.active_color = col
        me.color_attributes.render_color_index = me.color_attributes.find("Col")
    cuit = T.bake_image

    def range_et_cuit(ob, taille):
        ranger(ob)
        return cuit(ob, taille)
    T.mark_lamps, T.bake_image = codes, range_et_cuit
    try:
        T.bake(tout, T.TEX)
    finally:
        T.mark_lamps, T.bake_image = marque, cuit
    out = []
    noms = list(g)
    for k, nom in enumerate(noms):
        v = C.variant(tout, nom + "_", keep=nom)
        v.data.transform(Matrix.Translation((-k * PAS, 0, 0)))
        out.append(v)
    for v, nom in zip(out, noms):
        v.vertex_groups.clear()
        v.name = nom
    T.export(out, fichier)


if __name__ == "__main__":
    T.OUT = T.arg("--out", T.OUT)
    T.reset()
    F._graine[0] = 0.0
    F._vitre[0] = 0
    T.bevel = B._biseau_net
    T.TEX = T.arg("--tex", 2048)
    cuire()
