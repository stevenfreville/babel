class_name Sound
extends Node
## Les sons de la cité : des gestes, des événements, une musique de tambours en fond, et un vent qui passe. Les fichiers
## de res://audio sont calculés, en « argile et bois », par art/son/gen.py (`python art/son/gen.py jeu`) et, pour la
## musique, art/son/musique.py (`python art/son/musique.py jeu`) : rien d'enregistré, rien à créditer.
##
## Les scènes posent leurs sons elles-mêmes, à l'instant où l'image les montre : Sound.play("debris"). Sans nœud Sound
## dans la scène (l'ancien jeu, les tournages hors de kingdom.tscn), ces appels ne font rien.
##
## Deux règles : on ne joue rien tant que l'appli n'a pas dit que les sons (rn_sound_set) ou la musique (rn_music_set,
## les deux se règlent à part) sont allumés, et plus rien
## dès qu'elle passe derrière (rn_sound_live, et les avis de pause de Godot) : un vent qui souffle sur Instagram
## serait le pire des défauts pour une appli qui aide à lâcher son téléphone.

const DIR := "res://audio/"
const NAMES: PackedStringArray = [
	"pose", "blocage", "anneau", "brique", "echafaudage", "gerbe", "fete", "fontaine", "fontaine_courte", "fusee",
	"eclat", "meteore", "meteore_gros", "brasier", "seisme_coup", "seisme", "fissure", "debris", "sable", "rafale",
	"crue", "vague", "foudre", "presage",
	"vent_1", "vent_2", "vent_dur", "souffle_1", "souffle_2", "gronde_1", "gronde_2",
]
const VOICES := 16
## L'avance du son sur l'image, en secondes (les mêmes que dans art/son/gen.py) : le sifflement d'un météore, celui
## du gros, le grésillement avant la foudre. La scène lance donc le son tant de secondes avant l'impact.
const METEOR_LEAD := 0.5
const HERO_LEAD := 0.8
const BOLT_LEAD := 0.8
const WIND_FADE := 1.5   ## secondes pour que le fond entre ou sorte
const WIND_TURN := 3.0   ## secondes pour qu'il passe du calme à la menace
const WIND_DB := -4.0

## La musique : des tambours, pas forts (choix de Steven, 17 décembre 2026 ; les coups d'artisans qui faisaient le fond
## avant elle étaient « un peu chiants »). Quatre morceaux d'une minute et demie, tirés au hasard, jamais le même deux
## fois de suite, avec un silence entre deux. Elle s'efface quand la calamité approche, et se fait toute petite sous
## une frappe ou une fête.
const MUSIC: PackedStringArray = ["musique_1", "musique_2", "musique_3", "musique_4"]
const MUSIC_DB := -5.0                  ## les morceaux sont à -20 LUFS : -25 dans la cité
const MUSIC_FIRST := 1.5                ## secondes avant le premier morceau, à l'ouverture
const MUSIC_BACK := 0.6                 ## avant de reprendre le morceau laissé en route, au retour dans l'appli
const MUSIC_GAP := Vector2(12.0, 25.0)  ## secondes de silence entre deux morceaux
const MUSIC_FADE := 2.5                 ## secondes pour qu'elle entre ou s'efface
const MUSIC_TAIL := 15.0                ## un morceau à moins de tant de secondes de sa fin ne se reprend pas
const MUSIC_UNDER := -14.0              ## dB, sous un son de scène
const LOUD: PackedStringArray = [       ## les sons de scène qui la font baisser, le temps qu'ils durent
	"fete", "fontaine", "fontaine_courte", "eclat", "meteore", "meteore_gros", "brasier", "seisme_coup", "seisme",
	"sable", "crue", "vague", "foudre", "presage",
]

## Le vent. Il ne souffle pas tout le temps (« le vent tout le temps, c'est un peu gênant », Steven, 14 décembre 2026,
## même baissé deux fois) : il passe dans les silences de la musique. Il se lève, reste quelques secondes, retombe, ou
## ce n'est qu'un souffle, puis plus de vent pendant une demi-minute à une minute. Quand la calamité approche, les
## vents reviennent plus souvent et plus durs, et le tonnerre gronde au loin. Les mêmes nombres que FOND dans
## art/son/gen.py.
const BEDS: PackedStringArray = ["vent_1", "vent_2", "vent_dur"]   ## deux vents pour le calme, un dur pour la menace
const WIND_FIRST := Vector2(4.0, 12.0)   ## secondes avant le premier vent, à l'ouverture
const WIND_GAP := Vector2(25.0, 60.0)    ## secondes sans vent entre deux vents
const WIND_NEAR := 0.4                   ## cet écart, multiplié par ça quand la calamité est là
const WIND_RISE := Vector2(3.0, 6.0)     ## un vent qui passe : il se lève en tant de secondes,
const WIND_STAY := Vector2(3.0, 9.0)     ## reste,
const WIND_FALL := Vector2(4.0, 8.0)     ## puis retombe
const WIND_PEAK := Vector2(0.6, 1.0)     ## sa force au plus fort
const GUST_ODDS := 0.4                   ## quatre fois sur dix, le vent n'est qu'un souffle de quelques secondes
const GROWL_GAP := Vector2(7.0, 16.0)   ## secondes entre deux grondements, quand elle approche

static var _me: Sound

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _playing: PackedStringArray = []   ## le son de chaque voix
var _queue: Array = []                 ## [secondes restantes, son, dB, vitesse, départ]
var _beds: Array[AudioStreamPlayer] = []   ## les trois vents (BEDS)
var _wind_in := 8.0     ## secondes avant le prochain vent
var _pass := -1         ## le vent qui passe (son rang dans BEDS) ; -1 : pas de vent
var _pass_t := 0.0      ## depuis qu'il s'est levé
var _pass_rise := 0.0
var _pass_stay := 0.0
var _pass_fall := 0.0
var _pass_peak := 1.0
var _growl_in := 4.0    ## avant le prochain grondement
var _music: AudioStreamPlayer
var _tunes: Array[AudioStream] = []
var _music_on := false      ## la musique est demandée (Réglages, et personne n'écoute la sienne)
var _music_in := MUSIC_FIRST   ## secondes avant le prochain morceau
var _tune := -1             ## le morceau qui joue, ou le dernier joué
var _tune_at := 0.0         ## où il en était quand l'appli est passée derrière
var _music_gain := 0.0      ## son entrée et sa sortie, de 0 à 1
var _under := 0.0           ## sous un son de scène, de 0 à 1
var _under_left := 0.0      ## pour combien de secondes encore
var _muted := true    ## coupé tant que l'appli (ou la scène, sur ordinateur) n'a pas dit le contraire
var _live := true     ## l'appli est devant
var _wind := false    ## le fond est demandé (la cité est à l'écran)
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


## Une scène coupée (« Passer », une autre frappe qui commence) : ses sons s'arrêtent, le fond reste.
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
			_me._leave_music()
		print("[calamity] son ", "devant" if v else "derrière : tout est coupé")


## Ce qui joue en ce moment, pour le journal du téléphone (le mot « son » de debug.txt, kingdom_city.gd).
static func report() -> String:
	if not _me:
		return "absent"
	var n := 0
	for p in _me._voices:
		if p.playing:
			n += 1
	var tune := "pas de musique"
	if _me._music.playing:
		tune = "%s à %.0f s, volume %.2f%s" % [MUSIC[_me._tune], _me._music.get_playback_position(), _me._music_gain,
				", baissée" if _me._under > 0.0 else ""]
	elif _me._music_on:
		tune = "silence, musique dans %.0f s" % _me._music_in
	return "%s, %d voix, fond %.2f (menace %.2f, %s), %s, %s" % [tune, n, _me._gain, _me._mix,
			"un vent passe" if _me._pass >= 0 else "pas de vent", "coupé" if _me._muted else "allumé",
			"devant" if _me._live else "derrière"]


## La musique, allumée ou coupée. À part des sons : on peut garder l'une sans les autres.
static func music(on: bool) -> void:
	if _me and _me._music_on != on:
		_me._music_on = on
		if on:
			_me._music_in = MUSIC_FIRST


## Le vent, de temps en temps, tant que la cité est à l'écran.
static func wind(on: bool) -> void:
	if _me:
		_me._wind = on


## La calamité approche, de 0 (rien à l'horizon) à 1 (elle est là) : la musique s'efface, les vents durcissent.
static func menace(level: float) -> void:
	if _me:
		_me._menace = clampf(level, 0.0, 1.0)


func _ready() -> void:
	_me = self
	_rng.randomize()
	_wind_in = _rng.randf_range(WIND_FIRST.x, WIND_FIRST.y)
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
	for m in MUSIC:
		if ResourceLoader.exists(DIR + m + ".ogg"):
			_tunes.append(load(DIR + m + ".ogg"))
		else:
			_tunes.append(null)
			push_warning("Sound : il manque " + m)
	_music = AudioStreamPlayer.new()
	add_child(_music)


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
			_leave_music()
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
	if not polite and sound in LOUD:
		_under_left = maxf(_under_left, p.stream.get_length() / speed)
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
		_calm()


func _calm() -> void:
	if _pass >= 0:
		_beds[_pass].stop()
		_pass = -1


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
	_mix = move_toward(_mix, _menace, delta / WIND_TURN)
	_sing(delta)
	# Le vent et le tonnerre : ils entrent doucement, et durcissent quand la calamité approche.
	var want := 1.0 if _wind and _live and not _muted else 0.0
	_gain = move_toward(_gain, want, delta / WIND_FADE)
	if _gain <= 0.0:
		_calm()
		return
	_blow(delta)
	if _gain >= 1.0 and _mix > 0.3:
		_growl(delta)


## La musique : un morceau, un silence, un autre morceau. Plus rien quand la calamité est proche.
func _sing(delta: float) -> void:
	var want := 1.0 - smoothstep(0.3, 0.7, _mix) if _music_on and _live else 0.0
	_music_gain = move_toward(_music_gain, want, delta / MUSIC_FADE)
	_under_left = maxf(_under_left - delta, 0.0)
	_under = move_toward(_under, 1.0 if _under_left > 0.0 else 0.0, delta / (0.25 if _under_left > 0.0 else 2.5))
	if _music.playing:
		_music.volume_db = MUSIC_DB + linear_to_db(maxf(_music_gain, 0.0001)) + MUSIC_UNDER * _under
		if _music_gain <= 0.0 and want <= 0.0:
			_music.stop()
			_tune_at = 0.0
			_music_in = MUSIC_FIRST
		return
	if want < 0.5:
		return
	_music_in -= delta
	if _music_in > 0.0:
		return
	# Le morceau laissé en route se reprend où il en était ; sinon un autre, jamais le même deux fois de suite.
	if _tune < 0 or _tune_at <= 0.0 or not _tunes[_tune] or _tune_at > _tunes[_tune].get_length() - MUSIC_TAIL:
		_tune_at = 0.0
		_tune = (_tune + 1 + _rng.randi_range(0, MUSIC.size() - 2)) % MUSIC.size() if _tune >= 0 \
				else _rng.randi_range(0, MUSIC.size() - 1)
	if not _tunes[_tune]:
		_music_in = MUSIC_GAP.x
		return
	_music.stream = _tunes[_tune]
	_music_gain = 0.0
	_music.volume_db = -80.0
	_music.play(_tune_at)
	# Le silence d'après, dès maintenant : il ne se décompte qu'une fois le morceau fini.
	_tune_at = 0.0
	_music_in = _rng.randf_range(MUSIC_GAP.x, MUSIC_GAP.y)


## L'appli passe derrière : la musique s'arrête net, et se souvient d'où elle en était.
func _leave_music() -> void:
	if _music.playing:
		_tune_at = _music.get_playback_position()
		_music.stop()
		_music_in = MUSIC_BACK
	_music_gain = 0.0


## Le vent ne souffle pas tout le temps : il passe, puis plus rien jusqu'au prochain. Au calme, il attend un silence
## de la musique.
func _blow(delta: float) -> void:
	if _pass < 0:
		if _gain < 1.0 or (_music.playing and _mix < 0.3):
			return
		_wind_in -= delta
		if _wind_in > 0.0:
			return
		_wind_in = _rng.randf_range(WIND_GAP.x, WIND_GAP.y) * lerpf(1.0, WIND_NEAR, _mix)
		if _rng.randf() < GUST_ODDS:
			# Un souffle court. Quand elle est proche, une fois sur deux, il porte du sable.
			var gust := "souffle_1" if _rng.randf() < 0.5 else "souffle_2"
			if _mix > 0.5 and _rng.randf() < 0.5:
				gust = "rafale"
			_start(gust, WIND_DB + _rng.randf_range(-8.0, -2.0) + 4.0 * _mix, _rng.randf_range(0.85, 1.15), 0.0, true)
			return
		# Un vent qui passe : un des deux vents du calme, le vent dur quand elle approche. Il part d'un endroit
		# au hasard de son fichier et à une hauteur tirée : deux vents ne se ressemblent pas.
		var k := 2 if _rng.randf() < smoothstep(0.3, 0.7, _mix) else _rng.randi_range(0, 1)
		var b := _beds[k]
		if not b.stream:
			return
		_pass = k
		_pass_t = 0.0
		_pass_rise = _rng.randf_range(WIND_RISE.x, WIND_RISE.y)
		_pass_stay = _rng.randf_range(WIND_STAY.x, WIND_STAY.y)
		_pass_fall = _rng.randf_range(WIND_FALL.x, WIND_FALL.y)
		_pass_peak = _rng.randf_range(WIND_PEAK.x, WIND_PEAK.y)
		b.volume_db = -80.0
		b.pitch_scale = _rng.randf_range(0.94, 1.06)
		b.play(_rng.randf() * b.stream.get_length())
	_pass_t += delta
	var fall_at := _pass_rise + _pass_stay
	var force := smoothstep(0.0, _pass_rise, _pass_t) * (1.0 - smoothstep(fall_at, fall_at + _pass_fall, _pass_t))
	_beds[_pass].volume_db = linear_to_db(maxf(force * _pass_peak * _gain, 0.0001)) + WIND_DB
	if _pass_t >= fall_at + _pass_fall:
		_calm()


## Le tonnerre au loin, quand elle approche.
func _growl(delta: float) -> void:
	_growl_in -= delta
	if _growl_in <= 0.0:
		_growl_in = _rng.randf_range(GROWL_GAP.x, GROWL_GAP.y) * lerpf(1.3, 0.6, _mix)
		_start("gronde_1" if _rng.randf() < 0.5 else "gronde_2",
				WIND_DB + lerpf(-12.0, -2.0, _mix) + _rng.randf_range(-3.0, 0.0), _rng.randf_range(0.88, 1.08), 0.0, true)
