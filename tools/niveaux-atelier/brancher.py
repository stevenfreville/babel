"""Branche les niveaux d'atelier dans le jeu (Steven : « Oui, branche-les dans le jeu », 14 décembre).

  python brancher.py <dossier du jeu>        (une copie d'abord, puis game/ : chaque fichier est écrit une seule fois)

Les modèles (tools/blender/evolutions.py) doivent être dans <jeu>/models : famille-{scierie,briqueterie,carriere}-{2,3}.
Rejouer le script sur un jeu déjà branché échoue sur la première ancre, sans rien écrire.
"""
import sys

from gdpatch import Patch

game = sys.argv[1].rstrip("/\\")
todo = []

# --- models.gd : où mordre le toit d'un atelier abîmé, où couper ses murs en chantier -----------------------
p = Patch(game + "/scripts/models.gd")
a = '''	"famille-carriere": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.36},   # rien d'arraché : la grue resterait en l'air
'''
p.rep(a, a + '''	# Les niveaux d'atelier (tools/blender/evolutions.py) : 2, la brique ; 3 et plus, la pierre ivoire. La carrière en
	# chantier est coupée à mi-margelle.
	"famille-scierie-2": {"bite": Vector4(0.85, 2.05, -1.0, 0.6), "cut": 1.05},
	"famille-scierie-3": {"bite": Vector4(0.9, 2.45, -0.95, 0.7), "cut": 1.3, "roof": 2.5},
	"famille-briqueterie-2": {"bite": Vector4(0.3, 1.45, 0.15, 0.48), "cut": 0.88},
	"famille-briqueterie-3": {"bite": Vector4(0.5, 1.7, 0.25, 0.4), "cut": 1.31},   # l'épaule du dôme : la cheminée garde son appui
	"famille-carriere-2": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.26},
	"famille-carriere-3": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.3},
''')
todo.append(p)

# --- kingdom_view.gd -----------------------------------------------------------------------------------------
p = Patch(game + "/scripts/kingdom/kingdom_view.gd")

a = '''var _late_kiln: Array[Vector3] = []
'''
p.rep(a, a + '''var _kiln_rise := {}             ## le pied d'un four -> de combien sa cheminée dépasse celle du niveau 1 (kiln_tops)
''')

a = '''## Ce qui distingue une maison de sa voisine : le jeu choisit, selon son id (Steven, 14 décembre).'''
p.rep(a, '''## Les niveaux d'atelier (Steven, 14 décembre) : un atelier amélioré change de modèle, comme la maison devient maison de
## brique. Niveau 2, la brique monte du sol ; niveau 3 et les suivants, la pierre ivoire (tools/blender/evolutions.py,
## docs/da-batiments.md). Le niveau 1 garde le modèle de la famille. La cour, la lame et la grue ne changent pas.
const LEVEL_MODELS := {"sawmill": "famille-scierie", "brickworks": "famille-briqueterie", "quarry": "famille-carriere"}

## Le rang du modèle d'un atelier : 1, 2 ou 3 (« lvl », que l'appli envoie quand il dépasse 1).
static func level_step(b: Dictionary) -> int:
	return clampi(int(b.get("lvl", 1)), 1, 3) if LEVEL_MODELS.has(b["type"]) else 1


## Le modèle du niveau d'un atelier, ou `base` au niveau 1 et s'il manque. La carrière a deux nœuds : fosse, d'un
## seul tenant (en chantier, abîmée), et fosse_fixe, sans ce que le jeu anime (_add_crane).
func _level_mesh(b: Dictionary, base: Mesh, node := "") -> Mesh:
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


''' + a)

# Une carrière qui prend un niveau est déjà creusée.
a = '''	return b["state"] == "built" or (b["state"] == "site" and site_stage(float(b.get("progress", 0.0))) >= 1)
'''
p.rep(a, '''	# Une carrière qui prend un niveau est déjà creusée : sa fosse reste ouverte pendant tout son chantier.
	return b["state"] == "built" or (b["state"] == "site" and (level_step(b) > 1 or site_stage(float(b.get("progress", 0.0))) >= 1))
''')

# La dernière brique se pose sur le toit du modèle du niveau.
a = '''	var xf := _xform(b)
	var m: Mesh = meshes[mesh_key(b["type"], int(b["id"]))]
	if b["type"] == "palace":'''
p.rep(a, '''	var xf := _xform(b)
	var m: Mesh = _level_mesh(b, meshes[mesh_key(b["type"], int(b["id"]))])
	if b["type"] == "palace":''')

a = '''	kilns.clear()
	hurt.clear()
'''
p.rep(a, '''	kilns.clear()
	_kiln_rise.clear()
	hurt.clear()
''')

a = '''		var model: Mesh = meshes[mesh_key(b["type"], int(b["id"]))]
		tops[int(b["id"])] = model.get_aabb().end.y * xf.basis.get_scale().y
'''
p.rep(a, '''		# Un atelier amélioré a le modèle de son niveau, debout comme en chantier : améliorer le remet en chantier.
		var model: Mesh = _level_mesh(b, meshes[mesh_key(b["type"], int(b["id"]))])
		tops[int(b["id"])] = model.get_aabb().end.y * xf.basis.get_scale().y
''')

a = '''				elif stage == 0:
					_footing_at(pads, xf.origin, w, int(b["id"]), pad_turn)'''
p.rep(a, '''				elif stage == 0 and not dug:   # ni fondations ni échafaudage au-dessus d'une fosse déjà creusée
					_footing_at(pads, xf.origin, w, int(b["id"]), pad_turn)''')

a = '''				if stage == 1 and dug and _pit_dug:
					model = _pit_dug   # la fosse est creusée, la grue pas encore montée
'''
p.rep(a, '''				# La fosse est creusée, la grue pas encore montée. Une carrière qui prend un niveau : sa grue est
				# démontée, puis sa margelle monte à mi-hauteur (le modèle du niveau, coupé comme des murs).
				if dug and _pit_dug and (stage == 0 or (stage == 1 and level_step(b) < 2)):
					model = _pit_dug
''')

a = '''					model = _crane["fosse_fixe"]
					_add_crane(xf, int(b["id"]))
				if b["type"] == "brickworks":
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
'''
p.rep(a, '''					model = _level_mesh(b, _crane["fosse_fixe"], "fosse_fixe")
					_add_crane(xf, int(b["id"]))
				if b["type"] == "brickworks":
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
					# Sa fumée part du haut de sa cheminée : celle d'un four amélioré monte plus haut (kiln_tops).
					var first: Mesh = meshes[mesh_key(b["type"], int(b["id"]))]
					if model != first:
						_kiln_rise[xf.origin] = model.get_aabb().end.y - first.get_aabb().end.y
''')

# La terre battue de la cour d'une carrière en chantier tourne avec sa cour : droite, elle mordait sur la fosse.
a = '''Vector3(yard.size.x * 0.86, 0.05, yard.size.y * 0.86), Geo.col("#d9c49e"), 0.2)'''
p.rep(a, '''Vector3(yard.size.x * 0.86, 0.05, yard.size.y * 0.86), Geo.col("#d9c49e"), 0.2,
							float(b["yard"][2]) if b.has("pol") else 0.0)''')

# Le toucher : la boîte monte jusqu'au toit du modèle du niveau.
a = '''			box = box.merge((back * _xform(b)) * (meshes[mesh_key(b["type"], id)] as Mesh).get_aabb())'''
p.rep(a, '''			box = box.merge((back * _xform(b)) * _level_mesh(b, meshes[mesh_key(b["type"], id)]).get_aabb())''')
todo.append(p)

# --- La fumée du four part du haut de sa cheminée ------------------------------------------------------------
for f in ("kingdom_city.gd", "finish.gd"):
    p = Patch(game + "/scripts/kingdom/" + f)
    p.rep("fx.set_kilns(view.kilns)", "fx.set_kilns(view.kiln_tops())")
    todo.append(p)

for p in todo:      # tout est vérifié : on écrit
    p.save()
print("ok", len(todo), "fichiers")
