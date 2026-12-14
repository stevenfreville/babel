extends SceneTree
# Le mur de briques de l'étage en chantier, pour plusieurs hauteurs de tour : son rayon, et où sont ses deux bouts.
func _initialize() -> void:
	var city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	for k in 5:
		await process_frame
	for n: int in [1, 2, 3, 5, 8, 9, 31, 101]:
		var tw := Tower.new(n)
		var m := Models.site_wall(tw)
		if m == null:
			print(n, " pas de modèle")
			continue
		var r_out := Models._wall_r(tw)
		# Par tranches d'angle : le rayon moyen, le haut du mur.
		var best := {}
		var rmin := INF
		var rmax := 0.0
		for s in m.get_surface_count():
			var vs: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in vs:
				var a := snappedf(atan2(p.z, p.x), 0.1)
				var r := Vector2(p.x, p.z).length()
				rmin = minf(rmin, r)
				rmax = maxf(rmax, r)
				best[a] = maxf(best.get(a, 0.0), p.y)
		# Le bout du mur côté +x : l'angle le plus grand, puis la hauteur du mur selon la distance au bout.
		var a_max := -INF
		var a_min := INF
		for s in m.get_surface_count():
			var vs: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in vs:
				a_max = maxf(a_max, atan2(p.z, p.x))
				a_min = minf(a_min, atan2(p.z, p.x))
		var steps := {}
		for s in m.get_surface_count():
			var vs: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in vs:
				var dist := snappedf((a_max - atan2(p.z, p.x)) * (r_out - 0.1), 0.1)
				if dist <= 1.6:
					steps[dist] = maxf(steps.get(dist, 0.0), p.y)
		var ks := steps.keys()
		ks.sort()
		var line := ""
		for a in ks:
			line += "%.1f:%.2f " % [a, steps[a]]
		print("étages ", n, " wall_r %.2f" % r_out, " rayons %.2f..%.2f" % [rmin, rmax], " angles %.3f..%.3f" % [a_min, a_max])
		print("   ", line)
	var d := Models.mesh("tower", "chantier")
	print("derrick ", d.get_aabb())
	quit()
