"""Les évolutions des ateliers dans une COPIE du jeu, par-dessus patch_jeu.py : « -- --look=E ».

  python patch_evolutions.py C:/dev/niveaux-game

Un atelier de niveau 2 prend le modèle evo-<atelier>-2, de niveau 3 et plus evo-<atelier>-3 (evolutions.py). La
carrière remplace sa fosse et son mât (fosse_fixe) ; la flèche, la corde et le bloc animés ne changent pas. La
fumée du four part du haut de sa cheminée.
"""
import sys

from gdpatch import Patch

game = sys.argv[1].rstrip("/\\")
p = Patch(game + "/scripts/kingdom/kingdom_view.gd")

a = 'static var LEVEL_LOOK := ""'
p.rep(a, a + '\n## Look « E » : de combien monte la cheminée du four aux niveaux 2 et 3 (evolutions.py), pour sa fumée.\n'
         'const EVO_KILN := [0.0, 0.0, 0.67, 1.0]')

a = '''				if b["type"] == "brickworks" and not (LEVEL_LOOK == "B" and lvl_size(b) > 1):
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
'''
p.rep(a, '''				if b["type"] == "brickworks" and not (LEVEL_LOOK == "B" and lvl_size(b) > 1):
					var rise: float = EVO_KILN[mini(lvl(b), 3)] if LEVEL_LOOK == "E" else 0.0
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin + Vector3(0, rise, 0))
''')

a = '''		var lanes: Array = [0.0]
'''
p.rep(a, a + '''		if LEVEL_LOOK == "E" and b["state"] == "built" and lvl(b) > 1 and hurt_level(b) == 0:
			var evo_kind: String = {"sawmill": "scierie", "brickworks": "briqueterie", "quarry": "carriere"}.get(b["type"], "")
			var evo_step := mini(lvl(b), 3)
			var evo: Mesh = Models.mesh("evo-%s-%d" % [evo_kind, evo_step], "evo_%s_%d" % [evo_kind, evo_step]) if evo_kind != "" else null
			if evo:
				model = evo
				tops[int(b["id"])] = model.get_aabb().end.y
''')
p.save()

# La vue d'ensemble des ateliers à niveau : sa distance se règle (« -- --rang=31 » pour trois ateliers côte à côte).
c = Patch(game + "/scripts/kingdom/kingdom_city.gd")
a = 'var level_shots := ""'
c.rep(a, 'var level_far := 84.0\n' + a)
a = '\t\tif arg.begins_with("--look="):'
c.rep(a, '\t\tif arg.begins_with("--rang="):\n\t\t\tlevel_far = float(arg.trim_prefix("--rang="))\n' + a)
a = '"dist": 84.0, "pitch": 40.0'
c.rep(a, '"dist": level_far, "pitch": 40.0')
c.save()
print("ok")
