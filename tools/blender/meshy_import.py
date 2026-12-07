"""Prépare pour le jeu un modèle fait par Meshy (art/ia-3d/meshy/<nom>.glb, voir tools/meshy.mjs).

Le modèle est remis à l'échelle du jeu et posé au sol, allégé, recoloré pour retrouver la teinte de la
planche (Meshy tire vers le rose), puis cuit comme ceux de models.py : ombres douces dans les creux, dessus
plus clair, pied des murs terreux. Les creux ouverts vers le dehors (fenêtres, portes, bouche du four)
gardent une marque dans la couleur de sommet : le jeu les allume la nuit. Sortie : game/models/<nom>.glb,
un seul objet nommé <nom> (tirets changés en _).

Lancer :
  blender -b --factory-startup -P tools/blender/meshy_import.py -- --name maison [--fit 1.8] [--rot 0]
      [--tris 4000] [--tex 1024] [--samples 64] [--clay "#d6a476"] [--tint 1] [--reach 0.35] [--sink 0.06]
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.append(os.path.dirname(__file__))
import models as mdl  # noqa: E402  (les mêmes réglages de cuisson que la tour et la maison)

arg = mdl.arg
NAME = arg("--name", "maison")
FIT = arg("--fit", 1.8)          # plus grand côté au sol, en mètres du jeu (une case = 2,5 m)
ROT = arg("--rot", 0.0)          # rotation autour de la verticale, en degrés
TRIS = arg("--tris", 4000)       # triangles visés, pour le téléphone
CLAY = arg("--clay", "#d6a476")  # teinte visée pour la couleur principale : l'argile de la tour (models.py)
TINT = arg("--tint", 1.0)        # 0 = couleurs Meshy, 1 = couleur principale ramenée à CLAY
REACH = arg("--reach", 0.35)     # taille d'un creux qui s'allume la nuit (fenêtre, porte), en mètres
SINK = arg("--sink", 0.06)       # enfoncé dans le sol, pour les terrains pas tout à fait plats

SRC = os.path.join(mdl.ROOT, "art", "ia-3d", "meshy", NAME + ".glb")


def to_linear(a):
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def pixels(img):
    """Pixels d'une image Blender en tableau (h, w, 3), valeurs encodées telles qu'enregistrées (sRGB)."""
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[:, :, :3]


def main_chroma(rgb_lin):
    """Teinte de la couleur principale : médiane des texels assez clairs, à luminosité égale."""
    lum = rgb_lin.mean(1)
    keep = rgb_lin[lum > 0.5 * np.median(lum)]
    return np.median(keep / keep.mean(1, keepdims=True), 0)


def import_model():
    mdl.reset()
    bpy.ops.import_scene.gltf(filepath=SRC)
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name != "sol"]
    ob = mdl.join(obs, NAME.replace("-", "_")) if len(obs) > 1 else obs[0]
    ob.name = NAME.replace("-", "_")
    mdl.activate(ob)
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = ob.data
    # Échelle du jeu, centré, posé au sol (un peu enfoncé).
    co = np.array([v.co[:] for v in me.vertices])
    lo, hi = co.min(0), co.max(0)
    k = FIT / max(hi[0] - lo[0], hi[1] - lo[1])
    m = (Matrix.Rotation(math.radians(ROT), 4, "Z")
         @ Matrix.Diagonal((k, k, k, 1.0))
         @ Matrix.Translation(Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2] - SINK / k))))
    me.transform(m)
    print(NAME, "taille", np.round((hi - lo) * k, 2))
    return ob


def lighten(ob):
    """Moins de triangles, et plus de faces tournées vers le bas (on ne les voit jamais)."""
    mdl.activate(ob)
    n = len(ob.data.polygons)
    if n > TRIS:
        d = ob.modifiers.new("allege", "DECIMATE")
        d.ratio = TRIS / n
        d.use_collapse_triangulate = True
        mdl.apply_all(ob)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < 0.05],
                     context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    mdl.smooth(ob, 50.0)
    print(NAME, "triangles", len(ob.data.polygons))


def recolor(ob):
    """Matière de cuisson : la texture Meshy, teinte rapprochée de la planche, éclairée comme models.py.
    Rend la texture source et le gain de couleur."""
    src_mat = ob.data.materials[0]
    tex = next(n for n in src_mat.node_tree.nodes if n.type == "TEX_IMAGE")
    img = tex.image
    px = pixels(img).reshape(-1, 3)
    px = px[px.sum(1) > 30 / 255]
    clay = np.array(mdl.lin(CLAY)[:3])
    gain = (clay / clay.mean() / main_chroma(to_linear(px))) ** TINT
    gain = gain / gain.mean()
    print(NAME, "gain couleur", np.round(gain, 3))

    m = bpy.data.materials.new("cuisson")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    nt.nodes.new("ShaderNodeOutputMaterial")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    nt.links.new(t.outputs["Color"], mul.inputs[0])
    mul.inputs[1].default_value = tuple(float(g) for g in gain)
    mdl.shade(nt, mul.outputs["Vector"], ao_dist=0.6, ao_min=0.45)
    ob.data.materials.clear()
    ob.data.materials.append(m)
    return img


def lamps(ob):
    """Les creux qui s'ouvrent vers l'extérieur (fenêtres, portes, bouche du four) s'allument la nuit.
    Une face y est quand, juste devant elle, on touche un bord du creux dans au moins trois des quatre
    directions le long de la face (gauche, droite, haut, bas ; le sol compte). Sur un mur plat, rien autour."""
    me = ob.data
    tree = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    co = np.array([v.co[:] for v in me.vertices])
    mid = Vector(((co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, 0))
    up = Vector((0, 0, 1))
    alphas = []
    for p in me.polygons:
        n = p.normal
        c = p.center
        lit = False
        flat = Vector((n.x, n.y, 0))
        # Faces verticales tournées vers le dehors seulement (pas l'intérieur du muret du toit).
        if abs(n.z) < 0.5 and flat.dot(Vector((c.x, c.y, 0)) - mid) > 0:
            o = c + n * 0.03
            side = n.cross(up).normalized()
            vert = side.cross(n).normalized()
            hits = 0
            for d in (side, -side, vert, -vert):
                hit = tree.ray_cast(o, d, REACH)[0] is not None
                hits += hit or (d.z < -0.5 and o.z + d.z * REACH < 0.0)
            lit = hits >= 3
        alphas.append(mdl.LAMPS["window"] if lit else 1.0)
    print(NAME, "faces lampes", sum(a < 1.0 for a in alphas))
    mdl.mark_lamps(ob, alphas)


def main():
    ob = import_model()
    lighten(ob)
    img = recolor(ob)
    path = mdl.bake_image(ob, mdl.TEX)
    lamps(ob)
    mdl.final_material(ob, path)
    mdl.export([ob], NAME)


main()
