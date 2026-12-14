"""Ajoute à une copie du jeu (C:/dev/eventail-game) de quoi dessiner les essais de plan du 14 décembre :
des bâtiments posés hors de la grille et courbés (tools/cite-sim/eventail.py), un rempart carré (plan carré).

python tools/cite-sim/patch_eventail.py C:/dev/eventail-game
Chaque fichier garde ses fins de ligne. Rejouer le script sur une copie déjà faite ne change rien.

Depuis que Steven a choisi l'éventail (14 décembre), le travail continue à la main dans C:/dev/eventail-game :
l'écran de pose en parts d'anneau (rn_place_fan, rn_cursor_fan, zone_fan.gdshader), le milieu d'un bâtiment par sa
part d'anneau (KingdomMap.center_of). Ce script ne se rejoue donc plus sur cette copie. Tout l'écart avec le jeu
d'origine (C:/dev/cite-game) est gardé dans tools/cite-sim/eventail-game.patch :
  cd C:/dev && diff -ruN --strip-trailing-cr cite-game/scripts eventail-game/scripts
"""
import os
import sys

GAME = sys.argv[1]


def patch(rel, pairs):
    path = os.path.join(GAME, rel)
    raw = open(path, "rb").read()
    crlf = b"\r\n" in raw
    text = raw.decode("utf-8").replace("\r\n", "\n")
    for old, new in pairs:
        if new in text:
            continue
        if old not in text:
            raise SystemExit(f"{rel} : introuvable\n{old}")
        text = text.replace(old, new, 1)
    if crlf:
        text = text.replace("\n", "\r\n")
    open(path, "wb").write(text.encode("utf-8"))
    print("ok", rel)


# --- La carte : le rayon du rempart en mètres, une zone carrée ---------------------------------
patch("scripts/kingdom/kingdom_map.gd", [
    ("var plan := {}\n",
     "var plan := {}\n"
     "var wall := 0.0            ## essai : le rayon du milieu du rempart, en mètres (0 : selon le rayon de la zone)\n"
     "var square := false        ## essai : une zone carrée, un rempart carré\n"),
    ("\tplan = d.get(\"plan\", {})\n",
     "\tplan = d.get(\"plan\", {})\n"
     "\twall = float(plan.get(\"wall\", 0.0))\n"
     "\tsquare = bool(plan.get(\"square\", false))\n"),
    ("func in_zone(i: int, j: int) -> bool:\n\treturn i * i + j * j <= radius * radius\n",
     "func in_zone(i: int, j: int) -> bool:\n"
     "\tif square:\n"
     "\t\treturn maxi(absi(i), absi(j)) <= radius\n"
     "\treturn i * i + j * j <= radius * radius\n"
     "\n\n"
     "## Le rayon du milieu du rempart, en mètres (le demi-côté, pour un rempart carré).\n"
     "func wall_r() -> float:\n"
     "\treturn wall if wall > 0.0 else (radius + 0.78) * CELL\n"),
])

# --- Le sable : une ouverture de carrière tournée -------------------------------------------------
patch("scripts/desert.gd", [
    ("static func carve(tri: PackedVector2Array, holes: Array[Rect2]) -> Array[PackedVector2Array]:\n",
     "## Essai : l'ouverture exacte d'une carrière tournée, par sa boîte (KingdomView._holes_for).\n"
     "static var cuts := {}\n\n"
     "static func carve(tri: PackedVector2Array, holes: Array[Rect2]) -> Array[PackedVector2Array]:\n"),
    ("\t\tvar cut := PackedVector2Array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)])\n",
     "\t\tvar cut := PackedVector2Array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)])\n"
     "\t\tif cuts.has(h):\n"
     "\t\t\tcut = cuts[h]\n"),
])

# --- La ville ---------------------------------------------------------------------------------
patch("scripts/kingdom/kingdom_view.gd", [
    # Où va le modèle.
    ("\ttall *= float(variant(b)[\"tall\"])\n\treturn Transform3D(",
     "\ttall *= float(variant(b)[\"tall\"])\n"
     "\tif b.has(\"pol\"):\n"
     "\t\tif not (key == \"mine\" and _pit):\n"
     "\t\t\trot = float(b[\"pol\"][2])\n"
     "\treturn Transform3D("),
    ("static func _core(b: Dictionary) -> Vector3:\n",
     "static func _core(b: Dictionary) -> Vector3:\n"
     "\tif b.has(\"pol\"):\n"
     "\t\treturn Vector3(float(b[\"pol\"][0]), 0, float(b[\"pol\"][1]))\n"),
    ("static func _yard(b: Dictionary) -> Rect2:\n",
     "static func _yard(b: Dictionary) -> Rect2:\n"
     "\tif b.has(\"pol\"):\n"
     "\t\tif not b.has(\"yard\"):\n"
     "\t\t\treturn Rect2()\n"
     "\t\tvar y: Array = b[\"yard\"]\n"
     "\t\tvar ys := Vector2(float(y[3]), float(y[4]))\n"
     "\t\treturn Rect2(Vector2(float(y[0]), float(y[1])) - ys * 0.5, ys)\n"),
    # Les cours des ateliers, tournées comme eux.
    ("\tvar built: bool = b[\"state\"] == \"built\"\n\tvar put := func",
     "\tvar built: bool = b[\"state\"] == \"built\"\n"
     "\tvar fan := b.has(\"yard\")\n"
     "\tvar yb := Basis(Vector3.UP, float(b[\"yard\"][2])) if fan else Basis()\n"
     "\tvar put := func"),
    ("\t\t\t\t\tput.call(\"cour_scierie\", Transform3D(xf.basis, c))\n",
     "\t\t\t\t\tput.call(\"cour_scierie\", Transform3D(yb if fan else xf.basis, c))\n"),
    ("\t\t\t\tput.call(\"cour_briqueterie\", Transform3D(Basis(), c))\n",
     "\t\t\t\tput.call(\"cour_briqueterie\", Transform3D(yb, c))\n"),
    ("\t\t\t\tput.call(\"cour_carriere\", Transform3D(Basis() if r.size.x >= r.size.y else Basis(Vector3.UP, -PI * 0.5), c))\n",
     "\t\t\t\tif fan:\n"
     "\t\t\t\t\tput.call(\"cour_carriere\", Transform3D(yb * Basis(Vector3.UP, -PI * 0.5), c))\n"
     "\t\t\t\telse:\n"
     "\t\t\t\t\tput.call(\"cour_carriere\", Transform3D(Basis() if r.size.x >= r.size.y else Basis(Vector3.UP, -PI * 0.5), c))\n"),
    ("\t\t\tif _is_pit(b) and mini(dm.x, dm.y) == 2 and maxi(dm.x, dm.y) == 3:\n",
     "\t\t\tif _is_pit(b) and mini(dm.x, dm.y) == 2 and maxi(dm.x, dm.y) == 3 and not b.has(\"pol\"):\n"),
    # L'ouverture d'une carrière tournée.
    ("\t\t\tvar c := _core(b)\n\t\t\tholes.append(Rect2(c.x - PIT_HALF, c.z - PIT_HALF, PIT_HALF * 2.0, PIT_HALF * 2.0))\n",
     "\t\t\tvar c := _core(b)\n"
     "\t\t\tif b.has(\"pol\"):\n"
     "\t\t\t\tvar turn := Basis(Vector3.UP, _pit_turn(b))\n"
     "\t\t\t\tvar poly := PackedVector2Array()\n"
     "\t\t\t\tvar box := Rect2(Vector2(c.x, c.z), Vector2.ZERO)\n"
     "\t\t\t\tfor q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:\n"
     "\t\t\t\t\tvar v := c + turn * Vector3(q.x * PIT_HALF, 0, q.y * PIT_HALF)\n"
     "\t\t\t\t\tpoly.append(Vector2(v.x, v.z))\n"
     "\t\t\t\t\tbox = box.expand(Vector2(v.x, v.z))\n"
     "\t\t\t\tDesert.cuts[box] = poly\n"
     "\t\t\t\tholes.append(box)\n"
     "\t\t\t\tcontinue\n"
     "\t\t\tholes.append(Rect2(c.x - PIT_HALF, c.z - PIT_HALF, PIT_HALF * 2.0, PIT_HALF * 2.0))\n"),
    # L'emprise au sol.
    ("\tfor b: Dictionary in list:\n\t\tvar dm := KingdomMap.dims(b)\n\t\tvar c := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), dm.x, dm.y)\n\t\tvar hx := dm.x * CELL * 0.5 + grow\n",
     "\tfor b: Dictionary in list:\n"
     "\t\tif b.has(\"box\"):\n"
     "\t\t\tvar q: Array = b[\"box\"]\n"
     "\t\t\trects.append(Rect2(float(q[0]), float(q[1]), float(q[2]) - float(q[0]), float(q[3]) - float(q[1])).grow(grow))\n"
     "\t\t\tcontinue\n"
     "\t\tvar dm := KingdomMap.dims(b)\n\t\tvar c := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), dm.x, dm.y)\n\t\tvar hx := dm.x * CELL * 0.5 + grow\n"),
    # Les bâtiments : le lot, la terre battue du chantier, la courbure.
    ("\t\tvar lot := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), dm.x, dm.y)\n\t\tbuilt_r = maxf(built_r, Vector2(lot.x, lot.z).length() + maxi(dm.x, dm.y) * CELL * 0.5)\n",
     "\t\tvar lot := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), dm.x, dm.y)\n"
     "\t\tvar pad_turn := 0.0\n"
     "\t\tif b.has(\"pol\"):\n"
     "\t\t\tlot = xf.origin\n"
     "\t\t\tpad_turn = float(b[\"pol\"][2])\n"
     "\t\t\tbuilt_r = maxf(built_r, Vector2(lot.x, lot.z).length() + mini(dm.x, dm.y) * CELL * 0.5)\n"
     "\t\telse:\n"
     "\t\t\tbuilt_r = maxf(built_r, Vector2(lot.x, lot.z).length() + maxi(dm.x, dm.y) * CELL * 0.5)\n"),
    ("\t\t\t\t\tGeo.box(pads, lot + Vector3(0, 0.02, 0), Vector3(dm.x * CELL * 0.9, 0.05, dm.y * CELL * 0.9), Geo.col(\"#d9c49e\"), 0.2)\n",
     "\t\t\t\t\tif b.has(\"pol\"):\n"
     "\t\t\t\t\t\tGeo.box(pads, lot + Vector3(0, 0.02, 0), Vector3(w * 0.9, 0.05, w * 0.9), Geo.col(\"#d9c49e\"), 0.2, pad_turn)\n"
     "\t\t\t\t\telse:\n"
     "\t\t\t\t\t\tGeo.box(pads, lot + Vector3(0, 0.02, 0), Vector3(dm.x * CELL * 0.9, 0.05, dm.y * CELL * 0.9), Geo.col(\"#d9c49e\"), 0.2)\n"),
    ("\t\tvar key := str(model.get_instance_id()) + (\"|abime\" if overlay else \"\")\n",
     "\t\tif BEND and b.has(\"pol\") and not _is_pit(b) and b[\"type\"] != \"quarry\":\n"
     "\t\t\tmodel = _bent(model, float(b[\"pol\"][3]), float(b[\"pol\"][4]), int(b[\"pol\"][5]))\n"
     "\t\tvar key := str(model.get_instance_id()) + (\"|abime\" if overlay else \"\")\n"),
    ("func _mirrored(m: Mesh) -> Mesh:\n",
     "## Essai en éventail : le modèle courbé sur sa parcelle. Elle est une part d'anneau : ses côtés suivent deux\n"
     "## rayons de la ville, sa façade un arc. `rc` : du centre de la ville au cœur du bâtiment ; `kappa` : l'angle\n"
     "## que couvre un mètre de façade ; `sgn` 1 : la porte (+z) vers dehors, -1 : vers la tour.\n"
     "static var BEND := true\n"
     "var _bends := {}\n\n"
     "func _bent(m: Mesh, rc: float, kappa: float, sgn: int) -> Mesh:\n"
     "\tvar id := \"%d|%.2f|%.5f|%d\" % [m.get_instance_id(), rc, kappa, sgn]\n"
     "\tif _bends.has(id):\n"
     "\t\treturn _bends[id]\n"
     "\tvar out := ArrayMesh.new()\n"
     "\tfor s in m.get_surface_count():\n"
     "\t\tvar a := m.surface_get_arrays(s)\n"
     "\t\tvar v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]\n"
     "\t\tvar has_n: bool = a[Mesh.ARRAY_NORMAL] != null\n"
     "\t\tvar n := PackedVector3Array()\n"
     "\t\tif has_n:\n"
     "\t\t\tn = a[Mesh.ARRAY_NORMAL]\n"
     "\t\tfor k in v.size():\n"
     "\t\t\tvar p := v[k]\n"
     "\t\t\tvar phi := p.x * kappa\n"
     "\t\t\tvar rho := rc + p.z * sgn\n"
     "\t\t\tv[k] = Vector3(rho * sin(phi), p.y, sgn * (rho * cos(phi) - rc))\n"
     "\t\t\tif has_n:\n"
     "\t\t\t\tvar q := n[k]\n"
     "\t\t\t\tvar t := phi * sgn\n"
     "\t\t\t\tn[k] = Vector3(q.x * cos(t) + q.z * sin(t), q.y, -q.x * sin(t) + q.z * cos(t))\n"
     "\t\ta[Mesh.ARRAY_VERTEX] = v\n"
     "\t\tif has_n:\n"
     "\t\t\ta[Mesh.ARRAY_NORMAL] = n\n"
     "\t\tout.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)\n"
     "\t\tout.surface_set_material(s, m.surface_get_material(s))\n"
     "\tfor key in m.get_meta_list():\n"
     "\t\tout.set_meta(key, m.get_meta(key))\n"
     "\t_bends[id] = out\n"
     "\treturn out\n\n\n"
     "func _mirrored(m: Mesh) -> Mesh:\n"),
    # Les ruines : la carrière tombée reste tournée comme elle.
    ("\t\tif kind == \"quarry\":\n\t\t\t# Le mur en équerre",
     "\t\tif kind == \"quarry\" and not r.has(\"pol\"):\n\t\t\t# Le mur en équerre"),
    # Le pavage des rues : jusqu'au rempart.
    ("\t\tvar sh := (map.radius + Rampart.MARGIN) * CELL + 1.5\n",
     "\t\tvar sh := map.wall_r() * (1.42 if map.square else 1.0) + 1.5\n"),
])

# --- Le sol de la ville -----------------------------------------------------------------------
patch("scripts/kingdom/town_ground.gd", [
    ("\tvar occ := {}\n\tfor b: Dictionary in list:\n\t\tvar dm := KingdomMap.dims(b)\n",
     "\tvar occ := {}\n\tfor b: Dictionary in list:\n\t\tif b.has(\"pol\"):\n\t\t\tcontinue\n\t\tvar dm := KingdomMap.dims(b)\n"),
    ("\t\t\t_front(st, b, occ, rng)\n\t\t\tif KingdomView.hurt_level(b) < 2:\n\t\t\t\tvar d := door_dir(b)\n\t\t\t\tdoors.append(_door_point(b, d) + Vector3(d.x, 0, d.y) * 0.35)\n",
     "\t\t\tif b.has(\"pol\"):\n"
     "\t\t\t\tif KingdomView.hurt_level(b) < 2:\n"
     "\t\t\t\t\tvar px: Array = b[\"pol\"]\n"
     "\t\t\t\t\tvar front := Vector3(sin(float(px[2])), 0, cos(float(px[2])))\n"
     "\t\t\t\t\tdoors.append(Vector3(float(px[0]), 0, float(px[1])) + front * (KingdomMap.dims(b).y * CELL * 0.5 + 0.25))\n"
     "\t\t\t\tcontinue\n"
     "\t\t\t_front(st, b, occ, rng)\n\t\t\tif KingdomView.hurt_level(b) < 2:\n\t\t\t\tvar d := door_dir(b)\n\t\t\t\tdoors.append(_door_point(b, d) + Vector3(d.x, 0, d.y) * 0.35)\n"),
    ("\t\t\tvar at := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), 1, 1)\n\t\t\tvar turn_g := Basis(Vector3.UP, door_rot(b))\n",
     "\t\t\tvar at := KingdomMap.footprint_center(int(b[\"i\"]), int(b[\"j\"]), 1, 1)\n\t\t\tvar turn_g := Basis(Vector3.UP, door_rot(b))\n"
     "\t\t\tif b.has(\"pol\"):\n"
     "\t\t\t\tat = Vector3(float(b[\"pol\"][0]), 0, float(b[\"pol\"][1]))\n"
     "\t\t\t\tturn_g = Basis(Vector3.UP, float(b[\"pol\"][2]))\n"),
    ("\tif not map.plan.is_empty():\n\t\t_block_walls(st, list, occ)\n",
     "\tif not map.plan.is_empty():\n\t\t_block_walls(st, list, occ)\n\t\t_fan_walls(st, map)\n"),
    ("\tif map.radius >= FIELDS_FROM:\n\t\t_fields(st, map, island, occ, used, built_r, rng)\n",
     "\tif map.plan.has(\"fields\"):\n"
     "\t\t_fan_fields(st, map, island, built_r, rng)\n"
     "\telif map.radius >= FIELDS_FROM:\n\t\t_fields(st, map, island, occ, used, built_r, rng)\n"),
    ("\tplan_wall_r = (map.radius + Rampart.MARGIN) * CELL + 0.6\n", "\tplan_wall_r = map.wall_r() + 0.6\n"),
    ("\tvar r_wall := (map.radius + Rampart.MARGIN) * CELL + 0.4\n", "\tvar r_wall := map.wall_r() + 0.4\n"),
    ("\tvar r_max := (map.radius + Rampart.MARGIN) * CELL - 1.9\n", "\tvar r_max := map.wall_r() - 1.9\n"),
    ("func _field(st: SurfaceTool, at: Vector3, along_x: bool, crop: String, rng: RandomNumberGenerator) -> void:\n",
     "## Essai en éventail : les murs entre deux maisons voisines, donnés par le plan (le point entre elles, puis\n"
     "## la direction de leurs façades).\n"
     "func _fan_walls(st: SurfaceTool, map: KingdomMap) -> void:\n"
     "\tvar clay := Geo.col(CLAY)\n"
     "\tfor w: Array in map.plan.get(\"walls\", []):\n"
     "\t\tvar c := Vector3(float(w[0]), 0, float(w[1]))\n"
     "\t\tvar f := Vector3(float(w[2]), 0, float(w[3]))\n"
     "\t\tvar turn := atan2(f.x, f.z)\n"
     "\t\tGeo.box(st, c + f * 0.14 + Vector3(0, 0.5, 0), Vector3(0.78, 1.0, 0.15), clay, 0.03, turn, clay.lightened(0.08))\n"
     "\t\tGeo.box(st, c + f * 1.0 + Vector3(0, 0.19, 0), Vector3(0.78, 0.46, 0.15), clay, 0.03, turn, clay.lightened(0.08))\n"
     "\n\n"
     "## Essai en éventail : les champs, sur les parcelles libres que donne le plan (x, z, lacet, lot de culture, largeur).\n"
     "func _fan_fields(st: SurfaceTool, map: KingdomMap, island, built_r: float, rng: RandomNumberGenerator) -> void:\n"
     "\tfor f: Array in map.plan.get(\"fields\", []):\n"
     "\t\tvar at := Vector3(float(f[0]), 0, float(f[1]))\n"
     "\t\tvar q := Vector2(at.x, at.z)\n"
     "\t\tif absf(map.river_offset(at)) < island.river_half(at) + 2.5:\n"
     "\t\t\tcontinue\n"
     "\t\tvar on_trail := false\n"
     "\t\tfor e in exits:\n"
     "\t\t\ton_trail = on_trail or trail_point(e, q.length(), built_r).distance_to(q) < 2.4\n"
     "\t\tif on_trail or not _claim(_box_at(at, Vector2(1.15, 1.15))):\n"
     "\t\t\tcontinue\n"
     "\t\tvar plot := int(f[3])\n"
     "\t\tvar turn := float(f[2])\n"
     "\t\tvar w := float(f[4])\n"
     "\t\tif plot % 7 == 0:\n"
     "\t\t\t_grove(st, at, rng)\n"
     "\t\t\tcontinue\n"
     "\t\tvar basis := Basis(Vector3.UP, turn)\n"
     "\t\tGeo.box(st, at + Vector3(0, 0.01, 0), Vector3(w, 0.02, 2.5), Geo.col(FIELD_SOIL), 0.0, turn)\n"
     "\t\tvar rows := 5\n"
     "\t\tfor k in rows:\n"
     "\t\t\tvar tone := Geo.col(CROP[(plot / 7) % CROP.size()]).darkened(rng.randf_range(0.0, 0.05))\n"
     "\t\t\tif plot % 2 == 0:\n"
     "\t\t\t\tGeo.box(st, at + basis * Vector3(0, 0.06, (k - (rows - 1) * 0.5) * 0.5), Vector3(w - 0.06, 0.1, 0.3), tone, 0.04, turn)\n"
     "\t\t\telse:\n"
     "\t\t\t\tGeo.box(st, at + basis * Vector3((k - (rows - 1) * 0.5) * w / 5.0, 0.06, 0), Vector3(0.3, 0.1, 2.44), tone, 0.04, turn)\n"
     "\n\n"
     "func _field(st: SurfaceTool, at: Vector3, along_x: bool, crop: String, rng: RandomNumberGenerator) -> void:\n"),
])

patch("scripts/kingdom/rampart.gd", [
    ("\tvar r := (map.radius + MARGIN) * KingdomMap.CELL\n", "\tvar r := map.wall_r()\n"),
])

patch("scripts/kingdom/kingdom_city.gd", [
    ("\t\tif arg == \"--kplain\":\n",
     "\t\tif arg == \"--knobend\":\n\t\t\tKingdomView.BEND = false   # essai en éventail : tournés vers leur rue, sans les courber\n"
     "\t\tif arg == \"--kplain\":\n"),
])

# --- Le plan carré : zone carrée, rempart carré ---------------------------------------------------
patch("scripts/kingdom/kingdom_map.gd", [
    ("func build_radius() -> float:\n\treturn radius * CELL\n",
     "func build_radius() -> float:\n\treturn radius * CELL * (1.38 if square else 1.0)\n"),
])

patch("scripts/kingdom/town_ground.gd", [
    ("\t\t\tif q.length() < KingdomView.PLAZA_R + CELL or q.length() < (map.radius - FIELD_BAND + 0.5) * CELL:\n",
     "\t\t\tvar qd := maxf(absf(q.x), absf(q.y)) if map.square else q.length()\n"
     "\t\t\tif q.length() < KingdomView.PLAZA_R + CELL or qd < (map.radius - FIELD_BAND + 0.5) * CELL:\n"),
])

patch("scripts/kingdom/rampart.gd", [
    ("\tfires.clear()\n\t# Les portes, à l'angle où chaque piste croise le mur.\n",
     "\tfires.clear()\n"
     "\tif map.square:\n"
     "\t\t_build_square(st, map, island, exits, emb, wall, top, rng)\n"
     "\t\tmesh = st.commit()\n"
     "\t\treturn\n"
     "\t# Les portes, à l'angle où chaque piste croise le mur.\n"),
    ("func _gate_tower(st: SurfaceTool, r: float, a: float, side: float, emb: int, wall: Color, top: Color) -> void:\n"
     "\tvar p := Vector3(cos(a) * r, 0, sin(a) * r)\n"
     "\tvar out := Vector3(cos(a), 0, sin(a))\n"
     "\tvar along := Vector3(-sin(a), 0, cos(a)) * side\n",
     "func _gate_tower(st: SurfaceTool, r: float, a: float, side: float, emb: int, wall: Color, top: Color, at = null) -> void:\n"
     "\tvar p := Vector3(cos(a) * r, 0, sin(a) * r)\n"
     "\tvar out := Vector3(cos(a), 0, sin(a))\n"
     "\tif at != null:\n"
     "\t\tp = at\n"
     "\tvar along := Vector3(-sin(a), 0, cos(a)) * side\n"),
    ("## Un pan de pierre : un cœur couleur de joint",
     "## Essai du plan carré : quatre pans droits, une tour ronde à chaque coin, les portes où sortent les avenues.\n"
     "func _build_square(st: SurfaceTool, map: KingdomMap, island, exits: Array[float], emb: int, wall: Color, top: Color, rng: RandomNumberGenerator) -> void:\n"
     "\tvar stone := emb >= KingdomView.EMB_STONE_WALL\n"
     "\tvar h := map.wall_r()\n"
     "\tvar gates: Array[Vector2] = []\n"
     "\tfor e in exits:\n"
     "\t\tvar d := Vector2(cos(e), sin(e))\n"
     "\t\tgates.append(d * h / maxf(absf(d.x), absf(d.y)))\n"
     "\tvar corners := [Vector2(h, h), Vector2(-h, h), Vector2(-h, -h), Vector2(h, -h)]\n"
     "\tfor s in 4:\n"
     "\t\tvar a: Vector2 = corners[s]\n"
     "\t\tvar b: Vector2 = corners[(s + 1) % 4]\n"
     "\t\tvar dir := (b - a).normalized()\n"
     "\t\tvar out := Vector2(dir.y, -dir.x)\n"
     "\t\tvar am := atan2(out.y, out.x)\n"
     "\t\tvar turn := -atan2(dir.y, dir.x)\n"
     "\t\tvar n := int((b - a).length() / 0.8)\n"
     "\t\tvar step := (b - a).length() / n\n"
     "\t\tvar keep: Array[bool] = []\n"
     "\t\tvar is_gate: Array[bool] = []\n"
     "\t\tfor k in n:\n"
     "\t\t\tvar m := a + dir * (k + 0.5) * step\n"
     "\t\t\tvar p := Vector3(m.x, 0, m.y)\n"
     "\t\t\tvar gate := false\n"
     "\t\t\tfor g in gates:\n"
     "\t\t\t\tgate = gate or m.distance_to(g) < GATE\n"
     "\t\t\tvar water: bool = absf(map.river_offset(p)) < island.river_half(p) + 1.2\n"
     "\t\t\tkeep.append(not gate and not water)\n"
     "\t\t\tis_gate.append(gate)\n"
     "\t\tvar k := 0\n"
     "\t\twhile k < n:\n"
     "\t\t\tif not keep[k]:\n"
     "\t\t\t\tk += 1\n"
     "\t\t\t\tcontinue\n"
     "\t\t\tvar run := 0\n"
     "\t\t\twhile k + run < n and keep[k + run]:\n"
     "\t\t\t\trun += 1\n"
     "\t\t\tvar p0 := a + dir * k * step\n"
     "\t\t\tvar p1 := a + dir * (k + run) * step\n"
     "\t\t\tvar mid := (p0 + p1) * 0.5\n"
     "\t\t\tif stone:\n"
     "\t\t\t\t_stone_line(st, p0, p1, run, turn, wall, top, rng)\n"
     "\t\t\telse:\n"
     "\t\t\t\tGeo.box(st, Vector3(mid.x, (H - 0.05) * 0.5, mid.y), Vector3((p1 - p0).length(), H + 0.05, T), wall, 0.0, turn, top)\n"
     "\t\t\tfor m in run:\n"
     "\t\t\t\tif (k + m) % 2 == 0:\n"
     "\t\t\t\t\tvar q := a + dir * (k + m + 0.5) * step\n"
     "\t\t\t\t\tvar pp := Vector3(q.x, H + 0.13, q.y)\n"
     "\t\t\t\t\tvar tone := wall.darkened(rng.randf_range(0.0, 0.06)) if stone else wall\n"
     "\t\t\t\t\tGeo.box(st, pp, Vector3(0.38, 0.26, T * 0.92), tone, 0.03, turn, top)\n"
     "\t\t\t\t\tif emb >= KingdomView.EMB_PENNANTS and ((k + m) / 2) % PENNANT_EVERY == 0:\n"
     "\t\t\t\t\t\t_pennant(st, pp + Vector3(0, 0.13, 0), am, 0.95, Geo.col(PENNANTS[((k + m) / 2 / PENNANT_EVERY) % PENNANTS.size()]))\n"
     "\t\t\tif k > 0 and is_gate[k - 1]:\n"
     "\t\t\t\t_gate_tower(st, 0.0, am, -1.0, emb, wall, top, Vector3(p0.x, 0, p0.y))\n"
     "\t\t\tif k + run < n and is_gate[k + run]:\n"
     "\t\t\t\t_gate_tower(st, 0.0, am, 1.0, emb, wall, top, Vector3(p1.x, 0, p1.y))\n"
     "\t\t\tk += run\n"
     "\t\t# La tour du coin, un peu plus grosse que celles des portes.\n"
     "\t\tvar c := Vector3(a.x, 0, a.y)\n"
     "\t\tif absf(map.river_offset(c)) >= island.river_half(c) + 1.2:\n"
     "\t\t\tGeo.cylinder(st, c + Vector3(0, -0.05, 0), 0.9, 0.8, H + 0.9, 12, wall, true, false, top)\n"
     "\t\t\tGeo.cylinder(st, c + Vector3(0, H + 0.85, 0), 0.88, 0.88, 0.14, 12, top, true)\n"
     "\t\t\tif stone:\n"
     "\t\t\t\tfor m in 8:\n"
     "\t\t\t\t\tvar t := TAU * (m + 0.5) / 8.0\n"
     "\t\t\t\t\tGeo.box(st, c + Vector3(cos(t) * 0.76, H + 1.09, sin(t) * 0.76), Vector3(0.26, 0.22, 0.18), wall, 0.02, -(t + PI * 0.5), top)\n"
     "\n\n"
     "## Un pan de pierre droit : le même appareil que _stone_run, en deux rangs de blocs décalés.\n"
     "func _stone_line(st: SurfaceTool, p0: Vector2, p1: Vector2, run: int, turn: float, wall: Color, top: Color, rng: RandomNumberGenerator) -> void:\n"
     "\tvar dir := (p1 - p0).normalized()\n"
     "\tvar length := (p1 - p0).length()\n"
     "\tvar mid := (p0 + p1) * 0.5\n"
     "\tGeo.box(st, Vector3(mid.x, (H - 0.02) * 0.5, mid.y), Vector3(length, H + 0.08, T - 0.06), Geo.col(JOINT), 0.0, turn)\n"
     "\tvar d := length / maxi(run, 1)\n"
     "\tvar course := (H + 0.05) * 0.5\n"
     "\tfor row in 2:\n"
     "\t\tvar y := -0.05 + row * course\n"
     "\t\tvar hgt := course - (0.04 if row == 0 else 0.0)\n"
     "\t\tfor m in range(-1, run + 1):\n"
     "\t\t\tvar b0 := maxf(m * d + d * 0.5 * row + 0.022, 0.0)\n"
     "\t\t\tvar b1 := minf((m + 1) * d + d * 0.5 * row - 0.022, length)\n"
     "\t\t\tif b1 - b0 < 0.045:\n"
     "\t\t\t\tcontinue\n"
     "\t\t\tvar c := p0 + dir * (b0 + b1) * 0.5\n"
     "\t\t\tvar tone := wall.darkened(rng.randf_range(0.0, 0.08))\n"
     "\t\t\tGeo.box(st, Vector3(c.x, y + hgt * 0.5, c.y), Vector3(b1 - b0, hgt, T), tone, 0.0, turn, top if row == 1 else tone)\n"
     "\n\n"
     "## Un pan de pierre : un cœur couleur de joint"),
])

patch("scripts/kingdom/kingdom_city.gd", [
    ("\thalf = (view.map.radius + 1.5) * KingdomMap.CELL\n\tdd = half / (tv * vs.x / vs.y)\n",
     "\thalf = (view.map.radius + 1.5) * KingdomMap.CELL * (1.3 if view.map.square else 1.0)\n\tdd = half / (tv * vs.x / vs.y)\n"),
])
