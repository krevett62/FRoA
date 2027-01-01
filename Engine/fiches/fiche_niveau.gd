class_name DonjonEtage
extends Resource

@export_group("Identité de l'étage")
## L'identifiant de l'étage (le slug) : celui que les connexions entre étages et les sauvegardes citent.
@export var id_etage: String = "donjon_niv_1"
## Le nom que le joueur lit (« Niveau 1 »).
@export var nom_affiche: String = Traduction.texte("ETAGE_STRING_TEXT")
## Le type de ZONE de cet étage (`GameConstants.TYPE_ZONE` : donjon, extérieur…).
@export var type: int = GameConstants.TYPE_ZONE.DONJON
## Les fonds de combat possibles dans cet étage : un est tiré au hasard à chaque rencontre.
@export var battle_backgrounds: Array[Texture2D]
## Le terrain du combat tactique de cet étage : une `FicheTerrainCombat` du catalogue
## (`res://Resources/TerrainsCombat`) — le fond ET la grille du combat : murs, terrains difficiles, taille.
## C'est la RESSOURCE elle-même, comme `FicheRegion.terrain_combat` et `FicheMission.terrain`, et non son
## identifiant : déplacer ou renommer le `.tres` ne casse plus aucun lien.
##
## NULLE (le défaut) = l'étage joue sur l'arène par défaut (`TerrainsDeCombat.arene_par_defaut`). Voir
## `CombatTactique._terrain_declare_par_le_lieu`, la seule règle de choix.
@export var terrain_combat: FicheTerrainCombat = null
## Temps qui passe à chaque PAS dans cet étage, en minutes : c'est ce qui fait tomber la nuit sous terre.
## La valeur par défaut vit dans GameConstants (MINUTES_PAR_PAS), avec le rythme de fatigue.
@export var minutes_par_pas: float = GameConstants.MINUTES_PAR_PAS

@export_group("Architecture & Navigation (Codes séparés par des espaces)")
# Un code est UN MOT : une à trois lettres (voire plus), ce qui multiplie les objets, les murs et les
# variantes. La LISTE des codes et leur sens vivent dans `CodesDonjon`, lus par FAMILLE (voir cette classe).
# '#' mur | '#T' mur à torche | '.' sol | 'E' sortie vers le Hub
# 'P' porte | 'PV' porte verrouillée | 'C' coffre ('C1', 'C2'… variantes)
# 'S' escalier qui descend | 'M' escalier qui remonte | 'B' boss | 'T' téléporteur
## La GRILLE DE L'ÉTAGE : une ligne de texte par rangée, chaque case portant un CODE de `CodesDonjon`.
@export var carte_grille: Array[String] = [
	"#  #  #  #  #  #  #  #  #",
	"#  E  .  .  #T .  .  .  #",
	"#  #  .  #  #  .  #  .  #",
	"#  #  .  .  P  .  #  C  #",
	"#  .  #  #  #  #  #  .  #",
	"#  .  .  .  .  .  .  .  #",
	"#  .  #  #  #  .  #  #  #",
	"#  C  .  .  #  .  .  S  #",
	"#  #  #  #  #  #  #  #  #"
]
## La case où l'on arrive dans cet étage quand rien d'autre ne le dit (voir les connexions ci-dessous).
@export var position_arrivee_defaut: Vector2i = Vector2i(1, 1)
## Le sens dans lequel on regarde en arrivant (0 = Nord, 1 = Est, 2 = Sud, 3 = Ouest).
@export var direction_arrivee_defaut: int = 1 # 0=Nord, 1=Est, 2=Sud, 3=Ouest

@export_group("Connexions (Escaliers)")
## Le `.tres` de l'étage SUIVANT, celui que l'escalier montant mène. Vide = il n'existe pas.
@export_file("*.tres") var chemin_etage_superieur: String = ""
## La case où l'on arrive dans cet étage-là.
@export var pos_arrivee_superieur: Vector2i = Vector2i(1, 1)

## Le `.tres` de l'étage PRÉCÉDENT, celui que l'escalier descendant mène. Vide = il n'existe pas.
@export_file("*.tres") var chemin_etage_inferieur: String = ""
## La case où l'on arrive dans cet étage-là.
@export var pos_arrivee_inferieur: Vector2i = Vector2i(1, 1)

@export_group("Liaisons par case (escaliers / monte-charge)")
## ⭐ LES LIAISONS PROPRES À UNE CASE : `{ Vector2i: Array[Dictionary] }`, une entrée par case, chaque
## destination étant `{ "chemin": String, "arrivee": Vector2i }` (l'étage cible et la case d'arrivée DANS CET
## ÉTAGE-LÀ). Une case qui en porte une liste est PRIORITAIRE sur les Connexions (Escaliers) globales de
## l'étage : une seule destination = on y va directement, plusieurs = le joueur choisit (monte-charge).
## Vide pour cette case = elle suit les Connexions (Escaliers) de l'étage.
@export var connexions_cases: Dictionary = {}

@export_group("Rencontres de l'étage")
## ⭐⭐⭐ LA FICHE DE RENCONTRE PAR DÉFAUT de l'étage (voir `FicheRencontre`) — la MÊME ressource que celles
## que la carte du monde tire (événements de voyage, sites, camp troublé) : tout le jeu tire sur les mêmes
## fiches, rangées dans `res://Resources/Encounters`.
##
## C'est la fiche PAR DÉFAUT : partout où aucune zone de rencontre n'est peinte (voir `tables_rencontres`
## et `zones_rencontres`), l'étage tire dans celle-ci.
##
## ⚠️ Son TRÉSOR ne sert qu'aux rencontres aléatoires de l'étage. Un coffre, un événement ou un boss passe
## par le trésor de l'étage (groupe « Trésor de l'étage » ci-dessous), jamais par celui-ci (voir
## `ButinDuCombat`).
@export var table_rencontre: FicheRencontre
## LES ZONES DE RENCONTRE DE L'ÉTAGE : les fiches de rencontre que l'on peut PEINDRE sur la grille (map
## creator, « Zones de rencontre »). Chaque zone porte SA fiche — rencontres et trésor de rencontre — et une
## case peinte l'emporte sur `table_rencontre`. Index dans ce tableau = numéro de zone - 1.
##
## VIDE (le défaut) : tout l'étage tire dans `table_rencontre`, exactement comme avant.
@export var tables_rencontres: Array[FicheRencontre] = []
## LES CASES PEINTES, par zone : `{ Vector2i: int }`, la case puis l'INDEX de sa fiche dans
## `tables_rencontres` (0 = la première zone). Une case absente n'appartient à aucune zone et retombe sur
## `table_rencontre`.
##
## La zone vit À CÔTÉ du code de la case, jamais dedans : le code (« . », « # », « P »…) porte le
## déplacement, la vue, la mini-carte et les événements, et doit rester lisible tel quel.
@export var zones_rencontres: Dictionary = {}
## La chance de rencontre gagnée à CHAQUE pas, en pour cent (2 = +2 % par pas, comme le dit le commentaire ci-dessus).
@export var taux_rencontre_par_pas: int = 2 # +2% de chance par pas
## LA SURPRISE DES COMBATS DE L'ÉTAGE : `true` (le défaut), le jet de surprise se jette à chaque rencontre
## aléatoire ; `false`, PERSONNE n'est surpris (la manche s'ouvre sur la planification).
##
## C'est un réglage de l'ÉTAGE, pas de la fiche (`FicheRencontre` ne le porte pas) : la même table peut servir
## ici et ailleurs avec un autre choix. Il vaut pour la `table_rencontre` ET pour toutes les zones peintes
## (`tables_rencontres`). La salle d'un gardien, elle, reste sans surprise ni fuite quoi qu'il arrive
## (voir `Donjon._lancer_combat_du_donjon`).
@export var surprise_possible: bool = true
## LA FUITE DES COMBATS DE L'ÉTAGE : `true` (le défaut), le joueur peut tenter de fuir une rencontre
## aléatoire au début d'une manche ; `false`, la fuite est INTERDITE (le bouton Fuir reste affiché, son clic
## écrit « Impossible de fuir ce combat ! » et la manche se résout comme une fuite ratée).
##
## Réglage de l'ÉTAGE comme `surprise_possible` : il vaut pour la `table_rencontre` ET pour les zones peintes,
## jamais pour la salle d'un gardien.
@export var fuite_possible: bool = true

@export_group("Trésor de l'étage (repli des coffres, événements et boss)")
## ⭐⭐⭐ LE TRÉSOR DE L'ÉTAGE : le REPLI des coffres, des événements et des combats de gardien — JAMAIS des
## rencontres aléatoires (celles-ci tirent le trésor de leur `FicheRencontre`, voir `ButinDuCombat`).
##
## C'est le MÊME bloc que `FicheEntite`, `FichePlaceable` et `FicheRencontre` — `goldvalue`, `fiche_tresor`,
## `chance_de_tresor`, `tirages_de_tresor`, `table_de_tresor` — et la règle unique de `Butin` : l'or tombe
## TOUJOURS quand le trésor est tiré, les entrées « toujours » aussi, la chance ne décide que des TIRAGES.
##
## L'or de l'étage : une expression de dés (« 2d6 ») ou un nombre. Vide = rien. « 0 » ne compte pas comme
## un or déclaré (voir `Butin.or_est_declare`).
@export var goldvalue: String = ""
## La table de trésor PARTAGÉE que l'étage peut donner (`res://Resources/Treasures`), à la place d'une
## table à lui. Le spécifique prime : une `table_de_tresor` propre (au moins une entrée) l'ignore, et avec
## elle sa chance et ses tirages.
@export var fiche_tresor: FicheTresor = null
## La CHANCE, EN POUR CENT, que les OBJETS de la table soient tirés (0 = jamais, 100 = toujours). L'or, lui,
## tombe de toute façon.
@export_range(0, 100, 1) var chance_de_tresor: int = 100
## Combien de tirages dans la table : une expression de dés (« 1d1 » = un seul).
@export var tirages_de_tresor: String = "1d1"
## La PROPRE table de trésor de l'étage — même forme que `FicheEntite.table_de_tresor` et
## `FicheRencontre.table_de_tresor` :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « poids » 0 = JAMAIS ; « toujours » true = donné à CHAQUE fois, sans tirage.
@export var table_de_tresor: Array[Dictionary] = []
# Rencontres fixes : `{ Vector2i: Array[Dictionary] }` — la case de l'étage, puis une entrée par groupe :
#   `{ "fiche": FicheEntite, "quantite": int, "distance": GameConstants.Distance }`
#   • « fiche »    : la ressource de la créature (obligatoire) ;
#   • « quantite » : combien d'exemplaires, un int ;
#   • « distance » : où ils se placent — l'énuméré `GameConstants.Distance` (CLOSE, MOYENNE, LOINTAINE…),
#                    pas un nombre de cases.
## Les RENCONTRES FIXES de l'étage : par case (`Vector2i`), la liste des groupes qui s'y tiennent (forme
## ci-dessus).
@export var rencontres_fixes: Dictionary = {}
# Événements de case : `{ Vector2i: Dictionary }`, la clé étant la case. Le sens dépend de la clé
# « type » (« TEXTE », « TELEPORTEUR », « PORTE_VERROUILLEE », « PIEGE », « PASSAGE_SECRET »,
# « PLACEABLE », « COFFRE_VERROUILLE »…) ; tout se relit par `CaseDonjon`, passage unique.
#   • « message »           : ce qu'on lit en arrivant dessus ;
#   • « vers »              : Vector2i, la case d'arrivée (TELEPORTEUR, PASSAGE_SECRET) ;
#   • « difficulte »        : int, la difficulté CIBLE (DD d'un piège, d'un passage secret), et le seuil de
#                             détection par défaut ; une chose CACHÉE la porte et donne un INDICE au check
#                             passif, l'inspection (bouton Fouiller) la RÉVÈLE ;
#   • « seuil_detection » / « seuil_desamorcage » : int, pour REPÉRER / DÉSAMORCER (sinon : seuil de
#                             détection + un malus) ;
#   • « indice » / « description » : ce que dit le check passif / l'inspection réussie ;
#   • « degats » (expression de dés, « 1d4 »), « type_degats » (GameConstants.TypeDegats), « statut_inflige »
#     (identifiant d'un état du catalogue `Statuts`), « cible » (GameConstants.Target, ALL = toute la troupe) :
#     le piège de la case ;
#   • « competence »        : la compétence qui crochète (défaut : le crochetage) ;
#   • « cle_requise »       : l'identifiant de l'objet qui ouvre (ancien nom « item_requis », toujours lu).
#
# La FORME RESSOURCE prime sur tout ce qui précède (`CaseDonjon` l'interroge d'abord) :
#   « placeable » (ancien nom « objet ») : FichePlaceable ; « piege » (ancien nom « trap ») : FichePiege.
# Si une case porte les deux, c'est le PIÈGE qui répond en premier (`get_type`) : un coffre piégé se FOUILLE.
#
# Un piège ne se déclenche qu'une fois (voir Engine/piege.gd et GameState.pieges_declenches). Un passage
# secret se déclare sur une case de MUR et mène à « vers » une fois révélé (voir Engine/fouille.gd).
# Ex: { Vector2i(3, 1): { "type": "TEXTE", "message": "Une inscription sur le mur..." } }
# Ex: { Vector2i(5, 2): { "type": "PLACEABLE", "placeable": preload("res://Resources/Placeables/cryptes/coffre_de_pierre.tres") } }
## Les ÉVÉNEMENTS DE CASE de l'étage : la forme et les clés sont décrites ci-dessus ; tout se relit par
## `CaseDonjon`.
@export var evenements_cases: Dictionary = {}
## La palette de l'étage : les placeables que cet étage peut porter (voir `FichePlaceable`), utilisée par
## l'éditeur de cartes (on choisit un objet, on lit son `code`, on l'écrit dans la grille).
## Vide = l'étage prend la palette par défaut de son site (voir `FicheSite.get_palette_placeables`).
@export var placeables: Array[FichePlaceable] = []

@export_group("Matériaux des faces (code de la grille → image)")
## ⭐ LA TABLE DES MATÉRIAUX DE L'ÉTAGE : ce que chaque code MONTRE — plusieurs murs, plusieurs portes, des
## niches, des grilles, le sol et le plafond, dans un MÊME niveau (voir `Materiau`).
##
## Le matériau dont le code est EXACTEMENT celui d'une case l'habille ; sinon celui de sa FAMILLE (« P2 »
## hérite de « P »). Trois codes ne sont pas des cases de la grille mais désignent des SURFACES :
##   • `CodesDonjon.MUR` (« # »)      → le mur de fond de toutes les faces (voir `texture_du_mur`) ;
##   • `CodesDonjon.SOL` (« . »)      → le SOL de l'étage (la moitié basse de l'écran) ;
##   • `CodesDonjon.PLAFOND` (« ^ »)   → le PLAFOND de l'étage (la moitié haute de l'écran).
## Un code sans matériau n'a pas d'image : la vue dessine alors la forme colorée de repli (escalier dessiné,
## cadre de porte, aplat de mur).
@export var materiaux: Array[Materiau] = []

@export_group("Audio")
## La MUSIQUE de cet étage, jouée par le donjon dès qu'on y entre (voir `dungeon.gd::charger_etage`) : changer
## d'étage change la musique. VIDE (le défaut) = silence : sans donnée, rien n'est joué.
@export var musique: AudioStream = null
## Le SON de la PORTE de cet étage : joué quand on franchit une porte (`P`, `PV`) et quand une porte verrouillée cède
## au crochetage. Un son générique pour l'étage, comme la musique. VIDE = silence.
@export var son_porte: AudioStream = null

## L'INDEX de la zone de rencontre peinte sur cette case (-1 = aucune : la case suit la table de l'étage).
func index_de_zone(coord: Vector2i) -> int:
	return int(zones_rencontres.get(coord, -1))


## LES DESTINATIONS PROPRES À CETTE CASE (voir `connexions_cases`) : les entrées valides, normalisées en
## `{ "chemin": String, "arrivee": Vector2i }`. Liste vide = la case n'a pas de liaison propre et suit les
## Connexions (Escaliers) de l'étage. La validité du fichier cible (un vrai `DonjonEtage` existant) est jugée
## par le donjon au moment de l'emprunter.
func destinations_de_case(coord: Vector2i) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var brut: Variant = connexions_cases.get(coord, null)
	if not (brut is Array):
		return liste
	for entree in brut as Array:
		if not (entree is Dictionary):
			continue
		var d := entree as Dictionary
		var chemin := str(d.get("chemin", "")).strip_edges()
		if chemin.is_empty():
			continue
		var arrivee := Vector2i(1, 1)
		var brut_pos: Variant = d.get("arrivee", null)
		if brut_pos is Vector2i:
			arrivee = brut_pos
		liste.append({"chemin": chemin, "arrivee": arrivee})
	return liste


## LA FICHE DE RENCONTRE DE CETTE CASE — la seule question que pose le donjon : celle de la ZONE peinte
## quand la case en porte une (et que la fiche existe), sinon celle de l'étage (`table_rencontre`).
## Rend null quand ni l'une ni l'autre n'existe : l'étage ne tire alors rien.
func table_de_rencontre_pour(coord: Vector2i) -> FicheRencontre:
	var index := index_de_zone(coord)
	if index >= 0 and index < tables_rencontres.size() and tables_rencontres[index] != null:
		return tables_rencontres[index]
	return table_rencontre


## ==============================================================================
## LE TRÉSOR DE L'ÉTAGE — le repli (voir `ButinDuCombat`)
## ==============================================================================

## Tire le trésor de l'étage : `{ "gold": int, "items": Array[FicheItem] }`, la même forme que
## `FicheEntite.tirer_butin()`, `FichePlaceable.tirer_butin()` et `FicheRencontre.tirer_butin()`.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(goldvalue, table_de_tresor, fiche_tresor, chance_de_tresor, tirages_de_tresor)


## L'étage déclare-t-il un trésor ? (Table propre, fiche de trésor non vide, ou or qui donne quelque chose —
## voir `Butin.a_un_tresor`.) C'est ce qui dit si le REPLI d'un coffre ou d'un boss a quelque chose à donner.
func a_un_tresor() -> bool:
	return Butin.a_un_tresor(goldvalue, table_de_tresor, fiche_tresor)


## L'étage a-t-il sa PROPRE table de trésor ? (Au moins une entrée tirable ou « toujours ».)
func a_une_table_propre() -> bool:
	return Butin.a_une_table_propre(table_de_tresor)


## La chance de tirer, celle du bloc qui commande. 0 = jamais.
func get_chance_effective() -> int:
	return Butin.get_chance_effective(table_de_tresor, fiche_tresor, chance_de_tresor)


## Les tirages, ceux du bloc qui commande.
func get_tirages_effectifs() -> String:
	return Butin.get_tirages_effectifs(table_de_tresor, fiche_tresor, tirages_de_tresor)


## L'or : le sien s'il est renseigné, sinon celui de la fiche de trésor citée.
func get_or_effectif() -> String:
	return Butin.get_or_effectif(goldvalue, fiche_tresor)


## Renvoie le code complet de la case (ex: "#", "#T", "P", "C1", ".")
func _decouper_ligne(ligne: String) -> PackedStringArray:
	var propre := ligne.replace("\t", " ").strip_edges()
	# Si la ligne contient des espaces, on découpe par mots/codes ("#T", "PV", "C1"...)
	if propre.contains(" "):
		return propre.split(" ", false)
	# Sinon (ancien format sans espaces "#E..#"), on découpe caractère par caractère !
	var chars := PackedStringArray()
	for i in range(propre.length()):
		chars.append(propre[i])
	return chars


func get_code_case(coord: Vector2i) -> String:
	if coord.y < 0 or coord.y >= carte_grille.size():
		return "#"
	var colonnes := _decouper_ligne(carte_grille[coord.y])
	if coord.x < 0 or coord.x >= colonnes.size():
		return "#"
	return colonnes[coord.x]


## Écrit un code dans la grille : la ligne est relue avec la règle de la lecture (`_decouper_ligne`), la case
## remplacée, puis la ligne réécrite avec deux espaces entre les codes (« #  .  # »). Rend vrai si la case a
## réellement changé.
func set_code_case(coord: Vector2i, code: String) -> bool:
	var propre := code.strip_edges()
	if propre.is_empty() or coord.y < 0 or coord.y >= carte_grille.size():
		return false
	var colonnes := _decouper_ligne(carte_grille[coord.y])
	if coord.x < 0 or coord.x >= colonnes.size():
		return false
	if colonnes[coord.x] == propre:
		return false
	colonnes[coord.x] = propre
	carte_grille[coord.y] = "  ".join(colonnes)
	return true


## LES CODES D'UNE LIGNE, tels que la LECTURE les voit — pour l'éditeur qui redimensionne la grille.
func colonnes_de(y: int) -> PackedStringArray:
	if y < 0 or y >= carte_grille.size():
		return PackedStringArray()
	return _decouper_ligne(carte_grille[y])


func get_largeur() -> int:
	if carte_grille.is_empty():
		return 0
	return _decouper_ligne(carte_grille[0]).size()


## Renvoie la hauteur (nombre de lignes) de la carte
func get_hauteur() -> int:
	return carte_grille.size()


## Tout code de mur (« # », « #T », « #STATUE »…) est opaque : la règle vit dans `CodesDonjon`.
func est_mur(coord: Vector2i) -> bool:
	return CodesDonjon.est_mur(get_code_case(coord))


## Le placeable de la PALETTE de cet étage dont le code est celui-là, ou null.
## Un étage ne connaît pas son site : pour chercher aussi dans la palette par défaut du site, passer par
## `FicheSite.get_placeable_par_code(code, etage)`.
func get_placeable_de_la_palette(code: String) -> FichePlaceable:
	for placeable in placeables:
		if placeable != null and placeable.code == code:
			return placeable
	return null


## Cette case occupe-t-elle la FACE frontale du dessin (mur, porte, escalier) ? Question que pose la vue, et
## non celle du déplacement : une porte et un escalier se traversent. Voir `CodesDonjon.bouche_la_vue`.
##
## Un PLACEABLE peut aussi occuper la face : c'est son champ `est_face` (porte dérobée, autel, statue). Caché
## ou révélé, il bouche la vue ; avant sa révélation il montre la PIERRE.
func bouche_la_vue(coord: Vector2i) -> bool:
	if CodesDonjon.bouche_la_vue(get_code_case(coord)):
		return true
	var placeable := CaseDonjon.get_placeable(evenements_cases.get(coord, {}))
	return placeable != null and placeable.est_face


## ==============================================================================
## LE JEU DE TEXTURES D'UN ÉTAGE
## ==============================================================================

## ⭐ LE MATÉRIAU QUI HABILLE CE CODE : d'abord le code EXACT, puis le matériau de sa FAMILLE (« P2 » hérite
## de « P », voir `CodesDonjon.famille`). Null si l'étage n'en déclare aucun. C'est LA lecture que partagent
## la vue du donjon et l'éditeur de cartes.
func materiau_de_case(code: String) -> Materiau:
	var propre := code.strip_edges()
	if propre.is_empty():
		return null
	for materiau in materiaux:
		if materiau != null and materiau.code.strip_edges() == propre:
			return materiau
	var famille := CodesDonjon.famille(propre)
	if famille != propre:
		for materiau in materiaux:
			if materiau != null and materiau.code.strip_edges() == famille:
				return materiau
	return null


## ⭐ LA TEXTURE DE FACE D'UN CODE — le matériau du code, ou null quand il n'en a pas : la face retombe
## alors sur le mur de l'étage (`texture_du_mur`), ou sur la forme dessinée de repli (escalier, cadre de porte).
func texture_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.texture if materiau != null else null


## LA SURCOUCHE du code (image à fond transparent posée devant sa texture), ou null.
func surcouche_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.surcouche if materiau != null else null


## LA LUEUR du fond du code (carte `*_e.png`), ou null.
func emissive_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.emissive if materiau != null else null


## LA LUEUR DE LA SURCOUCHE du code, ou null.
func emissive_surcouche_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.emissive_surcouche if materiau != null else null


## LA CARTE DE NORMALES du fond du code (relief sous la lanterne), ou null.
func normale_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.normale if materiau != null else null


## LA CARTE DE NORMALES de la surcouche du code, ou null.
func normale_surcouche_de_case(code: String) -> Texture2D:
	var materiau := materiau_de_case(code)
	return materiau.normale_surcouche if materiau != null else null


## LE MUR DE FOND D'UNE FACE — le matériau du code MUR (« # », `CodesDonjon.MUR`), ou null. C'est sur lui
## que se pose un PANNEAU (matériau portrait) et que retombe tout code sans image propre.
func texture_du_mur() -> Texture2D:
	return texture_de_case(CodesDonjon.MUR)


## LE SOL DE L'ÉTAGE — le matériau du code SOL (« . », `CodesDonjon.SOL`), ou null.
func texture_du_sol() -> Texture2D:
	return texture_de_case(CodesDonjon.SOL)


## LE PLAFOND DE L'ÉTAGE — le matériau du code PLAFOND (« ^ », `CodesDonjon.PLAFOND`), ou null.
func texture_du_plafond() -> Texture2D:
	return texture_de_case(CodesDonjon.PLAFOND)
