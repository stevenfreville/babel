"""La cabane du style B (art/styles-maisons/b-niveaux/niveau1.jpg), refaite à la main, pièce par pièce.

Murs de roseaux tenus par des poteaux, toit à deux pentes en palmes (deux rangs aux bords déchiquetés), porte
entrouverte, une fenêtre sur le côté, une jarre et trois pierres. Même poids que maison_b3.py (environ 2 500 triangles).
Repère : la porte vers -Y (+Z dans le jeu), le faîtage le long de y, l'origine au sol au centre du lot.
Lancer : blender -b --factory-startup -P maison_b1.py [-- --apercu chemin.png] [--dos chemin.png]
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

W = 0.95           # demi-largeur (le pignon, la porte)
D = 0.85           # demi-profondeur
ZE = 1.28          # le haut des murs de côté (sous le toit)
ZR = 1.92          # le haut du pignon (sous le toit)
PENTE = (ZR - ZE) / W
EP = 0.055         # épaisseur d'un rang de palmes
OV = 0.08          # le toit dépasse sur les côtés
OG = 0.24          # et devant, derrière
PORTE = (0.27, 1.0)   # demi-largeur, hauteur
NOM = T.arg("--nom", "maison-b1")
SHIFT = (0.0, 0.1)


def matieres():
    m = F.matiere
    M = {
        "poteau": m("poteau", "#7a4a36", grain=0.08, scale=9.0, ao=0.25),
        "palme": m("palme", "#86946f", grain=0.04, scale=5.0, ao=0.35, ao_min=0.55, pied=0.001),
        "palme2": m("palme2", "#7a8865", grain=0.04, scale=5.0, ao=0.35, ao_min=0.55, pied=0.001),
        "dedans": m("dedans", "#3a2e2c", grain=0.0, ao=0.1, ao_min=0.8),
        **{n: m(n, "#3a2e2c", grain=0.0, ao=0.1, ao_min=0.8) for n in F.VITRES},   # le fond des fenêtres : il s'allume la nuit
        "porte": m("porte", "#4a4252", grain=0.06, scale=10.0, ao=0.2, ao_min=0.6),
        "jarre": m("jarre", "#b8654a", grain=0.04, scale=6.0, ao=0.25, pied=0.001),
        "pierre": m("pierre", "#a9a39c", grain=0.05, scale=4.0, ao=0.3, pied=0.001),
        "herbe": m("herbe", "#7f9a62", grain=0.05, scale=6.0, ao=0.2, ao_min=0.66, pied=0.001),
        "roseau": roseau("roseau", "#957552", "#c4a26c"),
    }
    return M


def roseau(nom, sombre, clair):
    """Les murs de roseaux : des bandes verticales irrégulières, du clair au sombre, sur toutes les faces."""
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    n, l = nt.nodes, nt.links
    tc = n.new("ShaderNodeTexCoord")
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], sep.inputs[0])
    add = n.new("ShaderNodeMath")
    add.operation = "ADD"
    l.new(sep.outputs["X"], add.inputs[0])
    l.new(sep.outputs["Y"], add.inputs[1])
    mul = n.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 9.0
    l.new(add.outputs[0], mul.inputs[0])
    mz = n.new("ShaderNodeMath")
    mz.operation = "MULTIPLY"
    mz.inputs[1].default_value = 0.8
    l.new(sep.outputs["Z"], mz.inputs[0])
    comb = n.new("ShaderNodeCombineXYZ")
    l.new(mul.outputs[0], comb.inputs[0])
    l.new(mz.outputs[0], comb.inputs[1])
    nz = n.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.0
    nz.inputs["Detail"].default_value = 2.5
    l.new(comb.outputs[0], nz.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.36
    ramp.color_ramp.elements[0].color = T.lin(sombre)
    ramp.color_ramp.elements[1].position = 0.64
    ramp.color_ramp.elements[1].color = T.lin(clair)
    l.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    T.shade(nt, T._grain(nt, ramp.outputs["Color"], 0.04, 6.0), 0.45, 0.45)
    for node in nt.nodes:
        if node.type == "MAP_RANGE" and abs(node.inputs["From Max"].default_value - 0.7) < 1e-4 \
                and abs(node.inputs["To Min"].default_value - 0.8) < 1e-4:
            node.inputs["From Max"].default_value = 0.22
            node.inputs["To Min"].default_value = 0.86
    return mat


def baton(a, b, r, mat, v=None, bout=False):
    """Un poteau ou une traverse : un cylindre à six pans de a à b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    v = v or (8 if r >= 0.04 else 6)
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=v, location=(a + b) / 2,
                                        end_fill_type="NGON" if bout else "NOTHING")
    o = bpy.context.active_object
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    T.activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    o.data.materials.append(mat)
    return o


def corps(M):
    """Le volume des murs : un pentagone (le pignon) poussé le long de y, en roseaux."""
    pts = [(-W, -0.05), (W, -0.05), (W, ZE), (0.0, ZR), (-W, ZE)]
    c = F.profil("murs", pts, 1, -D, D, M["roseau"])
    # La porte, une fenêtre de chaque côté : l'intérieur est sombre.
    T.cut(c, T.box("c_porte", (0, -D, PORTE[1] / 2 - 0.02), (2 * PORTE[0], 0.9, PORTE[1] + 0.04), M["dedans"]))
    T.cut(c, T.box("c_fen", (-W, 0.22, 0.88), (0.3, 0.3, 0.36), M["window_a"]))
    T.cut(c, T.box("c_fen2", (W, -0.25, 0.88), (0.3, 0.3, 0.36), M["window_b"]))
    return c


def charpente(M):
    """Les poteaux, les traverses, les bois du pignon et des fenêtres."""
    P = M["poteau"]
    o = []
    e = 0.025      # les bois dépassent un peu des roseaux
    for x in (-W, W):
        for y in (-D, D):
            o.append(baton((x, y, -0.02), (x, y, ZE + 0.03), 0.058, P))
        o.append(baton((x, 0.0 if x > 0 else -0.25, -0.02), (x, 0.0 if x > 0 else -0.25, ZE), 0.04, P))
    for y in (-D, D):
        sy = -1 if y < 0 else 1
        o.append(baton((-W - 0.03, y + sy * e, ZE - 0.02), (W + 0.03, y + sy * e, ZE - 0.02), 0.035, P))   # la poutre du pignon
        o.append(baton((0, y + sy * e, ZE - 0.02), (0, y + sy * e, ZR - 0.02), 0.035, P))                # le poinçon
        for s in (-1, 1):   # les chevrons au bord du pignon
            o.append(baton((s * (W + 0.12), y + sy * 2 * e, ZE - 0.12 * PENTE), (0, y + sy * 2 * e, ZR + 0.02), 0.03, P, bout=True))
        xs = [(-W, -PORTE[0] - 0.05), (PORTE[0] + 0.05, W)] if y < 0 else [(-W, W)]
        if y < 0:
            o.append(baton((-W, y + sy * e, PORTE[1] + 0.02), (W, y + sy * e, PORTE[1] + 0.02), 0.03, P))
        for z in (0.3, 0.72):
            for a, b in xs:
                o.append(baton((a, y + sy * e, z), (b, y + sy * e, z), 0.028, P))
    for x in (-W, W):
        sx = -1 if x < 0 else 1
        for z in (0.3, 0.72):
            o.append(baton((x + sx * e, -D, z), (x + sx * e, D, z), 0.028, P))
        o.append(baton((x + sx * e, -D, ZE - 0.03), (x + sx * e, D, ZE - 0.03), 0.032, P))
    for x in (-PORTE[0] - 0.03, PORTE[0] + 0.03):   # les montants de la porte
        o.append(baton((x, -D - e, -0.02), (x, -D - e, ZE - 0.02), 0.04, P))
    # Le cadre de la fenêtre de côté.
    for x, yc in ((-W - e, 0.22), (W + e, -0.25)):
        for z in (0.69, 1.07):
            o.append(baton((x, yc - 0.18, z), (x, yc + 0.18, z), 0.022, P, bout=True))
        for dy in (-0.16, 0.16):
            o.append(baton((x, yc + dy, 0.67), (x, yc + dy, 1.09), 0.022, P, bout=True))
    return o


def rang(s, u0, u1, y0, y1, h, mat, graine, fentes=0.3, pointe=1.0):
    """Un rang de palmes sur la pente du côté s, de u0 (près du faîte) à u1 (son bord déchiqueté) ; u : la distance
    au faîte mesurée à plat, h : sa hauteur au-dessus de la pente. Le bord : des pointes de largeur et de longueur
    au hasard, et des fentes étroites qui remontent dans le rang (on y voit le rang du dessous, dans l'ombre). Les
    deux bouts aussi sont déchiquetés. Chaque point est un peu levé ou baissé : des facettes, comme sur l'image."""
    rnd = random.Random(graine)
    j = lambda: rnd.uniform(-0.03, 0.025)
    bas = []          # le bord bas, de y1 vers y0
    v = y1
    while v > y0 + 0.12:
        if rnd.random() < fentes and v < y1 - 0.2 and v > y0 + 0.25:
            w = rnd.uniform(0.07, 0.1)
            bas.append((u1 + 0.02, v, j()))
            bas.append((max(u0 + 0.12, u1 - rnd.uniform(0.2, 0.36)), v - w / 2, j()))
            v -= w
        else:
            larg = rnd.uniform(0.15, 0.3)
            long = (rnd.uniform(0.07, 0.16) + (0.16 if rnd.random() < 0.25 else 0.0)) * pointe
            bas.append((u1 - rnd.uniform(0.0, 0.05), v, j()))
            bas.append((u1 + long, v - larg * rnd.uniform(0.35, 0.65), j()))
            v -= larg
    def bout(q, sens):      # un bout du rang (y0 ou y1), déchiqueté, du bas vers le haut
        pts = []
        n = max(2, int((u1 - u0) / 0.22))
        for k in range(1, n):
            u = u1 - (u1 - u0) * k / n
            pts.append((u + 0.05, q + sens * rnd.uniform(0.04, 0.1), j()))
            pts.append((u, q, j()))
        return pts
    haut = []         # le haut du rang, sous le rang suivant : quelques points pour les facettes
    n = max(2, int((y1 - y0) / 0.35))
    for k in range(n + 1):
        haut.append((u0, y0 + (y1 - y0) * k / n, j() if 0 < k < n else 0.0))
    pts = [(u1, y1, 0.0)] + bas + [(u1, y0, 0.0)] + bout(y0, -1) + haut + bout(y1, 1)[::-1]
    pts = [pts[0]] + [p for p in pts[1:]]
    bm = bmesh.new()

    def at(u, q, dz):
        return Vector((s * u, q, ZR + EP + h - PENTE * u + dz))
    top = [bm.verts.new(at(u, q, dz)) for u, q, dz in pts]
    bot = [bm.verts.new(at(u, q, dz - EP)) for u, q, dz in pts]
    bm.faces.new(top)
    bm.faces.new(bot[::-1])
    for k in range(len(pts)):
        i = (k + 1) % len(pts)
        bm.faces.new((top[k], top[i], bot[i], bot[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = T.new_object("palmes", bm)
    o.data.materials.append(mat)
    return o


def toit(M):
    o = []
    y0, y1 = -D - OG, D + OG
    for s in (-1, 1):
        o.append(rang(s, -0.03, W + OV, y0, y1, 0.005, M["palme2"], 11 + s, fentes=0.15, pointe=0.5))     # le rang du bas, jusqu'au bord
        o.append(rang(s, -0.04, W * 0.7, y0 + 0.03, y1 - 0.03, EP * 0.9, M["palme"], 23 + s))    # par-dessus
        o.append(rang(s, -0.05, W * 0.36, y0 + 0.05, y1 - 0.05, EP * 1.8, M["palme"], 37 + s))   # le rang du faîte
    # Les bâtons croisés au bout du faîte, devant et derrière.
    for y in (y0 + 0.06, y1 - 0.06):
        for s in (-1, 1):
            u = 0.32
            a = (s * u, y, ZR + 3 * EP - PENTE * u + 0.02)
            b = (-s * 0.17, y, ZR + 3 * EP + PENTE * 0.17 + 0.02)
            o.append(baton(a, b, 0.024, M["poteau"], bout=True))
    for k in range(4):     # les liens le long du faîte
        y = y0 + 0.35 + k * (y1 - y0 - 0.7) / 3
        o.append(baton((-0.07, y, ZR + 3 * EP - 0.07 * PENTE + 0.005), (0.07, y, ZR + 3 * EP - 0.07 * PENTE + 0.005), 0.022, M["poteau"]))
    return o


def porte(M):
    """Le battant, entrouvert vers l'intérieur, pendu au montant de gauche."""
    w, h = 2 * PORTE[0] - 0.02, PORTE[1] - 0.03
    o = F.bloc("battant", (0, w), (-0.02, 0.02), (0.0, h), M["porte"], rond=0, cuts=0, amp=0)
    o.matrix_world = Matrix.Translation((-PORTE[0] + 0.01, -D + 0.03, 0.0)) @ Matrix.Rotation(math.radians(38), 4, "Z")
    T.activate(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def jarre(x, y, M, k=1.3):
    prof = [(0.0, 0.0), (0.07, 0.0), (0.11, 0.06), (0.12, 0.13), (0.09, 0.2), (0.058, 0.225), (0.066, 0.26), (0.05, 0.262), (0.0, 0.24)]
    prof = [(r * k, z * k) for r, z in prof]
    return F.tourne("jarre", prof, (x, y), M["jarre"], seg=8)


def pierre(x, y, rx, ry, a, M, k):
    pts = []
    for i in range(6):
        t = math.tau * i / 6
        q = 1 + 0.12 * math.sin(i * 2.3 + k)
        px, py = rx * q * math.cos(t), ry * q * math.sin(t)
        pts.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a)))
    return F.prisme("pierre", pts, (-0.02, 0.03), M["pierre"], rond=0, cuts=0, amp=0)


def maison():
    M = matieres()
    p = [corps(M)]
    p += charpente(M)
    p += toit(M)
    p.append(porte(M))
    p.append(jarre(0.66, -D - 0.2, M))
    for k, (x, y, rx, ry, a) in enumerate(((0.12, -D - 0.32, 0.12, 0.08, 0.2), (-0.16, -D - 0.5, 0.11, 0.08, -0.3), (0.32, -D - 0.55, 0.09, 0.07, 0.5))):
        p.append(pierre(x, y, rx, ry, a, M, k))
    p.append(F.agave((-W - 0.24, 0.4, 0.0), 0.09, 0.17, M, n=5, mat="herbe", a0=0.4))
    for o in p:
        o.matrix_world = Matrix.Translation((SHIFT[0], SHIFT[1], 0)) @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    F.finir(p, NOM)


ROT = -32
TILT = 62


def apercu(path):
    sc = bpy.context.scene
    sol = bpy.data.objects.get("sol")
    if sol and not sol.data.materials:
        m = bpy.data.materials.new("sol_gris")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.62, 0.62, 1)
        sol.data.materials.append(m)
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
    cam.data.ortho_scale = 3.8
    d = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
    cam.location = Vector((0.0, 0.0, 0.85)) - d * 20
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
        ROT = 148
        apercu(T.ARGS[T.ARGS.index("--dos") + 1])
