class_name Rampart
extends MeshInstance3D
## Le rempart (art/progression/simulations, levier 5) : un mur bas de terre crue, crénelé, juste au-delà
## de la zone constructible. Une porte entre deux tours rondes à chaque piste qui sort de la ville
## (TownGround.exits), une ouverture où passe le fleuve. Il donne un bord à la cité dès le premier jour ;
## à chaque palier, il est refait plus loin et monte du sable (rise), pendant la fête.

const H := 1.0            ## hauteur du mur
const T := 0.5            ## épaisseur
const MARGIN := 0.78      ## en cases, au-delà de la dernière case constructible
const GATE := 1.7         ## demi-largeur d'une porte, en mètres
const MUD := "#d2ad82"
const MUD_TOP := "#e2c59d"

var fires := PackedVector3Array()   ## la flamme des braseros en haut des tours des portes (Glows)


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build(map: KingdomMap, island, exits: Array[float], built_r: float) -> void:
	var r := (map.radius + MARGIN) * KingdomMap.CELL
	var wall := Geo.col(MUD)
	var top := Geo.col(MUD_TOP)
	var st := Geo.begin()
	fires.clear()
	# Les portes, à l'angle où chaque piste croise le mur.
	var gate_angles: Array[float] = []
	for e in exits:
		var q := TownGround.trail_point(e, r, built_r)
		gate_angles.append(atan2(q.y, q.x))
	var n := int(TAU * r / 0.8)
	var keep: Array[bool] = []
	var is_gate: Array[bool] = []
	for k in n:
		var am := TAU * (k + 0.5) / n
		var p := Vector3(cos(am) * r, 0, sin(am) * r)
		var gate := false
		for g in gate_angles:
			gate = gate or absf(angle_difference(am, g)) * r < GATE
		var water: bool = absf(map.river_offset(p)) < island.river_half(p) + 1.2
		keep.append(not gate and not water)
		is_gate.append(gate)
	# On part d'un trou pour que chaque pan soit fait d'un seul tenant.
	var start := keep.find(false)
	if start < 0:
		start = 0
	var k := 0
	while k < n:
		var idx := (start + k) % n
		if not keep[idx]:
			k += 1
			continue
		var run := 0
		while run < n and keep[(start + k + run) % n] and k + run < n:
			run += 1
		var a0 := TAU * idx / n
		var a1 := a0 + TAU * run / n
		Geo.arc_wall(st, Vector3(0, -0.05, 0), r - T * 0.5, r + T * 0.5, H + 0.05, a0, a1, maxi(run, 1), wall, top)
		# Des créneaux un pas sur deux.
		for m in run:
			if (idx + m) % 2 == 0:
				var am := a0 + TAU * (m + 0.5) / n
				var p := Vector3(cos(am) * r, H + 0.13, sin(am) * r)
				Geo.box(st, p, Vector3(0.38, 0.26, T * 0.92), wall, 0.03, -(am + PI * 0.5), top)
		# Une tour ronde de chaque côté d'une porte.
		for end in [[a0, (idx - 1 + n) % n], [a1, (idx + run) % n]]:
			if is_gate[end[1]]:
				var p := Vector3(cos(end[0]) * r, 0, sin(end[0]) * r)
				Geo.cylinder(st, p + Vector3(0, -0.05, 0), 0.78, 0.68, H + 0.8, 12, wall, true, false, top)
				Geo.cylinder(st, p + Vector3(0, H + 0.75, 0), 0.76, 0.76, 0.14, 12, top, true)
				# Un brasero sur la tour : une coupe de terre, sa braise s'allume la nuit.
				Geo.cylinder(st, p + Vector3(0, H + 0.89, 0), 0.1, 0.2, 0.18, 8, Geo.col("#8f6f55"), true, false, Geo.lamp("#ffc070", 0.0))
				fires.append(p + Vector3(0, H + 1.2, 0))
		k += run
	mesh = st.commit()


## Monte du sable : le mur grandit en deux secondes et demie.
func rise() -> void:
	scale = Vector3(1, 0.02, 1)
	var tw := create_tween()
	tw.tween_property(self, "scale:y", 1.0, 2.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
