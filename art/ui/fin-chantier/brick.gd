extends SceneTree
# Proposition C : la brique estampée du focus, puis rangée dans le mur. Hors du jeu : une petite scène à part.
const O24 := 24.0
const W := 3.0
const H := 1.32
const D := 1.0
const GAP := 0.07
const ICONS := {
	"maison": "M4 11l8-6 8 6M6 10v9h12v-9M10 19v-5h4v5",
	"scierie": "M5.2 16.5L3.7 14.1L5.9 13.5L5.6 10.8L7.8 11.2L8.7 8.6L10.5 9.9L12.5 7.9L13.5 9.9L16.1 9L16.2 11.2L19 11.5L18.1 13.5L20.5 15L18.8 16.5M2.5 16.5h19M5 16.5v4.5M19 16.5v4.5",
	"four": "M4 19a8 8 0 0 1 16 0zM10 19v-3a2 2 0 0 1 4 0v3M13 8c1-1.2 0-2.3 1-3.5",
	"etage": "M7 20v-7h10v7M8.5 13V9h7v4M10 9V5h4v4M5 20h14",
	"brique": "M4 11l8-6 8 6M6 10v9h12v-9M6 13.2h12M6 16.2h4M14 16.2h4M10 19v-3.6h4V19",
	"jardin": "M3 20h18M4.5 20v-3h15v3M12 17c0-3 .4-5.6-.2-8M11.8 9C10 6.8 7.3 6.2 4.8 7.2M11.8 9c1.8-2.2 4.5-2.8 7-1.8M11.8 9C10.2 8.2 7.6 8.6 6 10.6M11.8 9c1.6-.8 4.2-.4 5.8 1.6",
}
var shader: Shader
var rng := RandomNumberGenerator.new()
var t := 0.0
var cam: Camera3D
var torch: OmniLight3D
var sweep: OmniLight3D

# Un coin (le roseau dans l'argile) et un clou : les chiffres de Babylone, la dizaine et l'unité.
func ten(x: float, y: float, s: float) -> String:
	return "<path d='M%f %f L%f %f L%f %f L%f %f Z'/>" % [x, y, x + s, y - s * 0.8, x + s * 0.62, y, x + s, y + s * 0.8]
func one(x: float, y: float, s: float) -> String:
	return "<path d='M%f %f L%f %f L%f %f L%f %f L%f %f Z'/>" % [x - s * 0.42, y - s, x + s * 0.42, y - s, x + s * 0.1, y - s * 0.35, x, y + s, x - s * 0.1, y - s * 0.35]

func digits(minutes: int, x: float, y: float) -> String:
	var out := ""
	var groups := [minutes] if minutes < 60 else [minutes / 60, minutes % 60]
	for g: int in groups:
		if g == 0: continue
		for k in g / 10:
			out += ten(x, y, 34.0)
			x += 36.0
		if g / 10 > 0: x += 18.0
		var u := g % 10
		var cols := mini(u, 3)
		for k in u:
			var two := u > 3
			out += one(x + (k % 3) * 34.0, y + ((-30.0 if k < 3 else 34.0) if two else 0.0), 27.0 if two else 42.0)
		x += cols * 34.0 + 26.0
	return out

func height(icon: String, minutes: int) -> ImageTexture:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='900' height='396' viewBox='0 0 900 396'><rect width='900' height='396' fill='white'/>"
	svg += "<rect x='34' y='34' width='832' height='328' rx='26' fill='none' stroke='#8a8a8a' stroke-width='9'/>"
	svg += "<g transform='translate(90,70) scale(10.7)' fill='none' stroke='black' stroke-width='1.25' stroke-linecap='round' stroke-linejoin='round'><path d='%s'/></g>" % ICONS[icon]
	svg += "<g fill='black' stroke='black' stroke-width='5' stroke-linejoin='round'>%s</g></svg>" % digits(minutes, 452, 198)
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.convert(Image.FORMAT_RGB8)
	for k in 2:   # les bords de l'empreinte sont doux
		img.resize(300, 132, Image.INTERPOLATE_LANCZOS)
		img.resize(900, 396, Image.INTERPOLATE_CUBIC)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func make(icon: String, minutes: int, press: float) -> MeshInstance3D:
	var st := Geo.begin()
	Geo.round_box(st, Vector3.ZERO, Vector3(W, H, D), Color.WHITE, 0.09, null, 2, 0.12)
	Geo.box(st, Vector3(0, -H * 0.5 + 0.1, 0), Vector3(W - 0.06, 0.2, D - 0.06), Color.WHITE, 0.04)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("relief", height(icon, minutes))
	m.set_shader_parameter("press", press)
	m.set_shader_parameter("seed", rng.randf() * 50.0)
	var warm := rng.randf_range(-0.5, 0.5)
	m.set_shader_parameter("clay", Color(0.66 + warm * 0.07, 0.49 + warm * 0.06, 0.35 + warm * 0.05))
	mi.material_override = m
	return mi


var fr := 0
func grab() -> void:
	root.get_texture().get_image().save_png("%s/f%08d.png" % [OS.get_environment("FRAMES"), fr])
	fr += 1

func _initialize() -> void:
	RenderingServer.frame_post_draw.connect(grab)
	rng.seed = 11
	shader = Shader.new()
	shader.code = FileAccess.get_file_as_string(OS.get_environment("CITY").get_base_dir() + "/brick.gdshader")
	run()

func smooth(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * (3 - 2 * x)
func out3(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0, 1), 3.0)

func run() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#10152f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5a64a0")
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	w.add_child(we)
	cam = Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.position = Vector3(0, 0, 9.0)
	torch = OmniLight3D.new()
	torch.light_color = Color(1.0, 0.80, 0.56)
	torch.omni_range = 16.0
	torch.omni_attenuation = 0.9
	w.add_child(torch)
	sweep = OmniLight3D.new()
	sweep.light_color = Color(1.0, 0.86, 0.6)
	sweep.omni_range = 7.0
	sweep.light_energy = 0.0
	w.add_child(sweep)
	# Le mur : des rangs décalés, une place vide au milieu.
	var wall := Node3D.new()
	w.add_child(wall)
	var kinds := [["scierie", 25], ["etage", 35], ["maison", 25], ["jardin", 15], ["four", 45], ["maison", 25], ["etage", 40], ["brique", 45], ["maison", 25], ["etage", 45], ["scierie", 25]]
	var n := 0
	var bricks: Array = []
	for r in range(-3, 4):
		for c in range(-2, 3):
			var x := c * (W + GAP) + (0.0 if r % 2 == 0 else (W + GAP) * 0.5)
			var y := r * (H + GAP)
			if r == 0 and c == 0: continue
			var k: Array = kinds[n % kinds.size()]
			n += 1
			var b := make(k[0], k[1], 1.0)
			wall.add_child(b)
			# Au-dessus de la place vide, le mur n'est pas encore monté.
			if r > 1 or (r == 1 and c >= 0) or (r == 0 and c > 0):
				b.visible = false
			b.position = Vector3(x + rng.randf_range(-0.02, 0.02), y, rng.randf_range(-0.05, 0.05))
			b.rotation = Vector3(0, rng.randf_range(-0.012, 0.012), rng.randf_range(-0.006, 0.006))
			bricks.append(b)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(20, 3.2 * (H + GAP), 0.4)
	back.mesh = bm
	var bk := StandardMaterial3D.new()
	bk.albedo_color = Color(0.1, 0.07, 0.06)
	back.material_override = bk
	wall.add_child(back)
	back.position = Vector3(0, -2.15 * (H + GAP), -0.55)
	wall.position = Vector3(0, 0, -7.0)
	# La brique neuve, et le sceau
	var mine := make("maison", 25, 0.0)
	(mine.material_override as ShaderMaterial).set_shader_parameter("clay", Color(0.76, 0.565, 0.40))
	w.add_child(mine)
	var seal := Node3D.new()
	var st := Geo.begin()
	Geo.round_box(st, Vector3(0, 0, 0.3), Vector3(W * 0.95, H * 0.93, 0.5), Geo.col("#8d8378"), 0.08, null, 2, 0.1)
	Geo.box(st, Vector3(0, 0, 0.75), Vector3(0.75, 0.5, 0.5), Geo.col("#a07a50"), 0.12)
	Geo.box(st, Vector3(0, 0, 1.3), Vector3(0.55, 0.36, 0.9), Geo.col("#b08a5e"), 0.12)
	var sm := MeshInstance3D.new()
	sm.mesh = st.commit()
	var sd := ShaderMaterial.new()
	sd.shader = shader
	sd.set_shader_parameter("use_vertex", 1.0)
	sd.set_shader_parameter("press", 0.0)
	sm.material_override = sd
	seal.add_child(sm)
	w.add_child(seal)
	var fx = load("res://scripts/fx.gd").new()
	w.add_child(fx)
	fx.init_materials()
	for k in 20: await process_frame
	print("MARK brique ", fr)
	var hit := 1.45
	var lift := 1.85
	var go := 4.3
	var clonk := 5.05
	var m := mine.material_override as ShaderMaterial
	for k in 225:
		t = k / 30.0
		torch.light_energy = 4.6 + 0.35 * sin(t * 9.0) + 0.25 * sin(t * 17.3 + 1.0)
		var g := smooth((t - go) / (clonk - go))
		torch.position = Vector3(-4.6, 4.6, 1.6).lerp(Vector3(-5.4, 4.8, -3.0), g)
		# la brique monte et se présente
		var a := out3(t / 1.0)
		mine.position = Vector3(0, lerpf(-7.0, 0.75, a), -1.6)
		mine.rotation = Vector3(lerpf(-1.1, -0.08, a), lerpf(1.2, -0.16, a), lerpf(0.25, 0.0, a))
		# le coup
		var r := t - hit
		if r > 0:
			mine.position.z -= 0.32 * sin(minf(r * 9.0, PI)) * exp(-r * 2.0)
			mine.rotation.x += 0.05 * sin(r * 22.0) * exp(-r * 6.0)
		# après le coup, elle se tourne doucement pour montrer l'empreinte
		if t > lift:
			var q := t - lift
			mine.rotation.y += (0.30 * sin(q * 1.35)) * (1.0 - g)
			mine.rotation.x += 0.05 * sin(q * 1.1) * (1.0 - g)
		seal.visible = t > 0.7 and t < 3.0
		var down := clampf((t - 0.95) / (hit - 0.95), 0, 1)
		var away := smooth((t - lift) / 0.7)
		var front := mine.global_transform.basis.z.normalized()
		seal.basis = mine.global_transform.basis
		seal.position = mine.position + front * (D * 0.5 + 4.6 * pow(1.0 - down, 2.0) + 2.2 * away) + Vector3(5.0 * away, 4.6 * away, 0) + Vector3(0, 1.4, 0) * (1.0 - down)
		m.set_shader_parameter("press", 1.0 if t >= hit else 0.0)
		m.set_shader_parameter("wet", smoothstep(0.0, 0.1, r) * exp(-maxf(r - 0.3, 0.0) * 0.8))
		if k == int(hit * 30) + 1:
			puff(fx, mine.position + Vector3(0, 0, 0.6), 34, 0.75, 1.2, Vector2(W, H) * 0.5)
		# la lumière rase passe sur l'empreinte
		var s := clampf((t - 2.1) / 1.6, 0, 1)
		sweep.position = mine.position + Vector3(lerpf(-3.2, 3.2, s), 0.9, 1.5)
		sweep.light_energy = 2.6 * sin(s * PI)
		# elle rejoint le mur
		if t > go:
			var at := mine.position
			mine.position = at.lerp(Vector3(0, 0, -7.0), g) + Vector3(0, 0.9 * sin(g * PI) * 0.5, 0)
			mine.rotation = mine.rotation.lerp(Vector3.ZERO, g)
		wall.position = Vector3(0, lerpf(-11.0, 0.0, out3((t - go + 0.25) / 1.0)), -7.0)
		if k == int(clonk * 30):
			puff(fx, Vector3(0, -0.5, -6.3), 26, 0.6, 1.3, Vector2(W * 0.55, 0.25))
		var c2 := t - clonk
		if c2 > 0: mine.position.y += 0.05 * exp(-c2 * 12.0) * cos(c2 * 40.0)
		var z := smooth((t - go) / 1.6)
		cam.position = Vector3(0, lerpf(-0.35, -1.15, z), lerpf(9.0, 6.0, z))
		# le mur reste dans l'ombre tant qu'on regarde la brique
		for b in bricks:
			((b as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("dim", lerpf(0.45, 1.0, smooth((t - go + 0.2) / 1.2)))
		await process_frame
	print("MARK fin ", fr)
	quit()

func puff(fx, pos: Vector3, amount: int, size: float, life: float, box: Vector2) -> void:
	fx.burst({"kind": "poudre", "amount": amount, "life": life, "size": size, "pos": pos, "box": Vector3(box.x, box.y, 0.1),
		"dir": Vector3(0, 0.2, 1), "spread": 100.0, "vmin": 0.4, "vmax": 1.5, "gravity": Vector3(0, -0.5, 0), "damping": 1.4, "from": 0.4, "to": 1.3,
		"ramp": fx._ramp([Color(0.75, 0.55, 0.4, 0), Color(0.75, 0.55, 0.4, 0.28), Color(0.7, 0.5, 0.36, 0)] as Array[Color], [0.0, 0.12, 1.0] as Array[float])}, 0.0, 0.08, life + 0.2)
