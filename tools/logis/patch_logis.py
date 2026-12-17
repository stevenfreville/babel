"""Montre les prototypes de logements (tools/blender/logis.py) dans une COPIE du jeu, jamais dans game/ :
un bâtiment de la cité qui porte « skin » prend ce modèle, sans variante ni décor de cour, avec ses palmiers.

python tools/logis/patch_logis.py <copie de game/>
"""
import pathlib
import sys

PALMES = '''
## Prototypes de logements (tools/logis/patch_logis.py) : les palmiers de chaque modèle, x, z et taille.
const SKIN_PALMS := {
	"logis-villa": [Vector3(1.95, 1.75, 0.46), Vector3(-1.98, 0.1, 0.5)],
	"logis-palais": [Vector3(-2.05, 2.0, 0.42), Vector3(2.05, 2.0, 0.42)],
	"logis-domaine": [Vector3(-4.4, 0.25, 0.6), Vector3(4.4, 0.25, 0.6), Vector3(-3.1, 1.9, 0.4), Vector3(3.1, 1.9, 0.4)],
}
'''


def patch(f, pairs, marque):
    raw = f.read_bytes()
    nl = '\r\n' if b'\r\n' in raw else '\n'
    s = raw.decode('utf-8').replace('\r\n', '\n')
    if marque in s:
        print('déjà fait', f.name)
        return
    for a, b in pairs:
        assert s.count(a) == 1, (f.name, s.count(a), a)
        s = s.replace(a, b)
    f.write_bytes(s.replace('\n', nl).encode('utf-8'))
    print('patché', f.name)


def main():
    d = pathlib.Path(sys.argv[1])
    assert 'Temp' in str(d.resolve()) or 'dev' in str(d.resolve()).lower(), 'une copie, pas game/'
    k = d / 'scripts/kingdom'
    patch(k / 'kingdom_view.gd', [
        ('func _level_mesh(b: Dictionary, base: Mesh, node := "") -> Mesh:\n',
         'func _level_mesh(b: Dictionary, base: Mesh, node := "") -> Mesh:\n\tif b.has("skin"):\n\t\tvar sk := Models.mesh(b["skin"], String(b["skin"]).replace("-", "_"))\n\t\tif sk:\n\t\t\treturn sk\n'),
        ('func _alt_mesh(b: Dictionary, base: Mesh) -> Mesh:\n', 'func _alt_mesh(b: Dictionary, base: Mesh) -> Mesh:\n\tif b.has("skin"):\n\t\treturn base\n'),
        ('	if not VARIETY or not ALTS.has(type):\n		return none\n',
         '	if b.has("skin"):\n		none["mirror"] = int(b.get("m", 0)) == 1\n		none["tone"] = float(b.get("tone", 0.0))\n		return none\n	if not VARIETY or not ALTS.has(type):\n		return none\n'),
    ], '"skin"')
    patch(k / 'town_ground.gd', [
        ('			if xforms.has(int(b["id"])) and KingdomView.hurt_level(b) == 0:\n				_details(st, b, xforms[int(b["id"])], rng)\n',
         '			if b.has("skin"):\n				var side := -1.0 if int(b.get("m", 0)) == 1 else 1.0\n				for e: Array in b.get("palms", []):\n					_add_palm((xforms[int(b["id"])] as Transform3D) * Vector3(float(e[0]), 0.04, float(e[1])), float(e[2]), rng)\n				for q: Vector3 in SKIN_PALMS.get(b["skin"], []):\n'
         '					_add_palm((xforms[int(b["id"])] as Transform3D) * Vector3(q.x * side, 0.04, q.y), q.z, rng)\n'
         '			elif xforms.has(int(b["id"])) and KingdomView.hurt_level(b) == 0:\n				_details(st, b, xforms[int(b["id"])], rng)\n'),
        ('const PALM_MAX := 14 ', PALMES.strip('\n') + '\nconst PALM_MAX := 60 '),
    ], 'SKIN_PALMS')


if __name__ == '__main__':
    main()
