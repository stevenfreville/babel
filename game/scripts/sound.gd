class_name Sound
extends Node
## Les sons de la cité : des gestes, des événements, et le fond de la cité (le vent, les artisans). Pas de musique
## (choix de Steven, 14 décembre 2026). Les fichiers de res://audio sont calculés, en « argile et bois », par art/son/gen.py
## (`python art/son/gen.py jeu`) : rien d'enregistré, rien à créditer.
##
## Les scènes posent leurs sons elles-mêmes, à l'instant où l'image les montre : Sound.play("debris"). Sans nœud Sound
## dans la scène (l'ancien jeu, les tournages hors de kingdom.tscn), ces appels ne font rien.
##
## Deux règles : on ne joue rien tant que l'appli n'a pas dit que les sons sont allumés (rn_sound_set), et plus rien
## dès qu'elle passe derrière (rn_sound_live, et les avis de pause de Godot) : un vent qui souffle sur Instagram
## serait le pire des défauts pour une appli qui aide à lâcher son téléphone.

const DIR := "res://audio/"
const NAMES: PackedStringArray = [
	"pose", "blocage", "anneau", "brique", "echafaudage", "gerbe", "fete", "fontaine", "fontaine_courte", "fusee",
	"eclat", "meteore", "meteore_gros", "brasier", "seisme_coup", "seisme", "fissure", "debris", "sable", "rafale",
	"crue", "vague", "foudre", "presage",
	"vent_1", "vent_2", "vent_dur", "souffle_1", "souffle_2", "gronde_1", "gronde_2",
	"vie_pierre_1", "vie_pierre_2", "vie_bois_1", "vie_bois_2", "vie_scie_1", "vie_scie_2",
	"vie_brique_1", "vie_brique_2", "vie_argile_1", "vie_argile_2",
]
const VOICES := 16
## L'avance du son sur l'image, en secondes (les mêmes que dans art/son/gen.py) : le sifflement d'un météore, celui
## du gros, le grésillement avant la foudre. La scène lance donc le son tant de secondes avant l'impact.
const METEOR_LEAD := 0.5
const HERO_LEAD := 0.8
const BOLT_LEAD := 0.8
const WIND_FADE := 1.5   ## secondes pour que le vent entre ou sorte
const WIND_TURN := 3.0   ## secondes pour qu'il passe du calme à la menace
const WIND_DB := -4.0

## Le fond de la cité. Rien n'y tourne en boucle à l'oreille (Steven, 14 décembre 2026 : « c'est le même qui tourne
## en boucle » ; le fond était alors une boucle de 16 s avec ses bruits dedans). Trois vents presque plats, de
## longueurs différentes (23, 31 et 29 s), partis chacun d'un endroit au hasard : ils ne se recalent jamais pareil,
## et les deux vents du calme enflent chacun à son rythme. Par-dessus, tirés au hasard : un artisan qui donne
## quelques coups (lequel, combien, à quel écart, à quelle hauteur et de quelle distance : tout change à chaque
## fois), et un souffle de vent. Quand la calamité approche, les artisans se taisent, les souffles se rapprochent
## et le tonnerre gronde au loin. Les mêmes nombres que FOND dans art/son/gen.py, qui rejoue ce tirage pour la
## page d'écoute et pour mesurer l'équilibre.
const BEDS: PackedStringArray = ["vent_1", "vent_2", "vent_dur"]
## Un métier : ses coups, combien au moins, combien au plus, les secondes entre deux coups, le jeu sur cet écart.
const CRAFTS := [
	[["vie_pierre_1", "vie_pierre_2"], 3, 6, 0.46, 0.03],   # le tailleur de pierre
	[["vie_bois_1", "vie_bois_2"], 2, 5, 0.55, 0.04],       # le charpentier
	[["vie_scie_1", "vie_scie_2"], 3, 6, 0.68, 0.02],       # la scie, un aller et retour par coup
	[["vie_brique_1", "vie_brique_2"], 2, 4, 0.8, 0.25],    # des briques qu'on empile
	[["vie_argile_1", "vie_argile_2"], 1, 3, 1.1, 0.4],     # un pot qu'on pose
]
const LIFE_GAP := Vector2(1.2, 4.5)     ## secondes entre deux artisans
const LIFE_REST := Vector2(8.0, 15.0)   ## de temps en temps (LIFE_REST_ODDS), un long silence : seulement le vent
const LIFE_REST_ODDS := 0.15
const LIFE_FAR := Vector2(-7.0, 0.0)    ## sa distance, en dB
const GUST_GAP := Vector2(7.0, 20.0)    ## secondes entre deux souffles
const GROWL_GAP := Vector2(7.0, 16.0)   ## secondes entre deux grondements, quand elle approche

static var _me: Sound

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _playing: PackedStringArray = []   ## le son de chaque voix
var _queue: Array = []                 ## [secondes restantes, son, dB, vitesse, départ]
var _beds: Array[AudioStreamPlayer] = []   ## les trois vents (BEDS) : deux pour le calme, un pour la menace
var _swell := PackedFloat32Array([1.0, 1.0])     ## la force de chaque vent du calme, qui enfle et retombe
var _swell_to := PackedFloat32Array([1.0, 1.0])
var _swell_in := PackedFloat32Array([0.0, 0.0])
var _life_in := 2.0     ## secondes avant le prochain artisan
var _gust_in := 5.0     ## avant le prochain souffle
var _growl_in := 4.0    ## avant le prochain grondement
var _last_craft := -1
var _muted := true    ## coupé tant que l'appli (ou la scène, sur ordinateur) n'a pas dit le contraire
var _live := true     ## l'appli est devant
var _wind := false
var _menace := 0.0
var _mix := 0.0
var _gain := 0.0
var _rng := RandomNumberGenerator.new()


## Joue `sound` dans `delay` secondes. `db` : plus fort ou plus doux. `speed` : plus vite, donc plus aigu.
## `from` : en sautant le début du fichier (quand l'avance du son ne tient pas avant l'image).
static func play(sound: String, db := 0.0, speed := 1.0, delay := 0.0, from := 0.0) -> void:
	if _me:
		_me._ask(sound, db, speed, delay, from)


## Le même, à une vitesse un peu différente à chaque fois : dix météores ne font pas dix fois le même bruit.
static func vary(sound: String, db := 0.0, spread := 0.1, delay := 0.0) -> void:
	if _me:
		_me._ask(sound, db, 1.0 + _me._rng.randf_range(-spread, spread), delay, 0.0)


## Une scène coupée (« Passer », une autre frappe qui commence) : ses sons s'arrêtent, le vent reste.
static func hush() -> void:
	if _me:
		_me._silence(false)


## Réglages : les sons coupés ou non.
static func mute(v: bool) -> void:
	if _me:
		_me._muted = v
		if v:
			_me._silence(true)


## L'appli passe derrière (false) ou revient devant.
static func live(v: bool) -> void:
	if _me:
		_me._live = v
		if not v:
			_me._silence(true)
		print("[calamity] son ", "devant" if v else "derrière : tout est coupé")


## Ce qui joue en ce moment, pour le journal du téléphone (le mot « son » de debug.txt, kingdom_city.gd).
static func report() -> String:
	if not _me:
		return "absent"
	var n := 0
	for p in _me._voices:
		if p.playing:
			n += 1
	return "%d voix, vent %.2f (menace %.2f, %s), %s, %s" % [n, _me._gain, _me._mix,
			"joue" if _me._beds[0].playing else "arrêté", "coupé" if _me._muted else "allumé",
			"devant" if _me._live else "derrière"]


## Le vent de fond tourne tant que la cité est à l'écran.
static func wind(on: bool) -> void:
	if _me:
		_me._wind = on


## La calamité approche, de 0 (rien à l'horizon) à 1 (elle est là) : le vent durcit.
static func menace(level: float) -> void:
	if _me:
		_me._menace = clampf(level, 0.0, 1.0)


func _ready() -> void:
	_me = self
	_rng.randomize()
	for n in NAMES:
		var path := DIR + n + ".ogg"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
		else:
			push_warning("Sound : il manque " + path)
	for k in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
		_playing.append("")
	for b in BEDS:
		_beds.append(_loop(b))


func _exit_tree() -> void:
	if _me == self:
		_me = null


func _notification(what: int) -> void:
	# Sur téléphone seulement : sur ordinateur, une fenêtre sans le focus doit pouvoir être filmée avec son.
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_live = false
			_silence(true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_live = true


func _loop(sound: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	var s: AudioStream = _streams.get(sound)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	p.stream = s
	p.volume_db = -80.0
	return p


func _ask(sound: String, db: float, speed: float, delay: float, from: float) -> void:
	if _muted or not _live or not _streams.has(sound):
		return
	if delay > 0.0:
		_queue.append([delay, sound, db, speed, from, false])
	else:
		_start(sound, db, speed, from)


## `polite` : un son du fond. S'il ne reste pas de voix libre, il se tait plutôt que de couper un son d'une scène.
func _start(sound: String, db: float, speed: float, from: float, polite := false) -> void:
	if not _streams.has(sound):
		return
	var k := -1
	var oldest := -1.0
	for i in VOICES:
		if not _voices[i].playing:
			k = i
			break
		if polite:
			continue
		# Toutes prises : on reprend celle qui a le plus avancé.
		var pos := _voices[i].get_playback_position()
		if pos > oldest:
			oldest = pos
			k = i
	if k < 0:
		return
	var p := _voices[k]
	p.stream = _streams[sound]
	p.volume_db = db
	p.pitch_scale = speed
	p.play(from)
	_playing[k] = sound


func _silence(with_wind: bool) -> void:
	_queue.clear()
	for p in _voices:
		p.stop()
	if with_wind:
		_gain = 0.0
		for b in _beds:
			b.stop()


func _process(delta: float) -> void:
	if not _queue.is_empty():
		var rest := []
		for q: Array in _queue:
			q[0] -= delta
			if q[0] <= 0.0:
				_start(q[1], q[2], q[3], q[4], q[5])
			else:
				rest.append(q)
		_queue = rest
	# Le vent : il entre doucement, et durcit quand la calamité approche.
	var want := 1.0 if _wind and _live and not _muted else 0.0
	_gain = move_toward(_gain, want, delta / WIND_FADE)
	_mix = move_toward(_mix, _menace, delta / WIND_TURN)
	if _gain <= 0.0:
		if _beds[0].playing:
			for b in _beds:
				b.stop()
		return
	for b in _beds:
		# Chacun part d'un endroit au hasard : deux ouvertures de l'appli ne commencent pas pareil.
		if not b.playing and b.stream:
			b.play(_rng.randf() * b.stream.get_length())
	for i in 2:
		_swell_in[i] -= delta
		if _swell_in[i] <= 0.0:
			_swell_in[i] = _rng.randf_range(5.0, 13.0)
			_swell_to[i] = _rng.randf_range(0.45, 1.0)
		_swell[i] = move_toward(_swell[i], _swell_to[i], delta * 0.06)
	var calm := cos(_mix * PI * 0.5) * _gain
	for i in 2:
		_beds[i].volume_db = linear_to_db(maxf(calm * _swell[i], 0.0001)) + WIND_DB
		# Un vent qui enfle monte un peu : sa boucle n'a donc jamais deux fois la même durée.
		_beds[i].pitch_scale = remap(_swell[i], 0.45, 1.0, 0.95, 1.05)
	_beds[2].volume_db = linear_to_db(maxf(sin(_mix * PI * 0.5) * _gain, 0.0001)) + WIND_DB
	if _gain >= 1.0:
		_life(delta)


## Ce qui vit par-dessus le vent, tiré au hasard : les artisans, les souffles, le tonnerre au loin.
func _life(delta: float) -> void:
	_life_in -= delta
	if _life_in <= 0.0:
		var rest := _rng.randf() < LIFE_REST_ODDS
		_life_in = _rng.randf_range(LIFE_REST.x, LIFE_REST.y) if rest else _rng.randf_range(LIFE_GAP.x, LIFE_GAP.y)
		# Plus elle approche, plus les artisans se taisent.
		if _rng.randf() >= smoothstep(0.3, 0.7, _mix):
			_craftsman()
	_gust_in -= delta
	if _gust_in <= 0.0:
		_gust_in = _rng.randf_range(GUST_GAP.x, GUST_GAP.y) * lerpf(1.0, 0.45, _mix)
		var gust := "souffle_1" if _rng.randf() < 0.5 else "souffle_2"
		if _mix > 0.5 and _rng.randf() < 0.5:
			gust = "rafale"   # elle est proche : le vent porte du sable
		_start(gust, WIND_DB + _rng.randf_range(-8.0, -2.0) + 4.0 * _mix, _rng.randf_range(0.85, 1.15), 0.0, true)
	if _mix > 0.3:
		_growl_in -= delta
		if _growl_in <= 0.0:
			_growl_in = _rng.randf_range(GROWL_GAP.x, GROWL_GAP.y) * lerpf(1.3, 0.6, _mix)
			_start("gronde_1" if _rng.randf() < 0.5 else "gronde_2",
					WIND_DB + lerpf(-12.0, -2.0, _mix) + _rng.randf_range(-3.0, 0.0), _rng.randf_range(0.88, 1.08), 0.0, true)


## Un artisan donne quelques coups : jamais le même métier deux fois de suite, et jamais deux fois la même série.
func _craftsman() -> void:
	var k := _rng.randi_range(0, CRAFTS.size() - 1)
	if k == _last_craft:
		k = (k + 1 + _rng.randi_range(0, CRAFTS.size() - 2)) % CRAFTS.size()
	_last_craft = k
	var craft: Array = CRAFTS[k]
	var hits: Array = craft[0]
	var db := WIND_DB + _rng.randf_range(LIFE_FAR.x, LIFE_FAR.y)
	var speed := _rng.randf_range(0.93, 1.07)
	var at := 0.0
	for i in _rng.randi_range(int(craft[1]), int(craft[2])):
		var hit: String = hits[_rng.randi_range(0, hits.size() - 1)]
		_queue.append([at, hit, db + _rng.randf_range(-2.5, 0.5), speed * _rng.randf_range(0.985, 1.015), 0.0, true])
		at += float(craft[3]) + _rng.randf_range(-float(craft[4]), float(craft[4]))
