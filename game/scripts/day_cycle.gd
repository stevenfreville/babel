class_name DayCycle
extends Node
## Journée accélérée : soleil, lune, couleur du ciel, brume et lumières de la ville.

var cycle := 180.0    ## durée d'une journée, en secondes
var t := 0.62         ## heure : 0 minuit, 0,25 lever, 0,5 midi, 0,75 coucher
var speed := 1.0
var night := 0.0      ## 0 en plein jour, 1 en pleine nuit
var day := 1.0
var cast := 0.0       ## force des ombres portées de la cité (SunMap), 0 à 1
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial   ## ciel en dégradé (île dans les nuages), sinon null
var sea: CloudSea
## Désert de l'appli (maquette art/ui/ui-jour-nuit/fonds) : ciel bleu pâle et crème, soleil venu de la
## gauche de la vue d'accueil (`home_yaw`), ombres plus légères, nuit bleu profond éclairée par la lune.
var desert := false
var home_yaw := 0.0
## Désert, le jour : une lumière dorée de fin de journée, franche, et une ambiance faible et mauve, calées au
## pixel sur la référence (art/bible/04-minimal/heros-v2-jour.jpg, Steven, 9 décembre 2026) : le sable au
## soleil y est doré, les ombres portées (SunMap) mauves et nettement plus sombres.
var desert_sun := 2.1
var desert_amb := 0.45
## Le soleil reste bas toute la journée : les ombres longues et les murs modelés de la référence.
const DESERT_EL_LOW := 0.45    ## hauteur du soleil du désert au lever et au coucher, en radians (26°)
const DESERT_EL_HIGH := 0.66   ## et à midi (38°)
## L'orage du scroll (appli Calamity) : 0 ciel normal, 1 plein orage. Il glisse vers `storm_target`
## en quelques secondes. Couleurs grises et douces, jamais vives : le ciel se voile, le soleil faiblit,
## les ombres s'estompent.
var storm := 0.0
var storm_target := 0.0
## La pluie de feu éclaire la scène (Strike) : 0 rien, 1 en plein. La nuit, l'ambiance et la lune
## tirent vers l'orangé, comme la maquette (art/ui/calamites-phases/fonds/nuit-4-frappe.jpg).
var fire := 0.0
const FIRE_AMBIENT := Color("#d08a70")
## La lumière des autres frappes (Strike), de 0 à 1, mesurée sur leur maquette (art/ui/calamites-phases/
## fonds). Par calamité, [jour, nuit] : ambiance (couleur, part prise, énergie), soleil ou lune (couleur,
## part prise, énergie), ombres (facteur) et la part du voile de l'orage effacée (0 à 1).
var grade := 0.0
var grade_kind := ""
const GRADES := {
	"sand": [
		{"amb": Color("#b88c5c"), "amb_k": 0.7, "amb_e": 0.72, "sun": Color("#ffc07e"), "sun_k": 0.6, "sun_e": 0.62, "shadow": 0.6, "unstorm": 0.0},
		{"amb": Color("#6a4a3a"), "amb_k": 0.5, "amb_e": 0.9, "sun": Color("#c08a6a"), "sun_k": 0.5, "sun_e": 0.8, "shadow": 0.5, "unstorm": 0.0},
	],
	"flood": [
		{"amb": Color("#8a9098"), "amb_k": 0.6, "amb_e": 0.9, "sun": Color("#c8ccd8"), "sun_k": 0.6, "sun_e": 0.45, "shadow": 0.4, "unstorm": 0.0},
		{"amb": Color("#8a827c"), "amb_k": 0.7, "amb_e": 2.0, "sun": Color("#c8c0b4"), "sun_k": 0.5, "sun_e": 1.8, "shadow": 0.5, "unstorm": 0.5, "blue": 0.6},
	],
	"quake": [
		{"amb": Color("#8a7084"), "amb_k": 0.75, "amb_e": 0.75, "sun": Color("#e0b0a8"), "sun_k": 0.6, "sun_e": 0.45, "shadow": 0.6, "unstorm": 0.0},
		{"amb": Color("#5a5068"), "amb_k": 0.4, "amb_e": 1.0, "sun": Color("#b8a8c8"), "sun_k": 0.4, "sun_e": 0.9, "shadow": 0.7, "unstorm": 0.0},
	],
}
const FIRE_LIGHT := Color("#ffb08a")
const STORM_SECONDS := 3.0
const STORM_SKY := Color("#b5b0b6")        ## horizon gris tourterelle
const STORM_SKY_NIGHT := Color("#22263c")
const STORM_MIDDLE := Color("#a29fad")
const STORM_ZENITH := Color("#7e8197")     ## ardoise
const STORM_ZENITH_NIGHT := Color("#060a1a")
const STORM_CLOUD_TOP := Color("#c6c2c8")
const STORM_CLOUD_LOW := Color("#9d97a2")
const STORM_AMBIENT := Color("#a7a5b1")
## La verdure (Greening) change l'air du désert, le jour : un ciel terne et blanchi sur la terre morte, puis clair et
## de plus en plus frais. De 0 (sec) à 1 (printemps) ; négatif : le ciel doré de la scène, sans verdure.
var fresh := -1.0
const AIR := {   ## [terre morte, premières pousses, printemps]
	"horizon": [Color("#e6cfae"), Color("#f6e3c2"), Color("#ecead8")],
	"middle": [Color("#dccbb0"), Color("#f1e0bf"), Color("#dde3dc")],
	"zenith": [Color("#cfc0a8"), Color("#dfd6bd"), Color("#b4cbd4")],
}
const SPRING_SUN := Color("#ffeacb")
var _sky_gold := {}   ## le ciel doré de la scène (KingdomCity._desert_look), qui reste celui du matin et du soir
var _sky_base := {}   ## les couleurs du ciel sans orage, lues une fois dans le matériau

var _sky := Gradient.new()
var _light := Gradient.new()
var _amb := Gradient.new()
var _pastel := Gradient.new()   ## horizon du ciel de l'île : pêche à l'aube, crème le jour, rose le soir
var _sand := Gradient.new()     ## horizon du désert : crème le jour, orangé aux deux bouts, bleu la nuit
var _sand_amb := Gradient.new()
var _sand_light := Gradient.new()   ## soleil du désert : presque blanc le jour, la chaleur vient du sable


func _init() -> void:
	_sky.offsets = PackedFloat32Array([0.0, 0.2, 0.25, 0.32, 0.5, 0.68, 0.75, 0.8, 0.86, 1.0])
	_sky.colors = PackedColorArray([
		Color("#1a2240"), Color("#26294a"), Color("#c98a78"), Color("#ecd3b2"), Color("#eedcbd"),
		Color("#f0cfa0"), Color("#d99a7a"), Color("#4a3a62"), Color("#1f2646"), Color("#1a2240")])
	_light.offsets = PackedFloat32Array([0.0, 0.22, 0.26, 0.32, 0.4, 0.6, 0.68, 0.74, 0.78, 1.0])
	_light.colors = PackedColorArray([
		Color("#a8b8ff"), Color("#a8b8ff"), Color("#ff9a5a"), Color("#ffd2a0"), Color("#fff1dc"),
		Color("#fff1dc"), Color("#ffcf96"), Color("#ff8a4c"), Color("#a8b8ff"), Color("#a8b8ff")])
	_pastel.offsets = PackedFloat32Array([0.0, 0.2, 0.26, 0.33, 0.5, 0.67, 0.74, 0.8, 1.0])
	_pastel.colors = PackedColorArray([
		Color("#33427a"), Color("#4a4a82"), Color("#f2b8a2"), Color("#f8d3bf"), Color("#f5e2d2"),
		Color("#f8d0b4"), Color("#efa08c"), Color("#5d5288"), Color("#33427a")])
	_sand.offsets = PackedFloat32Array([0.0, 0.2, 0.26, 0.33, 0.5, 0.67, 0.74, 0.8, 1.0])
	_sand.colors = PackedColorArray([
		Color("#2a4572"), Color("#30497a"), Color("#efb48e"), Color("#f7d2a6"), Color("#f8d4a2"),
		Color("#f8cd98"), Color("#eda276"), Color("#45507f"), Color("#2a4572")])
	_sand_light.offsets = PackedFloat32Array([0.0, 0.22, 0.26, 0.32, 0.4, 0.6, 0.68, 0.74, 0.78, 1.0])
	_sand_light.colors = PackedColorArray([
		Color("#9cc0ff"), Color("#9cc0ff"), Color("#ffb889"), Color("#ffd3a8"), Color("#ffd9ae"),
		Color("#ffd9ae"), Color("#ffcd98"), Color("#ff9f6a"), Color("#9cc0ff"), Color("#9cc0ff")])
	_sand_amb.offsets = PackedFloat32Array([0.0, 0.22, 0.27, 0.35, 0.65, 0.74, 0.8, 1.0])
	_sand_amb.colors = PackedColorArray([
		Color("#304674"), Color("#384c78"), Color("#a99ac2"), Color("#af9ace"), Color("#af9ace"),
		Color("#a08cb8"), Color("#45527c"), Color("#304674")])
	_amb.offsets = PackedFloat32Array([0.0, 0.22, 0.27, 0.35, 0.65, 0.74, 0.8, 1.0])
	_amb.colors = PackedColorArray([
		Color("#3d4f8a"), Color("#4a4f86"), Color("#9a8fb8"), Color("#d8d2d6"), Color("#d8d2d6"),
		Color("#8a80b4"), Color("#5a5590"), Color("#3d4f8a")])


func _process(delta: float) -> void:
	t = fposmod(t + delta * speed / cycle, 1.0)
	storm = move_toward(storm, storm_target, delta / STORM_SECONDS)
	apply()


func apply() -> void:
	var h := -cos(t * TAU)    # hauteur du soleil : -1 à minuit, 1 à midi
	night = 1.0 - smoothstep(-0.3, 0.12, h)
	day = smoothstep(-0.1, 0.3, h)
	var sun_e := smoothstep(-0.04, 0.12, h)
	var moon_e := smoothstep(0.02, 0.25, -h)
	var az := t * TAU + 0.6
	var el := asin(clampf(h, -1.0, 1.0)) * 0.62 + 0.08
	if sky_mat:
		# Île : un soleil toujours assez haut (30° au lever), comme la lumière douce de la maquette.
		# Le sol reste clair et les ombres courtes : la tour n'assombrit plus la moitié de l'île le matin.
		el = asin(clampf(h, -1.0, 1.0)) * 0.5 + 0.55
	if h < 0.0:
		az += PI
		el = asin(clampf(-h, -1.0, 1.0)) * 0.55 + 0.2
	if desert:
		# Le jour, de la gauche et un peu de derrière, comme la maquette ; il tourne un peu dans la journée.
		# La nuit, la lune en face de la vue, sur la gauche.
		if h >= 0.0:
			el = DESERT_EL_LOW + (DESERT_EL_HIGH - DESERT_EL_LOW) * h
		az = home_yaw - 1.75 + (t - 0.5) * 0.8 if h >= 0.0 else home_yaw + PI + 0.6
	sun.rotation = Vector3(-el, az, 0.0)
	# Ombres douces : direction au sol, longueur par mètre de hauteur, opacité.
	var ld := Basis.from_euler(sun.rotation) * Vector3.FORWARD
	RenderingServer.global_shader_parameter_set("shadow_dir", Vector2(ld.x, ld.z))
	RenderingServer.global_shader_parameter_set("shadow_len", clampf(Vector2(ld.x, ld.z).length() / maxf(-ld.y, 0.01), 0.2, 2.6))
	var clear := 1.0 - storm
	cast = (sun_e + moon_e * 0.6) * (1.0 - storm * 0.6)
	var shadow_alpha := (sun_e * (0.5 if desert else 0.9) + moon_e * (0.4 if desert else 0.35)) * (1.0 - storm * 0.6)
	RenderingServer.global_shader_parameter_set("rays", sun_e * (1.0 - smoothstep(0.25, 0.6, h)) * clear)
	# Au désert, une lune franche : les toits et le sable tournés vers elle s'éclairent, comme la maquette.
	# Au désert, l'orage rend le soleil voilé d'avant (0,95) et son ambiance (0,74) : le ciel gris reste doux.
	var sun_day := (lerpf(desert_sun, 0.95, storm) if desert else 0.95) if sky_mat else 0.7
	sun.light_energy = (sun_e * sun_day + moon_e * (0.6 if desert else 0.35)) * (1.0 - storm * 0.45)
	sun.light_color = _sand_light.sample(t) if desert else _light.sample(t)
	var airy := smoothstep(0.35, 0.95, day) if desert and fresh >= 0.0 else 0.0
	if airy > 0.0:
		sun.light_color = sun.light_color.lerp(SPRING_SUN, fresh * 0.7 * airy)
	var sky := _sky.sample(t)
	if sky_mat:
		# Ciel pastel de l'île : la brume et le lointain de la mer de nuages prennent la couleur de l'horizon.
		# Au désert, la brume fond les dunes lointaines dans l'horizon.
		sky = _sand.sample(t) if desert else _pastel.sample(t)
		if airy > 0.0:
			sky = sky.lerp(_air("horizon"), airy)
		sky = _stormy(sky, STORM_SKY.lerp(STORM_SKY_NIGHT, night), 0.65)
		sky_mat.set_shader_parameter("horizon", sky)
		sky_mat.set_shader_parameter("below", sky)
		if desert:
			sky_mat.set_shader_parameter("sun_side", clear * clear * (1.0 - (0.2 + 0.45 * maxf(fresh, 0.0)) * airy))
			if _sky_gold.is_empty():
				for key: String in ["middle", "zenith"]:
					_sky_gold[key] = sky_mat.get_shader_parameter(key)
		_storm_sky()
		if desert and fresh >= 0.0:
			# Le haut du ciel suit la verdure, sous le même voile que le reste quand l'orage vient.
			for key: String in ["middle", "zenith"]:
				var own := (_sky_gold[key] as Color).lerp(_air(key), airy)
				sky_mat.set_shader_parameter(key, own.lerp(STORM_MIDDLE if key == "middle" else STORM_ZENITH, storm * 0.7))
	else:
		sky = _stormy(sky, STORM_SKY.lerp(STORM_SKY_NIGHT, night), 0.65)
	if sea:
		sea.set_far_color(sky)
	env.background_color = sky
	env.fog_light_color = sky
	env.ambient_light_color = _stormy(_sand_amb.sample(t) if desert else _amb.sample(t), STORM_AMBIENT, 0.4 * (1.0 - night))
	# Ombres claires le jour : l'ambiance porte une bonne part de la lumière.
	# Île : rendu sans courbe de tons, une ambiance plus faible le jour pour ne pas brûler l'argile claire.
	env.ambient_light_energy = lerpf(0.85, 0.74, day) if sky_mat else lerpf(0.55, 1.05, day)
	if desert:
		env.ambient_light_energy = lerpf(0.55, lerpf(desert_amb, 0.74, storm), day)
	env.ambient_light_energy *= 1.0 - storm * 0.15
	if fire > 0.0:
		# Le feu creuse les contrastes, comme la maquette : l'ombre reste bleue et sombre, la lune (le jour,
		# le soleil) éclaire franchement, l'orage ne voile plus la lumière ; le chaud vient des feux.
		var k := fire * night
		env.ambient_light_color = env.ambient_light_color.lerp(FIRE_AMBIENT, k * 0.4)
		env.ambient_light_energy *= 1.0 + 0.1 * k - 0.2 * (fire - k)
		sun.light_energy *= lerpf(1.0, 1.0 / (1.0 - storm * 0.45), fire) * (1.0 + 1.0 * k)
		sun.light_color = sun.light_color.lerp(FIRE_LIGHT, k * 0.35)
		shadow_alpha = lerpf(shadow_alpha, minf(shadow_alpha / maxf(1.0 - storm * 0.6, 0.01) * 1.3, 0.85), fire)
	if grade > 0.0 and GRADES.has(grade_kind):
		var gd: Dictionary = GRADES[grade_kind][0]
		var gn: Dictionary = GRADES[grade_kind][1]
		var k := grade
		var amb: Color = (gd.amb as Color).lerp(gn.amb, night)
		var sun_c: Color = (gd.sun as Color).lerp(gn.sun, night)
		var unstorm := lerpf(gd.unstorm, gn.unstorm, night) * k
		env.ambient_light_color = env.ambient_light_color.lerp(amb, lerpf(gd.amb_k, gn.amb_k, night) * k)
		env.ambient_light_energy *= lerpf(1.0, lerpf(gd.amb_e, gn.amb_e, night), k)
		sun.light_energy *= lerpf(1.0, lerpf(gd.sun_e, gn.sun_e, night), k) / (1.0 - storm * 0.45 * unstorm)
		sun.light_color = sun.light_color.lerp(sun_c, lerpf(gd.sun_k, gn.sun_k, night) * k)
		shadow_alpha *= lerpf(1.0, lerpf(gd.shadow, gn.shadow, night), k)
	RenderingServer.global_shader_parameter_set("shadow_alpha", shadow_alpha)
	env.glow_intensity = lerpf(0.12, 0.9, night)
	RenderingServer.global_shader_parameter_set("night", night)
	# Sous la pluie de feu, l'argile garde sa couleur chaude la nuit, comme la maquette.
	# Sous la crue, la nuit grise et chaude de l'orage remplace le bleu de lune.
	var unblue := 0.0
	if grade > 0.0 and GRADES.has(grade_kind):
		unblue = float(GRADES[grade_kind][1].get("blue", 0.0)) * grade * night
	RenderingServer.global_shader_parameter_set("night_blue", (1.0 - 0.6 * fire * night) * (1.0 - unblue) if desert else 0.0)


## La couleur du ciel selon la verdure : la terre morte, les premières pousses (fresh 0,4), puis le printemps.
func _air(key: String) -> Color:
	var c: Array = AIR[key]
	return (c[0] as Color).lerp(c[1], clampf(fresh * 2.5, 0.0, 1.0)).lerp(c[2], clampf(fresh, 0.0, 1.0))


## Une couleur voilée par l'orage : `amount` est la part prise par la teinte d'orage en plein orage.
func _stormy(c: Color, gray: Color, amount: float) -> Color:
	return c.lerp(gray, storm * amount) if storm > 0.0 else c


## Le haut du ciel et ses nuages passent au gris ardoise. Rien n'est touché tant qu'il n'y a pas d'orage :
## les couleurs de départ (posées par la scène) sont lues une fois, puis rendues quand l'orage s'en va.
func _storm_sky() -> void:
	var keys := ["middle", "zenith", "zenith_night", "cloud_top", "cloud_low"]
	if _sky_base.is_empty():
		if storm <= 0.0:
			return
		for k in keys:
			var v = sky_mat.get_shader_parameter(k)
			if v == null and sky_mat.shader:   # jamais posée par la scène : la valeur du shader
				v = RenderingServer.shader_get_parameter_default(sky_mat.shader.get_rid(), k)
			_sky_base[k] = v
	var to := [STORM_MIDDLE, STORM_ZENITH, STORM_ZENITH_NIGHT, STORM_CLOUD_TOP, STORM_CLOUD_LOW]
	for n in keys.size():
		var base = _sky_base[keys[n]]
		if base is Color:
			sky_mat.set_shader_parameter(keys[n], (base as Color).lerp(to[n], storm * 0.7))
		elif base is Vector3:
			var b := Color(base.x, base.y, base.z).lerp(to[n], storm * 0.7)
			sky_mat.set_shader_parameter(keys[n], Vector3(b.r, b.g, b.b))
	if storm <= 0.0:
		_sky_base.clear()


func clock() -> String:
	var hours := t * 24.0
	return "%02d:%02d" % [int(hours), int(fposmod(hours, 1.0) * 60.0)]
