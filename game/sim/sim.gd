class_name Sim
extends RefCounted
## La simulation : la cité en chiffres, calculée en débits. Elle avance de la même façon,
## que le joueur regarde, qu'il accélère le temps ou qu'il revienne après une absence.
## Aucune dépendance à l'affichage : les vues lisent cet état et appellent les actions.

const STEP := 60.0   ## pas de calcul maximal, en secondes de jeu

var map := WorldMap.new()
var rng := RandomNumberGenerator.new()
var tempo := 1.0             ## 1 : partie longue, en temps réel. Defs.TEMPO_FAST : partie rapide
var t := 0.0                 ## secondes de jeu depuis le début de la partie
var start_unix := 0.0        ## heure réelle du début de la partie (pour le jour et la nuit)
var res := {}
var cap := {}
var buildings: Array = []    ## {id, type, i, j, ready_at, workers, evac}
var ruins: Array = []        ## bâtiments tombés : {type, i, j}
var next_id := 1
var version := 0             ## change à chaque bâtiment posé, détruit ou terminé

var pop := 0
var builders := [0, 0, 0]    ## bâtisseurs formés, par niveau
var priests := [0, 0, 0]
var training: Array = []     ## {kind: "builder" ou "priest", level, left}
var site_level := 1
var temple_level := 1

var floors := 1              ## étages terminés
var progress := 0.0          ## avancée de l'étage en cours, de 0 à 1
var site_paused := false
var solidity := Defs.SOLIDITY
var wavering := false        ## la tour chancelle : chantier arrêté jusqu'à 15 points
var collapsed := false

var omen := {}               ## présage en cours : {at, force, i, j, evacuate, reinforce}
var next_calamity := 0.0
var last_quake := {}         ## dernier séisme, pour la mise en scène : {t, i, j, force}
var report := {}             ## bilan du dernier séisme, pour la carte de résultat
var events: Array = []       ## journal des événements : {t, text, kind}
var unlocked_parcels := 0

# Bonus d'étage et voies
var offers: Array = []       ## choix en attente : chacun est une liste de 3 cartes
var voie_cards := {}         ## voie -> nombre de cartes choisies
var picks := {}              ## carte -> nombre de fois choisie
var humility := 0            ## Humilité : ferveur en plus
var blessings := 0           ## Bénédiction : calamités à venir adoucies
var mortar := 0              ## Mortier frais : étages à venir moins chers
var extra_solid := 0.0       ## Pierre de taille : solidité max en plus
var held_once := false       ## palier 3 du Maçon déjà utilisé

var _growth := 0.0
var _famine := 0.0

# Valeurs calculées à chaque pas, pour l'interface et la mise en scène.
var rates := {}              ## variation de chaque ressource, par heure de jeu
var workers := 0             ## habitants non formés (ouvriers)
var jobs := 0                ## postes de travail ouverts
var employed := 0.0
var masons := 0.0
var idle := 0.0              ## manœuvres : ouvriers sans poste
var housing := 0
var site_heads := 0          ## bâtisseurs au travail sur le chantier
var waiting := 0.0           ## bâtisseurs qui attendent des matériaux
var site_flow := 0.0         ## matériaux montés à la tour, par heure
var menace := 0.0
var menace_parts := {}       ## hauteur, élan, ferveur, usure


# --- Nouvelle partie -------------------------------------------------------------------

func new_game(p_seed: int, p_tempo := 1.0) -> void:
	rng.seed = p_seed
	map.generate(p_seed)
	set_tempo(p_tempo)
	res = Defs.START_RES.duplicate()
	pop = Defs.START_POP
	for v in Defs.VOIES:
		voie_cards[v] = 0
	# Le temple et un petit village de départ, prêts tout de suite.
	_place_start("temple", Vector2i(Defs.CENTER - 6, Defs.CENTER - 3))
	for c in [Vector2i(Defs.CENTER - 3, Defs.CENTER + 3), Vector2i(Defs.CENTER - 2, Defs.CENTER + 4), Vector2i(Defs.CENTER + 3, Defs.CENTER - 3),
			Vector2i(Defs.CENTER + 4, Defs.CENTER - 3), Vector2i(Defs.CENTER - 4, Defs.CENTER + 3)]:
		_place_start("maison", c)
	_place_start("ferme", Vector2i(Defs.CENTER + 3, Defs.CENTER + 1))
	_place_start("ferme", Vector2i(Defs.CENTER + 3, Defs.CENTER + 3))
	_place_start("briqueterie", Vector2i(Defs.CENTER - 4, Defs.CENTER + 1))
	_place_nearest("briqueterie", Defs.T.CLAY)
	_place_nearest("puits", Defs.T.BITUMEN)
	next_calamity = maxf(Defs.CALM + Defs.OMEN, Defs.interval(0.0) * rng.randf_range(0.7, 1.3))
	_note("La cité s'installe dans la plaine. Forme des bâtisseurs pour lancer la tour.", "info")
	_substep(0.0)


## Le rythme se choisit au début de la partie. En partie rapide, la journée commence à 7 h.
func set_tempo(p_tempo: float) -> void:
	tempo = p_tempo
	var now := Time.get_unix_time_from_system()
	start_unix = now
	if tempo > 1.0:
		var bias: float = float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
		var local := now + bias
		start_unix = local - fposmod(local, 86400.0) + 7.0 * 3600.0 - bias


func is_fast() -> bool:
	return tempo > 1.0


func _place_start(type: String, c: Vector2i) -> void:
	# Cherche la place libre la plus proche si la case prévue est prise (gisement, fleuve).
	for r in 6:
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) != r:
					continue
				if map.check_place(type, c.x + di, c.y + dj) == "":
					_add_building(type, c.x + di, c.y + dj, t)
					return


## Pose un bâtiment de départ au plus près de la tour, sur le terrain voulu si possible.
func _place_nearest(type: String, want: int) -> void:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for j in Defs.N:
		for i in Defs.N:
			if map.check_place(type, i, j) != "":
				continue
			var d := Vector2(i - Defs.CENTER, j - Defs.CENTER).length()
			if not map.footprint_has(i, j, Defs.B[type]["size"], want):
				d += 100.0
			if d < best_d:
				best_d = d
				best = Vector2i(i, j)
	if best.x >= 0:
		_add_building(type, best.x, best.y, t)


func _add_building(type: String, i: int, j: int, ready_at: float) -> Dictionary:
	var b := {"id": next_id, "type": type, "i": i, "j": j, "ready_at": ready_at, "workers": 0.0, "evac": false}
	next_id += 1
	buildings.append(b)
	map.occupy(i, j, Defs.B[type]["size"], b["id"])
	version += 1
	return b


# --- Avancer le temps --------------------------------------------------------------------

## Avance de `seconds` secondes de jeu, par pas de 60 s au plus.
func advance(seconds: float) -> void:
	while seconds > 0.0 and not collapsed:
		var dt := minf(seconds, STEP)
		_substep(dt)
		seconds -= dt


func _substep(dt: float) -> void:
	t += dt
	_finish_buildings()
	_train(dt)
	_compute_people()
	var made := {Defs.FOOD: 0.0, Defs.BRICKS: 0.0, Defs.BITUMEN: 0.0, Defs.COPPER: 0.0}
	var used := {Defs.FOOD: 0.0, Defs.BRICKS: 0.0, Defs.BITUMEN: 0.0, Defs.COPPER: 0.0}
	_produce(dt, made)
	_eat(dt, used)
	_build_tower(dt, used)
	_repair(dt, used)
	for r in Defs.RES:
		res[r] = clampf(res[r], 0.0, cap[r])
		rates[r] = (made[r] - used[r]) / maxf(dt, 0.001) * 3600.0 if dt > 0.0 else rates.get(r, 0.0)
	_grow(dt)
	_compute_menace()
	_calamities()


func _finish_buildings() -> void:
	for b: Dictionary in buildings:
		if b["ready_at"] > 0.0 and b["ready_at"] <= t:
			b["ready_at"] = 0.0
			version += 1


static func ready(b: Dictionary) -> bool:
	return b["ready_at"] <= 0.0


func _train(dt: float) -> void:
	var done := {"builder": 0, "priest": 0}
	for k in range(training.size() - 1, -1, -1):
		var tr: Dictionary = training[k]
		tr["left"] -= dt
		if tr["left"] <= 0.0:
			var arr: Array = builders if tr["kind"] == "builder" else priests
			arr[tr["level"] - 1] += 1
			done[tr["kind"]] += 1
			training.remove_at(k)
	if done["builder"] > 0:
		_note("%d %s prêt%s pour le chantier" % [done["builder"], "bâtisseur" if done["builder"] == 1 else "bâtisseurs", "" if done["builder"] == 1 else "s"], "train")
	if done["priest"] > 0:
		_note("%d %s au temple" % [done["priest"], "prêtre de plus" if done["priest"] == 1 else "prêtres de plus"], "train")


func trained_count(arr: Array) -> int:
	return arr[0] + arr[1] + arr[2]


func trainees(kind: String) -> int:
	var n := 0
	for tr: Dictionary in training:
		if tr["kind"] == kind:
			n += 1
	return n


func _compute_people() -> void:
	workers = maxi(pop - trained_count(builders) - trained_count(priests) - training.size(), 0)
	cap = Defs.BASE_STOCK.duplicate()
	housing = 0
	jobs = 0
	var open: Array = []
	for b: Dictionary in buildings:
		var d: Dictionary = Defs.B[b["type"]]
		b["workers"] = 0.0
		if not ready(b):
			continue
		housing += d.get("home", 0)
		for r: String in d.get("stock", {}):
			cap[r] += d["stock"][r]
		if not b["evac"] and d.get("jobs", 0) > 0:
			jobs += d["jobs"]
			open.append(b)
	# Les ouvriers prennent les postes un par un, la nourriture d'abord : chaque tour donne
	# un ouvrier de plus à chaque bâtiment qui en manque.
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := Defs.JOB_ORDER.find(a["type"])
		var ib := Defs.JOB_ORDER.find(b["type"])
		return ia < ib if ia != ib else a["id"] < b["id"])
	var left := workers
	var placed := true
	while left > 0 and placed:
		placed = false
		for b: Dictionary in open:
			if left <= 0:
				break
			if b["workers"] < Defs.B[b["type"]]["jobs"]:
				b["workers"] += 1.0
				left -= 1
				placed = true
	employed = float(workers - left)
	masons = 0.0
	for b: Dictionary in open:
		if b["type"] == "loge":
			masons += b["workers"]
	idle = float(left)


func production_bonus() -> float:
	var k: float = 1.0 + 0.01 * picks.get("fours", 0)
	if has_step("artisan", 0):
		k *= 1.15
	return k


func _produce(dt: float, made: Dictionary) -> void:
	var k := production_bonus()
	for b: Dictionary in buildings:
		var d: Dictionary = Defs.B[b["type"]]
		if not d.has("makes") or b["workers"] <= 0.0:
			continue
		var bonus := 1.0
		if d.has("bonus") and map.footprint_has(b["i"], b["j"], d["size"], d["bonus"]):
			bonus = 1.5
		var amount: float = d["rate"] * b["workers"] * bonus * k * dt / 3600.0
		res[d["makes"]] += amount
		made[d["makes"]] += amount


func _eat(dt: float, used: Dictionary) -> void:
	var need := pop * Defs.EAT * dt / 3600.0
	used[Defs.FOOD] += need
	res[Defs.FOOD] -= need
	if res[Defs.FOOD] < 0.0:
		res[Defs.FOOD] = 0.0
		_famine += dt
		var lost := floori(_famine / 3600.0 * maxf(pop * Defs.FAMINE_LOSS, 1.0))
		if lost > 0:
			_famine = 0.0
			_lose_people(mini(lost, pop), "La famine pousse %d habitant%s à partir")
	else:
		_famine = 0.0


func _grow(dt: float) -> void:
	if pop < housing and res[Defs.FOOD] > 1.0 and rates[Defs.FOOD] > 0.0:
		_growth += dt
		while _growth >= Defs.GROWTH_EVERY and pop < housing:
			_growth -= Defs.GROWTH_EVERY
			pop += 1
	else:
		_growth = 0.0


func site_cap() -> int:
	return 90 if has_step("batisseur", 0) else Defs.SITE_CAP


## Bâtisseurs au travail : les meilleurs d'abord, dans la limite du chantier. Renvoie [têtes, efficacité totale].
func _site_crew() -> Array:
	var heads := 0
	var eff := 0.0
	var room := site_cap()
	for lv in [2, 1, 0]:
		var n: int = mini(builders[lv], room - heads)
		heads += n
		eff += n * Defs.LEVELS[lv]["eff"]
	return [heads, eff]


## Matériaux par unité de travail, après les bonus (Artisan, Mortier frais).
func material_factor() -> float:
	var k := 1.0
	if has_step("artisan", 1):
		k *= 0.8
	if mortar > 0:
		k *= 0.7
	return k


func floor_cost_now() -> Dictionary:
	var c := Defs.floor_cost(floors + 1)
	var k := material_factor()
	for r: String in c:
		c[r] *= k
	return c


func _build_tower(dt: float, used: Dictionary) -> void:
	var crew := _site_crew()
	site_heads = crew[0]
	waiting = 0.0
	site_flow = 0.0
	if site_paused or wavering or crew[0] == 0:
		return
	var speed: float = 1.0 + 0.01 * picks.get("bras", 0)
	if has_step("batisseur", 2):
		speed *= 1.2
	var work: float = crew[1] * speed * dt / 60.0
	var k := material_factor()
	var need_b := work * k * Defs.FLOOR_BRICKS / Defs.FLOOR_WORK
	var need_t := work * k * Defs.FLOOR_BITUMEN / Defs.FLOOR_WORK
	# Le chantier laisse une réserve de briques pour bâtir et renforcer.
	var bricks := maxf(res[Defs.BRICKS] - Defs.SITE_RESERVE * cap[Defs.BRICKS], 0.0)
	var frac := 1.0
	if need_b > 0.0:
		frac = minf(frac, bricks / need_b)
	if need_t > 0.0:
		frac = minf(frac, res[Defs.BITUMEN] / need_t)
	frac = clampf(frac, 0.0, 1.0)
	waiting = crew[0] * (1.0 - frac)
	res[Defs.BRICKS] -= need_b * frac
	res[Defs.BITUMEN] -= need_t * frac
	used[Defs.BRICKS] += need_b * frac
	used[Defs.BITUMEN] += need_t * frac
	site_flow = (need_b + need_t) * frac / maxf(dt, 0.001) * 3600.0
	progress += work * frac / Defs.floor_work(floors + 1)
	while progress >= 1.0:
		progress -= 1.0
		floors += 1
		version += 1
		if mortar > 0:
			mortar -= 1
		offers.append(_draw_offer())
		_note("Étage %d terminé ! Un bonus t'attend" % floors, "floor")


func solid_max() -> float:
	return Defs.SOLIDITY + extra_solid


func repair_rate() -> float:
	var k := minf(Defs.REPAIR * masons, Defs.REPAIR_MAX)
	if has_step("artisan", 2):
		k *= 1.3
	if has_step("macon", 1):
		k *= 1.2
	if wavering:
		k *= Defs.URGENT
	return k


func _repair(dt: float, used: Dictionary) -> void:
	if masons <= 0.0 or solidity >= solid_max():
		return
	var pts := minf(repair_rate() * dt / 3600.0, solid_max() - solidity)
	var bricks := pts * Defs.REPAIR_BRICKS
	if bricks > res[Defs.BRICKS]:
		pts = res[Defs.BRICKS] / Defs.REPAIR_BRICKS
		bricks = res[Defs.BRICKS]
	res[Defs.BRICKS] -= bricks
	used[Defs.BRICKS] += bricks
	_add_solidity(pts)


func _add_solidity(pts: float) -> void:
	solidity = minf(solidity + pts, solid_max())
	if wavering and solidity >= Defs.SAVED_AT:
		wavering = false
		_note("La tour est sauvée : le chantier reprend", "good")


func fervor_max() -> float:
	var m := Defs.FERVOR_MAX
	if has_step("pretre", 0):
		m += 10.0
	if has_step("pretre", 2):
		m += 10.0
	return m


func _compute_menace() -> void:
	var p := maxf(pop, Defs.MENACE_POP)
	var elan := 100.0 * trained_count(builders) / p
	if has_step("batisseur", 1):
		elan *= 0.5
	var faith := 0.0
	for lv in 3:
		faith += priests[lv] * Defs.LEVELS[lv]["eff"]
	if has_step("pretre", 2):
		faith *= 1.5
	var ferveur := minf(fervor_max(), 100.0 * faith / p + humility)
	var wear := Defs.wear(t)
	menace_parts = {"hauteur": float(floors), "élan": elan, "ferveur": ferveur, "usure": wear}
	menace = floors + elan - ferveur + wear


# --- Bonus d'étage et voies ------------------------------------------------------------------

func has_step(voie: String, step: int) -> bool:
	return voie_cards.get(voie, 0) >= Defs.PALIERS[step]


## Prochain palier d'une voie (0, 1 ou 2), ou 3 si tous sont atteints.
func next_step(voie: String) -> int:
	for s in 3:
		if not has_step(voie, s):
			return s
	return 3


## Trois cartes de trois voies différentes, tirées au hasard.
func _draw_offer() -> Array:
	var voies: Array = Defs.VOIES.duplicate()
	for k in range(voies.size() - 1, 0, -1):
		var m := rng.randi_range(0, k)
		var tmp = voies[k]
		voies[k] = voies[m]
		voies[m] = tmp
	var out: Array = []
	for v: String in voies.slice(0, 3):
		var ids: Array = []
		for id: String in Defs.CARDS:
			if Defs.CARDS[id]["voie"] == v:
				ids.append(id)
		out.append(ids[rng.randi() % ids.size()])
	return out


## Choisit la carte k de la première offre en attente.
func choose(k: int) -> void:
	if offers.is_empty():
		return
	var offer: Array = offers.pop_front()
	var id: String = offer[clampi(k, 0, offer.size() - 1)]
	var card: Dictionary = Defs.CARDS[id]
	var voie: String = card["voie"]
	picks[id] = picks.get(id, 0) + 1
	var before := next_step(voie)
	voie_cards[voie] = voie_cards.get(voie, 0) + 1
	_apply_card(id)
	if next_step(voie) > before:
		_note("Voie du %s, palier %d : %s" % [Defs.VOIE_NAMES[voie], before + 1, Defs.VOIE_STEPS[voie][before]], "good")
	_compute_people()
	_compute_menace()


func _apply_card(id: String) -> void:
	match id:
		"recrues":
			_compute_people()
			builders[site_level - 1] += mini(3, workers)
		"vocations":
			_compute_people()
			priests[temple_level - 1] += mini(2, workers)
		"mortier":
			mortar += 1
		"greniers":
			res[Defs.FOOD] = cap[Defs.FOOD]
		"livraison":
			res[Defs.BRICKS] = cap[Defs.BRICKS]
			res[Defs.BITUMEN] = cap[Defs.BITUMEN]
		"benediction":
			blessings += 1
		"humilite":
			humility += 1
		"maconnerie":
			_add_solidity(5.0)
		"pierre":
			extra_solid += 1.0
			_add_solidity(1.0)


# --- Calamités ---------------------------------------------------------------------------

func _calamities() -> void:
	if collapsed:
		return
	if omen.is_empty() and t >= next_calamity - Defs.OMEN:
		_start_omen()
	if not omen.is_empty() and t >= omen["at"]:
		_quake()
		omen = {}
		next_calamity = t + Defs.interval(menace) * rng.randf_range(0.7, 1.3)


func _start_omen() -> void:
	var target := _quake_target()
	omen = {"at": next_calamity, "force": Defs.force(menace), "i": target.x, "j": target.y, "evacuate": false, "reinforce": false}
	_note("Présage : la terre gronde. Un séisme frappera dans une heure (force ×%s)" % _num(omen["force"]), "omen")


## La force que le séisme aura vraiment, Bénédiction comprise.
func omen_force() -> float:
	if omen.is_empty():
		return 0.0
	return omen["force"] * (0.8 if blessings > 0 else 1.0)


## 7 fois sur 10, le séisme vise ce qui l'attire (puits et mines) ; sinon un endroit au hasard.
func _quake_target() -> Vector2i:
	var lures: Array[Vector2i] = []
	for b: Dictionary in buildings:
		if b["type"] == "puits" or b["type"] == "mine":
			lures.append(Vector2i(b["i"], b["j"]))
	if not lures.is_empty() and rng.randf() < 0.7:
		var c: Vector2i = lures[rng.randi() % lures.size()]
		return c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
	var open: Array[Vector2i] = []
	for j in Defs.N:
		for i in Defs.N:
			if map.is_open(i, j):
				open.append(Vector2i(i, j))
	return open[rng.randi() % open.size()]


func in_omen_zone(b: Dictionary) -> bool:
	if omen.is_empty():
		return false
	return _dist_to(b, omen["i"], omen["j"]) <= Defs.QUAKE_RADIUS


func _dist_to(b: Dictionary, ci: int, cj: int) -> float:
	var h: float = (Defs.B[b["type"]]["size"] - 1) * 0.5
	return Vector2(b["i"] + h - ci, b["j"] + h - cj).length()


func _quake() -> void:
	var f := omen_force()
	var blessed := blessings > 0
	if blessed:
		blessings -= 1
	var cut := Defs.REINFORCE_CUT if omen["reinforce"] else 0.0
	var ci: int = omen["i"]
	var cj: int = omen["j"]
	report = {"t": t, "force": f, "lost": 0, "dead": 0, "hit": 0.0, "reinforced": omen["reinforce"], "evacuated": omen["evacuate"],
		"blessed": blessed, "averted": false, "masons": masons, "priests": trained_count(priests)}
	for b: Dictionary in buildings:
		b["evac"] = false
	# Voie du Prêtre, palier 2 : une calamité sur 4 est détournée.
	if has_step("pretre", 1) and rng.randf() < 0.25:
		report["averted"] = true
		report["solidity"] = solidity
		_note("Les prières détournent le séisme : la terre se calme", "good")
		return
	last_quake = {"t": t, "i": ci, "j": cj, "force": f}
	var homes := assign_homes()
	var deaths := {"builder": 0, "priest": 0, "worker": 0}
	var lost := 0
	for k in range(buildings.size() - 1, -1, -1):
		var b: Dictionary = buildings[k]
		if Defs.B[b["type"]].get("fixed", false):
			continue
		var d := _dist_to(b, ci, cj)
		if d > Defs.QUAKE_RADIUS:
			continue
		var p := clampf(0.3 * f * (1.0 - d / (Defs.QUAKE_RADIUS + 1.0)), 0.0, 0.85) * (1.0 - cut)
		if rng.randf() >= p:
			continue
		lost += 1
		if b["type"] == "maison" and not omen["evacuate"] and homes.has(b["id"]):
			var h: Dictionary = homes[b["id"]]
			for kind: String in h:
				for n in h[kind]:
					if rng.randf() < 0.5:
						deaths[kind] += 1
		ruins.append({"type": b["type"], "i": b["i"], "j": b["j"]})
		_remove_building(k)
	# Filet de sécurité : jamais plus de 15 % des habitants.
	var dead: int = deaths["builder"] + deaths["priest"] + deaths["worker"]
	var limit := floori(pop * Defs.MAX_DEATHS)
	while dead > limit:
		for kind: String in ["worker", "builder", "priest"]:
			if deaths[kind] > 0 and dead > limit:
				deaths[kind] -= 1
				dead -= 1
	_kill(deaths)
	var td := Vector2(ci - Defs.CENTER, cj - Defs.CENTER).length()
	var max_hit := 20.0 if has_step("macon", 0) else Defs.MAX_HIT
	var hit := minf(Defs.QUAKE_TOWER * f * clampf(1.0 - td / 15.0, 0.2, 1.0) * (1.0 - cut), max_hit)
	report["lost"] = lost
	report["dead"] = dead
	report["hit"] = hit
	report["repelled"] = dead < pop * Defs.REPELLED_DEATHS and hit < Defs.REPELLED_HIT
	var text := "Séisme (force ×%s) : " % _num(f)
	var parts: Array[String] = []
	parts.append("%d bâtiment%s détruit%s" % [lost, "" if lost == 1 else "s", "" if lost == 1 else "s"] if lost > 0 else "aucun bâtiment détruit")
	parts.append("%d mort%s" % [dead, "" if dead == 1 else "s"] if dead > 0 else "aucun mort")
	parts.append("tour −%s" % _num(hit))
	text += ", ".join(parts)
	if report["repelled"]:
		text += ". Repoussé !"
	if wavering:
		# Voie du Maçon, palier 3 : une fois par partie, la tour refuse de tomber.
		if has_step("macon", 2) and not held_once:
			held_once = true
			wavering = false
			solidity = solid_max()
			report["held"] = true
			report["solidity"] = solidity
			_note(text, "quake")
			_note("La tour vacille mais tient bon : les maçons l'ont rendue à sa pleine solidité", "good")
			return
		collapsed = true
		report["collapsed"] = true
		report["solidity"] = 0.0
		_note(text, "quake")
		_note("La tour s'effondre à l'étage %d. Le peuple se disperse." % floors, "end")
		return
	solidity -= hit
	_note(text, "quake")
	if solidity <= 0.0:
		solidity = 0.0
		wavering = true
		report["wavering"] = true
		_note("La tour chancelle ! Le chantier s'arrête. Réparez-la au-dessus de 15 avant la prochaine calamité", "danger")
	report["solidity"] = solidity


func _remove_building(k: int) -> void:
	var b: Dictionary = buildings[k]
	var size: int = Defs.B[b["type"]]["size"]
	map.occupy(b["i"], b["j"], size, -1)
	buildings.remove_at(k)
	version += 1


## Retire des habitants selon leur métier : {builder, priest, worker}.
## Un bâtisseur ou un prêtre encore en formation peut aussi mourir.
func _kill(deaths: Dictionary) -> void:
	for kind: String in ["builder", "priest"]:
		var arr: Array = builders if kind == "builder" else priests
		for n in deaths[kind]:
			var choices: Array[int] = []
			for lv in 3:
				for c in arr[lv]:
					choices.append(lv)
			if not choices.is_empty():
				arr[choices[rng.randi() % choices.size()]] -= 1
				pop -= 1
			elif _drop_trainee(kind):
				pop -= 1
	pop -= mini(deaths["worker"], workers)
	pop = maxi(pop, 0)


func _drop_trainee(kind: String) -> bool:
	for k in range(training.size() - 1, -1, -1):
		if training[k]["kind"] == kind:
			training.remove_at(k)
			return true
	return false


func _lose_people(n: int, fmt: String) -> void:
	var from_workers := mini(n, workers)
	pop -= from_workers
	var rest := n - from_workers
	while rest > 0 and not training.is_empty():
		training.pop_back()
		pop -= 1
		rest -= 1
	while rest > 0 and trained_count(builders) + trained_count(priests) > 0:
		var arr: Array = builders if trained_count(builders) >= trained_count(priests) else priests
		for lv in 3:
			if arr[lv] > 0:
				arr[lv] -= 1
				break
		pop -= 1
		rest -= 1
	pop = maxi(pop, 0)
	_note(fmt % [n, "" if n == 1 else "s"], "danger")


## Qui loge où : les bâtisseurs au plus près de la tour, les prêtres au plus près du temple,
## les ouvriers dans les maisons restantes. Renvoie {id de maison: {builder, priest, worker}}.
func assign_homes() -> Dictionary:
	var houses: Array = []
	var temple := Vector2(Defs.CENTER, Defs.CENTER)
	for b: Dictionary in buildings:
		if b["type"] == "temple":
			temple = Vector2(b["i"] + 0.5, b["j"] + 0.5)
	for b: Dictionary in buildings:
		if b["type"] == "maison" and ready(b):
			houses.append(b)
	var homes := {}
	var room := {}
	for h: Dictionary in houses:
		homes[h["id"]] = {"builder": 0, "priest": 0, "worker": 0}
		room[h["id"]] = Defs.B["maison"]["home"]
	var counts := {"builder": trained_count(builders) + trainees("builder"), "priest": trained_count(priests) + trainees("priest")}
	counts["worker"] = maxi(pop - counts["builder"] - counts["priest"], 0)
	var near_tower := houses.duplicate()
	near_tower.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _d2(a, Vector2(Defs.CENTER, Defs.CENTER)) < _d2(b, Vector2(Defs.CENTER, Defs.CENTER)))
	var near_temple := houses.duplicate()
	near_temple.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _d2(a, temple) < _d2(b, temple))
	for pass_kind: Array in [["builder", near_tower], ["priest", near_temple], ["worker", houses]]:
		var kind: String = pass_kind[0]
		var left: int = counts[kind]
		for h: Dictionary in pass_kind[1]:
			if left <= 0:
				break
			var n: int = mini(room[h["id"]], left)
			homes[h["id"]][kind] += n
			room[h["id"]] -= n
			left -= n
	return homes


static func _d2(b: Dictionary, to: Vector2) -> float:
	return Vector2(b["i"], b["j"]).distance_squared_to(to)


# --- Actions du joueur -------------------------------------------------------------------

func can_pay(cost: Dictionary) -> bool:
	for r: String in cost:
		if res[r] < cost[r] - 0.001:
			return false
	return true


## Vrai si le stockage est trop petit pour ce prix, même plein.
func too_big(cost: Dictionary) -> bool:
	for r: String in cost:
		if cap.get(r, 0.0) < cost[r] - 0.001:
			return true
	return false


func _pay(cost: Dictionary) -> void:
	for r: String in cost:
		res[r] -= cost[r]


## Pose un bâtiment. Renvoie "" si c'est fait, sinon la raison.
func place(type: String, i: int, j: int) -> String:
	var why := map.check_place(type, i, j)
	if why != "":
		return why
	var cost: Dictionary = Defs.B[type]["cost"]
	if not can_pay(cost):
		return "Pas assez de ressources"
	_pay(cost)
	_clear_ruins(i, j, Defs.B[type]["size"])
	_add_building(type, i, j, t + Defs.BUILD_TIME)
	_compute_people()
	return ""


## Les ruines sous un nouveau bâtiment sont déblayées.
func _clear_ruins(i: int, j: int, size: int) -> void:
	var area := Rect2i(i, j, size, size)
	for k in range(ruins.size() - 1, -1, -1):
		var r: Dictionary = ruins[k]
		var rs: int = Defs.B[r["type"]]["size"]
		if area.intersects(Rect2i(r["i"], r["j"], rs, rs)):
			ruins.remove_at(k)
			version += 1


## La ruine qui couvre cette case, ou {}.
func ruin_at(i: int, j: int) -> Dictionary:
	for r: Dictionary in ruins:
		var rs: int = Defs.B[r["type"]]["size"]
		if Rect2i(r["i"], r["j"], rs, rs).has_point(Vector2i(i, j)):
			return r
	return {}


## Rebâtit le bâtiment tombé à cet endroit. Renvoie "" si c'est fait, sinon la raison.
func rebuild(ruin: Dictionary) -> String:
	return place(ruin["type"], ruin["i"], ruin["j"])


func demolish(id: int) -> void:
	for k in buildings.size():
		if buildings[k]["id"] == id and not Defs.B[buildings[k]["type"]].get("fixed", false):
			_remove_building(k)
			_compute_people()
			return


func building_at(i: int, j: int) -> Dictionary:
	if not WorldMap.inside(i, j):
		return {}
	var id := map.occ[WorldMap.idx(i, j)]
	for b: Dictionary in buildings:
		if b["id"] == id:
			return b
	return {}


func parcel_price() -> Dictionary:
	return Defs.parcel_cost(unlocked_parcels)


func unlock(p: Vector2i) -> String:
	if map.parcels.has(p):
		return "Déjà ouverte"
	var r := WorldMap.parcel_rect(p)
	if r.size.x <= 0 or r.size.y <= 0:
		return "Hors de la carte"
	var cost := parcel_price()
	if not can_pay(cost):
		return "Pas assez de ressources"
	_pay(cost)
	map.parcels[p] = true
	unlocked_parcels += 1
	version += 1
	_note("Nouvelle parcelle ouverte", "info")
	return ""


## Forme n bâtisseurs ou prêtres parmi les ouvriers. Renvoie le nombre réellement lancé.
func train(kind: String, n: int) -> int:
	_compute_people()
	var k := mini(n, workers)
	var level := site_level if kind == "builder" else temple_level
	for c in k:
		training.append({"kind": kind, "level": level, "left": Defs.LEVELS[level - 1]["time"]})
	_compute_people()
	_compute_menace()
	return k


## Renvoie un bâtisseur ou un prêtre parmi les ouvriers : d'abord une formation en cours
## (la dernière lancée), sinon le moins formé. Ce qu'il avait appris est perdu.
func dismiss(kind: String) -> bool:
	var done := _drop_trainee(kind)
	if not done:
		var arr: Array = builders if kind == "builder" else priests
		for lv in 3:
			if arr[lv] > 0:
				arr[lv] -= 1
				done = true
				break
	if done:
		_compute_people()
		_compute_menace()
	return done


func upgrade_cost(kind: String) -> Dictionary:
	var lv := site_level if kind == "builder" else temple_level
	return Defs.UPGRADE_COST[lv] if lv < 3 else {}


func upgrade(kind: String) -> String:
	var cost := upgrade_cost(kind)
	if cost.is_empty():
		return "Niveau maximal"
	if too_big(cost):
		return "Il faut plus de stockage : bâtis un entrepôt"
	if not can_pay(cost):
		return "Pas assez de ressources"
	_pay(cost)
	if kind == "builder":
		site_level += 1
		_note("Le chantier passe au niveau %d : on forme maintenant des %s" % [site_level, Defs.LEVELS[site_level - 1]["builders"].to_lower()], "info")
	else:
		temple_level += 1
		_note("Le temple passe au niveau %d : on forme maintenant des %s" % [temple_level, Defs.LEVELS[temple_level - 1]["priests"].to_lower()], "info")
	return ""


func evacuate() -> void:
	if omen.is_empty() or omen["evacuate"]:
		return
	omen["evacuate"] = true
	for b: Dictionary in buildings:
		if in_omen_zone(b):
			b["evac"] = true
	_compute_people()
	_note("La zone menacée est évacuée : ses habitants sont à l'abri, son travail s'arrête", "info")


func reinforce_cost() -> float:
	return roundf(Defs.REINFORCE_BRICKS * omen_force())


func reinforce() -> String:
	if omen.is_empty() or omen["reinforce"]:
		return ""
	var cost := {Defs.BRICKS: reinforce_cost()}
	if not can_pay(cost):
		return "Pas assez de briques"
	_pay(cost)
	omen["reinforce"] = true
	_note("Étais et contreforts posés : les dégâts seront moindres", "info")
	return ""


# --- Journal et sauvegarde ----------------------------------------------------------------

func _note(text: String, kind: String) -> void:
	events.append({"t": t, "text": text, "kind": kind})
	if events.size() > 200:
		events.remove_at(0)


static func _num(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")


func to_dict() -> Dictionary:
	return {
		"v": 1, "map": map.to_dict(), "rng": [str(rng.seed), str(rng.state)], "tempo": tempo, "t": t, "start_unix": start_unix,
		"res": res, "buildings": buildings, "ruins": ruins, "next_id": next_id, "pop": pop,
		"builders": builders, "priests": priests, "training": training,
		"site_level": site_level, "temple_level": temple_level,
		"floors": floors, "progress": progress, "site_paused": site_paused,
		"solidity": solidity, "wavering": wavering, "collapsed": collapsed,
		"omen": omen, "next_calamity": next_calamity, "events": events, "unlocked_parcels": unlocked_parcels,
		"growth": _growth, "famine": _famine,
		"offers": offers, "voie_cards": voie_cards, "picks": picks, "humility": humility, "blessings": blessings,
		"mortar": mortar, "extra_solid": extra_solid, "held_once": held_once,
	}


func from_dict(d: Dictionary) -> void:
	map.from_dict(d["map"])
	rng.seed = String(d["rng"][0]).to_int()
	rng.state = String(d["rng"][1]).to_int()
	tempo = float(d.get("tempo", 1.0))
	t = d["t"]
	start_unix = d["start_unix"]
	res = {}
	for r in Defs.RES:
		res[r] = float(d["res"][r])
	buildings = []
	for b: Dictionary in d["buildings"]:
		var c := {"id": int(b["id"]), "type": b["type"], "i": int(b["i"]), "j": int(b["j"]),
			"ready_at": float(b["ready_at"]), "workers": 0.0, "evac": bool(b.get("evac", false))}
		buildings.append(c)
		map.occupy(c["i"], c["j"], Defs.B[c["type"]]["size"], c["id"])
	ruins = []
	for r: Dictionary in d.get("ruins", []):
		ruins.append({"type": r["type"], "i": int(r["i"]), "j": int(r["j"])})
	next_id = int(d["next_id"])
	pop = int(d["pop"])
	builders = [int(d["builders"][0]), int(d["builders"][1]), int(d["builders"][2])]
	priests = [int(d["priests"][0]), int(d["priests"][1]), int(d["priests"][2])]
	training = []
	for tr: Dictionary in d["training"]:
		training.append({"kind": tr["kind"], "level": int(tr["level"]), "left": float(tr["left"])})
	site_level = int(d["site_level"])
	temple_level = int(d["temple_level"])
	floors = int(d["floors"])
	progress = float(d["progress"])
	site_paused = bool(d["site_paused"])
	solidity = float(d["solidity"])
	wavering = bool(d["wavering"])
	collapsed = bool(d["collapsed"])
	omen = {}
	if not (d["omen"] as Dictionary).is_empty():
		var o: Dictionary = d["omen"]
		omen = {"at": float(o["at"]), "force": float(o["force"]), "i": int(o["i"]), "j": int(o["j"]),
			"evacuate": bool(o["evacuate"]), "reinforce": bool(o["reinforce"])}
	next_calamity = float(d["next_calamity"])
	events = d["events"]
	unlocked_parcels = int(d["unlocked_parcels"])
	_growth = float(d.get("growth", 0.0))
	_famine = float(d.get("famine", 0.0))
	offers = []
	for o: Array in d.get("offers", []):
		offers.append(o.duplicate())
	voie_cards = {}
	for v in Defs.VOIES:
		voie_cards[v] = int((d.get("voie_cards", {}) as Dictionary).get(v, 0))
	picks = {}
	var pk: Dictionary = d.get("picks", {})
	for id: String in pk:
		picks[id] = int(pk[id])
	humility = int(d.get("humility", 0))
	blessings = int(d.get("blessings", 0))
	mortar = int(d.get("mortar", 0))
	extra_solid = float(d.get("extra_solid", 0.0))
	held_once = bool(d.get("held_once", false))
	version += 1
	_substep(0.0)
