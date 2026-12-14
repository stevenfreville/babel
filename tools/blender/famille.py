"""La famille des bâtiments, direction B « la maison qui grandit » (docs/da-batiments.md, section Le kit).

Une silhouette qui grandit (le cube d'argile, son bord de toit, ses bouts de poutres, sa cour, sa porte bleue),
une matière qui s'ennoblit en partant du sol (argile, brique, pierre ivoire). Tous les bâtiments se font ici,
avec les mêmes pièces et les mêmes teintes : ne jamais en dessiner un à part.

Planche à suivre : art/da-batiments/famille.jpg. Repère Blender : la porte vers -Y, qui donne +Z dans le jeu,
l'origine au sol, au centre de l'emprise. Les cotes sont en mètres du jeu (une case = 2,5 m).

Lancer :
  blender -b --factory-startup -P tools/blender/famille.py -- [--only maison,maison-brique] [--samples 96]
      [--tex 1024] [--out dossier]
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carriere as C  # noqa: E402  (la fosse et sa grue animée)
import models as T  # noqa: E402  (les outils de models.py : biseaux, creux, cuisson, export)

ONLY = [n for n in T.arg("--only", "").split(",") if n]
T.OUT = T.arg("--out", T.OUT)

# --- Le kit --------------------------------------------------------------------------------------
# Teintes avant cuisson : un peu plus claires que celles du kit, que l'occlusion assombrit. Vérifiées après
# cuisson avec tools/da-batiments/couleurs_murs.py.
TEINTES = {
    "argile": "#c58a57", "brique": "#b5734f", "ivoire": "#d4b98b", "bois": "#7a5236", "porte": "#7c8ca2",
    "toile": "#dfcca6", "or": "#b99e66", "eau": "#8aa7a8",
    "coupe": "#a98058", "feuille": "#bcbf96", "feuille2": "#a6b088", "terre": "#8a6042",
}
MUR = 0.16          # épaisseur d'un muret, d'un bord de toit
ROND = 0.055        # arrondi des arêtes
PORTE = (0.42, 0.8)      # un habitant fait 0,80 m
CADRE = 0.07
POUTRE_R = 0.058
POUTRE_OUT = 0.12
MURET = 0.46
OUVERTURE = 0.46
BORD = 0.16         # le boudin du toit
CORNICHE = 0.11     # le rebord sous le boudin
RANG = 0.125        # un rang de briques
FOUR_R = 0.68       # le socle du four

_graine = [0.0]
# L'ordre d'allumage des fenêtres, une par une : le même pour toutes, elles s'allumeraient ou s'éteindraient ensemble.
VITRES = {"window_a": 0.35, "window_b": 0.08, "window_c": 0.62, "window_d": 0.85}
T.LAMPS.update(VITRES)
T.LAMPS["braise"] = 0.02     # la bouche du four : la première lumière du soir
_vitre = [0]


def matiere(nom, teinte, grain=0.045, scale=3.0, ao=0.45, ao_min=0.45, pied=0.22, briques=False, rond=None):
    """Une matière du kit. `pied` : hauteur sur laquelle le bas des murs prend un peu de terre (0,7 m pour la
    tour, trop haut pour une maison)."""
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    if briques:
        col = _briques(nt, teinte, rond)
    else:
        rgb = nt.nodes.new("ShaderNodeRGB")
        rgb.outputs[0].default_value = T.lin(teinte)
        col = rgb.outputs[0]
    T.shade(nt, T._grain(nt, col, grain, scale), ao, ao_min)
    for n in nt.nodes:
        if n.type == "MAP_RANGE" and abs(n.inputs["From Max"].default_value - 0.7) < 1e-4 \
                and abs(n.inputs["To Min"].default_value - 0.8) < 1e-4:
            n.inputs["From Max"].default_value = pied
            n.inputs["To Min"].default_value = 0.86
    return m


def _briques(nt, teinte, rond=None):
    """Des briques douces sur des murs droits : le rang suit la hauteur, la longueur suit le mur (x ou y selon
    sa normale). rond : le rayon d'un mur rond autour de l'origine, la longueur suit alors l'arc. Joint à peine plus sombre, et un filet clair sous le joint pour donner de l'épaisseur."""
    n, l = nt.nodes, nt.links
    tc = n.new("ShaderNodeTexCoord")
    p = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], p.inputs[0])
    nv = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Normal"], nv.inputs[0])
    ax = n.new("ShaderNodeMath")
    ax.operation = "ABSOLUTE"
    l.new(nv.outputs["X"], ax.inputs[0])
    side = n.new("ShaderNodeMath")
    side.operation = "GREATER_THAN"
    side.inputs[1].default_value = 0.7
    l.new(ax.outputs[0], side.inputs[0])
    u = n.new("ShaderNodeMix")
    u.data_type = "FLOAT"
    l.new(side.outputs[0], u.inputs[0])
    l.new(p.outputs["X"], u.inputs[2])
    l.new(p.outputs["Y"], u.inputs[3])
    if rond:
        # Un nombre entier de briques au tour, sinon la dernière serait coupée.
        tours = max(round(math.tau * rond / 0.3), 3)
        u = n.new("ShaderNodeMath")
        u.operation = "MULTIPLY"
        u.inputs[1].default_value = tours * 0.3 / math.tau
        a = n.new("ShaderNodeMath")
        a.operation = "ARCTAN2"
        l.new(p.outputs["Y"], a.inputs[0])
        l.new(p.outputs["X"], a.inputs[1])
        l.new(a.outputs[0], u.inputs[0])

    def rangs(dz):
        z = n.new("ShaderNodeMath")
        z.operation = "ADD"
        z.inputs[1].default_value = dz
        l.new(p.outputs["Z"], z.inputs[0])
        uv = n.new("ShaderNodeCombineXYZ")
        l.new(u.outputs[0], uv.inputs["X"])
        l.new(z.outputs[0], uv.inputs["Y"])
        br = n.new("ShaderNodeTexBrick")
        br.offset = 0.5
        l.new(uv.outputs[0], br.inputs["Vector"])
        br.inputs["Scale"].default_value = 1.0
        br.inputs["Brick Width"].default_value = 0.3
        br.inputs["Row Height"].default_value = RANG
        br.inputs["Mortar Size"].default_value = 0.012
        br.inputs["Mortar Smooth"].default_value = 0.5
        br.inputs["Bias"].default_value = 0.0
        return br

    br = rangs(0.0)
    c = Vector(T.lin(teinte)[:3])
    br.inputs["Color1"].default_value = (*(c * 1.07), 1)
    br.inputs["Color2"].default_value = (*(c * 0.93), 1)
    br.inputs["Mortar"].default_value = (*(c * 0.55), 1)
    clair = rangs(0.014)
    for s in ("Color1", "Color2"):
        clair.inputs[s].default_value = (1, 1, 1, 1)
    clair.inputs["Mortar"].default_value = (1.13, 1.13, 1.13, 1)
    mul = n.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    l.new(br.outputs["Color"], mul.inputs[0])
    l.new(clair.outputs["Color"], mul.inputs[1])
    return mul.outputs["Vector"]


def matieres():
    t = TEINTES
    return {
        "argile": matiere("argile", t["argile"]),
        "toit": matiere("toit", t["argile"], grain=0.06, scale=5.0),
        "brique": matiere("brique", t["brique"], briques=True),
        "ivoire": matiere("ivoire", t["ivoire"], grain=0.03, scale=2.2),
        "bois": matiere("bois", t["bois"], grain=0.1, scale=9.0, ao=0.25),
        "porte": matiere("porte", t["porte"], grain=0.07, scale=10.0, ao=0.12, ao_min=0.6),
        "toit_ivoire": matiere("toit_ivoire", t["ivoire"], grain=0.045, scale=4.0),
        "or": matiere("or", t["or"], grain=0.02, scale=3.0, ao=0.3, ao_min=0.6),
        "eau": matiere("eau", t["eau"], grain=0.02, scale=3.0, ao=0.1, ao_min=0.8, pied=0.001),
        "toile": matiere("toile", t["toile"], grain=0.03, scale=4.0, ao=0.3, ao_min=0.6),
        **{n: matiere(n, "#4a3222", grain=0.0, ao=0.2, ao_min=0.7) for n in VITRES},   # s'allument la nuit
        "door": matiere("door", "#4a3222", grain=0.0, ao=0.2, ao_min=0.7),
        "coupe": matiere("coupe", t["coupe"], grain=0.08, scale=9.0, ao=0.2),
        "feuille": matiere("feuille", t["feuille"], grain=0.05, scale=6.0, ao=0.2, ao_min=0.66, pied=0.001),
        "feuille2": matiere("feuille2", t["feuille2"], grain=0.05, scale=6.0, ao=0.2, ao_min=0.62, pied=0.001),
        "terre": matiere("terre", t["terre"], grain=0.12, scale=8.0, ao=0.25, pied=0.001),
        "brique_ronde": matiere("brique_ronde", t["brique"], briques=True, rond=FOUR_R),
        "brique_unie": matiere("brique_unie", t["brique"], grain=0.07, scale=7.0, ao=0.2),
        "suie": matiere("suie", "#4a3222", grain=0.0, ao=0.2, ao_min=0.7),
        "braise": matiere("braise", "#4a3222", grain=0.0, ao=0.2, ao_min=0.7),
    }


# --- Les pièces ------------------------------------------------------------------------------------

def _bouge(bm, amp):
    """L'argile n'est jamais tout à fait droite : un bruit large, de l'ordre du centimètre."""
    _graine[0] += 7.31
    for v in bm.verts:
        v.co += noise.noise_vector(v.co * 1.5 + Vector((_graine[0], 0, 0))) * amp


def bloc(nom, x, y, z, mat, rond=ROND, seg=3, fruit=0.0, cuts=3, amp=0.012):
    """Un volume d'argile : x, y, z en couples (début, fin). fruit : les murs rentrent vers le haut."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    c = Vector(((x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (z[0] + z[1]) / 2))
    s = Vector((x[1] - x[0], y[1] - y[0], z[1] - z[0]))
    for v in bm.verts:
        k = 1.0 - fruit * (v.co.z + 0.5)
        v.co = Vector((c.x + v.co.x * s.x * k, c.y + v.co.y * s.y * k, c.z + v.co.z * s.z))
    if cuts:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    if amp:
        _bouge(bm, amp)
    ob = T.new_object(nom, bm)
    ob.data.materials.append(mat)
    if rond:
        T.bevel(ob, rond, seg, 50.0)
        T.apply_all(ob)
    return ob


def prisme(nom, pts, z, mat, rond=ROND, seg=3, cuts=2, amp=0.01):
    """Un mur de plan quelconque : `pts`, son contour au sol (x, y), dans le sens direct."""
    bm = bmesh.new()
    vs = [bm.verts.new((p[0], p[1], z[0])) for p in pts]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in ext["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co.z = z[1]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if cuts:
        bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > 0.3], cuts=cuts)
    if amp:
        _bouge(bm, amp)
    ob = T.new_object(nom, bm)
    ob.data.materials.append(mat)
    if rond:
        T.bevel(ob, rond, seg, 50.0)
        T.apply_all(ob)
    return ob


def profil(nom, pts, axe, p0, p1, mat):
    """Un contour dressé (u, z) poussé de p0 à p1 : le long de y pour une façade (axe 1), de x pour un côté (axe 0)."""
    bm = bmesh.new()
    at = (lambda u, q, z: (u, q, z)) if axe == 1 else (lambda u, q, z: (q, u, z))
    a = [bm.verts.new(at(u, p0, z)) for u, z in pts]
    b = [bm.verts.new(at(u, p1, z)) for u, z in pts]
    bm.faces.new(a)
    bm.faces.new(b)
    for k in range(len(pts)):
        j = (k + 1) % len(pts)
        bm.faces.new((a[k], a[j], b[j], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object(nom, bm)
    ob.data.materials.append(mat)
    return ob


def arche(u, z0, larg, haut, cintre=True, seg=8):
    """Le contour d'une ouverture : droite, ou au haut arrondi."""
    r = larg * 0.5
    if not cintre:
        return [(u - r, z0), (u + r, z0), (u + r, z0 + haut), (u - r, z0 + haut)]
    pts = [(u - r, z0), (u + r, z0)]
    for k in range(seg + 1):
        a = math.pi * k / seg
        pts.append((u + r * math.cos(a), z0 + haut - r + r * math.sin(a)))
    return pts


def fenetre(corps, u, z0, mur, axe, larg=0.2, haut=0.28, cintre=False, creux=0.09, mat="window", M=None):
    """Creuse une fenêtre dans `corps`. `mur` : la position du mur sur l'axe, son signe donne le dehors."""
    sens = 1 if mur[1] > 0 else -1
    if mat == "window":
        mat = list(VITRES)[_vitre[0] % len(VITRES)]
        _vitre[0] += 1
    T.cut(corps, profil("c_fen", arche(u, z0, larg, haut, cintre), axe, mur[0] - sens * creux, mur[0] + sens * 0.2, M[mat]))


def porte(x, y, M, cadre="argile", z=0.0):
    """La porte bleue et son cadre, en façade (vers -Y), contre le mur en y. La même partout."""
    w, h = PORTE
    c = CADRE
    r = w / 2
    pts = [(x - r - c, z - 0.05), (x - r, z - 0.05), (x - r, z + h), (x + r, z + h), (x + r, z - 0.05), (x + r + c, z - 0.05),
           (x + r + c, z + h + c), (x - r - c, z + h + c)]
    f = profil("cadre", pts, 1, y - 0.075, y + 0.05, M[cadre])
    T.bevel(f, 0.026, 2, 50.0)
    T.apply_all(f)
    out = [f]
    n = 3
    for k in range(n):
        p = bloc("planche", (x - r + k * w / n + 0.004, x - r + (k + 1) * w / n - 0.004), (y - 0.032, y + 0.03),
                 (z - 0.05, z + h + 0.01), M["porte"], rond=0.009, seg=1, cuts=0, amp=0)
        out.append(p)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.022, segments=6, ring_count=4, location=(x + r - 0.08, y - 0.045, z + h * 0.48))
    k = bpy.context.active_object
    k.data.materials.append(M["bois"])
    out.append(k)
    return out


def poutres(x0, x1, y, z, n, mat, r=POUTRE_R):
    """Les bouts de poutres sous le toit, en façade."""
    out = []
    for k in range(n):
        x = x0 + (x1 - x0) * k / (n - 1)
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=POUTRE_OUT + 0.1, vertices=8,
                                            location=(x, y - POUTRE_OUT / 2 + 0.05, z), rotation=(math.pi / 2, 0, 0))
        ob = bpy.context.active_object
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        ob.data.materials.append(mat)
        T.bevel(ob, 0.012, 1, 50.0)
        T.apply_all(ob)
        out.append(ob)
    return out


def toit(x, y, z, M, mur="argile", sol="toit", creux=0.11, rond=0.06, k=1.0):
    """Le bord de toit : un rebord qui dépasse, un boudin par-dessus, la terrasse en creux. z : le haut.
    k : l'épaisseur du bord, 1 pour une maison, un peu plus pour une grande (une même finesse y paraît maigre)."""
    o = 0.055 * k
    haut, corniche = BORD * k, CORNICHE * k
    rebord = sans_dessus(bloc("rebord", (x[0] - o, x[1] + o), (y[0] - o, y[1] + o), (z - haut - corniche, z - haut + 0.03), M[mur],
                  rond=0.048 * k, seg=2, cuts=2), 0.25)
    i = 0.015
    boudin = bloc("boudin", (x[0] - i, x[1] + i), (y[0] - i, y[1] + i), (z - haut - 0.05, z), M[mur], rond=0, cuts=3)
    t = MUR * k - i
    cutter = bloc("c_toit", (x[0] + t, x[1] - t), (y[0] + t, y[1] - t), (z - creux, z + 0.4), M[sol], rond=0, cuts=0, amp=0)
    T.cut(boudin, cutter)
    T.bevel(boudin, rond * k, 2, 50.0)
    T.apply_all(boudin)
    return [rebord, boudin]


def cour(x, y0, y1, haut, M, mat="argile", ouverture=OUVERTURE, rond=0.06, bas=-0.08, deb=0.0):
    """La cour devant la maison : un muret en deux équerres, ouvert au milieu ; son sol est le sable, comme
    sur la planche. y0 : le mur de la maison, y1 : le devant (y1 < y0). deb : déborde d'autant de chaque côté
    (un chaperon posé sur le muret, une plinthe à son pied), de la hauteur bas à haut."""
    xm = (x[0] + x[1]) / 2
    x = (x[0] - deb, x[1] + deb)
    y1 -= deb
    g = ouverture / 2 - deb
    e = MUR + 2 * deb
    a = [(x[0], y0), (x[0], y1), (xm - g, y1), (xm - g, y1 + e), (x[0] + e, y1 + e), (x[0] + e, y0)]
    b = [(x[1], y0), (x[1] - e, y0), (x[1] - e, y1 + e), (xm + g, y1 + e), (xm + g, y1), (x[1], y1)]
    f = (1, 1) if deb else (2, 1)
    return [prisme("muret", q, (bas, haut), M[mat], rond, *f) for q in (a, b)]


def auvent(x, y, z, M, creux=0.07):
    """Une toile tendue du mur (x[0], z[0]) à deux perches (x[1], z[1]), qui pend un peu au milieu."""
    nx, ny = 5, 4
    bm = bmesh.new()
    g = []
    for dz in (0.0, -0.022):
        for i in range(nx + 1):
            for j in range(ny + 1):
                u, v = i / nx, j / ny
                h = z[0] + (z[1] - z[0]) * u - creux * 4 * u * (1 - u) * (0.55 + 0.45 * 4 * v * (1 - v)) - 0.03 * 4 * v * (1 - v)
                g.append(bm.verts.new((x[0] + (x[1] - x[0]) * u, y[0] + (y[1] - y[0]) * v, h + dz)))
    q = lambda l, i, j: g[l * (nx + 1) * (ny + 1) + i * (ny + 1) + j]  # noqa: E731
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((q(0, i, j), q(0, i + 1, j), q(0, i + 1, j + 1), q(0, i, j + 1)))
    for a, b in [((i, 0), (i + 1, 0)) for i in range(nx)] + [((nx, j), (nx, j + 1)) for j in range(ny)] \
            + [((i + 1, ny), (i, ny)) for i in range(nx)] + [((0, j + 1), (0, j)) for j in range(ny)]:
        bm.faces.new((q(1, *a), q(1, *b), q(0, *b), q(0, *a)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("toile", bm)
    ob.data.materials.append(M["toile"])
    return ob


def perche(x, y, z0, z1, M, r=0.022):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=z1 - z0, vertices=7, location=(x, y, (z0 + z1) / 2))
    ob = bpy.context.active_object
    ob.data.materials.append(M["bois"])
    return ob


def sans_dessus(ob, marge=0.1):
    """Enlève le dessus caché d'une pièce prise dans un mur : il se verrait dans un chantier coupé à mi-mur."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    x0, x1, y0, y1 = min(xs) + marge, max(xs) - marge, min(ys) + marge, max(ys) - marge
    f = [f for f in bm.faces if abs(f.normal.z) > 0.9 and x0 < f.calc_center_median().x < x1 and y0 < f.calc_center_median().y < y1]
    bmesh.ops.delete(bm, geom=f, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def bandeau(x, y, z, mat, o=0.055, rond=0.048):
    """Le boudin qui marque l'étage, tout autour."""
    return sans_dessus(bloc("bandeau", (x[0] - o, x[1] + o), (y[0] - o, y[1] + o), z, mat, rond=rond, seg=2, cuts=2), 0.2)


def encadre(u, z0, larg, haut, y, mat, e=0.07, out=0.045, appui=False, seg=8):
    """Le cadre en relief d'une ouverture en arc, en façade (mur en y). appui : fermé en bas (une fenêtre)."""
    # Le cadre mord un peu sur l'ouverture : deux faces confondues donneraient un liseré noir à la cuisson.
    a = arche(u, z0 + (0.006 if appui else 0.0), larg - 0.014, haut - (0.013 if appui else 0.007), True, seg)
    b = arche(u, z0, larg + 2 * e, haut + e, True, seg)
    # De bas à droite à bas à gauche, en passant par l'arc.
    a, b = a[1:] + a[:1], b[1:] + b[:1]
    if appui:
        b[0], b[-1] = (b[0][0], z0 - e), (b[-1][0], z0 - e)
    bm = bmesh.new()
    v = [[bm.verts.new((q[0], yy, q[1])) for yy in (y - out, y + 0.05)] for q in a + b]
    n = len(a)
    for k in range(n if appui else n - 1):
        j = (k + 1) % n
        bm.faces.new((v[k][0], v[j][0], v[n + j][0], v[n + k][0]))
        bm.faces.new((v[n + k][0], v[n + j][0], v[n + j][1], v[n + k][1]))
        bm.faces.new((v[j][0], v[k][0], v[k][1], v[j][1]))
    if not appui:
        for k in (0, n - 1):
            bm.faces.new((v[k][0], v[n + k][0], v[n + k][1], v[k][1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("encadre", bm)
    ob.data.materials.append(mat)
    T.bevel(ob, 0.018, 2, 50.0)
    T.apply_all(ob)
    return ob


def porte_arc(x, y, larg, haut, M):
    """La porte bleue du kit, au haut arrondi, au fond d'une niche."""
    r = larg / 2
    out = []
    for k in range(3):
        a, b = x - r + k * larg / 3 + 0.004, x - r + (k + 1) * larg / 3 - 0.004
        z = lambda u: haut - r + math.sqrt(max(r * r - (u - x) ** 2, 0.0))  # noqa: E731
        us = [b + (a - b) * i / 4 for i in range(5)]
        p = profil("planche", [(a, -0.05), (b, -0.05)] + [(u, z(u)) for u in us], 1, y - 0.035, y + 0.03, M["porte"])
        out.append(p)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.024, segments=6, ring_count=4, location=(x + r - 0.09, y - 0.05, haut * 0.45))
    k = bpy.context.active_object
    k.data.materials.append(M["bois"])
    return out + [k]


def tourne(nom, profil_rz, centre, mat, seg=20):
    """Une pièce ronde : le contour (rayon, hauteur) tourné autour de son axe (dôme, tambour, vasque)."""
    bm = bmesh.new()
    rangs = []
    for r, z in profil_rz:
        if r < 1e-4:
            rangs.append([bm.verts.new((centre[0], centre[1], z))])
        else:
            rangs.append([bm.verts.new((centre[0] + r * math.cos(math.tau * k / seg), centre[1] + r * math.sin(math.tau * k / seg), z))
                          for k in range(seg)])
    for a, b in zip(rangs, rangs[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            q = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
            q = [v for i, v in enumerate(q) if v not in q[:i]]
            if len(q) > 2:
                bm.faces.new(q)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object(nom, bm)
    ob.data.materials.append(mat)
    return ob


def bassin(x, y, M, bord="ivoire"):
    """Le bassin de la cour : une margelle arrondie et l'eau un peu en dessous."""
    m = bloc("margelle", x, y, (-0.06, 0.085), M[bord], rond=0, cuts=0, amp=0)
    T.cut(m, bloc("c_eau", (x[0] + 0.09, x[1] - 0.09), (y[0] + 0.09, y[1] - 0.09), (0.04, 0.3), M["eau"], rond=0, cuts=0, amp=0))
    T.bevel(m, 0.026, 2, 50.0)
    T.apply_all(m)
    return m


def lisser(ob):
    """Les normales : franches aux arêtes vives, calées sur les grandes faces ailleurs. Les biseaux de models.py
    laissent des normales figées qu'un creux (une fenêtre) déforme ensuite en étoile : on repart de zéro."""
    T.activate(ob)
    if ob.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    T.smooth(ob, 48.0)
    # En triangles avant de déplier la texture : un mur percé, à peine gauchi, se replie sinon sur lui-même.
    t = ob.modifiers.new("triangles", "TRIANGULATE")
    t.ngon_method = "BEAUTY"
    m = ob.modifiers.new("normales", "WEIGHTED_NORMAL")
    m.keep_sharp = True
    m.weight = 80
    T.apply_all(ob)


def finir(pieces, nom):
    """Réunit, adoucit, cuit et exporte game/models/<nom>.glb (un objet du même nom, tirets en _)."""
    if "--pieces" in T.ARGS:    # où vont les triangles
        poids = {}
        for o in pieces:
            o.data.calc_loop_triangles()
            k = o.name.split(".")[0]
            poids[k] = poids.get(k, 0) + len(o.data.loop_triangles)
        print("[pieces]", nom, sorted(poids.items(), key=lambda q: -q[1]))
    ob = T.join(pieces, nom.replace("-", "_"), origin=(0, 0, 0))
    lisser(ob)
    ob.data.calc_loop_triangles()
    print(f"[famille] {nom} : {len(ob.data.loop_triangles)} triangles, {[round(d, 2) for d in ob.dimensions]} m")
    T.bake(ob, T.TEX)
    T.export([ob], nom)


# --- Les bâtiments ---------------------------------------------------------------------------------

# La maison et la maison de brique : 1,8 × 2,15 m au sol, dans une case de 2,5 m.
LX = (-0.9, 0.9)
LY = (-0.225, 1.075)    # le cube ; la cour va de là à LC
LC = -1.075
LH = 1.5


def _logis(M, brique=False):
    """Le cube, sa cour, sa porte, ses poutres : commun à la maison et à la maison de brique."""
    corps = bloc("corps", LX, LY, (-0.12, LH - BORD), M["argile"], rond=0.06, fruit=0.02)
    for x in LX:
        fenetre(corps, 0.45, 0.84 if brique else 0.72, (x, x), 0, M=M)
    p = [corps]
    if brique:
        o = 0.018
        bas = bloc("bas", (LX[0] - o, LX[1] + o), (LY[0] - o, LY[1] + o), (-0.12, RANG * 6), M["brique"], rond=0.035, fruit=0.008, amp=0.008)
        # Son dessus est caché dans le mur d'argile : on l'enlève, il se verrait dans un chantier coupé à mi-mur.
        bm = bmesh.new()
        bm.from_mesh(bas.data)
        dedans = [f for f in bm.faces if f.normal.z > 0.9 and abs(f.calc_center_median().x) < LX[1] - 0.06]
        bmesh.ops.delete(bm, geom=dedans, context="FACES")
        bm.to_mesh(bas.data)
        bm.free()
        p.append(bas)
    p += toit(LX, LY, LH, M)
    p += poutres(LX[0] + 0.2, LX[1] - 0.2, LY[0], LH - BORD - CORNICHE - 0.085, 6, M["bois"])
    p += porte(0.0, LY[0] - (0.018 if brique else 0.0), M)
    p += cour(LX, LY[0] + 0.06, LC, MURET, M)
    return p


def maison():
    finir(_logis(matieres()), "famille-maison")


def maison_brique():
    M = matieres()
    p = _logis(M, brique=True)
    # La chambre sur le toit, à gauche vue de la porte, et l'auvent de la terrasse.
    z = LH - 0.11
    cx, cy, h = (-0.72, 0.06), (0.1, 0.92), 0.72
    chambre = bloc("chambre", cx, cy, (z - 0.05, z + h - 0.08), M["argile"], rond=0.045, seg=2, fruit=0.02, cuts=1, amp=0.006)
    fenetre(chambre, (cx[0] + cx[1]) / 2, z + 0.24, (cy[0], -1), 1, larg=0.17, haut=0.26, cintre=True, M=M)
    fenetre(chambre, cy[0] + 0.4, z + 0.24, (cx[0], -1), 0, larg=0.17, haut=0.26, cintre=True, M=M)
    fenetre(chambre, cy[0] + 0.42, z, (cx[1], 1), 0, larg=0.3, haut=0.5, mat="door", M=M)
    p.append(chambre)
    p += _petit_toit(cx, cy, z + h, M)
    ay = (cy[0] + 0.02, cy[1] - 0.04)
    p.append(auvent((cx[1] - 0.02, 0.76), ay, (z + h - 0.12, z + 0.5), M))
    p += [perche(0.73, ay[0] + 0.03, z - 0.05, z + 0.53, M), perche(0.73, ay[1] - 0.03, z - 0.05, z + 0.53, M)]
    finir(p, "famille-maison-brique")


def _petit_toit(x, y, z, M):
    """Le bord de toit d'une petite pièce : le boudin seul, plus fin."""
    b = bloc("boudin", (x[0] - 0.03, x[1] + 0.03), (y[0] - 0.03, y[1] + 0.03), (z - 0.15, z), M["argile"], rond=0, cuts=1, amp=0.006)
    T.cut(b, bloc("c_toit", (x[0] + 0.1, x[1] - 0.1), (y[0] + 0.1, y[1] - 0.1), (z - 0.07, z + 0.3), M["toit"], rond=0, cuts=0, amp=0))
    T.bevel(b, 0.042, 2, 50.0)
    T.apply_all(b)
    return [b]


# La villa et le palais : 3,6 × 4,1 m au sol, dans deux cases sur deux. Le même volume, la matière change.
VX = (-1.8, 1.8)
VY = (-0.25, 2.05)
VC = -2.05
VH = 2.6
VE = (1.06, 1.22)       # le bandeau de l'étage
VK = 1.4                # son bord de toit, plus épais que celui de la maison
VPOUTRE = 0.066
VMURET = 0.55
VOUV = 0.62


def _etage(M, corps, mur):
    """Ce que la villa et le palais partagent : le bandeau, le toit, les fenêtres des côtés."""
    for x in VX:
        for y in (0.3, 1.45):
            fenetre(corps, y, 1.5, (x, x), 0, larg=0.23, haut=0.4, cintre=True, M=M)
    return [bandeau(VX, VY, VE, M[mur], o=0.075, rond=0.062)] \
        + toit(VX, VY, VH, M, mur=mur, sol="toit" if mur == "argile" else "toit_ivoire", creux=0.14, k=VK)


def villa():
    M = matieres()
    o = 0.018
    corps = bloc("corps", VX, VY, (VE[0] + 0.05, VH - BORD * VK), M["argile"], rond=0.06, fruit=0.01)
    bas = bloc("bas", (VX[0] - o, VX[1] + o), (VY[0] - o, VY[1] + o), (-0.12, VE[0] + 0.07), M["brique"], rond=0.035, amp=0.008)
    for x in (-1.05, 0.0, 1.05):
        fenetre(corps, x, 1.5, (VY[0], -1), 1, larg=0.24, haut=0.4, cintre=True, M=M)
    for x in (-1.05, 1.05):
        fenetre(bas, x, 0.44, (VY[0] - o, -1), 1, larg=0.26, haut=0.3, M=M)
    for x in VX:
        fenetre(bas, 0.85, 0.44, (x + math.copysign(o, x), x), 0, larg=0.26, haut=0.3, M=M)
    p = [corps, sans_dessus(bas)] + _etage(M, corps, "argile")
    p += poutres(VX[0] + 0.3, VX[1] - 0.3, VY[0], VH - (BORD + CORNICHE) * VK - 0.095, 6, M["bois"], VPOUTRE)
    p += porte(0.0, VY[0] - o, M)
    # Le muret en brique, coiffé d'argile.
    y0 = VY[0] + 0.06
    p += cour(VX, y0, VC, VMURET - 0.06, M, "brique", VOUV, rond=0.03)
    p += cour(VX, y0, VC, VMURET, M, "argile", VOUV, rond=0.045, bas=VMURET - 0.11, deb=0.025)
    p.append(bassin((0.5, 1.5), (-1.74, -0.82), M))
    finir(p, "famille-villa")


def palais():
    M = matieres()
    iv = M["ivoire"]
    f = VY[0]
    corps = bloc("corps", VX, VY, (-0.12, VH - BORD * VK), iv, rond=0.06, fruit=0.012)
    # Les trois arches du bas : des niches ; la porte au milieu, une petite fenêtre au fond des deux autres.
    niches = [(-1.08, 0.62, 0.92), (0.0, 0.56, 0.92), (1.08, 0.62, 0.92)]
    p = []
    for x, w, h in niches:
        T.cut(corps, profil("c_niche", arche(x, -0.2, w, h + 0.2, True, 10), 1, f - 0.3, f + 0.17, iv))
        p.append(encadre(x, -0.05, w, h + 0.05, f, iv, e=0.075, out=0.05))
        if x:
            fenetre(corps, x, 0.42, (f + 0.17, -1), 1, larg=0.22, haut=0.26, creux=0.07, M=M)
    for x in (-1.05, 0.0, 1.05):
        fenetre(corps, x, 1.5, (f, -1), 1, larg=0.24, haut=0.4, cintre=True, M=M)
        p.append(encadre(x, 1.5, 0.24, 0.4, f + 0.012, iv, e=0.06, out=0.035, appui=True, seg=5))
    p = [corps] + p + _etage(M, corps, "ivoire")
    p += porte_arc(0.0, f + 0.17, 0.54, 0.91, M)
    p += poutres(VX[0] + 0.3, VX[1] - 0.3, f, VH - (BORD + CORNICHE) * VK - 0.095, 6, M["or"], VPOUTRE)
    y0 = f + 0.06
    p += cour(VX, y0, VC, VMURET, M, "ivoire", VOUV, rond=0.055)
    p += cour(VX, y0, VC, 0.1, M, "ivoire", VOUV, rond=0.02, deb=0.025)
    # Le dôme d'or sur son tambour, au fond à gauche vu de la porte.
    c = (-0.82, 1.2)
    z = VH - 0.14
    p.append(tourne("tambour", [(0.64, z - 0.03), (0.64, z + 0.15), (0.625, z + 0.185), (0.59, z + 0.2), (0.5, z + 0.2)], c, iv, 24))
    R = 0.565
    p.append(tourne("dome", [(R * math.cos(a) * (1 + 0.04 * math.sin(2 * a)), z + 0.17 + R * 1.02 * math.sin(a))
                             for a in [math.pi / 2 * k / 8 for k in range(9)]], c, M["or"], 24))
    h = z + 0.17 + R * 1.02
    p.append(tourne("epi", [(0.075, h - 0.02), (0.055, h + 0.02), (0.02, h + 0.04), (0.036, h + 0.08), (0.02, h + 0.115), (0.0, h + 0.19)], c, M["or"], 8))
    finir(p, "famille-palais")


# --- Les ateliers et le jardin ----------------------------------------------------------------------
# L'argile, les murets et les poutres des maisons, sans porte bleue ni toit plat : c'est ce qui les distingue.

def rondin(a, b, r, M, cotes=9):
    """Une grume de a à b : l'écorce, et le bois clair de la coupe à ses deux bouts."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=cotes, location=(a + b) / 2,
                                        rotation=d.to_track_quat("Z", "Y").to_euler())
    ob = bpy.context.active_object
    ob.name = "rondin"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=False)
    ob.data.materials.append(M["bois"])
    ob.data.materials.append(M["coupe"])
    ax = d.normalized()
    for f in ob.data.polygons:
        f.material_index = 1 if abs(f.normal.dot(ax)) > 0.9 else 0
    return ob


def tas_rondins(c, n, long, r, M):
    """Des grumes en pyramide, couchées le long de y, n au premier rang."""
    out = []
    for rang in range(n):
        for k in range(n - rang):
            x = c[0] + (k - (n - rang - 1) / 2) * r * 2.04
            z = r * 0.94 + rang * r * 1.74
            dy = 0.05 * math.sin(k * 2.4 + rang * 1.7)
            out.append(rondin((x, c[1] - long / 2 + dy, z), (x, c[1] + long / 2 + dy, z), r * (1 - 0.06 * ((k + rang) % 2)), M))
    return out


def planche(x, y, z, M, mat="coupe", rot=0.0, rond=0.012):
    """Une planche, ou une brique : un petit bloc net, tourné de rot autour de son centre."""
    c = ((x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (z[0] + z[1]) / 2)
    ob = T.box("planche", c, (x[1] - x[0], y[1] - y[0], z[1] - z[0]), M[mat], rot_z=rot)
    if rond:
        T.bevel(ob, rond, 1, 50.0)
        T.apply_all(ob)
    return ob


def pile_briques(c, nx, ny, hauts, M, mat="brique_unie", b=(0.2, 0.1, 0.085)):
    """Des briques empilées : hauts[i], le nombre de rangs de la colonne i ; les rangs se croisent d'un rien."""
    out = []
    for i in range(nx):
        for k in range(hauts[i]):
            for j in range(ny):
                x = c[0] + (i - (nx - 1) / 2) * (b[0] + 0.01) + 0.012 * math.sin(k * 3 + j)
                y = c[1] + (j - (ny - 1) / 2) * (b[1] + 0.01) + 0.008 * math.cos(k * 2 + i)
                out.append(planche((x - b[0] / 2, x + b[0] / 2), (y - b[1] / 2, y + b[1] / 2),
                                   (k * b[2], (k + 1) * b[2] - 0.006), M, mat, 0.05 * math.sin(i * 5 + k * 7 + j * 3), rond=0))
    return out


def enclos(d, haut, M, mat="argile", ouverture=0.52, bas=-0.08, rond=0.065):
    """Un enclos carré de demi-côté d, ouvert au milieu du devant : la cour des maisons, refermée."""
    e = MUR
    g = ouverture / 2
    pts = [(-g, -d), (-g, -d + e), (-d + e, -d + e), (-d + e, d - e), (d - e, d - e), (d - e, -d + e), (g, -d + e), (g, -d),
           (d, -d), (d, d), (-d, d), (-d, -d)]
    return prisme("muret", pts[::-1], (bas, haut), M[mat], rond, 2, 2)


def agave(c, r, h, M, n=8, mat="feuille", a0=0.0):
    """Une touffe de feuilles pointues, chacune une lame à trois côtés (elle se voit de partout)."""
    bm = bmesh.new()
    for k in range(n):
        a = a0 + math.tau * k / n + 0.16 * math.sin(k * 5.1)
        haut = k % 3 == 0
        d = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-d.y, d.x, 0))
        long, dresse = (r * 0.55, h) if haut else (r, h * 0.62)
        w = r * 0.2
        pied = Vector(c) + d * r * 0.08
        mid = Vector(c) + d * long * 0.55 + Vector((0, 0, dresse * 0.72))
        bout = Vector(c) + d * long + Vector((0, 0, dresse))
        bas = [bm.verts.new(pied + t * w * 0.6), bm.verts.new(pied - t * w * 0.6), bm.verts.new(pied + d * w * 0.5 + Vector((0, 0, -0.02)))]
        v = [bm.verts.new(mid + t * w), bm.verts.new(mid - t * w), bm.verts.new(mid + d * w * 0.35 - Vector((0, 0, w * 0.7)))]
        p = bm.verts.new(bout)
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((bas[i], bas[j], v[j], v[i]))
            bm.faces.new((v[i], v[j], p))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("agave", bm)
    ob.data.materials.append(M[mat])
    return ob


def buisson(c, r, M, mat="feuille2"):
    """Un buisson rond : deux couronnes de feuilles courtes, serrées."""
    return [agave(c, r, r * 1.1, M, 10, mat, c[0]), agave((c[0], c[1], c[2] + r * 0.4), r * 0.72, r * 1.15, M, 8, mat, c[1] + 0.4)]


def scierie():
    """Le mur du fond et son bord de toit, un auvent de planches, la fente de la lame. Le jeu pose la lame
    (KingdomView.SAW_CENTER), le scieur et un tas de grumes."""
    M = matieres()
    w, y = 1.12, 0.9
    mur = bloc("corps", (-w, w), (y, y + 0.22), (-0.12, 1.62), M["argile"], rond=0.055, seg=2, fruit=0.015)
    boudin = bloc("boudin", (-w - 0.055, w + 0.055), (y - 0.05, y + 0.27), (1.55, 1.78), M["argile"], rond=0.08, seg=3, cuts=3)
    p = [mur, boudin]
    p += poutres(-0.92, 0.92, y, 1.42, 5, M["bois"], 0.064)
    # L'auvent : neuf planches posées sur la poutre de devant, un peu inégales.
    z0, z1, y0, y1 = 1.27, 0.92, y + 0.03, -0.24
    pente = math.atan2(z0 - z1, y0 - y1)
    n = 9
    long = math.hypot(z0 - z1, y0 - y1)
    for k in range(n):
        x = -0.92 + 1.84 * (k + 0.5) / n
        d = 0.035 * math.sin(k * 2.3)
        ob = T.box("planche", (x, (y0 + y1) / 2 - d / 2, (z0 + z1) / 2 + 0.006 * math.sin(k * 4.1)), (1.84 / n - 0.006, long + d, 0.045), M["bois"])
        ob.rotation_euler = (pente, 0, 0.012 * math.sin(k * 3.7))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        T.bevel(ob, 0.012, 1, 50.0)
        T.apply_all(ob)
        p.append(ob)
    yp = y1 + 0.13
    p.append(T.beam("poutre", (-0.93, yp, 0.9), (0.93, yp, 0.9), 0.075, M["bois"]))
    for x in (-0.8, 0.8):
        p.append(T.beam("poteau", (x, yp, -0.05), (x, yp, 0.88), 0.095, M["bois"]))
    # La lame sort d'une fente, entre deux madriers couchés dans le sable.
    f = SCIE_Y
    for s in (-1, 1):
        p.append(planche((-0.62, 0.62), (f + s * 0.085 - 0.05, f + s * 0.085 + 0.05), (-0.03, 0.05), M, "bois"))
    p.append(planche((-0.6, 0.6), (f - 0.04, f + 0.04), (-0.03, 0.012), M, "suie", rond=0))
    finir(p, "famille-scierie")


SCIE_Y = -0.6       # la lame, devant l'auvent : KingdomView.SAW_CENTER (z = 0,6 dans le jeu)


def briqueterie():
    """Un four en ruche au milieu de la cour : socle de brique, dôme d'argile, la bouche vers l'ouverture."""
    M = matieres()
    R, h = FOUR_R, RANG * 4
    socle = tourne("socle", [(0, -0.1), (R, -0.1), (R, h - 0.05), (R - 0.035, h), (0, h)], (0, 0), M["brique_ronde"], 28)
    T.cut(socle, profil("c_bouche", arche(0.0, -0.06, 0.36, 0.45, True, 8), 1, -R - 0.2, -R + 0.3, M["braise"]))
    r, d = 0.61, 0.7
    dome = tourne("dome", [(r * math.cos(a) ** 0.8, h - 0.02 + d * math.sin(a)) for a in [1.4 * k / 8 for k in range(9)]]
                  + [(0.0, h - 0.02 + d * math.sin(1.4))], (0, 0), M["argile"], 24)
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    _bouge(bm, 0.022)
    bm.to_mesh(dome.data)
    bm.free()
    z = h + d * 0.955
    trou = tourne("col", [(0.165, z - 0.06), (0.155, z + 0.05), (0.125, z + 0.065), (0.1, z + 0.05), (0.095, z + 0.0)], (0, 0), M["argile"], 14)
    fond = tourne("fond", [(0.1, z + 0.012), (0.0, z + 0.012)], (0, 0), M["suie"], 14)
    p = [enclos(1.1, MURET, M, ouverture=0.84), socle, dome, trou, fond]
    p += pile_briques((0.69, 0.73), 2, 3, (5, 3), M)
    p += pile_briques((-0.76, 0.66), 1, 2, (2,), M)
    finir(p, "famille-briqueterie")


def jardin():
    """La cour d'une maison, plantée : trois plates-bandes le long des murs, une vasque au milieu. Le palmier
    du coin est celui de la ville (town_ground.gd)."""
    M = matieres()
    d, e = 1.1, MUR
    i = d - e + 0.02
    b = 0.4             # la largeur d'une plate-bande
    g = i - b
    # La bordure en U, la terre en creux.
    u = lambda o: [(-i, -0.78 - o), (-g + o, -0.78 - o), (-g + o, g - o), (g - o, g - o), (g - o, -0.78 - o), (i, -0.78 - o), (i, i), (-i, i)]  # noqa: E731
    bord = prisme("bordure", u(0.055), (-0.05, 0.13), M["argile"], 0.022, 1, 0, amp=0)
    terre = prisme("terre", u(-0.01), (0.02, 0.145), M["terre"], 0, 1, 0, amp=0)
    p = [enclos(d, MURET, M), bord, terre]
    t = 0.14
    m = i - b * 0.5
    for x, y, r, h, n, mat, a in ((-m, -0.54, 0.26, 0.32, 8, "feuille", 0.3), (-m, 0.24, 0.28, 0.36, 8, "feuille", 1.0),
                                  (-0.2, m, 0.28, 0.38, 8, "feuille", 0.6), (0.66, m - 0.02, 0.31, 0.42, 9, "feuille", 0.1),
                                  (m, 0.16, 0.27, 0.36, 8, "feuille", 0.8), (m, -0.6, 0.24, 0.31, 8, "feuille", 0.2)):
        p.append(agave((x, y, t), r, h, M, n, mat, a))
    for x, y, r in ((-m, -0.15, 0.22), (0.24, m, 0.23), (m, -0.23, 0.22)):
        p += buisson((x, y, t), r, M)
    # La vasque : une coupe d'argile et son eau.
    c = (0.0, -0.1)
    p.append(tourne("vasque", [(0.14, -0.04), (0.14, 0.03), (0.11, 0.07), (0.2, 0.17), (0.24, 0.27), (0.22, 0.29), (0.19, 0.275), (0.175, 0.24)], c, M["argile"], 18))
    p.append(tourne("eau", [(0.18, 0.247), (0.0, 0.247)], c, M["eau"], 18))
    finir(p, "famille-jardin")


def finir_lot(groupes, fichier):
    """Plusieurs petits modèles dans un seul glb et une seule texture : chacun cuit à l'écart des autres, puis
    rendu à son origine. groupes : {nœud: pièces}."""
    obs = []
    for k, (nom, pieces) in enumerate(groupes.items()):
        ob = T.join(pieces, nom, origin=(0, 0, 0))
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)    # la première pièce peut être tournée
        lisser(ob)
        ob.data.transform(Matrix.Translation((k * 14.0, 0, 0)))
        ob.vertex_groups.new(name=nom).add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        ob.data.calc_loop_triangles()
        print(f"[famille] {fichier}/{nom} : {len(ob.data.loop_triangles)} triangles")
        obs.append(ob)
    noms = list(groupes)
    tout = T.join(obs, "lot", origin=(0, 0, 0))
    T.bake(tout, T.TEX)
    out = []
    for k, nom in enumerate(noms):
        v = C.variant(tout, nom + "_", keep=nom)
        v.data.transform(Matrix.Translation((-k * 14.0, 0, 0)))
        out.append(v)
    for v, nom in zip(out, noms):
        v.vertex_groups.clear()
        v.name = nom
    T.export(out, fichier)


def cours():
    """Ce qu'il y a à côté des ateliers : le tas de grumes de la scierie, et la cour de chacun (KingdomView._yard),
    2,5 m de côté ; celle de la carrière, 5 m de long (x)."""
    M = matieres()
    grumes = tas_rondins((0, 0), 3, 0.86, 0.088, M)
    # Scierie : deux piles de planches sur cales, un tas de grumes.
    sc = []
    for x, rangs in ((-0.62, 7), (0.12, 5)):
        for y in (-0.42, 0.42):
            sc.append(planche((x - 0.3, x + 0.3), (y - 0.035, y + 0.035), (-0.02, 0.05), M, "bois"))
        for k in range(rangs):
            for j in range(3):
                o = x + (j - 1) * 0.2 + 0.008 * math.sin(k * 3 + j * 2)
                dy = 0.03 * math.sin(k * 2.1 + j * 1.3)
                sc.append(planche((o - 0.099, o + 0.099), (-0.6 + dy, 0.6 + dy), (0.05 + k * 0.055, 0.1 + k * 0.055), M, "coupe",
                                  rond=0.012 if k == rangs - 1 else 0))
    sc += tas_rondins((0.82, 0.05), 3, 1.05, 0.092, M)
    # Briqueterie : des briques crues, en argile, qui sèchent en rangs ; une pile de briques cuites, haute de
    # 0,62 m, au même endroit que KingdomView._pile.
    br = []
    for rang in range(4):
        for k in range(4):
            x, y = -0.86 + k * 0.34, (rang - 1.5) * 0.42
            br.append(planche((x - 0.115, x + 0.115), (y - 0.06, y + 0.06), (-0.01, 0.11), M, "argile", 0.07 * math.sin(k * 3 + rang * 5), rond=0.02))
    br += pile_briques((0.825, 0.0), 2, 5, (7, 7), M)
    br += pile_briques((0.8, 0.5), 1, 2, (3,), M)
    # Carrière : des blocs de pierre ivoire, la pile à -0,6 m du milieu, haute de 1,1 m.
    ca = []
    for (x, y, z), (a, b, c), rot in (((-0.6, 0.0, 0.0), (0.95, 0.8, 0.58), 0.08), ((-0.56, 0.02, 0.57), (0.72, 0.62, 0.52), -0.14),
                                      ((0.36, 0.42, 0.0), (0.66, 0.6, 0.5), 0.3), ((0.95, -0.35, 0.0), (0.7, 0.56, 0.46), -0.22),
                                      ((-1.62, 0.34, 0.0), (0.6, 0.6, 0.46), 0.42), ((1.75, 0.28, 0.0), (0.56, 0.5, 0.42), 0.1),
                                      ((-1.5, -0.5, 0.0), (0.42, 0.36, 0.3), -0.3)):
        ca.append(cube((x, y, z), (a, b, c), rot, M))
    finir_lot({"tas_grumes": grumes, "cour_scierie": sc, "cour_briqueterie": br, "cour_carriere": ca}, "famille-cours")


def cube(c, t, rot, M, mat="ivoire", rond=0.06):
    """Un bloc de pierre taillée, les arêtes usées. c : le milieu de son pied."""
    ob = T.box("bloc", (c[0], c[1], c[2] + t[2] / 2), t, M[mat], rot_z=rot)
    T.bevel(ob, rond, 2, 50.0)
    T.apply_all(ob)
    return ob


# La carrière : la fosse de carriere.py (même ouverture, même profondeur, même grue animée), en pierre ivoire et
# en trois gradins doux, avec le mur d'argile en équerre de la planche. Mêmes nombres que KingdomView.PIT_*.
GRADIN = 0.6
MARCHE = 0.45
LOT = (7.5, 5.0)


def carriere():
    C.STEP_H, C.LEDGE, C.STEPS, C.DEPTH = GRADIN, MARCHE, 3, GRADIN * 3
    C.ground()
    M = matieres()
    iv = "#ecd2a4"      # plus claire que l'ivoire du palais : la fosse est presque toute à l'ombre
    F = {"face": C.pit_material("face", "", marble=(iv, iv, "#cfa873"), grain=0.05, ao_dist=0.9, ao_min=0.55),
         "terrace": C.pit_material("terrace", iv, grain=0.06, scale=5.0, ao_dist=0.9, ao_min=0.55),
         "marble": C.pit_material("marble", iv, grain=0.04, ao_dist=0.6, ao_min=0.5),
         "wood": M["bois"], "plank_light": M["bois"], "rope": M["bois"], "iron": M["suie"], "stone": M["argile"],
         "torch": T.material("torch", "#ffb15a", grain=0.0, ao_min=1.0)}
    F["marble2"] = F["marble"]
    for m in (F["face"], F["terrace"], F["marble"]):
        for n in m.node_tree.nodes:
            if n.type != "MAP_RANGE":
                continue
            if abs(n.inputs["From Min"].default_value + C.DEPTH) < 1e-4:
                n.inputs["To Min"].default_value = 0.88
            elif abs(n.inputs["From Min"].default_value + 0.4) < 1e-4:
                n.inputs["From Min"].default_value, n.inputs["From Max"].default_value = -0.12, 0.02    # un liseré de sable en haut
    fosse = C.pit(F)
    grue = C.crane(F)
    fond, l1 = -C.DEPTH, -GRADIN
    p = [fosse] + grue
    bas = C.OPEN - 2 * MARCHE
    p += C.ladder(F, (-bas + 0.3, -0.4, fond), (-bas + 0.03, -0.4, l1 * 2 + 0.12))
    p += C.ladder(F, (-C.OPEN + 0.26, 0.62, l1), (-C.OPEN + 0.04, 0.62, 0.16))
    p.append(C.block(F, "bloc", (0.72, -0.88, fond + 0.26), (0.72, 0.56, 0.52), 0.12))
    p.append(C.block(F, "bloc", (-0.7, 0.86, fond + 0.2), (0.5, 0.44, 0.4), -0.3))
    p.append(C.block(F, "bloc", (0.5, C.OPEN - MARCHE * 0.5, l1 + 0.17), (0.5, 0.33, 0.34), 0.05))
    bouge = {"fleche": "fleche", "hauban": "fleche", "poulie": "fleche", "corde": "corde", "bloc_leve": "bloc", "crochet": "bloc"}
    for o in grue:
        idx = list(range(len(o.data.vertices)))
        o.vertex_groups.new(name="grue").add(idx, 1.0, "REPLACE")
        part = bouge.get(o.name.split(".")[0])
        if part:
            o.vertex_groups.new(name=part).add(idx, 1.0, "REPLACE")
    # Le mur en équerre : au fond et à gauche du lot vu de l'accueil (-x et -z du jeu), hors de la fosse.
    e, h = 0.2, 0.66
    x0, y0 = LOT[0] / 2 - 0.05, LOT[1] / 2 - 0.05
    pts = [(-x0, y0), (-x0, -y0 + 0.9), (-x0 + e, -y0 + 0.9), (-x0 + e, y0 - e), (x0, y0 - e), (x0, y0)]
    mur = prisme("mur", pts, (-0.1, h), M["argile"], 0.075, 2, 4, 0.014)
    loin = 16.0
    mur.data.transform(Matrix.Translation((0, loin, 0)))
    mur.vertex_groups.new(name="mur").add(list(range(len(mur.data.vertices))), 1.0, "REPLACE")
    ob = T.join(p + [mur], "tout", origin=(0, 0, 0))
    lisser(ob)
    T.bake(ob, T.TEX)
    bouts = ("fleche", "corde", "bloc")
    out = [C.variant(ob, "fosse", drop=("mur",)), C.variant(ob, "fosse_creusee", drop=("grue", "mur")),
           C.variant(ob, "fosse_fixe", drop=bouts + ("mur",))] + [C.variant(ob, "grue_" + g, keep=g) for g in bouts]
    mx = C.variant(ob, "mur_x", keep="mur")
    mx.data.transform(Matrix.Translation((0, -loin, 0)))
    # Le même pour une carrière en long dans l'autre sens : x et z du jeu échangés, les faces retournées.
    mz = C.variant(ob, "mur_z", keep="mur")
    mz.data.transform(Matrix(((0, -1, 0, loin), (-1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
    mz.data.flip_normals()
    out += [mx, mz]
    for o in out:
        o.vertex_groups.clear()
        o.data.calc_loop_triangles()
        print(f"[famille] famille-carriere/{o.name} : {len(o.data.loop_triangles)} triangles")
    T.export(out, "famille-carriere")


# --- Les ruines --------------------------------------------------------------------------------------
# Les mêmes bâtiments, tombés : même emprise, même cour, les murs cassés. L'argile et la pierre cassent en
# vagues douces, la brique par rangs entiers. Jamais deux faces confondues : elles cuiraient en noir. Une brèche de chaque côté : on voit l'intérieur, d'où qu'on regarde.

CASSE = {"argile": 0.2, "brique": 0.15, "ivoire": 0.25}     # la largeur d'un morceau


def _crete(cles, long, m0, m1, pas, r=0.0):
    """Le haut cassé d'un côté de mur, de 0 à `long` : des paliers inégaux qui suivent les points `cles` (s, z), le
    premier et le dernier à la hauteur de leur bout (au moins m0 et m1 de long). r : les bords fondus, pour
    l'argile et la pierre ; 0, des marches franches, d'un rang de briques entier."""
    def haut(q):
        for (a, za), (b, zb) in zip(cles, cles[1:]):
            if q <= b:
                return za + (zb - za) * (q - a) / (b - a)
        return cles[-1][1]
    _graine[0] += 1.9
    g = _graine[0]
    reste = long - m0 - m1
    n = round(reste / pas)
    if n < 1:
        bords, zs = [m0 + reste / 2], [cles[0][1], cles[-1][1]]
    else:
        bords = [m0 + reste * k / n for k in range(n + 1)]
        zs = [cles[0][1]] + [haut((a + b) / 2) for a, b in zip(bords, bords[1:])] + [cles[-1][1]]
    if not r:
        return bords, [round(z / RANG) * RANG for z in zs]
    for k in range(1, len(bords) - 1):
        bords[k] += pas * 0.2 * math.sin(k * 2.7 + g)
    for k in range(1, len(zs) - 1):
        zs[k] += pas * 0.17 * math.sin(k * 4.3 + g)
    p = [(m0 - r - 0.03, zs[0])]    # jamais plus près du bout : le mur se replierait sur lui-même
    for b, za, zb in zip(bords, zs, zs[1:]):
        if abs(za - zb) > 0.02:
            p += [(b - r, za), (b + r, zb)]
    p.append((long - m1 + r + 0.03, zs[-1]))
    out = [p[0]]
    for a, b, c in zip(p, p[1:], p[2:]):    # chaque angle coupé en deux
        if abs(math.atan2(b[1] - a[1], b[0] - a[0]) - math.atan2(c[1] - b[1], c[0] - b[0])) < 0.45:
            out.append(b)
        else:
            out += [(b[0] + (a[0] - b[0]) * 0.3, b[1] + (a[1] - b[1]) * 0.3), (b[0] + (c[0] - b[0]) * 0.3, b[1] + (c[1] - b[1]) * 0.3)]
    return out + [p[-1]]


def mur_casse(chemin, e, mat, M, bas=-0.1, r=0.045):
    """Un mur cassé d'un seul tenant, angles compris. chemin : les points (x, y, z) de son bord extérieur et sa
    hauteur à chacun, l'intérieur à gauche ; un chemin qui revient à son départ se referme."""
    brique = mat == "brique"
    ferme = chemin[0][:2] == chemin[-1][:2]
    pts = [(Vector(q[:2]), q[2]) for q in chemin]
    cotes = [[pts[0]]]
    for k in range(1, len(pts)):
        cotes[-1].append(pts[k])
        if k < len(pts) - 1 and (pts[k][0] - pts[k - 1][0]).normalized().dot((pts[k + 1][0] - pts[k][0]).normalized()) < 0.5:
            cotes.append([pts[k]])
    f = 0.035
    angle, bout = (e * 1.4, 0.15) if brique else (e * 1.05 + f + 0.03, r * 1.1 + f + 0.03)
    dirs = [(c[-1][0] - c[0][0]).normalized() for c in cotes]
    norm = [Vector((-d.y, d.x)) for d in dirs]
    bm = bmesh.new()
    stations, hauts = [], []    # brique : (dehors, dedans) et la hauteur entre deux ; sinon (dehors, dedans, z, retrait)
    for k, c in enumerate(cotes):
        o, d, n = c[0][0], dirs[k], norm[k]
        cles = [((q - o).dot(d), z) for q, z in c]
        long = cles[-1][0]
        a0, a1 = k > 0 or ferme, k < len(cotes) - 1 or ferme
        h = _crete(cles, long, angle if a0 else bout, angle if a1 else bout, CASSE[mat], 0.0 if brique else f)
        at = lambda q: (o + d * q, o + d * q + n * e)  # noqa: E731,B023
        suite = norm[(k + 1) % len(cotes)]
        if brique:
            if not a0:
                stations.append(at(0.0))
            stations += [at(q) for q in h[0]]
            hauts += h[1] if not (a0 and hauts) else [h[1][0]] + h[1][1:]
            if a1:
                q = c[-1][0]
                stations.append((q, q + (n + suite) * e))
            else:
                stations.append(at(long))
            continue
        if not a0:
            stations += [(*at(q), cles[0][1], w) for q, w in ((0.0, r), (0.3 * r, 0.3 * r), (r, 0.0))]
        stations += [(*at(q), z, 0.0) for q, z in h[1:-1]]
        if a1:
            q, ra = c[-1][0], 0.05
            ce = q + (n + suite) * ra
            stations += [(ce - v * ra, q + (n + suite) * e, cles[-1][1], 0.0) for v in (n, (n + suite).normalized(), suite)]
        else:
            stations += [(*at(long - q), cles[-1][1], w) for q, w in ((r, 0.0), (0.3 * r, 0.3 * r), (0.0, r))]
    if brique:
        vus = {}

        def v(s, cote, z):
            cle = (s, cote, round(z, 4))
            if cle not in vus:
                vus[cle] = bm.verts.new((*stations[s][cote], z))
            return vus[cle]
        N = len(hauts)
        for k, z in enumerate(hauts):
            a, b = k, k + 1
            ga, gb = hauts[k - 1] if k else bas, hauts[k + 1] if k < N - 1 else bas
            for cote in (0, 1):
                q = [v(a, cote, bas)] + ([v(a, cote, ga)] if bas < ga < z - 1e-4 else []) + [v(a, cote, z), v(b, cote, z)] \
                    + ([v(b, cote, gb)] if bas < gb < z - 1e-4 else []) + [v(b, cote, bas)]
                bm.faces.new(q)
            for zz in (z, bas):
                bm.faces.new((v(a, 0, zz), v(b, 0, zz), v(b, 1, zz), v(a, 1, zz)))
            if abs(ga - z) > 1e-4 and (ga < z or not k):
                bm.faces.new((v(a, 0, ga), v(a, 1, ga), v(a, 1, z), v(a, 0, z)))
            if abs(gb - z) > 1e-4 and (gb < z or k == N - 1):
                bm.faces.new((v(b, 0, gb), v(b, 1, gb), v(b, 1, z), v(b, 0, z)))
    else:
        rangs = []
        for a, b, z, w in stations:
            t = (b - a).normalized()
            k = (b - a).length / e
            a, b, z, q = a + t * w, b - t * w, z - w, r - 0.6 * w
            haut = [(a, bas), (a, z - q), (a + t * 0.3 * q * k, z - 0.3 * q), (a + t * q * k, z)]
            haut += [(b - t * q * k, z), (b - t * 0.3 * q * k, z - 0.3 * q), (b, z - q), (b, bas)]
            rangs.append([bm.verts.new((*u, zz)) for u, zz in haut])
        for a, b in list(zip(rangs, rangs[1:])) + ([(rangs[-1], rangs[0])] if ferme else []):
            for k in range(8):
                j = (k + 1) % 8
                bm.faces.new((a[k], a[j], b[j], b[k]))
        if not ferme:
            bm.faces.new(rangs[0])
            bm.faces.new(rangs[-1])
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("mur", bm)
    ob.data.materials.append(M[mat])
    ob["brique"] = brique
    ob["bas"] = bas
    return ob


def arrondir(ob):
    """Les arêtes d'un mur cassé, une fois percé : toutes pour la brique, le tour des ouvertures pour les autres."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.003)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts, edges=bm.edges)     # des faces entières
    bm.to_mesh(ob.data)
    bm.free()
    if ob["brique"]:
        T.bevel(ob, 0.02, 1, 60.0)
        T.apply_all(ob)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for axe, p, u, larg, z0, haut in _percees.pop(ob.name, []) if not ob["brique"] else []:
        dans = lambda v: abs(v[1 - axe] - u) < larg / 2 + 0.002 and z0 - 0.002 < v.z < z0 + haut + 0.002  # noqa: E731,B023
        tour = [a for a in bm.edges if len(a.link_faces) == 2 and a.calc_face_angle() > 1.0 and all(dans(v.co) for v in a.verts)
                and abs(a.verts[0].co[axe] - a.verts[1].co[axe]) < 1e-4]
        bmesh.ops.bevel(bm, geom=tour, offset=0.022, segments=1, profile=0.5, affect="EDGES", clamp_overlap=False, material=-1)
    # Le dessous est dans le sable.
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.co.z < ob["bas"] + 0.025 for v in f.verts)], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def loque(haut, bas, M, creux=0.16, plis=0.035):
    """Une toile déchirée : accrochée par deux coins (haut), elle tombe jusqu'aux deux autres (bas), creusée, plissée."""
    nu, nv = 7, 6
    (a, b), (c, d) = [[Vector(q) for q in e] for e in (haut, bas)]
    bm = bmesh.new()
    g = []
    for dz in (0.0, -0.02):
        for i in range(nu + 1):
            for j in range(nv + 1):
                u, v = i / nu, j / nv
                bout = 1.0 - (0.13 * (0.5 + 0.5 * math.sin(v * 17.0)) if i == nu else 0.0)     # le bord déchiré
                q = a.lerp(b, v).lerp(c.lerp(d, v), u * bout)
                q.z += -creux * 4 * u * (1 - u) - 0.06 * 4 * v * (1 - v) * (1 - u) + plis * math.sin(v * 9.0 + u * 2.0) * u + dz
                g.append(bm.verts.new(q))
    q = lambda l, i, j: g[l * (nu + 1) * (nv + 1) + i * (nv + 1) + j]  # noqa: E731
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((q(0, i, j), q(0, i + 1, j), q(0, i + 1, j + 1), q(0, i, j + 1)))
            bm.faces.new((q(1, i, j), q(1, i, j + 1), q(1, i + 1, j + 1), q(1, i + 1, j)))
    for e, f in [((i, 0), (i + 1, 0)) for i in range(nu)] + [((nu, j), (nu, j + 1)) for j in range(nv)] \
            + [((i + 1, nv), (i, nv)) for i in range(nu)] + [((0, j + 1), (0, j)) for j in range(nv)]:
        bm.faces.new((q(1, *e), q(1, *f), q(0, *f), q(0, *e)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("toile", bm)
    ob.data.materials.append(M["toile"])
    return ob


_percees = {}       # mur : ses ouvertures, dont `arrondir` adoucit le tour


def percer(ob, u, z0, larg, haut, axe, p, M, mat, cintre=False):
    """Une ouverture qui traverse le mur : il n'y a plus rien derrière."""
    _percees.setdefault(ob.name, []).append((axe, p, u, larg, z0, haut))
    T.cut(ob, profil("c_jour", arche(u, z0, larg, haut, cintre, 6), axe, min(p) - 0.1, max(p) + 0.1, M[mat]))


def bouger(obs, rot, vers):
    """Couche, penche, déplace des pièces déjà faites. rot : (x, y, z) en degrés ; vers : où va l'origine."""
    from mathutils import Euler
    m = Matrix.Translation(vers) @ Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    for o in obs:
        o.data.transform(m @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
    return obs


def gravats(places, M, mat, taille=0.16, rond=0.03):
    """Des morceaux épars : (x, y) ou (x, y, échelle)."""
    out = []
    for k, q in enumerate(places):
        e = taille * (q[2] if len(q) > 2 else 1.0) * (1 + 0.18 * math.sin(k * 3.3))
        out.append(planche((q[0] - e * 0.62, q[0] + e * 0.62), (q[1] - e / 2, q[1] + e / 2), (-0.03, e * 0.75), M, mat, k * 1.1 + 0.4, rond=rond))
    return out


def pierre(c, d, rot, M):
    """Un bloc de pierre taillée tombé là."""
    return planche((c[0] - d[0] / 2, c[0] + d[0] / 2), (c[1] - d[1] / 2, c[1] + d[1] / 2), (c[2] - 0.04, c[2] + d[2]), M, "ivoire", rot, rond=0.035)


def ruine_maison():
    M = matieres()
    e = 0.17
    (x0, x1), (y0, y1) = LX, LY
    mur = mur_casse([(0.34, y0, 0.26), (0.6, y0, 0.4), (x1, y0, 0.46), (x1, 0.0, 0.6), (x1, 0.2, 1.05), (x1, 0.5, 1.25), (x1, 0.8, 1.15),
                     (x1, y1, 0.95), (0.6, y1, 0.8), (0.35, y1, 0.46), (0.05, y1, 0.4), (-0.3, y1, 0.78), (-0.55, y1, 1.2), (x0, y1, 1.36),
                     (x0, 0.75, 1.28), (x0, 0.4, 0.95), (x0, 0.05, 0.55), (x0, y0, 0.4), (-0.6, y0, 0.34), (-0.32, y0, 0.16)], e, "argile", M)
    percer(mur, 0.45, 0.72, 0.21, 0.28, 0, (x1 - e, x1), M, "argile")
    p = [arrondir(mur)]
    p += cour(LX, y0 + 0.06, LC, MURET, M)
    p += bouger(porte(0.0, 0.0, M), (-84, 0, 74), (0.4, -0.72, 0.06))      # la porte et son cadre, couchés dans la cour
    r = 0.056
    p += [rondin((-0.42, 0.12, 0.05), (0.12, 0.78, 0.06), r, M), rondin((0.12, 0.2, 0.05), (0.52, 0.42, 0.05), r, M),
          rondin((0.3, 0.86, 0.7), (-0.05, 0.3, 0.1), r, M), rondin((-0.5, -0.36, 0.05), (-0.02, -0.3, 0.05), r * 0.9, M)]
    p += gravats([(-0.1, 0.02, 0.8), (0.46, 0.06), (-0.56, 0.36, 1.2), (0.28, 0.72, 1.1), (0.56, -0.5, 0.8), (0.62, 0.72, 0.8)], M, "argile")
    finir(p, "famille-ruine-maison")


def ruine_maison_brique():
    M = matieres()
    e, o = 0.17, 0.018
    (x0, x1), (y0, y1) = LX, LY
    h = RANG * 6
    X0, X1, Y0, Y1 = x0 - o, x1 + o, y0 - o, y1 + o
    br = mur_casse([(0.25, Y0, 0.5), (0.6, Y0, 0.5), (X1, Y0, 0.375), (X1, 0.1, 0.5), (X1, 0.4, h), (X1, Y1, h), (0.6, Y1, 0.62), (0.3, Y1, 0.36),
                    (0.0, Y1, 0.5), (-0.25, Y1, h), (X0, Y1, h), (X0, 0.1, h), (X0, Y0, 0.5), (-0.5, Y0, 0.38), (-0.25, Y0, 0.25)], e + o, "brique", M)
    # Ce qui reste de l'argile du haut, aux deux coins du fond : un peu plus mince que la brique qui la porte.
    b, c = h - 0.06, e - 0.014
    g = mur_casse([(-0.34, y1, 0.92), (-0.6, y1, 1.3), (x0, y1, 1.42), (x0, 0.6, 1.34), (x0, 0.3, 1.24), (x0, 0.12, 0.98)], c, "argile", M, bas=b)
    percer(g, 0.5, 0.84, 0.21, 0.28, 0, (x0, x0 + e), M, "argile")
    d = mur_casse([(x1, 0.55, 0.86), (x1, 0.8, 1.06), (x1, y1, 1.14), (0.5, y1, 0.9)], c, "argile", M, bas=b)
    p = [arrondir(q) for q in (br, g, d)]
    p += cour(LX, y0 + 0.06, LC, MURET, M)
    # La porte arrachée de son cadre, appuyée de travers contre ce qui reste de la façade.
    p += bouger(porte(0.0, 0.0, M)[1:], (-35, 0, -10), (0.34, y0 - 0.37, 0.02))
    # L'auvent tombé de la terrasse : la toile accrochée au mur du fond, ses perches cassées.
    p.append(loque(((0.8, 0.98, 1.12), (0.83, 0.42, 0.92)), ((0.0, 0.8, 0.36), (0.06, 0.2, 0.3)), M))
    r = 0.056
    p += [rondin((0.12, 0.3, 0.0), (0.17, 0.34, 0.42), 0.024, M), rondin((-0.82, 0.32, 0.86), (0.1, 0.62, 0.1), r, M),
          rondin((-0.5, 0.86, 0.06), (0.25, 0.2, 0.06), r, M), rondin((-0.72, -0.62, 0.4), (-0.12, -0.96, 0.05), r, M)]
    for k, (x, y) in enumerate(((-0.3, -0.5), (-0.42, -0.42), (-0.1, -0.66), (0.55, -0.82), (-0.02, 0.06), (0.1, -0.02), (-0.36, 0.12), (0.6, 0.2))):
        p.append(planche((x - 0.1, x + 0.1), (y - 0.05, y + 0.05), (-0.01, 0.08 + 0.005 * k), M, "brique_unie", k * 1.3, rond=0.01))
    p += gravats([(0.5, 0.0, 1.1), (-0.6, 0.6, 1.1), (-0.48, -0.78, 0.9)], M, "argile")
    finir(p, "famille-ruine-maison-brique")


def ruine_palais():
    M = matieres()
    iv = M["ivoire"]
    e = 0.22
    (x0, x1), (y0, y1) = VX, VY
    mur = mur_casse([(x0, y0, 2.0), (-1.5, y0, 1.96), (-1.3, y0, 1.5), (-0.85, y0, 1.5), (-0.72, y0, 1.86), (-0.38, y0, 1.8), (-0.2, y0, 1.45),
                     (0.2, y0, 1.42), (0.36, y0, 1.74), (0.74, y0, 1.62), (0.9, y0, 1.42), (1.24, y0, 1.4), (1.45, y0, 1.85), (x1, y0, 2.04),
                     (x1, 0.25, 1.6), (x1, 0.7, 1.34), (x1, 1.15, 1.46), (x1, 1.5, 1.76), (x1, y1, 1.8), (1.35, y1, 1.6), (0.9, y1, 1.1),
                     (0.4, y1, 0.62), (-0.3, y1, 0.8), (-0.75, y1, 1.36), (-1.25, y1, 1.9), (x0, y1, 2.1), (x0, 1.6, 2.08), (x0, 1.2, 1.9),
                     (x0, 0.6, 1.96), (x0, 0.2, 1.72), (x0, y0, 2.0)], e, "ivoire", M, r=0.06)
    for x, w in ((-1.08, 0.62), (0.0, 0.56), (1.08, 0.62)):
        percer(mur, x, -0.2, w, 1.12, 1, (y0, y0 + e), M, "ivoire", True)
    for y in (0.6, 1.45):
        percer(mur, y, 1.36, 0.23, 0.33, 0, (x0, x0 + e), M, "ivoire", True)
    p = [arrondir(mur)]
    for x, w in ((-1.08, 0.62), (0.0, 0.56), (1.08, 0.62)):
        p.append(encadre(x, -0.05, w, 0.97, y0, iv, e=0.075, out=0.05))
    # Le bandeau de l'étage, là où le mur le porte encore.
    o, r = 0.075, dict(rond=0.05, seg=2, cuts=0)
    p += [bloc("bandeau", (x0 - o, x1 + o), (y0 - o, y0 + 0.05), VE, iv, **r), bloc("bandeau", (x0 - o, x0 + 0.05), (y0 - o, y1 + o), VE, iv, **r),
          bloc("bandeau", (x1 - 0.05, x1 + o), (y0 - o, y1 + o), VE, iv, **r), bloc("bandeau", (x0 - o, -0.72), (y1 - 0.05, y1 + o), VE, iv, **r),
          bloc("bandeau", (1.08, x1 + o), (y1 - 0.05, y1 + o), VE, iv, **r)]
    yc = y0 + 0.06
    p += cour(VX, yc, VC, VMURET, M, "ivoire", VOUV, rond=0.055)
    p += cour(VX, yc, VC, 0.1, M, "ivoire", VOUV, rond=0.02, deb=0.025)
    # Le dôme tombé dans la cour, sur un morceau de son tambour, fendu.
    R = 0.565
    dome = tourne("dome", [(R * math.cos(a) * (1 + 0.04 * math.sin(2 * a)), 0.14 + R * 1.02 * math.sin(a)) for a in [math.pi / 2 * k / 8 for k in range(9)]]
                  , (0, 0), M["or"], 24)
    h = 0.14 + R * 1.02
    epi = tourne("epi", [(0.075, h - 0.02), (0.055, h + 0.02), (0.02, h + 0.04), (0.036, h + 0.08), (0.02, h + 0.115), (0.0, h + 0.19)], (0, 0), M["or"], 8)
    bm = bmesh.new()    # fermé par-dessous, le temps de le fendre
    bm.from_mesh(dome.data)
    bmesh.ops.holes_fill(bm, edges=[q for q in bm.edges if q.is_boundary])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(dome.data)
    bm.free()
    sur = lambda az, el: Vector((0, 0, 0.14)) + 0.575 * Vector((math.cos(math.radians(az)) * math.cos(math.radians(el)),  # noqa: E731
                                                              math.sin(math.radians(az)) * math.cos(math.radians(el)), math.sin(math.radians(el))))
    for a, b in (((-78, 84), (-58, 54)), ((-58, 54), (-74, 28)), ((-58, 54), (-28, 42)), ((-74, 28), (-62, 6))):
        a, b = Vector(a), Vector(b)
        for k in range(2):
            T.cut(dome, T.beam("fente", sur(*a.lerp(b, k / 2)), sur(*a.lerp(b, (k + 1.06) / 2)), 0.042, M["suie"]))
    tamb = tourne("tambour", [(0.0, 0.0), (0.64, 0.0), (0.64, 0.12), (0.625, 0.155), (0.59, 0.17), (0.5, 0.17)], (0, 0), iv, 24)
    p += bouger([dome, epi, tamb], (9, -11, 20), (-0.72, -1.06, -0.02))
    p += [pierre((0.5, -1.2, 0), (0.36, 0.3, 0.28), 0.5, M), pierre((0.95, -0.78, 0), (0.3, 0.3, 0.24), 1.2, M), pierre((1.22, -1.4, 0), (0.28, 0.24, 0.22), 0.2, M),
          pierre((0.22, -1.62, 0), (0.24, 0.2, 0.17), 0.9, M), pierre((0.12, -0.6, 0), (0.22, 0.2, 0.16), 0.3, M),
          pierre((-0.6, 0.7, 0), (0.5, 0.4, 0.34), 0.4, M), pierre((0.5, 1.4, 0), (0.46, 0.36, 0.3), 1.0, M), pierre((0.2, 2.2, -0.05), (0.4, 0.3, 0.26), 0.3, M),
          pierre((0.9, 0.5, 0), (0.34, 0.3, 0.26), 0.7, M)]
    # Un morceau du bord de toit et deux poutres, à l'intérieur.
    p += bouger([bloc("boudin", (-0.55, 0.55), (-0.13, 0.13), (0.0, 0.24), iv, rond=0.08, seg=2, cuts=1)], (14, 5, 32), (-0.5, 1.3, 0.1))
    p += [rondin((-1.3, 0.3, 0.08), (0.3, 1.0, 0.07), 0.075, M), rondin((1.5, 1.2, 0.95), (0.5, 0.35, 0.08), 0.075, M)]
    finir(p, "famille-ruine-palais")


def ruine_villa():
    M = matieres()
    e, o = 0.19, 0.018
    (x0, x1), (y0, y1) = VX, VY
    h = RANG * 9
    X0, X1, Y0, Y1 = x0 - o, x1 + o, y0 - o, y1 + o
    br = mur_casse([(0.26, Y0, 0.75), (0.6, Y0, 0.88), (1.0, Y0, 1.0), (X1, Y0, h), (X1, 0.2, 0.88), (X1, 0.6, 0.5), (X1, 1.1, 0.62), (X1, 1.6, 1.0),
                    (X1, Y1, h), (1.4, Y1, h), (0.95, Y1, 0.75), (0.5, Y1, 0.38), (-0.1, Y1, 0.62), (-0.5, Y1, h), (X0, Y1, h), (X0, Y0, h),
                    (-0.8, Y0, h), (-0.5, Y0, 0.75), (-0.26, Y0, 0.5)], e + o, "brique", M)
    for x in (-1.05, 1.05):
        percer(br, x, 0.44, 0.26, 0.3, 1, (Y0, y0 + e), M, "brique")
    percer(br, 0.85, 0.44, 0.26, 0.3, 0, (X0, x0 + e), M, "brique")
    b, c = h - 0.06, e - 0.014
    g = mur_casse([(-0.55, y1, 1.26), (-0.9, y1, 1.6), (-1.3, y1, 2.05), (x0, y1, 2.26), (x0, 1.5, 2.2), (x0, 1.0, 2.1), (x0, 0.45, 1.95),
                   (x0, 0.2, 1.62), (x0, y0, 1.7), (-1.4, y0, 1.55), (-1.0, y0, 1.3)], c, "argile", M, bas=b)
    percer(g, 1.45, 1.5, 0.23, 0.4, 0, (x0, x0 + e), M, "argile", True)
    d = mur_casse([(x1, 1.4, 1.3), (x1, y1, 1.7), (1.25, y1, 1.3)], c, "argile", M, bas=b)
    a = mur_casse([(1.3, y0, 1.25), (x1, y0, 1.5), (x1, 0.2, 1.24)], c, "argile", M, bas=b)
    p = [arrondir(q) for q in (br, g, d, a)]
    yc = y0 + 0.06
    p += cour(VX, yc, VC, VMURET - 0.06, M, "brique", VOUV, rond=0.03)
    p += cour(VX, yc, VC, VMURET, M, "argile", VOUV, rond=0.045, bas=VMURET - 0.11, deb=0.025)
    p.append(bassin((0.5, 1.5), (-1.74, -0.82), M))
    p += bouger(porte(0.0, 0.0, M), (-85, 0, -28), (-0.5, -1.32, 0.06))
    r = 0.066
    p += [rondin((-1.35, 0.4, 0.07), (0.1, 1.1, 0.07), r, M), rondin((-0.2, 0.3, 0.07), (0.9, 1.5, 0.08), r, M), rondin((1.5, 1.6, 1.0), (0.6, 0.7, 0.08), r, M),
          rondin((-1.6, 1.4, 1.2), (-0.7, 0.8, 0.1), r, M), rondin((-1.3, -0.7, 0.06), (-1.0, -1.5, 0.06), r, M)]
    p += bouger([bloc("boudin", (-0.5, 0.5), (-0.12, 0.12), (0.0, 0.22), M["argile"], rond=0.075, seg=2, cuts=1)], (10, 4, 50), (0.5, 0.55, 0.02))
    p += gravats([(0.1, -0.6, 1.3), (0.28, -0.1, 1.8), (-0.7, 1.4, 1.8), (0.5, 1.75, 1.5), (1.2, 0.7, 1.6), (-0.1, 0.6, 1.2), (-1.0, -0.55)], M, "argile", rond=0.04)
    for k, (x, y) in enumerate(((0.3, -0.75), (0.0, -0.95), (0.15, -1.2), (0.45, 2.16), (0.1, 2.2), (1.4, 0.45), (1.3, 1.0), (-0.3, 0.1), (0.7, 0.2))):
        p.append(planche((x - 0.1, x + 0.1), (y - 0.05, y + 0.05), (-0.01, 0.08 + 0.005 * k), M, "brique_unie", k * 1.3, rond=0.01))
    finir(p, "famille-ruine-villa")


def ruine_jardin():
    """Le jardin dévasté : son muret ébréché, la vasque renversée, la terre sans plantes."""
    M = matieres()
    d, e = 1.1, MUR
    p = [arrondir(mur_casse([(0.26, -d, 0.42), (d, -d, 0.44), (d, 0.2, 0.46), (d, 0.6, 0.3), (d, d, 0.4), (0.75, d, 0.16), (0.5, d, 0.2), (0.3, d, 0.45),
                             (-d, d, 0.46), (-d, 0.5, 0.46), (-d, 0.15, 0.2), (-d, -0.2, 0.14), (-d, -0.5, 0.42), (-d, -d, 0.44), (-0.6, -d, 0.4),
                             (-0.26, -d, 0.2)], e, "argile", M, r=0.055))]
    i = d - e + 0.02
    g = i - 0.4
    u = lambda o: [(-i, -0.78 - o), (-g + o, -0.78 - o), (-g + o, g - o), (g - o, g - o), (g - o, -0.78 - o), (i, -0.78 - o), (i, i), (-i, i)]  # noqa: E731
    p += [prisme("bordure", u(0.055), (-0.05, 0.11), M["argile"], 0.022, 1, 0, amp=0), prisme("terre", u(-0.01), (0.02, 0.125), M["terre"], 0, 1, 0, amp=0)]
    v = [tourne("vasque", [(0.0, 0.0), (0.13, 0.01), (0.215, 0.1), (0.25, 0.22), (0.23, 0.24), (0.2, 0.225), (0.15, 0.11), (0.0, 0.07)], (0, 0), M["argile"], 16)]
    p += bouger(v, (62, 0, 34), (-0.1, 0.02, 0.2))
    p.append(agave((0.1, 0.72, 0.12), 0.2, 0.16, M, 6, "feuille", 0.4))
    p.append(agave((0.72, -0.1, 0.12), 0.19, 0.15, M, 6, "feuille", 1.1))
    p += gravats([(0.62, 0.66, 1.1), (0.45, 1.22, 0.9), (-0.7, -0.05, 1.2), (-1.24, 0.02, 0.9), (-0.45, -0.75, 0.8), (0.3, 0.15, 0.7)], M, "argile")
    finir(p, "famille-ruine-jardin")


def coque(r, d, z0, ep, cles, M, seg=24, rangs=4):
    """Le dôme creux et cassé du four : sa coque monte, autour de l'axe, jusqu'aux hauteurs `cles` (tour de 0 à 1,
    part du dôme de 0 à 1) ; noire dedans."""
    def reste(t):
        for (a, u), (b, v) in zip(cles, cles[1:]):
            if t <= b:
                return u + (v - u) * (t - a) / (b - a)
        return cles[-1][1]
    bm = bmesh.new()
    g = []
    for k in range(seg):
        t = k / seg
        fin = max(0.12, reste(t) + 0.035 * math.sin(k * 2.3) + 0.025 * math.sin(k * 5.1)) * 1.4
        col = []
        for rr, dd, sens in ((r, d, 1), (r - ep, d - ep, -1)):
            pts = []
            for j in range(rangs + 1):
                a = fin * j / rangs
                q = rr * math.cos(a) ** 0.8
                pts.append(bm.verts.new((q * math.cos(math.tau * t), q * math.sin(math.tau * t), z0 + dd * math.sin(a))))
            col += pts[::sens]
        g.append(col)
    n = len(g[0])
    for a, b in zip(g, g[1:] + g[:1]):
        for j in range(n - 1):
            f = bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
            f.material_index = 1 if j > rangs else 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("dome", bm)
    ob.data.materials.append(M["argile"])
    ob.data.materials.append(M["suie"])
    return ob


def ruine_ateliers():
    """Les trois ateliers tombés, et ce qui traîne dans leur cour. La carrière prend tout son lot (7,5 x 5 m) : sa
    fosse est comblée, il en reste la margelle, des blocs et la grue couchée."""
    M = matieres()
    fer = T.material("fer", "#c9c6be", grain=0.05)      # l'acier de KingdomView._blade_mesh, terni
    # Scierie : le mur du fond cassé, l'auvent affaissé, la lame sortie de sa fente.
    y = 1.12
    p = [arrondir(mur_casse([(1.12, y, 0.45), (0.8, y, 0.34), (0.45, y, 0.7), (0.1, y, 1.0), (-0.3, y, 1.22), (-0.7, y, 1.52), (-1.12, y, 1.5)], 0.22, "argile", M))]
    p += [T.beam("poutre", (x, 1.0, z), (x, 0.8, z - 0.01), 0.064, M["bois"]) for x, z in ((-0.86, 1.3), (-0.42, 1.04))]
    pan_ = [planche((-0.82 + k * 0.2, -0.63 + k * 0.2), (-0.62 + 0.05 * math.sin(k * 2.3), 0.62 - 0.09 * (k % 2)), (-0.022, 0.022), M, "bois", 0.02 * math.sin(k * 3.1)) for k in range(5)]
    p += bouger(pan_, (41, 0, 0), (-0.08, 0.36, 0.45))
    for k, (x, yy, a, l) in enumerate(((0.62, 0.3, 0.5, 1.1), (0.78, -0.18, 1.2, 1.0), (0.4, -0.2, 2.2, 0.8), (-0.5, -0.95, 1.45, 1.1))):
        p.append(planche((x - 0.09, x + 0.09), (yy - l / 2, yy + l / 2), (0.0, 0.058 + 0.012 * k), M, "bois", a))
    p.append(T.beam("poteau", (-0.8, -0.11, -0.05), (-0.78, -0.12, 0.42), 0.095, M["bois"]))
    p.append(T.beam("poteau", (0.2, 0.62, 0.05), (1.0, 0.74, 0.05), 0.095, M["bois"]))
    f = SCIE_Y
    p.append(planche((-0.62, 0.62), (f - 0.135, f - 0.035), (-0.03, 0.05), M, "bois"))
    p.append(planche((-0.5, 0.74), (f + 0.1, f + 0.2), (-0.03, 0.054), M, "bois", 0.22))
    lame = tourne("lame", [(0.0, -0.012), (0.3, -0.012), (0.3, 0.012), (0.0, 0.012)], (0, 0), fer, 20)
    p += bouger([lame], (0, 62, 30), (0.1, f - 0.02, 0.24))
    p += [rondin((-0.2, -0.98, 0.09), (0.75, -0.86, 0.09), 0.09, M)]
    p += gravats([(0.5, 0.95, 1.3), (0.86, 0.72), (0.1, 0.7, 0.9), (-0.95, 0.5, 0.8)], M, "argile")
    # Sa cour : les piles de planches versées.
    cs = []
    for k, (x, yy, a, z) in enumerate(((-0.6, 0.1, 0.1, 0), (-0.38, -0.05, 0.5, 0), (-0.62, 0.2, 0.75, 0.05), (0.05, 0.3, 1.3, 0), (0.1, 0.1, 0.9, 0.05), (-0.25, -0.5, 1.8, 0), (0.5, -0.55, 2.1, 0))):
        cs.append(planche((x - 0.099, x + 0.099), (yy - 0.6, yy + 0.6), (z, z + 0.05 + 0.011 * k), M, "coupe", a))
    cs += [rondin((0.72, -0.4, 0.09), (0.92, 0.6, 0.09), 0.092, M), rondin((0.5, 0.35, 0.09), (0.55, 1.0, 0.09), 0.092, M)]
    # Briqueterie : le dôme du four crevé, l'enclos ébréché.
    d, e = 1.1, MUR
    R, h = FOUR_R, RANG * 4
    br = [arrondir(mur_casse([(0.42, -d, 0.4), (d, -d, 0.44), (d, -0.4, 0.42), (d, 0.0, 0.16), (d, 0.4, 0.22), (d, d, 0.46), (0.3, d, 0.44), (0.0, d, 0.2),
                              (-0.35, d, 0.16), (-0.7, d, 0.42), (-d, d, 0.46), (-d, 0.2, 0.44), (-d, -0.2, 0.28), (-d, -d, 0.4), (-0.75, -d, 0.22),
                              (-0.42, -d, 0.16)], e, "argile", M, r=0.055))]
    socle = tourne("socle", [(0, -0.1), (R, -0.1), (R, h - 0.05), (R - 0.035, h), (0, h)], (0, 0), M["brique_ronde"], 28)
    T.cut(socle, profil("c_bouche", arche(0.0, -0.06, 0.36, 0.45, True, 8), 1, -R - 0.2, -R + 0.3, M["suie"]))
    br += [socle, tourne("fond", [(0.6, h + 0.012), (0.0, h + 0.012)], (0, 0), M["suie"], 20),
           coque(0.61, 0.7, h - 0.02, 0.1, [(0.0, 0.3), (0.12, 0.42), (0.28, 0.85), (0.5, 0.92), (0.62, 0.6), (0.74, 0.16), (0.9, 0.12), (1.0, 0.3)], M)]
    br += gravats([(0.2, -0.28, 1.0), (0.82, -0.72, 1.6), (0.35, -0.98, 1.2), (-0.1, -0.1, 0.8), (-0.8, -0.82, 1.2), (0.98, 0.16, 0.9)], M, "argile")
    for q in br[-6:]:
        if abs(q.location.x) < 0.3 and abs(q.location.y) < 0.4:
            q.location.z += h
    for k, (x, yy) in enumerate(((0.75, 0.75), (0.6, 0.85), (0.82, 0.55), (-0.75, 0.7), (-0.6, 0.82), (0.55, -0.82), (-0.35, -0.9), (0.02, -1.0), (0.8, 0.9), (-0.85, 0.1))):
        br.append(planche((x - 0.1, x + 0.1), (yy - 0.05, yy + 0.05), (-0.01, 0.08 + 0.005 * k), M, "brique_unie", k * 1.3, rond=0.01))
    # Sa cour : les rangs de briques crues bousculés, la pile cuite écroulée.
    cb = []
    for k in range(9):
        x, yy = -0.86 + (k % 3) * 0.42 + 0.1 * math.sin(k * 3.7), -0.6 + (k // 3) * 0.52 + 0.1 * math.cos(k * 2.9)
        cb.append(planche((x - 0.115, x + 0.115), (yy - 0.06, yy + 0.06), (-0.01, 0.11), M, "argile", 0.9 * math.sin(k * 2.2), rond=0.02))
    cb += pile_briques((0.825, 0.0), 2, 3, (3, 1), M)
    for k, (x, yy) in enumerate(((0.5, 0.35), (0.62, -0.4), (0.4, -0.15), (0.75, 0.5), (0.95, -0.5), (0.35, 0.62), (0.2, 0.1))):
        cb.append(planche((x - 0.1, x + 0.1), (yy - 0.05, yy + 0.05), (-0.01, 0.08 + 0.005 * k), M, "brique_unie", k * 1.7, rond=0.01))
    # Carrière : la margelle de la fosse, les blocs éboulés dedans, la grue couchée, le mur en équerre cassé.
    lx, ly = LOT[0] / 2 - 0.05, LOT[1] / 2 - 0.05
    ca = [arrondir(mur_casse([(lx, ly, 0.6), (2.6, ly, 0.62), (1.9, ly, 0.2), (1.1, ly, 0.16), (0.4, ly, 0.5), (-1.0, ly, 0.66), (-2.2, ly, 0.4), (-2.8, ly, 0.6),
                              (-lx, ly, 0.68), (-lx, 1.4, 0.6), (-lx, 0.7, 0.24), (-lx, 0.1, 0.16)], 0.2, "argile", M, r=0.06))]
    cx, b = -1.1, 1.95
    for k, (x, yy, l, c) in enumerate(((-1.4, -b, 1.1, 0), (0.1, -b - 0.05, 1.3, 0), (1.35, -b + 0.1, 0.8, 0), (b, -0.9, 1.2, 1), (b + 0.05, 0.75, 1.5, 1),
                                       (0.9, b - 0.1, 1.2, 0), (-0.7, b - 0.05, 1.4, 0), (-b, 0.9, 1.3, 1), (-b - 0.05, -0.6, 1.1, 1))):
        t = (l, 0.42) if not c else (0.42, l)
        ca.append(pierre((cx + x, yy, 0.0), (*t, 0.27 + 0.04 * math.sin(k * 2.3)), 0.07 * math.sin(k * 3.9), M))
    for k, (x, yy, a, z) in enumerate(((-0.75, 0.5, 0.95, 0.6), (0.1, 0.95, 0.75, 0.5), (0.55, 0.15, 0.8, 0.55), (-0.35, -0.45, 0.7, 0.42), (-1.1, -0.3, 0.55, 0.4), (0.95, -0.8, 0.6, 0.42),
                                       (-0.1, 0.35, 0.62, 0.95), (-1.2, 1.1, 0.5, 0.36), (0.2, -1.15, 0.45, 0.3))):
        ca += bouger([cube((0, 0, -z / 2), (a, a * 0.82, z), 0.0, M)], (9 * math.sin(k * 2.1), 11 * math.cos(k * 1.7), k * 47), (cx + x, yy, z * 0.42))
    for x, yy, a in ((2.3, 0.9, 0.6), (2.75, -0.6, 0.75), (1.9, -1.6, 0.45), (3.1, 0.35, 0.42), (2.2, -0.15, 0.36), (-3.2, -1.5, 0.4)):
        ca.append(pierre((x, yy, 0.0), (a, a * 0.8, a * 0.66), x * 2.1, M))
    mx = 1.45
    ca += [rondin((mx, 0.3, -0.1), (mx - 0.5, 0.1, 0.95), 0.1, M), rondin((mx + 0.35, 0.95, 0.06), (mx + 1.2, 0.5, 0.06), 0.06, M),
           rondin((mx - 0.35, -0.1, 0.72), (-2.2, -1.0, 0.45), 0.085, M), rondin((mx + 0.5, -0.5, 0.09), (mx + 1.4, -1.7, 0.09), 0.09, M)]
    finir_lot({"ruine_scierie": p, "ruine_cour_scierie": cs, "ruine_briqueterie": br, "ruine_cour_briqueterie": cb, "ruine_carriere": ca}, "famille-ruine-ateliers")


TOUS = {"maison": maison, "maison-brique": maison_brique, "villa": villa, "palais": palais,
        "scierie": scierie, "briqueterie": briqueterie, "jardin": jardin, "cours": cours, "carriere": carriere,
        "ruine-maison": ruine_maison, "ruine-maison-brique": ruine_maison_brique, "ruine-villa": ruine_villa,
        "ruine-palais": ruine_palais, "ruine-jardin": ruine_jardin,
        "ruine-ateliers": ruine_ateliers}

if __name__ == "__main__":
    for nom, f in TOUS.items():
        if not ONLY or nom in ONLY:
            T.reset()
            _graine[0] = 0.0
            _vitre[0] = 0
            f()
