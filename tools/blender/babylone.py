"""Babylone émaillée (docs/da-batiments.md, 14 décembre) : la famille de famille.py, coiffée de créneaux en escalier,
avec sa brique émaillée lapis et ses lions d'or.

Rien n'est redessiné : ce sont les bâtiments de famille.py, plus trois pièces.
  - les créneaux : des merlons à trois marches posés sur le bord du toit, dans la matière du mur ;
  - l'émail : un lapis uni pour les filets et les arcs, en briques pour un grand champ ;
  - la frise : le champ de briques lapis de l'étage d'un palais, des lions d'or entre ses fenêtres. Le lion est une
    image (tools/blender/babylone_lion.png, faite par tools/da-batiments/lion.py), pas du relief.
Le dosage choisi par Steven est « mélangé » : un modèle de palais sur trois porte la frise, les autres un filet.

Steven a validé le pilote (maison et palais) le 14 décembre et choisi les arêtes nettes : tous les arrondis de
famille.py à 40 %. Toute la famille se cuit donc ici. Jamais dans game/ sans son accord : une copie du jeu.
  blender -b --factory-startup -P tools/blender/babylone.py -- --out C:/dev/babylone-game/models
      [--only maison,palais-c,ruine-palais] [--noms maison=famille-maison-b] [--doux]
--doux : les arrondis d'avant, pour comparer. --noms : un autre fichier de sortie (la vitrine du pilote).
"""
import math
import os
import random
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famille as F  # noqa: E402
import famille_variantes as V  # noqa: E402
import models as T  # noqa: E402

ONLY = [n for n in T.arg("--only", "").split(",") if n]
NOMS = dict(q.split("=") for q in T.arg("--noms", "").split(",") if q)
DOUX = "--doux" in T.ARGS     # les arrondis de la famille d'avant ; par défaut, les arêtes nettes
T.BAKE_DIR = os.path.join(T.BAKE_DIR, "babylone")     # les cuissons de la famille restent intactes

LAPIS = T.arg("--lapis", "#3c4496")     # mesuré sur la planche : un bleu profond qui tire sur l'indigo
LION = os.path.join(os.path.dirname(os.path.abspath(__file__)), "babylone_lion.png")
LION_RAPPORT = 1.947        # largeur sur hauteur de l'image


# --- Les arêtes --------------------------------------------------------------------------------------

_biseau = T.bevel


def _biseau_net(ob, width, segments, angle=35.0, harden=True):
    """Les arêtes nettes : les mêmes pièces, leurs arrondis à 40 % (2 cm au lieu de 5)."""
    return _biseau(ob, width * 0.4, max(segments - 1, 1), angle, harden)


# --- Les matières ------------------------------------------------------------------------------------

def _math(nt, op, a, b=None):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def _lions(nt, col, pas, long, z, cote):
    """Pose les lions d'or sur la couleur `col`. En façade et au dos : un lion tous les `pas` mètres le long de x,
    centré sur pas / 2. Sur les côtés : un seul, centré en y = cote. long : la longueur d'un lion, z : son milieu."""
    n, l = nt.nodes, nt.links
    tc = n.new("ShaderNodeTexCoord")
    p = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], p.inputs[0])
    nv = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Normal"], nv.inputs[0])
    de_cote = _math(nt, "GREATER_THAN", _math(nt, "ABSOLUTE", nv.outputs["X"]), 0.7)
    # Façade : la place dans la période, de 0 à 1, ramenée à celle du lion.
    f = _math(nt, "FRACT", _math(nt, "DIVIDE", p.outputs["X"], pas))
    uf = _math(nt, "ADD", _math(nt, "MULTIPLY", _math(nt, "SUBTRACT", f, 0.5), pas / long), 0.5)
    us = _math(nt, "ADD", _math(nt, "DIVIDE", _math(nt, "SUBTRACT", p.outputs["Y"], cote), long), 0.5)
    u = n.new("ShaderNodeMix")
    u.data_type = "FLOAT"
    l.new(de_cote, u.inputs[0])
    l.new(uf, u.inputs[2])
    l.new(us, u.inputs[3])
    haut = long / LION_RAPPORT
    v = _math(nt, "ADD", _math(nt, "DIVIDE", _math(nt, "SUBTRACT", p.outputs["Z"], z), haut), 0.5)
    uv = n.new("ShaderNodeCombineXYZ")
    l.new(u.outputs[0], uv.inputs["X"])
    l.new(v, uv.inputs["Y"])
    tex = n.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(LION, check_existing=True)
    tex.image.alpha_mode = "CHANNEL_PACKED"
    tex.extension = "CLIP"
    l.new(uv.outputs[0], tex.inputs["Vector"])
    mix = n.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    l.new(tex.outputs["Alpha"], mix.inputs[0])
    l.new(col, mix.inputs[6])
    l.new(tex.outputs["Color"], mix.inputs[7])
    return mix.outputs[2]


def emaille(nom, rang, lions=None):
    """La brique émaillée : des rangs de `rang` mètres de haut, et des lions (les arguments de _lions) ou non.
    L'émail est lisse : presque pas de grain, peu d'ombre dans les creux, pas de terre au pied."""
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    r = F.RANG
    F.RANG = rang
    try:
        col = F._briques(nt, LAPIS)
    finally:
        F.RANG = r
    col = T._grain(nt, col, 0.03, 4.0)
    if lions:
        col = _lions(nt, col, *lions)
    T.shade(nt, col, 0.35, 0.55)
    for n in nt.nodes:      # le pied terreux de T.shade, comme le retire F.matiere(pied=...)
        if n.type == "MAP_RANGE" and abs(n.inputs["From Max"].default_value - 0.7) < 1e-4 \
                and abs(n.inputs["To Min"].default_value - 0.8) < 1e-4:
            n.inputs["From Max"].default_value = 0.001
    return m


def emaux(lions=None):
    # Un filet ou un arc : de petits rangs, deux dans la hauteur du bandeau. Le champ de la frise : ceux des murs.
    return {"lapis": emaille("lapis", 0.08), "frise": emaille("frise", F.RANG, lions)}


# --- Les créneaux ------------------------------------------------------------------------------------

def _merlon(bm, u, z, w, h, axe, p0, p1):
    """Un merlon à trois marches, dressé sur (u, z) et poussé de p0 à p1 sur l'autre axe."""
    s, m = w / 6.0, h / 3.0
    a = w / 2.0
    pts = [(-a, 0), (a, 0), (a, m), (a - s, m), (a - s, 2 * m), (a - 2 * s, 2 * m), (a - 2 * s, h),
           (2 * s - a, h), (2 * s - a, 2 * m), (s - a, 2 * m), (s - a, m), (-a, m)]
    at = (lambda q, d: (u + q[0], d, z + q[1])) if axe == 0 else (lambda q, d: (d, u + q[0], z + q[1]))
    va = [bm.verts.new(at(q, p0)) for q in pts]
    vb = [bm.verts.new(at(q, p1)) for q in pts]
    bm.faces.new(va)
    bm.faces.new(vb)
    for k in range(1, len(pts)):        # pas la face du dessous, posée sur le toit
        j = (k + 1) % len(pts)
        bm.faces.new((va[k], va[j], vb[j], vb[k]))


def _rangee(bm, axe, span, p0, p1, zb, larg, haut, rnd):
    """Une rangée de merlons le long de `axe` (0 : x, 1 : y), de span[0] à span[1], épaisse de p0 à p1 : un nombre
    entier de merlons d'à peu près `larg`, un vide d'un tiers de merlon entre deux."""
    a, b = span
    n = max(round(((b - a) / larg * 3 + 1) / 4), 2)
    w = (b - a) * 3 / (4 * n - 1)
    for i in range(n):
        _merlon(bm, a + w / 2 + i * w * 4 / 3, zb, w, haut * (1 + rnd.uniform(-0.03, 0.03)) + 0.035, axe, p0, p1)


def _merlons(bm, mat):
    # Arêtes vives, toujours : lissées (essai du 14 décembre), les marches fondaient en petits cônes. Un vrai
    # biseau les garde lisibles mais triple le merlon (142 triangles au lieu de 42).
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_object("creneaux", bm)
    ob.data.materials.append(mat)
    return ob


def creneaux(x, y, z, mat, larg, haut, prof, k=1.0, graine=1):
    """Les merlons sur les quatre bords du toit. x, y : l'emprise des murs (celle donnée à toit), z : le haut du
    bord, k : son épaisseur (comme toit). larg : la largeur visée d'un merlon."""
    rnd = random.Random(graine)
    e = (F.MUR * k - prof) / 2 - 0.015      # le merlon est au milieu du boudin, qui dépasse le mur de 1,5 cm
    eps = 0.006                             # deux rangées se croisent à l'angle : jamais deux faces confondues
    bm = bmesh.new()
    for axe, span, p0, p1 in ((0, x, y[0] + e, y[0] + e + prof), (0, x, y[1] - e - prof, y[1] - e),
                              (1, y, x[0] + e, x[0] + e + prof), (1, y, x[1] - e - prof, x[1] - e)):
        _rangee(bm, axe, (span[0] + e + eps, span[1] - e - eps), p0, p1, z - 0.035, larg, haut, rnd)
    return _merlons(bm, mat)


def crete(rangs, z, mat, larg, haut, graine=1):
    """Les merlons d'un mur seul (un atelier). rangs : (axe, (début, fin), p0, p1) pour chaque pan, z : son haut."""
    rnd = random.Random(graine)
    bm = bmesh.new()
    for axe, span, p0, p1 in rangs:
        _rangee(bm, axe, span, p0, p1, z - 0.035, larg, haut, rnd)
    return _merlons(bm, mat)


# --- Les bâtiments -----------------------------------------------------------------------------------
# Le niveau se lit à l'émail : maison, l'argile nue ; maison de brique, un filet sous les créneaux ; villa, le
# bandeau de l'étage et le cadre de sa porte ; palais, le bandeau et ses trois arcs, ou la frise aux lions.

def court(o):
    return o.name.split(".")[0]


def _argile():
    return bpy.data.materials["argile"]


def maison(nom, base=None, haut=None):
    """La maison : l'argile nue, sans émail. Les créneaux seuls la font entrer dans la famille.
    base : une variante de famille_variantes.py, haut : la hauteur de son toit si ce n'est pas celle de la maison."""
    p = V.pieces_de(base) if base else F._logis(F.matieres())
    p.append(creneaux(F.LX, F.LY, haut or F.LH, _argile(), 0.21, 0.2, 0.1))
    F.finir(p, nom)


def maison_brique(nom, base=F.maison_brique):
    """La maison de brique : un filet lapis, le rebord du toit, juste sous les créneaux."""
    p = V.pieces_de(base)
    E = emaux()
    for o in p:
        if court(o) == "rebord":
            o.data.materials[0] = E["lapis"]
    p.append(creneaux(F.LX, F.LY, F.LH, _argile(), 0.21, 0.2, 0.1))
    F.finir(p, nom)


def villa(nom, base=F.villa):
    """La villa : le bandeau de l'étage et le cadre de la porte en lapis, des créneaux d'argile."""
    p = V.pieces_de(base)
    E = emaux()
    for o in p:
        if court(o) in ("bandeau", "cadre"):
            o.data.materials[0] = E["lapis"]
    p.append(creneaux(F.VX, F.VY, F.VH, _argile(), 0.31, 0.29, 0.15, k=F.VK, graine=3))
    F.finir(p, nom)


def _peindre(corps, z, mat, depuis):
    """Passe à la matière `mat` les murs de `corps` entre deux hauteurs : la frise est à fleur du mur, pas en relief.
    depuis : le nom de la matière des murs (les creux des fenêtres gardent la leur)."""
    bm = bmesh.new()
    bm.from_mesh(corps.data)
    for h in z:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, h), plane_no=(0, 0, 1))
    noms = [m.name.split(".")[0] for m in corps.data.materials]
    corps.data.materials.append(mat)
    k = len(corps.data.materials) - 1
    for f in bm.faces:
        c = f.calc_center_median()
        if noms[f.material_index] == depuis and z[0] < c.z < z[1] and abs(f.normal.z) < 0.5:
            f.material_index = k
    bm.to_mesh(corps.data)
    bm.free()


def palais(nom, base=F.palais, frise=False):
    """Le palais émaillé. Sans frise : le bandeau de l'étage et les trois arcs du bas en lapis. Avec : l'étage est
    un champ de briques lapis où marchent des lions d'or, le bandeau reste ivoire pour le border."""
    p = V.pieces_de(base)
    iv = bpy.data.materials["ivoire"]
    E = emaux(lions=(1.0, 0.5, 1.675, 0.875) if frise else None)
    for o in p:
        # Les arcs du bas (pas les cadres des fenêtres de l'étage, qui restent ivoire).
        if court(o) == "encadre" and min(v.co.z for v in o.data.vertices) < 0.5:
            o.data.materials[0] = E["lapis"]
        if court(o) == "bandeau" and not frise:
            o.data.materials[0] = E["lapis"]
    if frise:
        _peindre(p[0], (F.VE[0] + 0.08, 2.0), E["frise"], "ivoire")
        p.append(F.bandeau(F.VX, F.VY, (1.985, 2.055), iv, o=0.04, rond=0.03))
    p.append(creneaux(F.VX, F.VY, F.VH, iv, 0.31, 0.29, 0.15, k=F.VK, graine=2))
    F.finir(p, nom)


# --- Les ateliers : des créneaux sur leur grand mur, jamais d'émail ---------------------------------------

def scierie(nom):
    p = V.pieces_de(F.scierie)
    w, y = 1.12, 0.9        # le mur du fond de F.scierie, son boudin de y - 0,05 à y + 0,27
    p.append(crete([(0, (-w - 0.045, w + 0.045), y + 0.04, y + 0.18)], 1.78, _argile(), 0.25, 0.22, graine=4))
    F.finir(p, nom)


def carriere(nom):
    """La carrière de famille.py, des merlons sur son mur en équerre (le fond et la gauche du lot)."""
    vrai = F.prisme

    def prisme(n, pts, z, mat, *a, **k):
        ob = vrai(n, pts, z, mat, *a, **k)
        if n != "mur":
            return ob
        xs, ys = [q[0] for q in pts], [q[1] for q in pts]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        e = sorted(set(xs))[1] - x0         # l'épaisseur du mur
        m = 0.035
        c = crete([(0, (x0 + m, x1 - m), y1 - e + m, y1 - m), (1, (y0 + m, y1 - e - 0.006), x0 + m, x0 + e - m)],
                  z[1], mat, 0.25, 0.2, graine=5)
        return T.join([ob, c], "mur")

    F.prisme = prisme
    try:
        F.carriere()
    finally:
        F.prisme = vrai


# --- Les ruines : la même casse, les arêtes nettes, l'émail là où le mur le porte encore -------------------

def ruine_palais(nom):
    """Le bandeau et les arcs restent en lapis. Pas de morceau de frise : deux palais sur trois n'en avaient pas,
    et c'est l'étage qui est tombé."""
    p = V.pieces_de(F.ruine_palais)
    E = emaux()
    for o in p:
        if court(o) in ("encadre", "bandeau"):
            o.data.materials[0] = E["lapis"]
    F.finir(p, nom)


def ruine_brique(nom):
    """Quelques briques lapis du filet dans les gravats."""
    p = V.pieces_de(F.ruine_maison_brique)
    E = emaux()
    k = 0
    for o in p:
        if court(o) == "planche" and max(o.dimensions) < 0.3 and o.data.materials[0].name.split(".")[0].startswith("brique"):
            k += 1
            if k % 2 == 0:
                o.data.materials[0] = E["lapis"]
    F.finir(p, nom)


def tel(f):
    """Un bâtiment de famille.py ou de famille_variantes.py tel quel : seules ses arêtes changent."""
    return lambda nom: f()


TOUS = {
    "maison": lambda nom: maison(nom),
    "maison-b": lambda nom: maison(nom, V.maison_b, 1.95),
    "maison-c": lambda nom: maison(nom, V.maison_c),
    "maison-brique": lambda nom: maison_brique(nom),
    "maison-brique-b": lambda nom: maison_brique(nom, V.maison_brique_b),
    "villa": lambda nom: villa(nom),
    "villa-b": lambda nom: villa(nom, V.villa_b),
    "palais": lambda nom: palais(nom),
    "palais-b": lambda nom: palais(nom, base=V.palais_b),
    "palais-c": lambda nom: palais(nom, base=V.palais_c, frise=True),     # « mélangé » : un modèle sur trois
    "scierie": scierie,
    "briqueterie": tel(F.briqueterie),
    "carriere": carriere,
    "jardin": tel(F.jardin),
    "jardin-palmeraie": tel(V.jardin_palmeraie),
    "jardin-bassin": tel(V.jardin_bassin),
    "jardin-verger": tel(V.jardin_verger),
    "cours": tel(F.cours),
    "ruine-maison": tel(F.ruine_maison),
    "ruine-maison-brique": ruine_brique,
    "ruine-villa": tel(F.ruine_villa),
    "ruine-palais": ruine_palais,
    "ruine-jardin": tel(F.ruine_jardin),
    "ruine-ateliers": tel(F.ruine_ateliers),
    "palais-frise": lambda nom: palais(nom, frise=True),      # la frise sur le palais de base : pour la vitrine
}
SORTIES = {"palais-frise": "famille-palais-c"}      # les autres : famille-<clé>

if __name__ == "__main__":
    for cle, f in TOUS.items():
        if cle in ONLY or (not ONLY and cle != "palais-frise"):
            T.reset()
            F._graine[0] = 0.0
            F._vitre[0] = 0
            T.bevel = _biseau if DOUX else _biseau_net
            f(NOMS.get(cle, SORTIES.get(cle, "famille-" + cle)))
