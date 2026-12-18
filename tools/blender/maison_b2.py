"""La maison en bois du style B (art/styles-maisons/b-niveaux/niveau2.jpg), refaite à la main, pièce par pièce.

Une caisse de planches sur pilotis, toit plat de planches dans un cadre de poutres dont les bouts dépassent aux
angles, une terrasse devant la porte sous un auvent, deux échelles, des volets levés, et sur le toit un tabouret,
une gerbe et un sac de grain. Même poids que les autres niveaux (environ 2 500 triangles au plus).
Repère : la porte vers -Y (+Z dans le jeu), l'origine au sol au centre du lot.
Lancer : blender -b --factory-startup -P maison_b2.py [-- --apercu chemin.png] [--dos chemin.png] [--pieces]
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famille as F  # noqa: E402
import models as T  # noqa: E402

R = 0.88           # demi-côté de la caisse (carrée)
Z0 = 0.42          # le plancher, sur pilotis
ZA = 1.48          # le haut des planches, le bas des poutres
ZB = 1.6           # entre les deux rangs de poutres
ZC = 1.72          # le haut du cadre du toit
ZT = 1.67          # le dessus des planches du toit
LIP = 0.03         # les planches des murs se recouvrent : le bas de chacune avance de 3 cm
COURS = 7
PT = 0.075         # demi-épaisseur des poteaux d'angle
DECK = 0.55        # la profondeur de la terrasse
FEN = 0.34         # le côté d'une fenêtre
FZ = (0.72, 0.72 + FEN)
PORTE = (0.12, 0.62, 1.32)
NOM = T.arg("--nom", "maison-b2")
SHIFT = (0.12, 0.36)
# Les ouvertures de chaque face, en (u0, u1, z0, z1), u le long de la face vu de dehors (voir tourner).
TROUS = {
    "avant": [(-0.61, -0.27, *FZ), (PORTE[0] - 0.06, PORTE[1], Z0, PORTE[2])],
    "gauche": [(0.11, 0.45, *FZ)],
    "droite": [(-0.37, -0.03, *FZ)],
    "arriere": [(0.13, 0.47, *FZ)],
}
ANGLE = {"avant": 0, "gauche": -90, "droite": 90, "arriere": 180}


def matieres():
    m = F.matiere
    return {
        "planche": m("planche", "#ab7a58", grain=0.06, scale=7.0, ao=0.35, ao_min=0.5, pied=0.001),
        "toit": m("toit", "#b8936a", grain=0.05, scale=7.0, ao=0.35, ao_min=0.5, pied=0.001),
        "pont": m("pont", "#bd9068", grain=0.05, scale=7.0, ao=0.35, ao_min=0.5, pied=0.001),
        "poutre": m("poutre", "#6a4234", grain=0.06, scale=8.0, ao=0.3, ao_min=0.55),
        "volet": m("volet", "#744234", grain=0.05, scale=8.0, ao=0.3, ao_min=0.55, pied=0.001),
        "porte": m("porte", "#5a3a2c", grain=0.05, scale=8.0, ao=0.25, ao_min=0.6, pied=0.001),
        "dedans": m("dedans", "#2f2624", grain=0.0, ao=0.1, ao_min=0.8, pied=0.001),
        **{n: m(n, "#2f2624", grain=0.0, ao=0.1, ao_min=0.8, pied=0.001) for n in F.VITRES},   # le fond des fenêtres, la nuit
        "paille": m("paille", "#d9b77a", grain=0.05, scale=9.0, ao=0.3, ao_min=0.6, pied=0.001),
        "gerbe": m("gerbe", "#a0602f", grain=0.07, scale=12.0, ao=0.3, ao_min=0.6, pied=0.001),
        "sac": m("sac", "#d2b48c", grain=0.05, scale=6.0, ao=0.3, ao_min=0.55, pied=0.001),
    }


def tourner(obs, deg):
    """Tourne des pièces faites pour la face avant (-Y) vers une autre face, autour de l'axe du lot."""
    rot = Matrix.Rotation(math.radians(deg), 4, "Z")
    for o in obs:
        o.matrix_world = rot @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obs


def boite(nom, x, y, z, mat, rond=0.0):
    return F.bloc(nom, x, y, z, mat, rond=rond, seg=1, cuts=0, amp=0)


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


def caisse(M):
    """Le volume : une boîte (on n'en voit que l'intérieur sombre, par les fenêtres et la porte)."""
    c = boite("caisse", (-R, R), (-R, R), (Z0 - 0.07, ZA), M["planche"])
    n = 0
    for face, trous in TROUS.items():
        for u0, u1, z0, z1 in trous:
            porte = z0 == Z0
            mat = M["dedans"] if porte else M[list(F.VITRES)[n % len(F.VITRES)]]
            n += 0 if porte else 1
            k = tourner([T.box("c_trou", ((u0 + u1) / 2, -R, (z0 + z1) / 2), (u1 - u0, 0.16, z1 - z0), mat)], ANGLE[face])[0]
            T.cut(c, k)
    return c


def planches_mur(face, M):
    """Les planches d'une face, à recouvrement : chacune plus épaisse en bas. Elles s'arrêtent aux ouvertures."""
    o = []
    h = (ZA - Z0) / COURS
    for k in range(COURS):
        zb, zt = Z0 + k * h, Z0 + (k + 1) * h - 0.006
        bouts = [(-R + PT, R - PT)]
        for u0, u1, z0, z1 in TROUS[face]:
            if zt > z0 and zb < z1:
                nb = []
                for a, b in bouts:
                    if b <= u0 or a >= u1:
                        nb.append((a, b))
                        continue
                    if u0 - a > 0.02:
                        nb.append((a, u0))
                    if b - u1 > 0.02:
                        nb.append((u1, b))
                bouts = nb
        for a, b in bouts:
            pts = [(-R, zb), (-R - LIP, zb), (-R - 0.006, zt), (-R, zt)]
            o.append(F.profil("planche", pts, 0, a, b, M["planche"]))
    return tourner(o, ANGLE[face])


def fenetre(face, u0, u1, M, volet=True):
    z0, z1 = FZ
    e = 0.045
    y = (-R - LIP - 0.018, -R + 0.01)
    o = [
        boite("cadre", (u0 - e, u1 + e), y, (z1, z1 + e), M["poutre"]),
        boite("cadre", (u0 - e, u1 + e), y, (z0 - e, z0), M["poutre"]),
        boite("cadre", (u0 - e, u0), y, (z0, z1), M["poutre"]),
        boite("cadre", (u1, u1 + e), y, (z0, z1), M["poutre"]),
    ]
    if volet:   # levé, pendu au haut de la fenêtre, le bas écarté du mur
        w = (u1 - u0 + 0.04) / 3
        v = [boite("volet", (u0 - 0.02 + i * w + 0.004, u0 - 0.02 + (i + 1) * w - 0.004), (-0.025, 0.0), (-(FEN + 0.03), 0.0), M["volet"])
             for i in range(3)]
        for p in v:
            p.matrix_world = Matrix.Translation((0, -R - LIP - 0.02, z1 + e * 0.5)) @ Matrix.Rotation(math.radians(-42), 4, "X") @ p.matrix_world
            T.activate(p)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o += v
    return tourner(o, ANGLE[face])


def porte(M):
    x0, x1, z1 = PORTE
    w = (x1 - x0) / 3
    o = [boite("porte", (x0 + i * w + 0.004, x0 + (i + 1) * w - 0.004), (-R + 0.02, -R + 0.06), (Z0, z1 - 0.01), M["porte"]) for i in range(3)]
    o.append(baton((x0 - 0.035, -R - 0.02, Z0 - 0.02), (x0 - 0.035, -R - 0.02, ZA), 0.045, M["poutre"], v=8, bout=False))
    return o


def charpente(M):
    """Les poteaux d'angle, du sol au-dessus du toit, et le cadre : deux rangs de poutres croisées aux angles."""
    P = M["poutre"]
    o = []
    for x in (-R, R):
        for y in (-R, R):
            o.append(boite("poteau", (x - PT, x + PT), (y - PT, y + PT), (-0.02, ZC + 0.06), P, rond=0.02))
    t = 0.06
    for y in (-R, R):     # en bas, le long de x : les bouts dépassent sur les côtés
        o.append(boite("poutre", (-R - 0.16, R + 0.16), (y - t, y + t), (ZA, ZB), P, rond=0.02))
    for x in (-R, R):
        o.append(boite("poutre", (x - t, x + t), (-R + PT, R - PT), (ZA, ZB), P))
    for x in (-R, R):     # en haut, le long de y : les bouts dépassent devant et derrière
        o.append(boite("cadre_toit", (x - t, x + t), (-R - 0.16, R + 0.16), (ZB, ZC), M["toit"], rond=0.02))
    for y in (-R, R):
        o.append(boite("cadre_toit", (-R + t, R - t), (y - t, y + t), (ZB, ZC), M["toit"]))
    return o


def toit(M):
    n = 7
    a, b = -R + 0.06, R - 0.06
    w = (b - a) / n
    return [boite("toit", (-R + 0.06, R - 0.06), (a + i * w + 0.006, a + (i + 1) * w - 0.006), (ZB, ZT), M["toit"]) for i in range(n)]


def terrasse(M):
    o = []
    y0, y1 = -R - DECK, -R
    x0, x1 = -R - 0.02, R + 0.12
    n = 11
    w = (x1 - x0) / n
    for i in range(n):
        o.append(boite("pont", (x0 + i * w + 0.006, x0 + (i + 1) * w - 0.006), (y0, y1 + 0.02), (Z0 - 0.045, Z0), M["pont"]))
    o.append(boite("longrine", (x0, x1), (y0 + 0.02, y0 + 0.1), (Z0 - 0.12, Z0 - 0.045), M["poutre"]))
    for x in (x0 + 0.06,):
        o.append(baton((x, y0 + 0.06, -0.02), (x, y0 + 0.06, Z0 - 0.045), 0.045, M["poutre"], v=8, bout=False))
    # L'auvent : des planches en pente, du mur vers deux poteaux qui descendent jusqu'au sol.
    ax0, ax1 = 0.0, R + 0.14
    za, zb, ya = 1.44, 1.2, -R - DECK - 0.06
    pente = math.atan2(za - zb, -R - ya)
    zp = za - (DECK - 0.06) * math.tan(pente) - 0.045      # sous l'auvent, au droit des poteaux
    for x in (ax0 + 0.08, ax1 - 0.06):
        o.append(baton((x, y0 + 0.06, -0.02), (x, y0 + 0.06, zp), 0.05, M["poutre"], v=8, bout=False))
    o.append(baton((ax0 + 0.02, y0 + 0.06, zp + 0.005), (ax1 + 0.02, y0 + 0.06, zp + 0.005), 0.035, M["poutre"], v=6))
    long = math.hypot(za - zb, -R - ya)
    n = 5
    w = (ax1 - ax0) / n
    for i in range(n):
        p = boite("auvent", (ax0 + i * w + 0.006, ax0 + (i + 1) * w - 0.006), (-long, 0.0), (0.0, 0.04), M["toit"])
        p.matrix_world = Matrix.Translation((0, -R, za)) @ Matrix.Rotation(pente, 4, "X") @ p.matrix_world
        T.activate(p)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.append(p)
    return o


def echelle(pied, tete, larg, barreaux, M, r=0.028):
    """Deux montants de pied à tête (centres), écartés de larg le long de l'axe d'écart, et des barreaux."""
    pied, tete = Vector(pied), Vector(tete)
    d = tete - pied
    ecart = Vector((0, 0, 1)).cross(d).normalized() * (larg / 2)
    o = [baton(pied + s * ecart, tete + s * ecart, r, M["poutre"]) for s in (-1, 1)]
    for k in range(barreaux):
        c = pied + d * ((k + 0.7) / (barreaux + 0.4))
        o.append(baton(c - ecart, c + ecart, r * 0.75, M["poutre"], bout=False))
    return o


def sac(c, k, M, mat="sac"):
    prof = [(0.0, 0.0), (0.1, 0.0), (0.125, 0.07), (0.1, 0.16), (0.04, 0.2), (0.05, 0.235), (0.0, 0.24)]
    return F.tourne("sac", [(r * k, z * k + c[2]) for r, z in prof], (c[0], c[1]), M[mat], seg=7)


def dessus(M):
    """Sur le toit : un tabouret, un sac de grain d'où sortent des épis, une gerbe couchée."""
    o = []
    x, y = 0.18, 0.58
    o.append(F.tourne("tabouret", [(0.0, 0.2), (0.1, 0.2), (0.1, 0.235), (0.0, 0.235)], (x, y), M["poutre"], seg=10))
    o[-1].location.z = ZT
    T.activate(o[-1])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for i in range(3):
        a = math.tau * i / 3 + 0.4
        o.append(baton((x + 0.11 * math.cos(a), y + 0.11 * math.sin(a), ZT - 0.01), (x + 0.06 * math.cos(a), y + 0.06 * math.sin(a), ZT + 0.205), 0.014, M["poutre"]))
    # Le sac de grain : un cône lié en haut, les épis en gerbe au-dessus.
    cx, cy = 0.52, 0.64
    o.append(F.tourne("cone", [(0.0, ZT - 0.005), (0.15, ZT - 0.005), (0.11, ZT + 0.12), (0.05, ZT + 0.25), (0.06, ZT + 0.28), (0.0, ZT + 0.29)], (cx, cy), M["paille"], seg=7))
    o.append(F.agave((cx, cy, ZT + 0.26), 0.1, 0.24, M, n=11, mat="paille", a0=0.3))
    # La gerbe couchée : des épis en éventail, liés au pied.
    g = F.agave((0.0, 0.0, 0.0), 0.15, 0.44, M, n=11, mat="gerbe", a0=0.1)
    g.matrix_world = Matrix.Translation((0.36, 0.0, ZT + 0.05)) @ Matrix.Rotation(math.radians(35), 4, "Z") @ Matrix.Rotation(math.radians(80), 4, "Y")
    T.activate(g)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.append(g)
    return o


def maison():
    M = matieres()
    p = [caisse(M)]
    for face in ANGLE:
        p += planches_mur(face, M)
    for face, trous in TROUS.items():
        for u0, u1, z0, z1 in trous:
            if z0 > Z0 + 0.01:     # les fenêtres (pas la porte)
                p += fenetre(face, u0, u1, M, volet=face in ("avant", "gauche"))
    p += porte(M)
    p += charpente(M)
    p += toit(M)
    p += terrasse(M)
    p += echelle((-R - 0.42, 0.48, 0.0), (-R - 0.07, 0.48, ZC + 0.06), 0.3, 8, M)
    p += echelle((0.42, -R - DECK - 0.3, 0.0), (0.42, -R - DECK + 0.02, Z0), 0.28, 2, M)
    p += dessus(M)
    p.append(sac((-R - 0.28, -0.5, 0.0), 1.0, M))
    p.append(sac((-R - 0.28, -0.5, 0.23), 0.72, M))
    p.append(boite("caisse_sol", (-R - 0.62, -R - 0.36), (-0.62, -0.42), (0.0, 0.07), M["volet"], rond=0.012))
    for o in p:
        o.matrix_world = Matrix.Translation((SHIFT[0], SHIFT[1], 0)) @ o.matrix_world
        T.activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    F.finir(p, NOM)


ROT = -27
TILT = 66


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
    cam.location = Vector((SHIFT[0], SHIFT[1] - 0.3, 0.8)) - d * 20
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
