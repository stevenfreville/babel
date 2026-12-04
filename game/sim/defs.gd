class_name Defs
## Les règles chiffrées du jeu, au même endroit pour les équilibrer facilement.
## Les valeurs viennent du document de conception (docs/game-design.md) ; ce sont des valeurs de départ.

# --- Carte ---------------------------------------------------------------------------

const N := 30            ## la carte fait N x N cases
const CELL := 2.5        ## taille d'une case, en mètres
const CENTER := 15       ## case du centre de la tour
const START_MIN := 9     ## zone ouverte au départ : cases 9 à 20 (12 x 12)
const START_MAX := 20
const PARCEL := 6        ## les parcelles à débloquer font 6 x 6 cases
const PARCEL_ORIGIN := 3 ## les parcelles sont alignées sur la zone de départ
const TOWER_HALF := 2    ## la tour occupe 5 x 5 cases autour du centre (le modèle 3D est plus large que 3 x 3)

enum T { PLAIN, RIVER, CLAY, BITUMEN, ROCK }

# --- Ressources ----------------------------------------------------------------------

const FOOD := "nourriture"
const BRICKS := "briques"
const BITUMEN := "bitume"
const COPPER := "cuivre"
const RES: Array[String] = [FOOD, BRICKS, BITUMEN, COPPER]
const RES_NAMES := {FOOD: "Nourriture", BRICKS: "Briques", BITUMEN: "Bitume", COPPER: "Cuivre"}
const BASE_STOCK := {FOOD: 200.0, BRICKS: 300.0, BITUMEN: 150.0, COPPER: 60.0}

# --- Bâtiments -----------------------------------------------------------------------
# size : côté en cases ; cost : prix ; home : places de logement ; jobs : postes d'ouvriers ;
# makes / rate : ressource produite et débit par ouvrier et par heure ; stock : capacité en plus ;
# terrain : terrain obligatoire ; bonus : terrain qui donne +50 %.

const BUILD_TIME := 60.0   ## une maison se construit en 1 minute

const B := {
	"maison": {"name": "Maison", "size": 1, "cost": {BRICKS: 20}, "home": 5,
		"info": "Loge 5 habitants"},
	"ferme": {"name": "Ferme", "size": 2, "cost": {BRICKS: 25}, "jobs": 4, "makes": FOOD, "rate": 5.0,
		"bonus": "rive", "info": "Nourriture. +50 % au bord du fleuve"},
	"briqueterie": {"name": "Briqueterie", "size": 1, "cost": {BRICKS: 30}, "jobs": 3, "makes": BRICKS, "rate": 20.0,
		"bonus": T.CLAY, "info": "Briques. +50 % sur l'argile"},
	"puits": {"name": "Puits de bitume", "size": 1, "cost": {BRICKS: 30}, "jobs": 3, "makes": BITUMEN, "rate": 20.0,
		"terrain": T.BITUMEN, "info": "Bitume. Seulement sur un gisement"},
	"mine": {"name": "Mine de cuivre", "size": 1, "cost": {BRICKS: 40}, "jobs": 3, "makes": COPPER, "rate": 5.0,
		"terrain": T.ROCK, "info": "Cuivre. Seulement sur la rocaille"},
	"grenier": {"name": "Grenier", "size": 2, "cost": {BRICKS: 40}, "stock": {FOOD: 400.0},
		"info": "+400 de nourriture en réserve"},
	"entrepot": {"name": "Entrepôt", "size": 2, "cost": {BRICKS: 50}, "stock": {BRICKS: 400.0, BITUMEN: 300.0, COPPER: 150.0},
		"info": "Plus de briques, de bitume et de cuivre en réserve"},
	"loge": {"name": "Loge des maçons", "size": 1, "cost": {BRICKS: 40, COPPER: 5}, "jobs": 3,
		"info": "Les maçons réparent la tour"},
	"temple": {"name": "Temple", "size": 2, "cost": {}, "fixed": true, "info": "On y forme les prêtres"},
}
## Ordre des cartes dans le menu Construire.
const BUILD_MENU: Array[String] = ["maison", "ferme", "briqueterie", "puits", "mine", "grenier", "entrepot", "loge"]

# --- Habitants -----------------------------------------------------------------------

const EAT := 1.0              ## nourriture par habitant et par heure
const GROWTH_EVERY := 300.0   ## 1 habitant de plus toutes les 5 minutes, s'il y a de la place et à manger
const FAMINE_LOSS := 0.05     ## en famine, 5 % des habitants partent chaque heure

## Niveaux du chantier (bâtisseurs) et du temple (prêtres) : formation en secondes, efficacité.
const LEVELS := [
	{"builder": "Apprenti", "builders": "Apprentis", "priest": "Novice", "priests": "Novices", "time": 600.0, "eff": 0.5},
	{"builder": "Bâtisseur", "builders": "Bâtisseurs", "priest": "Prêtre", "priests": "Prêtres", "time": 3600.0, "eff": 1.0},
	{"builder": "Maître bâtisseur", "builders": "Maîtres bâtisseurs", "priest": "Grand prêtre", "priests": "Grands prêtres", "time": 10800.0, "eff": 1.5},
]
const UPGRADE_COST := [{}, {BRICKS: 300, COPPER: 30}, {BRICKS: 1500, COPPER: 150}]
const SITE_CAP := 60          ## au plus 60 bâtisseurs sur le chantier

# --- Tour ----------------------------------------------------------------------------

const FLOOR_GROWTH := 1.12
const FLOOR_BRICKS := 50.0    ## briques de l'étage n : 50 x 1,12^n
const FLOOR_BITUMEN := 20.0
const FLOOR_WORK := 100.0     ## travail de l'étage n en « bâtisseur-minutes » : 10 min x 10 bâtisseurs x 1,12^n
const SOLIDITY := 30.0        ## solidité de départ (et maximum, pour l'instant)
const SAVED_AT := 15.0        ## une tour qui chancelle est sauvée à 15 points
const REPAIR := 0.06          ## points rendus par maçon et par heure
const REPAIR_BRICKS := 5.0    ## briques par point réparé

# --- Menace et calamités -------------------------------------------------------------

const CALM := 7200.0          ## 2 heures calmes au début de chaque partie
const OMEN := 3600.0          ## un présage 1 heure avant
const QUAKE_RADIUS := 5.0     ## rayon du séisme, en cases
const QUAKE_TOWER := 12.0     ## dégâts sur la tour, à force 1
const MAX_HIT := 25.0         ## filet de sécurité : jamais plus de 25 points par calamité
const MAX_DEATHS := 0.15      ## ni plus de 15 % des habitants
const REINFORCE_BRICKS := 30.0   ## Renforcer coûte 30 briques x force
const REINFORCE_CUT := 0.4       ## et retire 40 % des dégâts


static func floor_cost(n: int) -> Dictionary:
	var g := pow(FLOOR_GROWTH, n)
	return {BRICKS: FLOOR_BRICKS * g, BITUMEN: FLOOR_BITUMEN * g}


static func floor_work(n: int) -> float:
	return FLOOR_WORK * pow(FLOOR_GROWTH, n)


## Usure : 10 x jours x (1 + jours / 5).
static func wear(seconds: float) -> float:
	var d := seconds / 86400.0
	return 10.0 * d * (1.0 + d / 5.0)


## Intervalle moyen entre deux calamités, en secondes.
static func interval(menace: float) -> float:
	return maxf(3.0 * 3600.0, 8.0 * 3600.0 / (1.0 + maxf(menace, 0.0) / 80.0))


static func force(menace: float) -> float:
	return 1.0 + maxf(menace, 0.0) / 20.0


static func parcel_cost(n_unlocked: int) -> Dictionary:
	var g := pow(1.5, n_unlocked)
	return {FOOD: roundf(80.0 * g), BRICKS: roundf(80.0 * g)}
