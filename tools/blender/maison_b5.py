"""La maison de marbre du style B (art/styles-maisons/b-niveaux/niveau5.jpg), refaite à la main, pièce par pièce.

Un plan en L de marbre blanc veiné, ceint de bandeaux de briques émaillées bleues et de filets d'or ; des fenêtres
en ogive cerclées d'or ; une porte à deux battants dans un encadrement de marbre ; deux terrasses à balustres d'or,
une petite tour à coupole dorée ; au pied, un bassin, un palmier, des buissons fleuris.
Repère : la porte vers -Y (+Z dans le jeu), l'origine au sol au centre du lot.
Lancer : blender -b --factory-startup -P maison_b5.py [-- --apercu chemin.png] [--dos chemin.png] [--pieces]
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famille as F  # noqa: E402
import models as T  # noqa: E402
import maison_b4 as B4  # noqa: E402  (le feuillage fleuri, le palmier, les buissons)

# Le plan : le corps principal (à droite, la porte devant) et l'aile (à gauche, en retrait).
# Mesuré sur l'image (vue de face aux deux tiers, la façade de la porte plus large que les côtés), à 0,9.
XW0, XM0, XM1 = -1.17, -0.38, 1.15
YM0, YW0, YM1 = -1.27, 0.1, 1.26
ZT = 2.05           # le sol des terrasses
TOUR = (-0.29, 0.61, 0.1, YM1 - 0.08)   # en retrait du mur du fond : deux faces confondues cuiraient en noir
ZTOUR = 3.05
PORTE_X = 0.36
NOM = T.arg("--nom", "maison-b5")
SHIFT = (0.0, 0.05)
ANGLE = {"avant": 0, "gauche": -90, "droite": 90, "arriere": 180}


def plan(d=0.0):
    """Le contour en L, poussé de d vers le dehors (d < 0 : vers le dedans)."""
    return [(XW0 - d, YW0 - d), (XM0 - d, YW0 - d), (XM0 - d, YM0 - d), (XM1 + d, YM0 - d), (XM1 + d, YM1 + d), (XW0 - d, YM1 + d)]


def marbre(nom, blanc, veine):
    """Du marbre : blanc, traversé de veines grises fines (là où un bruit passe par son milieu)."""
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    n, l = nt.nodes, nt.links
    tc = n.new("ShaderNodeTexCoord")
    nz = n.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.6
    nz.inputs["Detail"].default_value = 4.0
    nz.inputs["Distortion"].default_value = 1.2
    l.new(tc.outputs["Object"], nz.inputs["Vector"])
    sub = n.new("ShaderNodeMath")
    sub.operation = "SUBTRACT"
    sub.inputs[1].default_value = 0.5
    l.new(nz.outputs["Fac"], sub.inputs[0])
    ab = n.new("ShaderNodeMath")
    ab.operation = "ABSOLUTE"
    l.new(sub.outputs[0], ab.inputs[0])
    mr = n.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 0.0
    mr.inputs["From Max"].default_value = 0.025
    mr.inputs["To Min"].default_value = 0.7
    mr.inputs["To Max"].default_value = 0.0
    l.new(ab.outputs[0], mr.inputs["Value"])
    inv = n.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    l.new(mr.outputs["Result"], inv.inputs[1])
    w = n.new("ShaderNodeRGB")
    w.outputs[0].default_value = T.lin(blanc)
    g = n.new("ShaderNodeRGB")
    g.outputs[0].default_value = T.lin(veine)
    a = n.new("ShaderNodeVectorMath")
    a.operation = "SCALE"
    l.new(w.outputs[0], a.inputs[0])
    l.new(inv.outputs[0], a.inputs["Scale"])
    b = n.new("ShaderNodeVectorMath")
    b.operation = "SCALE"
    l.new(g.outputs[0], b.inputs[0])
    l.new(mr.outputs["Result"], b.inputs["Scale"])
    s = n.new("ShaderNodeVectorMath")
    s.operation = "ADD"
    l.new(a.outputs["Vector"], s.inputs[0])
    l.new(b.outputs["Vector"], s.inputs[1])
    T.shade(nt, T._grain(nt, s.outputs["Vector"], 0.02, 4.0), 0.4, 0.55)
    for node in nt.nodes:
        if node.type == "MAP_RANGE" and abs(node.inputs["From Max"].default_value - 0.7) < 1e-4 \
                and abs(node.inputs["To Min"].default_value - 0.8) < 1e-4:
            node.inputs["From Max"].default_value = 0.22
            node.inputs["To Min"].default_value = 0.86
    return mat


def matieres():
    m = F.matiere
    M = {
        "marbre": marbre("marbre", "#e2dde2", "#c2bdca"),
        "bleu": m("bleu", "#4c54a8", grain=0.03, scale=6.0, briques=True),
        "or": m("or", "#d8b558", grain=0.03, scale=6.0, ao=0.3, ao_min=0.6, pied=0.001),
        "porte": m("porte", "#6a4230", grain=0.06, scale=10.0, ao=0.2, ao_min=0.6, pied=0.001),
        "eau": m("eau", "#9ccfd6", grain=0.02, scale=4.0, ao=0.2, ao_min=0.75, pied=0.001),
        "bassin": m("bassin", "#6d75c0", grain=0.02, scale=4.0, ao=0.3, ao_min=0.6, pied=0.001),
        "palme": m("palme", "#a6bb5e", grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "tronc": m("tronc", "#8a5a3c", grain=0.08, scale=12.0, ao=0.2, ao_min=0.6, pied=0.001),
        "pot": m("pot", "#c46f4c", grain=0.04, scale=6.0, ao=0.25, pied=0.001),
        "feuille": m("feuille", "#6f9a4f", grain=0.05, scale=6.0, ao=0.2, ao_min=0.66, pied=0.001),
        "dalle": m("dalle", "#d9c3b8", grain=0.04, scale=5.0, ao=0.3, pied=0.001),
        "jarre": m("jarre", "#e6d8c4", grain=0.03, scale=5.0, ao=0.25, pied=0.001),
        "bois": m("bois", "#7a4a35", grain=0.07, scale=9.0, ao=0.25, pied=0.001),
        "coussin": m("coussin", "#e9d2a8", grain=0.03, scale=5.0, ao=0.3, ao_min=0.6, pied=0.001),
        "seuil": m("seuil", "#b9a58c", grain=0.03, scale=5.0, ao=0.5, ao_min=0.45, pied=0.001),
        "fleuri": B4.fleuri("fleuri", "#56763f", "#84a566", "#d98fc6"),
    }
    for nm in F.VITRES:
        M[nm] = m(nm, "#5d5fae", grain=0.0, ao=0.2, ao_min=0.7)
    return M


def placer(obs, face, d):
    """Pose sur une face des pièces faites pour un mur en y = 0 (le dehors vers -y, u le long de x)."""
    t = Vector((0, d, 0)) if face in ("avant", "arriere") else Vector((d, 0, 0))
    mw = Matrix.Translation(t) @ Matrix.Rotation(math.radians(ANGLE[face]), 4, "Z")
    for o in obs:
        o.matrix_world = mw @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obs


def boite(nom, x, y, z, mat, rond=0.0):
    return F.bloc(nom, x, y, z, mat, rond=rond, seg=1, cuts=0, amp=0)


def ogive(u, z0, larg, haut, n=2):
    """Le contour d'une fenêtre en arc brisé, de bas à gauche, dans le sens direct."""
    r = larg / 2
    zs = z0 + haut - 1.48 * r
    droite = [(u - 0.6 * r + 1.6 * r * math.cos(math.radians(68 * k / n)), zs + 1.6 * r * math.sin(math.radians(68 * k / n))) for k in range(n)]
    gauche = [(2 * u - x, z) for x, z in droite[::-1]]
    return [(u - r, z0), (u + r, z0)] + droite + [(u, z0 + haut)] + gauche


def cerclage(u, z0, larg, haut, mat, e=0.045, out=0.035):
    """Le cadre d'or en relief autour d'une ogive (dans le plan du mur y = 0)."""
    a = ogive(u, z0 + 0.004, larg - 0.01, haut - 0.008)
    b = ogive(u, z0 - e, larg + 2 * e, haut + 2.2 * e)
    bm = bmesh.new()
    v = [[bm.verts.new((q[0], yy, q[1])) for yy in (-out, 0.03)] for q in a + b]
    n = len(a)
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((v[k][0], v[j][0], v[n + j][0], v[n + k][0]))
        bm.faces.new((v[n + k][0], v[n + j][0], v[n + j][1], v[n + k][1]))
        bm.faces.new((v[j][0], v[k][0], v[k][1], v[j][1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = T.new_object("cerclage", bm)
    o.data.materials.append(mat)
    return o


def fenetre(corps, face, d, u, z0, larg, haut, M, fond=None):
    fond = fond or list(F.VITRES)[fenetre.n % len(F.VITRES)]
    fenetre.n += 1
    k = placer([F.profil("c_fen", ogive(u, z0, larg, haut), 1, 0.09, -0.25, M[fond])], face, d)[0]
    T.cut(corps, k)
    return placer([cerclage(u, z0, larg, haut, M["or"])], face, d)


fenetre.n = 0


def bandeaux(M):
    """Les bandeaux tout autour du L : socle d'or, briques bleues, filet d'or, larmier blanc, briques bleues, corniche d'or."""
    o = []
    for nom, z, d, mat in (("socle", (-0.02, 0.05), 0.03, "or"), ("bleu_bas", (0.05, 0.39), 0.018, "bleu"), ("filet", (0.39, 0.46), 0.035, "or"),
                           ("larmier", (1.35, 1.4), 0.03, "marbre"), ("bleu_haut", (1.41, 1.69), 0.018, "bleu")):
        o.append(F.prisme(nom, plan(d), z, M[mat], rond=0, cuts=0, amp=0))
    c = F.prisme("corniche", plan(0.05), (ZT - 0.06, ZT + 0.04), M["or"], rond=0, cuts=0, amp=0)
    T.cut(c, F.prisme("c_cor", plan(-0.1), (ZT - 0.2, ZT + 0.3), M["or"], rond=0, cuts=0, amp=0))
    o.append(c)
    return o


def porte(corps, bandes, M):
    x, w, h = PORTE_X, 0.54, 1.0
    def cut():      # T.cut consomme l'outil : un neuf à chaque coupe
        return boite("c_porte", (x - w / 2, x + w / 2), (YM0 - 0.3, YM0 + 0.08), (-0.05, h), M["porte"])
    for b in bandes:
        if b.name.split(".")[0] in ("socle", "bleu_bas", "filet"):
            T.cut(b, cut())
    T.cut(corps, cut())
    o = []
    # L'encadrement de marbre, en saillie.
    s = boite("encadrement", (x - w / 2 - 0.16, x + w / 2 + 0.16), (YM0 - 0.065, YM0 + 0.02), (-0.02, h + 0.13), M["marbre"])
    T.cut(s, boite("c_enc", (x - w / 2, x + w / 2), (YM0 - 0.3, YM0 + 0.3), (-0.1, h), M["marbre"]))
    o.append(B4.sans_dos(s))
    for a, b in ((x - w / 2 + 0.004, x - 0.004), (x + 0.004, x + w / 2 - 0.004)):
        o.append(boite("battant", (a, b), (YM0 + 0.02, YM0 + 0.06), (-0.02, h), M["porte"]))
    for a in (x - w / 2 + 0.01, x + w / 2 - 0.05):      # les fers d'or sur les bords
        o.append(boite("fer", (a, a + 0.04), (YM0 + 0.008, YM0 + 0.03), (0.05, h - 0.06), M["or"]))
    for xx in (x - 0.07, x + 0.07):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.04, minor_radius=0.01, major_segments=6, minor_segments=3,
                                         location=(xx, YM0 + 0.005, 0.52), rotation=(math.pi / 2, 0, 0))
        k = bpy.context.active_object
        k.data.materials.append(M["or"])
        o.append(k)
    return o


def rambarde(a, b, M, pas=0.24, poteau_a=True, poteau_b=True):
    """Une rambarde de terrasse : des piliers de marbre aux bouts, des balustres d'or, une main courante d'or."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d = b - a
    L = d.length
    o = []
    for p, ok in ((a, poteau_a), (b, poteau_b)):
        if ok:
            o.append(B4.sans_bas(boite("pilier", (p.x - 0.05, p.x + 0.05), (p.y - 0.05, p.y + 0.05), (ZT - 0.02, ZT + 0.33), M["marbre"])))
    n = max(2, round(L / pas))
    for k in range(1, n):
        p = a + d * (k / n)
        o.append(B4.baton((p.x, p.y, ZT), (p.x, p.y, ZT + 0.27), 0.018, M["or"], v=4, bout=False))
    u = d.normalized()
    c = (a + b) / 2
    rail = boite("main", (-L / 2 + 0.05, L / 2 - 0.05), (-0.03, 0.03), (ZT + 0.26, ZT + 0.3), M["or"])
    rail.matrix_world = Matrix.Translation((c.x, c.y, 0)) @ Matrix.Rotation(math.atan2(u.y, u.x), 4, "Z")
    T.activate(rail)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.append(rail)
    return o


def terrasses(M):
    i = 0.07
    tx0, tx1 = TOUR[0], TOUR[1]
    o = []
    o += rambarde((XW0 + i, YM1 - i), (XW0 + i, YW0 + i), M)
    o += rambarde((XW0 + i, YW0 + i), (XM0 + i, YW0 + i), M, poteau_a=False)
    o += rambarde((XM0 + i, YW0 + i), (XM0 + i, YM0 + i), M, poteau_a=False)
    o += rambarde((XM0 + i, YM0 + i), (XM1 - i, YM0 + i), M, poteau_a=False)
    o += rambarde((XM1 - i, YM0 + i), (XM1 - i, YM1 - i), M, poteau_a=False, pas=0.27)
    o += rambarde((XM1 - i, YM1 - i), (tx1, YM1 - i), M, poteau_a=False, poteau_b=False, pas=0.27)
    o += rambarde((tx0, YM1 - i), (XW0 + i, YM1 - i), M, poteau_a=False, poteau_b=False, pas=0.27)
    # Sur l'aile : une table ronde.
    o.append(F.tourne("table", [(0.0, ZT + 0.27), (0.17, ZT + 0.27), (0.17, ZT + 0.3), (0.0, ZT + 0.3)], (-0.78, 0.66), M["bois"], seg=10))
    for k in range(3):
        a = math.tau * k / 3 + 0.3
        o.append(B4.baton((-0.78 + 0.13 * math.cos(a), 0.66 + 0.13 * math.sin(a), ZT - 0.01), (-0.78 + 0.06 * math.cos(a), 0.66 + 0.06 * math.sin(a), ZT + 0.28),
                          0.016, M["bois"], v=4))
    # Sur le corps : un bassin bleu bordé d'or, une banquette, deux chaises, trois jarres.
    b = boite("bord_bassin", (0.1, 0.64), (-0.88, -0.38), (ZT - 0.02, ZT + 0.035), M["or"])
    T.cut(b, boite("c_bassin", (0.15, 0.59), (-0.83, -0.43), (ZT + 0.01, ZT + 0.2), M["bassin"]))
    o.append(b)
    o.append(boite("banquette", (0.8, 1.02), (-0.4, 0.2), (ZT + 0.12, ZT + 0.22), M["coussin"]))
    o.append(boite("banquette_bois", (0.78, 1.04), (-0.42, 0.22), (ZT - 0.01, ZT + 0.12), M["bois"]))
    o.append(boite("dossier", (0.98, 1.04), (-0.42, 0.22), (ZT + 0.12, ZT + 0.42), M["bois"]))
    for y in (-0.42, 0.16):
        o.append(boite("accoudoir", (0.78, 1.04), (y, y + 0.06), (ZT + 0.12, ZT + 0.3), M["bois"]))
    for x, y in ((-0.1, -0.85), (-0.1, -0.5)):
        o.append(boite("chaise", (x - 0.1, x + 0.1), (y - 0.1, y + 0.1), (ZT - 0.01, ZT + 0.2), M["bois"]))
        o.append(boite("chaise_dos", (x - 0.12, x - 0.07), (y - 0.1, y + 0.1), (ZT + 0.2, ZT + 0.45), M["bois"]))
    for x, y in ((-0.17, -0.06), (0.8, 0.42), (0.98, -0.95)):
        o += jarre(x, y, ZT, M)
    return o


def jarre(x, y, z, M, k=1.0):
    """Une jarre crème au col bleu : un seul tour, les faces du col prennent le bleu."""
    prof = [(0.0, 0.0), (0.075, 0.0), (0.125, 0.14), (0.085, 0.29), (0.085, 0.36), (0.0, 0.35)]
    o = F.tourne("jarre", [(r * k, z + q * k) for r, q in prof], (x, y), M["jarre"], seg=7)
    o.data.materials.append(M["bassin"])
    for f in o.data.polygons:
        if f.center.z > z + 0.285 * k:
            f.material_index = 1
    return [o]


def tour(M):
    x0, x1, y0, y1 = TOUR
    t = boite("tour", (x0, x1), (y0, y1), (1.86, ZTOUR), M["marbre"])
    o = [t]
    # La porte vers la terrasse (face -Y) et une fenêtre vers l'aile (face -X), en ogive cerclée d'or.
    o += fenetre(t, "avant", y0, (x0 + x1) / 2 + 0.05, ZT + 0.005, 0.34, 0.62, M, "seuil")
    o += fenetre(t, "gauche", x0, -(y0 + y1) / 2 - 0.1, ZT + 0.005, 0.3, 0.58, M, "seuil")
    for nom, z, d, mat in (("bleu_tour", (ZTOUR - 0.1, ZTOUR), 0.018, "bleu"), ("or_tour", (ZTOUR, ZTOUR + 0.05), 0.04, "or"),
                           ("chapeau", (ZTOUR + 0.05, ZTOUR + 0.14), 0.1, "marbre")):
        o.append(boite(nom, (x0 - d, x1 + d), (y0 - d, y1 + d), z, M[mat]))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    z0 = ZTOUR + 0.14
    dome = F.tourne("coupole", [(0.0, z0 - 0.01), (0.38, z0 - 0.01), (0.385, z0 + 0.1), (0.35, z0 + 0.23), (0.26, z0 + 0.34), (0.12, z0 + 0.42),
                                (0.0, z0 + 0.45)], (cx, cy), M["or"], seg=10)
    for e in dome.data.edges:      # à facettes, comme sur l'image
        e.use_edge_sharp = True
    o.append(dome)
    o.append(F.tourne("fleche", [(0.035, z0 + 0.43), (0.04, z0 + 0.48), (0.014, z0 + 0.66), (0.0, z0 + 0.74)], (cx, cy), M["or"], seg=5))
    return o


def jardin(M):
    o = []
    b = boite("margelle", (-1.62, -0.44), (-1.62, -0.7), (-0.02, 0.07), M["marbre"])
    T.cut(b, boite("c_eau", (-1.54, -0.52), (-1.54, -0.78), (0.035, 0.3), M["eau"]))
    o.append(B4.sans_bas(b))
    o += palmier(-0.66, -0.4, M)
    o.append(B4.buisson((-1.48, 0.38, 0.17), 0.25, M, 4))
    o.append(B4.buisson((-1.46, 0.8, 0.15), 0.21, M, 5))
    o.append(B4.buisson((-1.5, -0.04, 0.13), 0.18, M, 6))
    for x, y, a0 in ((-1.05, -0.4, 0.2), (-0.25, -1.5, 1.0), (1.0, -1.45, 0.5), (-1.72, -0.5, 0.8)):
        o.append(F.agave((x, y, 0.0), 0.13, 0.2, M, n=4, mat="feuille", a0=a0))
    for x in (PORTE_X - 0.15, PORTE_X + 0.15):
        o.append(B4.sans_bas(boite("pave", (x - 0.14, x + 0.14), (YM0 - 0.38, YM0 - 0.1), (-0.02, 0.025), M["dalle"])))
    o += jarre(1.38, -1.15, 0.0, M, k=1.15)
    return o


def palmier(x, y, M, h=1.05, graine=11):
    """Le palmier du jardin : un stipe épais à anneaux, huit grandes palmes arquées."""
    rnd = random.Random(graine)
    o = [F.tourne("stipe", [(0.095, -0.02), (0.08, h * 0.35), (0.072, h * 0.7), (0.058, h), (0.0, h + 0.04)], (x, y), M["tronc"], seg=6)]
    top = Vector((x, y, h))
    bm = bmesh.new()
    for k in range(8):
        a = 0.4 + math.tau * k / 8 + rnd.uniform(-0.15, 0.15)
        d = Vector((math.cos(a), math.sin(a), 0.0))
        t = Vector((-d.y, d.x, 0.0))
        L = rnd.uniform(0.46, 0.54)
        pts = []
        for s_ in range(4):
            q = s_ / 3
            c = top + d * (L * q) + Vector((0, 0, 0.14 * q - 0.36 * q * q))
            w = 0.15 * math.sin(math.pi * min(0.95, q * 0.9 + 0.08))
            pts.append((c + t * w + Vector((0, 0, -0.03)), c + Vector((0, 0, 0.015)), c - t * w + Vector((0, 0, -0.03))))
        vs = [[bm.verts.new(p) for p in r_] for r_ in pts]
        for a_, b_ in zip(vs, vs[1:]):
            bm.faces.new((a_[0], b_[0], b_[1], a_[1]))
            bm.faces.new((a_[1], b_[1], b_[2], a_[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        if f.normal.z < 0:
            f.normal_flip()
    p = T.new_object("palmes", bm)
    p.data.materials.append(M["palme"])
    o.append(p)
    return o


def maison():
    M = matieres()
    corps = F.prisme("corps", plan(0.0), (-0.05, ZT), M["marbre"], rond=0, cuts=0, amp=0)
    bandes = bandeaux(M)
    p = []
    for face, d, u in (("gauche", XW0, -(YW0 + YM1) / 2), ("avant", YW0, (XW0 + XM0) / 2), ("gauche", XM0, -(YW0 - 0.37)),
                       ("gauche", XM0, -(YW0 - 1.0)), ("droite", XM1, -0.55),
                       ("droite", XM1, 0.55)):    # au dos, rien : on le voit peu, les triangles vont ailleurs
        p += fenetre(corps, face, d, u, 0.5, 0.3, 0.66, M)
    p += porte(corps, bandes, M)
    p = [corps] + bandes + p
    p += tour(M)
    p += terrasses(M)
    p += jardin(M)
    for o in p:
        o.matrix_world = Matrix.Translation((SHIFT[0], SHIFT[1], 0)) @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    F.finir(p, NOM)


ROT = -53
TILT = 64


def apercu(path):
    sc = bpy.context.scene
    sol_ = bpy.data.objects.get("sol")
    if sol_ and not sol_.data.materials:
        m = bpy.data.materials.new("sol_gris")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.62, 0.62, 1)
        sol_.data.materials.append(m)
    if sc.world is None or sc.world.name != "w":
        w = bpy.data.worlds.new("w")
        w.use_nodes = True
        w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.75, 0.78, 1)
        w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
        sc.world = w
    if "Sun" not in bpy.data.objects:
        bpy.ops.object.light_add(type="SUN", rotation=(math.radians(40), math.radians(-25), math.radians(-60)))
        bpy.context.active_object.data.energy = 3.2
        bpy.context.active_object.data.angle = math.radians(8)
    if "Camera" in bpy.data.objects:
        bpy.data.objects.remove(bpy.data.objects["Camera"])
    bpy.ops.object.camera_add(rotation=(math.radians(TILT), 0, math.radians(ROT)))
    cam = bpy.context.active_object
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 4.9
    d = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
    cam.location = Vector((SHIFT[0], SHIFT[1] - 0.2, 1.6)) - d * 20
    sc.camera = cam
    sc.render.resolution_x = sc.render.resolution_y = 1000
    sc.cycles.samples = 48
    sc.render.filepath = path
    sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    T.reset()
    maison()
    if "--apercu" in T.ARGS:
        apercu(T.ARGS[T.ARGS.index("--apercu") + 1])
    if "--dos" in T.ARGS:
        ROT = 127
        apercu(T.ARGS[T.ARGS.index("--dos") + 1])
