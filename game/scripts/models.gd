class_name Models
extends RefCounted
## Modèles faits dans Blender (tools/blender/models.py), rangés dans game/models/ en glb.
## Chaque objet arrive avec sa texture cuite (couleur et ombres douces) ; on lui donne clay.gdshader.
## Un modèle absent : on garde la forme faite en code.

const ON := true
## Modèles Meshy (tools/blender/meshy_import.py) qui remplacent un objet de models.py quand ils existent.
## Le sommet de la tour n'en a plus : son chantier (échafaudage, outils, briques) suit la maquette du désert
## dans models.py ; l'échafaudage Meshy et sa cabane restent dans game/models/echafaudage.glb.
const SWAP := {}

## Les bâtiments de la famille (tools/blender/famille.py), dans le repère de leur modèle. bite : le morceau de toit
## arraché quand il est très abîmé (hurt), son centre et son rayon ; sans lui, le coin du faîte, qui tomberait ici
## dans le vide de la cour. cut : la hauteur des murs d'un chantier à mi-parcours, juste sous les poutres d'une
## maison, au bandeau de l'étage d'une grande. roof : le haut du toit, où s'arrête l'échafaudage (pas au dôme).
const FAMILY := {
	"famille-maison": {"bite": Vector4(0.74, 1.5, 0.04, 0.58), "cut": 0.82},
	"famille-maison-brique": {"bite": Vector4(-0.62, 2.05, -0.2, 0.5), "cut": 1.04},
	"famille-villa": {"bite": Vector4(1.1, 2.55, 0.2, 0.85), "cut": 1.24},
	"famille-palais": {"bite": Vector4(1.1, 2.55, 0.2, 0.85), "cut": 1.24, "roof": 2.6},
	"famille-scierie": {"bite": Vector4(0.85, 1.65, -1.0, 0.55), "cut": 0.86},
	"famille-briqueterie": {"bite": Vector4(0.3, 1.05, 0.15, 0.4), "cut": 0.5},
	"famille-jardin": {"bite": Vector4(1.0, 0.4, -0.2, 0.45), "cut": 0.25},
	"famille-carriere": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.36},   # rien d'arraché : la grue resterait en l'air
	# Les niveaux d'atelier (tools/blender/evolutions.py) : 2, la brique ; 3 et plus, la pierre ivoire. La carrière en
	# chantier est coupée à mi-margelle.
	"famille-scierie-2": {"bite": Vector4(0.85, 2.05, -1.0, 0.6), "cut": 1.05},
	"famille-scierie-3": {"bite": Vector4(0.9, 2.45, -0.95, 0.7), "cut": 1.3, "roof": 2.5},
	"famille-briqueterie-2": {"bite": Vector4(0.3, 1.45, 0.15, 0.48), "cut": 0.88},
	"famille-briqueterie-3": {"bite": Vector4(0.5, 1.7, 0.25, 0.4), "cut": 1.31},   # l'épaule du dôme : la cheminée garde son appui
	"famille-carriere-2": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.26},
	"famille-carriere-3": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.3},
}

static var _cache := {}
static var _shader: Shader
static var _site_shader: Shader
static var _hurt_shader: Shader
static var _open := {}          ## les fichiers lus, gardés jusqu'à la fin de l'image (_scene)
static var _asked := false      ## tower.glb se lit en arrière-plan (ask_tower)
static var _next: Dictionary = {}   ## la tour suivante, calculée d'avance (prepare_tower)

const TOWER := "res://models/tower.glb"


## Le maillage de l'objet `node` du fichier models/`file`.glb, matières prêtes, ou null.
static func mesh(file: String, node: String) -> ArrayMesh:
	var key := file + ":" + node
	if _cache.has(key):
		return _cache[key]
	var out: ArrayMesh = null
	if SWAP.has(key):
		out = mesh(SWAP[key][0], SWAP[key][1])
	var path := "res://models/%s.glb" % file
	if out == null and ON and ResourceLoader.exists(path):
		var root: Node = _scene(path).instantiate()
		var mi := root.find_child(node, true, false) as MeshInstance3D
		if mi:
			out = (mi.mesh as ArrayMesh).duplicate()
			for s in out.get_surface_count():
				out.surface_set_material(s, _clay(mi.get_active_material(s)))
			out.set_meta("model", true)
			if FAMILY.has(file):
				out.set_meta("family", FAMILY[file])
		root.free()
	_cache[key] = out
	return out


## Le fichier `path`, lu une seule fois pour toutes les pièces demandées dans la même image : relire tower.glb (22 Mo)
## pour chaque étage gelait la cité. Il est rendu à la fin de l'image : ses pièces inutiles ne restent pas en mémoire.
static func _scene(path: String) -> PackedScene:
	if not _open.has(path):
		if _open.is_empty():
			(func() -> void: _open.clear()).call_deferred()
		if path == TOWER and _asked:
			_asked = false
			_open[path] = ResourceLoader.load_threaded_get(path)
		if _open.get(path) == null:
			_open[path] = load(path)
	return _open[path]


static func is_model(m: Mesh) -> bool:
	return m != null and m.has_meta("model")


## Les pièces de tower.glb dont `tower` a besoin : ses étages, le bout de sa rampe, le mur de l'étage en chantier.
static func _tower_parts(tower: Tower) -> Array[String]:
	var out: Array[String] = ["chantier"]
	for i in tower.floors:
		var node := "base" if i == 0 else "niveau_%d" % Tower.level_of(tower.floor_radius(i))
		out.append(node)
		if i == tower.floors - 1:
			out.append(node + "_fin")
	out.append("mur_%d" % Tower.level_of(_wall_r(tower) + 0.02 + Tower.WALL_IN))
	return out


static func _has_tower(tower: Tower) -> bool:
	return _tower_parts(tower).all(func(n: String) -> bool: return _cache.has("tower:" + n))


## Les pièces de `tower` seront bientôt là : le fichier se lit en arrière-plan s'il en manque.
static func ask_tower(tower: Tower) -> void:
	if _asked or _has_tower(tower) or not ON or not ResourceLoader.exists(TOWER):
		return
	_asked = ResourceLoader.load_threaded_request(TOWER) == OK


## Les pièces demandées par ask_tower sont rangées dès que le fichier est lu. Vrai quand `tower` est prête.
static func take_tower(tower: Tower) -> bool:
	if _has_tower(tower):
		return true
	if _asked and ResourceLoader.load_threaded_get_status(TOWER) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		for n in _tower_parts(tower):
			mesh("tower", n)
		return true
	return false


## Calcule `tower` d'avance, sur un autre fil : tower_body n'aura plus qu'à l'envoyer à la carte graphique.
static func prepare_tower(tower: Tower) -> void:
	if int(_next.get("floors", -1)) == tower.floors:
		return
	_drop_next()
	var parts := _tower_pieces(tower)
	if parts.is_empty():
		return
	for p in parts:
		p["arrays"] = _source(p["mesh"], p["surface"])
	_next = {"floors": tower.floors, "parts": parts}
	_next["task"] = WorkerThreadPool.add_task(func() -> void:
		for p: Dictionary in parts:
			_bend_arrays(p["arrays"], p["how"]))


static func _drop_next() -> void:
	if not _next.is_empty():
		WorkerThreadPool.wait_for_task_completion(_next["task"])
	_next = {}


## La tour entière en un maillage, à la forme de `tower` (Tower.radius_at), ou null sans modèle.
## Les étages sont cuits en colonne, à quelques rayons (tools/blender/models.py) : chacun prend le plus proche
## (Tower.level_of), puis _place le pose à son rayon et donne sa pente à sa rampe. Sous l'étage en chantier,
## le bout de la rampe : le mur finit en s'arrondissant au lieu d'une tranche.
static func tower_body(tower: Tower) -> ArrayMesh:
	var parts := _bent_parts(tower)
	if parts.is_empty():
		return null
	var out := ArrayMesh.new()
	for p in parts:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p["arrays"])
		out.surface_set_material(out.get_surface_count() - 1, (p["mesh"] as ArrayMesh).surface_get_material(p["surface"]))
	var lions := lion_arrays(tower, 0, tower.floors)
	if not lions.is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lions)
		out.surface_set_material(out.get_surface_count() - 1, lion_mat())
	out.set_meta("model", true)
	return out


## La même tour, un maillage par étage (KingdomView les pose un par un), ou rien sans modèle. En un seul bloc,
## une tour de 136 étages envoyait 960 000 triangles à chaque image même quand on n'en voyait que le pied : 32
## images par seconde sur le Pixel (mesuré le 14 décembre). Étage par étage, le jeu ne dessine que ceux qui sont à
## l'écran, et chacun garde les niveaux de détail calculés à l'import : les étages lointains s'allègent tout seuls.
static func tower_floors(tower: Tower) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var parts := _bent_parts(tower)
	if parts.is_empty():
		return out
	for i in tower.floors:
		var m := ArrayMesh.new()
		m.set_meta("model", true)
		out.append(m)
	for p in parts:
		var m := out[int(p["floor"])]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p["arrays"], [], _lods_of(p["mesh"], p["surface"]))
		m.surface_set_material(m.get_surface_count() - 1, (p["mesh"] as ArrayMesh).surface_get_material(p["surface"]))
	return out


## Les pièces de `tower` pliées à sa forme : celles que prepare_tower a calculées d'avance, sinon sur place.
static func _bent_parts(tower: Tower) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	if int(_next.get("floors", -1)) == tower.floors:
		WorkerThreadPool.wait_for_task_completion(_next["task"])
		parts = _next["parts"]
		_next = {}
	else:
		parts = _tower_pieces(tower)
		for p in parts:
			p["arrays"] = _source(p["mesh"], p["surface"])
		# Sur tous les cœurs : un étage perdu n'est pas calculé d'avance, et une grande tour gelait la cité.
		if not parts.is_empty():
			WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(k: int) -> void:
				_bend_arrays(parts[k]["arrays"], parts[k]["how"]), parts.size(), -1, true, "tour"))
	return parts


## Les surfaces cuites déjà lues : leurs tableaux et leurs niveaux de détail. Les relire sur la carte graphique à
## chaque étage (136 fois pour une haute tour, alors qu'il n'y a qu'une douzaine d'étages cuits) coûtait cher.
static var _read: Dictionary = {}


static func _read_surface(m: ArrayMesh, si: int) -> Dictionary:
	var key := "%d:%d" % [m.get_instance_id(), si]
	if not _read.has(key):
		var lods := {}
		var d: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), si)
		var wide := int(d.get("index_count", 0)) > 0 and (d["index_data"] as PackedByteArray).size() / int(d["index_count"]) >= 4
		for l: Dictionary in d.get("lods", []):
			var raw: PackedByteArray = l["index_data"]
			var idx := PackedInt32Array()
			if wide:
				idx = raw.to_int32_array()
			else:
				idx.resize(raw.size() / 2)
				for k in idx.size():
					idx[k] = raw.decode_u16(k * 2)
			lods[float(l["edge_length"])] = idx
		_read[key] = {"mesh": m, "arrays": m.surface_get_arrays(si), "lods": lods}
	return _read[key]


## Les tableaux de la surface, à plier : _bend_arrays écrit dans les sommets, les normales et les tangentes, donc
## chaque étage en reçoit sa copie (un tableau compact se partage, il ne se copie pas tout seul). Le reste
## (couleurs, UV, triangles) ne change pas et reste partagé entre les étages.
static func _source(m: ArrayMesh, si: int) -> Array:
	var out: Array = (_read_surface(m, si)["arrays"] as Array).duplicate()
	for a: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT]:
		if out[a] != null:
			out[a] = out[a].duplicate()
	return out


## Les niveaux de détail de la surface, tels que l'import les a calculés : ses indices allégés par longueur
## d'arête. Plier un étage déplace ses sommets sans changer ses triangles : ils restent bons.
static func _lods_of(m: ArrayMesh, si: int) -> Dictionary:
	return _read_surface(m, si)["lods"]


## Babylone émaillée (docs/da-batiments.md) : une ceinture de briques lapis aux lions d'or, un étage sur trois.
## Le jeu la pose devant le tambour, elle n'est pas cuite dans tower.glb : la tour n'est pas à recuire, et « un sur
## trois » se compte en étages du jeu, pas en étages cuits. Sa tuile : tools/da-batiments/frise_tour.py.
## Dans l'appli, elle vient avec l'âge du lapis (KingdomView._dress) ; les mêmes lions gardent les portes (Rampart).
const BAND_EVERY := 3
const BAND_Y := Vector2(0.5, 1.25)   ## son bas et son haut dans l'étage, sous la couronne
const BAND_OUT := 0.12               ## son relief : les briques qui dépassent du tambour restent dessous
const BAND_OUT_R := 0.012            ## et un peu plus sur un gros tambour, où elles dépassent davantage
const BAND_EDGE := 0.045             ## son chanfrein
const BAND_TILE := 1.5               ## un lion et son vide, en mètres (la largeur de la tuile)
const BAND_TEX := "res://textures/babylone_frise.png"
static var _band_mat: ShaderMaterial


static func lion_mat() -> ShaderMaterial:
	if _band_mat == null:
		var src := StandardMaterial3D.new()
		if ResourceLoader.exists(BAND_TEX):
			var img := (load(BAND_TEX) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			src.albedo_texture = ImageTexture.create_from_image(img)
		_band_mat = _clay(src)
	return _band_mat


## Les ceintures des étages `from` à `to` (exclu), en tableaux ; vide s'il n'y en a pas. Se calcule aussi sur un autre fil.
static func lion_arrays(tower: Tower, from: int, to: int) -> Array:
	if tower.floors < 2 or to <= from or range(from, to).all(func(i: int) -> bool: return i % BAND_EVERY != 1):
		return []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)    # pas une lampe (l'alpha de la couleur de sommet, clay.gdshaderinc)
	var vc := BAND_EDGE / (BAND_Y.y - BAND_Y.x)
	for i in range(from, to):
		if i % BAND_EVERY != 1:
			continue
		var wall := tower.floor_radius(i) * 1.014 - 0.02    # le tambour, son ventre compris, un peu en dedans
		var r := wall * (1.0 + BAND_OUT_R) + 0.02 + BAND_OUT
		var lions := maxi(roundi(TAU * r / BAND_TILE), 3)
		var seg := maxi(ceili(TAU / lions / 0.17), 1)        # des pans de 10° au plus
		var y0 := i * Tower.H + BAND_Y.x
		var y1 := i * Tower.H + BAND_Y.y
		# Le profil, du bas au haut : (rayon, hauteur, v de la tuile).
		var prof := [Vector3(wall, y0, 1.0), Vector3(r, y0 + BAND_EDGE, 1.0 - vc), Vector3(r, y1 - BAND_EDGE, vc), Vector3(wall, y1, 0.0)]
		for t in lions:
			for s in seg:
				var a := TAU * (t + float(s) / seg) / lions
				var b := TAU * (t + float(s + 1) / seg) / lions
				var da := Vector3(cos(a), 0, sin(a))
				var db := Vector3(cos(b), 0, sin(b))
				var ua := float(s) / seg
				var ub := float(s + 1) / seg
				for k in 3:
					var p: Vector3 = prof[k]
					var q: Vector3 = prof[k + 1]
					# La normale du pan : droite sur la face, vers le haut ou le bas sur un chanfrein.
					var slope := Vector2(q.y - p.y, p.x - q.x).normalized()
					var na := da * slope.x + Vector3.UP * slope.y
					var nb := db * slope.x + Vector3.UP * slope.y
					var pts := [da * p.x + Vector3.UP * p.y, db * p.x + Vector3.UP * p.y, db * q.x + Vector3.UP * q.y, da * q.x + Vector3.UP * q.y]
					var uvs := [Vector2(ua, p.z), Vector2(ub, p.z), Vector2(ub, q.z), Vector2(ua, q.z)]
					var nrm := [na, nb, nb, na]
					for c in [0, 1, 2, 0, 2, 3]:
						st.set_normal(nrm[c])
						st.set_uv(uvs[c])
						st.add_vertex(pts[c])
	return st.commit_to_arrays()


## Les étages cuits de `tower`, surface par surface, et comment plier chacun (_bend_arrays). Vide sans modèle.
static func _tower_pieces(tower: Tower) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if mesh("tower", "base") == null or mesh("tower", "niveau_0") == null:
		return out
	for i in tower.floors:
		var k := Tower.level_of(tower.floor_radius(i))
		var node := "base" if i == 0 else "niveau_%d" % k
		var f := mesh("tower", node)
		if f == null:
			return []
		var ib := 0 if i == 0 else 2
		var rb := Tower.R0 if i == 0 else Tower.level_radius(k)
		var how := _place(tower, i, ib, rb)
		for m: ArrayMesh in [f, mesh("tower", node + "_fin") if i == tower.floors - 1 else null]:
			if m:
				for si in m.get_surface_count():
					out.append({"mesh": m, "surface": si, "how": how, "floor": i})
	return out


## Comment poser en étage `i` de `tower` un étage cuit (l'étage `ib` d'une colonne de rayon `rb`) : tourné d'un
## tiers de tour par étage d'écart, pour que sa rampe continue celle d'en dessous ; le tambour poussé à son
## rayon ; la rampe, au-delà de la couronne, poussée sur la pente de la tour, de son départ à son arrivée.
## Entre les deux (le dessus des marches, le dessous du ruban qui rentre dans le mur), un fondu.
static func _place(tower: Tower, i: int, ib: int, rb: float) -> PackedFloat64Array:
	var o_baked := rb + Tower.ramp_w(rb)
	return PackedFloat64Array([i * Tower.H, (i - ib) * Tower.TURNS_PER_FLOOR * TAU, Tower.A0 + ib * Tower.TURNS_PER_FLOOR * TAU,
		rb * 1.035 + 0.14, tower.floor_radius(i) - rb,
		tower.ramp_outer(i * Tower.H) - o_baked, tower.ramp_outer((i + 1) * Tower.H) - o_baked])


## Plie les sommets de `arrays` sur place. `how`, dans l'ordre : montés de `dy` et tournés de `turn` autour de l'axe
## de la tour, chaque sommet écarté de l'axe : de `d` en dedans du rayon `blend`, et au-delà (la rampe) de `o0` au
## départ à `o1` à l'arrivée, selon l'angle compté depuis `a0` (un tiers de tour par étage). Rien que du calcul :
## tourne aussi sur un autre fil (prepare_tower).
static func _bend_arrays(arrays: Array, how: PackedFloat64Array) -> void:
	var dy := how[0]
	var turn := how[1]
	var a0 := how[2]
	var blend := how[3]
	var d := how[4]
	var o0 := how[5]
	var o1 := how[6]
	var span := Tower.TURNS_PER_FLOOR * TAU
	var c := cos(turn)
	var s := sin(turn)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nrm = arrays[Mesh.ARRAY_NORMAL]
	var tng = arrays[Mesh.ARRAY_TANGENT]
	for k in v.size():
		var p := v[k]
		var rho := sqrt(p.x * p.x + p.z * p.z)
		if rho > 0.001:
			var off := d
			var lam := smoothstep(blend, blend + 0.15, rho)
			if lam > 0.0:
				var t := fposmod(atan2(p.z, p.x) - a0, TAU) / span
				if t > 2.0:
					t -= 3.0
				off = lerpf(d, lerpf(o0, o1, clampf(t, 0.0, 1.5)), lam)
			var f := (rho + off) / rho
			p.x *= f
			p.z *= f
		v[k] = Vector3(p.x * c - p.z * s, p.y + dy, p.x * s + p.z * c)
		if nrm is PackedVector3Array:
			var n: Vector3 = nrm[k]
			nrm[k] = Vector3(n.x * c - n.z * s, n.y, n.x * s + n.z * c)
		if tng is PackedFloat32Array:
			var tx: float = tng[k * 4]
			var tz: float = tng[k * 4 + 2]
			tng[k * 4] = tx * c - tz * s
			tng[k * 4 + 2] = tx * s + tz * c
	arrays[Mesh.ARRAY_VERTEX] = v
	if nrm is PackedVector3Array:
		arrays[Mesh.ARRAY_NORMAL] = nrm
	if tng is PackedFloat32Array:
		arrays[Mesh.ARRAY_TANGENT] = tng


## Le mur de briques de l'étage en chantier de `tower` (models.py, site_wall), ou null. Toujours au même endroit
## vu de l'accueil : au rayon du futur tambour, mais jamais sur la couronne du tambour qui le porte.
static func site_wall(tower: Tower) -> ArrayMesh:
	var n := tower.floors
	if n < 1:
		return null
	var r_out := _wall_r(tower)
	var k := Tower.level_of(r_out + 0.02 + Tower.WALL_IN)
	var key := "mur:%d:%.3f" % [k, r_out]
	if _cache.has(key):
		return _cache[key]
	var src := mesh("tower", "mur_%d" % k)
	if src == null:
		return null
	var out := ArrayMesh.new()
	var off := r_out - (Tower.level_radius(k) - 0.02 - Tower.WALL_IN)
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		_bend_arrays(arrays, PackedFloat64Array([0.0, 0.0, 0.0, 1e6, off, off, off]))
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	out.set_meta("model", true)
	_cache[key] = out
	return out


static func _wall_r(tower: Tower) -> float:
	return minf(tower.radius_at(tower.floors * Tower.H) - 0.02, tower.floor_radius(tower.floors - 1) * 0.984 - 0.23)


## Le modèle coupé à `ratio` de sa hauteur (les murs d'un chantier, sans le toit). null si `m` n'est pas
## un modèle : les formes faites en code n'ont pas de texture à reprendre.
static func cut(m: Mesh, ratio: float) -> ArrayMesh:
	if not is_model(m):
		return null
	var key := "cut:%d:%.2f" % [m.get_instance_id(), ratio]
	if _cache.has(key):
		return _cache[key]
	if _site_shader == null:
		_site_shader = load("res://shaders/clay_site.gdshader")
	var aabb := m.get_aabb()
	var out := (m as ArrayMesh).duplicate() as ArrayMesh
	for s in out.get_surface_count():
		var src := out.surface_get_material(s) as ShaderMaterial
		var mat := ShaderMaterial.new()
		mat.shader = _site_shader
		if src:
			mat.set_shader_parameter("albedo_tex", src.get_shader_parameter("albedo_tex"))
		mat.set_shader_parameter("clip_y", m.get_meta("family")["cut"] if m.has_meta("family") else aabb.position.y + aabb.size.y * ratio)
		out.surface_set_material(s, mat)
	out.set_meta("model", true)
	_cache[key] = out
	return out


## Le haut d'un modèle : le milieu de ce qui touche presque son sommet, et la place qu'il y a (le petit côté), en
## mètres. Un parapet donne tout le toit, un dôme un point.
static func roof(m: Mesh) -> Dictionary:
	var key := "roof:%d" % m.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var top := m.get_aabb().end.y
	var lo := Vector3(INF, top, INF)
	var hi := Vector3(-INF, top, -INF)
	for s in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if v.y > top * 0.93:
				lo = Vector3(minf(lo.x, v.x), top, minf(lo.z, v.z))
				hi = Vector3(maxf(hi.x, v.x), top, maxf(hi.z, v.z))
	var out := {"at": (lo + hi) * 0.5, "room": minf(hi.x - lo.x, hi.z - lo.z)}
	_cache[key] = out
	return out


## La hauteur d'un modèle à la verticale d'un point de son repère (x, z), 0 s'il n'y a rien.
static func height_at(m: Mesh, p: Vector2) -> float:
	var key := "height:%d:%.2f:%.2f" % [m.get_instance_id(), p.x, p.y]
	if _cache.has(key):
		return _cache[key]
	var out := 0.0
	var f := m.get_faces()
	for k in range(0, f.size(), 3):
		var a := f[k]
		var b := f[k + 1]
		var c := f[k + 2]
		if maxf(a.y, maxf(b.y, c.y)) <= out or not Geometry2D.point_is_inside_triangle(p, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)):
			continue
		var hit = Plane(a, b, c).intersects_ray(Vector3(p.x, 1000.0, p.y), Vector3.DOWN)
		if hit != null:
			out = maxf(out, (hit as Vector3).y)
	_cache[key] = out
	return out


## Ce qui reste debout d'un modèle tombé : lui, plein de suie, sans rien au-dessus de `height` mètres.
static func stump(m: Mesh, height: float) -> ArrayMesh:
	var key := "stump:%d:%.2f" % [m.get_instance_id(), height]
	if _cache.has(key):
		return _cache[key]
	var base := hurt(m, 2)
	if base == null:
		return null
	var out := base.duplicate() as ArrayMesh
	for s in out.get_surface_count():
		var mat := out.surface_get_material(s).duplicate() as ShaderMaterial
		mat.set_shader_parameter("bite_r", 0.0)
		mat.set_shader_parameter("clip_y", height)
		out.surface_set_material(s, mat)
	_cache[key] = out
	return out


## Les variantes d'un maillage qui n'existe plus (une maison qui a changé, Homes.keep_only).
static func forget(m: Mesh) -> void:
	var id := ":%d" % m.get_instance_id()
	for key: String in _cache.keys():
		if key.contains(id):
			_cache.erase(key)


## Le modèle abîmé (clay_hurt.gdshader) : `level` 1 abîmé (suie, fissures, une fenêtre sur deux
## éteinte), 2 très abîmé (plus de suie, fenêtres noires, un morceau de toit arraché à un coin).
## null si `m` n'est pas un modèle : on garde alors la suie posée par-dessus (damaged.gdshader).
static func hurt(m: Mesh, level: int) -> ArrayMesh:
	if not is_model(m):
		return null
	var key := "hurt:%d:%d" % [m.get_instance_id(), level]
	if _cache.has(key):
		return _cache[key]
	if _hurt_shader == null:
		_hurt_shader = load("res://shaders/clay_hurt.gdshader")
	var aabb := m.get_aabb()
	var out := (m as ArrayMesh).duplicate() as ArrayMesh
	for s in out.get_surface_count():
		var src := out.surface_get_material(s) as ShaderMaterial
		var mat := ShaderMaterial.new()
		mat.shader = _hurt_shader
		if src:
			mat.set_shader_parameter("albedo_tex", src.get_shader_parameter("albedo_tex"))
		mat.set_shader_parameter("hurt", float(level))
		mat.set_shader_parameter("span_y", Vector2(aabb.position.y, aabb.end.y))
		if level >= 2:
			# Au coin du faîte : de là, la morsure prend le toit sans descendre dans les murs.
			var top := aabb.end
			mat.set_shader_parameter("bite_at", Vector3(
				lerpf(aabb.position.x, top.x, 0.8), top.y - aabb.size.y * 0.05, lerpf(aabb.position.z, top.z, 0.75)))
			mat.set_shader_parameter("bite_r", minf(aabb.size.x, aabb.size.z) * 0.42)
			if m.has_meta("family"):
				var bite: Vector4 = m.get_meta("family")["bite"]
				mat.set_shader_parameter("bite_at", Vector3(bite.x, bite.y, bite.z))
				mat.set_shader_parameter("bite_r", bite.w)
		out.surface_set_material(s, mat)
	out.set_meta("model", true)
	_cache[key] = out
	return out


static func _clay(src: Material) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/clay.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	if src is BaseMaterial3D:
		m.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
	return m
