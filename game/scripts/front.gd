class_name Front
extends MeshInstance3D
## La calamité qui vient (docs/calamites.md, choix C) : une masse sombre, sans forme, qui naît à
## l'horizon du désert et marche vers la cité à mesure qu'on scrolle. L'appli envoie l'avancée
## (rn_menace : 0 absente, 0,05 à l'horizon, 0,4 dans la plaine, 0,8 à la lisière, 1 au-dessus de la
## cité). La masse y glisse doucement, et recule de même quand la calamité s'éloigne.
##
## Elle est la même pour toutes les calamités : on ne sait laquelle c'est qu'à la frappe.
## Un seul maillage de volutes tournées vers la caméra, comme la brume (shaders/front.gdshader) : pas
## de particules ni de MultiMesh, que le Pixel dessine mal. Les sommets sont donnés dans le repère du
## mur (x sur le côté, y en hauteur, z en profondeur) ; le shader les pose devant la vue d'accueil, à la
## distance du moment, sur le sable.

const SPEED := 0.04   ## avancée par seconde quand elle glisse vers la valeur reçue
const WIDTH := 300.0  ## demi-largeur du mur, en mètres
const GROUND_N := 9   ## points où l'on relève la hauteur du sable sous le mur

## Aux avancées 0,05, 0,4, 0,8 et 1 : distance du front à la tour (m), taille (le mur fait environ
## 100 m de haut à 1), bord gauche du mur (m sur le côté, négatif à gauche : loin, elle ne couvre que
## la droite de l'horizon), voile de l'air (loin, elle se fond dans le ciel), hauteur des volutes
## (loin, une bande basse et étirée, comme une fumée au ras de l'horizon) et flou de leurs bords.
const STOPS := [
	[0.05, 300.0, 0.2, -20.0, 0.6, 0.75, 1.0],
	[0.4, 170.0, 0.62, -20.0, 0.28, 0.95, 0.35],
	[0.8, 62.0, 0.95, -110.0, 0.08, 1.0, 0.0],
	[1.0, 34.0, 1.15, -WIDTH, 0.0, 1.0, 0.0],
]

## Quand elle frappe, elle se dévoile (docs/calamites.md, « Les calamités ») : sa matière prend la
## couleur de la calamité du soir. Le jour : corps, sommets ; la nuit : corps, sommets ; puis la lueur
## du dedans (la pluie de feu) et les rideaux de pluie sous elle (la crue).
const LOOKS := {
	"fire": [Color(0.36, 0.17, 0.13), Color(0.7, 0.42, 0.3), Color(0.09, 0.04, 0.05), Color(0.36, 0.17, 0.14), 1.0, 0.0],
	"quake": [Color(0.6, 0.5, 0.4), Color(0.86, 0.77, 0.65), Color(0.13, 0.12, 0.13), Color(0.4, 0.37, 0.38), 0.0, 0.0],
	"sand": [Color(0.74, 0.6, 0.43), Color(0.94, 0.82, 0.64), Color(0.2, 0.17, 0.16), Color(0.5, 0.43, 0.38), 0.0, 0.0],
	"flood": [Color(0.27, 0.3, 0.36), Color(0.55, 0.6, 0.66), Color(0.04, 0.06, 0.1), Color(0.22, 0.28, 0.4), 0.0, 1.0],
}
const REVEAL_SECONDS := 1.2

var target := 0.0
var approach := 0.0
var look := ""         ## la calamité dont elle a pris l'allure (vide : la masse sans nom)
var _reveal := 0.0
var _reveal_to := 0.0
var dist := 1e5        ## distance du front à la tour
var left_edge := WIDTH
var wind := 0.0        ## 0 à 1 : le vent qu'elle pousse devant elle (global « wind », fumées des fours)
var ground_at := Callable()   ## (Vector3) -> float : la hauteur du sable, pour poser le pied du mur
var mist_mat: ShaderMaterial  ## la brume s'efface derrière le front
## La masse dessinée en grandes images de fumée générées (MassCards), éclairées par la scène ; false :
## l'ancienne, en volutes de bruit (shaders/front.gdshader).
var painted := true
var cards: MassCards
var _mat: ShaderMaterial
var _fwd := Vector3.FORWARD
var _side := Vector3.RIGHT


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/front.gdshader")
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	_mat.set_shader_parameter("noise_tex", tex)
	# Après la brume (-2), avant les lueurs et les fumées de la cité, qui passent devant elle.
	_mat.render_priority = -1
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Où regarde la vue d'accueil, à plat : la masse se tient au bout, au-delà de la cité.
func forward() -> Vector3:
	return _fwd


## Elle se dévoile en `kind` (fire, quake, sand, flood), ou redevient la masse sans nom (""). `now` :
## tout de suite (à l'ouverture de l'appli), sinon en REVEAL_SECONDS.
func reveal(kind: String, now := false) -> void:
	if LOOKS.has(kind):
		var l: Array = LOOKS[kind]
		if kind != look:
			look = kind
			if not now:
				_reveal = 0.0
		_mat.set_shader_parameter("r_body", l[0])
		_mat.set_shader_parameter("r_top", l[1])
		_mat.set_shader_parameter("r_body_night", l[2])
		_mat.set_shader_parameter("r_top_night", l[3])
		_mat.set_shader_parameter("glow", l[4])
		_mat.set_shader_parameter("rain", l[5])
		_reveal_to = 1.0
	else:
		_reveal_to = 0.0
	if now:
		_reveal = _reveal_to
	_mat.set_shader_parameter("reveal", _reveal)
	if cards:
		cards.set_look(look, smoothstep(0.0, 1.0, _reveal))


## Où souffle son vent, à plat : de la masse vers la cité, et vers la gauche de la vue d'accueil.
func wind_dir() -> Vector3:
	return (-_side * 0.85 - _fwd * 0.35).normalized()


## `forward` : où regarde la vue d'accueil, à plat. Le mur se tient en travers.
func build(forward: Vector3) -> void:
	_fwd = Vector3(forward.x, 0, forward.z).normalized()
	_side = _fwd.cross(Vector3.UP).normalized()
	_mat.set_shader_parameter("fwd", _fwd)
	_mat.set_shader_parameter("side", _side)
	if painted:
		cards = MassCards.new()
		add_child(cards)
		cards.build(_fwd, ground_at)
		mesh = null
		_apply()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var puffs: Array = []   ## [x, y, z, largeur, hauteur, graine, part de hauteur, jupe]
	# Trois rangs de colonnes : chacune empile des volutes, plus hautes vers la droite et vers le fond,
	# d'où un sommet qui penche, plus bas à gauche comme sur la maquette.
	for row in 3:
		var z := row * 24.0
		var x := -WIDTH + rng.randf_range(0.0, 14.0)
		while x < WIDTH:
			var lean := 0.5 + 0.5 * smoothstep(-WIDTH, WIDTH * 0.4, x)
			var bump := 0.5 + 0.5 * sin(x * 0.021 + row * 1.7) * sin(x * 0.0083 + 0.6)
			var top := (45.0 + 70.0 * lean + 25.0 * bump) * (1.0 + 0.18 * row)
			var y := rng.randf_range(0.0, 5.0)
			var k := 0
			while y < top:
				var w := rng.randf_range(26.0, 36.0) * (1.0 + 0.06 * k)
				var h := w * rng.randf_range(0.72, 0.86)
				var cy := y + h * 0.4
				puffs.append([x + rng.randf_range(-6.0, 6.0), cy, z + rng.randf_range(-5.0, 5.0),
						w, h, rng.randf(), clampf(cy / 140.0, 0.0, 1.0), 0.0])
				y += h * rng.randf_range(0.36, 0.48)
				k += 1
			x += rng.randf_range(15.0, 21.0)
	# Devant, une jupe de sable soulevé par le vent, basse et large, à cheval sur le sol : elle relie le
	# mur à la plaine (au loin, la brume rend la plaine aussi pâle que le ciel, et le mur flotterait).
	for zs in [-12.0, -34.0]:
		var x2 := -WIDTH
		while x2 < WIDTH:
			var w2 := rng.randf_range(60.0, 90.0)
			puffs.append([x2, 0.0, zs + rng.randf_range(-5.0, 5.0), w2, w2 * 0.3, rng.randf(), 0.0, 1.0])
			x2 += rng.randf_range(26.0, 36.0)
	# Du fond vers l'avant, et dans un rang du haut vers le bas : chaque volute passe devant celle du
	# dessus, son sommet éclairé sur l'ombre de l'autre (le chou-fleur des maquettes).
	puffs.sort_custom(func(a: Array, b: Array) -> bool:
		return a[2] > b[2] if absf(a[2] - b[2]) > 12.0 else a[1] > b[1])

	var count := puffs.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(count * 4)
	uvs.resize(count * 4)
	uv2s.resize(count * 4)
	cols.resize(count * 4)
	idx.resize(count * 6)
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in count:
		var p: Array = puffs[i]
		for k in 4:
			verts[i * 4 + k] = Vector3(p[0], p[1], p[2])
			uvs[i * 4 + k] = corners[k]
			uv2s[i * 4 + k] = Vector2(p[3], p[4])
			cols[i * 4 + k] = Color(p[5], p[6], p[7], 1.0)
		var b := i * 4
		var o := i * 6
		idx[o] = b
		idx[o + 1] = b + 1
		idx[o + 2] = b + 2
		idx[o + 3] = b
		idx[o + 4] = b + 2
		idx[o + 5] = b + 3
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
	# Les sommets sont dans le repère du mur : Godot ne doit jamais l'écarter de l'image.
	custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 500, 1400))
	_apply()


## Saute directement à l'avancée reçue (captures, ou premier état à l'ouverture).
func snap(a: float) -> void:
	target = a
	approach = a
	_apply()


func _process(delta: float) -> void:
	if not is_equal_approx(approach, target):
		approach = move_toward(approach, target, SPEED * delta)
		_apply()
	if not is_equal_approx(_reveal, _reveal_to):
		_reveal = move_toward(_reveal, _reveal_to, delta / REVEAL_SECONDS)
		_mat.set_shader_parameter("reveal", smoothstep(0.0, 1.0, _reveal))
		if cards:
			cards.set_look(look, smoothstep(0.0, 1.0, _reveal))
		if _reveal <= 0.0:
			look = ""


func _apply() -> void:
	visible = approach > 0.001
	# Le vent se lève quand elle traverse la plaine, et souffle fort à la lisière.
	wind = smoothstep(0.1, 0.8, approach)
	RenderingServer.global_shader_parameter_set("wind", wind)
	if not visible:
		dist = 1e5
		left_edge = WIDTH
		_mist()
		return
	var a := maxf(approach, STOPS[0][0])
	var s: Array = STOPS[STOPS.size() - 1]
	for k in STOPS.size() - 1:
		var p: Array = STOPS[k]
		var q: Array = STOPS[k + 1]
		if a <= q[0]:
			var t := smoothstep(0.0, 1.0, (a - p[0]) / (q[0] - p[0]))
			s = [a]
			for c in range(1, p.size()):
				s.append(lerpf(p[c], q[c], t))
			break
	dist = s[1]
	left_edge = s[3]
	if cards:
		cards.follow(approach)
	_mat.set_shader_parameter("dist", s[1])
	_mat.set_shader_parameter("grow", s[2])
	_mat.set_shader_parameter("left_edge", s[3])
	_mat.set_shader_parameter("haze", s[4])
	_mat.set_shader_parameter("squash", s[5])
	_mat.set_shader_parameter("soft", s[6])
	# Elle apparaît doucement au loin.
	_mat.set_shader_parameter("fade", smoothstep(0.0, 0.06, approach))
	# Le pied du mur suit le sable : sans ça, les dunes de l'horizon le cachent et il flotte.
	var ground := PackedFloat32Array()
	ground.resize(GROUND_N)
	for i in GROUND_N:
		var x := -WIDTH + 2.0 * WIDTH * i / (GROUND_N - 1)
		var at := _fwd * (dist + 10.0) + _side * x
		ground[i] = float(ground_at.call(at)) if ground_at.is_valid() else 0.0
	_mat.set_shader_parameter("ground", ground)
	_mist()


func _mist() -> void:
	if mist_mat:
		mist_mat.set_shader_parameter("front_fwd", _fwd)
		mist_mat.set_shader_parameter("front_side", _side)
		mist_mat.set_shader_parameter("front_dist", dist)
		mist_mat.set_shader_parameter("front_left", left_edge)
