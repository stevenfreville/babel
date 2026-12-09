"""Prépare pour le jeu un modèle fait par Meshy (art/ia-3d/meshy/<nom>.glb, voir tools/meshy.mjs).

Le modèle est remis à l'échelle du jeu et posé au sol, allégé, recoloré pour retrouver la teinte de la
planche (Meshy tire vers le rose), puis cuit comme ceux de models.py : ombres douces dans les creux, dessus
plus clair, pied des murs terreux. Le vide intérieur (les maisons de Meshy sont creuses) est rempli de
blocs sombres marqués comme lampes dans la couleur de sommet : la nuit, le jeu les allume et chaque fenêtre
luit (shaders/clay.gdshader). Sortie : game/models/<nom>.glb, un seul objet nommé <nom> (tirets changés en _).

Lancer :
  blender -b --factory-startup -P tools/blender/meshy_import.py -- --name maison [--fit 1.8] [--rot 0]
      [--tris 4000] [--tex 1024] [--samples 64] [--clay "#d6a476"] [--tint 1] [--step 0.08] [--sink 0.06]
      [--keep 1.2] [--leaf "#a0a178"]
Le palmier : --name palmier --fit 2.7 --step 0 --keep 1.2 --clay "#a07452" --leaf "#a0a178"
(tronc et feuillage recolorés chacun vers sa teinte ; feuillage vert sauge peu saturé, comme la maquette).
L'échafaudage du sommet : --name echafaudage --fit 2.6 --rot 55 --step 0.06 --keep 1.17 --clay "#7d5334"
--leaf "#e8decb" (bois brun, cabane blanche dont la porte luit la nuit).
L'échafaudage des chantiers : --name chantier --fit 2.38 --top 0.75 --step 0 --clay "#7d5334" (la cage fait
2,1 m de côté, centrée sur l'origine ; le jeu l'étire à la taille du chantier).
La maison de brique : --name maison-brique --fit 1.9 --clay "#b37856" (terre cuite brune, peu saturée).
La villa : --name villa --fit 4.0 --keep 1.15 --tris 5000 --step 0.16 --shrink 2 (portes bleues et palmier gardés ;
la cour a un sol mince, les blocs lumineux restent en retrait).
La carrière de marbre : --name carriere --fit 2.2 --rot 90 --step 0 --clay "#e2d4c1" (marbre ivoire, texture ensuite ×0,92 ; la vue
royaume l'agrandit 1,8 fois, la fosse tournée vers la caméra).
Le palais de marbre : --name palais --fit 4.0 --clay "#e2d4c1" --tris 5000 --step 0.16 --shrink 2
--door "1,-1,-0.27,0.27,0.34,1.28" (marbre ivoire comme la carrière, texture ensuite ×0,92 ; briques bleues et dôme
doré gardés ; la porte luit la nuit).
La ruine du palais : --name ruine-marbre --fit 4.0 --rot 90 --clay "#e2d4c1" --tris 5000 --step 0 (ivoire comme le palais,
texture ensuite ×0,92 ; colonnes et dôme tournés vers la caméra).
La ruine de brique : --name ruine-brique --fit 1.9 --rot 270 --clay "#b37856" --step 0 (la brique de la maison ;
l'intérieur tourné vers la caméra, le jeu la pose sans rotation).
La scierie de la maquette : --name scierie-scie --fit 2.3 --rot 80 --step 0 --clay "#8d6f56" --blade 1 (sa demi-lame
figée est retirée, KingdomView.SAW_* donnent où poser la lame qui tourne ; la lame face à la caméra d'accueil).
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
STEP = arg("--step", 0.08)       # taille des cases pour remplir le vide intérieur ; 0 = pas de lampes (ruine, scierie)
SINK = arg("--sink", 0.06)       # enfoncé dans le sol, pour les terrains pas tout à fait plats
KEEP = arg("--keep", 0.0)        # > 0 : les texels peu rouges (rouge / vert sous ce seuil, le feuillage)
                                 # gardent leur couleur, seul le reste (le tronc) est ramené à CLAY
LEAF = arg("--leaf", "")         # avec --keep : teinte visée pour la partie gardée (le feuillage), vide = telle quelle
SHRINK = arg("--shrink", 1)      # cases de retrait des blocs lumineux derrière les murs (2 : sols et murs minces)
TOP = arg("--top", 0.0)          # > 0 : centré sur la partie au-dessus de cette fraction de la hauteur (la cage d'un
                                 # échafaudage, sans l'échelle qui dépasse en bas)
DOOR = arg("--door", "")         # "axe,sens,u0,u1,z0,z1" : une porte qui luit la nuit, sur le côté axe (0 = x, 1 = y)
BLADE = arg("--blade", 0)        # 1 : retire la lame de scie (le plus grand morceau gris debout) ; le jeu la remplace
                                 # par un disque qui tourne, posé où elle était (le script l'écrit en fin de cuisson)
                                 # sens (1 ou -1), de u0 à u1 et de z0 à z1 en mètres du jeu (le palais : derrière ses
                                 # colonnes, la porte échappe à panes())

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
    # Le glTF coupe les sommets le long des coutures de la texture : la coque de Meshy est fermée, mais
    # l'allègement écarterait ces coutures et la nuit les lampes du vide perceraient par des points et des
    # fentes. On ressoude d'abord (les UV, rangés par coin de face, ne bougent pas).
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    print(NAME, "bords ouverts", sum(1 for e in bm.edges if e.is_boundary))
    bm.to_mesh(me)
    bm.free()
    # Échelle du jeu, centré, posé au sol (un peu enfoncé).
    co = np.array([v.co[:] for v in me.vertices])
    lo, hi = co.min(0), co.max(0)
    k = FIT / max(hi[0] - lo[0], hi[1] - lo[1])
    up = co[co[:, 2] > lo[2] + TOP * (hi[2] - lo[2])] if TOP > 0 else co
    mid = (up.min(0) + up.max(0)) / 2
    m = (Matrix.Rotation(math.radians(ROT), 4, "Z")
         @ Matrix.Diagonal((k, k, k, 1.0))
         @ Matrix.Translation(Vector((-mid[0], -mid[1], -lo[2] - SINK / k))))
    me.transform(m)
    print(NAME, "taille", np.round((hi - lo) * k, 2))
    return ob


def cut_blade(ob):
    """Retire la lame de scie du modèle : parmi les faces grises (texture peu saturée et claire), le plus grand
    morceau d'un seul tenant qui se tient debout (le dessous du toit est gris aussi, mais à plat). Écrit où
    était la lame, dans le repère du jeu (y en haut) : le centre du disque au ras du sol, l'axe, le rayon."""
    me = ob.data
    img = next(n for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE").image
    px = pixels(img)
    h, w = px.shape[:2]
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.active
    grey = set()
    for f in bm.faces:
        u = sum(lp[uv].uv.x for lp in f.loops) / len(f.loops)
        v = sum(lp[uv].uv.y for lp in f.loops) / len(f.loops)
        c = px[min(h - 1, max(0, int(v * h))), min(w - 1, max(0, int(u * w)))]
        if c.max() > 0.45 and (c.max() - c.min()) / c.max() < 0.14:
            grey.add(f)
    groups, seen = [], set()
    for f0 in grey:
        if f0 in seen:
            continue
        seen.add(f0)
        g, stack = [], [f0]
        while stack:
            f = stack.pop()
            g.append(f)
            for e in f.edges:
                for o in e.link_faces:
                    if o in grey and o not in seen:
                        seen.add(o)
                        stack.append(o)
        groups.append(g)
    best = None
    for g in sorted(groups, key=len, reverse=True):
        p = np.array([v.co[:] for f in g for v in f.verts])
        ev, evec = np.linalg.eigh(np.cov((p - p.mean(0)).T))
        n = evec[:, 0]
        if abs(n[2]) < 0.3:
            best = (g, p, n)
            break
    if best is None:
        bm.free()
        raise SystemExit(NAME + " : pas de lame trouvée")
    g, p, n = best
    n = np.array([n[0], n[1], 0.0])
    n /= np.linalg.norm(n)
    side = np.cross([0.0, 0.0, 1.0], n)
    s = p @ side
    mid = (s.min() + s.max()) / 2
    radius = (s.max() - s.min()) / 2
    base = side * mid + n * float((p @ n).mean())
    bottom = float(p[:, 2].min())
    top = float(p[:, 2].max())
    bmesh.ops.delete(bm, geom=g, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    # Les miettes de la lame (dents claires détachées, bouts de la fente au sol) : tout morceau d'un seul
    # tenant qui tient entier dans la tranche où était la lame. Les poteaux de l'abri tiennent au toit.
    def inside(co):
        q = np.array(co[:]) - base
        return abs(q @ n) < 0.1 and abs(q @ side) < radius * 1.3 and co.z < top + 0.05
    crumbs, seen = [], set()
    for f0 in bm.faces:
        if f0 in seen:
            continue
        seen.add(f0)
        piece, stack, ok = [], [f0], True
        while stack:
            f = stack.pop()
            piece.append(f)
            ok = ok and all(inside(v.co) for v in f.verts)
            for e in f.edges:
                for o in e.link_faces:
                    if o not in seen:
                        seen.add(o)
                        stack.append(o)
        if ok:
            crumbs += piece
    bmesh.ops.delete(bm, geom=crumbs, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    # Blender (x, y, z) devient le jeu (x, z, -y) à l'export glTF.
    print(NAME, "LAME centre", np.round([base[0], bottom, -base[1]], 3), "axe", np.round([n[0], 0.0, -n[1]], 3),
          "rayon", round(float(radius), 3), "haut", round(top, 3), "faces retirées", len(g), "miettes", len(crumbs))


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
    if KEEP > 0:
        # Seule la partie rouge est recolorée, directement dans la texture ; le passage est doux (entre
        # KEEP et KEEP + 0,2) pour ne pas laisser de liseré à la jonction.
        full = pixels(img)
        rg = full[:, :, 0] / np.maximum(full[:, :, 1], 1e-3)
        mask = np.clip((rg - KEEP) / 0.2, 0.0, 1.0)[:, :, None]
        bright = px.sum(1) > 30 / 255
        kept = px[(rg.reshape(-1) < KEEP) & bright]
        px = px[(rg.reshape(-1) > KEEP + 0.2) & bright]
    else:
        px = px[px.sum(1) > 30 / 255]
    clay = np.array(mdl.lin(CLAY)[:3])
    gain = (clay / clay.mean() / main_chroma(to_linear(px))) ** TINT
    gain = gain / gain.mean()
    print(NAME, "gain couleur", np.round(gain, 3))
    if KEEP > 0:
        # Le gain vaut en linéaire ; la texture est en sRGB, d'où l'exposant 1 / 2,2 (assez juste ici).
        other = np.ones(3)
        if LEAF:
            leaf = np.array(mdl.lin(LEAF)[:3])
            other = leaf / leaf.mean() / main_chroma(to_linear(kept))
            other = other / other.mean()
            print(NAME, "gain feuillage", np.round(other, 3))
        g = gain ** (1 / 2.2)
        out = full * (other ** (1 / 2.2) * (1.0 - mask) + g * mask)
        w, h = img.size
        rgba = np.concatenate([np.clip(out, 0, 1), np.ones((h, w, 1), np.float32)], 2).astype(np.float32)
        img = bpy.data.images.new(NAME + "_recolore", w, h, alpha=False)
        img.pixels.foreach_set(rgba.reshape(-1))
        gain = np.ones(3)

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


def cavity(ob):
    """Le vide à l'intérieur du modèle (les maisons de Meshy sont creuses, leurs fenêtres traversent le mur),
    rempli de blocs. De jour ils sont sombres, comme le fond des fenêtres de la planche ; la nuit ils
    s'allument, et chaque fenêtre ou bouche de four montre une vitre lumineuse au contour net, découpé par
    le mur. Un point est dans le vide quand il voit l'extérieur de la matière dans presque toutes les
    directions (12 sur 14) et jamais l'intérieur. Rend l'objet des blocs, ou None."""
    tree = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    co = np.array([v.co[:] for v in ob.data.vertices])
    lo, hi = co.min(0), co.max(0)
    dirs = [Vector(d).normalized() for d in
            [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
            + [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]]
    n = np.maximum(((hi - lo) / STEP).astype(int), 1)
    inside = np.zeros(n, dtype=bool)
    for i in range(n[0]):
        for j in range(n[1]):
            for k in range(n[2]):
                o = Vector(lo + (np.array([i, j, k]) + 0.5) * STEP)
                front = 0
                for d in dirs:
                    hit, nrm, _, _ = tree.ray_cast(o, d, 4.0)
                    if hit is None:
                        continue
                    if nrm.dot(d) > 0:  # dans la matière
                        front = -99
                        break
                    front += 1
                inside[i, j, k] = front >= 12
    # Une case de retrait : là où le mur est mince (joints des briques, muret du toit), les blocs
    # perceraient la surface ; les petites poches disparaissent.
    # --shrink répète ce retrait : sous un sol mince (la cour de la villa), une case ne suffit pas.
    for _ in range(SHRINK):
        core = inside.copy()
        core[0, :, :] = core[-1, :, :] = core[:, 0, :] = core[:, -1, :] = core[:, :, 0] = core[:, :, -1] = False
        for ax in range(3):
            for sh in (1, -1):
                core &= np.roll(inside, sh, axis=ax)
        inside = core
    count = int(inside.sum())
    print(NAME, "vide intérieur", count, "cases de", STEP, "m")
    if count < 4:
        return None
    # Une face de bloc partout où une case vide touche une case pleine.
    bm = bmesh.new()
    verts = {}

    def vert(p):
        key = tuple(p)
        if key not in verts:
            verts[key] = bm.verts.new(Vector(lo + np.array(p) * STEP))
        return verts[key]

    quads = {
        (1, 0, 0): [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)],
        (-1, 0, 0): [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)],
        (0, 1, 0): [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)],
        (0, -1, 0): [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)],
        (0, 0, 1): [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)],
        (0, 0, -1): [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)],
    }
    for i, j, k in zip(*np.nonzero(inside)):
        for d, corners in quads.items():
            a, b, c = i + d[0], j + d[1], k + d[2]
            if 0 <= a < n[0] and 0 <= b < n[1] and 0 <= c < n[2] and inside[a, b, c]:
                continue
            bm.faces.new([vert((i + x, j + y, k + z)) for x, y, z in corners])
    # Les faces d'un même plan fusionnent : quelques grands rectangles au lieu de centaines de carrés.
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1), verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new("vide")
    bm.to_mesh(me)
    bm.free()
    void = bpy.data.objects.new("vide", me)
    bpy.context.scene.collection.objects.link(void)
    print(NAME, "vide : triangles", len(me.polygons))
    return void


def panes(ob):
    """Le fond des fenêtres qui ne traversent pas le mur : une vitre rectangulaire posée juste devant le fond
    du creux. Chaque côté du modèle est sondé par une grille de rayons horizontaux ; un creux est une tache
    nettement plus profonde que le mur autour (entre 3,5 et 30 cm), entourée de mur, qui ne touche pas le sol
    (les portes gardent leur bois). Rend l'objet des vitres, ou None."""
    tree = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    co = np.array([v.co[:] for v in ob.data.vertices])
    lo, hi = co.min(0), co.max(0)
    cell = 0.02
    win = 10  # demi-fenêtre de la médiane locale, en cases (20 cm)
    quads = []
    for axis, sign in ((0, 1), (0, -1), (1, 1), (1, -1)):
        out = Vector((0, 0, 0))
        out[axis] = sign
        u_axis = 1 - axis
        us = np.arange(lo[u_axis] + cell / 2, hi[u_axis], cell)
        zs = np.arange(max(lo[2], 0.0) + cell / 2, hi[2], cell)
        face = (hi if sign > 0 else lo)[axis] + 0.5 * sign
        depth = np.full((len(zs), len(us)), np.inf)
        for r, z in enumerate(zs):
            for c, u in enumerate(us):
                o = Vector((0, 0, z))
                o[axis] = face
                o[u_axis] = u
                hit = tree.ray_cast(o, -out, 3.0)
                if hit[0] is not None:
                    depth[r, c] = hit[3]
        finite = np.isfinite(depth)
        pad = np.pad(np.where(finite, depth, np.nan), win, mode="edge")
        view = np.lib.stride_tricks.sliding_window_view(pad, (2 * win + 1, 2 * win + 1))
        with np.errstate(all="ignore"):
            base = np.nanmedian(view.reshape(len(zs), len(us), -1), axis=2)
        recess = depth - base
        wall = float(np.median(depth[finite])) if finite.any() else 0.0
        hole = finite & (recess > 0.035) & (recess < 0.3)
        seen = np.zeros_like(hole)
        for r0, c0 in zip(*np.nonzero(hole)):
            if seen[r0, c0]:
                continue
            stack, cells = [(r0, c0)], []
            seen[r0, c0] = True
            while stack:
                r, c = stack.pop()
                cells.append((r, c))
                for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    a, b = r + dr, c + dc
                    if 0 <= a < len(zs) and 0 <= b < len(us) and hole[a, b] and not seen[a, b]:
                        seen[a, b] = True
                        stack.append((a, b))
            rr = np.array([x[0] for x in cells])
            cc = np.array([x[1] for x in cells])
            w = (cc.max() - cc.min() + 1) * cell
            h = (rr.max() - rr.min() + 1) * cell
            if len(cells) < 12 or not (0.08 <= w <= 0.8 and 0.08 <= h <= 0.8) or max(w, h) > 3.5 * min(w, h):
                continue
            if zs[rr.min()] < 0.15:  # touche le sol : une porte
                continue
            # La façade autour du creux : la médiane d'un anneau de 3 à 6 cases. Sur une maison à étage, la
            # pièce du haut est en retrait et le mur de tout le côté ne vaut pas pour ses fenêtres ; quand
            # l'anneau est au niveau de ce mur, on garde ce dernier (rien ne change pour les maisons basses).
            ring = np.zeros_like(finite)
            ring[max(rr.min() - 6, 0):rr.max() + 7, max(cc.min() - 6, 0):cc.max() + 7] = True
            ring[max(rr.min() - 2, 0):rr.max() + 3, max(cc.min() - 2, 0):cc.max() + 3] = False
            ring &= finite
            local = float(np.median(depth[ring])) if ring.any() else wall
            facade = wall if abs(local - wall) < 0.035 else local
            # Entourée de mur des quatre côtés, à trois cases du bord.
            around = [(rr.min() - 3, (cc.min() + cc.max()) // 2), (rr.max() + 3, (cc.min() + cc.max()) // 2),
                      ((rr.min() + rr.max()) // 2, cc.min() - 3), ((rr.min() + rr.max()) // 2, cc.max() + 3)]
            ok = [0 <= a < len(zs) and 0 <= b < len(us) and finite[a, b] and abs(recess[a, b]) < 0.05
                  and abs(depth[a, b] - facade) < 0.035 for a, b in around]
            if "--debug" in mdl.ARGS:
                print(NAME, "creux", axis, sign, "z", round(zs[rr.min()], 2), "taille", round(w, 2), round(h, 2),
                      "mur autour", ok, [round(float(recess[a, b]), 3) if 0 <= a < len(zs) and 0 <= b < len(us) else None
                                         for a, b in around])
            # Le mur autour doit être la façade elle-même, pas le fond d'un creux plus grand (une porte).
            ok.append(abs(float(np.median(base[rr, cc])) - facade) < 0.025)
            if not all(ok):
                continue
            # La vitre à 4 cm derrière la façade, pas au fond : vu d'en haut, le haut d'une fenêtre profonde
            # cache son fond. Jamais derrière le fond (bosselé), sinon elle se voit par morceaux. Dans une maison
            # creuse (la fenêtre ouvre sur une pièce), le fond est le mur d'en face : la façade autour compte aussi.
            inner = [(r, c) for r, c in cells
                     if all((r + dr, c + dc) in set(cells) for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
            pick = inner if len(inner) >= 4 else cells
            back = min(float(np.median(base[rr, cc])) + 0.04, facade + 0.04,
                       float(np.percentile([depth[r, c] for r, c in pick], 10)) - 0.004)
            u0, u1 = us[cc.min()] - cell, us[cc.max()] + cell
            z0, z1 = zs[rr.min()] - cell, zs[rr.max()] + cell
            corners = []
            for u, z in ((u0, z0), (u1, z0), (u1, z1), (u0, z1)):
                q = Vector((0, 0, z))
                q[axis] = face - sign * back
                q[u_axis] = u
                corners.append(q)
            quads.append((corners, out))
    print(NAME, "vitres", len(quads))
    if not quads:
        return None
    bm = bmesh.new()
    for corners, out in quads:
        f = bm.faces.new([bm.verts.new(q) for q in corners])
        f.normal_update()
        if f.normal.dot(out) < 0:
            f.normal_flip()
    me = bpy.data.meshes.new("vitres")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("vitres", me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def door_pane(ob):
    """La porte donnée par --door : une vitre dans l'embrasure, 4 cm derrière le chambranle (comme les
    fenêtres de panes()), jamais derrière le fond. Rend l'objet de la vitre."""
    vals = [float(x) for x in DOOR.split(",")]
    axis, sign, (u0, u1, z0, z1) = int(vals[0]), int(vals[1]), vals[2:6]
    tree = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    co = np.array([v.co[:] for v in ob.data.vertices])
    lo, hi = co.min(0), co.max(0)
    out = Vector((0, 0, 0))
    out[axis] = sign
    u_axis = 1 - axis
    face = (hi if sign > 0 else lo)[axis] + 0.5 * sign

    def depth(u, z):
        o = Vector((0, 0, z))
        o[axis] = face
        o[u_axis] = u
        hit = tree.ray_cast(o, -out, 6.0)
        return hit[3] if hit[0] is not None else np.inf

    inner = [depth(u, z) for u in np.linspace(u0, u1, 9)[1:-1] for z in np.linspace(z0, z1, 9)[1:-1]]
    frame = ([depth(u, z) for z in np.linspace(z0, z1, 7) for u in (u0 - 0.06, u1 + 0.06)]
             + [depth(u, z1 + 0.06) for u in np.linspace(u0, u1, 7)])
    rim, bottom = float(np.median(frame)), float(np.percentile(inner, 10))
    back = min(rim + 0.04, bottom - 0.004)
    print(NAME, "porte : chambranle", round(rim, 3), "fond", round(bottom, 3), "vitre", round(back, 3))
    bm = bmesh.new()
    corners = []
    for u, z in ((u0 - 0.02, z0 - 0.02), (u1 + 0.02, z0 - 0.02), (u1 + 0.02, z1 + 0.02), (u0 - 0.02, z1 + 0.02)):
        q = Vector((0, 0, z))
        q[axis] = face - sign * back
        q[u_axis] = u
        corners.append(bm.verts.new(q))
    f = bm.faces.new(corners)
    f.normal_update()
    if f.normal.dot(out) < 0:
        f.normal_flip()
    me = bpy.data.meshes.new("porte")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("porte", me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_glow(ob, parts, color="#2e1d12"):
    """Joint les blocs du vide et les vitres au modèle, avec leur propre matière : un brun très sombre de
    jour, une lampe la nuit (couleur de sommet). Le modèle doit déjà avoir sa matière finale."""
    glow = mdl.join(parts, "lueur") if len(parts) > 1 else parts[0]
    me = glow.data
    uv = me.uv_layers.new(name=ob.data.uv_layers.active.name)
    for loop in uv.data:
        loop.uv = (0.5, 0.5)
    img = bpy.data.images.new("vide", 4, 4, alpha=False)
    img.pixels.foreach_set(np.tile(np.array(mdl.lin(color), dtype=np.float32), 16))
    os.makedirs(mdl.BAKE_DIR, exist_ok=True)
    path = os.path.join(mdl.BAKE_DIR, "vide.png")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    m = bpy.data.materials.new("M_vide")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path, check_existing=True)
    tex.interpolation = "Closest"
    m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    me.materials.clear()
    me.materials.append(m)
    mdl.mark_lamps(glow, [mdl.LAMPS["window"]] * len(me.polygons))
    ob = mdl.join([ob, glow], ob.name)
    col = ob.data.color_attributes["Col"]
    ob.data.color_attributes.active_color = col
    ob.data.color_attributes.render_color_index = ob.data.color_attributes.find("Col")
    return ob


def main():
    ob = import_model()
    if BLADE:
        cut_blade(ob)
    glow = []
    if STEP > 0:
        glow.append(cavity(ob))  # sur le modèle complet et fermé (l'allègement ouvre le dessous)
    lighten(ob)
    if STEP > 0:
        glow.append(panes(ob))   # sur le modèle allégé, celui qu'on voit : la vitre reste devant le fond
    if DOOR:
        glow.append(door_pane(ob))
    glow = [o for o in glow if o is not None]
    recolor(ob)
    path = mdl.bake_image(ob, mdl.TEX)
    mdl.mark_lamps(ob, [1.0] * len(ob.data.polygons))
    mdl.final_material(ob, path)
    if glow:
        ob = add_glow(ob, glow)
    print(NAME, "faces lampes", sum(1 for p in ob.data.polygons if ob.data.materials[p.material_index].name == "M_vide"))
    mdl.export([ob], NAME)


if __name__ == "__main__":
    main()
