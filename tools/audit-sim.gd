extends SceneTree
## Audit : joue des parties avec un joueur automatique et mesure le rythme (étages, séismes, chute).
## Lancer depuis la racine du dépôt :
##   Godot_console.exe --headless --path game --script <chemin absolu>/tools/audit-sim.gd
## Les durées sont données en temps de jeu et en minutes réelles de partie rapide.

const DAY := 86400.0

## Façons de jouer : part de bâtisseurs, part de prêtres, voie suivie pour les cartes.
const STYLES := {
	"pressé": [0.25, 0.05, "batisseur"],
	"équilibré": [0.15, 0.10, "macon"],
	"prudent": [0.08, 0.20, "pretre"],
	"artisan": [0.15, 0.10, "artisan"],
}


func _init() -> void:
	var seeds := [11, 22, 33, 44, 55, 66, 77, 88, 99, 111, 222, 333]
	for style: String in STYLES:
		var rows: Array = []
		for s in seeds:
			rows.append(run(s, style))
		summarize(style, rows)
	run(11, "équilibré", true)
	quit()


func med(a: Array) -> float:
	if a.is_empty():
		return -1.0
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


func summarize(style: String, rows: Array) -> void:
	var line := "%-10s" % style
	for k in ["f2", "f5", "f10", "f20", "quake1", "end"]:
		var vals: Array = []
		for r: Dictionary in rows:
			if r.has(k):
				vals.append(r[k])
		line += " %s=%s(%d)" % [k, fmt_t(med(vals)), vals.size()]
	for k in ["floor", "quakes", "saved", "repelled", "pop", "menace", "palier", "hit"]:
		var vals: Array = []
		for r: Dictionary in rows:
			if r.has(k):
				vals.append(r[k])
		line += " %s=%.1f" % [k, med(vals)]
	print(line)


## Temps de jeu, puis minutes réelles en partie rapide.
func fmt_t(s: float) -> String:
	if s < 0.0:
		return "-"
	var real := s / Defs.TEMPO_FAST / 60.0
	if s < DAY:
		return "%.1fh/%.0fmin" % [s / 3600.0, real]
	return "%.2fj/%.0fmin" % [s / DAY, real]


func run(seed: int, style: String, verbose := false) -> Dictionary:
	var sim := Sim.new()
	sim.new_game(seed, 1.0)
	var out := {"quakes": 0.0, "saved": 0.0, "repelled": 0.0}
	var hits: Array = []
	var next_act := 0.0
	var seen := -1.0
	var ev_seen := 0
	while sim.t < 6.0 * DAY and not sim.collapsed:
		if sim.t >= next_act:
			act(sim, style)
			next_act = sim.t + 600.0   # toutes les 10 min de jeu (8 s réelles en partie rapide)
		var f0 := sim.floors
		sim.advance(120.0)
		for f in [2, 5, 10, 20]:
			if f0 < f and sim.floors >= f:
				out["f%d" % f] = sim.t
		if not sim.report.is_empty() and sim.report["t"] != seen:
			seen = sim.report["t"]
			out["quakes"] += 1.0
			hits.append(sim.report.get("hit", 0.0))
			if not out.has("quake1"):
				out["quake1"] = sim.t
			if sim.report.get("repelled", false):
				out["repelled"] += 1.0
		var n := sim.events.size()
		if n < ev_seen:
			ev_seen = 0
		for k in range(ev_seen, n):
			var e: Dictionary = sim.events[k]
			if e["kind"] == "good" and String(e["text"]).begins_with("La tour est sauvée"):
				out["saved"] += 1.0
			if verbose and e["kind"] in ["quake", "danger", "end", "good", "omen"]:
				print("  %s  %s  (étage %d, pop %d, bât %d, prê %d, maç %d, menace %d, sol %.0f)" % [fmt_t(e["t"]), e["text"], sim.floors, sim.pop, sim.trained_count(sim.builders), sim.trained_count(sim.priests), roundi(sim.masons), roundi(sim.menace), sim.solidity])
		ev_seen = n
	if sim.collapsed:
		out["end"] = sim.t
	out["floor"] = float(sim.floors)
	out["pop"] = float(sim.pop)
	out["menace"] = sim.menace
	out["hit"] = med(hits)
	var best := 0
	for v: String in Defs.VOIES:
		best = maxi(best, sim.next_step(v))
	out["palier"] = float(best)
	if verbose:
		print("FIN : %s étage %d pop %d menace %d %s cartes %s" % [fmt_t(sim.t), sim.floors, sim.pop, roundi(sim.menace), str(sim.menace_parts), str(sim.voie_cards)])
	return out


func count(sim: Sim, type: String) -> int:
	var n := 0
	for b: Dictionary in sim.buildings:
		if b["type"] == type:
			n += 1
	return n


func made(sim: Sim, r: String) -> float:
	var m := 0.0
	for b: Dictionary in sim.buildings:
		var d: Dictionary = Defs.B[b["type"]]
		if d.get("makes", "") == r:
			m += d["rate"] * d["jobs"]
	return m


func act(sim: Sim, style: String) -> void:
	var st: Array = STYLES[style]
	sim._compute_people()
	# Présage : on évacue et on renforce si on peut.
	if not sim.omen.is_empty():
		sim.evacuate()
		sim.reinforce()
	# Cartes : la voie suivie si elle est proposée, sinon la première.
	while not sim.offers.is_empty():
		var offer: Array = sim.offers[0]
		var k := 0
		for c in offer.size():
			if Defs.CARDS[offer[c]]["voie"] == st[2]:
				k = c
		sim.choose(k)
	for n in 8:
		var want := ""
		var eat := sim.pop * Defs.EAT
		var crew: Array = sim._site_crew()
		var need_b: float = crew[1] * 30.0 + 20.0
		var need_t: float = crew[1] * 12.0
		var spare: int = sim.workers - sim.jobs
		if made(sim, Defs.FOOD) < eat * 1.3 + 5.0:
			want = "ferme"
		elif sim.pop >= sim.housing - 2:
			want = "maison"
		elif count(sim, "mine") == 0:
			want = "mine"
		elif count(sim, "loge") < 1 + sim.pop / 40 and sim.res[Defs.COPPER] >= 5.0:
			want = "loge"
		elif made(sim, Defs.BITUMEN) < need_t + 5.0 and spare > 0:
			want = "puits"
		elif made(sim, Defs.BRICKS) < need_b and spare > 0:
			want = "briqueterie"
		elif sim.res[Defs.BRICKS] >= sim.cap[Defs.BRICKS] - 5.0 and count(sim, "entrepot") < 3:
			want = "entrepot"
		elif sim.res[Defs.FOOD] >= sim.cap[Defs.FOOD] - 5.0 and count(sim, "grenier") < 3:
			want = "grenier"
		if want == "" or not sim.can_pay(Defs.B[want]["cost"]):
			break
		if not place(sim, want) and not open_parcel(sim):
			break
	var b_all := sim.trained_count(sim.builders) + sim.trainees("builder")
	var p_all := sim.trained_count(sim.priests) + sim.trainees("priest")
	var tb := roundi(sim.pop * st[0]) - b_all
	if tb > 0:
		sim.train("builder", tb)
	var tp := roundi(sim.pop * st[1]) - p_all
	if tp > 0:
		sim.train("priest", tp)
	for kind in ["builder", "priest"]:
		var c := sim.upgrade_cost(kind)
		if not c.is_empty() and sim.can_pay(c):
			sim.upgrade(kind)


func place(sim: Sim, type: String) -> bool:
	var d: Dictionary = Defs.B[type]
	var best := Vector2i(-1, -1)
	var best_score := INF
	for j in Defs.N:
		for i in Defs.N:
			if sim.map.check_place(type, i, j) != "":
				continue
			var score := Vector2(i - Defs.CENTER, j - Defs.CENTER).length()
			if d.has("bonus") and sim.map.footprint_has(i, j, d["size"], d["bonus"]):
				score -= 6.0
			if score < best_score:
				best_score = score
				best = Vector2i(i, j)
	if best.x < 0:
		return false
	return sim.place(type, best.x, best.y) == ""


func open_parcel(sim: Sim) -> bool:
	for p in [Vector2i(0, 1), Vector2i(3, 1), Vector2i(1, 0), Vector2i(1, 3), Vector2i(0, 2), Vector2i(3, 2), Vector2i(2, 0), Vector2i(2, 3)]:
		if not sim.map.parcels.has(p) and sim.can_pay(sim.parcel_price()):
			return sim.unlock(p) == ""
	return false
