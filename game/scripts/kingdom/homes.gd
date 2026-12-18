class_name Homes
extends RefCounted
## Les maisons, toutes différentes (Steven, 16 décembre : « un truc un peu plus organique et hétérogène »). Chacune est
## assemblée avec les pièces de models/kit-maisons.glb (tools/blender/pieces.py), cuites une fois pour toutes.
##
## La graine d'une maison est son id : elle fixe sa parcelle (cour devant, en L ou de côté), sa suite de gestes (une pièce
## de plus, un étage de plus) et ses teintes. Son niveau dit jusqu'où la suite est jouée : la même maison grandit, elle
## n'en devient pas une autre. Ce qui l'entoure (« near ») se voit sur elle : un jardin lui donne de la verdure, un marché
## ses toiles et un étal, une fontaine un bassin et un filet d'émail, une statue des créneaux, puis une coupole.
##
## Repère : le milieu de la parcelle à l'origine, la rue vers +z, en mètres. Tout se calcule sans nœud ni scène.
##
## Depuis le 18 décembre, les cinq maisons faites à la main (tools/blender/maison_b1.py à maison_b5.py) prennent la place
## du kit, une par niveau : la cabane, la maison de bois, la maison de brique, la grande maison de brique, la maison de
## marbre. Le kit ne sert plus qu'au niveau dont le modèle manque. Une maison sur deux est retournée en miroir : deux
## voisines du même niveau ne sont pas tout à fait les mêmes.

const KIT := "kit-maisons"
const HAND := ["maison-b1", "maison-b2", "maison-b3", "maison-b4", "maison-b5"]
## Ce que le jeu doit savoir de chacune, relevé sur son script (repère du jeu, avant le miroir) : ses volumes de murs sans
## le jardin [x0, x1, z0, z1, haut] (ombres, fondations du chantier), le seuil devant sa porte (x, z), le haut de son toit
## (l'échafaudage s'y arrête), où se pose la dernière brique et la place qu'il y a, la hauteur de ses murs à mi-chantier,
## et le morceau de toit qu'arrache une calamité (x, haut, z, rayon).
const HAND_FACTS := [
	{"vols": [[-0.95, 0.95, -0.95, 0.75, 1.65]], "step": Vector2(0.0, 1.05), "top": 2.0,
		"lay": Vector3(0.0, 1.98, -0.1), "room": 0.3, "cut": 0.95, "bite": Vector4(0.4, 1.7, -0.5, 0.45)},
	{"vols": [[-0.76, 1.0, -1.24, 0.52, 1.75], [-0.76, 1.0, 0.52, 1.07, 1.45]], "step": Vector2(0.54, 1.4), "top": 1.72,
		"lay": Vector3(-0.28, 1.68, 0.04), "room": 0.7, "cut": 1.0, "bite": Vector4(0.55, 1.6, -0.6, 0.5)},
	{"vols": [[-1.03, 1.27, -1.35, 0.95, 1.85], [-1.35, -0.97, -0.45, 0.9, 1.0]], "step": Vector2(0.12, 1.25), "top": 1.85,
		"lay": Vector3(0.3, 1.55, -0.4), "room": 0.9, "cut": 1.0, "bite": Vector4(0.85, 1.75, -0.9, 0.55)},
	{"vols": [[-0.93, 1.03, -1.1, 0.86, 2.44], [-0.93, 1.13, 0.86, 1.41, 1.5], [0.33, 1.04, 0.16, 0.87, 3.6]],
		"step": Vector2(0.1, 1.16), "top": 3.4, "lay": Vector3(-0.3, 2.2, -0.4), "room": 0.6, "cut": 1.06,
		"bite": Vector4(-0.5, 2.35, -0.6, 0.5)},
	{"vols": [[-0.38, 1.15, -1.31, 1.22, 2.09], [-1.17, -0.38, -1.31, -0.15, 2.09], [-0.29, 0.61, -1.23, -0.15, 3.19]],
		"step": Vector2(0.36, 1.52), "top": 3.2, "lay": Vector3(-1.0, 2.05, -0.35), "room": 0.5, "cut": 1.38,
		"bite": Vector4(0.8, 2.0, 0.75, 0.5)},
]
const HALF := Vector2(1.95, 1.62)   ## la demi-parcelle que les murs ne dépassent pas (emprise : 4,2 × 3,6 m)
const PAN_W := 0.9                  ## un pan de mur du kit : sa largeur, et 1 m de haut
const FIRST := 1.12                 ## la hauteur d'une maison d'un étage, bord de toit compris
const FLOOR := 0.92                 ## chaque étage de plus
const RIM := 0.27                   ## le bord du toit, au-dessus du mur
const SOL := 0.16                   ## la terrasse, au-dessus du mur
const EDGE := 0.16                  ## l'épaisseur du bord
const ROUND := 0.05                 ## l'angle arrondi des murs
const NEUTRAL := 0.945              ## le blanc des pièces à teinter (NEUTRE, pieces.py)

enum Near { GARDEN = 1, MARKET = 2, FOUNTAIN = 4, STATUE = 8 }

## Les murs, du plus chaud au plus clair, et le sol de leur terrasse. Les deux derniers : la pierre claire des grandes.
const WALLS := ["#c58a57", "#cf9d66", "#d3a878", "#bb7c5d", "#c99a6f", "#dcc59c", "#d9bd90"]
const BRICKS := ["#b5734f", "#c08a5e", "#a96a4e"]
const FLOORS := {"#dcc59c": "#d4b98b", "#d9bd90": "#d4b98b"}
const FLOOR_CLAY := "#c58a57"
const CLOTHS := ["#dfcca6", "#b27b67", "#8494ab", "#a3a877", "#c9a063"]
const FLOWERS := ["#cf8f92", "#ecdfc0", "#a897bd", "#dba681"]

## Combien de gestes à chaque niveau, en plus des deux ou trois du départ.
const GROWTH := [0, 2, 4, 6, 9]

static var _parts := {}       ## pièce -> {"v", "n", "uv", "i", "code"} (tableaux du modèle), ou null si elle manque
static var _tints := {}       ## pièce et teintes -> PackedColorArray
static var _made := {}        ## clé d'une maison -> ce que rend build()
static var _meshes := {}      ## clé d'une maison -> son maillage seul (chantier, dégâts, fantôme, dernière brique)
static var _hand := {}        ## niveau et miroir -> ce que rend build() pour une maison faite à la main
static var _mat: ShaderMaterial
static var _lock := Mutex.new()   ## les maisons se montent sur plusieurs fils à la fois (merge_tiles)


static func ready() -> bool:
	return _hand_mesh(1) != null or Models.mesh(KIT, "pan") != null


## Le modèle fait à la main d'un niveau, ou null s'il manque.
static func _hand_mesh(level: int) -> ArrayMesh:
	var file: String = HAND[clampi(level, 1, HAND.size()) - 1]
	return Models.mesh(file, file.replace("-", "_"))


## Le kit ne se lit que s'il manque un des modèles faits à la main : sinon il prendrait de la mémoire pour rien.
static func _kit_needed() -> bool:
	for k in HAND.size():
		if _hand_mesh(k + 1) == null:
			return true
	return false


## Une maison sur deux, retournée : la graine en décide, elle ne change pas d'un niveau à l'autre.
static func _mirror(id: int) -> bool:
	return _rng(id, 9).randf() < 0.5


## Une maison de l'appli : son niveau, et ce qui l'entoure. Sans « near », on le déduit du niveau et de la graine.
static func is_home(b: Dictionary) -> bool:
	return String(b.get("type", "")) == "house" and b.has("home") and ready()


## Un niveau gardé d'une ancienne amélioration n'a pas toujours ses belles choses autour : on complète avec la graine.
static func near_of(b: Dictionary) -> int:
	var out := int(b.get("near", 0))
	var bits := [Near.GARDEN, Near.MARKET, Near.FOUNTAIN, Near.STATUE].filter(func(q: int) -> bool: return out & q == 0)
	var r := _rng(int(b["id"]), 71)
	while 4 - bits.size() < clampi(int(b.get("home", 1)), 1, 5) - 1:
		var q := r.randi() % bits.size()
		out |= int(bits[q])
		bits.remove_at(q)
	return out


static func key_of(b: Dictionary) -> String:
	return "%d:%d:%d" % [int(b["id"]), clampi(int(b.get("home", 1)), 1, 5), near_of(b)]


## La maison de `b`, assemblée : {"v", "n", "uv", "c", "i"} ses tableaux, "box" sa boîte, "top" sa hauteur, "door" son
## seuil, "lay" où se pose sa dernière brique et "room" la place qu'il y a, "cut" et "bite" pour son chantier et ses dégâts.
static func of(b: Dictionary) -> Dictionary:
	var key := key_of(b)
	_lock.lock()
	var out = _made.get(key)
	_lock.unlock()
	if out == null:
		out = build(int(b["id"]), clampi(int(b.get("home", 1)), 1, 5), near_of(b))
		_lock.lock()
		_made[key] = out
		_lock.unlock()
	return out


## Oublie les maisons qui ne sont plus dans la cité.
static func keep_only(list: Array) -> void:
	var live := {}
	for b: Dictionary in list:
		if String(b["type"]) == "house" and b.has("home"):
			live[key_of(b)] = true
	for key: String in _made.keys():
		if not live.has(key):
			_made.erase(key)
			if _meshes.has(key):
				Models.forget(_meshes[key])
				_meshes.erase(key)


static func material() -> Material:
	if _mat == null:
		_mat = (Models.mesh(KIT, "pan") as ArrayMesh).surface_get_material(0)
	return _mat


## La maison seule, en un maillage : pour ce qui ne se fond pas dans la ville (chantier, dégâts, fantôme, fête).
static func mesh(b: Dictionary) -> ArrayMesh:
	var key := key_of(b)
	if not _meshes.has(key):
		var h := of(b)
		var m := _commit(h["v"], h["n"], h["uv"], h["c"], h["i"], PackedVector2Array(), h.get("mat"))
		m.set_meta("model", true)
		m.set_meta("family", {"bite": h["bite"], "cut": h["cut"], "roof": h["top"]})
		_meshes[key] = m
	return _meshes[key]


## Des coins de ville d'un coup : pour chacun {"list": [[bâtiment, transformée], ...], "at": l'origine du nœud}, rend son
## maillage. Les maisons se montent sur tous les cœurs du téléphone : une grande ville en a une centaine à l'ouverture.
static func merge_tiles(tiles: Array) -> Array[ArrayMesh]:
	for name in (_names() if _kit_needed() and (_parts.is_empty() or _parts.size() < 20) else []):
		_part(name)   # lues ici : un modèle ne se lit pas depuis un autre fil
	for t: Dictionary in tiles:
		for e: Array in t["list"]:
			_hand_house(clampi(int(e[0].get("home", 1)), 1, 5), _mirror(int(e[0]["id"])))   # de même
	var one := func(k: int) -> void:
		_fuse(tiles[k])
	if tiles.size() == 1:
		one.call(0)
	elif not tiles.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, tiles.size(), -1, true, "maisons"))
	var out: Array[ArrayMesh] = []
	for t: Dictionary in tiles:
		var m := ArrayMesh.new()
		for a: Dictionary in t["fused"]:
			_surface(m, a["v"], a["n"], a["uv"], a["c"], a["i"], a["feet"], a["mat"])
		m.set_meta("model", true)
		out.append(m)
		t.erase("fused")
	return out


## Les maisons d'un coin en un jeu de tableaux par matière (le kit, ou la texture cuite de chaque modèle fait à la main),
## chacune à sa place. UV2 garde le pied de chacune : c'est de là qu'elle tremble sous une calamité (tremor.gdshaderinc).
static func _fuse(tile: Dictionary) -> void:
	var by := {}   ## matière -> ses maisons
	for e: Array in tile["list"]:
		var h := of(e[0])
		by.get_or_add(h.get("mat"), []).append([h, (e[1] as Transform3D).translated(-(tile["at"] as Vector3))])
	var out := []
	for mat in by:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var feet := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		for q: Array in by[mat]:
			var h: Dictionary = q[0]
			var xf: Transform3D = q[1]
			var base := v.size()
			v.append_array(xf * (h["v"] as PackedVector3Array))
			n.append_array(Transform3D(xf.basis, Vector3.ZERO) * (h["n"] as PackedVector3Array))
			uv.append_array(h["uv"])
			c.append_array(h["c"])
			var foot := PackedVector2Array()
			foot.resize(v.size() - base)
			foot.fill(Vector2(xf.origin.x, xf.origin.z))
			feet.append_array(foot)
			_indices(idx, h["i"], base)
		out.append({"v": v, "n": n, "uv": uv, "feet": feet, "c": c, "i": idx, "mat": mat})
	tile["fused"] = out


static func _commit(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array, feet := PackedVector2Array(), mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	_surface(m, v, n, uv, c, idx, feet, mat)
	m.set_meta("model", true)
	return m


static func _surface(m: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array, feet: PackedVector2Array, mat: Material) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	if not feet.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = feet
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(m.get_surface_count() - 1, mat if mat else material())


static func _indices(to: PackedInt32Array, from: PackedInt32Array, base: int) -> void:
	var at := to.size()
	to.resize(at + from.size())
	for k in from.size():
		to[at + k] = from[k] + base


# --- Les pièces du kit ------------------------------------------------------------------------------------

static func _names() -> Array:
	return ["pan", "pan_b", "fen_rect", "fen_rect_b", "fen_arc", "fen_arc_b", "fen_haute", "fen_haute_b", "fen_double", "fen_volets", "fen_noble",
		"trou", "arcade", "coin", "coin_b", "porte", "porte_lapis", "bord", "bord_coin", "sol", "merlon", "bandeau", "poutre", "moucharabieh",
		"escalier", "treille", "toile", "linge", "jarres", "jarre", "tapis", "cascade", "arbre", "buisson", "massif", "palmier", "pelouse",
		"dalles", "bassin", "muret", "pilier", "etal", "dome", "dome_or"]


static func _part(name: String) -> Dictionary:
	if not _parts.has(name):
		var m := Models.mesh(KIT, name)
		var out := {}
		if m:
			var a := m.surface_get_arrays(0)
			out = {"v": a[Mesh.ARRAY_VERTEX], "n": a[Mesh.ARRAY_NORMAL], "uv": a[Mesh.ARRAY_TEX_UV], "i": a[Mesh.ARRAY_INDEX], "code": a[Mesh.ARRAY_COLOR]}
		_parts[name] = out
	return _parts[name]


## Une teinte, divisée par le blanc des pièces. Sans conversion : le rendu Compatibility calcule sur les couleurs brutes.
static func _tint(hex: String) -> Color:
	var c := Color(hex)
	return Color(minf(c.r / NEUTRAL, 1.0), minf(c.g / NEUTRAL, 1.0), minf(c.b / NEUTRAL, 1.0))


## Les couleurs de sommet d'une pièce teintée : `a` sur ses murs ou sa toile, `b` sur son toit ou ses fleurs. `lamp` : à
## quel moment de la soirée ses fenêtres s'allument (l'alpha, comme les autres modèles : clay.gdshaderinc).
static func _tinted(name: String, a: String, b: String, lamp: int) -> PackedColorArray:
	var key := "%s|%s|%s|%d" % [name, a, b, lamp]
	_lock.lock()
	var known = _tints.get(key)
	_lock.unlock()
	if known != null:
		return known
	var ca := _tint(a)
	var cb := _tint(b)
	var glow := 0.03 + 0.43 * lamp / 7.0
	var src: PackedColorArray = _part(name)["code"]
	var out := PackedColorArray()
	out.resize(src.size())
	for k in src.size():
		var code := src[k].a
		if code > 0.9:
			out[k] = Color.WHITE
		elif code > 0.69:
			out[k] = ca
		elif code > 0.5:
			out[k] = cb
		else:
			out[k] = Color(1, 1, 1, glow)
	_lock.lock()
	_tints[key] = out
	_lock.unlock()
	return out


## Un assemblage en cours : les tableaux où chaque pièce s'ajoute.
class Kit:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var wall := Homes.FLOOR_CLAY      ## les teintes en cours
	var other := Homes.FLOOR_CLAY
	var rng: RandomNumberGenerator    ## ce qui change sans rien déranger d'autre : l'heure des fenêtres

	## Pose `name` au point `at`, tournée de `turn`, étirée de `s`. Rien si la pièce manque au kit.
	func put(name: String, at: Vector3, turn := 0.0, s := Vector3.ONE, a := "", b := "") -> void:
		var p := Homes._part(name)
		if p.is_empty():
			return
		var rot := Basis(Vector3.UP, turn)
		var base := v.size()
		v.append_array(Transform3D(rot * Basis.from_scale(s), at) * (p["v"] as PackedVector3Array))
		n.append_array(Transform3D(rot * Basis.from_scale(Vector3.ONE / s), Vector3.ZERO) * (p["n"] as PackedVector3Array))
		uv.append_array(p["uv"])
		c.append_array(Homes._tinted(name, a if a != "" else wall, b if b != "" else other, rng.randi() % 8))
		Homes._indices(i, p["i"], base)


static func _rng(id: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = id * 104729 + salt * 7919 + 13
	for k in 3:
		r.randi()
	return r


# --- La parcelle et les gestes -----------------------------------------------------------------------------

## La parcelle d'une graine : "cells" ses cases [x0, x1, z0, z1, rang] (rang 0 : la rangée de la porte), "near" les
## voisines de chacune, "start" celle de la porte, "courts" sa cour, en rectangles Rect2 (x, z).
static func _lot(id: int) -> Dictionary:
	var r := _rng(id, 1)
	var X := HALF.x
	var Z := HALF.y
	var cells := []
	var grid := {}
	var courts: Array[Rect2] = []
	var start := 0
	var kind := r.randf()
	if kind < 0.7:
		# La cour devant, et une fois sur trois une aile qui avance jusqu'à la rue.
		var deep := r.randf_range(0.98, 1.16)
		var xs := _cuts(r, -X, X, 3)
		var zs := _cuts(r, -Z, Z - deep, 2)
		for j in 2:
			for i in 3:
				grid[Vector2i(i, j)] = cells.size()
				cells.append([xs[i], xs[i + 1], zs[1 - j], zs[2 - j], j])
		if kind < 0.28:
			var wing := 0 if r.randf() < 0.5 else 2
			grid[Vector2i(wing, -1)] = cells.size()
			cells.append([xs[wing], xs[wing + 1], Z - deep - 0.06, Z, -1])
			start = grid[Vector2i(1 if r.randf() < 0.6 else 2 - wing, 0)]
			courts.append(Rect2(xs[1], Z - deep, X - xs[1], deep) if wing == 0 else Rect2(-X, Z - deep, xs[2] + X, deep))
		else:
			start = grid[Vector2i(r.randi() % 3, 0)]
			courts.append(Rect2(-X, Z - deep, X * 2.0, deep))
	else:
		# La cour de côté, la maison tout en longueur.
		var wide := r.randf_range(1.08, 1.28)
		var left := r.randf() < 0.5
		var x0 := -X + wide if left else -X
		var xs := _cuts(r, x0, x0 + X * 2.0 - wide, 2)
		var zs := _cuts(r, -Z, Z, 3)
		for j in 3:
			for i in 2:
				grid[Vector2i(i, j)] = cells.size()
				cells.append([xs[i], xs[i + 1], zs[2 - j], zs[3 - j], j])
		start = grid[Vector2i(r.randi() % 2, 0)]
		courts.append(Rect2(-X if left else X - wide, -Z, wide, Z * 2.0))
	var near := []
	for k in cells.size():
		near.append([])
	for at: Vector2i in grid:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if grid.has(at + d):
				near[grid[at]].append(grid[at + d])
	return {"cells": cells, "near": near, "start": start, "courts": courts, "grid": grid}


## [a, b] coupé en `n` morceaux inégaux : n + 1 bornes.
static func _cuts(r: RandomNumberGenerator, a: float, b: float, n: int) -> Array[float]:
	var w: Array[float] = []
	var sum := 0.0
	for k in n:
		w.append(r.randf_range(1.0, 1.42))
		sum += w[k]
	var out: Array[float] = [a]
	for k in n:
		out.append(out[k] + (b - a) * w[k] / sum)
	out[n] = b
	return out


## Les étages de chaque case après `count` gestes (case -> étages). Les gestes d'une graine sont toujours les mêmes, dans
## le même ordre : une maison qui prend un niveau garde tout ce qu'elle avait.
static func _grown(id: int, lot: Dictionary, count: int) -> Dictionary:
	var r := _rng(id, 2)
	var h := {int(lot["start"]): 1}
	# Le tempérament : plutôt en hauteur, plutôt étalée, ou entre les deux.
	var spread: float = [0.42, 0.6, 0.78][r.randi() % 3]
	for k in range(1, count):
		var t := r.randf()
		var add := {}
		for c: int in h:
			for o: int in lot["near"][c]:
				if not h.has(o):
					add[o] = true
		var cap := 2 if k < 5 else 3 if k < 9 else 4
		var up := []
		for c: int in h:
			if int(h[c]) < cap and not (cap == 4 and int(h[c]) == 3 and h.values().has(4)):
				up.append(c)
		up.sort()
		if not add.is_empty() and (t < spread or up.is_empty()):
			var free := add.keys()
			free.sort()
			h[free[r.randi() % free.size()]] = 1
		elif not up.is_empty():
			# Plus volontiers au fond, et sur ce qui est déjà haut : une tour se dessine.
			var sum := 0.0
			var w := []
			for c: int in up:
				var q := (1.0 + 0.9 * maxi(int(lot["cells"][c][4]), 0)) * (2.2 if int(h[c]) > 1 else 1.0)
				w.append(q)
				sum += q
			var pick := r.randf() * sum
			for m in up.size():
				pick -= w[m]
				if pick <= 0.0 or m == up.size() - 1:
					h[up[m]] = int(h[up[m]]) + 1
					break
		else:
			r.randi()
	return h


## Les volumes : les cases voisines de même hauteur se rejoignent deux fois sur trois. {x0, x1, z0, z1, h, lv, cell}
static func _volumes(id: int, lot: Dictionary, h: Dictionary) -> Array:
	var r := _rng(id, 3)
	var cells: Array = lot["cells"]
	var join := []
	var lift: Array[float] = [-0.1, -0.055, -0.01, 0.035, 0.08, 0.125, 0.17]
	var inset := []
	for k in cells.size():
		join.append(r.randf())
		inset.append([r.randf_range(0.0, 0.09), r.randf_range(0.0, 0.09), r.randf_range(0.0, 0.12)])
	for k in range(lift.size() - 1, 0, -1):
		var q := r.randi() % (k + 1)
		var t := lift[k]
		lift[k] = lift[q]
		lift[q] = t
	var left := h.duplicate()
	var out := []
	var order := h.keys()
	order.sort()
	var grid: Dictionary = lot["grid"]
	var at := {}
	for g: Vector2i in grid:
		at[grid[g]] = g
	for c: int in order:
		if not left.has(c):
			continue
		var lv: int = left[c]
		left.erase(c)
		var group := [c]
		if join[c] < 0.68:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var o = grid.get(at[c] + d)
				if o != null and left.get(o, 0) == lv and (at[c] as Vector2i).y >= 0:
					group.append(o)
					left.erase(o)
					break
		var v := {"x0": INF, "x1": -INF, "z0": INF, "z1": -INF, "lv": lv, "h": FIRST + (lv - 1) * FLOOR + lift[c], "cell": c, "cells": group}
		for q: int in group:
			v["x0"] = minf(v["x0"], cells[q][0])
			v["x1"] = maxf(v["x1"], cells[q][1])
			v["z0"] = minf(v["z0"], cells[q][2])
			v["z1"] = maxf(v["z1"], cells[q][3])
		# Les façades ne sont jamais tout à fait alignées ; une case mord de quelques centimètres sur sa voisine.
		for side: Array in [["x0", Vector2i(-1, 0), 1.0, 0], ["x1", Vector2i(1, 0), -1.0, 1], ["z1", Vector2i(0, -1), -1.0, 2], ["z0", Vector2i(0, 1), 1.0, 0]]:
			var touches := false
			for q: int in group:
				var o = grid.get((at[q] as Vector2i) + (side[1] as Vector2i))
				touches = touches or (o != null and h.has(o) and not group.has(o))
			v[side[0]] += float(side[2]) * (-0.03 if touches else float(inset[c][side[3]]))
		out.append(v)
	return out


# --- La maison -------------------------------------------------------------------------------------------------

const FRONT := 0    ## les côtés d'un volume : +z, +x, -z, -x
const TURNS: Array[float] = [0.0, PI * 0.5, PI, -PI * 0.5]
const OUT: Array[Vector3] = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]


## Un point du côté `side` du volume `v` : `u` mètres depuis son milieu, vers la droite quand on le regarde, `out` dehors.
static func _on(v: Dictionary, side: int, u: float, y: float, out := 0.0) -> Vector3:
	var c := Vector3((v["x0"] + v["x1"]) * 0.5, y, (v["z0"] + v["z1"]) * 0.5)
	var half: float = (v["z1"] - v["z0"]) * 0.5 if side % 2 == 0 else (v["x1"] - v["x0"]) * 0.5
	return c + OUT[side] * (half + out) + Basis(Vector3.UP, TURNS[side]) * Vector3(u, 0, 0)


static func _len(v: Dictionary, side: int) -> float:
	return v["x1"] - v["x0"] if side % 2 == 0 else v["z1"] - v["z0"]


## Ce point est-il dans un autre volume, à cette hauteur ?
static func _inside(vols: Array, skip: Dictionary, p: Vector3) -> bool:
	for o: Dictionary in vols:
		if is_same(o, skip):
			continue
		if p.x > o["x0"] - 0.01 and p.x < o["x1"] + 0.01 and p.z > o["z0"] - 0.01 and p.z < o["z1"] + 0.01 and p.y < o["h"]:
			return true
	return false


static func build(id: int, level: int, near: int) -> Dictionary:
	var hand := _hand_house(level, _mirror(id))
	if not hand.is_empty():
		return hand   # ce qui l'entoure se voit dans la ville (le fil d'or), plus sur ses murs
	var lot := _lot(id)
	var taste := _rng(id, 4)          # ce qui ne change jamais d'un niveau à l'autre : les teintes, les goûts
	var count: int = (2 if taste.randf() < 0.55 else 3) + GROWTH[level - 1]
	var vols := _volumes(id, lot, _grown(id, lot, count))
	var kit := Kit.new()
	kit.rng = _rng(id, 5)
	var garden := near & Near.GARDEN != 0
	var market := near & Near.MARKET != 0
	var water := near & Near.FOUNTAIN != 0
	var proud := near & Near.STATUE != 0

	var brick := taste.randf() < 0.24
	var main: String = BRICKS[taste.randi() % BRICKS.size()] if brick else WALLS[taste.randi() % 6]
	var second: String = WALLS[(WALLS.find(main) + 2 + taste.randi() % 3) % WALLS.size()] if not brick else WALLS[taste.randi() % 6]
	var mixed := 0.3 if taste.randf() < 0.7 else 0.0
	var window: String = ["fen_rect", "fen_arc", "fen_arc", "fen_volets", "fen_double"][taste.randi() % 5]
	var cloth: String = CLOTHS[taste.randi() % CLOTHS.size()]
	var cloth2: String = CLOTHS[taste.randi() % CLOTHS.size()]
	var flower: String = FLOWERS[taste.randi() % FLOWERS.size()]
	var flower2: String = FLOWERS[taste.randi() % FLOWERS.size()]
	var beams := taste.randf() < 0.75
	var fine := level >= 4

	var top: Dictionary = vols[0]
	for v: Dictionary in vols:
		if v["h"] > top["h"]:
			top = v
	# La porte : en façade de la case de départ.
	var start_at: Array = lot["cells"][lot["start"]]
	var home: Dictionary = vols[0]
	for v: Dictionary in vols:
		if (v["cells"] as Array).has(int(lot["start"])):
			home = v
	var own := _rng(id, 6)
	var door_u := clampf((start_at[0] + start_at[1]) * 0.5 + own.randf_range(-0.12, 0.12) - (home["x0"] + home["x1"]) * 0.5,
			-_len(home, FRONT) * 0.5 + 0.42, _len(home, FRONT) * 0.5 - 0.42)
	var door := _on(home, FRONT, door_u, 0.0)

	# --- Les murs
	for v: Dictionary in vols:
		var r := _rng(id, 100 + int(v["cell"]))
		var b := brick and r.randf() > mixed
		var tint := main if brick == b else second
		if not brick and r.randf() < mixed:
			tint = second
		var wall_h: float = v["h"] - RIM
		v["tint"] = tint
		v["brick"] = b
		kit.wall = tint
		kit.other = FLOORS.get(tint, FLOOR_CLAY)
		var rows: int = v["lv"]
		for side in 4:
			var long := _len(v, side) - ROUND * 2.0
			# La façade de la porte est coupée autour d'elle : la porte a son pan à elle.
			var bays := maxi(roundi(long / 0.86), 1)
			var w := long / bays
			for e in rows:
				var y0 := wall_h * e / rows
				var rh := wall_h / rows
				for q in bays:
					var u := -long * 0.5 + w * (q + 0.5)
					var luck := r.randf()
					var kind := r.randf()
					var seen := 0
					for s: float in [-0.42, 0.0, 0.42]:
						if not _inside(vols, v, _on(v, side, u + w * s, y0 + rh - 0.04, 0.05)):
							seen += 1
					if seen == 0:
						continue   # caché dans le volume d'à côté
					var name := "pan"
					var low := _inside(vols, v, _on(v, side, u, y0 + rh * 0.35, 0.2))
					var at_door: bool = is_same(v, home) and side == FRONT and e == 0 and absf(u - door_u) < w * 0.5 + 0.3
					if seen == 3 and not low and not at_door and w > 0.5:
						var open: float = [0.84, 0.62, 0.3, 0.62][side]
						if luck < open:
							if e == 0:
								name = window if window != "fen_double" or w > 0.72 else "fen_arc"
								if kind < 0.25:
									name = "fen_rect"
								elif fine and side != 2 and kind > 0.8 and w > 0.72:
									name = "arcade"
							else:
								name = "fen_haute" if kind < 0.55 else window
								if (fine or proud) and side == FRONT:
									name = "fen_noble"
					elif seen == 3 and low and e > 0 and w > 0.55 and not at_door and luck < 0.4 and not _inside(vols, v, _on(v, side, u, y0 + 0.5, 0.2)):
						name = "trou"     # une porte qui donne sur la terrasse d'à côté
					if b:
						name = {"pan": "pan_b", "fen_rect": "fen_rect_b", "fen_arc": "fen_arc_b", "fen_haute": "fen_haute_b", "fen_volets": "fen_rect_b", "fen_double": "fen_arc_b"}.get(name, name)
					kit.put(name, _on(v, side, u, y0), TURNS[side], Vector3(w / PAN_W, rh, 1.0))
					if level >= 3 and e > 0 and side != 2 and name == "pan" and seen == 3 and not low and kind > 0.45 and w > 0.7:
						kit.put("moucharabieh", _on(v, side, u, y0 + rh * 0.52), TURNS[side])
			# Les bouts de poutres, sous le bord du toit.
			if beams and side != 2 and r.randf() < (0.85 if side == FRONT else 0.35):
				var n := maxi(roundi(long / 0.38), 2)
				for q in n:
					var u := -long * 0.5 + long * (q + 0.5) / n
					if not _inside(vols, v, _on(v, side, u, wall_h - 0.1, 0.1)):
						kit.put("poutre", _on(v, side, u, wall_h - 0.1), TURNS[side])
		_corners(kit, v, "coin_b" if b else "coin", wall_h)
		_roof(kit, v, wall_h)

	# --- La porte, et son pas
	kit.put("porte_lapis" if fine else "porte", door + Vector3(0, 0, 0.002), 0.0, Vector3.ONE, home["tint"])

	# --- Les toits
	var hangs := 1 + mini(level, 4) / 2   # les plantes débordent d'un ou deux toits, trois sur les grandes : pas partout
	var flat: Dictionary = {}         # le plus grand toit nu : les maçons y posent la dernière brique
	for v: Dictionary in vols:
		var r := _rng(id, 200 + int(v["cell"]))
		var pick := r.randf()
		var spin := r.randf()
		kit.wall = v["tint"]
		kit.other = flower
		var w := _len(v, 0) - EDGE * 2.0
		var d := _len(v, 1) - EDGE * 2.0
		var y: float = v["h"] - RIM + SOL
		var c := Vector3((v["x0"] + v["x1"]) * 0.5, y, (v["z0"] + v["z1"]) * 0.5)
		var small := minf(w, d)
		var big := is_same(v, top)
		var bare := true
		if big and proud or fine and proud and v["lv"] >= 2 and pick < 0.45:
			_battlements(kit, v, vols)
		if big and water:
			for side in 4:
				kit.put("bandeau", _on(v, side, 0.0, v["h"] - RIM - 0.3), TURNS[side], Vector3(_len(v, side) + 0.07, 1.0, 1.0))
		if big and proud and fine and small > 0.5:
			var s := minf(small / 1.06, 1.0)
			kit.put("dome_or", c, 0.0, Vector3(s, s, s))
			bare = false
		elif small > 0.5 and not big or vols.size() == 1 or small > 0.5 and not proud:
			if garden and pick < 0.5:
				kit.put("treille", c, PI * 0.5 if d > w else 0.0, Vector3(maxf(w, d) / 1.06, 1.0, small / 1.06))
				bare = false
			elif market and pick < 0.78 or pick < 0.16:
				var deep := minf(maxf(w, d), 1.25)
				kit.put("toile", c, PI * 0.5 if spin < 0.5 else -PI * 0.5 if d > w else 0.0,
						Vector3(small if d > w or spin < 0.5 else deep, 1.0, deep if d > w or spin < 0.5 else small) * Vector3(0.96, 1.0, 0.96), cloth)
				bare = false
			elif pick < 0.3 and small > 0.74:
				var s := small / 1.06
				kit.put("dome", c, 0.0, Vector3(s, s, s), WALLS[5] if v["tint"] != WALLS[5] else WALLS[1])
				bare = false
			elif pick < 0.46:
				kit.put("linge", c, 0.0 if w > d else PI * 0.5, Vector3(maxf(w, d) * 0.86, 1.0, 1.0), cloth2)
			elif pick < 0.7:
				kit.put("jarres", c + Vector3(-w * 0.5 + 0.3, 0, -d * 0.5 + 0.18), spin * 6.0)
			elif pick < 0.84:
				kit.put("tapis", c, spin * 0.5 + (PI * 0.5 if d > w else 0.0), Vector3(minf(maxf(w, d) / 0.95, 1.2), 1.0, minf(small / 0.6, 1.1)), cloth2)
		if bare and (flat.is_empty() or w * d > flat["w"] * flat["d"]):
			flat = {"at": c, "w": w, "d": d}
		# La verdure déborde des toits : toujours côté rue, et sur les côtés quand la maison est grande.
		if garden and hangs > 0 and spin < 0.7:
			hangs -= 1
			for side: int in ([FRONT, 1 if spin < 0.35 else 3] if level >= 4 and not big else [FRONT]):
				var long := _len(v, side) - 0.2
				var n := maxi(roundi(long / 0.62), 1)
				for q in n:
					var u := -long * 0.5 + long * (q + 0.5) / n
					if r.randf() < 0.7 and not _inside(vols, v, _on(v, side, u, v["h"] - 0.25, 0.15)):
						kit.put("cascade", _on(v, side, u, v["h"]), TURNS[side], Vector3(long / n / 0.62, r.randf_range(0.7, 1.15), 1.0), "", flower if q % 2 == 0 else flower2)

	# --- La cour
	_court(kit, id, lot, vols, home, door, level, near, [main if not brick else second, cloth, flower, flower2])

	if flat.is_empty():
		flat = {"at": Vector3((top["x0"] + top["x1"]) * 0.5, top["h"], (top["z0"] + top["z1"]) * 0.5), "w": 0.4, "d": 0.4}
	var low_h := INF
	for v: Dictionary in vols:
		low_h = minf(low_h, v["h"])
	var box := AABB(Vector3(top["x0"], 0, top["z0"]), Vector3.ZERO)
	for v: Dictionary in vols:
		box = box.expand(Vector3(v["x0"], 0, v["z0"])).expand(Vector3(v["x1"], v["h"], v["z1"]))
	return {"mid": Vector3(box.get_center().x, 0, box.get_center().z), "body": Vector2(box.size.x, box.size.z),
		"v": kit.v, "n": kit.n, "uv": kit.uv, "c": kit.c, "i": kit.i, "box": box, "top": float(top["h"]),
		"door": Vector3(door.x, 0, HALF.y), "step": Vector3(door.x, 0, door.z + 0.3), "lay": flat["at"], "room": minf(flat["w"], flat["d"]),
		"cut": maxf((low_h - RIM) * 0.94, 0.62),
		"bite": Vector4(top["x1"] - 0.12, top["h"] - 0.1, top["z1"] - 0.18, clampf(minf(_len(top, 0), _len(top, 1)) * 0.5, 0.42, 0.75)),
		"vols": vols}


## La maison faite à la main d'un niveau, retournée ou non : les mêmes tableaux et les mêmes repères que build() pour une
## maison du kit, plus "mat" (sa matière), "shape" (son modèle, le même objet pour toutes les maisons du niveau) et
## "shape_xf" (où il est posé dans la parcelle : le miroir). {} si le modèle manque. Lu une fois par niveau et par sens.
static func _hand_house(level: int, mirror: bool) -> Dictionary:
	var key := level * 2 + (1 if mirror else 0)
	_lock.lock()
	var known = _hand.get(key)
	_lock.unlock()
	if known != null:
		return known
	var m := _hand_mesh(level)
	if m == null:
		return {}
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var i := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		i = a[Mesh.ARRAY_INDEX]
	else:
		i.resize(v.size())
		for k in v.size():
			i[k] = k
	var c := PackedColorArray()
	if a[Mesh.ARRAY_COLOR] != null:
		c = a[Mesh.ARRAY_COLOR]
	else:
		c.resize(v.size())
		c.fill(Color.WHITE)
	var s := -1.0 if mirror else 1.0
	if mirror:
		for k in v.size():
			v[k].x = -v[k].x
			n[k].x = -n[k].x
		for k in range(0, i.size() - 2, 3):
			var w := i[k + 1]
			i[k + 1] = i[k + 2]
			i[k + 2] = w
	var f: Dictionary = HAND_FACTS[level - 1]
	var vols := []
	var body := AABB()
	for q: Array in f["vols"]:
		var x0 := float(q[0]) * s
		var x1 := float(q[1]) * s
		var vol := {"x0": minf(x0, x1), "x1": maxf(x0, x1), "z0": float(q[2]), "z1": float(q[3]), "h": float(q[4]), "lv": 1, "cell": vols.size()}
		var piece := AABB(Vector3(vol["x0"], 0, vol["z0"]), Vector3(vol["x1"] - vol["x0"], vol["h"], vol["z1"] - vol["z0"]))
		body = piece if vols.is_empty() else body.merge(piece)
		vols.append(vol)
	var box := m.get_aabb()
	if mirror:
		box = AABB(Vector3(-box.end.x, box.position.y, box.position.z), box.size)
	var step: Vector2 = f["step"]
	var lay: Vector3 = f["lay"]
	var bite: Vector4 = f["bite"]
	var out := {"mid": Vector3(body.get_center().x, 0, body.get_center().z), "body": Vector2(body.size.x, body.size.z),
		"v": v, "n": n, "uv": a[Mesh.ARRAY_TEX_UV], "c": c, "i": i, "box": box, "top": float(f["top"]),
		"door": Vector3(step.x * s, 0, HALF.y), "step": Vector3(step.x * s, 0, step.y), "lay": Vector3(lay.x * s, lay.y, lay.z),
		"room": float(f["room"]), "cut": float(f["cut"]), "bite": Vector4(bite.x * s, bite.y, bite.z, bite.w), "vols": vols,
		"mat": m.surface_get_material(0), "shape": m,
		"shape_xf": Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) if mirror else Transform3D.IDENTITY}
	_lock.lock()
	_hand[key] = out
	_lock.unlock()
	return out


static func _corners(kit: Kit, v: Dictionary, name: String, wall_h: float) -> void:
	var s := Vector3(1.0, wall_h, 1.0)
	kit.put(name, Vector3(v["x0"], 0, v["z1"]), 0.0, s)
	kit.put(name, Vector3(v["x1"], 0, v["z1"]), PI * 0.5, s)
	kit.put(name, Vector3(v["x1"], 0, v["z0"]), PI, s)
	kit.put(name, Vector3(v["x0"], 0, v["z0"]), -PI * 0.5, s)


static func _roof(kit: Kit, v: Dictionary, wall_h: float) -> void:
	for side in 4:
		kit.put("bord", _on(v, side, 0.0, wall_h), TURNS[side], Vector3(_len(v, side) - EDGE * 2.0, 1.0, 1.0))
	kit.put("bord_coin", Vector3(v["x0"], wall_h, v["z1"]))
	kit.put("bord_coin", Vector3(v["x1"], wall_h, v["z1"]), PI * 0.5)
	kit.put("bord_coin", Vector3(v["x1"], wall_h, v["z0"]), PI)
	kit.put("bord_coin", Vector3(v["x0"], wall_h, v["z0"]), -PI * 0.5)
	kit.put("sol", Vector3((v["x0"] + v["x1"]) * 0.5, wall_h + SOL, (v["z0"] + v["z1"]) * 0.5), 0.0,
			Vector3(_len(v, 0) - EDGE * 2.0, 1.0, _len(v, 1) - EDGE * 2.0))


## Des créneaux sur les quatre bords d'un volume, sauf dans son voisin.
static func _battlements(kit: Kit, v: Dictionary, vols: Array) -> void:
	for side in 4:
		var long := _len(v, side)
		var n := maxi(roundi(long / 0.36), 2)
		for q in n:
			var u := -long * 0.5 + long * (q + 0.5) / n
			if not _inside(vols, v, _on(v, side, u, v["h"] + 0.05, -0.07)):
				kit.put("merlon", _on(v, side, u, v["h"], -0.075), TURNS[side], Vector3(minf(long / n / 0.36, 1.15), 1.0, 1.0))


## La cour : l'allée de la porte à la rue, et de chaque côté ce que le quartier apporte.
static func _court(kit: Kit, id: int, lot: Dictionary, vols: Array, home: Dictionary, door: Vector3, level: int, near: int, tints: Array) -> void:
	var r := _rng(id, 7)
	var garden := near & Near.GARDEN != 0
	var market := near & Near.MARKET != 0
	var water := near & Near.FOUNTAIN != 0
	var walled := level >= 3 or garden or water
	kit.wall = tints[0]
	kit.other = tints[2]
	# Les jarres, au pied du mur, d'un côté ou de l'autre de la porte.
	for side: float in ([-1.0, 1.0] if r.randf() < 0.5 else [1.0, -1.0]):
		var x := door.x + side * 0.46
		if x > home["x0"] + 0.12 and x < home["x1"] - 0.12 and not _inside(vols, home, Vector3(x + side * 0.12, 0.2, home["z1"] + 0.16)):
			kit.put("jarres" if r.randf() < 0.4 else "jarre", Vector3(x, 0, home["z1"] + 0.17), r.randf() * 0.6)
			break
	for court: Rect2 in lot["courts"]:
		var side_court := court.size.y > court.size.x
		# Les bouts de cour libres : de part et d'autre de l'allée, ou la cour entière quand elle est de côté.
		var spots: Array[Rect2] = []
		if side_court:
			spots.append(court)
		else:
			for s: Array in [[court.position.x, door.x - 0.3], [door.x + 0.3, court.end.x]]:
				if s[1] - s[0] > 0.42:
					spots.append(Rect2(s[0], court.position.y, s[1] - s[0], court.size.y))
			if level >= 2:
				kit.put("dalles", Vector3(door.x, 0, (door.z + court.end.y) * 0.5), 0.0, Vector3(1.0, 1.0, court.end.y - door.z))
		if walled:
			_fence(kit, court, side_court, door.x)
		var used: Array[float] = []
		for s in spots:
			used.append(0.0)
			if garden or water:
				var e := 0.1 if walled else 0.0
				kit.put("pelouse", Vector3(s.get_center().x, 0, s.get_center().y), 0.0, Vector3(s.size.x - e, 1.0, s.size.y - e))
		# Ce qui se pose, du plus important au moins important : [pièce, longueur].
		var items := []
		if market:
			items.append(["etal", 1.16])
		if water:
			items.append(["bassin", 1.12])
		if garden:
			items.append(["arbre", 0.78])
		if (garden or water) and level >= 3:
			items.append(["palmier", 0.5])
		if garden:
			items.append(["massif", 0.9])
			items.append(["buisson", 0.42])
		if not market and level <= 3 and r.randf() < 0.4 and not side_court:
			items.append(["escalier", 1.05])
		for it: Array in items:
			var best := -1
			for k in spots.size():
				var long := maxf(spots[k].size.x, spots[k].size.y)
				if long - used[k] >= float(it[1]) and (best < 0 or long - used[k] > maxf(spots[best].size.x, spots[best].size.y) - used[best]):
					best = k
			if best < 0:
				continue
			var s := spots[best]
			var along := s.size.x >= s.size.y
			var u := used[best] + float(it[1]) * 0.5
			used[best] += float(it[1]) + 0.06
			# On remplit depuis le bord de la parcelle : près de l'allée, on passe.
			var from_end := s.get_center().x < door.x if along else true
			var p: Vector3
			if along:
				p = Vector3(s.position.x + u + 0.08 if from_end else s.end.x - u - 0.08, 0.02, s.get_center().y)
			else:
				p = Vector3(s.get_center().x, 0.02, s.end.y - u - 0.12)
			var outward := PI * 0.5 if side_court and court.position.x > 0.0 else -PI * 0.5 if side_court else 0.0
			match String(it[0]):
				"etal":
					kit.put("etal", p + Vector3(0, -0.02, -0.06 if along else 0.0), outward, Vector3.ONE, tints[1])
				"bassin":
					kit.put("bassin", p, 0.0 if along else PI * 0.5, Vector3(1.08, 1.0, 1.15))
				"escalier":
					var up := _stairs(vols, p.x, door)
					if not up.is_empty():
						kit.put("escalier", Vector3(up["x"], 0, up["z"]), PI if up["flip"] else 0.0, Vector3(0.95, up["h"], 1.0), up["tint"])
				"massif":
					if along:
						kit.put("massif", Vector3(p.x, 0.0, s.end.y - 0.3), 0.0, Vector3(0.86, 1.0, 0.9), "", tints[3])
					else:
						kit.put("massif", Vector3(s.position.x + (0.3 if court.position.x < 0.0 else s.size.x - 0.3), 0.0, p.z), PI * 0.5, Vector3(0.86, 1.0, 0.9), "", tints[3])
				"arbre":
					var big := r.randf_range(0.85, 1.12)
					kit.put("arbre", p, r.randf() * TAU, Vector3(big, big, big), "", tints[2])
				"palmier":
					var big := r.randf_range(0.85, 1.15)
					kit.put("palmier", p + Vector3(0, 0, r.randf_range(-0.12, 0.12)), r.randf() * TAU, Vector3(big, big, big))
				_:
					kit.put(it[0], p + Vector3(0, 0, r.randf_range(-0.18, 0.1) if along else 0.0), r.randf() * TAU, Vector3.ONE, "", tints[3])


## Où va un escalier dehors : contre la façade d'un volume sans étage, à gauche ou à droite de la porte. {} s'il n'y en a pas.
static func _stairs(vols: Array, x: float, door: Vector3) -> Dictionary:
	for v: Dictionary in vols:
		if int(v["lv"]) != 1 or x < v["x0"] or x > v["x1"] or _len(v, 0) < 1.1:
			continue
		var at := clampf(x, v["x0"] + 0.5, v["x1"] - 0.5)
		if absf(at - door.x) < 0.82 and absf(v["z1"] - door.z) < 0.3 or _inside(vols, v, Vector3(at, 0.3, v["z1"] + 0.2)):
			continue
		return {"x": at, "z": v["z1"], "h": v["h"] - 0.06, "tint": v["tint"], "flip": false}
	return {}


## Le muret de la cour, ouvert devant la porte.
static func _fence(kit: Kit, court: Rect2, side_court: bool, gate: float) -> void:
	var e := 0.065
	var x0 := court.position.x + e
	var x1 := court.end.x - e
	var z1 := court.end.y - e
	var z0 := court.position.y + (e if side_court else 0.0)
	if side_court:
		var out := x0 if court.position.x < 0.0 else x1
		_low_wall(kit, Vector2(x0, z1), Vector2(x1, z1))
		_low_wall(kit, Vector2(x0, z0), Vector2(x1, z0))
		_low_wall(kit, Vector2(out, z0), Vector2(out, z1))
		for p: Vector2 in [Vector2(out, z1), Vector2(out, z0)]:
			kit.put("pilier", Vector3(p.x, 0, p.y))
		return
	var posts: Array[Vector2] = []
	if gate - 0.32 - x0 > 0.2:
		_low_wall(kit, Vector2(x0, z1), Vector2(gate - 0.32, z1))
		posts.append(Vector2(gate - 0.32, z1))
	if x1 - gate - 0.32 > 0.2:
		_low_wall(kit, Vector2(gate + 0.32, z1), Vector2(x1, z1))
		posts.append(Vector2(gate + 0.32, z1))
	for x: float in [x0, x1]:
		if absf(absf(x) - HALF.x) < 0.1:      # l'autre bout s'appuie sur l'aile
			_low_wall(kit, Vector2(x, z0), Vector2(x, z1))
			posts.append(Vector2(x, z1))
	for p in posts:
		kit.put("pilier", Vector3(p.x, 0, p.y))


static func _low_wall(kit: Kit, a: Vector2, b: Vector2) -> void:
	var d := b - a
	kit.put("muret", Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5), atan2(-d.y, d.x), Vector3(d.length(), 1.0, 1.0))
