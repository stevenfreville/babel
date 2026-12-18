"""La maison de brique du style B (art/styles-maisons/b-niveaux/niveau3.jpg), refaite à la main, pièce par pièce.

Repère : la porte vers -Y (+Z dans le jeu), l'escalier contre le mur -X, l'origine au sol au centre du lot.
Lancer : blender -b --factory-startup -P maison_b3.py [-- --apercu chemin.png]
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famille as F  # noqa: E402
import models as T  # noqa: E402

W = 1.15           # demi-largeur du corps
H = 1.55           # le sol de la terrasse
COR = (1.37, 1.54)  # la corniche (son dessus sous le sol de la terrasse)
CO = 0.08          # sa saillie
PT = 0.14          # épaisseur du parapet
PH = 1.85          # le haut du parapet
D = 0.32           # saillie de l'escalier
N = 12             # marches
R = H / N          # hauteur d'une marche
TR = 0.1           # giron
Y0 = -1.1          # pied de l'escalier
YL = 0.25          # fin du palier
GAP = (0.0, YL)    # le passage dans le parapet
DH = 0.98          # la porte
SHIFT = (0.12, 0.2)
# Le poids : 0 (3 900 triangles), 1 (cadres, dalles et briques sans arrondi), 2 (aussi le parapet, l'escalier, les pots).
LEGER = T.arg("--leger", 2)   # 2 : choisi par Steven le 18 décembre (2 560 triangles)
NOM = T.arg("--nom", "maison-b3")


def matieres():
    m = F.matiere
    M = {
        "argile": m("argile", "#b47a60", grain=0.03, scale=3.0),
        "marche": m("marche", "#b98166", grain=0.03, scale=4.0),
        "fonce": m("fonce", "#a5634c", grain=0.03, scale=4.0),
        "toit": m("toit", "#dcb88f", grain=0.04, scale=5.0, pied=0.001),
        "brique": m("brique", "#b0614a", grain=0.05, scale=8.0, ao=0.3),
        "porte": m("porte", "#4f5f9c", grain=0.06, scale=10.0, ao=0.15, ao_min=0.6),
        "porte2": m("porte2", "#46558f", grain=0.06, scale=10.0, ao=0.15, ao_min=0.6),
        "bois": m("bois", "#6b4433", grain=0.08, scale=9.0, ao=0.25),
        "cadre": m("cadre", "#7e4b37", grain=0.08, scale=9.0, ao=0.25),
        "fer": m("fer", "#352d2b", grain=0.0, ao=0.2, ao_min=0.7),
        "toile": m("toile", "#e3cfae", grain=0.02, scale=4.0, ao=0.3, ao_min=0.65, pied=0.001),
        "toile_bleu": m("toile_bleu", "#6a70bb", grain=0.02, scale=4.0, ao=0.3, ao_min=0.65, pied=0.001),
        "pot": m("pot", "#c46f4c", grain=0.04, scale=6.0, ao=0.25, pied=0.001),
        "terre": m("terre", "#6b4a35", grain=0.1, scale=8.0, ao=0.2, pied=0.001),
        "feuille": m("feuille", "#5f8c4f", grain=0.05, scale=6.0, ao=0.2, ao_min=0.66, pied=0.001),
        "banc": m("banc", "#c9b8a4", grain=0.04, scale=5.0, ao=0.3, pied=0.001),
        "dalle": m("dalle", "#c8ad9c", grain=0.05, scale=4.0, ao=0.3, pied=0.001),
    }
    for n in F.VITRES:
        M[n] = m(n, "#2b2f55", grain=0.0, ao=0.2, ao_min=0.7)
    return M


def leger(fn, *a, segments=1, **k):
    """Appelle une pièce de famille.py avec des biseaux plus simples (segments=0 : aucun) : les triangles
    qu'on ne voit pas depuis la caméra du jeu coûtent quand même au téléphone."""
    vrai = T.bevel
    T.bevel = (lambda ob, w, s, angle=35.0, harden=True: vrai(ob, w, segments, angle, harden)) if segments else (lambda *q, **kq: None)
    try:
        return fn(*a, **k)
    finally:
        T.bevel = vrai


def tourner(obs, deg):
    """Pose sur une autre face des pièces faites pour la façade (-Y) : rotation autour de l'axe du lot."""
    r = Matrix.Rotation(math.radians(deg), 4, "Z")
    for o in obs:
        o.matrix_world = r @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obs


# Les faces : (angle, position u en façade à partir de la coordonnée v le long de la face)
FACES = {"avant": (0, lambda v: v), "gauche": (-90, lambda v: -v), "droite": (90, lambda v: v), "arriere": (180, lambda v: -v)}


def brique(u, z, M, w=0.24, h=0.085, out=0.035):
    o = F.bloc("brique", (u - w / 2, u + w / 2), (-W - out, -W + 0.02), (z - h / 2, z + h / 2), M["brique"],
               rond=0, cuts=0, amp=0)
    if LEGER >= 1:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > 0.9], context="FACES")
        bm.to_mesh(o.data)
        bm.free()
    return o


def briques(face, pts, M, y_mur=None):
    if LEGER >= 3:      # la limite : plus de briques en relief
        return []
    ang, to_u = FACES[face]
    # Deux briques voisines se chevauchent : leurs faces avant à la même profondeur cuiraient un trait noir.
    obs = [brique(to_u(v), z, M, out=0.035 if k % 2 == 0 else 0.025) for k, (v, z) in enumerate(pts)]
    if y_mur is not None:   # sur une face décalée (le flanc de l'escalier)
        for o in obs:
            o.location.y += y_mur
            T.activate(o)
            bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return tourner(obs, ang)


def fenetre(corps, face, v, z0, M, larg=0.24, haut=0.42):
    ang, to_u = FACES[face]
    if face == "avant":
        F.fenetre(corps, v, z0, (-W, -W), 1, larg, haut, cintre=True, creux=0.09, M=M)
    elif face == "arriere":
        F.fenetre(corps, v, z0, (W, W), 1, larg, haut, cintre=True, creux=0.09, M=M)
    elif face == "gauche":
        F.fenetre(corps, v, z0, (-W, -W), 0, larg, haut, cintre=True, creux=0.09, M=M)
    else:
        F.fenetre(corps, v, z0, (W, W), 0, larg, haut, cintre=True, creux=0.09, M=M)
    if LEGER >= 3:      # la limite : plus de cadres
        return []
    cadre = leger(F.encadre, to_u(v), z0, larg, haut, -W, M["fonce"], e=0.06, out=0.045, appui=True, seg=5 if LEGER < 1 else 4,
                  segments=1 if LEGER < 1 else 0)
    return tourner([cadre], ang)


def porte(corps, M):
    x0, x1, h = -0.27, 0.27, DH
    T.cut(corps, T.box("c_porte", (0, -W, h / 2 - 0.02), (0.58, 0.12, h + 0.06), M["cadre"]))
    out = []
    n = 5
    for k in range(n):
        a = x0 + (x1 - x0) * k / n + 0.004
        b = x0 + (x1 - x0) * (k + 1) / n - 0.004
        out.append(F.bloc("planche", (a, b), (-W + 0.005, -W + 0.05), (-0.02, h), M["porte" if k % 2 else "porte2"], rond=0, cuts=0, amp=0))
    for z in (0.24, 0.7):
        out.append(F.bloc("penture", (x0 + 0.01, x1 - 0.01), (-W - 0.012, -W + 0.02), (z - 0.03, z + 0.03), M["bois"], rond=0, cuts=0, amp=0))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.034, minor_radius=0.008, major_segments=8, minor_segments=3,
                                     location=(0.14, -W - 0.012, 0.45), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.active_object
    o.data.materials.append(M["fer"])
    out.append(o)
    # Le cadre : deux montants et un linteau qui dépasse.
    for a, b in ((-0.36, -0.285), (0.285, 0.36)):
        out.append(F.bloc("montant", (a, b), (-W - 0.05, -W + 0.03), (-0.02, h + 0.03), M["cadre"], rond=0.015, seg=1, cuts=0, amp=0))
    out.append(F.bloc("linteau", (-0.44, 0.44), (-W - 0.065, -W + 0.03), (h + 0.015, h + 0.125), M["cadre"], rond=0.018, seg=1, cuts=0, amp=0))
    return out


def escalier(M):
    pts = [(Y0, -0.05)]
    for k in range(N):
        z = (k + 1) * R if k < N - 1 else H + 0.008
        pts += [(Y0 + k * TR, z), (Y0 + (k + 1) * TR if k < N - 1 else YL, z)]
    pts.append((YL, -0.05))
    ob = F.profil("escalier", pts, 0, -W - D, -W + 0.06, M["marche"])
    if LEGER < 2:
        T.bevel(ob, 0.018, 1, 50.0)
        T.apply_all(ob)
    return ob


def parapet(M):
    p = F.bloc("parapet", (-W, W), (-W, W), (H - 0.04, PH), M["argile"], rond=0, cuts=0, amp=0)
    T.cut(p, F.bloc("c_par", (-W + PT, W - PT), (-W + PT, W - PT), (H - 0.2, PH + 0.3), M["argile"], rond=0, cuts=0, amp=0))
    T.cut(p, F.bloc("c_gap", (-W - 0.3, -W + PT + 0.05), GAP, (H - 0.2, PH + 0.3), M["argile"], rond=0, cuts=0, amp=0))
    T.bevel(p, 0.045, 2 if LEGER < 2 else 1, 50.0)
    T.apply_all(p)
    return p


def corniche(M):
    c = F.bloc("corniche", (-W - CO, W + CO), (-W - CO, W + CO), COR, M["argile"], rond=0.035, seg=1, cuts=0, amp=0)
    T.cut(c, F.bloc("c_cor", (-W - 0.3, -W + 0.2), (-0.15, YL + 0.1), (COR[0] - 0.1, COR[1] + 0.1), M["argile"], rond=0, cuts=0, amp=0))
    return c


def auvent(M):
    """La toile rayée : neuf bandes le long de y, plus haute au fond, qui pend un peu entre les perches."""
    x0, x1, y0, y1 = -1.0, 0.45, -0.1, 0.88
    zf, zb = H + 0.85, H + 0.97
    nx, ny = 9, 4 if LEGER < 2 else 2
    import bmesh
    bm = bmesh.new()
    g = {}
    for l, dz in enumerate((0.0, -0.018)):
        for i in range(nx + 1):
            for j in range(ny + 1):
                u, v = i / nx, j / ny
                z = zf + (zb - zf) * v - 0.07 * 4 * u * (1 - u) * (0.6 + 0.4 * 4 * v * (1 - v)) - 0.03 * 4 * v * (1 - v)
                if j == 0:
                    z -= 0.025
                g[l, i, j] = bm.verts.new((x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, z + dz))
    faces = []
    for i in range(nx):
        bleu = i % 2 == 1
        for j in range(ny):
            for l in (0, 1):
                q = (g[l, i, j], g[l, i + 1, j], g[l, i + 1, j + 1], g[l, i, j + 1])
                faces.append((bm.faces.new(q if l == 0 else q[::-1]), bleu))
    for i in range(nx):
        bleu = i % 2 == 1
        for j in (0, ny):
            faces.append((bm.faces.new((g[0, i, j], g[0, i + 1, j], g[1, i + 1, j], g[1, i, j])), bleu))
    for j in range(ny):
        for i, bleu in ((0, False), (nx, False)):
            faces.append((bm.faces.new((g[0, i, j], g[0, i, j + 1], g[1, i, j + 1], g[1, i, j])), bleu))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f, bleu in faces:
        f.material_index = 1 if bleu else 0
    ob = T.new_object("toile", bm)
    ob.data.materials.append(M["toile"])
    ob.data.materials.append(M["toile_bleu"])
    out = [ob]
    for x in (-0.92, 0.38):
        for y, top in ((-0.05, zf - 0.03), (0.8, zb - 0.02)):
            out.append(F.perche(x, y, H - 0.02, top, M, r=0.024))
    return out


def pot(x, y, M, a0=0.0, k=1.3):
    prof = [(0.0, 0.0), (0.075, 0.0), (0.1, 0.045), (0.115, 0.12), (0.132, 0.145), (0.132, 0.175), (0.112, 0.178), (0.108, 0.155), (0.0, 0.155)]
    p = F.tourne("pot", [(r * k, H + z * k) for r, z in prof], (x, y), M["pot"], seg=10 if LEGER < 2 else 7)
    return [p, F.agave((x, y, H + 0.15 * k), 0.19 * k, 0.3 * k, M, n=9 if LEGER < 2 else 7, mat="feuille", a0=a0)]


def banc(M):
    return [F.bloc("banc", (0.76, 0.98), (-0.82, -0.25), (H + 0.17, H + 0.22), M["banc"], rond=0.015, seg=2, cuts=0, amp=0),
            F.bloc("pied", (0.78, 0.96), (-0.78, -0.71), (H - 0.02, H + 0.18), M["bois"], rond=0.01, seg=1, cuts=0, amp=0),
            F.bloc("pied", (0.78, 0.96), (-0.36, -0.29), (H - 0.02, H + 0.18), M["bois"], rond=0.01, seg=1, cuts=0, amp=0)]


def dalle(x, y, rx, ry, a, M, k=0):
    """Une pierre plate aux bords irréguliers, posée au sol."""
    pts = []
    for i in range(7):
        t = a + math.tau * i / 7
        q = 1 + 0.1 * math.sin(i * 2.7 + k * 1.9) + 0.06 * math.cos(i * 4.1 + k)
        pts.append((x + rx * q * math.cos(t) * math.cos(a) - ry * q * math.sin(t) * math.sin(a),
                    y + rx * q * math.cos(t) * math.sin(a) + ry * q * math.sin(t) * math.cos(a)))
    return F.prisme("dalle", pts, (-0.02, 0.024), M["dalle"], rond=0.012 if LEGER < 1 else 0, seg=1, cuts=0, amp=0)


def maison():
    M = matieres()
    corps = F.bloc("corps", (-W, W), (-W, W), (-0.1, H), M["argile"], rond=0.035, seg=1, cuts=0, amp=0)
    p = []
    p += fenetre(corps, "avant", -0.78, 0.48, M, larg=0.25, haut=0.42)
    p += fenetre(corps, "avant", 0.78, 0.48, M, larg=0.25, haut=0.42)
    p += fenetre(corps, "gauche", 0.78, 0.46, M, larg=0.23, haut=0.4)
    p += fenetre(corps, "droite", 0.0, 0.48, M, larg=0.25, haut=0.42)
    p += fenetre(corps, "arriere", -0.55, 0.48, M, larg=0.25, haut=0.42)
    p += fenetre(corps, "arriere", 0.55, 0.48, M, larg=0.25, haut=0.42)
    p += porte(corps, M)
    p.insert(0, corps)
    p.append(F.bloc("sol_toit", (-W + PT - 0.01, W - PT + 0.01), (-W + PT - 0.01, W - PT + 0.01), (H - 0.03, H + 0.008), M["toit"], rond=0, cuts=0, amp=0))
    p.append(F.bloc("sol_passage", (-W + 0.06, -W + PT - 0.01), GAP, (H - 0.03, H + 0.008), M["toit"], rond=0, cuts=0, amp=0))
    p.append(corniche(M))
    p.append(parapet(M))
    p.append(escalier(M))
    p += leger(F.poutres, -0.8, 0.82, -W, 1.25, 4, M["fonce"], r=0.07, segments=0)
    p += briques("avant", [(-1.01, 1.72), (-0.86, 1.66), (0.64, 1.73), (0.83, 1.67), (0.98, 1.74), (-1.01, 0.21), (-0.88, 0.13),
                           (-0.74, 0.32), (0.89, 0.96), (1.01, 0.89), (0.55, 0.14)], M)
    p += briques("gauche", [(0.97, 0.28), (0.86, 0.19), (1.01, 0.11), (-0.87, 1.16), (-0.72, 1.07), (0.87, 1.72), (-0.41, 1.68), (-0.28, 1.74)], M)
    p += briques("gauche", [(-0.72, 0.2), (-0.58, 0.12), (-0.25, 0.5), (-0.1, 0.42), (0.1, 0.95)], M, y_mur=-D)   # le flanc de l'escalier
    p += briques("droite", [(-0.83, 0.28), (-0.68, 0.19), (0.51, 1.12), (0.66, 1.20), (0.92, 1.72), (-0.23, 1.73)], M)
    p += briques("arriere", [(-0.83, 1.12), (-0.67, 1.20), (0.74, 0.28), (0.88, 0.19), (0.09, 1.73), (0.25, 1.67)], M)
    p += auvent(M)
    p += pot(-0.82, 0.52, M, 0.3)
    p += pot(0.66, 0.85, M, 1.1)
    p += banc(M)
    for k, (x, y, rx, ry, a) in enumerate(((-0.17, -1.33, 0.17, 0.12, 0.1), (0.2, -1.32, 0.16, 0.12, -0.08), (-0.4, -1.57, 0.15, 0.11, -0.05),
                                           (-0.02, -1.58, 0.15, 0.11, 0.12), (0.36, -1.55, 0.16, 0.12, 0.06), (-1.3, -1.27, 0.15, 0.11, 0.15),
                                           (-0.97, -1.37, 0.13, 0.1, -0.1))):
        p.append(dalle(x, y, rx, ry, a, M, k))
    for o in p:
        o.matrix_world = Matrix.Translation((SHIFT[0], SHIFT[1], 0)) @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    F.finir(p, NOM)


ROT = -45


def apercu(path):
    ob = bpy.data.objects[NOM.replace("-", "_")]
    sc = bpy.context.scene
    sol = bpy.data.objects.get("sol")
    if sol:
        m = bpy.data.materials.new("sol_gris")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.62, 0.62, 1)
        sol.data.materials.clear()
        sol.data.materials.append(m)
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.75, 0.78, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    sc.world = w
    if "Sun" not in bpy.data.objects:
        bpy.ops.object.light_add(type="SUN", rotation=(math.radians(40), math.radians(-25), math.radians(-60)))
        bpy.context.active_object.data.energy = 3.2
        bpy.context.active_object.data.angle = math.radians(8)
    bpy.ops.object.camera_add(rotation=(math.radians(60), 0, math.radians(ROT)))
    cam = bpy.context.active_object
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 4.6
    d = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
    cam.location = Vector((0.0, -0.1, 0.9)) - d * 20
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
        ROT = 135
        bpy.data.objects.remove(bpy.data.objects["Camera"])
        apercu(T.ARGS[T.ARGS.index("--dos") + 1])
