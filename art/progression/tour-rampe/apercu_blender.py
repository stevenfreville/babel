"""Aperçu de la tour entière (sans cuisson) pour comparer des rampes. Lancé par Blender :
blender -b -P apercu_blender.py -- --mode actuel|ruban|creusee --floors 12 --out dossier
Écrit le 2026-12-09 pour rampe-propositions.jpg. Le mode « actuel » demande l'ancien models.py (avec FOOT_T et
foot_outer, avant le ruban) : git show 708cb4f:tools/blender/models.py.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = "C:/Users/Steven-PC/WebstormProjects/calamities"
ARGS = sys.argv[sys.argv.index("--") + 1:]


def arg(name, default):
    return type(default)(ARGS[ARGS.index(name) + 1]) if name in ARGS else default


MODE = arg("--mode", "actuel")
N = arg("--floors", 12)
OUT = arg("--out", "C:/Users/Steven-PC/AppData/Local/Temp/claude/s/537460565488/scratchpad/apercu")

ns = {"__name__": "models", "__file__": os.path.join(ROOT, "tools/blender/models.py")}
exec(compile(open(ns["__file__"], encoding="utf-8").read(), ns["__file__"], "exec"), ns)
g = ns
H, STEPS, PT, PH, CAP_H, CAP_OVER, SIT = g["H"], g["STEPS"], g["PT"], g["PH"], g["CAP_H"], g["CAP_OVER"], g["SIT"]
R0, R_END = g["R0"], g["R_END"]


def radius_at(y):
    u = min(max(1.0 - y / (H * max(N, 6)), 0.0), 1.0)
    return R_END + (R0 - R_END) * u ** 1.4


g["radius_at"] = radius_at

D = 0.5      # ruban : épaisseur sous le nez des marches
HEAD = 1.9   # creusée : hauteur libre au-dessus des marches


def nose(t):
    return t * H + H / STEPS


def ribbon_bottom(i, t=0.0):
    z = nose(t) - D
    if i == 0:
        s = min(max((t - 0.25) / 0.75, 0.0), 1.0)
        s = s * s * (3 - 2 * s)
        return -0.12 + (z + 0.12) * s
    return z


def r_floor(i):
    return radius_at(i * H)


def carved_outer(i, t):
    return r_floor(i) + (r_floor(i + 1) - r_floor(i)) * t - 0.03


def carved_inner(i, t):
    o = carved_outer(i, t)
    return o - (0.5 + 0.1 * o) + 0.2


if MODE == "ruban":
    g["band_bottom"] = ribbon_bottom
    old_covers = g["band_covers"]

    def covers(j, a, z_abs, R, margin=0.3):
        if j < 0:
            return False
        t = ((a - g["band_a0"](j)) % math.tau) / (g["TURN"] * math.tau)
        if t > 1.0:
            return False
        return old_covers(j, a, z_abs, R, margin)

    g["band_covers"] = covers
if MODE == "creusee":
    g["band_outer"] = carved_outer
    g["band_covers"] = lambda *a, **k: False


def band(i, M):
    """band() de models.py, avec le dessous fermé (ruban), sans pied (ruban, creusée) et un bord intérieur
    qui suit la rampe (creusée)."""
    span = g["TURN"] * math.tau
    a0 = g["band_a0"](i)
    sub = 3
    bm = bmesh.new()
    gpt = g["gpt"]

    def V(t, rad, z):
        return bm.verts.new(gpt(a0 + t * span, rad, z))

    def ri_at(t):
        return carved_inner(i, t) if MODE == "creusee" else r_floor(i) - 0.14

    cols = []
    for k in range(STEPS):
        tz = (k + 1) / STEPS * H
        row = []
        for j in range(sub + 1):
            t = (k + j / sub) / STEPS
            o = g["band_outer"](i, t)
            if j == 0 and k > 0:
                prev = cols[k - 1][sub]
                bo, po, pt, bi = prev["bo"], prev["po"], prev["pt"], prev["bi"]
            else:
                zb = g["band_bottom"](i, t)
                bo, po, pt = V(t, o, zb), V(t, o, g["ptop"](t)), V(t, o - PT, g["ptop"](t))
                bi = V(t, ri_at(t), zb)
            row.append({"bo": bo, "po": po, "pt": pt, "pb": V(t, o - PT, tz), "ti": V(t, ri_at(t), tz), "bi": bi})
        cols.append(row)
    F = bm.faces.new
    walls, treads, risers = [], [], []
    for k, row in enumerate(cols):
        for j in range(sub):
            p, q = row[j], row[j + 1]
            walls.append(F((p["po"], q["po"], q["bo"], p["bo"])))
            walls.append(F((p["pt"], q["pt"], q["po"], p["po"])))
            if MODE == "ruban":
                walls.append(F((p["bo"], q["bo"], q["bi"], p["bi"])))
            treads.append(F((p["ti"], q["ti"], q["pb"], p["pb"])))
            if j == sub - 1 and k < STEPS - 1:
                walls.append(F((p["pb"], q["pb"], cols[k + 1][0]["pb"], q["pt"], p["pt"])))
            else:
                walls.append(F((p["pb"], q["pb"], q["pt"], p["pt"])))
        if k > 0:
            e = cols[k - 1][sub]
            risers.append(F((e["ti"], row[0]["ti"], row[0]["pb"], e["pb"])))
    if i == 0:
        c = cols[0][0]
        risers.append(F((V(0.0, ri_at(0.0), g["band_bottom"](i, 0.0)), c["ti"], c["pb"], c["pt"], c["po"], c["bo"])))
    for f in treads:
        f.material_index = 1
    for f in risers:
        f.material_index = 2
    body = g["new_object"](f"rampe_{i}", bm)
    for name in ("clay", "tread", "riser"):
        body.data.materials.append(M[name])
    g["bevel"](body, 0.03, 2, angle=30.0, harden=False)
    g["apply_all"](body)
    parts = [body]

    rnd = g["seed"](57 + i)
    bm = bmesh.new()
    L = span * (g["band_outer"](i, 0.5) - PT * 0.5)
    n = max(2, round(L / 1.3))
    gap = 0.03 / L
    for s in range(n):
        t0 = s / n + gap * 0.5
        t1 = (s + 1) / n - gap * 0.5
        m = max(3, math.ceil((t1 - t0) * L / 0.2))
        samples = []
        for k in range(m + 1):
            t = t0 + (t1 - t0) * k / m
            cr = g["band_outer"](i, t) - PT * 0.5
            z = g["ptop"](t)
            samples.append((a0 + t * span, g["rounded_rect"](cr - PT * 0.5 - CAP_OVER, cr + PT * 0.5 + CAP_OVER,
                                                             z - 0.03, z + CAP_H, 0.04)))
        g["sweep"](bm, samples)
    parts.append(g["mesh_object"](f"couronne_rampe_{i}", bm, M["cap"]))

    if MODE == "actuel":
        bm = bmesh.new()
        NN = 8
        zb = g["band_bottom"](i)
        ri = r_floor(i) - 0.14
        g["sweep"](bm, [(a0 + (1.0 + k / NN * g["FOOT_T"]) * span,
                         [(ri, zb), (g["foot_outer"](i, k / NN), zb), (g["foot_outer"](i, k / NN), H + SIT), (ri, H + SIT)])
                        for k in range(NN + 1)])
        foot = g["mesh_object"](f"pied_{i}", bm, M["clay"])
        parts.append(foot)
        bm = bmesh.new()
        g["band_bricks"](bm, i, rnd)
        if bm.verts:
            g["soften"](bm, 0.03)
            parts.append(g["mesh_object"](f"briques_rampe_{i}", bm, M["relief"]))
        else:
            bm.free()

    for t in (0.5, 0.04):
        a = a0 + t * span
        cr = g["band_outer"](i, t) - PT * 0.5
        zb = g["ptop"](t) + CAP_H
        p = gpt(a, cr, 0.0)
        parts.append(g["box"]("poteau", (p.x, p.y, zb + 0.21), (0.06, 0.06, 0.42), M["wood"]))
        parts.append(g["box"]("flamme", (p.x, p.y, zb + 0.485), (0.11, 0.11, 0.13), M["torch"]))
    ob = g["join"](parts, f"rampe_{i}")
    g["smooth"](ob, 40.0)
    ob.location.z = i * H
    return ob


def carve_cutter():
    """La fente en spirale creusée dans les tambours, au-dessus des marches."""
    span = g["TURN"] * math.tau
    samples = []
    for i in range(N):
        for k in range(48):
            t = k / 48
            o = carved_outer(i, t)
            ri = carved_inner(i, t)
            z0 = i * H + t * H - 0.03
            zp = i * H + g["ptop"](t) - 0.02
            zt = i * H + nose(t) + HEAD
            samples.append((g["band_a0"](i) + t * span,
                            [(ri, z0), (o - PT, z0), (o - PT, zp), (o + 1.5, zp), (o + 1.5, zt), (ri, zt)]))
    i = N - 1
    samples.append((g["band_a0"](i) + span, samples[-1][1]))
    bm = bmesh.new()
    g["sweep"](bm, samples)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return g["new_object"]("fente", bm)


def build():
    g["reset"]()
    sc = bpy.context.scene
    M = g["materials"]()
    drums = [g["drum"](i, M) for i in range(N)]
    bands = [band(i, M) for i in range(N)]
    if MODE == "creusee":
        cutter = carve_cutter()
        for d in drums:
            m = d.modifiers.new("fente", "BOOLEAN")
            m.operation = "DIFFERENCE"
            m.solver = "EXACT"
            m.use_self = True
            m.use_hole_tolerant = True
            m.object = cutter
            g["apply_all"](d)
        bpy.data.objects.remove(cutter, do_unlink=True)
    end = g["fin"](N - 1, M) if MODE != "creusee" else None
    # Dalle du dessus.
    bpy.ops.mesh.primitive_cylinder_add(radius=radius_at(N * H) - 0.1, depth=0.06, location=(0, 0, N * H - 0.02))
    bpy.context.active_object.data.materials.append(M["ledge"])
    sol = bpy.data.objects["sol"]
    sol.data.materials.append(g["material"]("sable", "#d9aa6a", grain=0.03))
    return sc


def light(sc):
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "CUDA"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception:
        sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 640
    sc.render.resolution_y = 960
    sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("ciel")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.72, 0.66, 0.62, 1.0)
    bg.inputs[1].default_value = 0.9
    sun = bpy.data.lights.new("soleil", "SUN")
    sun.energy = 3.2
    sun.angle = math.radians(8.0)
    sun.color = (1.0, 0.88, 0.72)
    so = bpy.data.objects.new("soleil", sun)
    sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(50.0), 0.0, math.radians(-35.0))


def shoot(sc, name, yaw, pitch, dist, target_z, fov=34.0):
    cam = bpy.data.cameras.new(name)
    cam.angle = math.radians(fov)
    co = bpy.data.objects.new(name, cam)
    sc.collection.objects.link(co)
    p = math.radians(pitch)
    d = Vector((math.sin(yaw) * math.cos(p), -math.cos(yaw) * math.cos(p), math.sin(p)))
    tgt = Vector((0.0, 0.0, target_z))
    co.location = tgt + d * dist
    co.rotation_euler = (tgt - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    sc.render.filepath = os.path.join(OUT, f"{MODE}-{N:02d}-{name}.png")
    bpy.ops.render.render(write_still=True)


os.makedirs(OUT, exist_ok=True)
sc = build()
light(sc)
top = N * H
HOME = 0.62
shoot(sc, "loin", HOME, 14.0, top * 1.55 + 10.0, top * 0.48)
shoot(sc, "loin2", HOME + 2.1, 14.0, top * 1.55 + 10.0, top * 0.48)
shoot(sc, "pres", HOME, 22.0, 15.0, top * 0.62)
