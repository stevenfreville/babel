extends SceneTree
# La vraie scène de la dernière brique (game/scripts/kingdom/finish.gd), filmée sans l'appli : les mêmes appels rn_*.
#   bash render.sh maison film.gd           NUIT=1 bash render.sh palais film.gd
# Scènes : maison, brique (amélioration), jardin, reparation, scierie, briqueterie, carriere, villa, palais, etage,
# suite (trois chantiers finis d'un coup), passer (« Passer » au milieu de la chute).
const WHAT := {"maison": 18, "cachee": 13, "brique": 14, "scierie": 7, "briqueterie": 4, "villa": 12, "carriere": 15, "palais": 17,
		"reparation": 11, "passer": 13}
var city
var fr := 0
var base: Dictionary


func grab() -> void:
	root.get_texture().get_image().save_png("%s/f%08d.png" % [OS.get_environment("FRAMES"), fr])
	fr += 1


func mark(s: String) -> void:
	print("MARK ", s, " ", fr)


func _initialize() -> void:
	city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	run()


## `late` : ce qui attend sa brique (ids, -1 : l'étage). `palms` : les toits qui portent la palme.
func state(late: Array, palms: Array) -> String:
	var d: Dictionary = base.duplicate(true)
	for x in d["buildings"]:
		var id := int(x["id"])
		if late.has(id):
			if OS.get_environment("SCENE") == "reparation":
				x["hp"] = 1
				x["hpMax"] = 2
			else:
				x["state"] = "site"
				x["progress"] = 1.0
		elif palms.has(id):
			x["palm"] = true
	if late.has(-1):
		d["floors"] = int(d["floors"]) - 1
		d["floorSite"] = 1.0
	return JSON.stringify(d)


func wait(n: int) -> void:
	for k in n:
		await process_frame


func stage(id: int, small: bool, auto: bool) -> void:
	for x in base["buildings"]:
		if int(x["id"]) == id:
			city.rn_finish(id, int(x["i"]), int(x["j"]), int(x["w"]), int(x["d"]), small, auto, 0.2, 0.34)
			return
	city.rn_finish(-1, 0, 0, 0, 0, small, auto, 0.2, 0.34)


func run() -> void:
	var scene := OS.get_environment("SCENE")
	await wait(5)
	base = JSON.parse_string(FileAccess.get_file_as_string("res://kingdom_sample.json"))
	base["floorSite"] = null
	for x in base["buildings"]:
		x.erase("hp")
		x.erase("hpMax")
		x.erase("tag")
		x["state"] = "built"
		if scene == "jardin" and int(x["id"]) == 8:
			x["type"] = "garden"
	var id: int = WHAT.get(scene, -1)
	if scene == "jardin":
		id = 8
	var late: Array = [-1, 13, 11] if scene == "suite" else [id]
	var small: bool = scene in ["jardin", "reparation"]
	city.rn_show(state(late, []))
	city.rn_hour(0.93 if OS.get_environment("NUIT") == "1" else 0.34)
	city.rn_home(0.16, 0.12)
	await wait(60)
	RenderingServer.frame_post_draw.connect(grab)
	stage(late[0], small, false)
	mark("attente")
	await wait(60)
	city.rn_hold(true)
	mark("doigt")
	await wait(35)
	mark("pose")
	for k in late.size():
		if k > 0:
			stage(late[k], false, true)
			await wait(32)
			mark("pose")
		var rest := late.slice(k + 1)
		var now := state(rest, [] if small else late.slice(0, k + 1))
		city.rn_lay(now)
		await wait(2)
		city.rn_show(now)   # l'appli renvoie toujours le royaume juste après : la scène ne doit pas bouger
		if scene == "passer":
			await wait(14)
			city.rn_finish_end()
		await wait(60 if late.size() > 1 and k < late.size() - 1 else (60 if small else 126))
	city.rn_home(0.16, 0.12, 1.9)
	mark("maison")
	await wait(40)
	city.rn_home(0.16, 0.12)   # l'accueil revient et redemande sa vue : la caméra finit sa glisse
	await wait(70)
	quit()
