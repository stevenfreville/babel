extends SceneTree
# Filme la fête d'un palier dans la vraie cité, sans rien changer dans game/.
# FRAMES : dossier des images. NUIT=1 : de nuit. VAR : variante (vide = celle du jeu).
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
	var src := OS.get_environment("CITY")
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src if src != "" else "res://kingdom_sample.json"))
	base["floorSite"] = null
	for x in base["buildings"]:
		x.erase("hp")
		x.erase("hpMax")
		x.erase("tag")
		x["state"] = "built"
	city.rn_show(JSON.stringify(base))
	city.rn_hour(0.93 if OS.get_environment("NUIT") == "1" else 0.34)
	city.rn_home(0.16, 0.12)
	await wait(70)
	if OS.get_environment("PERF") != "1":
		RenderingServer.frame_post_draw.connect(grab)
	await wait(8)
	var v := OS.get_environment("VAR")
	if v == "":
		city.rn_fete()
	else:
		var proto = load(OS.get_environment("PROTO")).new()
		city.add_child(proto)
		proto.play(city, v, OS.get_environment("NUIT") == "1")
	var d0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var t0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var dmax := 0
	var tmax := 0
	for k in (int(OS.get_environment("LEN")) if OS.get_environment("LEN") != "" else 270):
		await process_frame
		dmax = maxi(dmax, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		tmax = maxi(tmax, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("PERF avant ", d0, " dessins ", t0, " triangles ; au plus fort +", dmax - d0, " dessins +", tmax - t0, " triangles")
	quit()
