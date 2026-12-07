class_name LookShots
## Captures pour la direction artistique : une cité comme sur la maquette « semaine 1 »
## (tour de 7 étages, une quinzaine de maisons, deux briqueteries, une scierie), de jour puis de nuit,
## sans interface. Seuls les bâtiments de la v1 restent : le village de départ de l'ancien jeu est retiré.
## Lancer : Godot --path game -- --look=<dossier>

## Avant que la vue se construise : retire le village de l'ancien jeu et pose celui de la maquette.
static func prepare(game: Node) -> void:
	var sim: Sim = game.sim
	sim.res[Defs.BRICKS] = 2000.0
	sim.res[Defs.FOOD] = 2000.0
	sim.res[Defs.BITUMEN] = 500.0
	for k in range(sim.buildings.size() - 1, -1, -1):
		sim._remove_building(k)
	for type in ["ferme", "briqueterie", "maison", "maison", "maison", "maison", "maison", "maison", "maison",
			"maison", "maison", "maison", "briqueterie", "maison", "maison", "maison", "maison"]:
		game._place_near(type)


static func run(game: Node, dir: String) -> void:
	var sim: Sim = game.sim
	game.ui.visible = false
	# Une maison tombée, pour voir la ruine.
	for k in range(sim.buildings.size() - 1, -1, -1):
		var fallen: Dictionary = sim.buildings[k]
		if fallen["type"] == "maison":
			sim.ruins.append({"type": "maison", "i": fallen["i"], "j": fallen["j"]})
			sim._remove_building(k)
			break
	sim.advance(Defs.BUILD_TIME + 30.0)
	sim.floors = 7
	game.cam.tower_top = game.view.tower.top_y()
	game.cam.target = game.view.island.center if game.view.island else Vector3.ZERO
	game.cam.yaw = 0.62
	game.cam.dist = game.home_dist()
	await shoot(game, dir, "jour", 0.34)
	await shoot(game, dir, "nuit", 0.93)
	# De près et sans flou, pour juger les modèles à côté de la planche.
	game.tilt.visible = false
	# Vue de la planche : plus basse et moins grand-angle que la vue d'accueil.
	var top: float = game.view.tower.top_y()
	game.cam.pitch_near = 22.0
	game.cam.pitch_far = 22.0
	game.cam.fov_near = 30.0
	game.cam.fov_far = 30.0
	game.cam.raise_far = 0.0
	game.cam.target = Vector3(0, top * 0.5, 0)
	game.cam.dist = 30.0 + top * 1.6
	await shoot(game, dir, "tour-jour", 0.34)
	await shoot(game, dir, "tour-nuit", 0.93)
	# Chaque modèle de près, de jour puis de nuit.
	for key in ["house", "house_tall", "kiln", "farm"]:
		for b: Dictionary in sim.buildings:
			if game.view.mesh_key(b) == key:
				var xf: Transform3D = game.view.building_xform(b)
				await close_up(game, dir, key, xf.origin, xf.basis.get_euler().y)
				break
	if not sim.ruins.is_empty():
		var r: Dictionary = sim.ruins[0]
		await close_up(game, dir, "ruine", WorldMap.footprint_center(r["i"], r["j"], 1), 0.0)
	game.get_tree().quit()


static func close_up(game: Node, dir: String, name: String, at: Vector3, yaw: float) -> void:
	game.cam.target = at + Vector3(0, 0.6, 0)
	game.cam.dist = 7.0
	game.cam.yaw = 0.62 + yaw
	await shoot(game, dir, name + "-jour", 0.34)
	await shoot(game, dir, name + "-nuit", 0.93)


static func shoot(game: Node, dir: String, name: String, clock: float) -> void:
	game.clock_override = clock
	for i in 90:
		await game.get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(dir)
	game.get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))
