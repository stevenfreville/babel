"""Modèles 3D de la cité, d'après la planche art/styles/c-ile-nuages-planche.jpg.

Construit la maison et les étages de la tour, cuit l'occlusion ambiante (les ombres douces dans les
creux, l'aspect « maquette en argile ») dans une texture par objet, puis exporte en glb dans game/models/.
Les fenêtres et les portes gardent une marque dans la couleur de sommet (alpha sous 0,5) : le jeu les
allume la nuit, comme pour les bâtiments faits en code.

Lancer :
  blender -b --factory-startup -P tools/blender/models.py -- [--only house|tower] [--floors 8] [--samples 96] [--tex 1024]
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def arg(name, default):
    if name in ARGS:
        return type(default)(ARGS[ARGS.index(name) + 1])
    return default


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "models")
BAKE_DIR = os.path.join(ROOT, "tools", "blender", "bakes")
ONLY = arg("--only", "")
# Au-delà de 8 étages, la tour est une colonne : le jeu réutilise les trois derniers (Models.tower_body).
FLOORS = arg("--floors", 11)
SAMPLES = arg("--samples", 96)
TEX = arg("--tex", 1024)

# La tour : mêmes nombres que game/scripts/tower.gd.
# Comme sur la planche : un vrai cône sur les sept premiers étages (le septième fait 40 % du premier),
# puis une colonne qui ne s'affine plus.
H = 2.0
R0 = 5.0
R_END = 1.65
SLOPE = 0.53       # rayon perdu à chaque étage, sur le cône
SOFT = 0.8         # en étages : la douceur du passage du cône à la colonne
TURN = 1.0 / 3.0   # tours de rampe par étage
A0 = math.pi * 0.5
STEPS = 18         # marches par étage
FLOORS_SMALL_R = 2.6   # sous ce rayon, un étage se contente d'une texture deux fois plus petite

# Ordre d'allumage la nuit, comme Geo.lamp : 0 s'allume en premier.
LAMPS = {"window": 0.35, "door": 0.6, "torch": 0.02}


def radius_at(y):
    """Un cône (SLOPE de rayon en moins par étage) qui se pose en douceur sur la colonne de rayon R_END."""
    n = (R0 - R_END) / SLOPE
    return R_END + SLOPE * SOFT * math.log1p(math.exp((n - y / H) / SOFT))


def ramp_w(y):
    """Largeur de la rampe : presque la même en haut qu'en bas, comme sur la planche (Tower.ramp_width)."""
    return 0.95 + 0.04 * radius_at(y)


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
        "clay": material("clay", "#d6a476", grain=0.05),
        "ledge": material("ledge", "#dcb488", grain=0.04),
        "roof": material("roof", "#d4a97c", grain=0.07, scale=6.0),
        "brick": material("brick", "", grain=0.04, bricks=("#d4a272", "#c69465", "#dfba8c")),
        "tread": material("tread", "#d9ae80", grain=0.05, scale=5.0),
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
    if "ledge" in names:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        uv = bm.loops.layers.uv.active
        caps = [f for f in bm.faces if names[f.material_index] == "ledge" and f.normal.z > 0.9]
        if caps:
            pts = [l[uv].uv.copy() for f in caps for l in f.loops]
            c = sum(pts, pts[0] * 0) / len(pts)
            for f in caps:
                for l in f.loops:
                    l[uv].uv = c + (l[uv].uv - c) * 0.3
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


# --- La tour : un étage = un tambour d'argile et sa portion de rampe en briques -------------------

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


def drum(i, M):
    r = radius_at(i * H)
    r_next = radius_at((i + 1) * H)
    b = min(0.2, max(0.06, (r - r_next) * 0.5))
    # Un mur à peine bombé, un bord rond, et un tour pas tout à fait régulier : de l'argile.
    prof = [(r, -0.12), (r * 1.008, H * 0.3), (r * 1.014, H * 0.55), (r * 1.006, H - b - 0.1), (r, H - b)]
    for k in range(1, 7):
        phi = math.radians(90.0 * k / 6)
        prof.append((r - b + b * math.cos(phi), H - b + b * math.sin(phi)))
    bm = bmesh.new()
    lathe(bm, prof, 128, mat_top=1,
          wobble=lambda th: 0.010 * math.sin(3 * th + i * 1.7) + 0.006 * math.sin(7 * th + i * 0.9))
    ob = new_object(f"tambour_{i}", bm)
    ob.data.materials.append(M["clay"])
    ob.data.materials.append(M["ledge"])
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.location.z = i * H
    # La porte en bas, face à la vue d'accueil ; plus haut, deux petites fenêtres là où les rampes
    # ne cachent pas le milieu du mur (de a0 + 225° à a0 + 360°).
    a0 = A0 + i * TURN * math.tau
    if i == 0:
        a = 0.95
        # Aussi grande que sur la planche : un peu plus de la moitié de la hauteur de l'étage.
        p = gpt(a, r, 0.33)
        cutter = box("c", (p.x, p.y, p.z), (0.7, 0.75, 0.95), M["door"], rot_z=-a)
        bpy.ops.mesh.primitive_cylinder_add(radius=0.375, depth=0.7, vertices=24, location=(p.x, p.y, 0.8),
                                            rotation=(0, math.pi * 0.5, -a))
        arc = bpy.context.active_object
        arc.data.materials.append(M["door"])
        # Deux coupes l'une après l'autre : réunis en un seul objet qui se chevauche, le booléen
        # ne creusait rien (la tour n'avait pas de porte).
        cut(ob, cutter)
        cut(ob, arc)
    else:
        for deg in ((260.0, 320.0) if i % 2 == 1 else ()):
            a = a0 + math.radians(deg)
            p = gpt(a, r, i * H + H * 0.5)
            cut(ob, box("c", (p.x, p.y, p.z), (0.5, 0.2, 0.32), M["window"], rot_z=-a))
    return ob


def band(i, M):
    """La rampe de l'étage i : un mur de briques continu sur un tiers de tour, haut d'un étage,
    dont le dessus est un escalier. Seuls se voient le mur extérieur, les marches et leurs contremarches
    (l'intérieur est dans le tambour, le dessous n'est jamais vu)."""
    r = radius_at(i * H)
    span = TURN * math.tau
    a0 = A0 + i * span
    ri = r - 0.14
    sub = 3
    bm = bmesh.new()

    def at(t, rad, z):
        return bm.verts.new(gpt(a0 + t * span, rad, z))

    def outer(t):
        y = (i + t) * H
        return radius_at(y) + ramp_w(y)

    def bottom(t):
        return max(t * H - H, -0.12) if i == 0 else t * H - 1.3 * H

    prev_top = None   # (extérieur, intérieur) du haut de la marche précédente, à la fin de celle-ci
    for k in range(STEPS):
        top = (k + 1) / STEPS * H
        cols = []
        for j in range(sub + 1):
            t = (k + j / sub) / STEPS
            cols.append({"bo": at(t, outer(t), bottom(t)), "to": at(t, outer(t), top), "ti": at(t, ri, top)})
        if prev_top is not None:
            # Le bas est commun avec la marche précédente.
            bm.verts.remove(cols[0]["bo"])
            cols[0]["bo"] = prev_top[2]
            # Contremarche : du dessus de la marche précédente au dessus de celle-ci.
            bm.faces.new((prev_top[1], cols[0]["ti"], cols[0]["to"], prev_top[0]))
        for j in range(sub):
            p, q = cols[j], cols[j + 1]
            # Sens des sommets choisi pour que les faces regardent vers l'extérieur et vers le haut.
            if j == 0 and prev_top is not None:
                bm.faces.new((prev_top[0], p["to"], q["to"], q["bo"], p["bo"]))
            else:
                bm.faces.new((p["to"], q["to"], q["bo"], p["bo"]))
            bm.faces.new((p["ti"], q["ti"], q["to"], p["to"]))
        last = cols[-1]
        prev_top = (last["to"], last["ti"], last["bo"])
    # Le bout de la rampe, visible seulement au sommet de la tour.
    t = 1.0
    bi = at(t, ri, bottom(t))
    bm.faces.new((bi, prev_top[2], prev_top[0], prev_top[1]))
    ob = new_object(f"rampe_{i}", bm)
    ob.data.materials.append(M["brick"])
    ob.data.materials.append(M["tread"])
    ob.location.z = i * H
    bevel(ob, 0.035, 2, angle=30.0, harden=False)
    apply_all(ob)
    for p in ob.data.polygons:
        p.material_index = 1 if p.normal.z > 0.7 else 0
    # Une torche sur le bord de la rampe, au milieu de l'étage.
    t = 0.5
    a = a0 + t * span
    ro = radius_at((i + t) * H) + ramp_w((i + t) * H) - 0.12
    top = (int(t * STEPS) + 1) / STEPS * H
    pole = gpt(a, ro, i * H + top + 0.2)
    post = box("poteau", (pole.x, pole.y, pole.z), (0.07, 0.07, 0.4), M["wood"])
    flame = box("flamme", (pole.x, pole.y, pole.z + 0.25), (0.13, 0.13, 0.14), M["torch"])
    for o in (post, flame):
        o.location.z -= i * H
        o.data.transform(o.matrix_basis)
        o.matrix_basis.identity()
        o.location.z = i * H
    return join([ob, post, flame], f"rampe_{i}")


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


def scaffold(M):
    """Le chantier du sommet, comme sur la planche : une tour d'échafaudage en bois avec son palier et
    son échelle, une petite cabane blanchie et une caisse. Posé sur le dessus du dernier étage (origine)."""
    M["white"] = material("white", "#e8decb", grain=0.04)
    parts = []
    cx, cz = -0.45, -0.35      # centre de l'échafaudage, en coordonnées du jeu
    hw, hd, ht = 0.7, 0.6, 2.1
    corners = [(cx - hw, cz - hd), (cx + hw, cz - hd), (cx + hw, cz + hd), (cx - hw, cz + hd)]
    for k, (x, z) in enumerate(corners):
        parts.append(beam("poteau", gb(x, -0.05, z), gb(x, ht, z), 0.09, M["wood"]))
    for y in (1.05, ht - 0.05):
        for k in range(4):
            x0, z0 = corners[k]
            x1, z1 = corners[(k + 1) % 4]
            parts.append(beam("traverse", gb(x0, y, z0), gb(x1, y, z1), 0.07, M["wood"]))
    # Croisillons sur deux faces.
    for (x0, z0), (x1, z1) in ((corners[0], corners[1]), (corners[1], corners[2])):
        parts.append(beam("croix", gb(x0, 0.05, z0), gb(x1, 1.0, z1), 0.05, M["wood"]))
    # Palier en planches à mi-hauteur.
    for k in range(6):
        x = cx - hw + 0.12 + k * (2 * hw - 0.24) / 5
        p = box("planche", gb(x, 1.1, cz), (0.2, 2 * hd + 0.1, 0.05), M["wood"])
        bevel(p, 0.01, 1)
        apply_all(p)
        parts.append(p)
    # Échelle posée contre le palier.
    lx = cx + hw + 0.05
    for dz in (-0.2, 0.2):
        parts.append(beam("montant", gb(lx + 0.55, 0.0, cz + dz), gb(lx, 1.15, cz + dz), 0.045, M["wood"]))
    for k in range(5):
        t = (k + 0.6) / 5.6
        x = lx + 0.55 * (1 - t)
        y = 1.15 * t
        parts.append(beam("barreau", gb(x, y, cz - 0.2), gb(x, y, cz + 0.2), 0.035, M["wood"]))
    # Petite cabane blanchie, avec sa porte sombre, et une caisse.
    hut = box("cabane", gb(0.75, 0.25, 0.35), (0.6, 0.55, 0.62), M["white"])
    bevel(hut, 0.06, 3)
    apply_all(hut)
    cut(hut, box("c", gb(0.75, 0.2, 0.35 + 0.3), (0.22, 0.2, 0.36), M["window"]))
    parts.append(hut)
    crate = box("caisse", gb(0.2, 0.18, 0.75), (0.38, 0.36, 0.36), M["wood"], rot_z=0.4)
    bevel(crate, 0.025, 2)
    apply_all(crate)
    parts.append(crate)
    ob = join(parts, "chantier", origin=(0, 0, 0))
    smooth(ob, 35.0)
    return ob


def tower(M):
    obs = [scaffold(M)]
    for i in range(FLOORS):
        d = drum(i, M)
        b = band(i, M)
        smooth(b, 30.0)
        loc = d.location.z
        # Un étage = un objet : le tambour et sa rampe ensemble.
        b.location.z = loc
        fl = join([d, b], f"etage_{i}")
        obs.append(fl)
    for k, ob in enumerate(obs):
        small = ob.name == "chantier" or radius_at((k - 1) * H) < FLOORS_SMALL_R
        bake(ob, TEX // 2 if small else TEX)
    export(obs, "tower")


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
