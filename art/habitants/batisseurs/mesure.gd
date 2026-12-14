extends SceneTree
# Les mesures du chantier et du sommet de la tour, pour caler les essais.
func _initialize() -> void:
	var city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	for k in 5:
		await process_frame
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CITY")))
	city.rn_show(JSON.stringify(base))
	for k in 20:
		await process_frame
	var v = city.view
	for b in base["buildings"]:
		if b["state"] == "site":
			var id := int(b["id"])
			print("site ", b)
			print(" centre ", v.centers[id], " top ", v.tops[id], " frame ", KingdomMap.frame_of(b), " half ", KingdomMap.half_of(b))
			var dm := KingdomMap.dims(b)
			city.rn_site(false, int(b["i"]), int(b["j"]), dm.x, 0.15, 0.3, dm.y)
			print(" yaw site ", city._site_yaw, " home ", KingdomView.HOME_YAW)
			var cage := Models.mesh("chantier", "chantier")
			print(" cage ", cage.get_aabb() if cage else null)
			for x in v._cages:
				print(" cage xf ", x)
			var model: Mesh = v.meshes[v.mesh_key(b["type"], id)]
			print(" modèle ", model.get_aabb(), " meta ", model.get_meta("family") if model.has_meta("family") else null, " xf ", v._xform(b))
	var t: Tower = v.tower
	print("tour floors ", t.floors, " top_y ", t.top_y(), " room ", t.top_room(), " r_top ", t.radius_at(t.top_y()), " a_end ", fposmod(t.ramp_angle(1.0), TAU), " ramp w ", t.ramp_width(t.top_y()))
	print(" scaffold ", v._scaffold.mesh.get_aabb(), " mur ", v._site_wall.mesh.get_aabb(), " wall_model ", v._wall_model.get_aabb() if v._wall_model else null)
	for s in [1.0, 0.95, 0.9, 0.85, 0.8]:
		print(" rampe ", s, " ", t.ramp_point(s, 0.5), " angle ", fposmod(t.ramp_angle(s), TAU))
	for n in [8, 30, 100]:
		var tt := Tower.new(n)
		print(" tour ", n, " room ", tt.top_room(), " r_top ", tt.radius_at(tt.top_y()), " r -1 ", tt.radius_at(tt.top_y() - Tower.H), " r -2 ", tt.radius_at(tt.top_y() - 2 * Tower.H), " ramp_outer -1 ", tt.ramp_outer(tt.top_y() - Tower.H), " -2 ", tt.ramp_outer(tt.top_y() - 2 * Tower.H))
	quit()
