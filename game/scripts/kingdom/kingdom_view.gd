class_name KingdomView
extends Node3D
## Le royaume à l'écran, tel que l'appli l'envoie (draw_state) : l'île, le ruisseau, les bâtiments, les
## chantiers qui montent, les ruines, la tour et son étage en chantier, les ombres, et la grille de pose.
## Aucune règle ici : tout vient de l'état reçu. Chaque partie n'est refaite que si elle a changé.

signal rebuilt          ## bâtiments redessinés (la fumée des fours suit)
signal tower_changed    ## la tour a changé de hauteur
signal island_changed   ## l'île a grandi

const CELL := KingdomMap.CELL
## Le désert de la maquette (Desert) ; false : l'île flottante dans les nuages (Island).
const DESERT := true
const HOME_YAW := 0.62   ## angle de la vue d'accueil (HOME_YAW dans app/src/rules/creek.ts)
## Le désert reverdit et la cité change d'âge avec la tour (EMBELLISH dans app/src/rules/defs.ts, même ordre) :
## CitySnapshot.embellish dit combien de marches le record de la tour a franchies. Rien que du décor.
const EMB_RIVER := 1         ## étage 1 : l'eau revient dans le fleuve (avant : un lit à sec, une terre craquelée)
const EMB_GRASS := 2         ## 3 : l'herbe pousse (city.gdshader, Greening.ROWS), les premiers palmiers
const EMB_COPPER := 3        ## 7, l'âge du cuivre (Ages) : rempart de pierre, coupoles, filet de la rampe, fontaine, rues pavées
const EMB_CANAL := 4         ## 12 : un canal au pied du rempart, un pont devant chaque porte (Greening)
const EMB_FIELDS := 5        ## 16 : des champs autour du canal (Greening)
const EMB_LAPIS := 6         ## 22, l'âge du lapis : grandes portes aux lions, ceinture de la tour, braseros, avenues (pave_k 3)
const EMB_ORCHARDS := 7      ## 30 : les vergers
const EMB_FOREST := 8        ## 45 : la forêt
const EMB_GOLD := 9          ## 60, l'âge d'or : place et rues de marbre (pave_k 4), coupoles, rampe et anneaux dorés
const EMB_HILLS := 10        ## 80 : les collines vertes
const EMB_HANGING := 11      ## 100 : les jardins suspendus
## Un chantier passe par trois étapes à égalité de focus : fondations, murs, toit.
const SITE_STAGES := 3
## À l'étape des murs, le modèle est coupé à cette part de sa hauteur : le toit n'est pas encore là.
const WALLS_CUT := 0.55
## La lame de la scierie, dans le repère du modèle (SCIE_Y dans tools/blender/famille.py) : devant l'auvent,
## dans le plan du mur ; un peu plus d'une demi-lame sort de sa fente.
const SAW_CENTER := Vector3(0.0, 0.06, 0.6)
const SAW_AXIS := Vector3(0.0, 0.0, 1.0)
const SAW_RADIUS := 0.5
const SAW_TEETH := 32
const SAW_SPEED := 2.4          ## radians par seconde en plein travail
## La grue de la carrière creusée (tools/blender/famille.py, carriere(), nœuds fosse_fixe, grue_fleche, grue_corde,
## grue_bloc) : la flèche tourne autour du mât, la corde s'allonge, le bloc descend au fond de la fosse,
## remonte au ras du sol, la flèche le porte à son autre place, et ainsi de suite. Repère du modèle, mesuré
## dans carriere.py (Blender x, y, z donne ici x, z, -y) ; hauteurs : le dessous du bloc.
const CRANE_MAST := Vector3(2.29, 0.0, 0.0)  ## l'axe du mât (OPEN + 0,09)
const CRANE_ROPE_TOP := 2.40    ## le haut de la corde, sous la poulie
const CRANE_HOOK := -0.45       ## le haut du crochet, au repos
const CRANE_BLOCK := -1.12      ## le dessous du bloc, au repos
const CRANE_FLOOR := -1.78      ## posé au fond (DEPTH 1,8)
const CRANE_CARRY := 0.12       ## porté juste au-dessus du sol quand la flèche tourne
const CRANE_SWING := -0.42       ## la seconde place, vers -z (le côté sans le gros bloc du fond)
## Les temps d'un tour : [durée, place (0 ou 1) au début, à la fin, hauteur au début, à la fin].
const CRANE_STEPS := [[1.0, 0, 0, 1, 1], [3.2, 0, 0, 1, 0], [1.4, 0, 0, 0, 0], [3.2, 0, 0, 0, 1],
		[3.4, 0, 1, 1, 1], [3.2, 1, 1, 1, 0], [1.4, 1, 1, 0, 0], [3.2, 1, 1, 0, 1], [3.4, 1, 0, 1, 1]]

var map := KingdomMap.new()
var mat: ShaderMaterial
var water_mat: ShaderMaterial
var meshes := {}
var island   ## Desert, ou Island si DESERT est faux
var tower := Tower.new(1)
var floor_site := -1.0          ## avancée de l'étage en chantier, -1 s'il n'y en a pas
var embellish := 0              ## marches d'embellissement franchies (EMB_*)
var kilns: Array[Vector3] = []
## Les bâtiments abîmés, pour leur filet de fumée : [{"pos": haut du toit, "heavy": très abîmé}]
var hurt: Array = []
var bank_points := PackedVector3Array()
var centers := {}               ## id du bâtiment -> centre, pour la poussière des calamités
var sand_mat: ShaderMaterial     ## désert : la matière du sable (la pluie de feu en creuse les rides)
var yards := Yards.new()         ## désert : la terre battue et l'ombre de contact au pied des bâtiments (yards.gd)
var look: PackedFloat32Array = Greening.row(0)   ## ce que montre le sol en ce moment (Greening.ROWS), qui glisse d'une marche à l'autre
var grounds: Greening.Grounds    ## le canal et les champs de la marche, que les palmiers et le décor évitent
var _grow_tw: Tween
var _shown_plants := ""
var built_r := 0.0              ## distance de la tour au bord du bâtiment le plus loin, en mètres (cadrage)
var tops := {}                  ## id du bâtiment -> hauteur de son toit, pour les pastilles « à réparer »
var placing_size := 0           ## côté du bâtiment en cours de pose, 0 hors pose
var placing_dims := Vector2i.ZERO   ## son emprise en cases (le long de i, de j), zéro hors pose

var _ground: MeshInstance3D
var _ground_in: MeshInstance3D  ## désert : le sable de la ville, percé à l'ouverture des carrières (Desert.inner_mesh)
var _holes: Array[Rect2] = []   ## ces ouvertures, en x, z
var _holes_key := ""
var _pit := false               ## la carrière est la fosse creusée (models/carriere-fosse.glb)
var _pit_dug: ArrayMesh         ## la même fosse sans sa grue : le chantier à l'étape des murs
var _saw := false               ## la scierie est celle de la maquette (models/scierie-scie.glb), sa lame à part
var _blade: ArrayMesh           ## sa lame ronde (_blade_mesh)
var _blades: Array[Dictionary] = []  ## les lames posées : nœud, transformée au repos, tourne ou non, phase
var _saw_speed := 0.0           ## vitesse des lames, qui démarrent le matin et s'arrêtent le soir
var _saw_angle := 0.0
var _crane: Dictionary = {}     ## les pièces de la grue animée (fosse_fixe, grue_*), vide sans le modèle
var _cranes: Array[Dictionary] = []  ## les grues posées : nœuds, transformée de la carrière, phase
var _crane_t := 0.0             ## le temps des grues, qui n'avance que le jour
var _crane_speed := 0.0
var _skirt: MeshInstance3D
var _falls: MeshInstance3D
var _water: MeshInstance3D
var _deco: Node3D               ## palmiers et leurs ombres
var _palm_feet := PackedVector3Array()  ## pieds des palmiers : le décor du désert les évite
var _decor: Node3D              ## désert : galets, herbe sèche, cactus, roseaux (DesertDecor)
var _decor_free: Array[Rect2] = []  ## l'emprise des bâtiments, où le décor ne pousse pas
var _decor_queued := false
var town: TownGround             ## chemins, jardinets, lanternes, champs et rempart (town_ground.gd)
var _shown_town := ""
var _town_wait: Array = []      ## [liste, clé] reçus pendant une pose : appliqués à sa fin (show_grid)
var _tower_body: MeshInstance3D                 ## la tour faite en code, quand il n'y a pas de modèle
var _tower_floors: Array[MeshInstance3D] = []   ## le modèle, un nœud par étage : seuls ceux à l'écran sont dessinés
var _tower_top := 0.0                           ## le haut du modèle
var _site_wall: MeshInstance3D
var _wall_model: ArrayMesh          ## le mur de briques Blender de l'étage en chantier (null : mur fait en code)
var _scaffold: MeshInstance3D
var _groups: Array[Node] = []
## La fin d'un chantier (Finish) : le bâtiment `solo` a son propre nœud, qui s'écrase un peu quand la brique tombe
## (sur le Pixel, un MultiMesh refait à chaque image reste figé). `asleep` : son four et sa scie attendent wake().
var solo := -1
var solo_node: Node3D
var asleep := -1
var palms := {}                 ## id du bâtiment -> la palme des maçons sur son toit (CitySnapshot.palm)
var _late_kiln: Array[Vector3] = []
var _kiln_rise := {}             ## le pied d'un four -> de combien sa cheminée dépasse celle du niveau 1 (kiln_tops)
var _pads: MeshInstance3D       ## terre battue sous les chantiers
var _plaza: MeshInstance3D      ## désert : la place pavée, refaite quand les bâtiments changent
var _plaza_list: Array = []     ## les bâtiments avec lesquels elle a été faite (refaite quand le marbre vient)
var _trim: Array[MeshInstance3D] = []   ## ce que l'âge pose sur la tour (Ages.trim, la ceinture aux lions), par morceaux d'Ages.CHUNK étages
var _trim_age := 0              ## l'âge posé en bas de la tour, jusqu'à l'étage _trim_at
var _trim_was := 0              ## au-dessus, l'âge d'avant : le nouveau monte étage par étage (_climb_trim)
var _trim_at := INF
var _trim_next := {}            ## ces morceaux pour la tour suivante, calculés d'avance (_ready_trim)
var _fall_mat: ShaderMaterial   ## l'eau des jardins suspendus
var _cages: Array[Transform3D] = []  ## les échafaudages Meshy des chantiers, dessinés en un MultiMesh
var _ruins: Array[MultiMeshInstance3D] = []   ## les ruines, un groupe par modèle
var _shadows: Node3D
var _overlay: MeshInstance3D
var _overlay_mat: ShaderMaterial
var _overlay_free_mat: ShaderMaterial   ## les pointillés autour du sol libre des quartiers (show_free)
var _cursor_free_mat: ShaderMaterial    ## l'emprise du bâtiment, d'un seul tenant (show_cursor_free)
var _cursor: MeshInstance3D         ## l'emprise choisie, en losanges dorés (place_mark.gdshader)
var _cursor_mat: ShaderMaterial
var _ghost: MeshInstance3D          ## le bâtiment en transparence sur la case choisie
var _ghost_mat: StandardMaterial3D
var _raised: Array[MeshInstance3D] = []  ## pendant la pose d'une belle chose : le liseré des maisons qu'elle embellirait
var _raised_mat: StandardMaterial3D
var _marks: Array[Dictionary] = []  ## pastilles « à réparer » : sprite, id, case d'origine, éclat, montrée ou non
var _hits: Array[Dictionary] = []   ## bâtiments touchables : case d'origine, boîte du sol au toit
var _tags: Array[Node] = []         ## le sablier et ses minutes au-dessus du chantier en tête de file (dans Bâtir)
var _tag_font: Font
var _shown_tags := ""
var _mark_tex: Texture2D
var _cols := {}

var _shown_ground := ""
var _shown_buildings := ""
var _shown_floors := -1


func setup(city_mat: ShaderMaterial, p_water: ShaderMaterial) -> void:
	mat = city_mat
	water_mat = p_water
	meshes = {
		"house": Buildings.house(false), "house_white": Buildings.house(true), "house_tall": Buildings.house_tall(),
		"farm": Buildings.farm(), "kiln": Buildings.brickworks(), "mine": Buildings.copper_mine(),
		"warehouse": Buildings.warehouse(), "temple": Buildings.temple(), "palm": Buildings.palm(),
	}
	# Les modèles 3D quand ils existent (les mêmes que l'ancien jeu), sinon les formes en code.
	for key: String in MapView.MODELS:
		if DESERT and Homes.ready() and key in ["house", "house_white", "house_tall", "warehouse", "temple"]:
			continue   # les maisons s'assemblent (Homes) : leurs anciens modèles ne prennent plus de mémoire
		for src: Array in MapView.MODELS[key]:
			var m := Models.mesh(src[0], src[1])
			if m:
				meshes[key] = m
				break
	# Au désert, la carrière est creusée dans le sable (tools/blender/carriere.py) : elle remplace le bloc
	# de marbre posé de l'ancien jeu.
	var pit := Models.mesh("famille-carriere", "fosse") if DESERT else null
	if pit:
		meshes["mine"] = pit
		_pit = true
		_pit_dug = Models.mesh("famille-carriere", "fosse_creusee")
		for n in ["fosse_fixe", "grue_fleche", "grue_corde", "grue_bloc"]:
			_crane[n] = Models.mesh("famille-carriere", n)
		if _crane.values().has(null):
			_crane = {}
	# Au désert, la scierie de la maquette : sa lame ronde, retirée du modèle à la cuisson, est un disque à
	# part qui tourne (_add_blade).
	var saw := Models.mesh("famille-scierie", "famille_scierie") if DESERT else null
	if saw:
		meshes["farm"] = saw
		_saw = true
		_blade = _blade_mesh()
	island = Desert.new(map) if DESERT else Island.new(map)
	# Une place ronde autour de la tour : pavée au désert, en terre battue claire sur l'île.
	if DESERT:
		_plaza = _add(_paved_square([]), false)
	else:
		var st := Geo.begin()
		var half := (2 + 0.5) * CELL - 0.1
		Geo.cylinder(st, Vector3(0, -0.06, 0), half + 0.3, half + 0.3, 0.09, 64, Geo.col("#e6d8bd"), true)
		_add(st.commit(), false)
	if DESERT:
		var garden := Models.mesh("famille-jardin", "famille_jardin")
		meshes["garden"] = garden if garden else TownGround.garden_mesh()
		# Ce qui embellit un quartier et fait évoluer ses maisons (tools/blender/logis.py).
		for key: String in CHARM_MODELS:
			var m := Models.mesh(CHARM_MODELS[key], CHARM_MODELS[key].replace("-", "_"))
			if m:
				meshes[key] = m
		town = TownGround.new()
		town.setup(mat, meshes["palm"])
		add_child(town)
	_tower_body = _add(null, true)
	_site_wall = _add(null, false)
	_scaffold = _add(null, false)
	_pads = _add(null, false)
	_shadows = Node3D.new()
	add_child(_shadows)
	_make_overlay()
	_make_cursor()


## Désert : la place pavée de la maquette, du pied du socle (R0 + 1 m dans models.py) jusqu'au rebord.
## Des dalles couleur de sable, à peine plus claires que lui, comme sur la maquette (pas de blanc).
## Les dalles sont posées en rangs concentriques, chacune dans sa part d'anneau, avec un joint régulier :
## elles ne se touchent jamais. Aucune dalle sous un bâtiment, un chantier ou une ruine.
const PLAZA_IN := Tower.R0 + 1.05
const PLAZA_R := 9.0

func _paved_square(list: Array) -> ArrayMesh:
	var rects := KingdomMap.Footprints.of(list, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := Geo.begin()
	# La terre battue des joints, percée à l'ouverture des carrières creusées (le sable l'est aussi).
	_plaza_list = list
	# Au marbre (EMB_GOLD), des dalles ivoire aux joints d'or doux.
	var marble := embellish >= EMB_GOLD
	var age := Ages.of(embellish)
	var slab := Geo.col("#efe6d8" if marble else "#ecd9bf" if age > Ages.EARTH else "#dcc4a0")
	var dirt := Geo.col("#d6bc8c" if marble else "#d8bd98")
	var r := PLAZA_R + 0.1
	for k in 96:
		var d0 := Vector2(cos(TAU * k / 96.0), sin(TAU * k / 96.0)) * r
		var d1 := Vector2(cos(TAU * (k + 1) / 96.0), sin(TAU * (k + 1) / 96.0)) * r
		for t in Desert.carve(PackedVector2Array([Vector2.ZERO, d0, d1]), _holes):
			Geo.tri(st, Vector3(t[0].x, 0.02, t[0].y), Vector3(t[1].x, 0.02, t[1].y), Vector3(t[2].x, 0.02, t[2].y), dirt, Vector3.UP)
		var mid := (d0 + d1) * 0.5
		if not _holes.any(func(h: Rect2) -> bool: return h.has_point(mid)):
			Geo.quad(st, Vector3(d0.x, -0.06, d0.y), Vector3(d1.x, -0.06, d1.y), Vector3(d1.x, 0.02, d1.y), Vector3(d0.x, 0.02, d0.y), dirt, Vector3(mid.x, 0, mid.y))
	var joint := 0.07
	var rim_w := 0.42
	var r_rim := PLAZA_R - rim_w * 0.5
	var span := r_rim - rim_w * 0.5 - joint - PLAZA_IN
	var courses := maxi(int(span / 0.62), 1)
	var step := span / courses
	for k in courses:
		var r0 := PLAZA_IN + step * k
		# L'avant-dernier rang prend le métal de l'âge : un cercle de cuivre, de lapis ou d'or autour de la tour.
		var tone := Geo.col(Ages.TILE[age]) if age > Ages.EARTH and k == courses - 2 else slab
		_tile_ring(st, r0, r0 + step - joint, 0.74, joint, 0.06, k * 0.37, tone, rects, rng)
	# Le rebord : de longues pierres un peu plus hautes, dorées à l'âge d'or.
	_tile_ring(st, r_rim - rim_w * 0.5, r_rim + rim_w * 0.5, 1.15, 0.06, 0.09, 0.0, Geo.col(Ages.TILE[age] if marble else "#e6d0b2"), rects, rng)
	return st.commit()


## Un rang de dalles entre les rayons r0 et r1 : des parts d'anneau égales, d'environ `length` de long.
func _tile_ring(st: SurfaceTool, r0: float, r1: float, length: float, joint: float, thick: float,
		shift: float, color: Color, rects: KingdomMap.Footprints, rng: RandomNumberGenerator) -> void:
	var n := maxi(int(TAU * (r0 + r1) * 0.5 / length), 8)
	var da := TAU / n
	for k in n:
		var a0 := shift + k * da
		var a1 := a0 + da
		# Le joint garde la même largeur au bord intérieur et au bord extérieur.
		var c := [
			_polar(r0, a0 + joint * 0.5 / r0), _polar(r0, a1 - joint * 0.5 / r0),
			_polar(r1, a1 - joint * 0.5 / r1), _polar(r1, a0 + joint * 0.5 / r1),
		]
		var tone := color.darkened(rng.randf_range(0.0, 0.09))
		var free := true
		for q: Vector3 in c + [_polar((r0 + r1) * 0.5, (a0 + a1) * 0.5)]:
			if rects.has3(q):
				free = false
		if not free:
			continue
		var up := Vector3(0, thick, 0)
		var mid := _polar(1.0, (a0 + a1) * 0.5)
		Geo.quad(st, c[0] + up, c[1] + up, c[2] + up, c[3] + up, tone, Vector3.UP)
		Geo.quad(st, c[3], c[2], c[2] + up, c[3] + up, tone.darkened(0.12), mid)
		Geo.quad(st, c[1], c[0], c[0] + up, c[1] + up, tone.darkened(0.12), -mid)
		Geo.quad(st, c[0], c[3], c[3] + up, c[0] + up, tone.darkened(0.12), _polar(1.0, a0 - PI * 0.5))
		Geo.quad(st, c[2], c[1], c[1] + up, c[2] + up, tone.darkened(0.12), _polar(1.0, a1 + PI * 0.5))


## L'emprise au sol de chaque bâtiment, chantier ou ruine, élargie de `grow` mètres.
static func _footprints(list: Array, grow: float) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for b: Dictionary in list:
		if b.has("box"):
			var q: Array = b["box"]
			rects.append(Rect2(float(q[0]), float(q[1]), float(q[2]) - float(q[0]), float(q[3]) - float(q[1])).grow(grow))
			continue
		var dm := KingdomMap.dims(b)
		var c := KingdomMap.center_of(b)
		var hx := dm.x * CELL * 0.5 + grow
		var hz := dm.y * CELL * 0.5 + grow
		rects.append(Rect2(c.x - hx, c.z - hz, hx * 2.0, hz * 2.0))
	return rects


## Le décor du désert est refait une fois, à la fin de l'image, quand le sol ou les bâtiments changent.
func _queue_decor() -> void:
	if DESERT and not _decor_queued:
		_decor_queued = true
		_build_decor.call_deferred()


## La colle du sol (TownGround) : refaite quand les bâtiments ou la zone changent. Le décor du désert
## évite aussi ce qu'elle pose.
func _town(list: Array, k: String) -> void:
	if town == null or k == _shown_town:
		return
	# Pendant une pose (un bâtiment soulevé pour être déplacé compris), le sol reste tel quel : sinon les
	# champs pousseraient sur la place libérée. Refait à la fin de la pose.
	if placing_size > 0:
		_town_wait = [list, k]
		return
	_town_wait = []
	_shown_town = k
	var xforms := {}
	for b: Dictionary in list:
		if b["state"] == "built":
			var x0 := _xform(b)
			if VARIETY and variant(b)["mirror"]:
				x0.basis = x0.basis * Basis.from_scale(Vector3(-1, 1, 1))
			xforms[int(b["id"])] = x0
	town.embellish = embellish
	town.rebuild(list, map, island, built_r, xforms)
	_decor_free = _footprints(list, 0.45)
	_decor_free.append_array(town.taken)
	_queue_decor()


## Les flammes de la ville pour Glows : lanternes des rues et braseros des portes du rempart.
func town_lights() -> PackedVector3Array:
	if town == null:
		return PackedVector3Array()
	var out: PackedVector3Array = town.lanterns.duplicate()
	out.append_array(town.rampart.fires)
	return out


func town_doors() -> PackedVector3Array:
	return town.doors if town else PackedVector3Array()


func _build_decor() -> void:
	_decor_queued = false
	if _decor:
		_decor.queue_free()
	_decor = DesertDecor.make(island, map, mat, _palm_feet, _decor_free, grounds, town)
	add_child(_decor)


static func _polar(r: float, a: float) -> Vector3:
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


## Le mur de briques du chantier, monté rang par rang avec l'avancée `site` (0 à 1). On coupe au milieu du
## joint sous le premier rang pas encore posé ; mur fini : pas de coupe (couper au ras des briques du haut
## les zèbre).
func wall_cut(site: float) -> Mesh:
	const ROWS := 13.0      # SITE_ROWS de models.py
	const PITCH := 0.155    # BRICK_H + BRICK_GAP de models.py
	var done := clampf(ceilf(maxf(site, 0.0) * ROWS), 1.0, ROWS)
	if done >= ROWS:
		return _wall_model
	var box := _wall_model.get_aabb()
	return Models.cut(_wall_model, (done * PITCH - 0.01 - box.position.y) / box.size.y)


func _add(mesh: Mesh, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Dessine l'état reçu de l'appli (voir CitySnapshot dans app/src/city/snapshot.ts).
func draw_state(d: Dictionary) -> void:
	# Les embellissements : la ville, le sable des rues, la place et l'âge de la tour sont refaits avec eux.
	var emb := int(d.get("embellish", 0))
	var emb_changed := emb != embellish
	if emb_changed:
		embellish = emb
		_shown_town = ""
		_shown_sand = ""
	# Une autre carte (la première reçue, une nouvelle partie) : le sol prend son aspect tout de suite, sans pousser.
	var same_land := int(d.get("seed", 0)) == map.seed_value and _shown_ground != ""
	var ground_key := "%s:%s:%s" % [d.get("seed", 0), d.get("radius", 5), JSON.stringify(d.get("creek", {}))]
	# Les champs repoussent les dunes : le sol est refait quand le canal s'ouvre.
	var open: bool = embellish >= EMB_CANAL and (d.get("plan", {}) as Dictionary).has("exits")
	if ground_key + str(open) != _shown_ground:
		_shown_ground = ground_key + str(open)
		map.load_from(d)
		if DESERT:
			island.open = Greening.DUNES_BACK if open else 0.0
		# Les carrières d'abord : le sable de la ville se fait une fois, déjà percé.
		_holes = _holes_for(d.get("buildings", []))
		_holes_key = str(_holes)
		_island()
		island_changed.emit()
	if DESERT and _shown_ground + str(embellish) != _shown_plants:
		_shown_plants = _shown_ground + str(embellish)
		_plants()
		_grow(same_land)
	var list: Array = d.get("buildings", [])
	# Sans les étiquettes : elles vont et viennent avec Bâtir, ce n'est pas une raison de tout redessiner. Un chantier
	# avance à chaque minute bloquée, mais son dessin ne change qu'en passant d'un stade au suivant (site_stage).
	var bare: Array = []
	for b: Dictionary in list:
		var c := b.duplicate()
		c.erase("tag")
		if c.has("progress"):
			c["progress"] = site_stage(float(c["progress"]))
		bare.append(c)
	var key := JSON.stringify(bare)
	if key != _shown_buildings:
		_shown_buildings = key
		_buildings(list)
		_town(list, key + ground_key)
		_shadows_all(list)
		rebuilt.emit()
	else:
		_town(list, key + ground_key)
		if emb_changed:
			rebuilt.emit()   # les flammes et les ombres suivent le rempart et les rues de la marche
	if emb_changed and _plaza:
		_plaza.mesh = _paved_square(_plaza_list)
	if sand_mat and key + ground_key != _shown_sand:
		_shown_sand = key + ground_key
		_ground_texture(list)
	var floors := int(d.get("floors", 0)) + 1   # l'étage 0, le socle, est toujours là
	var site = d.get("floorSite", null)
	floor_site = float(site) if site != null else -1.0
	var taller := floors != _shown_floors
	if taller:
		_shown_floors = floors
		_tower(floors)
		_shadows_all(list)
	_dress(taller, same_land)
	if taller:
		tower_changed.emit()
	# L'étage en chantier sera posé d'un coup (la dernière brique) : ses pièces se lisent dès maintenant, sans bloquer.
	if floor_site < 0.0:
		_next_tower = null
	elif _next_tower == null or _next_tower.floors != floors + 1:
		_next_tower = Tower.new(floors + 1)
		_next_here = false
		Models.ask_tower(_next_tower)
	_site_wall.visible = floor_site >= 0.0
	_scaffold.visible = floor_site >= 0.0
	if _wall_model:
		_site_wall.mesh = wall_cut(floor_site)
		_site_wall.scale = Vector3.ONE
	else:
		_site_wall.scale = Vector3(1, maxf(floor_site, 0.03), 1)
	var floor_tag = d.get("floorTag", null)
	var tags_key := "%s|%s|%d" % [JSON.stringify(list), floor_tag, floors]
	if tags_key != _shown_tags:
		_shown_tags = tags_key
		_show_tags(list, floor_tag if floor_tag is String else "")


# --- L'île ---------------------------------------------------------------------------------

func _island() -> void:
	island.radius = island.compute_radius()
	_cols.clear()
	for mi in [_ground, _ground_in, _skirt, _falls, _water]:
		if mi:
			mi.queue_free()
	_ground_in = null
	_skirt = null
	_falls = null
	if _deco:
		_deco.queue_free()
	if DESERT:
		_ground = _add(island.top_mesh(), false)
		var sand: ShaderMaterial = mat.duplicate()
		sand.set_shader_parameter("light_gain", Desert.GAIN)
		sand.set_shader_parameter("night_dim", Desert.NIGHT_DIM)
		sand.set_shader_parameter("ripple", 1.0)
		sand.set_shader_parameter("blue_min", 1.0)
		sand.set_shader_parameter("ripple_dir", DesertDecor.wind())
		_ground.material_override = sand
		_ground_in = _add(island.inner_mesh(_holes), false)
		_ground_in.material_override = sand
		sand_mat = sand
		_shown_sand = ""
		_water = _add(island.water_mesh(bank_points), false)
		_water.material_override = water_mat
		Greening.place(sand, map)
		Greening.paint(sand, look)
		return
	_ground = _add(island.top_mesh(_color_at), false)
	_skirt = _add(island.skirt_mesh(), false)
	_falls = _add(island.fall_mesh(), false)
	var fall_mat := ShaderMaterial.new()
	fall_mat.shader = load("res://shaders/waterfall.gdshader")
	_falls.material_override = fall_mat
	_water = _make_water()
	_deco = Node3D.new()
	add_child(_deco)
	_palms()


## Ce que la marche fait pousser hors des murs : le canal et les champs (Greening), les palmiers, le petit décor.
## Refait quand la marche ou la carte change, jamais quand on bâtit (sauf le petit décor).
func _plants() -> void:
	if _deco:
		_deco.queue_free()
	_deco = Node3D.new()
	add_child(_deco)
	grounds = Greening.Grounds.new(map, island, embellish)
	_palms()
	_deco.add_child(Greening.scene(grounds, mat, water_mat, _palm_feet))
	_queue_decor()


## Le sol glisse vers l'aspect de sa marche : l'herbe gagne du terrain, l'eau monte dans le fleuve ou dans le canal.
## `slow` faux : tout de suite.
const GROW := 3.0

func _grow(slow: bool) -> void:
	if _grow_tw:
		_grow_tw.kill()
	var from := look
	var to := Greening.row(embellish)
	_water.visible = embellish >= EMB_RIVER
	_water.position.y = 0.0
	if not slow or not is_inside_tree():
		look = to
		Greening.paint(sand_mat, look)
		return
	_grow_tw = create_tween().set_parallel()
	_grow_tw.tween_method(func(k: float) -> void:
		look = Greening.blend(from, to, k)
		Greening.paint(sand_mat, look), 0.0, 1.0, GROW).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if from[Greening.BED] > 0.5 and _water.visible:
		_grow_tw.tween_property(_water, "position:y", 0.0, GROW).from(-0.6).set_trans(Tween.TRANS_SINE)
	var ditch: Node3D = _deco.find_child("Eau", true, false)
	if ditch and from[Greening.REACH] < float(Greening.ROWS[EMB_CANAL][Greening.REACH]) - 0.01:
		_grow_tw.tween_property(ditch, "position:y", 0.0, GROW).from(-0.3).set_trans(Tween.TRANS_SINE)


## Une herbe tendre, de la terre battue autour de la tour, plus vert le long du ruisseau.
func _cell_color(i: int, j: int) -> Color:
	var p := KingdomMap.cell_center(i, j)
	var c := Color("#c4c493")
	c = c.lerp(Color("#e2cfa6"), (1.0 - smoothstep(6.5, 10.0, Vector2(p.x, p.z).length())) * 0.55)
	var wave := sin(p.x * 0.11 + 1.3) * sin(p.z * 0.13 - 0.7) * 0.5 + 0.5
	return c.darkened(wave * 0.05)


func _cell_col(i: int, j: int) -> Color:
	var k := Vector2i(i, j)
	if not _cols.has(k):
		_cols[k] = _cell_color(i, j)
	return _cols[k]


func _color_at(p: Vector3) -> Color:
	var u := p.x / CELL
	var v := p.z / CELL
	var i := floori(u)
	var j := floori(v)
	var fu := u - i
	var fv := v - j
	var c := _cell_col(i, j).lerp(_cell_col(i + 1, j), fu).lerp(_cell_col(i, j + 1).lerp(_cell_col(i + 1, j + 1), fu), fv)
	var off := absf(map.river_offset(p))
	var h := KingdomMap.CREEK_HALF
	c = c.lerp(Color("#a9bf68"), (1.0 - smoothstep(h + 0.6, h + 3.5, off)) * 0.8)
	c = c.lerp(Color("#8a9d55"), 1.0 - smoothstep(h + 0.05, h + 0.6, off))
	c.a = 1.0
	return c


## L'eau du ruisseau, coupée net au bord de l'île où la cascade commence.
func _make_water() -> MeshInstance3D:
	var st := Geo.begin()
	var w := KingdomMap.CREEK_HALF
	var down := Vector3(0, -0.12, 0)
	var reach: float = island.radius + 8.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var s := -reach
	bank_points.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 5
	while s <= reach:
		var c := map.river_point(s)
		var n := map.river_normal(s)
		var l := c - n * w + down
		var r := c + n * w + down
		if s > -reach and island.inside((prev_l + prev_r + l + r) * 0.25, -2.0):
			Geo.quad(st, island.clamp_in(prev_l, 0.15), island.clamp_in(l, 0.15), island.clamp_in(r, 0.15),
					island.clamp_in(prev_r, 0.15), Color.WHITE, Vector3.UP)
			if rng.randf() < 0.3:
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				bank_points.append(c + n * side * rng.randf_range(w + 0.6, w + 2.5) + Vector3(0, rng.randf_range(0.3, 1.6), 0))
		prev_l = l
		prev_r = r
		s += 0.5
	var mi := _add(st.commit(), false)
	mi.material_override = water_mat
	return mi


## Ligne du ruisseau sur l'île, pour les lanternes (au désert : le fleuve près de la ville).
func river_points() -> PackedVector3Array:
	var kept := PackedVector3Array()
	for p in map.river_line(island.radius + 8.0):
		if island.inside(p, 2.0):
			kept.append(p)
	return kept


## Désert : des bouquets de palmiers sur les berges du fleuve, et quelques-uns autour de la ville, de plus en plus
## nombreux à chaque marche (Greening) : aucun tant que la terre est morte. Chaque bouquet a son propre tirage : ceux
## qui sont là restent où ils sont quand d'autres poussent. Jamais dans la zone constructible ni dans l'eau.
const BANK_PALMS := [0, 0, 5, 8, 12, 14, 16, 20, 24, 26, 28, 28]
const EDGE_PALMS := [0, 0, 1, 2, 3, 3, 4, 5, 6, 6, 7, 7]

func _desert_palm_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	# Sur les berges, près de la ville d'abord, puis le long du fleuve.
	for k in int(BANK_PALMS[mini(embellish, BANK_PALMS.size() - 1)]):
		rng.seed = map.seed_value + 700 + k
		var s := rng.randf_range(-45.0, 45.0) if k % 4 < 3 else rng.randf_range(-120.0, 120.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var c: Vector3 = map.river_point(s)
		_palm_group(spots, rng, c + map.river_normal(s) * side * (island.river_half(c) + rng.randf_range(2.0, 5.0)))
	# Autour de la ville, sur les côtés : pas droit devant la vue d'accueil (ils cacheraient la ville), et derrière,
	# les berges suffisent. Au-delà du canal et des champs quand ils sont là.
	var front := Vector3(sin(HOME_YAW), 0, cos(HOME_YAW))
	var edge: float = maxf(grounds.edge(), island.radius)
	for k in int(EDGE_PALMS[mini(embellish, EDGE_PALMS.size() - 1)]):
		rng.seed = map.seed_value + 900 + k
		for turn in 12:
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			var far := rng.randf_range(0.8, 4.0)
			if absf(dir.dot(front)) <= 0.6 and not grounds.near_exit(a, edge + far, 3.0):
				_palm_group(spots, rng, dir * (edge + far))
				break
	return spots


static func _palm_group(spots: Array[Vector3], rng: RandomNumberGenerator, at: Vector3) -> void:
	for m in rng.randi_range(2, 3):
		spots.append(at + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8)))


## Des palmiers au bord de l'île, hors de la zone constructible et loin de l'eau.
func _palms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 7
	var xf: Array[Transform3D] = []
	var wanted: int = 9 + int(island.radius / 6.0)
	var desert_spots: Array[Vector3] = _desert_palm_spots() if DESERT else []
	if DESERT:
		wanted = desert_spots.size()
	for k in (desert_spots.size() if DESERT else 120):
		var p: Vector3
		if DESERT:
			p = desert_spots[k]
		else:
			var a := rng.randf() * TAU
			p = island.center + Vector3(cos(a), 0, sin(a)) * (island.edge(a) - rng.randf_range(0.9, 1.7))
		var c := KingdomMap.origin_for(p, 1)
		if map.in_zone(c.x, c.y):
			continue
		var water: float = island.river_half(p) + 1.0 if DESERT else KingdomMap.CREEK_HALF + 1.2
		if absf(map.river_offset(p)) < water or (DESERT and grounds.taken(p, 0.9)):
			continue
		var crowded := false
		for o: Transform3D in xf:
			crowded = crowded or o.origin.distance_to(p) < (1.3 if DESERT else 4.5)
		if crowded:
			continue
		if DESERT:
			p.y = island.height(p)
		var s := rng.randf_range(1.0, 1.35) if DESERT else rng.randf_range(0.65, 0.9)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
		if xf.size() >= wanted:
			break
	_palm_feet.clear()
	for o: Transform3D in xf:
		_palm_feet.append(o.origin)
	if xf.is_empty():
		return
	var palms := _multi(meshes["palm"], xf)
	palms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	palms.reparent(_deco)
	var entries := []
	for p in xf:
		var s := p.basis.get_scale().y
		# Près de la ville, la palme fait sa vraie ombre (SunMap) ; au loin, une tache floue.
		if DESERT and Vector2(p.origin.x, p.origin.z).length() < SunMap.reach(map) * 0.92:
			entries.append(Shadows.entry(p.origin, Vector2(0.9, 0.9) * s, 0.0, 0.0, 1.0, 0.5))
			continue
		entries.append(Shadows.entry(p.origin, Vector2(2.6, 2.6) * s, 0.0, 2.7 * s, 1.0, 0.5, true))
	_deco.add_child(Shadows.make_multimesh(entries, Shadows.make_material(false)))


# --- Bâtiments -----------------------------------------------------------------------------

## Quelle forme pour quel bâtiment. Les modèles manquants (villa, carrière, palais) prennent
## en attendant des formes de l'ancien jeu.
static func mesh_key(type: String, id: int) -> String:
	match type:
		"house":
			return "house_white" if (id * 7919) % 100 < 30 else "house"
		"sawmill":
			return "farm"
		"brickworks":
			return "kiln"
		"brickHouse":
			return "house_tall"
		"villa":
			return "warehouse"
		"quarry":
			return "mine"
		"palace":
			return "temple"
		"garden", "market", "fountain", "statue":
			return type
	return "house"


## Le marché, la fontaine et la statue : ils ne logent ni ne produisent rien, ils font évoluer les maisons d'à côté.
const CHARM_MODELS := {"market": "logis-marche", "fountain": "logis-fontaine", "statue": "logis-statue"}
## Leur échafaudage, en mètres (x, z du modèle) ; où se pose leur dernière brique (x, z) ; et ce qui reste debout
## d'une ruine : les comptoirs du marché, le bassin de la fontaine, le socle de la statue.
const CHARM_CAGE := {"market": Vector2(4.1, 1.9), "fountain": Vector2(2.9, 2.9), "statue": Vector2(2.1, 2.1)}
const CHARM_LAY := {"market": Vector2(0, 0.35), "fountain": Vector2(0, 1.2), "statue": Vector2(0, 0.62)}
const CHARM_STUMP := {"market": 0.5, "fountain": 0.72, "statue": 1.35}


## Les niveaux d'atelier (Steven, 14 décembre) : un atelier amélioré change de modèle, comme la maison devient maison de
## brique. Niveau 2, la brique monte du sol ; niveau 3 et les suivants, la pierre ivoire (tools/blender/evolutions.py,
## docs/da-batiments.md). Le niveau 1 garde le modèle de la famille. La cour, la lame et la grue ne changent pas.
const LEVEL_MODELS := {"sawmill": "famille-scierie", "brickworks": "famille-briqueterie", "quarry": "famille-carriere"}

## Le rang du modèle d'un atelier : 1, 2 ou 3 (« lvl », que l'appli envoie quand il dépasse 1).
static func level_step(b: Dictionary) -> int:
	return clampi(int(b.get("lvl", 1)), 1, 3) if LEVEL_MODELS.has(b["type"]) else 1


## Le modèle du niveau d'un atelier, ou `base` au niveau 1 et s'il manque. La carrière a deux nœuds : fosse, d'un
## seul tenant (en chantier, abîmée), et fosse_fixe, sans ce que le jeu anime (_add_crane).
func _level_mesh(b: Dictionary, base: Mesh, node := "") -> Mesh:
	if Homes.is_home(b):
		return Homes.mesh(b)
	var step := level_step(b)
	if step < 2:
		return base
	var file := "%s-%d" % [LEVEL_MODELS[b["type"]], step]
	if node == "":
		node = "fosse" if b["type"] == "quarry" else file.replace("-", "_")
	var m := Models.mesh(file, node)
	return m if m else base


## Le haut de la cheminée de chaque four, pour sa fumée (Fx.set_kilns y ajoute la hauteur du four du niveau 1).
## `kilns` reste au sol : c'est de là que partent sa lueur et sa lumière.
func kiln_tops() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in kilns:
		out.append(k + Vector3(0, float(_kiln_rise.get(k, 0.0)), 0))
	return out


## Ce qui distingue une maison de sa voisine : le jeu choisit, selon son id (Steven, 14 décembre). Retournée en
## miroir (la cour, la chambre du toit passent de l'autre côté), un peu plus haute, une nuance d'argile, et l'un
## des modèles de son type (ALTS). Rien pour les ateliers. Les captures de comparaison l'éteignent (VARIETY).
static var VARIETY := true
var _mirrors := {}

## Les variantes cuites dans Blender (tools/blender/famille_variantes.py), par type : le modèle 0 est celui de la famille.
const ALTS := {
	"house": ["famille-maison-b", "famille-maison-c"],
	"brickHouse": ["famille-maison-brique-b"],
	"villa": ["famille-villa-b"],
	"palace": ["famille-palais-b", "famille-palais-c"],
	"garden": ["famille-jardin-palmeraie", "famille-jardin-bassin", "famille-jardin-verger"],
}
var _alts := {}

static func variant(b: Dictionary) -> Dictionary:
	var id := int(b["id"])
	var type := String(b["type"])
	var none := {"mirror": false, "tall": 1.0, "tone": 0.0, "model": 0}
	if not VARIETY or not ALTS.has(type):
		return none
	var h := posmod(id * 2654435761, 1000)
	var n: int = (ALTS[type] as Array).size() + 1
	var model := int(b["v"]) if b.has("v") else (h / 3) % n
	if type == "garden":
		none["model"] = model
		return none
	var talls := [1.0, 1.0, 1.05]
	var tone := (((h / 31) % 5) + 0.5) / 5.0 if (h / 31) % 5 > 0 else 0.0
	return {"mirror": (int(b["m"]) == 1) if b.has("m") else h % 2 == 1, "tall": talls[(h / 7) % talls.size()], "tone": tone, "model": model}


func _alt_mesh(b: Dictionary, base: Mesh) -> Mesh:
	var type := String(b["type"])
	if not _alts.has(type):
		_alts[type] = []
		for f: String in ALTS.get(type, []):
			var m := Models.mesh(f, f.replace("-", "_"))
			(_alts[type] as Array).append(m)
	var k := int(variant(b)["model"])
	if k > 0 and k <= (_alts[type] as Array).size() and _alts[type][k - 1] != null:
		return _alts[type][k - 1]
	return base


func _mirrored(m: Mesh) -> Mesh:
	var id := m.get_instance_id()
	if _mirrors.has(id):
		return _mirrors[id]
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			v[k].x = -v[k].x
		a[Mesh.ARRAY_VERTEX] = v
		if a[Mesh.ARRAY_NORMAL] != null:
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for k in n.size():
				n[k].x = -n[k].x
			a[Mesh.ARRAY_NORMAL] = n
		if a[Mesh.ARRAY_TANGENT] != null:
			var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			for k in range(0, t.size(), 4):
				t[k] = -t[k]
				t[k + 3] = -t[k + 3]
			a[Mesh.ARRAY_TANGENT] = t
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		else:
			idx.resize(v.size())
			for k in v.size():
				idx[k] = k
		for k in range(0, idx.size() - 2, 3):
			var w := idx[k + 1]
			idx[k + 1] = idx[k + 2]
			idx[k + 2] = w
		a[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, m.surface_get_material(s))
	for key in m.get_meta_list():
		out.set_meta(key, m.get_meta(key))
	_mirrors[id] = out
	return out


func _xform(b: Dictionary) -> Transform3D:
	if Homes.is_home(b):
		return KingdomMap.frame_of(b)   # au milieu de sa parcelle, la rue devant
	var id := int(b["id"])
	var pos := _core(b)
	var key := mesh_key(b["type"], id)
	var rot := 0.0
	var s := 1.0
	var tall := 1.0
	match key:
		"house", "house_white", "house_tall":
			rot = TownGround.door_rot(b)
			s = 0.94 + ((id * 31) % 10) * 0.012
			# La maison du désert de Meshy est trapue (1 m de haut pour 2,2 m de long, cour comprise) :
			# rehaussée, elle a le volume des maisons de la maquette à côté de la tour.
			if key != "house_tall" and meshes[key].has_meta("model"):
				tall = 1.0 if ResourceLoader.exists("res://models/famille-maison.glb") else 1.45
		"kiln", "farm":
			rot = _work_rot(b)
		"warehouse", "temple", "garden", "market", "fountain", "statue":
			rot = TownGround.door_rot(b)
		"mine":
			if _pit:
				rot = _pit_turn(b)
			else:
				s = 1.8   # la mine de l'ancien jeu faisait une case : la carrière en fait deux
	s *= KingdomMap.fit_of(b)
	tall *= float(variant(b)["tall"])
	if b.has("pol"):
		if not (key == "mine" and _pit):
			rot = float(b["pol"][2])
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(s, s * tall, s)), pos)


## Un atelier se montre toujours de face à la caméra d'accueil (vers +z ou +x) : la scierie en travers de son lot,
## sa cour à côté d'elle ; la briqueterie ouverte sur sa cour quand celle-ci est devant.
static func _work_rot(b: Dictionary) -> float:
	var dm := KingdomMap.dims(b)
	if b["type"] == "brickworks" and dm.x != dm.y:
		var core := _core(b)
		var d := _yard(b).get_center() - Vector2(core.x, core.z)
		if d.x > 0.1:
			return PI * 0.5
		if d.y > 0.1:
			return 0.0
	return 0.0 if dm.x >= dm.y else PI * 0.5


## Ce qui entoure un atelier de la famille (tools/blender/famille.py, cours() et carriere()), [modèle, transformée] :
## le tas de grumes de la scierie, du côté de la caméra (le scieur est de l'autre), la cour de chacun, et le mur
## en équerre de la carrière, au fond et à gauche de tout son lot vu de l'accueil : jamais devant la fosse.
func _around(b: Dictionary) -> Array:
	var out := []
	var r := _yard(b)
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var xf := _xform(b)
	var built: bool = b["state"] == "built"
	var planned := b.has("yard")
	var yb := Basis(Vector3.UP, float(b["yard"][2])) if planned else Basis()
	var put := func(node: String, at: Transform3D) -> void:
		var m := Models.mesh("famille-cours", node)
		if m:
			out.append([m, at])
	match String(b["type"]):
		"sawmill":
			if built:
				var side := 1.0 if xf.basis.z.z > 0.5 else -1.0
				put.call("tas_grumes", xf * Transform3D(Basis(), Vector3(0.93 * side, 0, 0.3)))
				if r.size != Vector2.ZERO:
					put.call("cour_scierie", Transform3D(yb if planned else xf.basis, c))
		"brickworks":
			if built and r.size != Vector2.ZERO:
				put.call("cour_briqueterie", Transform3D(yb, c))
		"quarry":
			if built and r.size != Vector2.ZERO:
				if planned:
					put.call("cour_carriere", Transform3D(yb * Basis(Vector3.UP, -PI * 0.5), c))
				else:
					put.call("cour_carriere", Transform3D(Basis() if r.size.x >= r.size.y else Basis(Vector3.UP, -PI * 0.5), c))
			var dm := KingdomMap.dims(b)
			if _is_pit(b) and mini(dm.x, dm.y) == 2 and maxi(dm.x, dm.y) == 3 and not b.has("pol"):
				var wall := Models.mesh("famille-carriere", "mur_x" if dm.x > dm.y else "mur_z")
				# Aux murs du chantier, il n'est encore qu'à mi-hauteur.
				var up := WALLS_CUT if not built and site_stage(float(b.get("progress", 0.0))) == 1 else 1.0
				if wall and hurt_level(b) > 0:
					wall = Models.hurt(wall, 1)
				if wall:
					out.append([wall, Transform3D(Basis.from_scale(Vector3(1, up, 1)), KingdomMap.center_of(b))])
	return out


## Le cœur d'un bâtiment, où va son modèle : le carré de côté min(w, d) de son emprise. Quand elle est
## plus longue que large (une scierie 2 × 1, une carrière 3 × 2), au bout le plus proche de la tour ;
## le reste est sa cour (_yard). Ne dépend que de la case : le fantôme de la pose tombe au même endroit.
static func _core(b: Dictionary) -> Vector3:
	if Homes.is_home(b):
		return KingdomMap.frame_of(b) * (Homes.of(b)["mid"] as Vector3)   # ses murs, sans sa cour
	if b.has("pol"):
		return Vector3(float(b["pol"][0]), 0, float(b["pol"][1]))
	var dm := KingdomMap.dims(b)
	var side := mini(dm.x, dm.y)
	var i := int(b["i"])
	var j := int(b["j"])
	var near := KingdomMap.footprint_center(i, j, side, side)
	var far := KingdomMap.footprint_center(i + dm.x - side, j + dm.y - side, side, side)
	return near if Vector2(near.x, near.z).length() <= Vector2(far.x, far.z).length() else far


## La cour d'un bâtiment plus long que large : ce que son cœur laisse de l'emprise, en mètres (x, z).
## Vide pour un bâtiment carré.
static func _yard(b: Dictionary) -> Rect2:
	if b.has("pol"):
		if not b.has("yard"):
			return Rect2()
		var y: Array = b["yard"]
		var ys := Vector2(float(y[3]), float(y[4]))
		return Rect2(Vector2(float(y[0]), float(y[1])) - ys * 0.5, ys)
	var dm := KingdomMap.dims(b)
	var side := mini(dm.x, dm.y)
	if dm.x == dm.y:
		return Rect2()
	var lot := KingdomMap.center_of(b)
	var core := _core(b)
	var size := Vector2((dm.x - side) * CELL, dm.y * CELL) if dm.x > side else Vector2(dm.x * CELL, (dm.y - side) * CELL)
	# La cour est de l'autre côté du centre de l'emprise que le cœur.
	var mid: Vector2
	if dm.x > side:
		mid = Vector2(lot.x + (lot.x - core.x) * float(side) / float(dm.x - side), lot.z)
	else:
		mid = Vector2(lot.x, lot.z + (lot.z - core.z) * float(side) / float(dm.y - side))
	return Rect2(mid - size * 0.5, size)


## La carrière creusée (tools/blender/carriere.py) : une fosse en gradins sous le sable, ouverte de
## PIT_HALF autour du centre de son cœur (OPEN), PIT_STEPS gradins de PIT_STEP_H de haut et PIT_LEDGE de large.
## Le sable y est troué (Desert.inner_mesh). Chantier : creusée dès la deuxième étape (les murs).
const PIT_HALF := 2.2
const PIT_STEP_H := 0.6
const PIT_LEDGE := 0.45
const PIT_STEPS := 3

func _is_pit(b: Dictionary) -> bool:
	if not _pit or b["type"] != "quarry":
		return false
	# Une carrière qui prend un niveau est déjà creusée : sa fosse reste ouverte pendant tout son chantier.
	return b["state"] == "built" or (b["state"] == "site" and (level_step(b) > 1 or site_stage(float(b.get("progress", 0.0))) >= 1))


## La fosse tourne sa grue (+X du modèle) vers la cour, où s'empilent les blocs qu'elle sort.
static func _pit_turn(b: Dictionary) -> float:
	var yard := _yard(b)
	if yard.size == Vector2.ZERO:
		return 0.0
	var core := _core(b)
	var d := yard.get_center() - Vector2(core.x, core.z)
	return atan2(-d.y, d.x)


## La hauteur du fond de la fosse de `b` sous le point p (monde) : 0 hors de l'ouverture, puis ses gradins.
func _pit_floor(b: Dictionary, p: Vector3) -> float:
	if not _is_pit(b):
		return 0.0
	var q := (p - _core(b)).rotated(Vector3.UP, -_pit_turn(b)) if b.has("pol") else p - _core(b)
	var m := maxf(absf(q.x), absf(q.z))
	if m >= PIT_HALF:
		return 0.0
	return -clampi(int((PIT_HALF + 0.02 - m) / PIT_LEDGE) + 1, 1, PIT_STEPS) * PIT_STEP_H


## L'ouverture des carrières creusées de `list`, en x, z.
func _holes_for(list: Array) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	for b: Dictionary in list:
		if _is_pit(b):
			var c := _core(b)
			if b.has("pol"):
				var turn := Basis(Vector3.UP, _pit_turn(b))
				var poly := PackedVector2Array()
				var box := Rect2(Vector2(c.x, c.z), Vector2.ZERO)
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var v := c + turn * Vector3(q.x * PIT_HALF, 0, q.y * PIT_HALF)
					poly.append(Vector2(v.x, v.z))
					box = box.expand(Vector2(v.x, v.z))
				Desert.cuts[box] = poly
				holes.append(box)
				continue
			holes.append(Rect2(c.x - PIT_HALF, c.z - PIT_HALF, PIT_HALF * 2.0, PIT_HALF * 2.0))
	return holes


## Perce le sable de la ville aux carrières creusées ; ne refait le sable que si les ouvertures changent.
func _set_holes(list: Array) -> void:
	var holes := _holes_for(list)
	var key := str(holes)
	if key == _holes_key:
		return
	_holes_key = key
	_holes = holes
	if _ground_in:
		_ground_in.mesh = island.inner_mesh(_holes)


## Ce qu'il y a dans la cour, selon le bâtiment : des grumes et des planches à la scierie, des briques
## qui sèchent en rangs à la briqueterie, des blocs de marbre à la carrière. Sur un sol de terre battue.
## Couleurs éteintes le 8 décembre (Steven : trop saturées) : bois et briques à la saturation des murs de
## terre, voir tools/harmonize_texture.py pour les textures des modèles.
func _yard_props(st: SurfaceTool, b: Dictionary) -> bool:
	var r := _yard(b)
	if r.size == Vector2.ZERO:
		return false
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var along_x := r.size.x >= r.size.y   # les rangs suivent le grand côté de la cour
	var long := maxf(r.size.x, r.size.y)
	var short := minf(r.size.x, r.size.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b["i"]) * 7349 + int(b["j"]) * 131
	Geo.box(st, c + Vector3(0, 0.02, 0), Vector3(r.size.x * 0.86, 0.05, r.size.y * 0.86), Geo.col("#d9c49e"), 0.25)
	var ax := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var cx := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var turn := 0.0 if along_x else PI * 0.5
	match String(b["type"]):
		"sawmill" when _saw:
			# Les grumes de la scierie de la maquette sont au pied de sa lame : la cour garde ce qui en sort,
			# deux piles de planches, trois côte à côte par rang.
			for pile in 2:
				var at := c + ax * (pile - 0.5) * long * 0.42 + cx * (0.08 if pile else -0.08) * short
				for layer in 3 - pile:
					for k in 3:
						var plank := Geo.col("#bb9d7c").darkened(rng.randf_range(0.0, 0.1))
						var o := ax * (k - 1) * 0.25 + Vector3(0, 0.03 + layer * 0.06, 0)
						Geo.box(st, at + o, Vector3(0.22, 0.05, 1.2), plank, 0.01, turn + rng.randf_range(-0.04, 0.04))
		"sawmill":
			# Deux piles de grumes en pyramide, et une pile de planches.
			for pile in 2:
				var at := c + cx * (pile - 0.5) * short * 0.42 + ax * -long * 0.12
				var rows := 3 - pile
				for row in rows:
					for k in rows - row:
						var o := cx * ((k - (rows - row - 1) * 0.5) * 0.27) + Vector3(0, 0.13 + row * 0.22, 0)
						var bark := Geo.col("#8d6f56").darkened(rng.randf_range(0.0, 0.12))
						Geo.box(st, at + o, Vector3(1.4, 0.24, 0.24) if along_x else Vector3(0.24, 0.24, 1.4), bark, 0.09, 0.0, Geo.col("#cfb28f"))
			var planks := c + ax * long * 0.3
			for k in 4:
				Geo.box(st, planks + Vector3(0, 0.05 + k * 0.09, 0), Vector3(0.5, 0.07, 1.1), Geo.col("#bb9d7c"), 0.02, turn + 0.06 * k)
		"brickworks":
			# Des briques crues qui sèchent en rangs, et une pile de briques cuites.
			for row in 3:
				for k in 5:
					var o := cx * ((row - 1) * 0.5) + ax * ((k - 2) * 0.32 - long * 0.08)
					var brick := Geo.col("#b18269" if (row + k) % 3 else "#a2725b").darkened(rng.randf_range(0.0, 0.08))
					Geo.box(st, c + o + Vector3(0, 0.08, 0), Vector3(0.22, 0.14, 0.12) if along_x else Vector3(0.12, 0.14, 0.22), brick, 0.02)
			var pile := c + ax * long * 0.33
			for k in 3:
				Geo.box(st, pile + Vector3(0, 0.12 + k * 0.2, 0), Vector3(0.62 - k * 0.08, 0.2, 0.46), Geo.col("#9e6f59" if k % 2 else "#ae7d66"), 0.03, turn + 0.08 * k)
		"quarry":
			# Des blocs de marbre ivoire empilés, quelques-uns posés à côté.
			var marble := [Geo.col("#ece4d4"), Geo.col("#e2d8c4"), Geo.col("#f2ece0")]
			for k in 5:
				var o := ax * rng.randf_range(-0.32, 0.32) * long + cx * rng.randf_range(-0.3, 0.3) * short
				var sz := Vector3(rng.randf_range(0.5, 0.8), rng.randf_range(0.4, 0.6), rng.randf_range(0.45, 0.7))
				Geo.box(st, c + o + Vector3(0, sz.y * 0.5, 0), sz, marble[k % 3], 0.05, rng.randf() * 0.4)
			var stack := c + ax * -long * 0.12
			Geo.box(st, stack + Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.8), marble[0], 0.05, 0.1)
			Geo.box(st, stack + Vector3(0.1, 0.85, 0.05), Vector3(0.7, 0.5, 0.6), marble[2], 0.05, -0.15)
	return true


## La lame ronde de la scierie, dans le plan xy, l'axe sur z : des dents toutes pareilles, nettes, le dos
## en pente douce et la face droite, dans le sens où elle tourne. Acier gris clair, la tranche plus sombre.
static func _blade_mesh() -> ArrayMesh:
	var st := Geo.begin()
	var half := 0.016
	var steel := Geo.col("#e6e4de")
	var edge := Geo.col("#b9b6ae")
	var rim: Array[Vector2] = []
	for k in SAW_TEETH:
		var a := TAU * k / SAW_TEETH
		var step := TAU / SAW_TEETH
		rim.append(Vector2(cos(a), sin(a)) * SAW_RADIUS * 0.9)
		rim.append(Vector2(cos(a + step * 0.78), sin(a + step * 0.78)) * SAW_RADIUS)
	var front := Vector3(0, 0, half)
	var back := Vector3(0, 0, -half)
	for k in rim.size():
		var p := rim[k]
		var q := rim[(k + 1) % rim.size()]
		var p3 := Vector3(p.x, p.y, 0)
		var q3 := Vector3(q.x, q.y, 0)
		Geo.tri(st, front, p3 + front, q3 + front, steel, Vector3.BACK)
		Geo.tri(st, back, p3 + back, q3 + back, steel, Vector3.FORWARD)
		# La tranche : sa normale pointe hors du disque (le contour tourne dans le sens direct).
		var out := Vector3(q.y - p.y, p.x - q.x, 0)
		Geo.quad(st, p3 + front, q3 + front, q3 + back, p3 + back, edge, out)
	return st.commit()


## Pose la flèche, la corde et le bloc d'une carrière de transformée xf (ils bougent dans _move_cranes).
func _add_crane(xf: Transform3D, id: int) -> void:
	var c := {"xf": xf, "phase": fposmod(id * 7.3, 1.0)}
	for n in ["grue_fleche", "grue_corde", "grue_bloc"]:
		var mi := MeshInstance3D.new()
		mi.mesh = _crane[n]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = xf
		add_child(mi)
		_groups.append(mi)
		c[n] = mi
	_cranes.append(c)


## Une image des grues : où en est chacune dans son tour (CRANE_STEPS), d'où l'angle de la flèche et la
## hauteur du bloc ; la corde s'étire de la poulie au crochet.
func _move_cranes(delta: float) -> void:
	var goal := 0.0 if _city_night() else 1.0
	_crane_speed = move_toward(_crane_speed, goal, delta * 0.5)
	_crane_t += delta * _crane_speed
	var total := 0.0
	for st: Array in CRANE_STEPS:
		total += float(st[0])
	for c in _cranes:
		var u := fposmod(_crane_t + float(c["phase"]) * total, total)
		var turn := 0.0
		var high := 0.0
		for st: Array in CRANE_STEPS:
			if u <= float(st[0]):
				var e := smoothstep(0.0, 1.0, u / float(st[0]))
				turn = lerpf(float(st[1]), float(st[2]), e) * CRANE_SWING
				high = lerpf(float(st[3]), float(st[4]), e)
				break
			u -= float(st[0])
		var dy := lerpf(CRANE_FLOOR, CRANE_CARRY, high) - CRANE_BLOCK
		var rot := Basis(Vector3.UP, turn)
		var slew := Transform3D(rot, CRANE_MAST - rot * CRANE_MAST)
		var k := (CRANE_ROPE_TOP - CRANE_HOOK - dy) / (CRANE_ROPE_TOP - CRANE_HOOK)
		var stretch := Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3(0, CRANE_ROPE_TOP * (1.0 - k), 0))
		var xf: Transform3D = c["xf"]
		(c["grue_fleche"] as Node3D).transform = xf * slew
		(c["grue_corde"] as Node3D).transform = xf * slew * stretch
		(c["grue_bloc"] as Node3D).transform = xf * slew * Transform3D(Basis(), Vector3(0, dy, 0))


## Les lames posées, pour le scieur (Crew) : « rest », la transformée au repos (centre, axe de la lame sur
## z, son plan sur x et y), et « spins », si elle tourne (scierie pas abîmée).
func saws() -> Array[Dictionary]:
	return _blades


## Pose une lame sur la scierie de transformée xf ; elle tourne si la scierie travaille (pas abîmée).
func _add_blade(xf: Transform3D, spins: bool, id: int) -> void:
	var z := SAW_AXIS.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var rest := xf * Transform3D(Basis(x, Vector3.UP, z), SAW_CENTER)
	var mi := _add(_blade, false)
	mi.transform = rest
	_groups.append(mi)
	_blades.append({"node": mi, "rest": rest, "spins": spins, "phase": fposmod(id * 0.618, 1.0) * TAU, "id": id})


## L'atelier tout neuf se met au travail : sa scie tourne, son four fume (à la charge de Finish de prévenir Fx et Crew).
func wake() -> void:
	for bl in _blades:
		if bl["id"] == asleep:
			bl["spins"] = true
	kilns.append_array(_late_kiln)
	_late_kiln.clear()
	asleep = -1


## Là où se pose la dernière brique : le haut du toit, et la place qu'il y a là-haut, en mètres ({"at", "room"}) :
## un toit plat porte un maçon, pas un hangar. Le palais : le coin de sa terrasse devant le dôme, côté accueil.
## La carrière : sa pile de marbre.
func roof(b: Dictionary) -> Dictionary:
	if _is_pit(b):
		return {"at": _pile(b), "room": 0.0}
	var xf := _xform(b)
	if Homes.is_home(b):
		var h := Homes.of(b)
		return {"at": xf * (h["lay"] as Vector3), "room": float(h["room"])}
	var m: Mesh = _level_mesh(b, meshes[mesh_key(b["type"], int(b["id"]))])
	if CHARM_LAY.has(b["type"]):
		var lay: Vector2 = CHARM_LAY[b["type"]]
		return {"at": xf * Vector3(lay.x, Models.height_at(m, lay), lay.y), "room": 0.0}
	if b["type"] == "palace":
		var half := m.get_aabb().size.x * 0.5 * xf.basis.x.length()
		var corner := xf.origin + Vector3(half, 0, half) * 0.56
		var local := xf.affine_inverse() * corner
		return {"at": xf * Vector3(local.x, Models.height_at(m, Vector2(local.x, local.z)), local.z), "room": 1.1}
	var r := Models.roof(m)
	return {"at": xf * (r["at"] as Vector3), "room": float(r["room"])}


## Où les maçons plantent leur palme : au bord du toit, à droite vu de l'accueil (le maçon reste visible à côté), ou
## dans la cour de la briqueterie, sur ses briques cuites : pas sur un four qui fume.
func palm_spot(b: Dictionary) -> Vector3:
	if b["type"] == "brickworks":
		return _pile(b)
	if CHARM_LAY.has(b["type"]):
		# Ni toit ni terrasse : elle se plante au pied, au coin qui regarde l'accueil.
		var f := KingdomMap.frame_of(b)
		var half := KingdomMap.half_of(b) * 0.86
		return f * Vector3(half.x if f.basis.x.dot(Vector3(cos(HOME_YAW), 0, -sin(HOME_YAW))) > 0.0 else -half.x, 0, half.y)
	var r := roof(b)
	var right := Vector3(cos(HOME_YAW), 0, -sin(HOME_YAW))
	return (r["at"] as Vector3) + right * minf(float(r["room"]) * 0.42, 0.6) - Vector3(0, 0.1, 0)


## Le haut de la pile d'une cour : le marbre de la carrière, les briques cuites de la briqueterie (_yard_props).
func _pile(b: Dictionary) -> Vector3:
	var r := _yard(b)
	var along := Vector3(r.size.x, 0, 0) if r.size.x >= r.size.y else Vector3(0, 0, r.size.y)
	if b.has("yard"):
		along = Basis(Vector3.UP, float(b["yard"][2])) * along
	var pit := _is_pit(b)
	return Vector3(r.get_center().x, 1.1 if pit else 0.62, r.get_center().y) + along * (-0.12 if pit else 0.33)


func _add_palm(b: Dictionary) -> void:
	if _palm_branch == null:
		_palm_branch = Finish.palm_mesh()
	var mi := _add(_palm_branch, false)
	mi.position = palm_spot(b)
	mi.rotation.y = int(b["id"]) * 1.7
	_groups.append(mi)
	palms[int(b["id"])] = mi

var _palm_branch: Mesh


## paints : la peinture de chaque instance (INSTANCE_CUSTOM.y, TownGround.paint_value), 0 par défaut.
func _multi(mesh: Mesh, xforms: Array[Transform3D], paints: Array = [], tones: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for n in xforms.size():
		mm.set_instance_transform(n, xforms[n])
		mm.set_instance_color(n, Color.WHITE)
		mm.set_instance_custom_data(n, Color(fposmod(n * 0.618, 1.0), float(paints[n]) if n < paints.size() else 0.0, float(tones[n]) if n < tones.size() else 0.0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = null if Models.is_model(mesh) else mat
	add_child(mmi)
	return mmi


var _all: Array = []   ## les bâtiments montrés (building_in)

func _buildings(list: Array) -> void:
	_all = list
	for g in _groups:
		g.queue_free()
	_groups.clear()
	_cages.clear()
	_blades.clear()   # leurs nœuds sont dans _groups
	_cranes.clear()
	kilns.clear()
	_kiln_rise.clear()
	hurt.clear()
	centers.clear()
	tops.clear()
	palms.clear()      # leurs nœuds sont dans _groups
	_late_kiln.clear()
	solo_node = null
	built_r = 0.0
	var homes: Array = []   ## les maisons debout et intactes, fondues par coin de ville (_draw_homes)
	var lists := {}
	var pads := Geo.begin()
	var any_pad := false
	var ruins: Array = []
	for b: Dictionary in list:
		var xf := _xform(b)
		centers[int(b["id"])] = xf.origin
		var dm := KingdomMap.dims(b)
		var lot := KingdomMap.center_of(b)
		var pad_turn := 0.0
		if b.has("pol"):
			lot = xf.origin
			pad_turn = float(b["pol"][2])
			built_r = maxf(built_r, Vector2(lot.x, lot.z).length() + mini(dm.x, dm.y) * CELL * 0.5 * KingdomMap.fit_of(b))
		else:
			built_r = maxf(built_r, Vector2(lot.x, lot.z).length() + maxi(dm.x, dm.y) * CELL * 0.5)
		if Homes.is_home(b):
			centers[int(b["id"])] = _core(b)
			if b["state"] == "built" and hurt_level(b) == 0 and int(b["id"]) != solo:
				tops[int(b["id"])] = float(Homes.of(b)["top"])
				homes.append([b, xf])
				if b.get("palm", false):
					_add_palm(b)
				continue
		# Un atelier amélioré a le modèle de son niveau, debout comme en chantier : améliorer le remet en chantier.
		var model: Mesh = _level_mesh(b, meshes[mesh_key(b["type"], int(b["id"]))])
		tops[int(b["id"])] = model.get_aabb().end.y * xf.basis.get_scale().y
		match b["state"]:
			"ruin":
				ruins.append(b)
				if CHARM_STUMP.has(b["type"]) or Homes.is_home(b):
					_rubble_at(pads, b, 4)
					any_pad = true
				continue
			"site":
				# Le chantier passe par trois étapes, sur un carré de terre battue, dans son échafaudage :
				# les fondations, les murs (le modèle coupé sous le toit), puis le toit.
				var stage := site_stage(float(b.get("progress", 0.0)))
				var full_h := model.get_aabb().end.y * xf.basis.get_scale().y
				if model.has_meta("family") and model.get_meta("family").has("roof"):
					full_h = float(model.get_meta("family")["roof"])
				# La terre battue couvre toute l'emprise ; fondations et échafaudage, le cœur où ira le modèle.
				var w := mini(dm.x, dm.y) * CELL * KingdomMap.fit_of(b)
				var cage_size := cage_of(b)
				# La fosse est creusée dès les murs : la terre battue n'est plus que dans la cour.
				var dug := _is_pit(b)
				if dug:
					var yard := _yard(b)
					Geo.box(pads, Vector3(yard.get_center().x, 0.02, yard.get_center().y), Vector3(yard.size.x * 0.86, 0.05, yard.size.y * 0.86), Geo.col("#d9c49e"), 0.2,
							float(b["yard"][2]) if b.has("pol") else 0.0)
				elif Homes.is_home(b):
					# Au pied de l'échafaudage seulement : toute la parcelle ferait une grande plaque unie dans l'herbe.
					var foot: Vector3 = centers[int(b["id"])]
					Geo.box(pads, Vector3(foot.x, 0.02, foot.z), Vector3(cage_size.x + 0.3, 0.05, cage_size.y + 0.3), Geo.col("#d9c49e"), 0.2, xf.basis.get_euler().y)
				else:
					if b.has("pol"):
						Geo.box(pads, lot + Vector3(0, 0.02, 0), Vector3(w * 0.9, 0.05, w * 0.9), Geo.col("#d9c49e"), 0.2, pad_turn)
					else:
						Geo.box(pads, lot + Vector3(0, 0.02, 0), Vector3(dm.x * CELL * 0.9, 0.05, dm.y * CELL * 0.9), Geo.col("#d9c49e"), 0.2)
				any_pad = true
				# Le jardin se plante sans échafaudage : la terre retournée, puis les murets à mi-hauteur.
				if b["type"] == "garden":
					if stage == 0:
						tops[int(b["id"])] = 0.4
						continue
					xf = Transform3D(xf.basis.scaled(Vector3(1, 0.5 if stage == 1 else 1.0, 1)), xf.origin)
				elif stage == 0 and not dug:   # ni fondations ni échafaudage au-dessus d'une fosse déjà creusée
					if Homes.is_home(b):
						# Le tracé de ses murs, pièce par pièce.
						for v: Dictionary in Homes.of(b)["vols"]:
							_footing_at(pads, xf * Vector3((v["x0"] + v["x1"]) * 0.5, 0, (v["z0"] + v["z1"]) * 0.5), (v["x1"] - v["x0"]) / 0.72, int(b["id"]) + int(v["cell"]), pad_turn, (v["z1"] - v["z0"]) / 0.72)
					else:
						_footing_at(pads, xf.origin, w, int(b["id"]), pad_turn)
					# Pas plus bas que 1,6 m : l'échafaudage Meshy s'écraserait.
					var low := maxf(full_h * 0.8, 1.6)
					_scaffold_at(pads, centers[int(b["id"])], cage_size, low, pad_turn)
					tops[int(b["id"])] = low
					continue
				if b["type"] == "garden":
					pass
				elif not dug:   # pas d'échafaudage autour d'un trou : la grue monte seule au bord
					_scaffold_at(pads, centers[int(b["id"])], cage_size, maxf(full_h * 1.04, 1.6), pad_turn)
				# La fosse est creusée, la grue pas encore montée. Une carrière qui prend un niveau : sa grue est
				# démontée, puis sa margelle monte à mi-hauteur (le modèle du niveau, coupé comme des murs).
				if dug and _pit_dug and (stage == 0 or (stage == 1 and level_step(b) < 2)):
					model = _pit_dug
				elif stage == 1 and b["type"] != "garden":
					var cut := Models.cut(model, WALLS_CUT)
					if cut:
						model = cut
					else:
						xf = Transform3D(xf.basis.scaled(Vector3(1, WALLS_CUT, 1)), xf.origin)
			_:
				# La carrière qui travaille : la fosse avec son mât, la flèche, la corde et le bloc à part.
				if not _crane.is_empty() and _is_pit(b) and hurt_level(b) == 0:
					model = _level_mesh(b, _crane["fosse_fixe"], "fosse_fixe")
					_add_crane(xf, int(b["id"]))
				if b["type"] == "brickworks":
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
					# Sa fumée part du haut de sa cheminée : celle d'un four amélioré monte plus haut (kiln_tops).
					var first: Mesh = meshes[mesh_key(b["type"], int(b["id"]))]
					if model != first:
						_kiln_rise[xf.origin] = model.get_aabb().end.y - first.get_aabb().end.y
				if b.get("palm", false):
					_add_palm(b)
				if not Models.mesh("famille-cours", "cour_scierie") and _yard_props(pads, b):
					any_pad = true
				if b.has("hp"):
					_rubble_at(pads, b)
					any_pad = true
		# Un bâtiment abîmé se voit sur son modèle, sans barre ni chiffre au-dessus (la première règle de
		# docs/ui-guidelines.md) : suie, fissures, fenêtres éteintes, et très abîmé un bout de toit arraché
		# (Models.hurt), plus un filet de fumée (Fx.set_hurt). Le détail vient quand on le touche.
		var level := hurt_level(b)
		var overlay := false
		if VARIETY and b["state"] == "built" and level == 0 and not Homes.is_home(b):
			model = _alt_mesh(b, model)
			tops[int(b["id"])] = model.get_aabb().end.y * xf.basis.get_scale().y
			if variant(b)["mirror"]:
				model = _mirrored(model)
		if level > 0:
			var hurt_mesh := Models.hurt(model, level)
			if hurt_mesh:
				model = hurt_mesh
			else:
				overlay = true   # forme faite en code : la suie posée par-dessus
			# La fosse fume par son fond, pas au-dessus du vide.
			var smoke := Vector3(0, -1.0, 0) if _is_pit(b) else Vector3(0, float(tops[int(b["id"])]) * 0.85, 0)
			hurt.append({"pos": xf.origin + smoke, "heavy": level >= 2})
		var key := str(model.get_instance_id()) + ("|abime" if overlay else "")
		var alone: bool = int(b["id"]) == solo and b["state"] == "built"
		if alone:
			key += "|seul"
		if not lists.has(key):
			lists[key] = {"mesh": model, "xf": [], "hurt": overlay, "paint": [], "tone": [], "at": xf.origin if alone else null}
		lists[key]["xf"].append(Transform3D(xf.basis, Vector3.ZERO) if alone else xf)
		# La porte bleue est la marque de la famille (docs/da-batiments.md) : pas de peinture sur les logements.
		var own_door: bool = not LEVEL_MODELS.has(b["type"])
		lists[key]["paint"].append(TownGround.paint_value(b) if DESERT and not own_door else 0.0)
		lists[key]["tone"].append(variant(b)["tone"] if not Homes.is_home(b) else 0.0)
		for a: Array in _around(b):
			var k := str((a[0] as Mesh).get_instance_id())
			if not lists.has(k):
				lists[k] = {"mesh": a[0], "xf": [], "hurt": false, "paint": [], "tone": [], "at": null}
			lists[k]["xf"].append(a[1])
			lists[k]["paint"].append(0.0)
		if _saw and b["type"] == "sawmill" and b["state"] != "site":
			_add_blade(xf, level == 0 and int(b["id"]) != asleep, int(b["id"]))
	for key: String in lists:
		var xf: Array[Transform3D] = []
		xf.assign(lists[key]["xf"])
		var group := _multi(lists[key]["mesh"], xf, lists[key]["paint"], lists[key]["tone"])
		if lists[key]["hurt"]:
			group.material_overlay = _hurt_material()
		if lists[key]["at"] != null:
			group.position = lists[key]["at"]
			solo_node = group
		_groups.append(group)
	_draw_homes(homes)
	var cage := Models.mesh("chantier", "chantier")
	if cage and not _cages.is_empty():
		_groups.append(_multi(cage, _cages))
	_pads.mesh = pads.commit() if any_pad else null
	_draw_ruins(ruins)
	_set_holes(list)
	# Toute la hauteur d'un bâtiment répond au doigt, du sol au toit (échafaudage compris), pas seulement
	# la case sous son pied. Une ruine aussi : sa fiche dit quand elle sera relevée.
	# La boîte suit le modèle (tourné d'un quart de tour au plus, elle reste juste) ; un chantier, son échafaudage.
	_hits.clear()
	for b: Dictionary in list:
		var id := int(b["id"])
		# La boîte est dans le repère du bâtiment : tournée avec son quartier.
		var f := KingdomMap.frame_of(b)
		var back := f.affine_inverse()
		var hx := KingdomMap.half_of(b).x * 0.84
		var hz := KingdomMap.half_of(b).y * 0.84
		# Toute l'emprise répond, cour comprise, à hauteur d'homme ; le modèle, jusqu'à son toit.
		var box := AABB(Vector3(-hx, 0.0, -hz), Vector3(hx * 2.0, 0.8, hz * 2.0))
		if b["state"] == "site":
			box.size.y = float(tops[id])
		elif b["state"] == "ruin":
			box.size.y = 1.2   # des pans de murs à hauteur d'homme
		else:
			box = box.merge((back * _xform(b)) * (Homes.of(b)["box"] if Homes.is_home(b) else _level_mesh(b, meshes[mesh_key(b["type"], id)]).get_aabb()))
		var top := box.end.y   # du sol au toit : le fond de la fosse n'a pas à grandir la boîte
		box.position.y = 0.0
		box.size.y = top
		_hits.append({"cell": Vector2i(int(b["i"]), int(b["j"])), "box": box.grow(0.1), "back": back})
	if _plaza:
		_plaza.mesh = _paved_square(list)
		_decor_free = _footprints(list, 0.45)
		_queue_decor()


## Le côté d'un coin de ville, en mètres : ses maisons ne font qu'un maillage. Toutes différentes, elles ne se regroupent
## plus par modèle ; une par une, cent maisons feraient cent dessins de plus à chaque image.
const HOMES_TILE := 16.0
var _home_tiles := {}   ## coin -> {"key", "node"} : seul celui où une maison a changé est refait

func _draw_homes(homes: Array) -> void:
	var tiles := {}
	for e: Array in homes:
		var at: Vector3 = (e[1] as Transform3D).origin
		tiles.get_or_add(Vector2i(floori(at.x / HOMES_TILE), floori(at.z / HOMES_TILE)), []).append(e)
	for t: Vector2i in _home_tiles.keys():
		if not tiles.has(t):
			(_home_tiles[t]["node"] as Node).queue_free()
			_home_tiles.erase(t)
	var news: Array = []
	var nodes: Array[MeshInstance3D] = []
	for t: Vector2i in tiles:
		var key := ""
		for e: Array in tiles[t]:
			key += "%s@%s;" % [Homes.key_of(e[0]), str(e[0].get("rect", e[0].get("pol", 0)))]
		if _home_tiles.has(t) and _home_tiles[t]["key"] == key:
			continue
		if not _home_tiles.has(t):
			var node := _add(null, false)
			node.material_override = null
			node.position = Vector3(t.x + 0.5, 0, t.y + 0.5) * HOMES_TILE
			_home_tiles[t] = {"node": node}
		_home_tiles[t]["key"] = key
		nodes.append(_home_tiles[t]["node"])
		news.append({"list": tiles[t], "at": nodes[-1].position})
	var made := Homes.merge_tiles(news)
	for k in made.size():
		nodes[k].mesh = made[k]
	Homes.keep_only(_all)


## L'étape d'un chantier selon son avancée : 0 les fondations, 1 les murs, 2 le toit.
static func site_stage(progress: float) -> int:
	return clampi(int(clampf(progress, 0.0, 1.0) * SITE_STAGES), 0, SITE_STAGES - 1)


## Les fondations d'un chantier : un muret de pierre au ras du sol, une pile de planches et une de briques.
func _footing_at(st: SurfaceTool, c: Vector3, w: float, id: int, turn := 0.0, d := 0.0) -> void:
	var stone := Geo.col("#cbb796")
	var o := w * 0.36
	var oz := (d if d > 0.0 else w) * 0.36   # `d` : son fond, quand elles ne sont pas carrées
	var t := 0.16
	var h := 0.24
	var b := Basis(Vector3.UP, turn)   # tourné avec son quartier
	for s: float in [-1.0, 1.0]:
		Geo.box(st, c + b * Vector3(0, h * 0.5, s * oz), Vector3(o * 2.0 + t, h, t), stone, 0.04, turn)
		Geo.box(st, c + b * Vector3(s * o, h * 0.5, 0), Vector3(t, h, oz * 2.0 - t), stone, 0.04, turn)
	if d > 0.0 and id % 3 > 0:
		return   # une maison a plusieurs pièces : les planches et les briques, dans une seule ou deux
	var side := 1.0 if id % 2 == 0 else -1.0
	var planks := c + b * Vector3(side * o * 0.35, 0, -o * 0.3)
	for k in 3:
		Geo.box(st, planks + Vector3(0, 0.06 + k * 0.1, 0), Vector3(w * 0.32, 0.08, 0.16), Geo.col("#aa896a"), 0.02, turn + 0.1 * k)
	var bricks := c + b * Vector3(-side * o * 0.35, 0, o * 0.3)
	for k in 2:
		Geo.box(st, bricks + Vector3(0, 0.08 + k * 0.15, 0), Vector3(0.36 - k * 0.1, 0.14, 0.28 - k * 0.06), Geo.col("#b18269"), 0.03, turn)


## L'échafaudage d'un bâtiment, en mètres : x le long de sa façade, y en profondeur.
static func cage_of(b: Dictionary) -> Vector2:
	if Homes.is_home(b):
		return (Homes.of(b)["body"] as Vector2) + Vector2(0.3, 0.3)
	if CHARM_CAGE.has(b.get("type", "")):
		return CHARM_CAGE[b["type"]]
	var dm := Vector2i.ONE if b.is_empty() else KingdomMap.dims(b)
	return Vector2.ONE * mini(dm.x, dm.y) * CELL * 0.84 * KingdomMap.fit_of(b)


## Un échafaudage de bois autour d'un chantier, de côtés `size` et de hauteur `h`. Le modèle Meshy
## (models/chantier.glb, une cage de 2,1 m, l'échelle vers +z) quand il existe : rangé dans _cages et
## dessiné avec les bâtiments. Sinon, fait en code : quatre poteaux, deux rangs de traverses, un plancher
## à mi-hauteur et une échelle, comme l'icône du chantier (art/ui/planches/planche-v1.jpg).
func _scaffold_at(st: SurfaceTool, c: Vector3, size: Vector2, h: float, turn := 0.0) -> void:
	var cage := Models.mesh("chantier", "chantier")
	var b := Basis(Vector3.UP, turn)   # tourné avec son quartier
	if cage:
		var a := cage.get_aabb()
		_cages.append(Transform3D(b.scaled_local(Vector3(size.x / a.size.x, h / a.end.y, size.y / a.size.x)), c))
		return
	var w := minf(size.x, size.y)
	var wood := Geo.col("#a8763f")
	var dark := Geo.col("#7d5430")
	var o := w * 0.5
	var t := 0.12
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Geo.box(st, c + b * Vector3(sx * o, h * 0.5, sz * o), Vector3(t, h, t), wood, 0.0, turn)
	for y: float in [h * 0.5, h * 0.97]:
		for s: float in [-1.0, 1.0]:
			Geo.box(st, c + b * Vector3(0, y, s * o), Vector3(w + t, t * 0.75, t * 0.75), dark, 0.0, turn)
			Geo.box(st, c + b * Vector3(s * o, y, 0), Vector3(t * 0.75, t * 0.75, w + t), dark, 0.0, turn)
	Geo.box(st, c + b * Vector3(0, h * 0.5 + t * 0.55, o + 0.24), Vector3(w + t, 0.07, 0.46), wood, 0.0, turn)
	var lad := c + b * Vector3(o + 0.3, 0, -o * 0.35)
	for s: float in [-0.2, 0.2]:
		Geo.box(st, lad + b * Vector3(0, h * 0.3, s), Vector3(0.07, h * 0.6, 0.07), wood, 0.0, turn)
	var rungs := int(h * 0.6 / 0.32)
	for r in rungs:
		Geo.box(st, lad + Vector3(0, 0.25 + r * 0.32, 0), Vector3(0.06, 0.06, 0.44), dark, 0.0, turn)


## Les ruines (tools/blender/famille.py) : le même bâtiment, tombé, à la même place et tourné pareil. Un atelier
## a aussi ce qui traîne dans sa cour ; la carrière, d'un seul tenant, couvre tout son lot, sa fosse comblée.
const RUINS := {
	"house": ["famille-ruine-maison", "famille_ruine_maison"], "brickHouse": ["famille-ruine-maison-brique", "famille_ruine_maison_brique"],
	"villa": ["famille-ruine-villa", "famille_ruine_villa"], "palace": ["famille-ruine-palais", "famille_ruine_palais"],
	"garden": ["famille-ruine-jardin", "famille_ruine_jardin"], "sawmill": ["famille-ruine-ateliers", "ruine_scierie"],
	"brickworks": ["famille-ruine-ateliers", "ruine_briqueterie"], "quarry": ["famille-ruine-ateliers", "ruine_carriere"],
}

const HOME_STUMP := 0.66

func _draw_ruins(ruins: Array) -> void:
	for g in _ruins:
		g.queue_free()
	_ruins.clear()
	var at := {}   # modèle -> ses transformées
	for r: Dictionary in ruins:
		var kind: String = r["type"]
		if CHARM_STUMP.has(kind):
			at.get_or_add(kind, []).append(_xform(r))
			continue
		if Homes.is_home(r):
			# Ses propres murs, tombés à hauteur d'homme : on reconnaît la maison.
			_ruins.append(_multi(Models.stump(Homes.mesh(r), HOME_STUMP), [_xform(r)] as Array[Transform3D]))
			continue
		var dm := KingdomMap.dims(r)
		var xf := _xform(r)
		if kind == "quarry" and not r.has("pol"):
			# Le mur en équerre au fond et à gauche, comme celui de la carrière debout.
			xf = Transform3D(Basis() if dm.x >= dm.y else Basis(Vector3.UP, PI * 0.5), KingdomMap.center_of(r))
		at.get_or_add(RUINS[kind], []).append(xf)
		var yard := _yard(r)
		if kind != "quarry" and yard.size != Vector2.ZERO:
			var node := "ruine_cour_scierie" if kind == "sawmill" else "ruine_cour_briqueterie"
			at.get_or_add(["famille-ruine-ateliers", node], []).append(Transform3D(xf.basis, Vector3(yard.get_center().x, 0, yard.get_center().y)))
	for m: Variant in at:
		var xforms: Array[Transform3D] = []
		xforms.assign(at[m])
		var mesh: Mesh = Models.stump(meshes[m], CHARM_STUMP[m]) if m is String else Models.mesh(m[0], m[1])
		_ruins.append(_multi(mesh, xforms))


# --- La tour -------------------------------------------------------------------------------

var _next_tower: Tower       ## la tour avec l'étage en chantier, dont les pièces se préparent
var _next_here := false      ## ses pièces sont là
var _tower_soon := false     ## l'étage va être posé : la calculer dès que ses pièces sont là

## L'étage en chantier va être posé (Finish) : la nouvelle tour se calcule pendant que la brique attend.
func ready_tower() -> void:
	_tower_soon = _next_tower != null


func _tower(floors: int) -> void:
	_tower_soon = false
	tower = Tower.new(floors)
	# Un nœud par étage (Models.tower_floors) : le jeu ne dessine que ceux qui sont à l'écran, et allège les lointains.
	var levels := Models.tower_floors(tower)
	var model := not levels.is_empty()
	while _tower_floors.size() < levels.size():
		var mi := _add(null, true)
		mi.material_override = null
		_tower_floors.append(mi)
	_tower_top = tower.top_y()
	for i in _tower_floors.size():
		var on := i < levels.size()
		_tower_floors[i].mesh = levels[i] if on else null
		_tower_floors[i].visible = on
		if on:
			_tower_top = maxf(_tower_top, levels[i].get_aabb().end.y)
	_tower_body.mesh = null if model else tower.build_body()
	_tower_body.visible = not model
	_wall_model = Models.site_wall(tower) if model else null
	_site_wall.mesh = _wall_model if _wall_model else tower.build_site_wall()
	_site_wall.material_override = null if _wall_model else mat
	_site_wall.position = Vector3(0, tower.top_y(), 0)
	var chantier := Models.mesh("tower", "chantier") if model else null
	_scaffold.mesh = chantier if chantier else tower.build_scaffold()
	_scaffold.material_override = null if chantier else mat
	_scaffold.position = Vector3(0, tower.top_y(), 0)


# --- L'âge de la tour ----------------------------------------------------------------------

const CLIMB := 2.6     ## le nouvel âge monte du pied au sommet en tant de secondes

## Pose l'âge sur la tour. `taller` : elle vient de changer de forme, tous les morceaux sont à refaire. `slow` : un
## nouvel âge monte étage par étage ; sinon, et quand on revient d'un aperçu, il est là tout de suite.
func _dress(taller: bool, slow: bool) -> void:
	var age := Ages.dress(embellish)
	if age != _trim_age:
		_trim_was = _trim_age
		_trim_at = 0.0 if slow and age > _trim_age and is_inside_tree() else INF
		_trim_age = age
	elif not taller:
		return
	var ready: Array = []
	if not _trim_next.is_empty() and (taller or age != int(_trim_next["age"])):
		WorkerThreadPool.wait_for_task_completion(_trim_next["task"])
		if _trim_next["floors"] == tower.floors and _trim_next["age"] == age and _trim_at == INF:
			ready = _trim_next["parts"]
		_trim_next = {}
	var count := ceili(float(tower.floors) / Ages.CHUNK) if not _tower_body.visible else 0
	while _trim.size() < count:
		var mi := _add(null, false)
		mi.material_override = null
		mi.set_meta("no_cast", true)   # des centimètres contre un mur qui fait déjà son ombre
		_trim.append(mi)
	for k in _trim.size():
		_trim[k].visible = k < count
		_show_trim(k, [] if k >= count else ready[k] if k < ready.size() else _trim_parts(tower, k, _trim_age, _trim_was, _trim_at))


enum { TRIM_METAL, TRIM_LIONS, TRIM_WATER, TRIM_GREEN }

## Ce que porte le morceau `k` : l'âge `age` sous l'étage `at`, l'âge `was` au-dessus. [TRIM_*, des tableaux de maillage,
## ou pour la verdure les places de Plants.hanging] chacun.
static func _trim_parts(tw: Tower, k: int, age: int, was: int, at: float) -> Array:
	var lo := k * Ages.CHUNK
	var hi := mini(lo + Ages.CHUNK, tw.floors)
	var cut := hi if at >= hi else clampi(int(at), lo, hi)
	var out := []
	for part: Array in [[age, lo, cut], [was, cut, hi]]:
		if part[2] <= part[1]:
			continue
		out.append([TRIM_METAL, Ages.trim(tw, part[0], part[1], part[2])])
		if part[0] >= Ages.LAPIS:
			out.append([TRIM_LIONS, Models.lion_arrays(tw, part[1], part[2])])
		if part[0] >= Ages.GARDENS:
			out.append([TRIM_WATER, Plants.falls(tw, part[1], part[2])])
			out.append([TRIM_GREEN, Plants.hanging(tw, part[1], part[2])])
	return out


func _show_trim(k: int, parts: Array) -> void:
	var m := ArrayMesh.new()
	var green := []
	for p: Array in parts:
		if p[0] == TRIM_GREEN:
			green = p[1]
		elif not (p[1] as Array).is_empty():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[1])
			m.surface_set_material(m.get_surface_count() - 1, _trim_mat(p[0]))
	_trim[k].mesh = m if m.get_surface_count() > 0 else null
	# Une touffe de chaque sorte, en MultiMesh enfants du morceau.
	for c in _trim[k].get_child_count():
		(_trim[k].get_child(c) as Node3D).visible = c < green.size()
	for kind in green.size():
		if kind >= _trim[k].get_child_count():
			_trim[k].add_child(Plants.multi(Plants.clump(kind), green[kind], mat))
		else:
			Plants.fill(_trim[k].get_child(kind), Plants.clump(kind), green[kind])


func _trim_mat(what: int) -> Material:
	if what == TRIM_LIONS:
		return Models.lion_mat()
	if what == TRIM_METAL:
		return mat
	if _fall_mat == null:
		_fall_mat = ShaderMaterial.new()
		_fall_mat.shader = load("res://shaders/tower_fall.gdshader")
	return _fall_mat


## Les morceaux de la tour suivante, sur un autre fil, pendant que la dernière brique attend (ready_tower).
func _ready_trim(tw: Tower) -> void:
	if not _trim_next.is_empty():
		WorkerThreadPool.wait_for_task_completion(_trim_next["task"])
	var parts := []
	var age := _trim_age
	_trim_next = {"floors": tw.floors, "age": age, "parts": parts}
	_trim_next["task"] = WorkerThreadPool.add_task(func() -> void:
		for k in ceili(float(tw.floors) / Ages.CHUNK):
			parts.append(_trim_parts(tw, k, age, age, INF)))


## Le nouvel âge gagne la tour étage par étage, depuis le pied.
func _climb_trim(delta: float) -> void:
	var was := int(_trim_at)
	_trim_at += delta * tower.floors / CLIMB
	if _trim_at >= tower.floors:
		_trim_at = INF
	var top := mini(int(_trim_at) if _trim_at < INF else tower.floors, tower.floors)
	if top == was:
		return
	for k in range(was / Ages.CHUNK, mini((top - 1) / Ages.CHUNK + 1, _trim.size())):
		_show_trim(k, _trim_parts(tower, k, _trim_age, _trim_was, _trim_at))


## Ce qui fait une ombre portée (SunMap) : tout ce qui est debout dans la cité, aux matières de la ville ou
## des modèles. Ni le sol et ce qui y est posé à plat, ni les aides à la pose, ni les pièces qui bougent.
func casters() -> Array[GeometryInstance3D]:
	var flat: Array = [_ground, _ground_in, _skirt, _falls, _water, _plaza, _pads, _overlay, _cursor, _ghost]
	for b in _blades:
		flat.append(b.get("node"))
	for c in _cranes:
		flat.append_array([c["grue_fleche"], c["grue_corde"], c["grue_bloc"]])
	if town:
		flat.append(town.rampart.lions)
	var out: Array[GeometryInstance3D] = []
	for n in find_children("*", "GeometryInstance3D", true, false):
		if not (n is MeshInstance3D or n is MultiMeshInstance3D) or flat.has(n) or n.has_meta("no_cast") or n.is_queued_for_deletion() or not n.is_visible_in_tree():
			continue
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n.multimesh else null)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var m: Material = n.material_override if n.material_override else mesh.surface_get_material(0)
		if m is ShaderMaterial and CAST_SHADERS.has(m.shader.resource_path.get_file()):
			out.append(n)
	return out

## Les ombres floues au pied des bâtiments, au désert : hauteur (l'étirement) et opacité.
const CONTACT_H := 0.12
const CONTACT := 0.55

const CAST_SHADERS := ["city.gdshader", "clay.gdshader", "clay_hurt.gdshader", "clay_site.gdshader", "damaged.gdshader"]


# --- Ombres douces -------------------------------------------------------------------------

func _shadows_all(list: Array) -> void:
	for c in _shadows.get_children():
		c.queue_free()
	var squares := []
	var rounds := []
	for b: Dictionary in list:
		if b["state"] == "ruin":
			continue
		var xf := _xform(b)
		var p := xf.origin
		var rot := xf.basis.get_euler().y
		var fit := KingdomMap.fit_of(b)
		var h: float = 1.0 if b["state"] == "built" else [0.2, WALLS_CUT, 1.0][site_stage(float(b.get("progress", 0.0)))]
		if Homes.is_home(b):
			for v: Dictionary in Homes.of(b)["vols"]:
				squares.append(Shadows.entry(xf * Vector3((v["x0"] + v["x1"]) * 0.5, 0, (v["z0"] + v["z1"]) * 0.5),
						Vector2(v["x1"] - v["x0"], v["z1"] - v["z0"]) + Vector2(0.14, 0.14), rot, float(v["h"]) * h, 0.9, 0.8))
			continue
		match mesh_key(b["type"], int(b["id"])):
			"house", "house_white":
				squares.append(Shadows.entry(p, Vector2(1.95, 2.3) * fit, rot, 1.35 * h, 0.9, 0.8))
			"house_tall":
				squares.append(Shadows.entry(p, Vector2(1.95, 2.3) * fit, rot, 2.0 * h, 0.9, 0.8))
			"farm":
				squares.append(Shadows.entry(xf * Vector3(0, 0, -1.0), Vector2(2.4, 0.42), rot, 1.4 * h, 0.9, 0.8))
				squares.append(Shadows.entry(xf * Vector3(0, 0, -0.3), Vector2(2.0, 1.5), rot, 0.8 * h, 0.5, 0.5))
			"kiln":
				squares.append(Shadows.entry(p, Vector2(2.35, 2.35), rot, 1.2 * h, 0.9, 0.8))
			"garden":
				squares.append(Shadows.entry(p, Vector2(2.35, 2.35) * fit, rot, 0.6 * h, 0.9, 0.8))
			"market":
				squares.append(Shadows.entry(p, Vector2(3.9, 1.2), rot, 0.9 * h, 0.6, 0.7))
			"fountain":
				rounds.append(Shadows.entry(p, Vector2(2.9, 2.9), 0.0, 0.6 * h, 0.6, 0.8))
			"statue":
				squares.append(Shadows.entry(p, Vector2(2.0, 2.0), rot, 2.4 * h, 0.7, 0.8))
			"mine":
				if _pit:
					# Rien de flou au-dessus du trou : une petite ombre au pied du mât de la grue, sur le rebord.
					if b["state"] == "built" or site_stage(float(b.get("progress", 0.0))) == 2:
						rounds.append(Shadows.entry(xf * Vector3(PIT_HALF + 0.09, 0, 0), Vector2(1.0, 1.0), 0.0, 0.5, 0.35, 0.55))
				else:
					rounds.append(Shadows.entry(p, Vector2(4.3, 4.3), 0.0, 1.8 * h, 0.5, 0.7))
			"warehouse":
				squares.append(Shadows.entry(p, Vector2(3.8, 4.25) * fit, rot, 2.5 * h, 0.9, 0.8))
			"temple":
				squares.append(Shadows.entry(p, Vector2(5.6, 5.6) * fit, rot, 3.0 * h, 0.5, 0.8))
	rounds.append(Shadows.entry(Vector3.ZERO, Vector2.ONE * (Tower.R0 + 0.5) * 2.0, 0.0, tower.top_y() + 1.0, 0.6, 0.85))
	if DESERT:
		# L'ombre portée vient de SunMap : ici, il ne reste que le contact, un halo doux au pied des murs.
		for e: Array in squares + rounds:
			var c: Color = e[1]
			e[1] = Color(minf(c.r, CONTACT_H), 1.0, c.b * CONTACT, c.a)
	if not squares.is_empty():
		_shadows.add_child(Shadows.make_multimesh(squares, Shadows.make_material(true)))
	_shadows.add_child(Shadows.make_multimesh(rounds, Shadows.make_material(false)))


# --- La texture du sable ------------------------------------------------------------------

## Steven, 9 décembre : plus de texture sur le sol, sans rainures qui coupent les maisons du sable
## (art/progression/rendu-godot/sol-texture-propositions.jpg, il a pris A + B + C). Dans city.gdshader :
## pas de rides autour des bâtiments (elles reviennent par plaques au-delà), un grain fin avec marbrures
## et cailloux, de petites bosses modelées par le soleil, et la terre tassée des chemins (_trail_map).
const TRAIL_N := 256
var _shown_sand := ""

func _ground_texture(list: Array) -> void:
	sand_mat.set_shader_parameter("ripple_clear", built_r + 1.0)
	sand_mat.set_shader_parameter("grain_k", 1.0)
	sand_mat.set_shader_parameter("relief_k", 1.0)
	sand_mat.set_shader_parameter("trail_k", 1.0)
	var half: float = maxf(island.radius + 14.0, grounds.edge() + 12.0)
	sand_mat.set_shader_parameter("trail_map", _trail_map(list, half))
	sand_mat.set_shader_parameter("trail_rect", Vector4(-half, -half, 0.5 / half, 0.5 / half))
	# Les rues de la ville, pavées à chaque âge : pavés, dalles, marbre.
	var pave := 0.0
	if embellish >= EMB_GOLD:
		pave = 4.0
	elif embellish >= EMB_LAPIS:
		pave = 3.0
	elif embellish >= EMB_COPPER:
		pave = 2.0
	sand_mat.set_shader_parameter("pave_k", pave)
	if pave > 0.0 and town:
		var sh := map.wall_r() + 1.5
		sand_mat.set_shader_parameter("street_map", _street_map(sh))
		sand_mat.set_shader_parameter("street_rect", Vector4(-sh, -sh, 0.5 / sh, 0.5 / sh))
	yards.update(self, list)


## L'usure du sol (255 : tassé) : un chemin court de chaque bâtiment à la place, un anneau piétiné
## autour d'elle, et trois pistes qui sortent de la ville en serpentant (vers la vue d'accueil, à gauche
## et vers le fleuve), par où il n'y a pas de bâtiment.
func _trail_map(list: Array, half: float) -> ImageTexture:
	var px := half * 2.0 / TRAIL_N
	var data := PackedByteArray()
	data.resize(TRAIL_N * TRAIL_N)
	data.fill(0)
	var segs: Array = []   # [début, fin, demi-largeur, usure]
	# Les chemins des portes (TownGround), puis les pistes qui sortent de la ville par les portes du rempart.
	if town:
		segs.append_array(town.segs)
	for best: float in (town.exits if town else []):
		var dir := Vector2(cos(best), sin(best))
		var side := Vector2(-dir.y, dir.x)
		# Dans une ville tracée, l'avenue mène de la place à la porte (town.segs) : la piste ne commence que là.
		var planned := TownGround.plan_wall_r > 0.0
		var r := maxf(PLAZA_R, TownGround.plan_wall_r)
		var prev := dir * r
		while r < half - 1.0:
			r += 1.5
			# Elles vont droit tant qu'elles passent le canal et les champs, puis serpentent.
			var b0 := maxf(maxf(built_r, TownGround.plan_wall_r), grounds.edge() if grounds.canal else 0.0)
			var wig := sin(r * 0.17 + best * 3.0) * (3.6 if planned else 1.4) * smoothstep(b0, b0 + (14.0 if planned else 6.0), r)
			var q := dir * r + side * wig
			# Hors des murs d'une ville tracée, la piste s'efface vite : sinon quatre routes droites filent à l'horizon.
			var fade := 1.0 - 0.7 * smoothstep(b0 + 3.0, b0 + 26.0, r) if planned else 1.0
			segs.append([prev, q, 0.55, (1.0 - smoothstep(half - 10.0, half - 1.0, r)) * fade])
			prev = q
	# L'anneau autour de la place, sur sa boîte seulement.
	var ring := clampi(int((PLAZA_R + 2.0) / px) + 1, 0, TRAIL_N / 2)
	for j in range(TRAIL_N / 2 - ring, TRAIL_N / 2 + ring):
		var wz := -half + (j + 0.5) * px
		for i in range(TRAIL_N / 2 - ring, TRAIL_N / 2 + ring):
			var wx := -half + (i + 0.5) * px
			var d := absf(Vector2(wx, wz).length() - PLAZA_R - 0.3)
			if d < 1.6:
				data[j * TRAIL_N + i] = int((1.0 - smoothstep(0.0, 1.6, d)) * 230.0)
	# Les segments, chacun sur sa boîte seulement.
	for sg: Array in segs:
		var a: Vector2 = sg[0]
		var e: Vector2 = sg[1]
		var w: float = sg[2]
		var top: float = sg[3]
		var reach := w * 1.6
		var i0 := clampi(int((minf(a.x, e.x) - reach + half) / px), 0, TRAIL_N - 1)
		var i1 := clampi(int((maxf(a.x, e.x) + reach + half) / px), 0, TRAIL_N - 1)
		var j0 := clampi(int((minf(a.y, e.y) - reach + half) / px), 0, TRAIL_N - 1)
		var j1 := clampi(int((maxf(a.y, e.y) + reach + half) / px), 0, TRAIL_N - 1)
		var ab := e - a
		for j in range(j0, j1 + 1):
			var wz := -half + (j + 0.5) * px
			for i in range(i0, i1 + 1):
				var p := Vector2(-half + (i + 0.5) * px, wz)
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-4), 0.0, 1.0)
				var v := int((1.0 - smoothstep(w * 0.6, reach, p.distance_to(a + ab * t))) * top * 255.0)
				var n := j * TRAIL_N + i
				if v > data[n]:
					data[n] = v
	return ImageTexture.create_from_image(Image.create_from_data(TRAIL_N, TRAIL_N, false, Image.FORMAT_L8, data))


const STREET_N := 384
const STREET_SOFT := 1.2   ## en mètres, de la valeur 0,5 (le bord de la rue) à 0 ou 1 : un bord net, lissé au pixel

## Les rues de la ville pour le pavage (city.gdshader, street_map) : 0,5 au bord exact de chaque rue, plus
## vers son milieu, moins au dehors (une distance au bord, pour un trait net même agrandi). Les chemins des
## portes et les pistes de sortie jusqu'aux portes du rempart ; pas l'anneau piétiné ni les pistes du désert.
func _street_map(half: float) -> ImageTexture:
	var px := half * 2.0 / STREET_N
	var data := PackedByteArray()
	data.resize(STREET_N * STREET_N)
	data.fill(0)
	# La rue qui fait le tour de la place, là où le sable s'use déjà (_trail_map) : elle relie toutes les autres.
	var ring: Array = []
	for k in 64:
		var r := PLAZA_R + 0.35
		ring.append([Vector2(cos(TAU * k / 64.0), sin(TAU * k / 64.0)) * r,
			Vector2(cos(TAU * (k + 1) / 64.0), sin(TAU * (k + 1) / 64.0)) * r, 0.45, 1.0])
	for sg: Array in town.segs + town.avenues + ring:
		var a: Vector2 = sg[0]
		var e: Vector2 = sg[1]
		var w := town.street_w(float(sg[2]))
		var reach := w + STREET_SOFT * 0.5
		var i0 := clampi(int((minf(a.x, e.x) - reach + half) / px), 0, STREET_N - 1)
		var i1 := clampi(int((maxf(a.x, e.x) + reach + half) / px), 0, STREET_N - 1)
		var j0 := clampi(int((minf(a.y, e.y) - reach + half) / px), 0, STREET_N - 1)
		var j1 := clampi(int((maxf(a.y, e.y) + reach + half) / px), 0, STREET_N - 1)
		var ab := e - a
		var ab2 := maxf(ab.length_squared(), 1e-4)
		for j in range(j0, j1 + 1):
			var wz := -half + (j + 0.5) * px
			for i in range(i0, i1 + 1):
				var p := Vector2(-half + (i + 0.5) * px, wz)
				var t := clampf((p - a).dot(ab) / ab2, 0.0, 1.0)
				var v := int(clampf(0.5 + (w - p.distance_to(a + ab * t)) / STREET_SOFT, 0.0, 1.0) * 255.0)
				var n := j * STREET_N + i
				if v > data[n]:
					data[n] = v
	# Le bord reste vide : au-delà de la carte, son dernier point se répète, et l'avenue filerait jusqu'à l'horizon.
	for n in STREET_N:
		data[n] = 0
		data[(STREET_N - 1) * STREET_N + n] = 0
		data[n * STREET_N] = 0
		data[n * STREET_N + STREET_N - 1] = 0
	return ImageTexture.create_from_image(Image.create_from_data(STREET_N, STREET_N, false, Image.FORMAT_L8, data))


# --- Grille de pose et curseur -------------------------------------------------------------

func _make_overlay() -> void:
	_overlay = MeshInstance3D.new()
	_overlay_mat = ShaderMaterial.new()
	_overlay_mat.shader = load("res://shaders/zone_grid.gdshader")
	_overlay_mat.set_shader_parameter("cell", CELL)
	_overlay_free_mat = ShaderMaterial.new()
	_overlay_free_mat.shader = load("res://shaders/zone_free.gdshader")
	_overlay.material_override = _overlay_mat
	_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_overlay.visible = false
	add_child(_overlay)


## Montre où poser : `cells` a une lettre par case du carré de côté 2r + 1 centré sur la tour,
## 'o' là où le bâtiment peut aller, 'x' ailleurs dans la zone, '.' hors zone. Seules les cases 'o' se
## voient, en pointillés dorés (zone_grid.gdshader). Le bâtiment fait `size` cases le long de i et `depth`
## le long de j (0 : un carré). size 0 : cache tout.
## Elle arrive et s'en va en fondu (reveal).
func show_grid(size: int, r: int, cells: String, depth := 0) -> void:
	placing_size = size
	placing_dims = Vector2i(size, depth if depth > 0 else size) if size > 0 else Vector2i.ZERO
	if size == 0 and not _town_wait.is_empty():
		_town.callv(_town_wait)
		rebuilt.emit()   # les lanternes et la lumière des portes ont pu changer (Glows)
	if size <= 0 or cells == "":
		_grid_fade(0.0)
		show_cursor(0, 0, 0, false)
		return
	if not _grid_on:
		_grid_fade(1.0)
	var n := 2 * r + 1
	var img := Image.create(n, n, false, Image.FORMAT_L8)
	for j in n:
		for i in n:
			var k := j * n + i
			img.set_pixel(i, j, Color.WHITE if k < cells.length() and cells[k] == "o" else Color.BLACK)
	_overlay.material_override = _overlay_mat
	_overlay_mat.set_shader_parameter("cells", ImageTexture.create_from_image(img))
	_overlay_set("reach", 1000.0)   # tout se voit jusqu'au premier toucher
	_set_grid_k(_grid_k)
	_overlay_mat.set_shader_parameter("center", float(r))
	_overlay_mat.set_shader_parameter("n", float(n))
	var plane := PlaneMesh.new()
	plane.size = Vector2(n * CELL, n * CELL)
	_overlay.mesh = plane
	_overlay.position = Vector3(0, 0.07, 0)


# Ce qu'on pose sur la ville pour choisir (la grille, le cercle du bâtiment et son fantôme, le sablier)
# arrive et s'en va en fondu, jamais d'un coup.
const FADE_IN := 0.24
const FADE_OUT := 0.16
var _grid_on := false
var _grid_k := 0.0           ## la grille : 0 cachée, 1 là
var _grid_tw: Tween
var _mark_on := false
var _mark_k := 0.0           ## le cercle et le fantôme : pareil
var _mark_tw: Tween
var _mark_from := 0          ## pas de cercle avant cet instant, en ms : la caméra est encore en route (reveal)


## La caméra part vers la pose ou la fiche : la grille n'arrive que dans `grid` secondes, le cercle dans `mark`.
func reveal(grid: float, mark: float) -> void:
	if _grid_on and grid > 0.0:
		_set_grid_k(0.0)
		_grid_fade(1.0, grid)
	_mark_from = Time.get_ticks_msec() + int(mark * 1000.0)
	if _mark_on:
		_set_mark_k(0.0)
		_mark_fade(1.0)


func _grid_fade(to: float, wait := 0.0) -> void:
	_grid_on = to > 0.0
	if _grid_tw:
		_grid_tw.kill()
	if not _grid_on and not _overlay.visible:
		return
	_overlay.visible = true
	_grid_tw = create_tween()
	_grid_tw.tween_method(_set_grid_k, _grid_k, to, FADE_IN if _grid_on else FADE_OUT).set_delay(wait)
	if not _grid_on:
		_grid_tw.tween_callback(_overlay.hide)


func _set_grid_k(k: float) -> void:
	_grid_k = k
	_overlay_set("strength", k * (0.6 if _city_night() else 0.8))


func _mark_fade(to: float) -> void:
	_mark_on = to > 0.0
	if _mark_tw:
		_mark_tw.kill()
	if not _mark_on and not _cursor.visible:
		return
	_mark_tw = create_tween()
	_mark_tw.tween_method(_set_mark_k, _mark_k, to, FADE_IN if _mark_on else FADE_OUT) \
			.set_delay(maxf(_mark_from - Time.get_ticks_msec(), 0.0) / 1000.0 if _mark_on else 0.0)
	if not _mark_on:
		_mark_tw.tween_callback(_cursor.hide)
		_mark_tw.tween_callback(_ghost.hide)


func _set_mark_k(k: float) -> void:
	_mark_k = k
	_cursor_mat.set_shader_parameter("k", k)
	_cursor_free_mat.set_shader_parameter("k", k)
	_ghost_mat.albedo_color.a = 0.6 * k
	_ghost_mat.emission_energy_multiplier = k
	_raised_mat.albedo_color.a = k


## Le sablier, posé au-dessus des toits : il se fond quand la caméra est presque arrivée.
func _tag_in(n: Node3D) -> void:
	var c: Color = n.get("modulate")
	n.set("modulate", Color(c, 0.0))
	n.create_tween().tween_property(n, "modulate", c, FADE_IN).set_delay(0.4)


func _tag_out(n: Node3D) -> void:
	var tw := n.create_tween()
	tw.tween_property(n, "modulate:a", 0.0, FADE_OUT)
	tw.tween_callback(n.queue_free)


const MARK_PAD := 0.35   ## marge du halo autour de l'emprise, en cases (pad de place_mark.gdshader)

func _make_cursor() -> void:
	_cursor_mat = ShaderMaterial.new()
	_cursor_mat.shader = load("res://shaders/place_mark.gdshader")
	_cursor_mat.set_shader_parameter("pad", MARK_PAD)
	_cursor_free_mat = ShaderMaterial.new()
	_cursor_free_mat.shader = load("res://shaders/place_rect.gdshader")
	_cursor_free_mat.set_shader_parameter("pad", FREE_PAD)
	_cursor = _plain(PlaneMesh.new(), _cursor_mat)
	# Le fantôme : le bâtiment en verre doré, pas en vert.
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(1.0, 0.93, 0.8, 0.64)
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission = Color(0.34, 0.24, 0.1)
	_ghost = _plain(null, _ghost_mat)
	# Le liseré : la maison, gonflée et vue de dos, déborde d'un fil d'or tout autour d'elle (show_raised).
	_raised_mat = StandardMaterial3D.new()
	_raised_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_raised_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_raised_mat.albedo_color = Color(1.0, 0.9, 0.55)
	_raised_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_raised_mat.grow = true
	_raised_mat.grow_amount = RAISED_LINE


func _plain(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## L'emprise d'un bâtiment de `size` cases le long de i et `depth` le long de j (0 : un carré), posé en
## (i, j) : ses cases en losanges dorés qui luisent, et le bâtiment en transparence s'il tient ; en braise
## sinon. Les pointillés de la pose s'effacent loin d'elle. size 0 : cache tout.
func show_cursor(i: int, j: int, size: int, ok: bool, type := "", depth := 0) -> void:
	var on := size > 0
	if on != _mark_on:
		_mark_fade(1.0 if on else 0.0)
	if not on:
		show_raised([])
		if placing_size > 0:
			_overlay_set("reach", 1000.0)
		return
	_cursor.visible = true
	_ghost.visible = ok and type != ""
	var dm := Vector2i(size, depth if depth > 0 else size)
	var here := building_in(i, j)
	if here.has("rect"):
		show_cursor_free(here["rect"], ok, type, here.get("pol", []), KingdomMap.fit_of(here))
		return
	_cursor.material_override = _cursor_mat
	_cursor.rotation = Vector3.ZERO
	var c := KingdomMap.footprint_center(i, j, dm.x, dm.y)
	(_cursor.mesh as PlaneMesh).size = Vector2(dm.x + 2.0 * MARK_PAD, dm.y + 2.0 * MARK_PAD) * CELL
	_cursor.position = c + Vector3(0, 0.09, 0)
	_cursor_mat.set_shader_parameter("dims", Vector2(dm))
	_cursor_mat.set_shader_parameter("tint", Color(1.0, 0.78, 0.36) if ok else Color(1.0, 0.45, 0.25))
	_cursor_mat.set_shader_parameter("rim", Color(1.0, 0.96, 0.8) if ok else Color(1.0, 0.74, 0.58))
	_overlay_set("focus", Vector2(c.x, c.z))
	_overlay_set("reach", 4.5 + maxi(dm.x, dm.y) * 0.5)
	if _ghost.visible:
		_ghost.mesh = meshes[mesh_key(type, 0)]
		_ghost.transform = _xform({"id": 0, "type": type, "i": i, "j": j, "w": dm.x, "d": dm.y})


# --- Les parcelles -------------------------------------------------------------------------------
# L'appli (app/src/rules/streets.ts) trace des parcelles au bord de rues rondes. Elle seule connaît
# le plan : ici, on dessine les cadres et les emprises qu'elle donne, en mètres.

const FREE_PAD := 0.8     ## marge du halo autour d'une emprise, en mètres
const FREE_LINE := 0.11   ## largeur d'un pointillé, en mètres
const FREE_DASH := 0.8    ## un tiret et son vide, en mètres

func _overlay_set(param: String, value: Variant) -> void:
	_overlay_mat.set_shader_parameter(param, value)
	_overlay_free_mat.set_shader_parameter(param, value)


## Le bâtiment montré dont la case (ou l'emplacement) est (i, j) ; vide s'il n'y en a pas.
func building_in(i: int, j: int) -> Dictionary:
	for b: Dictionary in _all:
		if int(b["i"]) == i and int(b["j"]) == j:
			return b
	return {}


## Le milieu de l'emprise posée en (i, j) : celui du bâtiment qui s'y trouve, s'il est dans un quartier ; sinon
## celui de ses cases.
func spot_center(i: int, j: int, w: int, d := 0) -> Vector3:
	var b := building_in(i, j)
	if b.has("rect"):
		return KingdomMap.center_of(b)
	return KingdomMap.footprint_center(i, j, w, d)


## Montre où poser : `lines`, le cadre de chaque parcelle libre, des traits [ax, az, bx, bz] en mètres, en pointillés
## dorés (zone_free.gdshader). Ils restent tous visibles pendant qu'on choisit. `on` faux : cache tout.
func show_free(on: bool, lines: Array) -> void:
	placing_size = 1 if on else 0
	placing_dims = Vector2i.ONE if on else Vector2i.ZERO
	if not on and not _town_wait.is_empty():
		_town.callv(_town_wait)
		rebuilt.emit()   # les lanternes et la lumière des portes ont pu changer (Glows)
	if not on or lines.is_empty():
		_grid_fade(0.0)
		show_cursor(0, 0, 0, false)
		return
	if not _grid_on:
		_grid_fade(1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Array in lines:
		var a := Vector2(float(l[0]), float(l[1]))
		var b := Vector2(float(l[2]), float(l[3]))
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var along := (b - a) / length * FREE_LINE * 0.5
		var side := Vector2(-along.y, along.x)
		# Un nombre entier de tirets par trait, un vide coupé en deux à chaque coin.
		var dashes := maxf(roundf(length / FREE_DASH), 1.0)
		var p: Array[Vector2] = [a - along - side, b + along - side, b + along + side, a - along + side]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(dashes if k == 1 or k == 2 else 0.0, 1.0 if k >= 2 else 0.0))
			st.add_vertex(Vector3(p[k].x, 0, p[k].y))
	_overlay.mesh = st.commit()
	_overlay.material_override = _overlay_free_mat
	_overlay_set("reach", 1000.0)
	_set_grid_k(_grid_k)
	_overlay.position = Vector3(0, 0.07, 0)


## La parcelle choisie, `rect` : [x, z, lacet, largeur, fond] en mètres. En doré, avec son
## fantôme posé en `pol` (x, z, lacet) à l'échelle `fit` s'il tient ; en braise sinon (place_rect.gdshader).
func show_cursor_free(rect: Array, ok: bool, type := "", pol: Array = [], fit := 1.0, home: Dictionary = {}) -> void:
	if not _mark_on:
		_mark_fade(1.0)
	_cursor.visible = true
	_ghost.visible = ok and type != "" and pol.size() >= 3
	var size := Vector2(float(rect[3]), float(rect[4]))
	if not _cursor.mesh is PlaneMesh:
		_cursor.mesh = PlaneMesh.new()
	(_cursor.mesh as PlaneMesh).size = size + Vector2(FREE_PAD, FREE_PAD) * 2.0
	_cursor.material_override = _cursor_free_mat
	_cursor.position = Vector3(float(rect[0]), 0.09, float(rect[1]))
	_cursor.rotation = Vector3(0, float(rect[2]), 0)
	_cursor_free_mat.set_shader_parameter("size", size)
	_cursor_free_mat.set_shader_parameter("tint", Color(1.0, 0.78, 0.36) if ok else Color(1.0, 0.45, 0.25))
	_cursor_free_mat.set_shader_parameter("rim", Color(1.0, 0.96, 0.8) if ok else Color(1.0, 0.74, 0.58))
	if _ghost.visible:
		var b := {"id": 0, "type": type, "i": 0, "j": 0, "w": 1, "d": 1, "fit": fit, "rect": rect, "pol": [pol[0], pol[1], pol[2], 0.0, 0.0, 1]}
		b.merge(home, true)   # la maison telle qu'elle sera là : sa forme, son niveau, ce qui l'entoure
		_ghost.mesh = Homes.mesh(b) if Homes.is_home(b) else meshes[mesh_key(type, 0)]
		_ghost.transform = _xform(b)


## L'épaisseur du liseré doré, en mètres.
const RAISED_LINE := 0.12

## Pendant la pose d'un jardin, d'un marché, d'une fontaine ou d'une statue sur une parcelle libre : les maisons qu'il
## embellirait là, bordées d'un fil d'or (le liseré, choisi par Steven le 18 décembre). `ids` : les leurs (homesRaised,
## dans l'appli). [] : rien. Une maison en chantier ou en ruine n'en a pas.
func show_raised(ids: Array) -> void:
	for m in _raised:
		m.queue_free()
	_raised.clear()
	if ids.is_empty():
		return
	var wanted := {}
	for id in ids:
		wanted[int(id)] = true
	for b: Dictionary in _all:
		if not wanted.has(int(b["id"])) or not Homes.is_home(b) or String(b.get("state", "built")) != "built":
			continue
		var mi := _plain(Homes.mesh(b), _raised_mat)
		mi.transform = _xform(b)
		mi.visible = true
		_raised.append(mi)


# --- Étiquette du chantier en cours --------------------------------------------------------

## Le temps qui reste sur le chantier en tête de file (bâtiment ou étage), avec le sablier : la même
## pastille que les badges de l'appli (app/src/ui/kit/Badge.tsx), de jour comme de nuit. On voit d'un coup
## d'œil ce qu'il reste, même en pause. Le texte vient de l'appli (CitySnapshot.tag, « 19 min »).

## Taille à l'écran (fixed_size, comme les pastilles « à réparer ») : le texte fait environ 2 % de la hauteur.
const TAG_PIXEL := 0.0004
const TAG_FONT_SIZE := 52
## Les mesures du badge de l'appli, en points pour un texte de 16 : agrandies d'autant que TAG_FONT_SIZE.
const TAG_H := 32.0
const TAG_ICON := 18.0
const TAG_PAD_L := 9.0
const TAG_GAP := 5.0
const TAG_PAD_R := 12.0
const TAG_BORDER := 1.0
## Les couleurs du verre de l'appli (app/src/ui/theme.ts : glass, glassBorder, icon, iconGlow, text).
const TAG_NIGHT := {
	"glass": Color(0.078, 0.094, 0.188, 0.86), "border": Color(0.91, 0.745, 0.51, 0.45),
	"icon": Color("#eab97a"), "glow": Color("#f2be6e"), "glow_a": Vector2(0.14, 0.26), "text": Color("#f3ebdd"),
}
const TAG_DAY := {
	"glass": Color(1.0, 0.98, 0.949, 0.92), "border": Color(0.808, 0.588, 0.275, 0.55),
	"icon": Color("#c98424"), "glow": Color("#ffbe5a"), "glow_a": Vector2(0.2, 0.3), "text": Color("#3b2a1b"),
}
## Le sablier de l'appli (ICON_PATHS.temps dans app/src/ui/kit/Icon.tsx), sur sa grille de 24.
const TAG_HOURGLASS := "M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5"

var _tag_list: Array = []
var _tag_floor := ""
var _tag_night := false
var _tag_clock: Timer   ## revoit le thème chaque seconde : la pastille change avec le ciel, comme l'appli

## `at` : le haut du chantier ; la pastille se pose juste au-dessus, à l'écran, quel que soit le zoom.
func _show_tags(list: Array, floor_tag: String) -> void:
	_tag_list = list
	_tag_floor = floor_tag
	_tag_night = _city_night()
	_marks_cam = Transform3D()   # les pastilles « à réparer » s'effacent sous l'étiquette : à revoir avec elle
	if _tag_clock == null:
		_tag_clock = Timer.new()
		_tag_clock.wait_time = 1.0   # vite : quand le panneau Dev bascule la nuit, l'étiquette suit
		_tag_clock.timeout.connect(_check_tag_theme)
		add_child(_tag_clock)
		_tag_clock.start()
	var first := _tags.is_empty()
	var none := floor_tag == "" and not list.any(func(b: Dictionary) -> bool: return b.has("tag"))
	for t in _tags:
		if none:
			_tag_out(t)
		else:
			t.queue_free()
	_tags.clear()
	for b: Dictionary in list:
		# L'étiquette va au chantier en tête de file (une réparation aussi), et seulement quand l'appli la
		# demande (dans Bâtir) : la vue par défaut n'affiche rien au-dessus des bâtiments. La solidité d'un
		# bâtiment abîmé se lit sur son modèle, et en chiffres dans sa fiche.
		if not b.has("tag"):
			continue
		var id := int(b["id"])
		var dm := KingdomMap.dims(b)
		var c: Vector3 = centers.get(id, KingdomMap.center_of(b))
		_add_tag(String(b["tag"]), c + Vector3(0, float(tops.get(id, 1.5)) * 1.05, 0))
	if floor_tag != "":
		_add_tag(floor_tag, Vector3(0, tower.top_y() + Tower.H, 0))
	if first:
		for t in _tags:
			_tag_in(t)


func _check_tag_theme() -> void:
	if not _tags.is_empty() and _city_night() != _tag_night:
		_show_tags(_tag_list, _tag_floor)


## Nuit dans la cité, comme l'appli qui suit la même courbe (isNight dans app/src/ui/theme.ts).
func _city_night() -> bool:
	var city := get_parent()
	var cyc: Variant = city.get("cycle") if city != null else null
	return cyc != null and float(cyc.night) > 0.5


func _add_tag(text: String, at: Vector3) -> void:
	if _tag_font == null:
		_tag_font = load("res://ui/fonts/Quicksand_600SemiBold.ttf")
	var k := TAG_FONT_SIZE / 16.0   # pixels de texture par point de l'appli
	var text_w := _tag_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT_SIZE).x
	var w := ceilf((TAG_PAD_L + TAG_ICON + TAG_GAP + TAG_PAD_R) * k + text_w)
	var h := ceilf(TAG_H * k)
	var pal: Dictionary = TAG_NIGHT if _tag_night else TAG_DAY
	var lift := h * 0.5 + 30.0   # en pixels du texte : le bas de la pastille un peu au-dessus de `at`
	var bg := Sprite3D.new()
	bg.texture = _tag_texture(int(w), int(h), k, pal)
	_tag_setup(bg, TAG_PIXEL, 8)
	bg.offset = Vector2(0, lift)
	bg.position = at
	add_child(bg)
	_tags.append(bg)
	var l := Label3D.new()
	l.text = text
	l.font = _tag_font
	l.font_size = TAG_FONT_SIZE
	l.outline_size = 0
	l.modulate = pal["text"]
	_tag_setup(l, TAG_PIXEL, 9)
	# Le texte après le sablier : son centre, compté depuis le centre de la pastille.
	l.offset = Vector2(-w * 0.5 + (TAG_PAD_L + TAG_ICON + TAG_GAP) * k + text_w * 0.5, lift)
	l.position = at
	add_child(l)
	_tags.append(l)


## Sprite3D ou Label3D : même réglage, toujours face à la caméra, par-dessus tout, taille fixe à l'écran.
func _tag_setup(n: GeometryInstance3D, pixel: float, priority: int) -> void:
	n.set("billboard", BaseMaterial3D.BILLBOARD_ENABLED)
	n.set("no_depth_test", true)
	n.set("fixed_size", true)
	n.set("shaded", false)
	n.set("pixel_size", pixel)
	n.set("render_priority", priority)
	n.set("texture_filter", BaseMaterial3D.TEXTURE_FILTER_LINEAR)


## La pastille de verre et son filet, avec le sablier et sa lueur, dessinés comme dans l'appli
## (mêmes traits que Icon.tsx pour une icône de 18). En SVG : net à toutes les tailles.
func _tag_texture(w: int, h: int, k: float, pal: Dictionary) -> ImageTexture:
	var b := TAG_BORDER * k
	var unit := 26.0 / TAG_ICON   # unités de la grille par point, comme dans Icon.tsx
	var stroke := 1.5
	var glow_a: Vector2 = pal["glow_a"]
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\">" % [w, h]
	svg += "<rect x=\"%.2f\" y=\"%.2f\" width=\"%.2f\" height=\"%.2f\" rx=\"%.2f\" fill=\"#%s\" fill-opacity=\"%.3f\" stroke=\"#%s\" stroke-opacity=\"%.3f\" stroke-width=\"%.2f\"/>" % [
		b * 0.5, b * 0.5, w - b, h - b, (h - b) * 0.5,
		(pal["glass"] as Color).to_html(false), (pal["glass"] as Color).a,
		(pal["border"] as Color).to_html(false), (pal["border"] as Color).a, b]
	svg += "<g transform=\"translate(%.2f %.2f) scale(%.4f) translate(1 1)\" fill=\"none\" stroke-linecap=\"round\" stroke-linejoin=\"round\">" % [
		TAG_PAD_L * k, (h - TAG_ICON * k) * 0.5, TAG_ICON * k / 26.0]
	var glow := (pal["glow"] as Color).to_html(false)
	svg += "<path d=\"%s\" stroke=\"#%s\" stroke-opacity=\"%.3f\" stroke-width=\"%.3f\"/>" % [TAG_HOURGLASS, glow, glow_a.x, stroke + 2.2 * unit]
	svg += "<path d=\"%s\" stroke=\"#%s\" stroke-opacity=\"%.3f\" stroke-width=\"%.3f\"/>" % [TAG_HOURGLASS, glow, glow_a.y, stroke + 1.1 * unit]
	svg += "<path d=\"%s\" stroke=\"#%s\" stroke-width=\"%.3f\"/>" % [TAG_HOURGLASS, (pal["icon"] as Color).to_html(false), stroke]
	svg += "</g></svg>"
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK:
		push_warning("Étiquette du chantier : SVG illisible, pastille sans sablier")
		img = Image.create(w, h, false, Image.FORMAT_RGBA8)
		var r := h * 0.5
		for y in h:
			for x in w:
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_to(Vector2(clampf(p.x, r, w - r), r)) - r
				var a := clampf(0.5 - d, 0.0, 1.0)
				if a > 0.0:
					var c: Color = (pal["glass"] as Color).lerp(pal["border"], clampf(1.0 - absf(d + b * 0.5) / b, 0.0, 1.0))
					c.a *= a
					img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Bâtiments abîmés ----------------------------------------------------------------------

## Un bâtiment abîmé par une calamité n'a plus de barre au-dessus de lui : son état se lit sur le modèle
## (Models.hurt). 0 intact, 1 abîmé, 2 très abîmé (plus de la moitié de sa solidité perdue).
static func hurt_level(b: Dictionary) -> int:
	if b["state"] != "built" or not b.has("hp"):
		return 0
	var hp_max := maxi(int(b["hpMax"]), 1)
	return 2 if float(hp_max - int(b["hp"])) / hp_max > 0.5 else 1


var _hurt_mat: ShaderMaterial

## Pour une forme faite en code (pas de modèle à reprendre) : des taches de suie posées par-dessus.
func _hurt_material() -> ShaderMaterial:
	if _hurt_mat == null:
		_hurt_mat = ShaderMaterial.new()
		_hurt_mat.shader = load("res://shaders/damaged.gdshader")
	return _hurt_mat


## Les gravats au pied d'un bâtiment abîmé : quelques blocs tombés au bord de son emprise, d'autant plus
## qu'il a perdu de points. Les mêmes briques que les ruines.
func _rubble_at(st: SurfaceTool, b: Dictionary, lost := 0) -> void:
	var f := KingdomMap.frame_of(b)   # tourné avec son quartier
	var c := f.origin
	if b.has("hp"):
		lost = int(b["hpMax"]) - int(b["hp"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b["id"]) * 7919 + lost
	var bricks := [Geo.col("#bd9170"), Geo.col("#9d765b"), Geo.col("#e2cdaa"), Geo.col("#af8d72")]
	if b["type"] in ["quarry", "palace", "fountain", "statue"]:   # des éclats de pierre ivoire, pas de la brique
		bricks = [Geo.col("#ece4d4"), Geo.col("#e2d8c4"), Geo.col("#d8ccb6"), Geo.col("#c9bda6")]
	var hx := KingdomMap.half_of(b).x
	var hz := KingdomMap.half_of(b).y
	for n in 3 + lost * 3:
		var t := rng.randf_range(-0.75, 0.75)
		var o: Vector3
		match rng.randi() % 4:
			0: o = Vector3(t * hx, 0, hz * 0.8)
			1: o = Vector3(t * hx, 0, -hz * 0.8)
			2: o = Vector3(hx * 0.8, 0, t * hz)
			_: o = Vector3(-hx * 0.8, 0, t * hz)
		o = f.basis * o
		var sz := Vector3(rng.randf_range(0.25, 0.5), rng.randf_range(0.14, 0.28), rng.randf_range(0.2, 0.4))
		# Au-dessus de la fosse, les gravats sont tombés sur le gradin au-dessous.
		var y := _pit_floor(b, c + o)
		Geo.box(st, c + o + Vector3(0, y + sz.y * 0.5, 0), sz, bricks[rng.randi() % bricks.size()], 0.05, rng.randf() * TAU)


# --- À réparer ------------------------------------------------------------------------------

## Une petite pastille dorée au marteau au-dessus de chaque bâtiment à réparer (Steven, 17 décembre). Elle ne bouge
## pas. Ses mesures sont en points de l'appli, comme l'étiquette du chantier (TAG_PIXEL pour un texte de 16).
const MARK_POINT := TAG_PIXEL * TAG_FONT_SIZE / 16.0
const MARK_RES := 6.0     ## pixels de dessin par point
const MARK_D := 20.0      ## le diamètre
const MARK_LIFT := 4.0    ## entre le toit et la pastille
const MARK_GOLD := Color("#f2c46b")   ## l'or clair et le brun de l'appli (theme.ts : goldBright, goldText)
const MARK_INK := Color("#3a2210")
## Le marteau de l'icône Bâtir (Icon.tsx), seul, son manche un peu plus long.
const MARK_HAMMER := "M14.83 2.67L21.33 9.17L18.86 11.65L13.2 5.99L13.2 4.29ZM15.9 8.69L4.6 19.99"
## Un toucher à moins de cette part de la hauteur d'écran du centre d'une pastille la touche : 44 points en tout.
const MARK_TAP := 0.025
const MARK_FADE := 4.0    ## elle paraît et s'efface en un quart de seconde

var _marks_cam := Transform3D()   ## d'où on les a triées : on ne recommence que si la caméra bouge


## Les bâtiments à réparer, les plus urgents d'abord : [{id, i, j}]. Une liste vide les efface.
func show_marks(list: Array) -> void:
	# Un bâtiment déjà marqué garde son éclat : la cité se redessine sans que les pastilles clignotent.
	var lit := {}
	for m in _marks:
		lit[m["id"]] = m["a"]
		if list.is_empty():
			_tag_out(m["sprite"])
		else:
			(m["sprite"] as Node).queue_free()
	_marks.clear()
	_marks_cam = Transform3D()
	if list.is_empty():
		return
	if _mark_tex == null:
		_mark_tex = _mark_texture()
	for b: Dictionary in list:
		var id := int(b["id"])
		if not centers.has(id):
			continue
		var s := Sprite3D.new()
		s.texture = _mark_tex
		_tag_setup(s, MARK_POINT / MARK_RES, 10)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.offset = Vector2(0, (MARK_D * 0.5 + MARK_LIFT) * MARK_RES)
		s.position = (centers[id] as Vector3) + Vector3(0, float(tops.get(id, 1.5)), 0)
		var a := float(lit.get(id, 0.0))
		s.modulate.a = a
		add_child(s)
		_marks.append({"sprite": s, "id": id, "i": int(b["i"]), "j": int(b["j"]), "a": a, "on": true})


func _mark_texture() -> ImageTexture:
	var side := (MARK_D + 2.0) * MARK_RES
	var c := side * 0.5
	var ink := MARK_INK.to_html(false)
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\">" % [int(side), int(side)]
	svg += "<circle cx=\"%.1f\" cy=\"%.1f\" r=\"%.1f\" fill=\"#%s\"/>" % [c, c, MARK_D * 0.5 * MARK_RES, MARK_GOLD.to_html(false)]
	svg += "<path transform=\"translate(%.2f %.2f) scale(%.4f) translate(-12.97 -11.33)\" d=\"%s\"" % [c, c, MARK_D * 0.64 * MARK_RES / 24.0, MARK_HAMMER]
	svg += " fill=\"#%s\" stroke=\"#%s\" stroke-width=\"2.2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></svg>" % [ink, ink]
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK:
		push_warning("Pastille « à réparer » : SVG illisible, un disque sans marteau")
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(MARK_GOLD)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Le centre d'une pastille à l'écran : au-dessus du toit, à la même distance quel que soit le zoom.
func _mark_spot(camera: Camera3D, m: Dictionary) -> Vector2:
	var p := camera.unproject_position((m["sprite"] as Node3D).global_position)
	return p - Vector2(0, (MARK_D * 0.5 + MARK_LIFT) * _mark_px(camera))


## Un point de pastille, en pixels de l'écran (fixed_size : la taille à un mètre de la caméra).
func _mark_px(camera: Camera3D) -> float:
	return MARK_POINT * camera.get_viewport().get_visible_rect().size.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)


## La place des étiquettes du chantier à l'écran (_add_tag) : aucune pastille ne se pose dessus.
func _tag_rects(camera: Camera3D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var k := TAG_PIXEL / MARK_POINT * _mark_px(camera)
	for t in _tags:
		if t is Sprite3D and not camera.is_position_behind((t as Sprite3D).global_position):
			var bg := t as Sprite3D
			var size := bg.texture.get_size() * k
			out.append(Rect2(camera.unproject_position(bg.global_position) - Vector2(0, bg.offset.y * k) - size * 0.5, size))
	return out


## Deux pastilles qui se toucheraient à l'écran : seule la première reste, l'autre revient en zoomant. Aucune ne se
## pose sur la tour quand son bâtiment est derrière, ni sur l'étiquette du chantier.
func _move_marks(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if camera.global_transform != _marks_cam:
		_marks_cam = camera.global_transform
		var gap := (MARK_D + 2.0) * _mark_px(camera)
		var kept := PackedVector2Array()
		var tags := _tag_rects(camera)
		for m in _marks:
			var at := (m["sprite"] as Node3D).global_position
			var on := not camera.is_position_behind(at) and not _behind_tower(_marks_cam.origin, at)
			var p := _mark_spot(camera, m) if on else Vector2.ZERO
			for q in kept:
				on = on and q.distance_to(p) >= gap
			for r in tags:
				on = on and not r.grow(gap * 0.5).has_point(p)
			if on:
				kept.append(p)
			m["on"] = on
	for m in _marks:
		var goal := 1.0 if m["on"] else 0.0
		if m["a"] != goal:
			m["a"] = move_toward(m["a"], goal, delta * MARK_FADE)
			(m["sprite"] as Sprite3D).modulate.a = m["a"]


## Ce point est-il caché par la tour, vu de `o` ? On regarde où la ligne passe au plus près de son axe.
func _behind_tower(o: Vector3, at: Vector3) -> bool:
	var d := Vector2(at.x - o.x, at.z - o.z)
	var p := o.lerp(at, clampf(-Vector2(o.x, o.z).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0))
	return p.y < maxf(tower.top_y(), _tower_top) and Vector2(p.x, p.z).length() < tower.radius_at(p.y)


## La case d'origine du bâtiment dont la pastille est sous le doigt, ou (-9999, -9999) s'il n'y en a pas.
func mark_at(camera: Camera3D, screen_pos: Vector2) -> Vector2i:
	var best := MARK_TAP * camera.get_viewport().get_visible_rect().size.y
	var out := Vector2i(-9999, -9999)
	for m in _marks:
		if not m["on"]:
			continue
		var d := _mark_spot(camera, m).distance_to(screen_pos)
		if d < best:
			best = d
			out = Vector2i(int(m["i"]), int(m["j"]))
	return out


## La case d'origine du bâtiment sous le doigt, toit compris, ou (-9999, -9999) s'il n'y en a pas.
## Le plus proche de la caméra gagne, et la tour cache ce qui est derrière elle.
func building_at(camera: Camera3D, screen_pos: Vector2) -> Vector2i:
	var o := camera.project_ray_origin(screen_pos)
	var n := camera.project_ray_normal(screen_pos)
	var best := INF
	var out := Vector2i(-9999, -9999)
	for h in _hits:
		var back: Transform3D = h["back"]
		var p = (h["box"] as AABB).intersects_ray(back * o, back.basis * n)
		if p == null:
			continue
		var t := (back * o).distance_to(p)
		if t < best:
			best = t
			out = h["cell"]
	if out.x != -9999 and _tower_hides(o, n, best):
		return Vector2i(-9999, -9999)
	return out


## Le doigt est-il sur la tour, de son pied à l'étage en chantier ?
func tower_at(camera: Camera3D, screen_pos: Vector2) -> bool:
	var o := camera.project_ray_origin(screen_pos)
	var n := camera.project_ray_normal(screen_pos)
	# Jusqu'au sol, ou loin devant si le rayon ne descend pas.
	return _tower_hides(o, n, o.y / -n.y if n.y < -0.001 else 600.0)


## Le rayon passe-t-il dans la tour (ses tambours qui rétrécissent) avant la distance t_max ?
func _tower_hides(o: Vector3, n: Vector3, t_max: float) -> bool:
	# Le vrai modèle de la tour, et l'échafaudage de l'étage en chantier posé dessus.
	var top := tower.top_y()
	top = maxf(top, _tower_top)
	if floor_site >= 0.0:
		top += Tower.H
	var t := 0.0
	if o.y > top and n.y < 0.0:
		t = (o.y - top) / -n.y   # rien à chercher au-dessus de la tour
	while t < t_max:
		var p := o + n * t
		if p.y >= 0.0 and p.y <= top and Vector2(p.x, p.z).length() < tower.radius_at(p.y):
			return true
		t += 0.2
	return false


## Le bâtiment fantôme respire doucement, les pastilles suivent la caméra.
func _process(delta: float) -> void:
	if _next_tower and not _next_here:
		_next_here = Models.take_tower(_next_tower)
	if _tower_soon and _next_here:
		_tower_soon = false
		Models.prepare_tower(_next_tower)
		_ready_trim(_next_tower)
	if _trim_at < INF:
		_climb_trim(delta)
	if not _cranes.is_empty():
		_move_cranes(delta)
	# Les lames des scieries tournent le jour ; le soir elles ralentissent et s'arrêtent, comme les passants
	# qui rentrent (Crew). Une scierie abîmée ne tourne pas. Un nœud par lame, pas de MultiMesh (le Pixel).
	if not _blades.is_empty():
		var goal := 0.0 if _city_night() else SAW_SPEED
		_saw_speed = move_toward(_saw_speed, goal, delta * SAW_SPEED * 0.4)
		_saw_angle = fmod(_saw_angle + _saw_speed * delta, TAU)
		for bl in _blades:
			if bl["spins"]:
				var turn := Basis(Vector3.BACK, _saw_angle + float(bl["phase"]))
				(bl["node"] as Node3D).transform = (bl["rest"] as Transform3D) * Transform3D(turn, Vector3.ZERO)
	if _ghost and _ghost.visible:
		_ghost_mat.albedo_color.a = _mark_k * (0.6 + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	if not _marks.is_empty():
		_move_marks(delta)
