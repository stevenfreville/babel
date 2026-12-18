"""La grande maison de brique du style B (art/styles-maisons/b-niveaux/niveau4.jpg), refaite à la main, pièce par pièce.

Deux étages d'argile et de briques, un bandeau entre les deux, un balcon de bois sur poteaux devant la façade, une
petite tour au toit en pointe à l'angle de la terrasse, deux palmiers en pot, des buissons fleuris en jardinières,
un feu, du lierre fleuri qui pend du parapet. Même poids que les autres niveaux, autant que possible.
Repère : la porte vers -Y (+Z dans le jeu), l'origine au sol au centre du lot.
Lancer : blender -b --factory-startup -P maison_b4.py [-- --apercu chemin.png] [--dos chemin.png] [--pieces]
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

R = 0.98           # demi-côté du corps (carré)
BAND = (1.02, 1.1)  # le bandeau entre les étages
Z1 = 1.115         # le plancher du balcon
COR = (2.14, 2.22)  # la corniche sous le parapet
ZS = 2.2           # le sol de la terrasse
PH = 2.44          # le haut du parapet
PT = 0.14          # son épaisseur
TOUR = (R - 0.7, R + 0.012, -R - 0.012, -R + 0.7)   # x0, x1, y0, y1
ZTOUR = 3.25
BAL = 0.55         # la profondeur du balcon
NOM = T.arg("--nom", "maison-b4")
SHIFT = (0.05, 0.12)
ANGLE = {"avant": 0, "gauche": -90, "droite": 90, "arriere": 180}


def fleuri(nom, sombre, clair, rose, part=0.2, echelle=8.0):
    """Feuillage piqué de fleurs roses : un bruit du sombre au clair, et des taches roses (Voronoi)."""
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    n, l = nt.nodes, nt.links
    tc = n.new("ShaderNodeTexCoord")
    nz = n.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 9.0
    nz.inputs["Detail"].default_value = 2.0
    l.new(tc.outputs["Object"], nz.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.38
    ramp.color_ramp.elements[0].color = T.lin(sombre)
    ramp.color_ramp.elements[1].position = 0.62
    ramp.color_ramp.elements[1].color = T.lin(clair)
    l.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    vo = n.new("ShaderNodeTexVoronoi")
    vo.inputs["Scale"].default_value = echelle
    l.new(tc.outputs["Object"], vo.inputs["Vector"])
    f = n.new("ShaderNodeMath")
    f.operation = "LESS_THAN"
    f.inputs[1].default_value = part
    l.new(vo.outputs["Distance"], f.inputs[0])
    inv = n.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    l.new(f.outputs[0], inv.inputs[1])
    a = n.new("ShaderNodeVectorMath")
    a.operation = "SCALE"
    l.new(ramp.outputs["Color"], a.inputs[0])
    l.new(inv.outputs[0], a.inputs["Scale"])
    pk = n.new("ShaderNodeRGB")
    pk.outputs[0].default_value = T.lin(rose)
    b = n.new("ShaderNodeVectorMath")
    b.operation = "SCALE"
    l.new(pk.outputs[0], b.inputs[0])
    l.new(f.outputs[0], b.inputs["Scale"])
    s = n.new("ShaderNodeVectorMath")
    s.operation = "ADD"
    l.new(a.outputs["Vector"], s.inputs[0])
    l.new(b.outputs["Vector"], s.inputs[1])
    T.shade(nt, T._grain(nt, s.outputs["Vector"], 0.04, 6.0), 0.35, 0.55)
    for node in nt.nodes:
        if node.type == "MAP_RANGE" and abs(node.inputs["From Max"].default_value - 0.7) < 1e-4 \
                and abs(node.inputs["To Min"].default_value - 0.8) < 1e-4:
            node.inputs["From Max"].default_value = 0.001
            node.inputs["To Min"].default_value = 0.86
    return mat


def matieres():
    m = F.matiere
    M = {
        "argile": m("argile", "#b47a60", grain=0.03, scale=3.0),
        "toit": m("toit", "#c99a76", grain=0.04, scale=5.0, pied=0.001),
        "tuile": m("tuile", "#d3b38a", grain=0.03, scale=5.0, pied=0.001),
        "brique": m("brique", "#b0614a", grain=0.05, scale=8.0, ao=0.3),
        "cadre": m("cadre", "#7e4b37", grain=0.08, scale=9.0, ao=0.25, pied=0.001),
        "bois": m("bois", "#6b4433", grain=0.08, scale=9.0, ao=0.25),
        "balcon": m("balcon", "#8f5c44", grain=0.07, scale=9.0, ao=0.25),
        "porte": m("porte", "#5a3d30", grain=0.06, scale=10.0, ao=0.15, ao_min=0.6, pied=0.001),
        "pot": m("pot", "#c46f4c", grain=0.04, scale=6.0, ao=0.25, pied=0.001),
        "bac": m("bac", "#9a5a40", grain=0.05, scale=6.0, ao=0.3, pied=0.001),
        "feuille": m("feuille", "#5f8c4f", grain=0.05, scale=6.0, ao=0.2, ao_min=0.66, pied=0.001),
        "palme": m("palme", "#8a9f74", grain=0.04, scale=6.0, ao=0.2, ao_min=0.7, pied=0.001),
        "tronc": m("tronc", "#8a5a3c", grain=0.08, scale=12.0, ao=0.2, ao_min=0.6, pied=0.001),
        "pierre": m("pierre", "#c4b5ac", grain=0.05, scale=5.0, ao=0.3, pied=0.001),
        "feu": m("feu", "#ffb250", grain=0.0, ao=0.05, ao_min=0.95, pied=0.001),
        "jarre": m("jarre", "#a3ad92", grain=0.03, scale=5.0, ao=0.25, pied=0.001),
        "fleuri": fleuri("fleuri", "#56763f", "#84a566", "#d98fc6"),
    }
    for nm in F.VITRES:
        M[nm] = m(nm, "#2b2f55", grain=0.0, ao=0.2, ao_min=0.7)
    return M


def tourner(obs, deg):
    rot = Matrix.Rotation(math.radians(deg), 4, "Z")
    for o in obs:
        o.matrix_world = rot @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obs


def boite(nom, x, y, z, mat, rond=0.0, seg=1):
    return F.bloc(nom, x, y, z, mat, rond=rond, seg=seg, cuts=0, amp=0)


def baton(a, b, r, mat, v=6, bout=True):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=v, location=(a + b) / 2,
                                        end_fill_type="NGON" if bout else "NOTHING")
    o = bpy.context.active_object
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    T.activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    o.data.materials.append(mat)
    return o


def sans_bas(o):
    """Enlève le dessous d'une pièce posée au sol."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.9], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return o


def sans_dos(o, ny=0.9):
    """Enlève la face arrière (+Y) d'une pièce plaquée sur la façade : on ne la voit jamais."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > ny], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return o


# --- Les façades -------------------------------------------------------------------------------------
# Chaque pièce de façade est faite pour la face avant (mur en y = -R, u le long de x) puis tournée.

def percer(corps, face, u, z0, larg, haut, cintre=False, creux=0.08, M=None, mat="window"):
    k = tourner([F.profil("c_fen", F.arche(u, z0, larg, haut, cintre), 1, -R + creux, -R - 0.25, M[mat] if mat != "window" else M[list(F.VITRES)[0]])], ANGLE[face])[0]
    T.cut(corps, k)


def cadre(face, u, z0, larg, haut, M, e=0.05, out=0.04):
    """Un cadre de bois droit, en relief autour d'une fenêtre (une boîte évidée)."""
    c = boite("cadre", (u - larg / 2 - e, u + larg / 2 + e), (-R - out, -R + 0.03), (z0 - e, z0 + haut + e), M["cadre"])
    T.cut(c, boite("c_cadre", (u - larg / 2 + 0.006, u + larg / 2 - 0.006), (-R - 0.3, -R + 0.3), (z0 + 0.006, z0 + haut - 0.006), M["cadre"]))
    return tourner([sans_dos(c)], ANGLE[face])


def fenetre(corps, face, u, z0, M, larg=0.22, haut=0.34):
    percer(corps, face, u, z0, larg, haut, M=M)
    return cadre(face, u, z0, larg, haut, M)


def brique(u, z, M, out, w=0.24, h=0.085, y0=-R):
    return sans_dos(boite("brique", (u - w / 2, u + w / 2), (y0 - out, y0 + 0.02), (z - h / 2, z + h / 2), M["brique"]))


def briques(face, pts, M, y0=-R):
    # Deux briques voisines à la même profondeur cuiraient un trait noir : on alterne.
    return tourner([brique(u, z, M, 0.032 if k % 2 == 0 else 0.022, y0=y0) for k, (u, z) in enumerate(pts)], ANGLE[face])


def porte(corps, x, z0, larg, haut, M):
    """Une porte de planches sombres dans un cadre de bois, en retrait dans le mur avant."""
    T.cut(corps, boite("c_porte", (x - larg / 2, x + larg / 2), (-R - 0.2, -R + 0.08), (z0 - 0.02, z0 + haut), M["porte"]))
    o = []
    n = 3
    w = larg / n
    for k in range(n):
        o.append(boite("planche", (x - larg / 2 + k * w + 0.004, x - larg / 2 + (k + 1) * w - 0.004), (-R + 0.03, -R + 0.07), (z0 - 0.02, z0 + haut), M["porte"]))
    e = 0.05
    for a in (x - larg / 2 - e, x + larg / 2):
        o.append(sans_dos(boite("montant", (a, a + e), (-R - 0.04, -R + 0.02), (z0 - 0.02, z0 + haut + e), M["cadre"])))
    o.append(sans_dos(boite("linteau", (x - larg / 2 - e - 0.04, x + larg / 2 + e + 0.04), (-R - 0.05, -R + 0.02), (z0 + haut, z0 + haut + 0.07), M["cadre"])))
    return o


def corps_et_bandeaux(M):
    c = boite("corps", (-R, R), (-R, R), (-0.1, ZS), M["argile"], rond=0.05)
    b = [boite("bandeau", (-R - 0.05, R + 0.05), (-R - 0.05, R + 0.05), BAND, M["argile"], rond=0.02),
         boite("corniche", (-R - 0.06, R + 0.06), (-R - 0.06, R + 0.06), COR, M["argile"], rond=0.02)]
    p = boite("parapet", (-R, R), (-R, R), (COR[0], PH), M["argile"])
    T.cut(p, boite("c_par", (-R + PT, R - PT), (-R + PT, R - PT), (COR[0] - 0.2, PH + 0.3), M["argile"]))
    T.bevel(p, 0.035, 1, 50.0)
    T.apply_all(p)
    sol = boite("sol_toit", (-R + PT - 0.01, R - PT + 0.01), (-R + PT - 0.01, R - PT + 0.01), (ZS - 0.03, ZS + 0.012), M["toit"])
    return c, b + [p, sol]


def tour(M):
    x0, x1, y0, y1 = TOUR
    t = boite("tour", (x0, x1), (y0, y1), (COR[0], ZTOUR), M["argile"], rond=0.025)
    F.fenetre(t, (y0 + y1) / 2, ZS + 0.03, (x0, -1), 0, 0.22, 0.52, cintre=True, creux=0.12, M=M)      # la porte, vers la terrasse
    F.fenetre(t, (x0 + x1) / 2 + 0.06, ZS + 0.55, (y0, -1), 1, 0.13, 0.25, cintre=True, creux=0.08, M=M)   # une lucarne, en façade
    o = [t, boite("chapeau", (x0 - 0.05, x1 + 0.05), (y0 - 0.05, y1 + 0.05), (ZTOUR - 0.02, ZTOUR + 0.06), M["tuile"], rond=0.015)]
    h = (x1 - x0) / 2 + 0.06
    pyr = F.tourne("pointe", [(0.0, ZTOUR + 0.05), (h * math.sqrt(2), ZTOUR + 0.05), (h * math.sqrt(2) - 0.02, ZTOUR + 0.1), (0.0, ZTOUR + 0.58)], (0, 0), M["tuile"], seg=4)
    pyr.matrix_world = Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, 0)) @ Matrix.Rotation(math.pi / 4, 4, "Z")
    T.activate(pyr)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.append(pyr)
    return o


def balcon(M):
    o = []
    x0, x1 = -R, R + 0.1
    y0 = -R - BAL
    o.append(boite("plancher", (x0, x1), (y0, -R + 0.02), (Z1 - 0.06, Z1), M["cadre"]))
    o.append(boite("longrine", (x0, x1), (y0 + 0.01, y0 + 0.1), (Z1 - 0.15, Z1 - 0.06), M["balcon"]))
    haut = Z1 + 0.42
    for x in (x0 + 0.04, -0.33, 0.37, x1 - 0.04):
        o.append(boite("poteau", (x - 0.04, x + 0.04), (y0 + 0.02, y0 + 0.1), (-0.02, haut), M["balcon"]))
    o.append(boite("main", (x0, x1), (y0 + 0.01, y0 + 0.11), (haut, haut + 0.05), M["balcon"]))
    for x in (x0 + 0.01, x1 - 0.01):
        o.append(boite("main", (x - 0.04, x + 0.04), (y0 + 0.02, -R), (haut, haut + 0.05), M["balcon"]))
    # Les barreaux : devant, et sur les deux bouts.
    n = 12
    for k in range(1, n):
        x = x0 + (x1 - x0) * k / n
        o.append(baton((x, y0 + 0.06, Z1 - 0.01), (x, y0 + 0.06, haut + 0.01), 0.018, M["balcon"], v=4, bout=False))
    for x in (x0 + 0.01, x1 - 0.01):
        for k in range(1, 4):
            y = y0 + (-R - y0) * k / 4
            o.append(baton((x, y, Z1 - 0.01), (x, y, haut + 0.01), 0.018, M["balcon"], v=4, bout=False))
    return o


def treillis(u, z0, larg, haut, M):
    """La fenêtre à claire-voie de l'étage : des barreaux croisés dans l'ouverture."""
    o = []
    for k in (1, 2):
        x = u - larg / 2 + larg * k / 3
        o.append(boite("treillis", (x - 0.012, x + 0.012), (-R - 0.005, -R + 0.03), (z0, z0 + haut), M["cadre"]))
    for k in (1, 2):
        z = z0 + haut * k / 3
        o.append(boite("treillis", (u - larg / 2, u + larg / 2), (-R - 0.005, -R + 0.03), (z - 0.012, z + 0.012), M["cadre"]))
    return o


def lierre(face, u0, u1, longs, M, graine):
    """Du lierre fleuri : une bande posée sur le parapet, au bord déchiqueté, et des mèches qui pendent sur la
    façade, chacune plus ou moins longue, un peu ondulée, effilée au bout."""
    rnd = random.Random(graine)
    bm = bmesh.new()
    n = max(3, int((u1 - u0) / 0.07))
    haut = []
    for i in range(n + 1):
        u = u0 + (u1 - u0) * i / n
        haut.append((bm.verts.new((u, -R + PT * 0.6, PH + 0.03)), bm.verts.new((u, -R - 0.03, PH + 0.025)),
                     bm.verts.new((u, -R - 0.035, PH - rnd.uniform(0.08, 0.26)))))
    for a_, b_ in zip(haut, haut[1:]):
        bm.faces.new((a_[0], a_[1], b_[1], b_[0]))
        bm.faces.new((a_[1], a_[2], b_[2], b_[1]))
    m = max(3, int((u1 - u0) / 0.125))
    for k in range(m):
        u = u0 + (u1 - u0) * (k + rnd.uniform(0.2, 0.8)) / m
        t = (k + 0.5) / m
        L = 0.2 + longs * (0.3 + 0.7 * math.sin(math.pi * t)) * rnd.uniform(0.3, 1.0)
        w = rnd.uniform(0.07, 0.11)
        rang = []
        for j in range(5):
            q = j / 4
            z = PH - 0.04 - L * q
            y = -R - 0.04 - (0.045 if z < COR[1] + 0.03 else 0.0)
            du = 0.025 * math.sin(q * 5 + k)
            ww = w * (1.0 - 0.6 * q) * (1.3 if j % 2 else 0.8)
            rang.append((bm.verts.new((u + du - ww, y, z)), bm.verts.new((u + du + ww, y, z))))
        for a_, b_ in zip(rang, rang[1:]):
            bm.faces.new((a_[0], a_[1], b_[1], b_[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:      # vers le dehors et vers le ciel
        if f.normal.z < -0.5 or f.normal.y > 0.3:
            f.normal_flip()
    o = T.new_object("lierre", bm)
    o.data.materials.append(M["fleuri"])
    return tourner([o], ANGLE[face])


def pot(x, y, z, M, a0=0.0, k=1.2, plante=True):
    prof = [(0.0, 0.0), (0.075, 0.0), (0.12, 0.12), (0.13, 0.165), (0.0, 0.15)]
    o = [F.tourne("pot", [(r * k, z + q * k) for r, q in prof], (x, y), M["pot"], seg=6)]
    if plante:
        o.append(F.agave((x, y, z + 0.15 * k), 0.18 * k, 0.3 * k, M, n=4, mat="feuille", a0=a0))
    return o


def palmier(x, y, z, M, h=0.85, a0=0.0, graine=1):
    """Un palmier en pot : un stipe à cinq pans, sept palmes arquées en V léger."""
    rnd = random.Random(graine)
    o = pot(x, y, z, M, k=1.35, plante=False)
    z0 = z + 0.19
    o.append(F.tourne("stipe", [(0.05, z0), (0.042, z0 + h * 0.5), (0.033, z0 + h), (0.0, z0 + h + 0.03)], (x, y), M["tronc"], seg=5))
    top = Vector((x, y, z0 + h))
    bm = bmesh.new()
    for k in range(7):
        a = a0 + math.tau * k / 7 + rnd.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0.0))
        t = Vector((-d.y, d.x, 0.0))
        L = rnd.uniform(0.42, 0.52)
        pts = []
        for s in range(4):
            q = s / 3
            c = top + d * (L * q) + Vector((0, 0, 0.12 * q - 0.3 * q * q))
            w = 0.1 * math.sin(math.pi * min(0.95, q * 0.9 + 0.08))
            pts.append((c + t * w + Vector((0, 0, -0.02)), c + Vector((0, 0, 0.012)), c - t * w + Vector((0, 0, -0.02))))
        vs = [[bm.verts.new(p) for p in r] for r in pts]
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


def buisson(c, r, M, graine):
    rnd = random.Random(graine)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=(0, 0, 0))
    o = bpy.context.active_object
    for v in o.data.vertices:
        k = rnd.uniform(0.95, 1.04)
        v.co = Vector((v.co.x * r * k, v.co.y * r * k, max(v.co.z, -0.55) * r * 0.85 * k))
    o.location = c
    T.activate(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.materials.append(M["fleuri"])
    return o


def bac(x, y, z, M):
    b = boite("bac", x, y, (z - 0.02, z + 0.16), M["bac"])
    T.cut(b, boite("c_bac", (x[0] + 0.04, x[1] - 0.04), (y[0] + 0.04, y[1] - 0.04), (z + 0.1, z + 0.4), M["bac"]))
    return b


def terrasse(M):
    o = []
    o += palmier(-0.66, 0.6, ZS, M, h=0.82, a0=0.2, graine=3)
    o += palmier(0.36, 0.64, ZS, M, h=0.95, a0=0.6, graine=5)
    o.append(bac((-0.47, 0.17), (0.5, 0.82), ZS, M))
    o.append(buisson((-0.32, 0.67, ZS + 0.27), 0.2, M, 1))
    o.append(buisson((0.0, 0.69, ZS + 0.28), 0.21, M, 2))
    o.append(bac((0.5, 0.83), (-0.22, 0.42), ZS, M))
    o.append(buisson((0.66, 0.1, ZS + 0.28), 0.2, M, 3))
    # Le feu : un cercle de pierres, une flamme.
    o.append(F.tourne("foyer", [(0.1, ZS), (0.2, ZS), (0.19, ZS + 0.06), (0.13, ZS + 0.065), (0.11, ZS + 0.02)], (-0.2, -0.2), M["pierre"], seg=8))
    for dx, dy, h, rr in ((0.0, 0.0, 0.3, 0.075), (0.05, -0.04, 0.2, 0.05), (-0.05, 0.03, 0.17, 0.05)):
        o.append(F.tourne("flamme", [(0.0, ZS + 0.01), (rr, ZS + 0.04), (rr * 0.7, ZS + h * 0.5), (0.0, ZS + h)], (-0.2 + dx, -0.2 + dy), M["feu"], seg=5))
    # Une pierre plate posée sur le parapet, côté gauche.
    o.append(boite("dalle", (-R - 0.03, -R + 0.32), (-0.72, -0.36), (PH, PH + 0.06), M["pierre"]))
    return o


def sol(M):
    o = []
    for x, y, a, b in ((0.05, -R - 0.22, 0.17, 0.12), (0.32, -R - 0.3, 0.12, 0.1), (-0.05, -R - 0.5, 0.15, 0.11), (0.25, -R - 0.58, 0.14, 0.1)):
        o.append(sans_bas(boite("pave", (x - a, x + a), (y - b, y + b), (-0.02, 0.025), M["pierre"])))
    o.append(F.tourne("jarre", [(0.0, 0.0), (0.08, 0.0), (0.115, 0.12), (0.08, 0.25), (0.05, 0.3), (0.06, 0.33), (0.0, 0.32)],
                      (-R - 0.17, -R + 0.22), M["jarre"], seg=6))
    o += pot(-R + 0.14, -R - 0.25, 0.0, M, a0=0.3)
    o += pot(R - 0.04, -R - 0.26, 0.0, M, a0=1.0)
    for k, z in enumerate((0.05, 0.05, 0.13)):    # du bois coupé, près de la porte
        y = -R - 0.13 - (0.1 * k if k < 2 else 0.05)
        o.append(baton((0.42, y, z), (0.74, y, z), 0.05, M["bois"], v=5))
    return o


def maison():
    M = matieres()
    corps, p = corps_et_bandeaux(M)
    # Le rez-de-chaussée.
    p += porte(corps, 0.05, 0.0, 0.38, 0.92, M)
    p += fenetre(corps, "avant", -0.55, 0.45, M, 0.2, 0.3)
    p += fenetre(corps, "avant", 0.55, 0.45, M, 0.2, 0.3)
    # L'étage : la porte du balcon, la fenêtre à claire-voie, les fenêtres bleues des côtés.
    p += porte(corps, -0.45, Z1, 0.34, 0.8, M)
    percer(corps, "avant", 0.37, Z1 + 0.36, 0.3, 0.4, M=M)
    p += cadre("avant", 0.37, Z1 + 0.36, 0.3, 0.4, M)
    p += treillis(0.37, Z1 + 0.36, 0.3, 0.4, M)
    p += fenetre(corps, "gauche", -0.39, Z1 + 0.3, M, 0.2, 0.36)
    p += fenetre(corps, "gauche", 0.39, Z1 + 0.3, M, 0.2, 0.36)
    p += fenetre(corps, "droite", 0.0, Z1 + 0.3, M, 0.2, 0.36)
    p += fenetre(corps, "arriere", -0.45, Z1 + 0.3, M, 0.2, 0.36)
    p += fenetre(corps, "arriere", 0.45, Z1 + 0.3, M, 0.2, 0.36)
    p.insert(0, corps)
    p += tour(M)
    p += balcon(M)
    p += briques("avant", [(-0.85, 0.2), (-0.7, 0.13), (0.75, 0.82), (-0.85, 1.32), (0.05, 1.55), (-0.75, 1.92)], M)
    p += briques("avant", [(0.55, 2.62), (0.42, 2.55)], M, y0=-R - 0.012)   # la tour
    p += briques("gauche", [(0.8, 0.25), (0.66, 0.17), (0.2, 0.6), (-0.55, 0.85), (-0.7, 0.93), (0.0, 1.42)], M)
    p += briques("droite", [(-0.7, 0.25), (0.3, 0.6), (-0.4, 1.85)], M)
    p += briques("arriere", [(-0.6, 0.3), (0.0, 0.62), (0.1, 1.9)], M)
    p += lierre("gauche", -0.98, 0.2, 0.75, M, 7)
    p += lierre("avant", -0.38, 0.28, 0.55, M, 9)
    p += terrasse(M)
    p += pot(-R + 0.26, -R - 0.2, Z1, M, a0=0.5)
    p += pot(R - 0.12, -R - 0.27, Z1, M, a0=1.3)
    p += sol(M)
    for o in p:
        o.matrix_world = Matrix.Translation((SHIFT[0], SHIFT[1], 0)) @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    F.finir(p, NOM)


ROT = -29
TILT = 62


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
    cam.data.ortho_scale = 4.6
    d = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
    cam.location = Vector((SHIFT[0], SHIFT[1] - 0.2, 1.65)) - d * 20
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
        ROT = 151
        apercu(T.ARGS[T.ARGS.index("--dos") + 1])
