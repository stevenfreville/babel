class_name Finish
extends Node3D
## La dernière brique (docs/derniere-brique.md) : la fin d'un chantier, posée par le joueur. Le focus est fini, le
## bâtiment attend encore dans son échafaudage, les maçons le regardent et une brique flotte au-dessus. Tant que le
## doigt tient l'anneau de l'appli, elle descend (hold) ; posée (lay), les quatre pans de l'échafaudage tombent, les
## maçons lèvent les bras, l'un d'eux plante une palme sur le toit et les habitants emménagent.
## L'appli décide quand la brique est posée et quand on rentre (ui/FinishView.tsx). Ici, rien que l'image.
##
## Un nœud par pièce qui bouge, jamais de MultiMesh animé (le Pixel). Ce qui coûte (découper l'échafaudage, mesurer
## le toit) se fait dans stage(), pendant que la caméra arrive, jamais à l'impact.

const HOLD := 1.15          ## secondes pour poser la brique (HOLD_MS dans app/src/ui/kit/Button.tsx)
const LET_GO := 2.2         ## lâchée, elle remonte plus vite
const FALL := 0.72          ## chute d'un pan
const HOVER := 1.25         ## hauteur de la brique qui attend, au-dessus du toit
const ZOOM := 0.11          ## ce que la caméra avance pendant qu'on tient
const CHEER_END := 3.2
const PALM_UP := 1.3        ## le maçon du toit lève la palme
const PALM_IN := 1.85       ## elle est plantée
const WAKE := 1.5           ## la scie, le four d'un atelier neuf se mettent en route
const MOVE_IN := 1.1        ## le premier habitant part
const LEAVE := 6.2          ## les maçons s'effacent, la caméra est déjà loin
const END := 7.6
const SMALL_END := 2.6      ## un jardin, une réparation
const NEWCOMERS := ["#d9a441", "#f2ebdd", "#5e7a4a", "#8c3f2e", "#3d5a8a"]

var city: Node3D            ## la scène (kingdom_city.gd)
var view: KingdomView
var cam: CityCamera
var crew: Crew
var fx: Fx
var sun_map: SunMap
var night := 0.0

var _mode := ""             ## "" rien, "wait" la brique attend, "play" elle est posée
var _t := 0.0
var _now := 0.0             ## l'horloge des petits gestes, jamais remise à zéro
var _hold := false
var _prog := 0.0
var _dist := 0.0            ## la distance de la caméra quand le doigt se pose
var _small := false
var _tower := false
var _b := {}
var _c := Vector3.ZERO      ## le cœur du bâtiment, ou le haut de la tour
var _spot := Vector3.ZERO   ## où tombe la brique
var _half := 1.0
var _men: Array[Dictionary] = []      ## {node, at}
var _roofman: Node3D
var _roof_y := 0.0
var _folk: Array[Dictionary] = []     ## {node, path, start}
var _panels: Array[Dictionary] = []   ## {pivot, axis, at, dir, h, free, down}
var _brick: MeshInstance3D
var _halo: MeshInstance3D
var _palm: Node3D
var _palm_home := Vector3.ZERO
var _leaving: Array[Node3D] = []
var _planted := false
var _rng := RandomNumberGenerator.new()

static var _quarters: Array = []      ## l'échafaudage Meshy coupé en quatre pans
static var _quarters_of: Mesh


func setup(p_city: Node3D) -> void:
	city = p_city
	view = p_city.view
	cam = p_city.cam
	crew = p_city.crew
	fx = p_city.fx
	sun_map = p_city.sun_map
	_rng.seed = 11


## Une scène est en cours : la brique attend, ou elle vient de tomber.
func on() -> bool:
	return _mode != ""


## Le chantier fini attend sa brique. `b` : le bâtiment (vide : l'étage de la tour). `small` : un jardin, une
## réparation. `auto` : pas de brique, elle est déjà posée quand la caméra arrive. `yaw` : l'angle de la caméra.
func stage(b: Dictionary, small: bool, auto: bool, yaw := KingdomView.HOME_YAW) -> void:
	_retire()
	var eye := Vector3(sin(yaw), 0, cos(yaw))
	_b = b
	_small = small
	_tower = b.is_empty()
	_mode = "wait"
	_t = 0.0
	_prog = 0.0
	_hold = false
	_planted = false
	var corners: Array[Vector3] = []
	if _tower:
		view.ready_tower()
		_c = Vector3(0, view.tower.top_y(), 0)
		_half = view.tower.radius_at(_c.y)
		var a := atan2(cos(KingdomView.HOME_YAW), sin(KingdomView.HOME_YAW))
		var wall: Mesh = view._site_wall.mesh
		var high := wall.get_aabb().end.y if wall else Tower.H
		_spot = _c + Vector3(cos(a) * _half * 0.9, high, sin(a) * _half * 0.9)
		_split_tower()
		# Trois maçons sur le haut de la tour, autour de la brique.
		for o: float in [-0.95, 0.95, 1.75]:
			corners.append(_c + Vector3(cos(a + o), 0, sin(a + o)) * view.tower.top_room() * 0.62)
	else:
		_c = KingdomView._core(b)
		var dm := KingdomMap.dims(b)
		_half = mini(dm.x, dm.y) * KingdomMap.CELL * 0.42
		var r := view.roof(b)
		_spot = r["at"]
		_split_cage()
		corners = _corners(b, dm)
		if not small:
			_palm_home = view.palm_spot(b)
			if float(r["room"]) >= 0.8:
				# Un maçon sur le toit, derrière la brique : il la reçoit, puis plante la palme.
				var right := Vector3(cos(yaw), 0, -sin(yaw))
				var aside := (eye * 0.3 + right * 0.2) * minf(float(r["room"]), 1.4)
				_roofman = _man(0, _spot - aside - Vector3(0, 0.0 if b["type"] == "palace" else 0.13, 0), _spot + eye * 9.0, false)
				_roof_y = _roofman.position.y
	for k in corners.size():
		var m := _man(k + (1 if _roofman else 0), corners[k], _c + eye * 9.0 if _tower else _c, k == 1)
		_men.append({"node": m, "at": corners[k]})
	crew.quiet_at = _c if not _tower else Vector3.INF
	crew.quiet_r = _half + 2.2
	if not auto:
		_make_brick()
	_process(0.0)


## Le doigt tient l'anneau, ou le lâche.
func hold(on_: bool) -> void:
	if _mode != "wait":
		return
	if on_ and _prog <= 0.0:
		_dist = cam.dist
	_hold = on_


## La brique est posée : la cité devient `json` (rn_show), l'échafaudage resté debout tombe.
func lay(json: String) -> void:
	if _mode != "wait":
		city.rn_show(json)
		return
	if not _tower and not _small:
		view.solo = int(_b["id"])
		view.asleep = view.solo
	elif not _tower:
		view.solo = int(_b["id"])
	city.rn_show(json)
	_mode = "play"
	_t = 0.0
	for p in [_brick, _halo]:
		if p:
			p.queue_free()
	var had := _brick != null
	_brick = null
	_halo = null
	for p in _panels:
		(p["pivot"] as Node3D).visible = true
	_palm = null
	if view.palms.has(int(_b.get("id", -1))):
		_palm = view.palms[int(_b["id"])]
		_palm.visible = false
	cam.shake(0.5 if _tower else (0.22 if _small else 0.42), 16.0)
	# Le son : la brique claque (moins fort quand personne ne la tenait), puis les planches de l'échafaudage tombent.
	Sound.play("brique", 0.0 if had else -4.0, 1.15 if _small else 1.0)
	Sound.play("echafaudage", -2.0, 0.85 if _tower else 1.0, 0.05)
	if _tower:
		_dust(_c + Vector3(0, 0.3, 0), _half + 0.2, 70, 1.3, 2.0, 2.4)
		_lanterns()
		for m in _men:
			m["at"] = Vector3(m["at"].x, view.tower.top_y(), m["at"].z)   # l'étage est monté sous leurs pieds
	else:
		_dust(_c, _half + 0.15, 34 if _small else 60, 0.9 if _small else 1.25, 1.9, 1.4 if _small else 2.2)
	if had:
		_sparks(_spot + Vector3(0, 0.15, 0), 26 if _small else 56)
	if not _tower and not _small and TownGround._lives(_b["type"]):
		_call_folk()


## « Passer », ou la fin : tout s'en va, la cité est comme si la scène n'avait pas eu lieu.
func clear(now := true) -> void:
	_retire(now)
	_wake()
	if _palm and is_instance_valid(_palm):
		_seat_palm()
	_palm = null
	if view.solo_node and is_instance_valid(view.solo_node):
		view.solo_node.scale = Vector3.ONE
	view.solo = -1
	crew.quiet_at = Vector3.INF
	_mode = ""


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)   # un à-coup au moment où la cité est refaite ne saute pas le début de la chute
	_now += d
	for n in _leaving.duplicate():
		n.scale -= Vector3.ONE * d * 3.0
		if n.scale.x <= 0.02:
			_leaving.erase(n)
			n.queue_free()
	if _mode == "":
		return
	_t += d
	if _mode == "wait":
		_wait(d)
	else:
		_play()


func _wait(d: float) -> void:
	var was := _prog
	_prog = clampf(_prog + (d / HOLD if _hold else -d * LET_GO), 0.0, 1.0)
	var y := _ease(_prog)
	if _brick:
		var free := 1.0 - y
		_brick.position = _spot + Vector3(0, lerpf(0.02, HOVER + sin(_now / 2.6 * TAU) * 0.09, free), 0)
		_brick.rotation.y = (0.25 + sin(_now / 2.6 * TAU) * 0.2) * free + (KingdomView.HOME_YAW if _tower else 0.0)
		_halo.position = _brick.position
		var arrive := _ease(_t / 0.5)
		_brick.scale = Vector3.ONE * maxf(arrive, 0.001)
		_halo.scale = Vector3.ONE * maxf((1.0 + 0.08 * sin(_now / 1.3 * TAU) + 0.5 * y) * arrive, 0.001)
	if _prog != was:
		cam.dist = _dist * (1.0 - ZOOM * y)
		cam.apply()
	for k in _men.size():
		_look_up(_men[k]["node"], k * 0.9, y)
	if _roofman:
		_reach(_roofman, y)


func _play() -> void:
	for p in _panels:
		_fall(p)
	var node := view.solo_node
	if node and is_instance_valid(node):
		# Le bâtiment s'écrase un peu sous la brique et rebondit.
		var s := 1.0 + (0.05 if _small else 0.1) * sin(_t * 15.0) * exp(-_t * 5.0)
		node.scale = Vector3(1.0 - (s - 1.0) * 0.4, s, 1.0 - (s - 1.0) * 0.4)
	var end := 1.9 if _small else CHEER_END
	for k in _men.size():
		var m: Node3D = _men[k]["node"]
		m.rotation.x = 0.0
		_cheer(m, k * 0.37, float((_men[k]["at"] as Vector3).y), _ease((_t - 0.2 - k * 0.08) / 0.2) * (1.0 - _ease((_t - end) / 0.5)))
	if _palm and is_instance_valid(_palm):
		_plant()
	for f in _folk:
		_move_in(f)
	if _t > WAKE:
		_wake()
	if _t > (SMALL_END if _small else LEAVE) and not _men.is_empty():
		_leave()
	if _t > (SMALL_END + 0.5 if _small else END):
		clear(false)


# --- La brique ---------------------------------------------------------------------------------

func _make_brick() -> void:
	var st := Geo.begin()
	Geo.box(st, Vector3.ZERO, Vector3(0.62, 0.22, 0.34), Geo.col("#a9816a"), 0.03, 0.0, Geo.col("#c9a68c"))
	# Sa lumière à elle : la nuit, la brique reste ce qu'on voit le mieux.
	var clay := StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = 1.0
	clay.emission_enabled = true
	clay.emission = Color("#b07a58")
	clay.emission_energy_multiplier = 0.12 + 0.6 * night
	_brick = _part(st.commit(), clay)
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = Color(1.0, 0.93, 0.72, 0.75).lerp(Color(1.0, 0.8, 0.5, 0.42), night)
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	g.gradient = gr
	m.albedo_texture = g
	_halo = _part(q, m)


func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# --- L'échafaudage -----------------------------------------------------------------------------

## Les quatre pans : l'échafaudage du chantier coupé en quatre, chacun tournera sur son bord du bas. Cachés jusqu'à
## l'impact, où ils prennent la place du vrai. Pas d'échafaudage (jardin, carrière, réparation) : pas de pans.
func _split_cage() -> void:
	var cage := Models.mesh("chantier", "chantier")
	var at := -1
	for k in view._cages.size():
		if view._cages[k].origin.distance_to(_c) < 0.1:
			at = k
	if cage == null or at < 0:
		return
	var xf: Transform3D = view._cages[at]
	var half := cage.get_aabb().size.x * 0.5
	var dirs := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	if _quarters_of != cage:
		_quarters_of = cage
		_quarters = _split(cage, func(m: Vector3) -> int:
			var best := 0
			for k in 4:
				if m.dot(dirs[k]) > m.dot(dirs[best]) + 0.001:
					best = k
			return best, dirs.map(func(d: Vector3) -> Vector3: return d * half))
	var h := cage.get_aabb().end.y * xf.basis.y.length()
	var walls := KingdomMap.Footprints.of(_others(), 0.0)
	var door := TownGround.door_way(_b)   # ce pan-là s'efface le premier, sur le chemin des habitants
	var turn := xf.basis.orthonormalized()   # l'échafaudage suit le bâtiment, tourné sur sa parcelle
	for k in 4:
		var dir: Vector3 = turn * dirs[k]
		var pivot := Node3D.new()
		pivot.position = _c + xf.basis * (dirs[k] * half)
		pivot.visible = false
		add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = _quarters[k]
		mi.basis = xf.basis
		pivot.add_child(mi)
		# Un voisin là où il tomberait : le pan s'affaisse sur place.
		var free := true
		for s in [0.4, 0.7, 1.0]:
			free = free and not crew._in(walls, pivot.position + dir * h * s)
		_panels.append({"pivot": pivot, "axis": Vector3.UP.cross(dir), "at": pivot.position, "dir": dir, "h": h,
				"free": free, "down": false, "late": 0.06 * k, "tower": false, "stay": 0.95 if dir.dot(door) > 0.9 else 1.5})


## L'échafaudage de l'étage, en dix pans autour de la tour.
func _split_tower() -> void:
	var src: Mesh = view._scaffold.mesh
	if src == null or src.get_surface_count() == 0:
		return
	var n := 10
	var feet: Array = []
	for k in n:
		var a := TAU * (k + 0.5) / n
		feet.append(Vector3(cos(a), 0, sin(a)) * _half)
	var parts := _split(src, func(m: Vector3) -> int: return posmod(floori(atan2(m.z, m.x) / TAU * n), n), feet)
	for k in n:
		var pivot := Node3D.new()
		pivot.position = _c + (feet[k] as Vector3)
		pivot.visible = false
		add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = parts[k]
		mi.material_override = view._scaffold.material_override
		pivot.add_child(mi)
		var dir := (feet[k] as Vector3).normalized()
		_panels.append({"pivot": pivot, "axis": Vector3.UP.cross(dir), "at": pivot.position, "dir": dir, "h": 2.2,
				"free": true, "down": false, "late": 0.035 * ((k * 3) % n), "tower": true})


## Coupe un maillage en autant de morceaux que de `feet` : `pick` dit à quel morceau va un triangle (son milieu),
## et chaque morceau est rendu par rapport à son pied.
func _split(src: Mesh, pick: Callable, feet: Array) -> Array:
	var out: Array = []
	for k in feet.size():
		out.append(ArrayMesh.new())
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv = arr[Mesh.ARRAY_TEX_UV]
		var cl = arr[Mesh.ARRAY_COLOR]
		var idx = arr[Mesh.ARRAY_INDEX]
		var has_uv: bool = uv != null and uv.size() == v.size()
		var has_cl: bool = cl != null and cl.size() == v.size()
		var count: int = idx.size() if idx != null and idx.size() > 0 else v.size()
		var tools: Array[SurfaceTool] = []
		for k in feet.size():
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools.append(st)
		var used := {}
		for f in range(0, count - 2, 3):
			var tri := [f, f + 1, f + 2]
			if idx != null and idx.size() > 0:
				tri = [idx[f], idx[f + 1], idx[f + 2]]
			var k: int = pick.call((v[tri[0]] + v[tri[1]] + v[tri[2]]) / 3.0)
			used[k] = true
			for a: int in tri:
				tools[k].set_normal(n[a])
				if has_uv:
					tools[k].set_uv(uv[a])
				if has_cl:
					tools[k].set_color(cl[a])
				tools[k].add_vertex(v[a] - (feet[k] as Vector3))
		for k: int in used:
			var at := (out[k] as ArrayMesh).get_surface_count()
			tools[k].commit(out[k])
			(out[k] as ArrayMesh).surface_set_material(at, src.surface_get_material(s))
	return out


func _fall(p: Dictionary) -> void:
	var node: Node3D = p["pivot"]
	if not node.visible:
		return
	var u := _t - 0.1 - float(p["late"])
	var x := clampf(u / FALL, 0.0, 1.0)
	var at: Vector3 = p["at"]
	var dir: Vector3 = p["dir"]
	if p["tower"]:
		# Le long de la tour : il bascule vers le dehors en tombant, et disparaît dans la poussière.
		var y := maxf(u, 0.0)
		node.basis = Basis(p["axis"], 2.1 * x * x).scaled(Vector3.ONE * maxf(1.0 - _ease((y - 0.75) / 0.4), 0.001))
		node.position = at + dir * y * 1.5 - Vector3(0, 4.2 * y * y, 0)
		node.visible = y < 1.15
		return
	if not p["free"]:
		node.basis = Basis(p["axis"], 0.1 * x).scaled(Vector3(1, maxf(1.0 - x * x, 0.02), 1))
		node.visible = x < 1.0
	else:
		var a := 1.5 * x * x * x
		if x >= 1.0:
			var r := u - FALL
			a = 1.5 - 0.1 * absf(sin(r * 16.0)) * exp(-r * 8.0)
		var sink := clampf((u - float(p["stay"])) / 0.9, 0.0, 1.0)
		node.basis = Basis(p["axis"], a)
		node.position = at - Vector3(0, sink * sink * 0.5, 0)
		node.visible = sink < 1.0
	if x >= 1.0 and not p["down"]:
		p["down"] = true
		_dust(at + dir * (float(p["h"]) * 0.7 if p["free"] else 0.2), 0.75, 22, 0.95, 1.5, 1.2)


# --- Les maçons --------------------------------------------------------------------------------

func _man(k: int, at: Vector3, look: Vector3, hammer: bool) -> Node3D:
	var p: Node3D = crew._person(Crew.WORKER_ROBES[k % 3], false, hammer)
	add_child(p)
	p.position = at
	p.rotation.y = atan2(look.x - at.x, look.z - at.z)
	return p


## Trois maçons aux coins du chantier, du côté de la caméra : entre deux pans, aucun ne leur tombe dessus.
func _corners(b: Dictionary, dm: Vector2i) -> Array[Vector3]:
	var f := KingdomMap.frame_of(b)
	var half := KingdomMap.half_of(b)
	# Sur une parcelle en éventail : le quart de tour de son repère dont les axes regardent le plus la caméra.
	var eye := Vector3(sin(KingdomView.HOME_YAW), 0, cos(KingdomView.HOME_YAW))
	var turn := f.basis
	for k in range(1, 4):
		var q := f.basis * Basis(Vector3.UP, k * PI * 0.5)
		if (q.x + q.z).dot(eye) > (turn.x + turn.z).dot(eye) + 0.001:
			turn = q
	if absf(turn.x.dot(f.basis.x)) < 0.5:
		half = Vector2(half.y, half.x)
	var hx := half.x
	var hz := half.y
	var walls := KingdomMap.Footprints.of(_others(), 0.25)
	var out: Array[Vector3] = []
	for o: Vector3 in [Vector3(hx + 0.2, 0, hz + 0.55), Vector3(-hx - 0.3, 0, hz + 0.35), Vector3(hx + 0.5, 0, -hz - 0.1),
			Vector3(hx + 0.95, 0, hz + 0.1), Vector3(-hx * 0.2 - 0.6, 0, hz + 1.7), Vector3(hx + 1.7, 0, -hz * 0.2 - 0.6)]:
		var p := f.origin + turn * o
		if out.size() >= 3 or crew._in(walls, p) or Vector2(p.x, p.z).length() < Tower.R0 + 1.0:
			continue
		out.append(p)
	return out


func _others() -> Array:
	return crew._list.filter(func(o: Dictionary) -> bool: return int(o["id"]) != int(_b.get("id", -1)))


func _look_up(m: Node3D, ph: float, y: float) -> void:
	m.rotation.x = -0.1 - 0.03 * sin(_now / 2.6 * TAU + ph)
	(m.get_node("arm_l") as Node3D).rotation = Vector3(-0.12 - 0.5 * y, 0, 0.16)
	(m.get_node("arm_r") as Node3D).rotation = Vector3(-0.12 - 0.5 * y, 0, -0.16)


## Le maçon du toit tend les bras vers la brique qui descend.
func _reach(m: Node3D, y: float) -> void:
	var a := lerpf(-2.75, -1.2, y) + 0.06 * sin(_now * 2.4)
	(m.get_node("arm_l") as Node3D).rotation = Vector3(a, 0, 0.12)
	(m.get_node("arm_r") as Node3D).rotation = Vector3(a, 0, -0.12)


func _cheer(m: Node3D, ph: float, y0: float, on_: float) -> void:
	m.position.y = y0 + absf(sin((_now + ph) * 6.2)) * on_ * 0.34
	var w := sin((_now + ph) * 12.4) * 0.25
	(m.get_node("arm_l") as Node3D).rotation = Vector3(lerpf(0.0, -2.75, on_), 0, Crew.ARM_SPLAY + 0.19 * on_ + w * on_)
	(m.get_node("arm_r") as Node3D).rotation = Vector3(lerpf(0.0, -2.75, on_), 0, -Crew.ARM_SPLAY - 0.19 * on_ + w * on_)


# --- La palme ----------------------------------------------------------------------------------

## La palme des maçons, leur bouquet de fin de chantier : une hampe, des palmes sauge, un ruban.
static func palm_mesh() -> Mesh:
	var st := Geo.begin()
	Geo.cylinder(st, Vector3.ZERO, 0.028, 0.02, 0.85, 6, Geo.col("#7d5430"))
	for k in 9:
		Geo.leaf(st, Vector3(0, 0.83, 0), TAU * k / 9.0 + 0.2, 0.46 + 0.06 * (k % 3), 0.075, 0.12 + 0.1 * (k % 2), Geo.col("#868f6c" if k % 2 else "#98a07c"))
	for k in 4:
		Geo.leaf(st, Vector3(0, 0.85, 0), TAU * k / 4.0, 0.2, 0.06, -0.26, Geo.col("#a5ab8a"))
	Geo.box(st, Vector3(0, 0.72, 0), Vector3(0.12, 0.09, 0.12), Geo.col("#a8654f"), 0.02)
	Geo.box(st, Vector3(0.1, 0.56, 0.02), Vector3(0.07, 0.3, 0.015), Geo.col("#a8654f"), 0.0, 0.3)
	Geo.box(st, Vector3(-0.05, 0.54, 0.07), Vector3(0.06, 0.34, 0.015), Geo.col("#b87862"), 0.0, -0.6)
	return st.commit()


## La palme apparaît à bout de bras, puis elle est plantée d'un coup et se balance. Sans maçon sur le toit (un
## hangar, la pile d'une cour), elle tombe du ciel d'un mètre.
func _plant() -> void:
	var y := clampf((_t - PALM_IN + 0.3) / 0.3, 0.0, 1.0)
	y = y * y * y
	var from := _palm_home + Vector3(0, 1.1, 0)
	if _roofman:
		from = _roofman.position + Vector3(0, 0.72, 0)
		var up := _ease((_t - PALM_UP) / 0.2)
		if _t < PALM_IN + 0.15:
			_cheer(_roofman, 0.0, _roof_y, 0.0)
			for n in ["arm_l", "arm_r"]:
				(_roofman.get_node(n) as Node3D).rotation.x = -2.75 * up * (1.0 - 0.55 * y)
		else:
			_cheer(_roofman, 0.2, _roof_y, _ease((_t - PALM_IN - 0.15) / 0.2) * (1.0 - _ease((_t - CHEER_END) / 0.4)))
	_palm.visible = _t > PALM_UP
	if _planted:
		_palm.rotation.z = 0.16 * sin((_t - PALM_IN) * 15.0) * exp(-(_t - PALM_IN) * 4.0)
		return
	_palm.position = from.lerp(_palm_home, y)
	_palm.scale = Vector3.ONE * maxf(_ease((_t - PALM_UP) / 0.22), 0.001)
	if _t >= PALM_IN:
		_seat_palm()
		cam.shake(0.14, 18.0)
		_sparks(_palm_home + Vector3(0, 0.6, 0), 30)


func _seat_palm() -> void:
	if not _planted and sun_map:
		sun_map.changed()   # son ombre
	_planted = true
	_palm.visible = true
	_palm.position = _palm_home
	_palm.scale = Vector3.ONE
	_palm.rotation.z = 0.0


# --- Les habitants qui emménagent --------------------------------------------------------------

## Cinq habitants arrivent en file jusqu'à la porte, par le premier chemin droit que rien ne barre.
func _call_folk() -> void:
	var dir := TownGround.door_way(_b)
	var door := TownGround.door_at(_b)
	var near := door + dir * 0.7
	var walls := KingdomMap.Footprints.of(_others(), 0.3)
	var far := near + dir * 1.5
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.3, -1.3]:
		var way := dir.rotated(Vector3.UP, a)
		var ok := true
		for s in 10:
			var p := near + way * (0.5 * (s + 1))
			ok = ok and not crew._in(walls, p) and Vector2(p.x, p.z).length() > Tower.R0 + 0.8
			for m in _men:
				ok = ok and (m["at"] as Vector3).distance_to(p) > 0.5
		if ok:
			far = near + way * 5.0
			break
	for k in 5:
		var p: Node3D = crew._person(NEWCOMERS[k], false)
		add_child(p)
		p.visible = false
		p.position = far
		_folk.append({"node": p, "path": [far, near, door - dir * 0.45], "start": MOVE_IN + k * 0.42, "ph": k * 0.31})


func _move_in(f: Dictionary) -> void:
	var p: Node3D = f["node"]
	var path: Array = f["path"]
	var u := _t - float(f["start"])
	var total := 0.0
	for k in path.size() - 1:
		total += (path[k] as Vector3).distance_to(path[k + 1])
	var left := clampf(u * 2.1, 0.0, total)
	var gone := total - left
	p.visible = u > 0.0 and gone > 0.01
	if not p.visible:
		return
	p.scale = Vector3.ONE * maxf(minf(_ease(u / 0.35), _ease(gone / 0.4)), 0.001)
	for k in path.size() - 1:
		var l := (path[k] as Vector3).distance_to(path[k + 1])
		if left <= l or k == path.size() - 2:
			var way: Vector3 = path[k + 1] - path[k]
			p.position = (path[k] as Vector3).lerp(path[k + 1], clampf(left / l, 0.0, 1.0)) + Vector3(0, absf(sin((_now + float(f["ph"])) * 9.0)) * 0.05, 0)
			p.rotation.y = atan2(way.x, way.z) if u < 0.1 else lerp_angle(p.rotation.y, atan2(way.x, way.z), 0.25)
			crew._arms(p, sin((_now + float(f["ph"])) * 9.0))
			return
		left -= l


# --- Poussière, éclats, lanternes ---------------------------------------------------------------

func _dust(pos: Vector3, r: float, amount: int, size: float, life: float, speed: float) -> void:
	var pts := PackedVector3Array()
	for k in 40:
		var a := TAU * k / 40.0
		pts.append(Vector3(cos(a), 0, sin(a)) * r * _rng.randf_range(0.8, 1.05))
	# Couleur de sable le jour, bleue et sombre la nuit.
	var c := Color(0.96, 0.84, 0.66).lerp(Color(0.3, 0.32, 0.46), night)
	fx.burst({
		"kind": "poussiere", "amount": amount, "life": life, "size": size, "pos": pos + Vector3(0, 0.25, 0),
		"points": pts, "radial": true, "lift": 0.35, "vmin": speed * 0.4, "vmax": speed, "smin": 0.6, "smax": 1.3,
		"gravity": Vector3(0.1, 0.12, 0), "damping": 1.6, "from": 0.45, "to": 1.5,
		"ramp": fx._ramp([Color(c, 0), Color(c, 0.62), Color(c, 0.35), Color(c, 0)] as Array[Color], [0.0, 0.1, 0.45, 1.0] as Array[float]),
	}, 0.0, 0.12, life + 0.3)


func _sparks(pos: Vector3, amount: int) -> void:
	fx.burst({
		"kind": "etincelle", "amount": amount, "life": 1.5, "size": 0.15, "pos": pos, "sphere": 0.3,
		"dir": Vector3.UP, "spread": 75.0, "vmin": 1.6, "vmax": 4.2, "smin": 0.5, "smax": 1.3,
		"gravity": Vector3(0, -3.4, 0), "damping": 0.7, "from": 1.0, "to": 0.4,
		"ramp": fx._ramp([Color(1.5, 1.2, 0.6, 1), Color(1.25, 0.86, 0.3, 1), Color(1.1, 0.7, 0.2, 0)] as Array[Color], [0.0, 0.5, 1.0] as Array[float]),
	}, 0.0, 0.05, 1.8)


## L'étage : quelques lanternes s'envolent du nouveau haut de la tour, une fête en petit.
func _lanterns() -> void:
	var pts := PackedVector3Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(Vector3(cos(a), 0, sin(a)) * _half * 0.85)
	var paper := Color(1.0, 0.55, 0.18).lerp(Color(2.0, 1.05, 0.4), night)
	fx.burst({
		"kind": "fete", "add": night > 0.5, "amount": 18, "life": 5.5, "size": 0.38, "pos": Vector3(0, view.tower.top_y() + 0.5, 0),
		"points": pts, "dir": Vector3.UP, "spread": 22.0, "vmin": 0.9, "vmax": 1.6, "gravity": Vector3(0.12, 0.05, 0.06),
		"ramp": fx._ramp([Color(paper, 0), Color(paper, 1), Color(paper, 0.9), Color(paper, 0)] as Array[Color], [0.0, 0.1, 0.7, 1.0] as Array[float]),
	}, 0.9, 1.6, 8.5)


# --- Le rangement ------------------------------------------------------------------------------

func _wake() -> void:
	if view.asleep < 0:
		return
	view.wake()
	fx.set_kilns(view.kilns)
	crew._place_sawyers()


## Les maçons et les habitants s'effacent doucement.
func _leave() -> void:
	for m in _men:
		_leaving.append(m["node"])
	for f in _folk:
		_leaving.append(f["node"])
	if _roofman:
		_leaving.append(_roofman)
	_men.clear()
	_folk.clear()
	_roofman = null


func _retire(now := false) -> void:
	_leave()
	if now:
		for n in _leaving:
			n.queue_free()
		_leaving.clear()
	for p in _panels:
		(p["pivot"] as Node3D).queue_free()
	_panels.clear()
	for n in [_brick, _halo]:
		if n:
			n.queue_free()
	_brick = null
	_halo = null


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
