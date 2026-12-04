class_name Clouds
extends Node3D
## Quelques nuages ronds et simples qui dérivent avec le vent (le même que la fumée et les fanions),
## avec leurs ombres douces qui glissent sur la ville. Leurs boules gonflent doucement (shader).
## Au bord du ciel, un nuage s'efface puis revient de l'autre côté.

const COUNT := 10
const WIND := Vector3(0.958, 0, 0.287)   ## même vent que la fumée des fours et les fanions
const SKY_R := 95.0    ## rayon du disque de ciel où vivent les nuages
const FADE_W := 22.0   ## largeur du bord où ils s'effacent
const GAP := 14.0      ## couloir sans nuage au-dessus de la tour, pour ne jamais la traverser
const SPREAD := 70.0   ## écart maximal à la ligne du vent qui passe par la tour

var clouds: Array[MeshInstance3D] = []
var along := PackedFloat32Array()    ## position dans le sens du vent
var across := PackedFloat32Array()   ## position en travers du vent
var height := PackedFloat32Array()
var speed := PackedFloat32Array()
var size := PackedFloat32Array()
var yaw := PackedFloat32Array()
var phase := PackedFloat32Array()
var shadow_mm: MultiMesh
var shadow_node: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()
var t := 0.0


func build() -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/cloud.gdshader")
	material.set_shader_parameter("sky_r", SKY_R)
	material.set_shader_parameter("fade_w", FADE_W)
	rng.seed = 5
	var wind_yaw := atan2(-WIND.z, WIND.x)   # le long du nuage suit le vent
	var entries := []
	for i in COUNT:
		var st := Geo.begin()
		var puffs := rng.randi_range(3, 5)
		var s := rng.randf_range(3.0, 5.0)
		for k in puffs:
			var x := (k - (puffs - 1) * 0.5) * s * 0.9 + rng.randf_range(-0.4, 0.4)
			var r := s * rng.randf_range(0.7, 1.05) * (1.0 - absf(k - (puffs - 1) * 0.5) * 0.18)
			# La couleur ne sert pas au rendu : elle donne au shader le centre, la taille et le rythme de la boule.
			var code := Color(x / 30.0 + 0.5, r / 6.0, rng.randf(), 1.0)
			Geo.sphere(st, Vector3(x, rng.randf_range(-0.3, 0.5), rng.randf_range(-0.8, 0.8)), r, 5, 9, code)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(1, 0.5, 0.8)
		add_child(mi)
		clouds.append(mi)
		# Répartis des deux côtés du couloir, à toutes les distances.
		var side := 1.0 if i % 2 == 0 else -1.0
		var slot := (float(i >> 1) + rng.randf()) / ceilf(COUNT * 0.5)
		across.append(side * lerpf(GAP, SPREAD, slot))
		along.append(rng.randf_range(-1.0, 1.0) * _reach(across[i]))
		height.append(rng.randf_range(20.0, 28.0))
		speed.append(rng.randf_range(0.7, 1.2))
		size.append(s * puffs * 0.9)
		yaw.append(wind_yaw + rng.randf_range(-0.35, 0.35))
		phase.append(rng.randf() * TAU)
		entries.append(Shadows.entry(Vector3.ZERO, Vector2.ONE, 0.0, 0.0, 1.0, 0.4, true))
	shadow_node = Shadows.make_multimesh(entries, Shadows.make_material(false))
	shadow_mm = shadow_node.multimesh
	add_child(shadow_node)
	_process(0.0)


## Demi-longueur de la traversée du ciel pour un nuage à cette distance de la ligne centrale.
func _reach(v: float) -> float:
	return sqrt(maxf(SKY_R * SKY_R - v * v, 0.0))


func _process(delta: float) -> void:
	t += delta
	var side := Vector3(-WIND.z, 0, WIND.x)
	for i in COUNT:
		along[i] += speed[i] * delta
		if along[i] > _reach(across[i]):
			# Sorti du ciel : il revient de l'autre côté, sur une autre ligne, du même côté de la tour.
			across[i] = signf(across[i]) * rng.randf_range(GAP, SPREAD)
			along[i] = -_reach(across[i])
		var p := WIND * along[i] + side * across[i]
		p.y = height[i] + sin(t * 0.05 + phase[i]) * 0.8
		clouds[i].position = p
		clouds[i].rotation.y = yaw[i]
		var fade := 1.0 - smoothstep(SKY_R - FADE_W, SKY_R, Vector2(p.x, p.z).length())
		var b := Basis(Vector3.UP, yaw[i]).scaled(Vector3(size[i] * 1.2, 1, size[i] * 0.7))
		shadow_mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, Shadows.Y, p.z)))
		shadow_mm.set_instance_custom_data(i, Color(p.y, 1.0, 0.4 * fade, 1.0))
