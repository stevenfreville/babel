class_name Defs
## Les règles chiffrées du jeu, au même endroit pour les équilibrer facilement.
## Les valeurs viennent du document de conception (docs/game-design.md) ; ce sont des valeurs de départ.

# --- Rythme --------------------------------------------------------------------------

## Partie rapide : tout va 90 fois plus vite (une journée de jeu en 16 minutes), et le temps
## s'arrête quand on quitte. Partie longue : le temps réel, même appli fermée.
const TEMPO_FAST := 90.0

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
const START_RES := {FOOD: 100.0, BRICKS: 200.0, BITUMEN: 60.0, COPPER: 0.0}
const START_POP := 20
## Le chantier ne prend que les briques au-dessus de cette part du stockage : il en reste pour bâtir et renforcer.
const SITE_RESERVE := 0.25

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
## Les ouvriers remplissent les postes un par un, dans cet ordre : la nourriture d'abord.
const JOB_ORDER: Array[String] = ["ferme", "briqueterie", "puits", "mine", "loge"]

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
const UPGRADE_COST := [{}, {BRICKS: 250, COPPER: 25}, {BRICKS: 1000, COPPER: 100}]
const SITE_CAP := 60          ## au plus 60 bâtisseurs sur le chantier

# --- Tour ----------------------------------------------------------------------------

const FLOOR_GROWTH := 1.12
const FLOOR_BRICKS := 50.0    ## briques de l'étage n : 50 x 1,12^n
const FLOOR_BITUMEN := 20.0
const FLOOR_WORK := 100.0     ## travail de l'étage n en « bâtisseur-minutes » : 10 min x 10 bâtisseurs x 1,12^n
const SOLIDITY := 30.0        ## solidité de départ (et maximum, pour l'instant)
const SAVED_AT := 15.0        ## une tour qui chancelle est sauvée à 15 points
const REPAIR := 0.4           ## points rendus par maçon et par heure...
const REPAIR_MAX := 2.0       ## ... mais pas plus de 2 par heure : la place manque sur les échafaudages
const REPAIR_BRICKS := 5.0    ## briques par point réparé
const URGENT := 2.0           ## quand la tour chancelle, les maçons travaillent 2 fois plus vite

# --- Menace et calamités -------------------------------------------------------------

const CALM := 7200.0          ## 2 heures calmes au début de chaque partie
const OMEN := 3600.0          ## un présage 1 heure avant
const QUAKE_RADIUS := 5.0     ## rayon du séisme, en cases
const QUAKE_TOWER := 12.0     ## dégâts sur la tour, à force 1
const MAX_HIT := 25.0         ## filet de sécurité : jamais plus de 25 points par calamité
const MAX_DEATHS := 0.15      ## ni plus de 15 % des habitants
const REINFORCE_BRICKS := 30.0   ## Renforcer coûte 30 briques x force
const REINFORCE_CUT := 0.25      ## et retire 25 % des dégâts
## L'élan et la ferveur se comptent sur au moins 50 habitants : quelques bâtisseurs
## dans un hameau ne font pas exploser la Menace.
const MENACE_POP := 50.0
const FERVOR_MAX := 25.0
const REPELLED_HIT := 5.0     ## une calamité est repoussée sous 5 points de dégâts sur la tour...
const REPELLED_DEATHS := 0.05 ## ... et sous 5 % des habitants

# --- Bonus d'étage et voies -------------------------------------------------------------

const VOIES: Array[String] = ["batisseur", "artisan", "pretre", "macon"]
const VOIE_NAMES := {"batisseur": "Bâtisseur", "artisan": "Artisan", "pretre": "Prêtre", "macon": "Maçon"}
const PALIERS: Array[int] = [5, 12, 20]   ## cartes d'une même voie pour débloquer ses effets
const VOIE_STEPS := {
	"batisseur": ["Le chantier accueille 90 bâtisseurs au lieu de 60", "L'élan est divisé par deux", "Étages 20 % plus rapides"],
	"artisan": ["Production +15 %", "Étages 20 % moins chers", "Réparation +30 %"],
	"pretre": ["Ferveur max +10", "Une calamité sur 4 est détournée", "Chaque prêtre compte 1,5 fois, ferveur max +10"],
	"macon": ["Une calamité ne retire jamais plus de 20 points à la tour", "Réparation +20 %", "Une fois par partie, la tour chancelle sans tomber"],
}
const CARDS := {
	"bras": {"name": "Bras solides", "voie": "batisseur", "text": "Bâtisseurs +1 % de vitesse"},
	"recrues": {"name": "Recrues", "voie": "batisseur", "text": "3 ouvriers deviennent bâtisseurs tout de suite"},
	"mortier": {"name": "Mortier frais", "voie": "batisseur", "text": "L'étage en chantier coûte 30 % de moins"},
	"fours": {"name": "Fours chauds", "voie": "artisan", "text": "Production +1 %"},
	"greniers": {"name": "Greniers pleins", "voie": "artisan", "text": "La nourriture remplit les greniers"},
	"livraison": {"name": "Livraison", "voie": "artisan", "text": "Briques et bitume remplissent les entrepôts"},
	"vocations": {"name": "Vocations", "voie": "pretre", "text": "2 ouvriers deviennent prêtres tout de suite"},
	"benediction": {"name": "Bénédiction", "voie": "pretre", "text": "La prochaine calamité est 20 % moins forte"},
	"humilite": {"name": "Humilité", "voie": "pretre", "text": "Menace −1, dans la limite de la ferveur max"},
	"maconnerie": {"name": "Maçonnerie", "voie": "macon", "text": "Solidité de la tour +5"},
	"pierre": {"name": "Pierre de taille", "voie": "macon", "text": "Solidité max de la tour +1"},
}


## Les premiers étages vont vite : l'étage 2 coûte et dure le quart d'un étage normal,
## puis l'écart se resserre jusqu'à l'étage 15.
static func early(n: int) -> float:
	return clampf(0.2 + 0.8 * float(n - 1) / 14.0, 0.2, 1.0)


static func floor_cost(n: int) -> Dictionary:
	var g := pow(FLOOR_GROWTH, n) * early(n)
	return {BRICKS: FLOOR_BRICKS * g, BITUMEN: FLOOR_BITUMEN * g}


static func floor_work(n: int) -> float:
	return FLOOR_WORK * pow(FLOOR_GROWTH, n) * early(n)


## Usure : 10 x jours x (1 + jours). 20 le 1er jour, 60 le 2e, 120 le 3e.
static func wear(seconds: float) -> float:
	var d := seconds / 86400.0
	return 10.0 * d * (1.0 + d)


## Intervalle moyen entre deux calamités, en secondes : 8 h à Menace 0, jamais moins de 2 h.
static func interval(menace: float) -> float:
	return maxf(2.0 * 3600.0, 8.0 * 3600.0 / (1.0 + maxf(menace, 0.0) / 80.0))


## Force d'une calamité : faible quand la Menace est basse, x2,8 à Menace 50.
static func force(menace: float) -> float:
	return 0.3 + maxf(menace, 0.0) / 20.0


static func parcel_cost(n_unlocked: int) -> Dictionary:
	var g := pow(1.5, n_unlocked)
	return {FOOD: roundf(80.0 * g), BRICKS: roundf(80.0 * g)}
