class_name RuinMarks
extends Node3D
## La trace des calamités sur les ruines (docs/calamites.md, « Les calamités ») : chaque ruine garde
## la marque de ce qui l'a abattue (`struck` dans l'état envoyé par l'appli), jusqu'à ce qu'on la relève.
## Seulement visuel : le lendemain matin, la cité raconte la soirée sans un mot.
##   fire  : le sol noirci de suie, et un filet de fumée (des braises la nuit) ;
##   sand  : du sable amassé contre la ruine, du côté d'où venait la tempête, et un éventail pâle ;
##   quake : le sol fendu autour d'elle ;
##   flood : une traînée de boue et une flaque où se reflète le ciel.
## Les marques au sol sont des carrés plats dessinés en un seul maillage (shaders/ruin_mark.gdshader) ;
## les dunes de sable, un maillage de la matière de la cité.

var fx: Fx
var mat: ShaderMaterial          ## la matière de la cité (couleurs par sommet), pour le sable amassé
var windward := Vector3.RIGHT    ## d'où venait la tempête, à plat (le sable s'amasse de ce côté)
var _decals: MeshInstance3D
var _mounds: MeshInstance3D
var _smoke := {}                 ## id de la ruine -> [fumée, braises]
var _key := ""

const KINDS := ["fire", "sand", "quake", "flood"]


func setup(p_fx: Fx, p_mat: ShaderMaterial) -> void:
	fx = p_fx
	mat = p_mat
	var decal_mat := ShaderMaterial.new()
	decal_mat.shader = load("res://shaders/ruin_mark.gdshader")
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	decal_mat.set_shader_parameter("noise_tex", tex)
	_decals = MeshInstance3D.new()
	_decals.material_override = decal_mat
	_decals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_decals)
	_mounds = MeshInstance3D.new()
	_mounds.material_override = mat
	add_child(_mounds)


## Redessine les traces d'après les bâtiments de l'état (les ruines marquées `struck`).
func update(buildings: Array) -> void:
	var marked: Array = []
	for b in buildings:
		if b is Dictionary and b.get("state", "") == "ruin" and KINDS.has(b.get("struck", "")):
			marked.append(b)
	var key := JSON.stringify(marked)
	if key == _key:
		return
	_key = key
	_draw(marked)


func _draw(marked: Array) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mounds := 0
	var keep := {}
	for b: Dictionary in marked:
		# Le repère de la ruine : tourné avec sa parcelle sur un plan en éventail.
		var f := KingdomMap.frame_of(b)
		var c := f.origin
		var w := KingdomMap.half_of(b).x * 2.0
		var wd := KingdomMap.half_of(b).y * 2.0
		var kind: String = b["struck"]
		var seed := fposmod(int(b["id"]) * 0.6180339, 1.0)
		# Le carré au sol déborde de la ruine : la marque se voit autour d'elle.
		var half := Vector2(w, wd) * 0.5 * (2.0 if kind == "fire" else 1.9 if kind == "sand" else 1.7)
		var base := verts.size()
		var y := 0.12   # au-dessus des dalles de la place (0,1 m au plus)
		verts.append_array(PackedVector3Array([
			c + f.basis * Vector3(-half.x, y, -half.y), c + f.basis * Vector3(half.x, y, -half.y),
			c + f.basis * Vector3(half.x, y, half.y), c + f.basis * Vector3(-half.x, y, half.y)]))
		uvs.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
		var col := Color((KINDS.find(kind) + 0.5) / 4.0, seed, 0, 1)
		cols.append_array(PackedColorArray([col, col, col, col]))
		idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		if kind == "sand":
			# À moitié sous le sable : la dune s'appuie sur le côté d'où soufflait la tempête.
			_mound(st, c + windward * minf(w, wd) * 0.36, w * 0.55, wd * 0.55, minf(w, wd) * 0.34, seed, f.basis)
			mounds += 1
		elif kind == "fire":
			keep[int(b["id"])] = c
	# Le maillage des marques.
	if verts.is_empty():
		_decals.mesh = null
	else:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_decals.mesh = m
	if mounds > 0:
		st.generate_normals()
		_mounds.mesh = st.commit()
	else:
		_mounds.mesh = null
	# Les ruines du feu fument encore : un filet de fumée sombre, et des braises la nuit.
	for id in _smoke.keys():
		if not keep.has(id):
			for e: Fx.Emitter in _smoke[id]:
				fx.drop(e)
			_smoke.erase(id)
	for id in keep:
		if _smoke.has(id):
			continue
		var p: Vector3 = keep[id] + Vector3(0, 0.9, 0)
		var grey := Color(0.32, 0.29, 0.28)
		_smoke[id] = [
			fx.emitter({
				"kind": "smoke", "amount": 7, "life": 5.5, "size": 0.85, "pos": p, "sphere": 0.35,
				"dir": Vector3.UP, "spread": 12.0, "vmin": 0.3, "vmax": 0.55, "gravity": Vector3(0.16, 0.05, 0.06),
				"smin": 0.9, "smax": 1.5, "from": 0.3, "to": 1.1, "turn": 0.6,
				"ramp": fx._ramp([Color(grey, 0), Color(grey, 0.42), Color(grey, 0)], [0.0, 0.25, 1.0]),
			}),
			fx.emitter(fx._ember({"amount": 5, "life": 1.8, "size": 0.1, "pos": p - Vector3(0, 0.6, 0), "sphere": 0.5})),
		]


## Une dune de sable amassé : un dôme bas et mou, allongé, plus haut au centre, couleur du sable.
func _mound(st: SurfaceTool, c: Vector3, rx: float, rz: float, h: float, seed: float, turn := Basis()) -> void:
	const RINGS := 6
	const SEGS := 18
	var top := Color("#dcc19a")
	var foot := Color("#cfae84")
	var ring_pts: Array = []
	for r in RINGS + 1:
		var row: Array = []
		var k := float(r) / RINGS
		for s in SEGS:
			var a := TAU * s / SEGS
			var wob := 1.0 + 0.12 * sin(a * 3.0 + seed * 17.0) + 0.06 * sin(a * 5.0 + seed * 5.0)
			var x := cos(a) * rx * k * wob
			var z := sin(a) * rz * k * wob
			var y := h * pow(maxf(1.0 - k * k, 0.0), 1.4) - 0.02
			row.append([c + turn * Vector3(x, y, z), foot.lerp(top, 1.0 - k)])
		ring_pts.append(row)
	var apex := c + Vector3(0, h, 0)
	for s in SEGS:
		var p1: Array = ring_pts[1][s]
		var p2: Array = ring_pts[1][(s + 1) % SEGS]
		st.set_color(top)
		st.add_vertex(apex)
		st.set_color(p1[1])
		st.add_vertex(p1[0])
		st.set_color(p2[1])
		st.add_vertex(p2[0])
	for r in range(1, RINGS):
		for s in SEGS:
			var a0: Array = ring_pts[r][s]
			var a1: Array = ring_pts[r][(s + 1) % SEGS]
			var b0: Array = ring_pts[r + 1][s]
			var b1: Array = ring_pts[r + 1][(s + 1) % SEGS]
			for q in [a0, b1, a1, a0, b0, b1]:
				st.set_color(q[1])
				st.add_vertex(q[0])
