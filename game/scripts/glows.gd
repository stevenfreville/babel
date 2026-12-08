class_name Glows
extends MeshInstance3D
## Les lueurs de la nuit, comme sur la maquette : un halo sur chaque torche de la rampe de la tour, la
## bouche rougeoyante des fours et une flaque de lumière chaude au sol devant eux. Un seul maillage de
## quads animé par shaders/glow.gdshader (pas de MultiMesh ni de lumières : rien de cher sur le Pixel).
## Invisible le jour (le shader suit `night`).

const TORCH := Color(1.0, 0.62, 0.26, 1.0)
const KILN := Color(1.0, 0.45, 0.16, 1.0)

var _spots: Array = []   ## [position, taille, teinte, au sol]


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/glow.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Refait toutes les lueurs : les torches de la tour et les fours (leurs centres au sol).
func rebuild(torches: PackedVector3Array, kilns: Array[Vector3]) -> void:
	_spots.clear()
	for p in torches:
		_spots.append([p + Vector3(0, 0.08, 0), 1.1, TORCH, false])
	for k in kilns:
		_spots.append([k + Vector3(0, 0.55, 0), 2.6, KILN, false])
		_spots.append([k, 6.0, Color(KILN, 1.6), true])
	_build()


func _build() -> void:
	var n := _spots.size()
	if n == 0:
		mesh = null
		return
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(n * 4)
	uvs.resize(n * 4)
	uv2s.resize(n * 4)
	cols.resize(n * 4)
	idx.resize(n * 6)
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in n:
		var s: Array = _spots[i]
		var p: Vector3 = s[0]
		var seed := 0.1 + float(i % 97) / 97.0
		var info := Vector2(s[1], -seed if s[3] else seed)
		for k in 4:
			verts[i * 4 + k] = p
			uvs[i * 4 + k] = corners[k]
			uv2s[i * 4 + k] = info
			cols[i * 4 + k] = s[2]
		var b := i * 4
		var o := i * 6
		idx[o] = b
		idx[o + 1] = b + 1
		idx[o + 2] = b + 2
		idx[o + 3] = b
		idx[o + 4] = b + 2
		idx[o + 5] = b + 3
		lo = lo.min(p)
		hi = hi.max(p)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	# Les sommets sont aux centres : la vraie boîte est plus grande de la taille des halos.
	custom_aabb = AABB(lo - Vector3(3, 3, 3), hi - lo + Vector3(6, 6, 6))
