"""La carrière de marbre creusée dans le sable : une fosse en gradins, une grue de bois au bord.

Le jeu découpe le sable à l'ouverture de la fosse (Desert.inner_mesh, KingdomView.PIT_HALF = OPEN ici) :
tout ce qui est sous le sol se voit par ce trou. Les ombres douces (occlusion, et plus sombre vers le fond)
sont cuites dans la texture, comme pour la tour (models.py, dont on reprend les outils).

Repère : l'origine au sol, au centre de la fosse. La grue se dresse sur le bord +X (Blender et jeu) : le jeu
tourne le modèle pour qu'elle regarde la cour de la carrière, où s'empilent les blocs.

Nœuds exportés : fosse (tout), fosse_creusee (sans la grue : le chantier), et pour la grue animée
fosse_fixe (la fosse et le mât) plus grue_fleche, grue_corde, grue_bloc (KingdomView.CRANE_*).

Lancer :
  blender -b --factory-startup -P tools/blender/carriere.py -- [--samples 96] [--tex 1024]
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import models as T  # noqa: E402  (les outils de models.py : boîtes, biseaux, cuisson, export)

# Les mesures de la fosse, en mètres. OPEN : demi-côté de l'ouverture, le même que KingdomView.PIT_HALF.
# Le cœur de la carrière fait deux cases de 2,5 m : la fosse laisse un rebord de 0,3 m tout autour.
OPEN = 2.2
STEP_H = 0.9        # hauteur d'un gradin
LEDGE = 0.6         # largeur d'une marche de gradin
STEPS = 2           # gradins jusqu'au fond
DEPTH = STEP_H * STEPS
WALL_OUT = 0.02     # les parois passent juste sous le bord du sable : pas de fente entre les deux


def _marble(nt, base, vein, earth=None):
    """Le marbre de l'icône : blanc cassé, de longues veines grises douces (un bruit dont on garde la crête).
    earth : le haut des parois prend la couleur de la terre sableuse, sur une bande au bord irrégulier, pour
    qu'on lise la fosse creusée dans le sol."""
    n = nt.nodes
    l = nt.links
    tc = n.new("ShaderNodeTexCoord")
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.9
    noise.inputs["Detail"].default_value = 3.0
    noise.inputs["Distortion"].default_value = 1.8
    l.new(tc.outputs["Object"], noise.inputs["Vector"])
    off = n.new("ShaderNodeMath")
    off.operation = "SUBTRACT"
    l.new(noise.outputs["Fac"], off.inputs[0])
    off.inputs[1].default_value = 0.5
    ab = n.new("ShaderNodeMath")
    ab.operation = "ABSOLUTE"
    l.new(off.outputs[0], ab.inputs[0])
    ridge = n.new("ShaderNodeMapRange")
    l.new(ab.outputs[0], ridge.inputs["Value"])
    ridge.inputs["From Min"].default_value = 0.0
    ridge.inputs["From Max"].default_value = 0.035
    ridge.inputs["To Min"].default_value = 0.55
    ridge.inputs["To Max"].default_value = 0.0
    mix = n.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    l.new(ridge.outputs["Result"], mix.inputs["Factor"])
    mix.inputs["A"].default_value = T.lin(base)
    mix.inputs["B"].default_value = T.lin(vein)
    col = mix.outputs["Result"]
    if earth:
        sep = n.new("ShaderNodeSeparateXYZ")
        l.new(tc.outputs["Object"], sep.inputs[0])
        wob = n.new("ShaderNodeTexNoise")
        wob.inputs["Scale"].default_value = 2.2
        wob.inputs["Detail"].default_value = 2.0
        l.new(tc.outputs["Object"], wob.inputs["Vector"])
        wz = n.new("ShaderNodeMath")
        wz.operation = "MULTIPLY_ADD"
        l.new(wob.outputs["Fac"], wz.inputs[0])
        wz.inputs[1].default_value = 0.22
        l.new(sep.outputs["Z"], wz.inputs[2])
        band = n.new("ShaderNodeMapRange")
        l.new(wz.outputs[0], band.inputs["Value"])
        band.inputs["From Min"].default_value = -0.4
        band.inputs["From Max"].default_value = -0.31
        band.inputs["To Min"].default_value = 0.0
        band.inputs["To Max"].default_value = 1.0
        m2 = n.new("ShaderNodeMix")
        m2.data_type = "RGBA"
        l.new(band.outputs["Result"], m2.inputs["Factor"])
        l.new(col, m2.inputs["A"])
        m2.inputs["B"].default_value = T.lin(earth)
        col = m2.outputs["Result"]
    return col


def pit_material(name, hex_color, marble=None, grain=0.04, scale=3.0, ao_dist=1.8, ao_min=0.35):
    """Comme models.material, mais pour ce qui est sous le sol : pas de terre au pied (tout y serait), et plus
    sombre à mesure qu'on descend, pour que la fosse se lise profonde."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    n = nt.nodes
    l = nt.links
    n.clear()
    out = n.new("ShaderNodeOutputMaterial")
    if marble:
        col = _marble(nt, *marble)
    else:
        rgb = n.new("ShaderNodeRGB")
        rgb.outputs[0].default_value = T.lin(hex_color)
        col = rgb.outputs[0]
    col = T._grain(nt, col, grain, scale)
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
    pos = n.new("ShaderNodeSeparateXYZ")
    l.new(geo.outputs["Position"], pos.inputs[0])
    deep = n.new("ShaderNodeMapRange")
    l.new(pos.outputs["Z"], deep.inputs["Value"])
    deep.inputs["From Min"].default_value = -DEPTH
    deep.inputs["From Max"].default_value = 0.0
    deep.inputs["To Min"].default_value = 0.55
    deep.inputs["To Max"].default_value = 1.0
    f2 = n.new("ShaderNodeMath")
    f2.operation = "MULTIPLY"
    l.new(f.outputs[0], f2.inputs[0])
    l.new(deep.outputs["Result"], f2.inputs[1])
    mul = n.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    l.new(col, mul.inputs[0])
    l.new(f2.outputs[0], mul.inputs[1])
    l.new(mul.outputs["Vector"], emit.inputs["Color"])
    l.new(emit.outputs["Emission"], out.inputs["Surface"])
    return m


def materials():
    M = T.materials()
    M.update({
        "face": pit_material("face", "", marble=("#ebe4d8", "#b9b0a6", "#c9ad83"), grain=0.05),
        "terrace": pit_material("terrace", "", marble=("#e2d6c2", "#bdb2a3"), grain=0.07, scale=5.0),
        "marble": pit_material("marble", "", marble=("#efe9de", "#bcb4aa"), ao_dist=0.6, ao_min=0.45),
        "marble2": pit_material("marble2", "", marble=("#e6ddcd", "#b8ae9f"), ao_dist=0.6, ao_min=0.45),
    })
    return M


def ground():
    """Le sol de la cuisson, troué comme le sable du jeu : il assombrit le pied du rebord sans couvrir la fosse."""
    sol = bpy.data.objects.get("sol")
    if sol:
        bpy.data.objects.remove(sol, do_unlink=True)
    bm = bmesh.new()
    big = 30.0
    o = [bm.verts.new((x, y, 0.0)) for x, y in ((-big, -big), (big, -big), (big, big), (-big, big))]
    i = [bm.verts.new((x, y, 0.0)) for x, y in ((-OPEN, -OPEN), (OPEN, -OPEN), (OPEN, OPEN), (-OPEN, OPEN))]
    for k in range(4):
        bm.faces.new((o[k], o[(k + 1) % 4], i[(k + 1) % 4], i[k]))
    T.new_object("sol", bm)


def pit(M):
    """Le creux : un bloc de terre d'où l'on retire les gradins, puis on ne garde que l'intérieur."""
    half = OPEN + WALL_OUT
    solid = T.box("fosse", (0, 0, -(DEPTH + 0.4) * 0.5), (half * 2 + 1.0, half * 2 + 1.0, DEPTH + 0.4), M["face"])
    solid.data.materials.append(M["terrace"])
    for k in range(STEPS):
        h = half - k * LEDGE
        top = -k * STEP_H
        T.cut(solid, T.box("c_gradin", (0, 0, top - STEP_H + 1.0), (h * 2, h * 2, 2.0), M["face"]))
    # Les dessus (marches et fond) prennent la matière des marches, les parois celle des blocs.
    for p in solid.data.polygons:
        p.material_index = 1 if p.normal.z > 0.5 else 0
    T.bevel(solid, 0.05, 3, angle=50.0)
    T.apply_all(solid)
    # On ne garde que ce qui se voit par l'ouverture : ni le dessus (sous le sable), ni les flancs du bloc.
    bm = bmesh.new()
    bm.from_mesh(solid.data)
    gone = []
    for f in bm.faces:
        c = solid.matrix_world @ f.calc_center_median()   # l'objet est posé à mi-profondeur
        if c.z > -0.03 and f.normal.z > 0.3:
            gone.append(f)
        elif abs(c.x) > half + 0.2 or abs(c.y) > half + 0.2:
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(solid.data)
    bm.free()
    return solid


def block(M, name, center, size, rot=0.0, mat="marble"):
    b = T.box(name, center, size, M[mat], rot_z=rot)
    T.bevel(b, 0.05, 3)
    T.apply_all(b)
    return b


def ladder(M, p0, p1, width=0.42):
    """Une échelle de bois de p0 (pied) à p1 (haut), à plat contre la paroi."""
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    side = d.cross(Vector((0, 0, 1)))
    side = side.normalized() * width * 0.5 if side.length > 1e-4 else Vector((width * 0.5, 0, 0))
    parts = [T.beam("montant", p0 + side, p1 + side, 0.06, M["wood"]), T.beam("montant", p0 - side, p1 - side, 0.06, M["wood"])]
    rungs = int(d.length / 0.3)
    for k in range(1, rungs):
        c = p0 + d * (k / rungs)
        parts.append(T.beam("barreau", c + side * 0.9, c - side * 0.9, 0.045, M["plank_light"]))
    return parts


def crane(M):
    """La grue de carrière (une chèvre à flèche) : un mât sur le bord +X tenu par deux jambes le long du
    rebord, une flèche qui part du bas du mât et monte en biais au-dessus de la fosse, le câble qui la retient
    au haut du mât, et la corde qui lève un bloc à mi-profondeur. Une lanterne au mât pour la nuit.
    Flèche en biais et mât plus haut qu'elle : la silhouette ne doit jamais rappeler une potence."""
    parts = []
    x = OPEN + 0.09   # le mât, juste au bord : sa face touche la paroi
    top = 3.3
    parts.append(T.beam("mat", (x, 0, 0.0), (x, 0, top), 0.2, M["wood"]))
    parts.append(T.box("chapeau", (x, 0, top + 0.06), (0.28, 0.28, 0.1), M["wood"]))
    for s in (-1, 1):
        parts.append(T.beam("jambe", (x, s * 0.95, 0.04), (x, 0, 1.15), 0.13, M["wood"]))
        parts.append(T.box("pied", (x, s * 0.95, 0.06), (0.24, 0.24, 0.14), M["stone"]))
    foot = Vector((x - 0.12, 0.0, 0.55))
    tip = Vector((0.15, 0.0, 2.45))
    parts.append(T.beam("fleche", foot, tip, 0.17, M["wood"]))
    parts.append(T.pole("hauban", (x - 0.08, 0, top - 0.05), tip + Vector((0.05, 0, 0.06)), 0.03, M["rope"], verts=6))
    parts.append(T.pole("poulie", tip + Vector((0, -0.11, 0.0)), tip + Vector((0, 0.11, 0.0)), 0.13, M["iron"]))
    # Le bloc levé, la corde droite de la poulie à un crochet sur son dessus.
    size = Vector((0.74, 0.6, 0.56))
    c = Vector((tip.x, 0.0, -0.85))
    parts.append(block(M, "bloc_leve", tuple(c), tuple(size), 0.25, "marble2"))
    parts.append(T.pole("corde", tip + Vector((-0.12, 0, -0.05)), (c.x, 0, c.z + size.z * 0.5 + 0.12), 0.035, M["rope"], verts=8))
    parts.append(T.box("crochet", (c.x, 0, c.z + size.z * 0.5 + 0.06), (0.16, 0.16, 0.12), M["iron"]))
    # La lanterne, accrochée au mât côté fosse : elle s'allume la nuit.
    lx = x - 0.22
    parts.append(T.beam("crochet_l", (x - 0.1, 0, 2.15), (lx, 0, 2.15), 0.04, M["iron"]))
    parts.append(T.box("lanterne_toit", (lx, 0, 2.06), (0.2, 0.2, 0.06), M["iron"]))
    parts.append(T.box("lanterne", (lx, 0, 1.93), (0.15, 0.15, 0.2), M["torch"]))
    parts.append(T.box("lanterne_pied", (lx, 0, 1.81), (0.18, 0.18, 0.04), M["iron"]))
    return parts


def build(M):
    parts = [pit(M)]
    crane_parts = crane(M)
    parts += crane_parts
    floor = -DEPTH
    l1 = -STEP_H
    inner = OPEN - LEDGE   # la paroi du second gradin
    # Les échelles, du côté opposé à la grue : du fond à la marche, puis de la marche au rebord.
    parts += ladder(M, (-inner + 0.32, -0.55, floor), (-inner + 0.04, -0.55, l1 + 0.12))
    parts += ladder(M, (-OPEN + 0.32, 0.6, l1), (-OPEN + 0.04, 0.6, 0.16))
    # Les blocs déjà taillés : un gros au fond, un petit à côté, un sur la marche.
    parts.append(block(M, "bloc", (0.55, -0.85, floor + 0.32), (0.95, 0.7, 0.64), 0.12))
    parts.append(block(M, "bloc", (-0.55, 0.85, floor + 0.22), (0.55, 0.48, 0.44), -0.3, "marble2"))
    parts.append(block(M, "bloc", (0.6, OPEN - LEDGE * 0.5, l1 + 0.22), (0.62, 0.42, 0.44), 0.05))
    # Les pièces qui bougent dans le jeu (KingdomView.CRANE_*) : la flèche tourne autour du mât avec son hauban
    # et sa poulie, la corde s'allonge, le bloc et son crochet descendent au fond de la fosse.
    moving = {"fleche": "fleche", "hauban": "fleche", "poulie": "fleche", "corde": "corde",
              "bloc_leve": "bloc", "crochet": "bloc"}
    for o in crane_parts:
        idx = list(range(len(o.data.vertices)))
        o.vertex_groups.new(name="grue").add(idx, 1.0, "REPLACE")
        part = moving.get(o.name.split(".")[0])
        if part:
            o.vertex_groups.new(name=part).add(idx, 1.0, "REPLACE")
    ob = T.join(parts, "fosse", origin=(0, 0, 0))
    T.smooth(ob)
    T.bake(ob, T.TEX)
    # La fosse seule, sans la grue ni le bloc qu'elle lève : le chantier à l'étape des murs (on a creusé,
    # la grue n'est pas encore montée). Même texture : on retire les faces de la grue d'une copie.
    dug = variant(ob, "fosse_creusee", drop=("grue",))
    # La grue animée : la fosse avec le mât (fixe), puis chaque pièce qui bouge à part, même origine.
    fixed = variant(ob, "fosse_fixe", drop=("fleche", "corde", "bloc"))
    parts = [variant(ob, "grue_" + g, keep=g) for g in ("fleche", "corde", "bloc")]
    out = [ob, dug, fixed] + parts
    for o in out:
        o.vertex_groups.clear()
    T.export(out, "carriere-fosse")
    for o in out[1:]:
        o.hide_render = True


def variant(ob, name, drop=(), keep=""):
    """Une copie de la fosse cuite (même texture) sans les sommets des groupes drop, ou avec ceux de keep seuls."""
    v = ob.copy()
    v.data = ob.data.copy()
    v.name = name
    bpy.context.scene.collection.objects.link(v)
    bm = bmesh.new()
    bm.from_mesh(v.data)
    deform = bm.verts.layers.deform.verify()
    if keep:
        gi = v.vertex_groups[keep].index
        gone = [x for x in bm.verts if gi not in x[deform]]
    else:
        ids = [v.vertex_groups[g].index for g in drop]
        gone = [x for x in bm.verts if any(i in x[deform] for i in ids)]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(v.data)
    bm.free()
    return v


def preview(path, yaw_deg=35.0):
    """Une image de contrôle : la fosse cuite dans son sable troué, vue d'en haut comme dans le jeu (40°)."""
    sc = bpy.context.scene
    sol = bpy.data.objects["sol"]
    sand = bpy.data.materials.new("sable")
    sand.diffuse_color = T.lin("#ecdcc0")
    sol.data.materials.clear()
    sol.data.materials.append(sand)
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 900
    sc.render.resolution_y = 900
    cam = bpy.data.cameras.new("cam")
    cam.lens = 50
    co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co)
    pitch = math.radians(40.0)
    yaw = math.radians(yaw_deg)
    dist = 15.0
    co.location = (math.cos(yaw) * math.cos(pitch) * dist, math.sin(yaw) * math.cos(pitch) * dist, math.sin(pitch) * dist + 0.3)
    d = Vector((0, 0, 0.3)) - co.location
    co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    T.reset()
    ground()
    M = materials()
    build(M)
    shot = T.arg("--preview", "")
    if shot:
        for k, yaw in enumerate((-90.0, -30.0, 30.0)):
            preview(shot.replace(".png", "-%d.png" % k), yaw)


if __name__ == "__main__":
    main()
