"""Cuit une bouffée de poussière (simulation Mantaflow) en planches « six directions » pour Godot.

La simulation est faite ici, dans Blender : rien à télécharger, libre de droits par construction. Chaque
image de la simulation est rendue six fois (Cycles), éclairée d'un seul côté à chaque fois : de droite, du
dessus, de derrière, de gauche, du dessous, de devant. Le jeu mélange ces six éclairages selon la
direction du soleil (shaders/sixway_puff.gdshader) : la fumée garde son relief et ses ombres propres
quelle que soit l'heure, pour le prix d'une carte.

Sortie : <out>/<nom>/<image>_<côté>.png (256 px, RGBA : la couverture dans l'alpha). L'assemblage en
planches de 8 x 8 se fait ensuite avec tools/vfx_sixway_pack.py.

  blender -b --factory-startup -P tools/blender/vfx_sixway.py -- --name poussiere-seisme
          [--res 96] [--frames 64] [--size 256] [--samples 24] [--frame 2.4] [--preview]

Le cadre fait --frame mètres de côté, posé au sol : dans le jeu, la carte d'une bouffée de `size`
mètres montre une poussière de size / frame fois la taille simulée.

--preview : basse résolution, 16 images prises toutes les 4, pour vérifier la scène en deux minutes.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def arg(name, default):
    if name in args:
        return type(default)(args[args.index(name) + 1])
    return default


NAME = arg("--name", "poussiere-seisme")
PREVIEW = "--preview" in args
RES = arg("--res", 40 if PREVIEW else 96)
FRAMES = arg("--frames", 16 if PREVIEW else 64)
SIZE = arg("--size", 128 if PREVIEW else 256)
SAMPLES = arg("--samples", 8 if PREVIEW else 24)
OUT = os.path.join(arg("--out", os.path.join(ROOT, "tools", "blender", "bakes", "vfx")), NAME)
CACHE = os.path.join(OUT, "_cache")
# La simulation dure un peu plus que la planche : on prend une image sur `STEP`.
STEP = arg("--step", 4 if PREVIEW else 1)
SIM_END = 2 + FRAMES * STEP

# Les six côtés, dans l'ordre des planches : A = droite, dessus, derrière ; B = gauche, dessous, devant.
# La caméra regarde vers +Y : « derrière » est +Y, « devant » est -Y.
SIDES = [("droite", Vector((1, 0, 0))), ("dessus", Vector((0, 0, 1))), ("derriere", Vector((0, 1, 0))),
         ("gauche", Vector((-1, 0, 0))), ("dessous", Vector((0, 0, -1))), ("devant", Vector((0, -1, 0)))]

DOMAIN = 4.0     # côté du domaine (m)

# Chaque effet : sa source et sa simulation. `--name` choisit le réglage du même nom.
#   source : "galette" (une galette au sol, la bouffée s'ouvre en corolle) ou "rideau" (une bande au
#   sol, au fond, d'où la poussière monte en roulant vers la caméra) ; vitesse le long des normales et
#   vitesse fixe ; images où la source souffle, puis où elle s'éteint ; lourdeur (alpha), chaleur (beta),
#   tourbillons ; cadre de la caméra (m).
PRESETS = {
    # Le séisme : une bouffée soulevée par le choc, qui gonfle et s'étale (FireCards.dust).
    "poussiere-seisme": {"source": "galette", "normal": 5.5, "coord": (0.0, 0.0, 1.5), "on": 10, "off": 14,
                         "alpha": -0.15, "beta": 0.65, "vorticity": 0.45, "frame": 2.4},
    # La lisière du mur de sable : une colonne qui monte en roulant vers la cité, en volutes nettes
    # (maquette jour-4-frappe). La source souffle longtemps : la colonne se nourrit.
    "volutes-sable": {"source": "rideau", "normal": 2.2, "coord": (0.0, -2.6, 3.4), "on": 40, "off": 46,
                      "alpha": -0.05, "beta": 0.45, "vorticity": 1.2, "frame": 4.0,
                      "plaques": 0.6, "pouls": 12, "detail": 2, "lent": 0.6},
}
P = PRESETS[NAME]
# Le cadre de la caméra (m), posé au sol : la bouffée finit par l'emplir presque (planches nettes).
FRAME = arg("--frame", float(P["frame"]))


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def domain_obj():
    bpy.ops.mesh.primitive_cube_add(size=DOMAIN, location=(0, 0, DOMAIN * 0.5))
    d = bpy.context.active_object
    d.name = "Domaine"
    m = d.modifiers.new("Fluide", "FLUID")
    m.fluid_type = "DOMAIN"
    s = m.domain_settings
    s.domain_type = "GAS"
    s.resolution_max = RES
    s.cache_directory = CACHE
    s.cache_type = "ALL"
    s.cache_frame_start = 1
    s.cache_frame_end = SIM_END
    # La poussière est lourde : elle monte poussée par le choc, puis s'étale et retombe un peu.
    s.alpha = P["alpha"]
    s.beta = P["beta"]
    s.vorticity = P["vorticity"]
    s.use_dissolve_smoke = True
    s.dissolve_speed = int(SIM_END * 1.2)
    s.use_dissolve_smoke_log = True
    s.use_collision_border_bottom = True
    # Ralentie, la planche s'arrête avant que la fumée ne gonfle en un dôme lisse.
    s.time_scale = P.get("lent", 1.0)
    # Le détail fin (bruit ajouté au-dessus de la simulation) : des bords de lobes nets.
    if P.get("detail"):
        s.use_noise = True
        s.noise_scale = P["detail"]
        s.noise_strength = 1.2
    # Le volume : une poussière claire, qui diffuse beaucoup et absorbe peu.
    mat = bpy.data.materials.new("Poussiere")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    vol = nt.nodes.new("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (0.9, 0.9, 0.9, 1.0)
    vol.inputs["Density"].default_value = 25.0
    vol.inputs["Anisotropy"].default_value = 0.15
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(vol.outputs["Volume"], out.inputs["Volume"])
    d.data.materials.append(mat)
    return d


def flow_obj():
    if P["source"] == "galette":
        # Une galette posée au sol : ses normales partent en rond et vers le haut, la bouffée s'ouvre
        # en corolle, comme la poussière soulevée par un choc.
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=0.75, location=(0, 0, 0.2))
        f = bpy.context.active_object
        f.scale = (1.0, 1.0, 0.22)
    else:
        # Une bande au sol, au fond du domaine, aussi épaisse partout : un pan du mur qui se soulève
        # en une rangée de volutes (une sphère aplatie donne un seul cône au milieu).
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.6, 0.15))
        f = bpy.context.active_object
        f.scale = (3.3, 0.6, 0.3)
    f.name = "Source"
    m = f.modifiers.new("Fluide", "FLUID")
    m.fluid_type = "FLOW"
    s = m.flow_settings
    s.flow_type = "SMOKE"
    s.flow_behavior = "INFLOW"
    s.flow_source = "MESH"
    s.surface_distance = 0.6
    s.use_initial_velocity = True
    s.velocity_normal = P["normal"]
    s.velocity_coord = P["coord"]
    s.density = 1.0
    s.temperature = 1.2
    s.smoke_color = (1, 1, 1)
    # Sans bruit, la source sort une galette aux bords nets, en couches (une par image) : on émet par
    # plaques (texture de nuages) et entre les images (subframes).
    s.subframes = 3
    tex = bpy.data.textures.new("Plaques", "CLOUDS")
    tex.noise_scale = P.get("plaques", 0.35)
    s.use_texture = True
    s.noise_texture = tex
    s.texture_map_type = "AUTO"
    s.texture_size = 1.0
    # La source souffle jusqu'à P["on"], puis s'éteint ; avec P["pouls"], elle souffle par bouffées de
    # cette période (en images) : chaque bouffée roule en une volute.
    keys = [(1, 1.0), (P["on"], 1.0), (P["off"], 0.0)]
    if P.get("pouls"):
        per = P["pouls"]
        keys = [(1, 1.0)]
        for k in range(1, P["on"] // per + 1):
            keys += [(k * per - per // 2, 1.0), (k * per - per // 3, 0.0), (k * per - 1, 0.0), (k * per, 1.0)]
        keys += [(P["off"], 0.0)]
    for fr, dens in keys:
        s.density = dens
        s.temperature = 1.2 * dens
        s.keyframe_insert("density", frame=fr)
        s.keyframe_insert("temperature", frame=fr)
    f.hide_render = True
    return f


def camera():
    cam = bpy.data.cameras.new("Camera")
    cam.type = "ORTHO"
    cam.ortho_scale = FRAME
    o = bpy.data.objects.new("Camera", cam)
    bpy.context.scene.collection.objects.link(o)
    o.location = (0, -12, FRAME * 0.5)
    o.rotation_euler = (math.pi / 2, 0, 0)
    bpy.context.scene.camera = o


def sun():
    l = bpy.data.lights.new("Soleil", "SUN")
    l.energy = 1.0
    l.angle = math.radians(2.0)
    o = bpy.data.objects.new("Soleil", l)
    bpy.context.scene.collection.objects.link(o)
    return o


def render_setup():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "CUDA"
        prefs.get_devices()
        for dev in prefs.devices:
            dev.use = dev.type == "CUDA"
        sc.cycles.device = "GPU"
    except Exception as e:  # pas de carte : le processeur fera l'affaire
        print("GPU indisponible :", e)
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = True
    sc.cycles.volume_bounces = 2
    sc.cycles.max_bounces = 4
    sc.render.resolution_x = SIZE
    sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    # Aucune lumière d'ambiance : chaque rendu ne voit qu'un côté.
    w = bpy.data.worlds.new("Noir")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    sc.world = w
    sc.frame_start = 1
    sc.frame_end = SIM_END


def main():
    clear()
    os.makedirs(CACHE, exist_ok=True)
    d = domain_obj()
    flow_obj()
    camera()
    lamp = sun()
    render_setup()
    sc = bpy.context.scene
    print(f"Simulation : {SIM_END} images, résolution {RES}")
    with bpy.context.temp_override(object=d, active_object=d, selected_objects=[d], scene=sc):
        bpy.ops.fluid.bake_all()
    for k in range(FRAMES):
        fr = 2 + k * STEP
        sc.frame_set(fr)
        for side, dirv in SIDES:
            # La lampe brille de `dirv` vers le centre : son -Z pointe vers -dirv.
            lamp.rotation_euler = dirv.to_track_quat("Z", "Y").to_euler()
            sc.render.filepath = os.path.join(OUT, f"{k:03d}_{side}.png")
            bpy.ops.render.render(write_still=True)
        print(f"image {k + 1}/{FRAMES}")
    print("Fini :", OUT)


main()
