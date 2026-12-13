"""Modèles 3D de la cité, d'après la planche art/styles/c-ile-nuages-planche.jpg.

Construit la maison et les étages de la tour, cuit l'occlusion ambiante (les ombres douces dans les
creux, l'aspect « maquette en argile ») dans une texture par objet, puis exporte en glb dans game/models/.
Les fenêtres et les portes gardent une marque dans la couleur de sommet (alpha sous 0,5) : le jeu les
allume la nuit, comme pour les bâtiments faits en code.

Lancer :
  blender -b --factory-startup -P tools/blender/models.py -- [--only house|tower] [--levels 11] [--samples 96] [--tex 1024]
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def arg(name, default):
    if name in ARGS:
        return type(default)(ARGS[ARGS.index(name) + 1])
    return default


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "models")
BAKE_DIR = os.path.join(ROOT, "tools", "blender", "bakes")
ONLY = arg("--only", "")
# Les étages de la tour sont cuits en colonne, à LEVELS + 1 rayons de R_END à R0, resserrés vers le haut
# (LEVEL_P) : le jeu prend pour chaque
# étage le plus proche, le pousse à son rayon et donne sa pente à la rampe (Models.tower_body).
# Même nombre dans game/scripts/tower.gd.
LEVELS = arg("--levels", 11)
SAMPLES = arg("--samples", 96)
TEX = arg("--tex", 1024)

# La tour : mêmes nombres que game/scripts/tower.gd. Sa forme (une base large qui s'affine jusqu'au sommet,
# quel que soit le nombre d'étages) est calculée dans le jeu (Tower.radius_at). Ici, chaque étage est cuit en
# colonne, à un rayon donné (COLUMN).
H = 1.7
R0 = 4.8           # rayon de la base
R_END = 0.7        # rayon du sommet
LEVEL_P = 1.5      # les rayons cuits se resserrent vers le haut (Tower.level_radius)
WALL_IN = 0.2      # le mur en chantier cuit k est à WALL_IN en dedans de la colonne k (Tower.WALL_IN)
TURN = 1.0 / 3.0   # tours de rampe par étage
A0 = math.pi * 0.5
STEPS = 18         # marches par étage
FLOORS_SMALL_R = 2.0   # sous ce rayon, un étage se contente d'une texture deux fois plus petite

# Le parapet de la rampe et les couronnes de pierre, comme sur la maquette du désert.
# Mêmes nombres dans game/scripts/tower.gd.
PT = 0.2           # épaisseur du parapet
PH = 0.18          # hauteur du parapet au-dessus de la ligne des marches
CAP_H = 0.08       # couronne posée sur le parapet : sa hauteur
CAP_OVER = 0.04    # et son débord de chaque côté
CROWN_H = 0.24     # couronne d'un tambour : hauteur
CROWN_OUT = 0.12   # débord hors du mur
CROWN_IN = 0.2     # largeur sur le dessus, vers l'intérieur
RIBBON = 0.5       # épaisseur du ruban de la rampe sous le nez des marches (ribbon : moins sur un étage étroit)
ROUND = 0.18       # rayon de l'arrondi du bord bas du ruban : vu de dessous, il ne finit pas en lame de papier
FIN_T = 0.45       # le bout de la rampe au sommet, en étages (seulement sous l'étage en chantier)
DOOR_A = 0.95      # angle de la porte (comme dans le jeu)

# Ordre d'allumage la nuit, comme Geo.lamp : 0 s'allume en premier.
LAMPS = {"window": 0.35, "door": 0.6, "torch": 0.02}


COLUMN = [R0]


def level_r(k):
    """Rayon de l'étage cuit k (Tower.level_radius)."""
    return R_END + (R0 - R_END) * (k / LEVELS) ** LEVEL_P


def radius_at(y):
    """Le rayon de la colonne en cours de cuisson : tous ses étages ont le même."""
    return COLUMN[0]


def seed(base):
    """Le hasard d'une pièce : il change avec le rayon, pour que deux étages cuits ne se ressemblent pas."""
    return random.Random(base + round(COLUMN[0] * 1000))


def ramp_w(y):
    """Largeur de la rampe (Tower.ramp_width), plus étroite en haut, où les tambours rétrécissent."""
    return 0.38 + 0.125 * radius_at(y)


def gb(x, y, z):
    """Un point en coordonnées du jeu (y en haut) vers Blender."""
    return (x, -z, y)


def gpt(a, r, z):
    """Un point donné comme dans le jeu (angle autour de l'axe vertical, rayon, hauteur), en coordonnées Blender.
    Le jeu (Godot) a y en haut ; l'export glb fait le passage : Godot (x, y, z) = Blender (x, z, -y)."""
    return Vector((math.cos(a) * r, -math.sin(a) * r, z))


def lin(hex_color):
    """Couleur #rrggbb en valeurs linéaires pour les nœuds Blender."""
    h = hex_color.lstrip("#")
    out = []
    for k in range(3):
        c = int(h[k * 2:k * 2 + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


# --- Scène ---------------------------------------------------------------------------------------

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.render.bake.margin = 16
    sc.render.bake.target = "IMAGE_TEXTURES"
    sc.render.bake.use_clear = True
    # Le sol : il n'est pas exporté, mais il assombrit doucement le pied des murs.
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
    bpy.context.active_object.name = "sol"


def new_object(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def activate(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def apply_all(ob):
    activate(ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def bevel(ob, width, segments, angle=35.0, harden=True):
    m = ob.modifiers.new("biseau", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.harden_normals = harden
    m.miter_outer = "MITER_ARC"
    return m


def cut(ob, cutter):
    m = ob.modifiers.new("creux", "BOOLEAN")
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    m.object = cutter
    m.material_mode = "TRANSFER"
    apply_all(ob)
    bpy.data.objects.remove(cutter, do_unlink=True)


def box(name, center, size, mat=None, rot_z=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center, rotation=(0, 0, rot_z))
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat:
        ob.data.materials.append(mat)
    return ob


def join(obs, name, origin=None):
    """Réunit des objets en un seul. origin : place l'origine de l'objet à ce point (sinon celle du premier).
    Le jeu pose les maillages par leur origine : la maison et le chantier doivent l'avoir au sol, au centre."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    if origin is not None:
        bpy.context.scene.cursor.location = origin
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return ob


def smooth(ob, angle=40.0):
    activate(ob)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))


# --- Matières : la couleur, puis l'occlusion et une lumière douce venue du haut, cuites ensemble ----

def _grain(nt, base_socket, amount, scale):
    """Multiplie une couleur par un grain d'argile (deux bruits, un large et un fin)."""
    n = nt.nodes
    l = nt.links
    big = n.new("ShaderNodeTexNoise")
    big.inputs["Scale"].default_value = scale
    big.inputs["Detail"].default_value = 3.0
    fine = n.new("ShaderNodeTexNoise")
    fine.inputs["Scale"].default_value = scale * 14.0
    fine.inputs["Detail"].default_value = 2.0
    out = base_socket
    for noise, amt in ((big, amount), (fine, amount * 0.5)):
        mr = n.new("ShaderNodeMapRange")
        l.new(noise.outputs["Fac"], mr.inputs["Value"])
        mr.inputs["From Min"].default_value = 0.3
        mr.inputs["From Max"].default_value = 0.7
        mr.inputs["To Min"].default_value = 1.0 - amt
        mr.inputs["To Max"].default_value = 1.0 + amt
        mul = n.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        l.new(out, mul.inputs[0])
        l.new(mr.outputs["Result"], mul.inputs[1])
        out = mul.outputs["Vector"]
    return out


def _bricks(nt, c1, c2, mortar):
    """Briques posées autour de l'axe de la tour : coordonnées (longueur d'arc, hauteur)."""
    n = nt.nodes
    l = nt.links
    tc = n.new("ShaderNodeTexCoord")
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Object"], sep.inputs[0])
    ang = n.new("ShaderNodeMath")
    ang.operation = "ARCTAN2"
    l.new(sep.outputs["Y"], ang.inputs[0])
    l.new(sep.outputs["X"], ang.inputs[1])
    xy = n.new("ShaderNodeCombineXYZ")
    l.new(sep.outputs["X"], xy.inputs["X"])
    l.new(sep.outputs["Y"], xy.inputs["Y"])
    rad = n.new("ShaderNodeVectorMath")
    rad.operation = "LENGTH"
    l.new(xy.outputs[0], rad.inputs[0])
    arc = n.new("ShaderNodeMath")
    arc.operation = "MULTIPLY"
    l.new(ang.outputs[0], arc.inputs[0])
    l.new(rad.outputs["Value"], arc.inputs[1])
    uv = n.new("ShaderNodeCombineXYZ")
    l.new(arc.outputs[0], uv.inputs["X"])
    l.new(sep.outputs["Z"], uv.inputs["Y"])
    br = n.new("ShaderNodeTexBrick")
    br.offset = 0.5
    l.new(uv.outputs[0], br.inputs["Vector"])
    br.inputs["Color1"].default_value = lin(c1)
    br.inputs["Color2"].default_value = lin(c2)
    br.inputs["Mortar"].default_value = lin(mortar)
    br.inputs["Scale"].default_value = 1.0
    br.inputs["Mortar Size"].default_value = 0.014
    br.inputs["Mortar Smooth"].default_value = 0.3
    br.inputs["Bias"].default_value = 0.0
    br.inputs["Brick Width"].default_value = 0.34
    br.inputs["Row Height"].default_value = 0.125
    return br.outputs["Color"]


def material(name, hex_color, grain=0.05, scale=3.0, bricks=None, ao_dist=0.7, ao_min=0.42):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    n = nt.nodes
    l = nt.links
    n.clear()
    n.new("ShaderNodeOutputMaterial")
    if bricks:
        col = _bricks(nt, *bricks)
    else:
        rgb = n.new("ShaderNodeRGB")
        rgb.outputs[0].default_value = lin(hex_color)
        col = rgb.outputs[0]
    col = _grain(nt, col, grain, scale)
    shade(nt, col, ao_dist, ao_min)
    return m


def shade(nt, col, ao_dist=0.7, ao_min=0.42):
    """Branche la couleur `col` sur la sortie, assombrie comme une maquette éclairée par le ciel : ombres
    douces dans les creux (occlusion), dessus un peu plus clair que les flancs, pied des murs un peu terreux.
    Le tout en émission, pour que la cuisson le fige dans la texture."""
    n = nt.nodes
    l = nt.links
    out = n.get("Material Output") or n.new("ShaderNodeOutputMaterial")
    emit = n.new("ShaderNodeEmission")
    ao = n.new("ShaderNodeAmbientOcclusion")
    ao.samples = 16
    ao.inputs["Distance"].default_value = ao_dist
    occ = n.new("ShaderNodeMapRange")
    l.new(ao.outputs["AO"], occ.inputs["Value"])
    occ.inputs["To Min"].default_value = ao_min
    occ.inputs["To Max"].default_value = 1.0
    geo = n.new("ShaderNodeNewGeometry")
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(geo.outputs["Normal"], sep.inputs[0])
    sky = n.new("ShaderNodeMapRange")
    l.new(sep.outputs["Z"], sky.inputs["Value"])
    sky.inputs["From Min"].default_value = -1.0
    sky.inputs["From Max"].default_value = 1.0
    sky.inputs["To Min"].default_value = 0.84
    sky.inputs["To Max"].default_value = 1.03
    f = n.new("ShaderNodeMath")
    f.operation = "MULTIPLY"
    l.new(occ.outputs["Result"], f.inputs[0])
    l.new(sky.outputs["Result"], f.inputs[1])
    # Le pied des murs, près du sol, prend un peu de terre.
    pos = n.new("ShaderNodeSeparateXYZ")
    l.new(geo.outputs["Position"], pos.inputs[0])
    foot = n.new("ShaderNodeMapRange")
    l.new(pos.outputs["Z"], foot.inputs["Value"])
    foot.inputs["From Min"].default_value = 0.0
    foot.inputs["From Max"].default_value = 0.7
    foot.inputs["To Min"].default_value = 0.8
    foot.inputs["To Max"].default_value = 1.0
    f2 = n.new("ShaderNodeMath")
    f2.operation = "MULTIPLY"
    l.new(f.outputs[0], f2.inputs[0])
    l.new(foot.outputs["Result"], f2.inputs[1])
    f = f2
    mul = n.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    l.new(col, mul.inputs[0])
    l.new(f.outputs[0], mul.inputs[1])
    l.new(mul.outputs["Vector"], emit.inputs["Color"])
    l.new(emit.outputs["Emission"], out.inputs["Surface"])


def materials():
    return {
        "clay": material("clay", "#c7925c", grain=0.05),
        "ledge": material("ledge", "#cda16b", grain=0.04),
        "roof": material("roof", "#d4a97c", grain=0.07, scale=6.0),
        "brick": material("brick", "", grain=0.04, bricks=("#c59059", "#b8844f", "#d0a66e")),
        "tread": material("tread", "#d0a36c", grain=0.05, scale=5.0),
        "riser": material("riser", "#ac7b4b", grain=0.05, scale=5.0),
        "crown": material("crown", "#c9aa8c", grain=0.035, scale=4.0),
        "cap": material("cap", "#cc9962", grain=0.05, scale=4.0),
        "site0": material("site0", "#c08450", grain=0.06, scale=9.0, ao_dist=0.35),
        "site1": material("site1", "#b67847", grain=0.06, scale=9.0, ao_dist=0.35),
        "site2": material("site2", "#c9935c", grain=0.06, scale=9.0, ao_dist=0.35),
        "mortar": material("mortar", "#bf9c78", grain=0.05, scale=6.0, ao_dist=0.3),
        "plank_light": material("plank_light", "#a4774c", grain=0.1, scale=10.0, ao_dist=0.3),
        "iron": material("iron", "#5b5550", grain=0.04, ao_dist=0.2),
        "rope": material("rope", "#4a3423", grain=0.1, scale=12.0, ao_dist=0.2),
        "relief": material("relief", "#c6915b", grain=0.06, scale=8.0, ao_dist=0.45),
        "plank": material("plank", "#6e4529", grain=0.1, scale=12.0, ao_dist=0.25),
        "crate": material("crate", "#a87a50", grain=0.1, scale=10.0, ao_dist=0.3),
        "stone": material("stone", "#c9b391", grain=0.04, scale=2.0),
        "wood": material("wood", "#7d5334", grain=0.12, scale=9.0, ao_dist=0.3),
        "window": material("window", "#3b2719", grain=0.0, ao_dist=0.2, ao_min=0.7),
        "door": material("door", "#6e4529", grain=0.1, scale=12.0, ao_dist=0.25),
        "torch": material("torch", "#ffb15a", grain=0.0, ao_min=1.0),
    }


# --- Cuisson et export -------------------------------------------------------------------------

def bake(ob, size):
    """UV automatiques, cuisson de la couleur et des ombres douces dans une image, puis une seule matière
    qui lit cette image, et la marque des fenêtres dans la couleur de sommet."""
    # Les faces tournées vers le bas ne se voient jamais (la caméra est toujours au-dessus) :
    # on les retire, la texture garde sa place pour ce qui se voit.
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.9], context="FACES")
    # Le dessus des tambours est presque entièrement caché par l'étage suivant : petite place dans la texture.
    uv = bm.loops.layers.uv.verify()
    bm.to_mesh(ob.data)
    bm.free()
    activate(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    names = [sl.material.name for sl in ob.material_slots]
    if "ledge" in names or "mortar" in names:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        uv = bm.loops.layers.uv.active
        # Les dessus de corniche, presque cachés, et le mortier, presque tout entier dans les briques : on
        # réduit leur place dans la texture, chaque île sur elle-même, pour la rendre au reste.
        groups = [([f for f in bm.faces if names[f.material_index] == "ledge" and f.normal.z > 0.9], 0.3, False),
                  ([f for f in bm.faces if names[f.material_index] == "mortar"], 0.1, True)]
        for faces, k, per_face in groups:
            for part in ([[f] for f in faces] if per_face else [faces] if faces else []):
                pts = [l[uv].uv.copy() for f in part for l in f.loops]
                c = sum(pts, pts[0] * 0) / len(pts)
                for f in part:
                    for l in f.loops:
                        l[uv].uv = c + (l[uv].uv - c) * k
        bm.to_mesh(ob.data)
        bm.free()
        activate(ob)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, margin=0.004)
        bpy.ops.object.mode_set(mode="OBJECT")

    path = bake_image(ob, size)
    names = [s.material.name for s in ob.material_slots]
    mark_lamps(ob, [LAMPS.get(names[p.material_index], 1.0) for p in ob.data.polygons])
    final_material(ob, path)


def bake_image(ob, size):
    """Cuit les matières de l'objet (leur émission) dans une image, sur sa carte UV active. Rend le chemin du PNG."""
    img = bpy.data.images.new(ob.name + "_bake", size, size, alpha=False)
    for slot in ob.material_slots:
        nt = slot.material.node_tree
        node = nt.nodes.get("cible") or nt.nodes.new("ShaderNodeTexImage")
        node.name = "cible"
        node.image = img
        nt.nodes.active = node
    activate(ob)
    bpy.ops.object.bake(type="EMIT")
    os.makedirs(BAKE_DIR, exist_ok=True)
    path = os.path.join(BAKE_DIR, ob.name + ".png")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return path


def mark_lamps(ob, alphas):
    """Marque des lampes dans la couleur de sommet : une valeur par face, 1 = pas de lampe, sinon l'ordre
    d'allumage (LAMPS). Le shader du jeu lit l'alpha."""
    me = ob.data
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for poly, a in zip(me.polygons, alphas):
        for li in poly.loop_indices:
            col.data[li].color = (1.0, 1.0, 1.0, a * 0.48 if a < 1.0 else 1.0)
    me.color_attributes.active_color = col
    me.color_attributes.render_color_index = me.color_attributes.find("Col")


def final_material(ob, path):
    """Une seule matière qui lit l'image cuite : c'est elle que le jeu récupère."""
    me = ob.data
    final = bpy.data.materials.new("M_" + ob.name)
    final.use_nodes = True
    nt = final.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path, check_existing=True)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    me.materials.clear()
    me.materials.append(final)
    for poly in me.polygons:
        poly.material_index = 0


def export(obs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, name + ".glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_vertex_color="ACTIVE",
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_yup=True,
    )


# --- La maison (planche : la petite maison carrée) ---------------------------------------------

def house(M):
    w, d, h = 1.8, 1.7, 1.45
    sink = 0.3
    body = box("maison", (0, 0, (h - sink) * 0.5), (w, d, h + sink), M["clay"])
    bm = bmesh.new()
    bm.from_mesh(body.data)
    for v in bm.verts:
        if v.co.z > 0:
            v.co.x *= 0.965
            v.co.y *= 0.965
    bm.to_mesh(body.data)
    bm.free()
    bevel(body, 0.1, 4)
    apply_all(body)
    # Toit en terrasse : un creux dans le haut, bordé d'un muret arrondi.
    cut(body, box("c_toit", (0, 0, h + 0.3 - 0.12), (w * 0.965 - 0.28, d * 0.965 - 0.28, 0.6), M["roof"]))
    # Porte (en façade, vers -Y = vers l'avant dans le jeu) et fenêtres, creusées dans le mur.
    front = -d * 0.5
    cut(body, box("c_porte", (-0.33, front, 0.45), (0.5, 0.44, 0.96), M["door"]))
    cut(body, box("c_fen1", (0.45, front, 0.88), (0.24, 0.36, 0.24), M["window"]))
    cut(body, box("c_fen2", (w * 0.5, 0.15, 0.85), (0.36, 0.27, 0.27), M["window"]))
    parts = [body]
    # Linteau en bois au-dessus de la porte, et la porte en planches au fond du creux.
    lintel = box("linteau", (-0.33, front * 0.97 - 0.02, 0.99), (0.7, 0.11, 0.09), M["wood"])
    bevel(lintel, 0.02, 2)
    apply_all(lintel)
    parts.append(lintel)
    for k in range(3):
        p = box("planche", (-0.33 - 0.155 + k * 0.155, front + 0.17, 0.44), (0.14, 0.04, 0.9), M["door"])
        bevel(p, 0.012, 1)
        apply_all(p)
        parts.append(p)
    ob = join(parts, "maison", origin=(0, 0, 0))
    smooth(ob)
    bake(ob, TEX)
    export([ob], "house")


# --- La tour -------------------------------------------------------------------------------------

def lathe(bm, profile, seg, mat_top=None, wobble=None):
    """Un solide de révolution (profil de (rayon, hauteur) de bas en haut), fermé en haut.
    wobble(angle) : petit écart de rayon (en proportion), pour un tour fait à la main."""
    rings = []
    for r, z in profile:
        ring = []
        for k in range(seg):
            th = math.tau * k / seg
            rr = r * (1.0 + (wobble(th) if wobble else 0.0))
            ring.append(bm.verts.new((math.cos(th) * rr, math.sin(th) * rr, z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            nk = (k + 1) % seg
            bm.faces.new((a[k], a[nk], b[nk], b[k]))
    c = bm.verts.new((0, 0, profile[-1][1]))
    for k in range(seg):
        f = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % seg], c))
        if mat_top is not None:
            f.material_index = mat_top
    bm.faces.new(rings[0][::-1])


# --- Petites formes de la tour -----------------------------------------------------------------

def rounded_rect(x0, x1, z0, z1, c, n=3):
    """Un rectangle aux coins arrondis dans le plan (rayon, hauteur), sommets dans le sens direct."""
    c = min(c, (x1 - x0) * 0.45, (z1 - z0) * 0.45)
    out = []
    for cx, cz, start in ((x1 - c, z0 + c, -90.0), (x1 - c, z1 - c, 0.0),
                          (x0 + c, z1 - c, 90.0), (x0 + c, z0 + c, 180.0)):
        for k in range(n + 1):
            ang = math.radians(start + 90.0 * k / n)
            out.append((cx + c * math.cos(ang), cz + c * math.sin(ang)))
    return out


def sweep(bm, samples):
    """Un solide fermé : un profil (rayon, hauteur) promené autour de l'axe de la tour.
    samples : [(angle du jeu, profil)], angles croissants, des profils de même nombre de points."""
    rings = [[bm.verts.new(gpt(a, r, z)) for r, z in prof] for a, prof in samples]
    m = len(rings[0])
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(m):
            nk = (k + 1) % m
            faces.append(bm.faces.new((r0[nk], r1[nk], r1[k], r0[k])))
    faces.append(bm.faces.new(rings[0][::-1]))
    faces.append(bm.faces.new(rings[-1]))
    return faces


def mesh_object(name, bm, mat):
    ob = new_object(name, bm)
    ob.data.materials.append(mat)
    return ob


# Les briques en relief de la maquette : seules, par deux, ou trois en escalier.
BRICK = 1.0   # échelle des briques en relief
PATTERNS = (
    ((0.0, 0.0),),
    ((-0.27, 0.0), (0.27, 0.0)),
    ((0.0, 0.0), (0.27, 0.22)),
    ((-0.27, 0.0), (0.27, 0.0), (0.0, 0.22)),
    ((0.0, 0.0), (0.27, -0.22), (0.54, -0.44)),
    ((-0.27, 0.0), (0.27, 0.0), (0.0, -0.22)),
)


def brick(bm, a, R, z, rnd):
    """Une brique qui dépasse un peu du mur de rayon R, à l'angle a (jeu) et à la hauteur z."""
    w = rnd.uniform(0.46, 0.54) * BRICK
    h = rnd.uniform(0.17, 0.2) * BRICK
    out = rnd.uniform(0.07, 0.1) * BRICK
    dp = 0.2
    tilt = math.radians(rnd.uniform(-4.0, 4.0))
    n = Vector((math.cos(a), -math.sin(a), 0.0))
    t = Vector((-math.sin(a), -math.cos(a), 0.0))
    up = Vector((0.0, 0.0, 1.0))
    tt = t * math.cos(tilt) + up * math.sin(tilt)
    zt = -t * math.sin(tilt) + up * math.cos(tilt)
    c = n * (R + out - dp * 0.5) + up * z
    cx, cy, cz = n * dp, -tt * w, zt * h
    mtx = Matrix(((cx.x, cy.x, cz.x, c.x), (cx.y, cy.y, cz.y, c.y), (cx.z, cy.z, cz.z, c.z), (0, 0, 0, 1)))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mtx)


def soften(bm, width):
    """Arrondit toutes les arêtes (les briques, les pièces de bois)."""
    if bm.edges:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=width, segments=2, profile=0.5,
                        affect="EDGES", clamp_overlap=True)


def cluster(bm, a, z, R_at, rnd, check):
    """Un groupe de briques autour de (a, z). R_at(a, z) : rayon du mur. check(a, z) : la place est libre."""
    pat = rnd.choice(PATTERNS)
    flip = -1.0 if rnd.random() < 0.5 else 1.0
    pts = []
    for u, v in pat:
        R = R_at(a, z + v)
        pts.append((a + flip * u / R, z + v))
    if not all(check(pa, pz) for pa, pz in pts):
        return False
    for pa, pz in pts:
        brick(bm, pa, R_at(pa, pz), pz, rnd)
    return True


def near(placed, a, z, R, dist=1.0, dz=0.7):
    return any(abs((a - pa + math.pi) % math.tau - math.pi) * R < dist and abs(z - pz) < dz for pa, pz in placed)


# --- La rampe : ses nombres --------------------------------------------------------------------

def band_a0(i):
    return A0 + i * TURN * math.tau


def ptop(t):
    """Le dessus du parapet, sous sa couronne : une pente douce, PH au-dessus du nez des marches."""
    return t * H + H / STEPS + PH


def band_outer(i, t):
    y = (i + t) * H
    return radius_at(y) + ramp_w(y)


def ribbon():
    """L'épaisseur du ruban de la colonne en cours : RIBBON sur les larges étages du bas, 0,26 m sur les étages
    étroits du haut, où un ruban épais faisait un gros bandeau autour d'un tambour fin."""
    return min(RIBBON, max(0.26, 0.16 + 0.09 * COLUMN[0]))


def band_bottom(i, t=0.0):
    """Le dessous de la rampe : un ruban d'épaisseur constante (RIBBON sous le nez des marches) qui suit la
    pente d'un étage à l'autre, sans rien qui dépasse. Un mur qui descendait jusqu'à l'étage du dessous
    faisait un ergot à chaque étage : la tour s'affine trop peu pour qu'il s'y pose comme sur la maquette.
    Au rez-de-chaussée, la rampe part du sol en plein et s'en décolle en arc."""
    z = t * H + H / STEPS - ribbon()
    if i == 0:
        s = min(max((t - 0.25) / 0.75, 0.0), 1.0)
        return -0.12 + (z + 0.12) * s * s * (3.0 - 2.0 * s)
    return z


def round_edge(o, zb, c=None):
    """Le bord bas du ruban, arrondi en quart de cercle : du bas du mur (o, zb + c) au dessous (o - c, zb)."""
    if c is None:
        c = min(ROUND, ribbon() * 0.5)
    return [(o - c + c * math.cos(math.radians(-a)), zb + c + c * math.sin(math.radians(-a)))
            for a in (0.0, 30.0, 60.0, 90.0)]


def band_covers(j, a, z_abs, R, margin=0.3):
    """La rampe de l'étage j cache-t-elle le point du mur de rayon R à l'angle a, à la hauteur z_abs ?"""
    if j < 0:
        return False
    t = ((a - band_a0(j)) % math.tau) / (TURN * math.tau)
    if t > 1.0 or band_outer(j, t) < R - 0.1:
        return False
    z = z_abs - j * H
    return band_bottom(j, t) - margin < z < ptop(t) + CAP_H + margin


# --- La tour : un étage = un tambour d'argile couronné de pierre blanche, et sa portion de rampe -----

DRUM_PROFILE = ((-0.12, 1.0), (H * 0.3, 1.008), (H * 0.55, 1.014), (H - 0.3, 1.006), (H - 0.12, 1.0), (H - 0.02, 1.0))


def wobble(i):
    """Un tour pas tout à fait régulier : de l'argile. Prend l'angle de Blender (l'opposé de celui du jeu)."""
    return lambda th: 0.010 * math.sin(3 * th + i * 1.7) + 0.006 * math.sin(7 * th + i * 0.9)


def drum_r(i, a, z):
    """Rayon du mur du tambour i à l'angle a (jeu) et à la hauteur z (depuis le bas de l'étage)."""
    f = DRUM_PROFILE[-1][1]
    for (z0, f0), (z1, f1) in zip(DRUM_PROFILE, DRUM_PROFILE[1:]):
        if z0 <= z <= z1:
            f = f0 + (f1 - f0) * (z - z0) / (z1 - z0)
            break
    return radius_at(i * H) * f * (1.0 + wobble(i)(-a))


def crown(bm, i, rnd):
    """La couronne de pierre blanche en haut du tambour : des blocs arrondis, séparés par de fins joints."""
    r = radius_at(i * H)
    n = max(8, round(math.tau * r / 1.5))
    gap = 0.035 / r
    for s in range(n):
        a_s = math.tau * s / n + gap * 0.5
        a_e = math.tau * (s + 1) / n - gap * 0.5
        m = max(3, math.ceil((a_e - a_s) * r / 0.2))
        dz = rnd.uniform(-0.012, 0.012)
        dout = rnd.uniform(-0.01, 0.012)
        samples = []
        for k in range(m + 1):
            a = a_s + (a_e - a_s) * k / m
            rw = drum_r(i, a, H - 0.05)
            samples.append((a, rounded_rect(rw - CROWN_IN, rw + CROWN_OUT + dout,
                                            H - CROWN_H + 0.05, H + 0.05 + dz, 0.045)))
        sweep(bm, samples)


def drum_bricks(bm, i, rnd):
    r = radius_at(i * H)
    placed = []
    top = H - CROWN_H - 0.12

    def free(a, z):
        if not (0.25 < z < top):
            return False
        if i == 0 and abs((a - DOOR_A + math.pi) % math.tau - math.pi) * r < 1.5 and z < 1.9:
            return False
        R = drum_r(i, a, z)
        return not any(band_covers(j, a + da, i * H + z, R)
                       for j in (i - 1, i, i + 1, i + 2) for da in (-0.25 / r, 0.0, 0.25 / r))

    for _ in range(int(math.tau * r * H / 2.0)):
        a = rnd.uniform(0.0, math.tau)
        z = rnd.uniform(0.4, top - 0.1)
        if near(placed, a, z, r, dist=1.5, dz=0.9) or not free(a, z):
            continue
        if cluster(bm, a, z, lambda pa, pz: drum_r(i, pa, pz), rnd, free):
            placed.append((a, z))


def band_bricks(bm, i, rnd):
    span = TURN * math.tau
    a0 = band_a0(i)
    placed = []

    def free(a, z):
        t = (a - a0) / span
        return 0.03 < t < 0.97 and band_bottom(i, t) + 0.3 < z < ptop(t) - 0.25

    L = span * band_outer(i, 0.5)
    for _ in range(int(L / 1.2)):
        t = rnd.uniform(0.06, 0.94)
        lo = band_bottom(i, t) + 0.45
        hi = ptop(t) - 0.4
        if hi - lo < 0.2:
            continue
        a = a0 + t * span
        z = rnd.uniform(lo, hi)
        if near(placed, a, z, band_outer(i, t), dist=1.6, dz=0.9):
            continue
        if cluster(bm, a, z, lambda pa, pz: band_outer(i, (pa - a0) / span), rnd, free):
            placed.append((a, z))


def door(M, r):
    """La porte du rez-de-chaussée, face à la vue d'accueil : une ouverture droite, une porte en planches
    au fond, un cadre de pierre blanche et quelques caisses à côté. Rend le gabarit à creuser et les pièces."""
    a = DOOR_A
    n = Vector((math.cos(a), -math.sin(a), 0.0))
    t = Vector((-math.sin(a), -math.cos(a), 0.0))

    def at(u, rr, z):
        return n * rr + t * u + Vector((0.0, 0.0, z))

    def piece(name, p, size, mat, bev, rot=0.0):
        ob = box(name, p, size, mat, rot_z=-a + rot)
        bevel(ob, bev, 2)
        apply_all(ob)
        return ob

    # La porte de la tour reste sombre la nuit (maquette) : bois des planches, tableau d'argile ombré.
    cutter = box("c_porte", at(0.0, r, 0.55), (0.9, 0.82, 1.34), M["riser"], rot_z=-a)
    parts = []
    for k in range(4):
        parts.append(piece("planche", at((k - 1.5) * 0.195, r - 0.26, 0.58), (0.05, 0.18, 1.24), M["plank"], 0.012))
    for s in (-1.0, 1.0):
        parts.append(piece("montant", at(s * 0.5, r + 0.02, 0.6), (0.22, 0.17, 1.3), M["crown"], 0.035))
    parts.append(piece("linteau", at(0.0, r + 0.03, 1.32), (0.26, 1.22, 0.2), M["crown"], 0.04))
    # Des caisses à gauche de la porte (vue d'accueil), comme sur la maquette.
    parts.append(piece("caisse", at(0.98, r + 0.42, 0.21), (0.42, 0.42, 0.42), M["crate"], 0.03, 0.25))
    parts.append(piece("caisse", at(1.0, r + 0.4, 0.58), (0.31, 0.31, 0.31), M["crate"], 0.025, -0.2))
    parts.append(piece("caisse", at(1.5, r + 0.36, 0.16), (0.32, 0.32, 0.32), M["crate"], 0.025, 0.5))
    return cutter, parts


def drum(i, M):
    r = radius_at(i * H)
    rnd = seed(31 + i)
    bm = bmesh.new()
    lathe(bm, [(r * f, z) for z, f in DRUM_PROFILE], 128, mat_top=1, wobble=wobble(i))
    wall = new_object(f"tambour_{i}", bm)
    wall.data.materials.append(M["clay"])
    wall.data.materials.append(M["ledge"])
    parts = [wall]
    if i == 0:
        cutter, pieces = door(M, r)
        cut(wall, cutter)
        parts += pieces
    bm = bmesh.new()
    crown(bm, i, rnd)
    parts.append(mesh_object(f"couronne_{i}", bm, M["crown"]))
    bm = bmesh.new()
    drum_bricks(bm, i, rnd)
    if bm.verts:
        soften(bm, 0.03)
        parts.append(mesh_object(f"briques_{i}", bm, M["relief"]))
    else:
        bm.free()
    ob = join(parts, f"tambour_{i}")
    smooth(ob, 40.0)
    ob.location.z = i * H
    return ob


def band(i, M):
    """La rampe de l'étage i, sur un tiers de tour : un ruban d'argile lisse (band_bottom) qui continue celui
    de l'étage du dessous, un escalier dessus, bordé côté vide d'un parapet coiffé de pierre.
    Seuls se voient le mur, son dessous, le parapet, les marches et leurs contremarches (l'intérieur est dans
    le tambour). Les deux bouts sont ouverts : la rampe de l'étage voisin les prolonge."""
    span = TURN * math.tau
    a0 = band_a0(i)
    ri = radius_at(i * H) - 0.14
    sub = 3
    bm = bmesh.new()

    def V(t, rad, z):
        return bm.verts.new(gpt(a0 + t * span, rad, z))

    # Pour chaque marche, sub + 1 colonnes : bas du mur, haut du mur, haut et pied du parapet côté
    # marches, le bord intérieur de la marche et celui du dessous. Le mur, son dessous et le haut du
    # parapet suivent une pente continue (communs aux marches voisines), les marches font des paliers.
    cols = []
    for k in range(STEPS):
        tz = (k + 1) / STEPS * H
        row = []
        for j in range(sub + 1):
            t = (k + j / sub) / STEPS
            o = band_outer(i, t)
            if j == 0 and k > 0:
                prev = cols[k - 1][sub]
                be, po, pt, bi = prev["be"], prev["po"], prev["pt"], prev["bi"]
            else:
                zb = band_bottom(i, t)
                be = [V(t, rr, zz) for rr, zz in round_edge(o, zb)]
                po, pt, bi = V(t, o, ptop(t)), V(t, o - PT, ptop(t)), V(t, ri, zb)
            row.append({"be": be, "po": po, "pt": pt, "pb": V(t, o - PT, tz), "ti": V(t, ri, tz), "bi": bi})
        cols.append(row)

    F = bm.faces.new
    walls, treads, risers = [], [], []
    for k, row in enumerate(cols):
        for j in range(sub):
            p, q = row[j], row[j + 1]
            # Le mur vers l'extérieur, son bord bas arrondi, puis le dessous du ruban.
            edge = [p["po"]] + p["be"] + [p["bi"]]
            edge_q = [q["po"]] + q["be"] + [q["bi"]]
            for a, b in zip(range(len(edge) - 1), range(1, len(edge))):
                walls.append(F((edge[a], edge_q[a], edge_q[b], edge[b])))
            walls.append(F((p["pt"], q["pt"], q["po"], p["po"])))      # le dessus du parapet
            treads.append(F((p["ti"], q["ti"], q["pb"], p["pb"])))     # la marche
            if j == sub - 1 and k < STEPS - 1:
                # Le parapet côté marches descend jusqu'à la marche suivante, plus haute : pas de fente.
                walls.append(F((p["pb"], q["pb"], cols[k + 1][0]["pb"], q["pt"], p["pt"])))
            else:
                walls.append(F((p["pb"], q["pb"], q["pt"], p["pt"])))
        if k > 0:
            e = cols[k - 1][sub]
            risers.append(F((e["ti"], row[0]["ti"], row[0]["pb"], e["pb"])))
    # Le bout du bas, au pied de la tour. Pas de tranche en haut : la rampe de l'étage suivant ou le bout de
    # rampe (fin) la prolonge, et le biseau y creusait une rainure verticale à chaque étage.
    if i == 0:
        c = cols[0][0]
        risers.append(F((c["bi"], c["ti"], c["pb"], c["pt"], c["po"], *c["be"])))
    for f in treads:
        f.material_index = 1
    for f in risers:
        f.material_index = 2
    body = new_object(f"rampe_{i}", bm)
    for name in ("clay", "tread", "riser"):
        body.data.materials.append(M[name])
    bevel(body, 0.03, 2, angle=30.0, harden=False)
    apply_all(body)
    parts = [body]

    # La couronne du parapet, en blocs de pierre blanche.
    rnd = seed(57 + i)
    bm = bmesh.new()
    L = span * (band_outer(i, 0.5) - PT * 0.5)
    n = max(2, round(L / 1.3))
    gap = 0.03 / L
    for s in range(n):
        t0 = s / n + gap * 0.5
        t1 = (s + 1) / n - gap * 0.5
        m = max(3, math.ceil((t1 - t0) * L / 0.2))
        dz = rnd.uniform(-0.01, 0.01)
        samples = []
        for k in range(m + 1):
            t = t0 + (t1 - t0) * k / m
            cr = band_outer(i, t) - PT * 0.5
            z = ptop(t)
            samples.append((a0 + t * span, rounded_rect(cr - PT * 0.5 - CAP_OVER, cr + PT * 0.5 + CAP_OVER,
                                                        z - 0.03, z + CAP_H + dz, 0.04)))
        sweep(bm, samples)
    parts.append(mesh_object(f"couronne_rampe_{i}", bm, M["cap"]))

    # Des briques en relief sur le mur.
    bm = bmesh.new()
    band_bricks(bm, i, rnd)
    if bm.verts:
        soften(bm, 0.03)
        parts.append(mesh_object(f"briques_rampe_{i}", bm, M["relief"]))
    else:
        bm.free()

    # Deux torches sur le parapet : au début et au milieu de l'étage (Tower.torch_points).
    for t in (0.5, 0.04):
        a = a0 + t * span
        cr = band_outer(i, t) - PT * 0.5
        zb = ptop(t) + CAP_H
        p = gpt(a, cr, 0.0)
        parts.append(box("poteau", (p.x, p.y, zb + 0.21), (0.06, 0.06, 0.42), M["wood"]))
        parts.append(box("flamme", (p.x, p.y, zb + 0.485), (0.11, 0.11, 0.13), M["torch"]))
    ob = join(parts, f"rampe_{i}")
    smooth(ob, 40.0)
    ob.location.z = i * H
    return ob


def fin(i, M):
    """Le bout de la rampe quand l'étage i est le dernier : le palier d'arrivée, et le mur et son parapet qui
    s'abaissent et rentrent jusqu'à se fondre dans le dernier tambour et sa couronne. Le dessous du ruban
    reste à plat sous le palier.
    Le jeu ne le pose que sous l'étage en chantier."""
    span = TURN * math.tau
    r = radius_at(i * H)
    ri = r - 0.14
    wp = PT + 2.0 * CAP_OVER
    z_top0 = ptop(1.0) + CAP_H
    samples = []
    N = 10
    for k in range(N + 1):
        u = k / N
        s = u * u * (3.0 - 2.0 * u)
        t = 1.0 + u * FIN_T
        o = band_outer(i, t) + (r - 0.12 - band_outer(i, t)) * min(u * 1.25, 1.0)
        zb = band_bottom(i, 1.0)
        zp = z_top0 + (H + 0.05 - z_top0) * s
        zl = H - 0.01
        pi = max(o - wp, ri + 0.01)   # le parapet s'amincit quand le mur rentre dans le tambour
        edge = round_edge(o, zb, min(ROUND, (o - ri) * 0.5))
        samples.append((band_a0(i) + t * span,
                        [(ri, zb)] + edge[::-1] + [(o, zp), (pi, zp), (pi, zl), (ri, zl)]))
    bm = bmesh.new()
    faces = sweep(bm, samples)
    # Le dessus du parapet comme sa couronne, le palier comme les marches, le reste en argile.
    m = len(samples[0][1])
    for f_i, f in enumerate(faces[:-2]):
        f.material_index = {m - 4: 1, m - 2: 2}.get(f_i % m, 0)
    ob = new_object(f"fin_{i}", bm)
    for name in ("clay", "cap", "tread"):
        ob.data.materials.append(M[name])
    smooth(ob, 40.0)
    ob.location.z = i * H
    return ob


def plinth(M):
    rr = R0 + 1.0
    prof = [(rr, -0.12), (rr, 0.1)]
    for k in range(1, 6):
        phi = math.radians(90.0 * k / 5)
        prof.append((rr - 0.1 + 0.1 * math.cos(phi), 0.1 + 0.1 * math.sin(phi)))
    bm = bmesh.new()
    lathe(bm, prof, 128)
    ob = new_object("socle", bm)
    ob.data.materials.append(M["stone"])
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def beam(name, p0, p1, size, mat):
    """Une pièce de bois entre deux points (coordonnées Blender)."""
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    bpy.ops.mesh.primitive_cube_add(size=1, location=(p0 + p1) * 0.5)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size, size, d.length + size)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    bevel(ob, 0.012, 1)
    apply_all(ob)
    return ob


def pole(name, p0, p1, radius, mat, verts=12):
    """Une perche ronde entre deux points (coordonnées Blender)."""
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=d.length, vertices=verts, location=(p0 + p1) * 0.5)
    ob = bpy.context.active_object
    ob.name = name
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    apply_all(ob)
    return ob


# --- Le sommet en chantier (maquette du désert) ---------------------------------------------------

HOME_A = DOOR_A        # angle (jeu) d'où regarde la vue d'accueil : la porte lui fait face
# Le mur en chantier, comme sur la maquette : il court sur le bord, du fond à gauche jusqu'à l'avant droit (vu
# de l'accueil). Bas au fond à gauche, il monte en marches jusqu'à un sommet au fond à droite, puis redescend
# vers l'avant en un escalier raide, la partie la plus visible.
SITE_ROWS = 11         # rangs de briques au sommet du mur (un étage de haut)
SITE_BASE = 4          # rangs du mur bas ; au-dessus, une marche d'une brique tous les 2 rangs
SITE_TOP_W = 1.5       # largeur du sommet, en briques
SITE_DOWN_W = 0.5      # l'escalier de l'avant : une demi-brique tous les 2 rangs
SITE_HOURS = (11.0, 16.0)   # l'arc, en heures d'horloge vu de l'accueil (6 h : devant ; 16 h = 4 h : avant droit)
BRICK_L, BRICK_H, BRICK_GAP = 0.34, 0.135, 0.02


def clock(h):
    """L'angle (jeu) de l'heure h d'une horloge posée sur la tour, vue de l'accueil : 6 h devant, 3 h à droite."""
    return HOME_A + (h - 6.0) * math.pi / 6.0


def site_wall(k, M):
    """Le mur de l'étage k en chantier (k >= 1), comme sur la maquette : des briques en quinconce sur un arc,
    qui montent en marches bien nettes jusqu'à SITE_ROWS rangs, puis redescendent en escalier vers l'avant.
    Il est toujours au même endroit vu de l'accueil (SITE_HOURS), sur le futur tambour : son bord extérieur au
    rayon de la colonne moins 2 cm et WALL_IN (le jeu le pose en retrait du dernier tambour). Le jeu le pousse pour qu'il ne monte jamais sur la couronne du tambour qui le
    porte (Models.site_wall) : la rampe et son arrivée restent dehors, rien ne se chevauche. Le jeu ne montre
    que les rangs déjà posés (Models.cut, selon l'avancée)."""
    r_out = radius_at(k * H) - 0.02 - WALL_IN
    th = min(0.3, max(0.16, 0.25 * r_out))   # plus mince sur le sommet fin d'une haute tour

    def rm(a):
        """Le milieu du mur à l'angle a."""
        return r_out - th * 0.5

    pitch = BRICK_L + BRICK_GAP
    up = (SITE_ROWS - SITE_BASE + 1) // 2           # marches qui montent
    down = (SITE_ROWS - 1) // 2 * SITE_DOWN_W       # longueur de l'escalier de l'avant
    a0, a1 = clock(SITE_HOURS[0]), clock(SITE_HOURS[1])
    n = max(round((a1 - a0) * rm((a0 + a1) * 0.5) / pitch), math.ceil(up - 1 + SITE_TOP_W + down))
    left = n - (up - 1) - SITE_TOP_W - down         # début de la première marche qui monte
    da = (a1 - a0) / n
    rnd = seed(400 + k)
    bms = [bmesh.new() for _ in range(3)]
    core = bmesh.new()
    for j in range(SITE_ROWS):
        z0 = j * (BRICK_H + BRICK_GAP)
        # Le rang j va de `start` à `end` (en briques) ; les briques en quinconce sont coupées à ces bords, qui
        # tombent sur des demi-briques : le bord de chaque marche est d'aplomb.
        start = 0.0 if j < SITE_BASE else left + (j - SITE_BASE) // 2
        end = n - down + (SITE_ROWS - 1 - j) // 2 * SITE_DOWN_W
        cells = []
        g = math.floor(start - 0.5 * (j % 2)) + 0.5 * (j % 2)
        while g < end - 0.01:
            b0, b1 = max(g, start), min(g + 1.0, end)
            if b1 - b0 > 0.01:
                cells.append((b0, b1))
            g += 1.0
        for b0, b1 in cells:
            a = a0 + (b0 + b1) * 0.5 * da
            if (b1 - b0) * da * rm(a) < BRICK_L * 0.4:
                continue
            w = (b1 - b0) * da * rm(a) - BRICK_GAP
            nrm = Vector((math.cos(a), -math.sin(a), 0.0))
            t = Vector((-math.sin(a), -math.cos(a), 0.0))
            up = Vector((0.0, 0.0, 1.0))
            yaw = math.radians(rnd.uniform(-2.5, 2.5))
            nn = nrm * math.cos(yaw) + t * math.sin(yaw)
            tt = t * math.cos(yaw) - nrm * math.sin(yaw)
            c = nrm * (rm(a) + rnd.uniform(-0.012, 0.012)) + up * (z0 + BRICK_H * 0.5 + rnd.uniform(-0.006, 0.006))
            cx, cy, cz = nn * th, -tt * w, up * BRICK_H
            mtx = Matrix(((cx.x, cy.x, cz.x, c.x), (cx.y, cy.y, cz.y, c.y), (cx.z, cy.z, cz.z, c.z), (0, 0, 0, 1)))
            bmesh.ops.create_cube(bms[rnd.randrange(3)], size=1.0, matrix=mtx)
        # Le mortier, en retrait, qui bouche les joints du rang et celui d'en dessous ; il s'arrête sous le
        # dessus des briques et avant les bouts, pour ne pas se voir sur les marches du mur.
        if cells:
            s0 = a0 + cells[0][0] * da
            s1 = a0 + cells[-1][1] * da
            s0 += 0.05 / rm(s0)
            s1 -= 0.05 / rm(s1)
            m = max(2, math.ceil((s1 - s0) * rm(s0) / 0.25))
            zb = max(z0 - BRICK_GAP - 0.005, 0.0)
            ss = [s0 + (s1 - s0) * q / m for q in range(m + 1)]
            sweep(core, [(x, rounded_rect(rm(x) - th * 0.3, rm(x) + th * 0.3, zb, z0 + BRICK_H - 0.012, 0.0)) for x in ss])
    parts = []
    # Des briques sans biseau : à cette taille, l'ombre cuite suffit, et le mur reste léger (téléphone).
    for q, bm in enumerate(bms):
        parts.append(mesh_object(f"briques_mur_{k}_{q}", bm, M[f"site{q}"]))
    parts.append(mesh_object(f"mortier_{k}", core, M["mortar"]))
    ob = join(parts, f"mur_{k}")
    smooth(ob, 35.0)
    ob.location.z = k * H
    return ob


def scaffold(M):
    """Le chantier du sommet, comme sur la maquette du désert : un échafaudage de perches fines ligaturées, avec
    son plancher et un bloc posé dessus, une croix, et autour des outils, un seau, un bac de mortier et
    une pile de briques. Posé sur le dessus du dernier étage (origine), à gauche vu de l'accueil ; le mur
    de briques (site_wall) est à droite, derrière. Le sommet d'une haute tour est fin (Tower.top_room : 0,52 m
    de rayon à 100 étages) : tout tient dans SITE_R de l'axe, l'échafaudage est étroit et haut."""
    parts = []
    rnd = random.Random(7)
    # Centre de l'échafaudage : à gauche, vu de l'accueil, pour laisser voir les marches du mur derrière.
    ca = HOME_A + 1.7
    cx, cz = math.cos(ca) * 0.14, math.sin(ca) * 0.14
    hw, hd, py = 0.27, 0.25, 1.4   # demi-largeur, demi-profondeur, hauteur du plancher
    corners = [(cx - hw, cz - hd), (cx + hw, cz - hd), (cx + hw, cz + hd), (cx - hw, cz + hd)]
    # Quatre perches fines, un peu de travers, qui dépassent du plancher de hauteurs inégales.
    for (x, z), extra in zip(corners, (0.38, 0.26, 0.42, 0.3)):
        lean = (rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02))
        parts.append(pole("perche", gb(x, -0.02, z), gb(x + lean[0], py + extra, z + lean[1]), 0.03, M["wood"]))
    # Les lisses, à mi-hauteur et sous le plancher, qui dépassent un peu des perches.
    for y in (0.68, py - 0.06):
        for k in range(4):
            x0, z0 = corners[k]
            x1, z1 = corners[(k + 1) % 4]
            ux, uz = (x1 - x0) * 0.06, (z1 - z0) * 0.06
            parts.append(pole("lisse", gb(x0 - ux, y, z0 - uz), gb(x1 + ux, y, z1 + uz), 0.02, M["wood"]))
            # Une ligature de corde à chaque nœud.
            parts.append(pole("corde", gb(x0, y - 0.035, z0), gb(x0, y + 0.035, z0), 0.04, M["rope"], verts=10))
    # Une croix sur la face de devant à gauche, une écharpe sur celle de droite.
    (xa, za), (xb, zb_) = corners[2], corners[3]
    parts.append(pole("croix", gb(xa, 0.05, za), gb(xb, py - 0.1, zb_), 0.017, M["wood"]))
    parts.append(pole("croix", gb(xb, 0.05, zb_), gb(xa, py - 0.1, za), 0.017, M["wood"]))
    (xa, za), (xb, zb_) = corners[1], corners[2]
    parts.append(pole("echarpe", gb(xa, 0.05, za), gb(xb, py - 0.1, zb_), 0.017, M["wood"]))
    # Le plancher : des planches minces, pas tout à fait alignées, et un bloc posé dessus.
    for k in range(4):
        x = cx - hw + 0.08 + k * (2 * hw - 0.16) / 3
        p = box("planche", gb(x + rnd.uniform(-0.01, 0.01), py + 0.02 + rnd.uniform(-0.004, 0.004), cz),
                (0.14, 2 * hd + 0.08, 0.035), M["plank_light"], rot_z=rnd.uniform(-0.035, 0.035))
        bevel(p, 0.008, 1)
        apply_all(p)
        parts.append(p)
    p = box("bloc", gb(cx + 0.05, py + 0.13, cz - 0.03), (0.24, 0.2, 0.18), M["site2"], rot_z=0.3)
    bevel(p, 0.03, 2)
    apply_all(p)
    parts.append(p)

    def at(a, rr, y):
        return Vector(gb(math.cos(a) * rr, y, math.sin(a) * rr))

    # Une pile de briques sur une palette, à droite devant : deux briques par rang, croisées d'un rang à l'autre.
    pa = HOME_A - 0.55
    pr = 0.3
    pal = box("palette", at(pa, pr, 0.05), (0.4, 0.4, 0.09), M["plank_light"], rot_z=-pa)
    bevel(pal, 0.012, 1)
    apply_all(pal)
    parts.append(pal)
    rnd = random.Random(9)
    c = at(pa, pr, 0.0)
    n = Vector((math.cos(pa), -math.sin(pa), 0.0))
    t = Vector((-math.sin(pa), -math.cos(pa), 0.0))
    for layer in range(3):
        for sd in (-1.0, 1.0):
            if layer == 2 and sd > 0:
                continue
            if layer % 2:
                pos, size = c + t * sd * 0.085, (0.34, 0.16, 0.13)
            else:
                pos, size = c + n * sd * 0.085, (0.16, 0.34, 0.13)
            b = box("brique", (pos.x, pos.y, 0.17 + layer * 0.14), size, M[f"site{rnd.randrange(3)}"],
                    rot_z=-pa + rnd.uniform(-0.06, 0.06))
            bevel(b, 0.015, 1)
            apply_all(b)
            parts.append(b)
    # Deux briques par terre, au pied du mur.
    for k in range(2):
        a = HOME_A + math.pi + 0.35 + k * 0.4
        b = box("brique", at(a, 0.16 + 0.05 * k, 0.065), (0.34, 0.16, 0.13), M[f"site{k % 3}"],
                rot_z=rnd.uniform(0, math.pi))
        bevel(b, 0.015, 1)
        apply_all(b)
        parts.append(b)
    # Un seau, un marteau et une truelle, devant. Plus de bac de mortier : il ne tient plus sur un sommet fin.
    sa = HOME_A + 0.75
    sp = at(sa, 0.34, 0.0)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.1, depth=0.2, vertices=16, location=(sp.x, sp.y, 0.1))
    seau = bpy.context.active_object
    seau.data.materials.append(M["wood"])
    bm = bmesh.new()
    bm.from_mesh(seau.data)
    for v in bm.verts:
        if v.co.z > 0:
            v.co.x *= 1.15
            v.co.y *= 1.15
    bm.to_mesh(seau.data)
    bm.free()
    bevel(seau, 0.018, 2)
    apply_all(seau)
    parts.append(seau)
    ha = HOME_A + 0.2
    hp = at(ha, 0.3, 0.03)
    parts.append(beam("manche", (hp.x - 0.12, hp.y, 0.03), (hp.x + 0.12, hp.y + 0.04, 0.03), 0.03, M["wood"]))
    head = box("tete", (hp.x + 0.14, hp.y + 0.04, 0.04), (0.05, 0.12, 0.05), M["iron"], rot_z=0.15)
    parts.append(head)
    ta = HOME_A - 0.15
    tp = at(ta, 0.16, 0.012)
    parts.append(box("truelle", (tp.x, tp.y, 0.012), (0.14, 0.09, 0.02), M["iron"], rot_z=0.7))
    parts.append(beam("manche", (tp.x + 0.05, tp.y - 0.05, 0.03), (tp.x + 0.13, tp.y - 0.12, 0.04), 0.03, M["wood"]))
    ob = join(parts, "chantier", origin=(0, 0, 0))
    smooth(ob, 35.0)
    return ob


def floor_piece(i, M, name):
    """L'étage i de la colonne en cours, tambour et rampe en un objet."""
    return join([drum(i, M), band(i, M)], name)


def tower(M):
    """La tour en pièces : le chantier du sommet ; la base (l'étage 0, avec sa porte) et le bout de sa rampe ;
    puis, à chaque rayon level_r(k), un étage cuit comme l'étage 2 d'une colonne, le bout de sa rampe et le
    mur en chantier posé dessus. Chaque pièce est cuite entourée de ses voisins de colonne (pour les ombres
    douces), qui ne sont pas exportés ; le bout de rampe et le mur, sans rien au-dessus, comme dans le jeu."""
    keep = []

    def cook(ob, size, around):
        for o in bpy.data.objects:
            if o.name != "sol":
                o.hide_render = o is not ob and o not in around
        bake(ob, size)
        keep.append(ob)

    def drop(obs):
        for o in obs:
            bpy.data.objects.remove(o, do_unlink=True)

    # Le chantier est construit à l'origine, au pied de la tour : on le cuit seul sur le sol.
    cook(scaffold(M), TEX // 2, [])
    COLUMN[0] = R0
    base = floor_piece(0, M, "base")
    above = floor_piece(1, M, "dessus")
    cook(base, TEX, [above])
    end = fin(0, M)
    end.name = "base_fin"
    cook(end, TEX // 4, [base])
    drop([above])
    for k in range(LEVELS + 1):
        COLUMN[0] = level_r(k)
        below = floor_piece(1, M, "dessous")
        piece = floor_piece(2, M, f"niveau_{k}")
        above = floor_piece(3, M, "dessus")
        cook(piece, TEX // 2 if COLUMN[0] < FLOORS_SMALL_R else TEX, [below, above])
        end = fin(2, M)
        end.name = f"niveau_{k}_fin"
        cook(end, TEX // 4, [below, piece])
        wall = site_wall(3, M)
        wall.name = f"mur_{k}"
        cook(wall, TEX // 2, [below, piece])
        drop([below, above])
    for ob in keep:
        ob.hide_render = False
    export(keep, "tower")


def main():
    reset()
    M = materials()
    if ONLY in ("", "house"):
        house(M)
    if ONLY == "":
        reset()
        M = materials()
    if ONLY in ("", "tower"):
        tower(M)


if __name__ == "__main__":
    main()
