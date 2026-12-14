extends SceneTree
# Filme les bâtisseurs d'un chantier dans la vraie cité, sans rien changer dans game/.
# FRAMES : dossier des images. SCENE : maison (défaut) ou etage. VAR : variante (vide = celle du jeu).
# PROTO : le script des essais. LEN : nombre d'images. PRES=1 : caméra rapprochée, pour juger le geste.
var city
var fr := 0


func grab() -> void:
	root.get_texture().get_image().save_png("%s/f%05d.png" % [OS.get_environment("FRAMES"), fr])
	fr += 1


func wait(n: int) -> void:
	for k in n:
		await process_frame


func _initialize() -> void:
	city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	run()


func run() -> void:
	await wait(5)
	# city.json : le royaume d'exemple sur les parcelles en éventail (cite.ts), à côté de ce script.
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CITY")))
	var floor_scene := OS.get_environment("SCENE") == "etage"
	var site := {}
	# CHANTIER : l'id d'un autre bâtiment à mettre en chantier, à la place de celui de la cité.
	var other := OS.get_environment("CHANTIER")
	for x in base["buildings"]:
		x.erase("tag")
		if other != "" and x["state"] != "ruin":
			x["state"] = "site" if int(x["id"]) == int(other) else "built"
			if x["state"] == "site":
				x["progress"] = 0.5
			else:
				x.erase("progress")
		if x["state"] == "site":
			site = x
			if OS.get_environment("PROGRESS") != "":
				x["progress"] = float(OS.get_environment("PROGRESS"))
	base["floorTag"] = null
	if OS.get_environment("ETAGES") != "":
		base["floors"] = int(OS.get_environment("ETAGES"))
	if OS.get_environment("AVANCE") != "":
		base["floorSite"] = float(OS.get_environment("AVANCE"))
	if not floor_scene:
		base["floorSite"] = null
	var v := OS.get_environment("VAR")
	if v != "":
		# L'essai remplace les bâtisseurs du jeu : même vue, même chantier.
		var proto = load(OS.get_environment("PROTO")).new()
		proto.variant = v
		var old = city.crew
		city.remove_child(old)
		city.add_child(proto)
		proto.setup(city.view, city.city_mat)
		city.crew = proto
		city.finish.crew = proto
		old.queue_free()
	city.rn_show(JSON.stringify(base))
	city.rn_hour(0.34)
	if floor_scene:
		city.rn_site(true, 0, 0, 1, 0.15, 0.3, 0)
	else:
		var dm := KingdomMap.dims(site)
		city.rn_site(false, int(site["i"]), int(site["j"]), dm.x, 0.15, 0.3, dm.y)
	await wait(100)
	if OS.get_environment("PRES") == "1":
		# De près : la même vue, la caméra avancée sur le chantier.
		var rig = city.cam
		var f := 26.0 if floor_scene else 17.0
		if OS.get_environment("ZOOM") != "":
			f = float(OS.get_environment("ZOOM"))
		rig.shift = rig.shift * tan(deg_to_rad(f) * 0.5) / tan(deg_to_rad(rig.fov) * 0.5)
		rig.fov = f
		if not floor_scene and OS.get_environment("CENTRE") != "1":
			# On travaille côté rue : la vue rapprochée s'y décale un peu.
			rig.target += KingdomMap.frame_of(site).basis.z * 1.0
		elif OS.get_environment("BAS") != "":
			rig.target -= Vector3(0, float(OS.get_environment("BAS")), 0)
		rig.apply()
	RenderingServer.frame_post_draw.connect(grab)
	var draws := 0
	var tris := 0
	for k in (int(OS.get_environment("LEN")) if OS.get_environment("LEN") != "" else 240):
		await process_frame
		draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		tris = maxi(tris, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("PERF ", draws, " dessins, ", tris, " triangles")
	quit()
