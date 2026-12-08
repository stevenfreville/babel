class_name Models
extends RefCounted
## Modèles faits dans Blender (tools/blender/models.py), rangés dans game/models/ en glb.
## Chaque objet arrive avec sa texture cuite (couleur et ombres douces) ; on lui donne clay.gdshader.
## Un modèle absent : on garde la forme faite en code.

const ON := true
## Modèles Meshy (tools/blender/meshy_import.py) qui remplacent un objet de models.py quand ils existent.
const SWAP := {"tower:chantier": ["echafaudage", "echafaudage"]}

static var _cache := {}
static var _shader: Shader
static var _site_shader: Shader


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
		var root: Node = (load(path) as PackedScene).instantiate()
		var mi := root.find_child(node, true, false) as MeshInstance3D
		if mi:
			out = (mi.mesh as ArrayMesh).duplicate()
			for s in out.get_surface_count():
				out.surface_set_material(s, _clay(mi.get_active_material(s)))
			out.set_meta("model", true)
		root.free()
	_cache[key] = out
	return out


static func is_model(m: Mesh) -> bool:
	return m != null and m.has_meta("model")


## La tour entière en un maillage : les étages, chacun avec sa texture. null sans modèle.
## Plus haut que les étages exportés, la tour est une colonne : on reprend les derniers, en gardant
## le même angle de rampe (il revient tous les 1 / TURNS_PER_FLOOR étages).
static func tower_body(floors: int) -> ArrayMesh:
	if mesh("tower", "etage_0") == null:
		return null
	var n := 0
	while mesh("tower", "etage_%d" % n) != null:
		n += 1
	var period := roundi(1.0 / Tower.TURNS_PER_FLOOR)
	var out := ArrayMesh.new()
	for i in floors:
		var k := i
		while k >= n and k - period >= 0:
			k -= period
		var f := mesh("tower", "etage_%d" % k)
		if f == null:
			return null
		_append(out, f, i * Tower.H)
	out.set_meta("model", true)
	return out


static func _append(out: ArrayMesh, m: ArrayMesh, dy: float) -> void:
	for s in m.get_surface_count():
		var arrays := m.surface_get_arrays(s)
		if dy != 0.0:
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in v.size():
				v[k].y += dy
			arrays[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))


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
		mat.set_shader_parameter("clip_y", aabb.position.y + aabb.size.y * ratio)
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
