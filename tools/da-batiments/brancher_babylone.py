"""Branche Babylone émaillée dans les scripts du jeu : la ceinture de lions de la tour, les merlons du rempart.

  python tools/da-batiments/brancher_babylone.py <dossier du jeu>
Rejouable : un remplacement déjà fait est sauté, un texte introuvable arrête tout avant d'écrire le fichier.
Les bâtiments n'ont besoin de rien : tools/blender/babylone.py sort les mêmes fichiers que la famille.
Avant : la tuile, python tools/da-batiments/frise_tour.py <jeu>/textures/babylone_frise.png. Après : Godot --import.
"""
import sys

root = sys.argv[1]


def edit(path, subs):
    s = open(path, encoding="utf-8", newline="").read()
    nl = "\r\n" if "\r\n" in s else "\n"
    s = s.replace("\r\n", "\n")
    for a, b in subs:
        if b in s:
            continue
        assert a in s, (path, a)
        s = s.replace(a, b, 1)
    open(path, "w", encoding="utf-8", newline="").write(s.replace("\n", nl))


BANDES = '''## Babylone émaillée (docs/da-batiments.md) : une ceinture de briques lapis aux lions d'or, un étage sur trois.
## Le jeu la pose devant le tambour, elle n'est pas cuite dans tower.glb : la tour n'est pas à recuire, et « un sur
## trois » se compte en étages du jeu, pas en étages cuits. Sa tuile : tools/da-batiments/frise_tour.py.
const BAND_EVERY := 3
const BAND_Y := Vector2(0.5, 1.25)   ## son bas et son haut dans l'étage, sous la couronne
const BAND_OUT := 0.12               ## son relief : les briques qui dépassent du tambour restent dessous
const BAND_EDGE := 0.045             ## son chanfrein
const BAND_TILE := 1.5               ## un lion et son vide, en mètres (la largeur de la tuile)
const BAND_TEX := "res://textures/babylone_frise.png"
static var _band_mat: ShaderMaterial


static func _add_lion_bands(out: ArrayMesh, tower: Tower, only := -1) -> void:
	if tower.floors < 2 or not ResourceLoader.exists(BAND_TEX):
		return
	if _band_mat == null:
		var img := (load(BAND_TEX) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		var src := StandardMaterial3D.new()
		src.albedo_texture = ImageTexture.create_from_image(img)
		_band_mat = _clay(src)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)    # pas une lampe (l'alpha de la couleur de sommet, clay.gdshaderinc)
	var vc := BAND_EDGE / (BAND_Y.y - BAND_Y.x)
	for i in range(1, tower.floors, BAND_EVERY):
		if only >= 0 and i != only:
			continue   # la tour étage par étage (tower_floors) : la ceinture de cet étage seulement
		var wall := tower.floor_radius(i) * 1.014 - 0.02    # le tambour, son ventre compris, un peu en dedans
		var r := wall + 0.02 + BAND_OUT
		var lions := maxi(roundi(TAU * r / BAND_TILE), 3)
		var seg := maxi(ceili(TAU / lions / 0.17), 1)        # des pans de 10° au plus
		var y0 := i * Tower.H + BAND_Y.x
		var y1 := i * Tower.H + BAND_Y.y
		# Le profil, du bas au haut : (rayon, hauteur, v de la tuile).
		var prof := [Vector3(wall, y0, 1.0), Vector3(r, y0 + BAND_EDGE, 1.0 - vc), Vector3(r, y1 - BAND_EDGE, vc), Vector3(wall, y1, 0.0)]
		for t in lions:
			for s in seg:
				var a := TAU * (t + float(s) / seg) / lions
				var b := TAU * (t + float(s + 1) / seg) / lions
				var da := Vector3(cos(a), 0, sin(a))
				var db := Vector3(cos(b), 0, sin(b))
				var ua := float(s) / seg
				var ub := float(s + 1) / seg
				for k in 3:
					var p: Vector3 = prof[k]
					var q: Vector3 = prof[k + 1]
					# La normale du pan : droite sur la face, vers le haut ou le bas sur un chanfrein.
					var slope := Vector2(q.y - p.y, p.x - q.x).normalized()
					var na := da * slope.x + Vector3.UP * slope.y
					var nb := db * slope.x + Vector3.UP * slope.y
					var pts := [da * p.x + Vector3.UP * p.y, db * p.x + Vector3.UP * p.y, db * q.x + Vector3.UP * q.y, da * q.x + Vector3.UP * q.y]
					var uvs := [Vector2(ua, p.z), Vector2(ub, p.z), Vector2(ub, q.z), Vector2(ua, q.z)]
					var nrm := [na, nb, nb, na]
					for c in [0, 1, 2, 0, 2, 3]:
						st.set_normal(nrm[c])
						st.set_uv(uvs[c])
						st.add_vertex(pts[c])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	out.surface_set_material(out.get_surface_count() - 1, _band_mat)


'''


def tour(path):
    """La ceinture dans models.gd : l'appel dans tower_body (la tour en un bloc, pour la démo), la boucle dans
    tower_floors (la tour étage par étage du jeu), puis les constantes et la fonction."""
    s = open(path, encoding="utf-8", newline="").read()
    nl = "\r\n" if "\r\n" in s else "\n"
    s = s.replace("\r\n", "\n")
    mat = '(p["mesh"] as ArrayMesh).surface_get_material(p["surface"]))\n'
    for avant, apres in (
        ("\t\tout.surface_set_material(out.get_surface_count() - 1, " + mat + "\tout.set_meta(\"model\", true)\n",
         "\t\tout.surface_set_material(out.get_surface_count() - 1, " + mat + "\t_add_lion_bands(out, tower)\n\tout.set_meta(\"model\", true)\n"),
        ("\t\tm.surface_set_material(m.get_surface_count() - 1, " + mat + "\treturn out\n",
         "\t\tm.surface_set_material(m.get_surface_count() - 1, " + mat
         + "\tfor i in range(1, tower.floors, BAND_EVERY):\n\t\t_add_lion_bands(out[i], tower, i)\n\treturn out\n"),
    ):
        if apres in s:
            continue
        assert s.count(avant) == 1, (path, avant)
        s = s.replace(avant, apres)
    if "static func _add_lion_bands" not in s:
        ancre = "## Les étages cuits de `tower`"
        assert s.count(ancre) == 1, (path, ancre)
        s = s.replace(ancre, BANDES + ancre)
    open(path, "w", encoding="utf-8", newline="").write(s.replace("\n", nl))


tour(root + "/scripts/models.gd")

MERLON = """

## Babylone émaillée : un merlon à trois marches, arêtes vives, comme ceux des toits (tools/blender/babylone.py).
## p : le milieu de sa base, size : sa largeur, sa hauteur, son épaisseur.
static func _merlon(st: SurfaceTool, p: Vector3, size: Vector3, rot: float, color: Color, top: Color) -> void:
	for k in 3:
		Geo.box(st, p + Vector3(0, size.y * (k + 0.5) / 3.0, 0), Vector3(size.x * (3 - k) / 3.0, size.y / 3.0, size.z), color, 0.0, rot, top)
"""

edit(root + "/scripts/kingdom/rampart.gd", [
    ("""				var p := Vector3(cos(am) * r, H + 0.13, sin(am) * r)
				var tone := wall.darkened(rng.randf_range(0.0, 0.06)) if stone else wall
				Geo.box(st, p, Vector3(0.38, 0.26, T * 0.92), tone, 0.03, -(am + PI * 0.5), top)
				if emb >= KingdomView.EMB_PENNANTS and ((idx + m) / 2) % PENNANT_EVERY == 0:
					_pennant(st, p + Vector3(0, 0.13, 0), am, 0.95,""",
     """				var p := Vector3(cos(am) * r, H, sin(am) * r)
				var tone := wall.darkened(rng.randf_range(0.0, 0.06)) if stone else wall
				_merlon(st, p, Vector3(0.54, 0.3, T * 0.92), -(am + PI * 0.5), tone, top)
				if emb >= KingdomView.EMB_PENNANTS and ((idx + m) / 2) % PENNANT_EVERY == 0:
					_pennant(st, p + Vector3(0, 0.3, 0), am, 0.95,"""),
    ("""			Geo.box(st, p + Vector3(cos(t) * 0.64, H + 0.99, sin(t) * 0.64), Vector3(0.24, 0.22, 0.18), wall, 0.02, -(t + PI * 0.5), top)""",
     """			_merlon(st, p + Vector3(cos(t) * 0.64, H + 0.88, sin(t) * 0.64), Vector3(0.28, 0.24, 0.18), -(t + PI * 0.5), wall, top)"""),
    ("\n\n## Monte du sable : le mur grandit", MERLON + "\n\n## Monte du sable : le mur grandit"),
])
print("ok")
