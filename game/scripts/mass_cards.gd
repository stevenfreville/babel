class_name MassCards
extends Node3D
## La masse de la calamité (Front, docs/calamites.md « Se rapprocher des maquettes ») : quelques grandes
## images de fumée générées (textures/vfx, grises et détourées) posées debout face à la caméra et éclairées
## par la scène (shaders/mass_card.gdshader). Une carte par MeshInstance3D : Godot les trie de la plus
## loin à la plus proche. Elles suivent l'avancée de la masse (follow), roulent et respirent lentement,
## prennent la teinte de la calamité à la frappe (set_look) et la pluie de feu les éclaire par en
## dessous (set_fire).

const TEX := {
	"fumee": "res://textures/vfx/fumee-mur.png",
	"voile": "res://textures/vfx/fumee-voile.png",
}
## La matière de chaque calamité, qui remplace la fumée quand elle se dévoile (même format que fumee-mur :
## les cartes gardent leur place). Le feu garde la fumée.
## Plusieurs images : les cartes les prennent tour à tour (le sable : des rideaux peignés et des volutes).
const LOOK_TEX := {
	"sand": ["res://textures/vfx/poussiere-mur.png"],
	"quake": ["res://textures/vfx/poussiere-mur.png"],
	"flood": ["res://textures/vfx/orage-nuage.png"],
}

## Calée sur la maquette de la pluie de feu (art/ui/calamites-phases/fonds/nuit-4-frappe.jpg) : le ciel
## reste ouvert à gauche (la lune), la masse se dresse à droite, un banc de fumée basse et sombre traîne
## à gauche sur l'horizon.
## [image, x sur le côté (m), profondeur derrière le front (m), largeur (m), retournée, part du feu,
##  hauteur au-dessus du sol (m) : une carte en l'air ne se fond pas dans la poussière]
const LAYOUT := [
	["fumee", 90.0, 80.0, 240.0, true, 0.7, 0.0], ["fumee", 250.0, 70.0, 230.0, false, 0.5, 0.0],
	["fumee", 110.0, 62.0, 180.0, false, 1.0, 75.0], ["fumee", 230.0, 52.0, 170.0, true, 0.8, 70.0],
	["fumee", 20.0, 70.0, 220.0, false, 0.6, 40.0], ["fumee", 165.0, 40.0, 190.0, true, 0.9, 35.0],
	["fumee", -150.0, 35.0, 160.0, false, 0.2, 0.0], ["fumee", 125.0, 18.0, 200.0, false, 1.0, 0.0],
	["voile", -110.0, 0.0, 200.0, true, 0.35, 0.0], ["voile", 60.0, 2.0, 230.0, false, 0.7, 0.0],
]

## Aux avancées 0,05, 0,4, 0,8 et 1 (comme Front.STOPS) : distance du front à la tour (m), taille, bord
## gauche (m sur le côté : loin, elle ne couvre que la droite de l'horizon), voile de l'air, hauteur,
## flou (loin, les détails de la fumée se perdent), décalage de toute la masse vers la droite (m : loin,
## elle se tient sur la moitié droite de l'horizon, comme la maquette de l'approche).
## Dernière colonne : la distance des bancs de fumée basse (voile) ; à la frappe, ils viennent jusque
## derrière la cité, gardant leur taille à l'écran (maquette : la fumée basse traîne juste après le fleuve).
const STOPS := [
	[0.05, 220.0, 0.9, -20.0, 0.62, 0.45, 1.0, 40.0, 220.0],
	[0.4, 150.0, 1.0, 40.0, 0.55, 1.0, 0.8, 80.0, 150.0],
	[0.8, 90.0, 1.05, -170.0, 0.12, 1.0, 0.35, 20.0, 75.0],
	[1.0, 64.0, 1.0, -300.0, 0.0, 1.0, 0.25, 0.0, 34.0],
]

## La teinte de la matière : la masse sans nom, puis celle de chaque calamité quand elle se dévoile.
const LOOKS := {
	"": Color(0.68, 0.65, 0.68),
	"fire": Color(0.46, 0.38, 0.39),
	"quake": Color(1.12, 1.04, 1.16),
	"sand": Color(2.0, 1.9, 1.36),
	"flood": Color(0.6, 0.6, 0.62),
}
## Comment la matière de chaque calamité prend la lumière : relief, creux, dessous, voile de l'air en plus,
## flou en plus, lumière qui la traverse. Le sable est fin et lumineux : presque pas de relief, très voilé.
const LOOK_MAT := {
	"": {"relief": 6.0, "ao": 0.65, "under": 0.35, "haze": 0.0, "soft": 0.0, "backlight": 0.25, "edge": 0.0, "up_normal": 0.0, "low_out": 0.0, "foot": 0.12, "detail": 1.2, "low_grey": 0.5, "low_haze": 0.0},
	"sand": {"relief": 7.0, "ao": 0.5, "under": 0.15, "haze": 0.16, "soft": 0.4, "backlight": 0.6, "edge": 0.12, "up_normal": 0.3, "low_out": 0.0, "foot": 0.12, "detail": 0.4, "low_grey": 0.0, "low_haze": 0.25},
	"flood": {"relief": 5.0, "ao": 0.6, "under": 0.45, "haze": 0.05, "soft": 0.0, "backlight": 0.2, "edge": 0.1, "up_normal": 0.15, "low_out": 0.0, "foot": 0.12},
	"quake": {"relief": 5.0, "ao": 0.5, "under": 0.25, "haze": 0.2, "soft": 0.1, "backlight": 0.4, "edge": 0.12, "up_normal": 0.2, "low_out": 1.0, "foot": 0.04, "foot_veil": 0.15},
}
## Où se tient la masse dévoilée, à la frappe : la tempête de sable est un mur qui monte du sol juste
## derrière la cité et emplit tout le fond (maquette jour-4-frappe), pas une masse suspendue à droite.
## Le séisme aussi : un mur de poussière qui monte du sol (maquette jour-x-seisme), sans bancs bas (ils
## faisaient un dôme derrière la tour).
## [distance (m), part des cartes qui restent en l'air, taille, distance des bancs bas (m)]
const LOOK_STOP := {
	"sand": [36.0, 0.0, 2.1, 24.0],
	"quake": [32.0, 0.0, 1.6, 26.0],
}
## La lueur qui reste sous la masse quand elle rôde après la pluie de feu.
const GLOW_REST := {"fire": 0.35}

var env: Environment    ## la couleur de son brouillard voile un peu les cartes
var _cards: Array[Dictionary] = []
var _fwd := Vector3.FORWARD
var _side := Vector3.RIGHT
var _ground_at := Callable()
var _stop: Array = STOPS[STOPS.size() - 1]
var _fade := 1.0
var _lift := 1.0     ## les cartes en l'air ne montent qu'à la lisière : au loin, tout le mur est au sol
var _look := ""
var _look_t := 0.0
var _fire := 0.0
var _t := 0.0


## Crée les cartes : `fwd` où regarde la vue d'accueil, à plat ; `ground_at` la hauteur du sable.
func build(fwd: Vector3, ground_at: Callable) -> void:
	for c in _cards:
		(c.mi as Node).queue_free()
	_cards.clear()
	_fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	_side = _fwd.cross(Vector3.UP).normalized()
	_ground_at = ground_at
	var i := 0
	for l: Array in LAYOUT:
		var tex: Texture2D = load(TEX[l[0]])
		var w: float = l[3]
		var h := w * tex.get_height() / tex.get_width()
		var mesh := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0, 0), Vector3(w * 0.5, h, 0), Vector3(-w * 0.5, h, 0)])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/mass_card.gdshader")
		mat.set_shader_parameter("mass_tex", tex)
		mat.set_shader_parameter("flip", l[4])
		mat.set_shader_parameter("seed", float(i) * 1.37)
		mat.set_shader_parameter("grounded", float(l[6]) <= 0.0)
		# Une fumée très ciselée : moins de petit relief, de grosses boules douces.
		mat.set_shader_parameter("detail", 0.3)
		# Après la brume (-2), avant les lueurs et les fumées de la cité, qui passent devant elle.
		mat.render_priority = -1
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-w, -10, -w), Vector3(w * 2, h + 20, w * 2))
		add_child(mi)
		_cards.append({"mi": mi, "mat": mat, "x": l[1], "depth": l[2], "w": w, "h": h, "fire": l[5],
				"lift": l[6], "base": Vector3.ZERO, "low": l[0] == "voile", "extra_haze": 0.0, "extra_soft": 0.0, "low_out": 0.0, "foot": 0.12})
		i += 1
	_place()
	_tint()


## Suit l'avancée de la masse (0 absente, 0,05 à l'horizon, 0,8 à la lisière, 1 au-dessus de la cité).
func follow(approach: float) -> void:
	var a := maxf(approach, STOPS[0][0])
	_stop = STOPS[STOPS.size() - 1]
	for k in STOPS.size() - 1:
		var p: Array = STOPS[k]
		var q: Array = STOPS[k + 1]
		if a <= q[0]:
			var t := smoothstep(0.0, 1.0, (a - p[0]) / (q[0] - p[0]))
			_stop = [a]
			for c in range(1, p.size()):
				_stop.append(lerpf(p[c], q[c], t))
			break
	# Elle apparaît doucement au loin.
	_fade = smoothstep(0.0, 0.06, approach)
	_lift = smoothstep(0.4, 0.8, approach)
	_place()


## Prend l'allure de `kind` (fire, quake, sand, flood ; vide : la masse sans nom), `t` de 0 à 1.
func set_look(kind: String, t: float) -> void:
	if kind != "":
		_look = kind
	_look_t = t
	_tint()
	_place()


## La lueur de la pluie de feu sous la masse, de 0 à 1 (Strike).
func set_fire(amount: float) -> void:
	_fire = amount
	_tint()


func _tint() -> void:
	var tint: Color = LOOKS[""].lerp(LOOKS.get(_look, LOOKS[""]), _look_t)
	var texs: Array = LOOK_TEX.get(_look, [])
	var m0: Dictionary = LOOK_MAT[""]
	var m1: Dictionary = LOOK_MAT.get(_look, m0)
	var glow := maxf(_fire, float(GLOW_REST.get(_look, 0.0)) * _look_t)
	var i := 0
	for c in _cards:
		var tex: Texture2D = load(texs[i % texs.size()]) if not texs.is_empty() else null
		i += 1
		# Les bancs bas, près de la cité, plus clairs : la lune et les feux les éclairent (maquette).
		# Le sable : ses bancs bas gardent sa couleur, plus voilés (low_grey, low_haze).
		var grey := lerpf(m0.low_grey, float(m1.get("low_grey", m0.low_grey)), _look_t)
		c.mat.set_shader_parameter("tint", tint.lerp(Color(0.62, 0.6, 0.68), grey) if c.low else tint)
		c.mat.set_shader_parameter("detail", lerpf(m0.detail, float(m1.get("detail", m0.detail)), _look_t))
		c.mat.set_shader_parameter("fire", glow * float(c.fire))
		for key: String in ["relief", "ao", "under", "backlight", "edge", "up_normal"]:
			c.mat.set_shader_parameter(key, lerpf(m0[key], m1[key], _look_t))
		c.extra_haze = (float(m1.haze) + (float(m1.get("low_haze", 0.0)) if c.low else 0.0)) * _look_t
		c.foot = lerpf(m0.foot, m1.foot, _look_t)
		c.low_out = float(m1.low_out) * _look_t if c.low else 0.0
		c.extra_soft = float(m1.soft) * _look_t
		# Le séisme : le pied du mur reste sombre, il ne se perd pas dans un voile clair (maquette).
		c.mat.set_shader_parameter("foot_veil", lerpf(0.6, float(m1.get("foot_veil", 0.6)), _look_t))
		if not c.low:
			c.mat.set_shader_parameter("look_tex", tex)
			c.mat.set_shader_parameter("look_mix", _look_t if tex else 0.0)


func _place() -> void:
	var dist: float = _stop[1]
	var grow: float = _stop[2]
	var low_d: float = _stop[8]
	var air := _lift
	if LOOK_STOP.has(_look) and _look_t > 0.0:
		var ls: Array = LOOK_STOP[_look]
		var k := _look_t * smoothstep(0.8, 1.0, float(_stop[0]))
		dist = lerpf(dist, ls[0], k)
		air = lerpf(air, air * float(ls[1]), k)
		grow = lerpf(grow, ls[2], k)
		low_d = lerpf(low_d, ls[3], k)
	var left: float = _stop[3]
	for c in _cards:
		var far := dist + float(c.depth)
		# Les bancs bas plus près, à la même taille à l'écran : tout ce qui est latéral suit le rapport.
		var k: float = (low_d + float(c.depth)) / far if c.low else 1.0
		var x: float = (c.x + float(_stop[7])) * k
		var at: Vector3 = _fwd * far * k + _side * x
		var h: float = c.h * grow * _stop[5] * k
		var ground := float(_ground_at.call(at)) if _ground_at.is_valid() else 0.0
		# Le bas de l'image n'est que fumée effilochée : enfoncé dans le sable, sinon le mur flotte ; il se
		# fond au ras du sol (base_y), sans ligne nette là où le sable le coupe.
		var lift := float(c.lift) * grow * air * k
		at.y = ground + (lift - h * 0.06 if lift > 1.0 else -h * 0.2)
		c.base = at
		c.scale = Vector2(grow * k, grow * _stop[5] * k)
		c.mat.set_shader_parameter("base_y", ground)
		c.mat.set_shader_parameter("foot_h", h * float(c.foot))
		# Loin, seule la droite de l'horizon : les cartes à gauche du bord s'effacent.
		var f := _fade * smoothstep(left - 30.0, left + 60.0, x + float(c.w) * grow * 0.25) * (1.0 - float(c.low_out))
		c.mat.set_shader_parameter("fade", f)
		c.mat.set_shader_parameter("haze_amount", minf(0.12 + 0.75 * float(_stop[4]) + float(c.extra_haze), 0.9))
		c.mat.set_shader_parameter("soft", float(_stop[6]) + float(c.extra_soft))
		c.mat.set_shader_parameter("grounded", float(c.lift) * air < 1.0)
		(c.mi as MeshInstance3D).visible = f > 0.01


func _process(delta: float) -> void:
	_t += delta
	if env:
		for c in _cards:
			c.mat.set_shader_parameter("haze", env.fog_light_color)
	# Elles roulent et respirent : chaque carte se balance, enfle et retombe à son rythme.
	var i := 0
	for c in _cards:
		var mi: MeshInstance3D = c.mi
		var s: Vector2 = c.scale
		mi.position = c.base + _side * (4.0 * sin(_t * 0.07 + i * 1.3) + 1.5 * sin(_t * 0.17 + i))
		mi.scale = Vector3(s.x * (1.0 + 0.02 * sin(_t * 0.23 + i * 0.7)), s.y * (1.0 + 0.035 * sin(_t * 0.31 + i * 1.9)), 1.0)
		i += 1
