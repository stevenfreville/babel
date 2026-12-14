extends SceneTree
# Où est l'échelle dans la cage de l'échafaudage, et la plate-forme du derrick de la tour.
func _initialize() -> void:
	var city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	for k in 5:
		await process_frame
	var cage := Models.mesh("chantier", "chantier")
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for s in cage.get_surface_count():
		var vs: PackedVector3Array = cage.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for p in vs:
			if p.z > 1.08:
				lo = lo.min(p)
				hi = hi.max(p)
	print("échelle ", lo, " ", hi)
	var d := Models.mesh("tower", "chantier")
	print("derrick ", d.get_aabb())
	var hist := {}
	for s in d.get_surface_count():
		var vs: PackedVector3Array = d.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for p in vs:
			var k := snappedf(p.y, 0.1)
			if not hist.has(k):
				hist[k] = [0, Vector3.INF, -Vector3.INF]
			hist[k][0] += 1
			hist[k][1] = (hist[k][1] as Vector3).min(p)
			hist[k][2] = (hist[k][2] as Vector3).max(p)
	var ks := hist.keys()
	ks.sort()
	for k in ks:
		print(" y ", k, " n ", hist[k][0], " ", hist[k][1], " ", hist[k][2])
	quit()
