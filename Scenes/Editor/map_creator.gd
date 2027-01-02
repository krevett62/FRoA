class_name EditeurDeCarte
extends Control

## L'ÉDITEUR DE CARTES DE DONJON — VISUEL, PILOTÉ PAR LES DONNÉES DU JEU.
##
## Une GRILLE dessinée (`GrilleDeCarte`) qui affiche l'étage tel que le jeu le lit (`DonjonEtage.carte_grille`
## + `evenements_cases`), une PALETTE de brosses (les codes de base de `CodesDonjon`, puis les placeables) et
## les GESTES qui écrivent l'étage. Il crée un niveau neuf, l'enregistre dans `res://Resources/Levels` par
## `ResourceSaver` (le même geste que l'Éditeur de données, F10), et peut le rattacher à un donjon.
##
## LA TABLE DE PLACEABLES EST CELLE DU JEU : la palette affichée est `palette_effective()` —
## `DonjonEtage.placeables` quand l'étage en déclare une, sinon celle de son site
## (`FicheSite.get_palette_placeables`). Une brosse PLACEABLE fait les DEUX écritures : son code dans la
## grille, ET la ressource sur la case (`{"type": "PLACEABLE", "placeable": fiche}`) — seul événement que le
## donjon lit pour poser un placeable (`CaseDonjon.get_placeable`).
##
## RIEN N'EST ÉCRIT SANS GESTE : peindre marque « MODIFIÉ », et seul « Enregistrer » écrit le fichier de
## l'étage. Un niveau neuf naît dans `res://Resources/Levels`, ou dans le dossier donné à `nouveau` (les
## essais s'en servent pour ne rien écrire dans le projet).

## Là où vivent les étages du projet.
const DOSSIER_DES_ETAGES := "res://Resources/Levels"
## Là où vivent les FICHES DE RENCONTRE du projet (`FicheRencontre`) — les mêmes que la carte du monde tire :
## « ＋ Nouvelle » y écrit la fiche créée pour un étage ou pour une zone, et « Choisir… » y lit tout le projet.
const DOSSIER_DES_RENCONTRES := "res://Resources/Encounters"
## ⚠️⚠️ OÙ « ＋ Nouvelle » ÉCRIT LA FICHE QU'IL FABRIQUE — `DOSSIER_DES_RENCONTRES` dans le jeu. C'est une
## variable pour que les ESSAIS la redirigent vers leur propre dossier : la règle du projet veut qu'aucun
## essai n'écrive un octet dans `res://Resources/` (même principe que `DefinitionsRegions.dossier_regions`).
var dossier_des_rencontres: String = DOSSIER_DES_RENCONTRES
## ⚠️⚠️ OÙ « ＋ Matériau… » ÉCRIT LE MATÉRIAU QU'IL FABRIQUE — `DOSSIER_DES_MATERIAUX` dans le jeu, une
## variable pour que les essais n'écrivent rien dans `res://Resources/`.
var dossier_des_materiaux: String = DOSSIER_DES_MATERIAUX
## Là où vivent les placeables du projet — le dossier que l'Éditeur de données (F10) propose aussi.
const DOSSIER_DES_PLACEABLES := "res://Resources/Placeables"
## Là où l'éditeur écrit les matériaux qu'il fabrique — même règle que `dossier_des_rencontres` : une
## VARIABLE pour que les essais la redirigent hors de `res://Resources/` (voir `dossier_des_materiaux`).
const DOSSIER_DES_MATERIAUX := Materiau.DOSSIER_MATERIAUX
## Le dossier où l'éditeur propose les IMAGES d'un matériau (tous sous-dossiers balayés : wall, door, floor…).
const DOSSIER_DES_TEXTURES := "res://Assets/Textures/Emberdeep_dungeon"
## Les extensions d'image proposées — leurs fichiers `.import` n'en sont pas.
const EXTENSIONS_D_IMAGE: Array[String] = ["png", "webp", "jpg", "jpeg", "svg"]
## Le dossier où l'éditeur propose les MODÈLES 3D d'un matériau (un sous-dossier par pack, ex. Emberdeep_dungeon).
const DOSSIER_DES_MODELES := "res://Assets/Models"
## Les extensions de modèle 3D proposées (les .gltf importés sont des PackedScene).
const EXTENSIONS_DE_MODELE: Array[String] = ["gltf", "glb"]
## Les noms du regard d'arrivée, dans l'ordre des quatre sens de `GrilleDeCarte.VECTEURS`.
const NOMS_DES_SENS: Array[String] = ["Nord", "Est", "Sud", "Ouest"]

## Les codes de base de `CodesDonjon`, avec le mot que le joueur lit. Ils sont LUS sur les constantes de
## `CodesDonjon`, jamais recopiés : le jour où l'un change, l'éditeur suit.
const CODES_DE_BASE: Array[Dictionary] = [
	{"code": CodesDonjon.SOL, "nom": "EDITEUR_CARTE_CODE_SOL_TEXT"},
	{"code": CodesDonjon.MUR, "nom": "EDITEUR_CARTE_CODE_MUR_TEXT"},
	{"code": CodesDonjon.MUR_TORCHE, "nom": "EDITEUR_CARTE_CODE_MUR_TORCHE_TEXT"},
	{"code": CodesDonjon.PORTE, "nom": "EDITEUR_CARTE_CODE_PORTE_TEXT"},
	{"code": CodesDonjon.PORTE_VERROUILLEE, "nom": "EDITEUR_CARTE_CODE_PORTE_VERROUILLEE_TEXT"},
	{"code": CodesDonjon.COFFRE, "nom": "EDITEUR_CARTE_CODE_COFFRE_TEXT"},
	{"code": CodesDonjon.ESCALIER_BAS, "nom": "EDITEUR_CARTE_CODE_ESCALIER_BAS_TEXT"},
	{"code": CodesDonjon.ESCALIER_HAUT, "nom": "EDITEUR_CARTE_CODE_ESCALIER_HAUT_TEXT"},
	{"code": CodesDonjon.SORTIE, "nom": "EDITEUR_CARTE_CODE_SORTIE_TEXT"},
	{"code": CodesDonjon.BOSS, "nom": "EDITEUR_CARTE_CODE_BOSS_TEXT"},
	{"code": CodesDonjon.TELEPORTEUR, "nom": "EDITEUR_CARTE_CODE_TELEPORTEUR_TEXT"},
]

## La grille d'un niveau neuf : des murs tout autour, du sol dedans, et l'entrée en (1, 1).
const LARGEUR_NEUVE := 11
const HAUTEUR_NEUVE := 9
const ZOOM_MIN := 20
const ZOOM_MAX := 72
const ZOOM_PAS := 8

# --- L'état ---
var _etage: DonjonEtage = null
var _chemin: String = ""
var _modifie: bool = false
var _taille_case: int = 40
var _brosse: String = CodesDonjon.SOL
## Le placeable que la brosse désigne, ou null pour une brosse de code de base. Le CODE seul ne suffit pas :
## deux placeables peuvent partager un code, c'est la fiche choisie qu'on pose.
var _brosse_placeable: FichePlaceable = null
## LA BROSSE « ZONE DE RENCONTRE » : l'index de la zone à peindre (voir `tables_rencontres` sur l'étage),
## ou -1 quand l'éditeur peint des codes et des placeables. En mode zone, le clic gauche peint la zone et le
## clic droit l'efface — le CODE de la case, lui, ne bouge jamais.
var _brosse_zone: int = -1
var _case_selectionnee: Vector2i = Vector2i(-1, -1)
var _en_rafraichissement: bool = false

# --- Les contrôles ---
var _choix_etage: OptionButton = null
var _etat: Label = null
var _avertissements_label: Label = null
var _grille: GrilleDeCarte = null
var _defilement_grille: ScrollContainer = null
var _curseur: Label = null
var _groupe_brosses: ButtonGroup = ButtonGroup.new()
var _brosses_de_base: Dictionary = {}
## La grille des brosses de code de base (reconstruite à chaque rafraîchissement : elle ne montre que les
## codes que l'étage ne couvre pas déjà par un matériau ou un placeable), et la note qui explique son vide.
var _grille_brosses_de_base: GridContainer = null
var _note_brosses_de_base: Label = null
var _brosses_placeables: VBoxContainer = null
## La liste des MATÉRIAUX de l'étage (une ligne par matériau : sa brosse et son « ✕ »).
var _brosses_materiaux: VBoxContainer = null
var _resume_case: Label = null
var _btn_arrivee: Button = null
var _btn_sens: Button = null
var _btn_effacer_evenement: Button = null
var _btn_selection: Button = null
var _resume_palette: Label = null
var _liste_palette: VBoxContainer = null
var _champ_nom: LineEdit = null
var _champ_id: LineEdit = null
var _champ_rencontre: SpinBox = null
var _resume_arrivee: Label = null
## LES CONNEXIONS (ESCALIERS) : le chemin de l'étage que charge chaque escalier (M = supérieur, S = inférieur)
## et la case d'arrivée DANS CET ÉTAGE-LÀ. Le champ montre le chemin, les deux boîtes son x/y, et le bouton
## « Choisir sur la grille… » ouvre la grille de l'étage cible pour cliquer la case.
var _champ_connexion_superieure: LineEdit = null
var _champ_connexion_inferieure: LineEdit = null
var _spin_arrivee_superieure_x: SpinBox = null
var _spin_arrivee_superieure_y: SpinBox = null
var _spin_arrivee_inferieure_x: SpinBox = null
var _spin_arrivee_inferieure_y: SpinBox = null
var _bouton_grille_connexion_superieure: Button = null
var _bouton_grille_connexion_inferieure: Button = null
## LES LIAISONS PROPRES À LA CASE SÉLECTIONNÉE (escalier à débouché multiple, monte-charge) : le résumé, la
## liste des destinations (une ligne éditable chacune : étage cible, x/y et grille) et le bouton d'ajout.
var _resume_connexions_case: Label = null
var _liste_connexions_case: VBoxContainer = null
var _btn_connexion_case: Button = null
var _spin_largeur: SpinBox = null
var _spin_hauteur: SpinBox = null
var _resume_table: Label = null
var _btn_modifier_table: Button = null
var _btn_table_existante: Button = null
var _btn_table_neuve: Button = null
## Les zones de rencontre : le résumé, la liste des zones (une ligne par zone), et le bouton d'ajout.
var _resume_zones: Label = null
var _liste_zones: VBoxContainer = null
var _btn_zone_neuve: Button = null
## Le panneau plein écran de l'éditeur de la table (`EditeurDeTable`), bâti à la première ouverture puis
## gardé caché : son état « modifié » survit ainsi à une fermeture.
var _panneau_table: Control = null
var _editeur_de_table: EditeurDeTable = null
## Le panneau plein écran de l'éditeur de placeable (`EditeurDePlaceable`), bâti à la première ouverture puis
## gardé caché : son état « modifié » survit ainsi à une fermeture.
var _panneau_placeable: Control = null
var _editeur_de_placeable: EditeurDePlaceable = null


func _ready() -> void:
	_construire_l_interface()
	_remplir_les_etages()
	var fichiers := fichiers_d_etages()
	if not fichiers.is_empty():
		charger(fichiers[0])
	else:
		_rafraichir_tout()


# ==============================================================================
# LA PORTE PUBLIQUE — ce que les boutons appellent
# ==============================================================================

## L'ÉTAGE OUVERT (null si aucun).
func etage() -> DonjonEtage:
	return _etage


## LE CHEMIN DE L'ÉTAGE OUVERT (vide si aucun).
func chemin_courant() -> String:
	return _chemin


## Y A-T-IL DES MODIFICATIONS NON ENREGISTRÉES ?
func est_modifie() -> bool:
	return _modifie


## LE CANEVAS.
func grille() -> GrilleDeCarte:
	return _grille


## LA BROSSE CHOISIE : son code, et le placeable qu'elle désigne (ou null).
func brosse() -> String:
	return _brosse


func brosse_placeable() -> FichePlaceable:
	return _brosse_placeable


## LA CASE SÉLECTIONNÉE (-1, -1 si aucune).
func case_selectionnee() -> Vector2i:
	return _case_selectionnee


## LES ÉTAGES DU PROJET : les `.tres` du dossier qui sont bien des `DonjonEtage` — le dossier des
## Levels porte aussi les tables de rencontres, qui n'en sont pas.
static func fichiers_d_etages(dossier: String = DOSSIER_DES_ETAGES) -> Array[String]:
	var trouves: Array[String] = []
	for chemin in CatalogueDeDonnees.fichiers([dossier]):
		if load(chemin) is DonjonEtage:
			trouves.append(chemin)
	return trouves


## OUVRIR UN ÉTAGE. Rend faux si le fichier n'est pas un `DonjonEtage` (rien n'est changé).
func charger(chemin: String) -> bool:
	# `ResourceLoader.exists` D'ABORD : `load` sur un chemin absent crache une erreur moteur, qui ferait
	# croire à une panne alors que l'éditeur refuse simplement un chemin qui n'est pas un étage.
	if not ResourceLoader.exists(chemin):
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_DONNEES_CHARGER_TEXT") % chemin
		return false
	var chargee: Resource = load(chemin)
	if not (chargee is DonjonEtage):
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_DONNEES_CHARGER_TEXT") % chemin
		return false
	_etage = chargee as DonjonEtage
	_chemin = chemin
	_modifie = false
	_case_selectionnee = Vector2i(-1, -1)
	_brosse_placeable = null
	_brosse_zone = -1
	_brosse = CodesDonjon.SOL
	# LE PANNEAU DE LA TABLE SE REFERME : il montrait la table de l'étage d'AVANT. Il sera reposé sur la
	# table du nouveau niveau à sa prochaine ouverture (ou reste fermé s'il n'y en a pas).
	if _panneau_table != null:
		_panneau_table.visible = false
	_selectionner_l_etage_courant()
	_rafraichir_tout()
	return true


## Fabriquer un étage neuf et l'ouvrir : la grille de départ (`grille_neuve`), et, si un site est donné, le
## niveau est AJOUTÉ À SES ÉTAGES (c'est le site qui dit ses niveaux au jeu, `FicheSite.levels` — un niveau
## que personne ne cite n'est ouvert par aucun lieu). Rend `OK`, `ERR_ALREADY_EXISTS` ou une erreur de Godot.
func nouveau(
	nom_fichier: String, dossier: String = DOSSIER_DES_ETAGES, site: FicheSite = null
) -> int:
	var slug := _en_slug(nom_fichier)
	if slug.is_empty():
		return ERR_INVALID_PARAMETER
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := dossier.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		return ERR_ALREADY_EXISTS
	var neuf := DonjonEtage.new()
	neuf.id_etage = slug
	neuf.nom_affiche = slug.replace("_", " ").capitalize()
	neuf.carte_grille = grille_neuve()
	neuf.position_arrivee_defaut = Vector2i(1, 1)
	neuf.direction_arrivee_defaut = 1
	var erreur := ResourceSaver.save(neuf, chemin)
	if erreur != OK:
		_etat.text = Traduction.texte("EDITEUR_CARTE_NOUVEAU_TEXT") % erreur
		return erreur
	neuf.take_over_path(chemin)
	if site != null and not site.levels.has(neuf):
		site.levels.append(neuf)
		if not site.resource_path.is_empty():
			ResourceSaver.save(site, site.resource_path)
	_remplir_les_etages()
	charger(chemin)
	return OK


## Enregistrer l'étage ouvert dans son fichier — et sa fiche de rencontre si elle a des modifications en
## attente (la fiche est un fichier à part, dans `res://Resources/Encounters` ; « Enregistrer » du niveau
## l'écrit aussi). ⭐ Le TRÉSOR DE L'ÉTAGE, lui, vit sur le niveau : c'est le premier `save` ci-dessous qui
## l'écrit. Rend l'erreur de Godot.
func enregistrer() -> int:
	if _etage == null or _chemin.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_etage, _chemin)
	if erreur != OK:
		_etat.text = Traduction.texte("EDITEUR_PLACEABLE_ENREGISTRER_TEXT_ECHEC_ENREGISTREMENT") % erreur
		return erreur
	if _editeur_de_table != null and _etage.table_rencontre != null \
			and _editeur_de_table.table() == _etage.table_rencontre \
			and _editeur_de_table.est_modifie():
		var erreur_table := _editeur_de_table.enregistrer()
		if erreur_table != OK:
			_etat.text = (
				Traduction.texte("EDITEUR_CARTE_ENREGISTRER_TEXT")
				% erreur_table
			)
			return erreur_table
	# Le PLACEABLE ouvert dans l'éditeur de placeable, s'il a des modifications en attente, s'écrit aussi : sa
	# fiche est un fichier à part (dans res://Resources/Placeables), comme la fiche de rencontre de l'étage.
	if _editeur_de_placeable != null and _editeur_de_placeable.placeable() != null \
			and _editeur_de_placeable.est_modifie():
		var erreur_placeable := _editeur_de_placeable.enregistrer()
		if erreur_placeable != OK:
			_etat.text = (
				Traduction.texte("EDITEUR_CARTE_ENREGISTRER_TEXT_2")
				% erreur_placeable
			)
			return erreur_placeable
	_modifie = false
	_rafraichir_l_etat()
	return OK


## LA GRILLE D'UN NIVEAU NEUF : des murs tout autour, du sol dedans, l'entrée en (1, 1).
static func grille_neuve(largeur: int = LARGEUR_NEUVE, hauteur: int = HAUTEUR_NEUVE) -> Array[String]:
	var lignes: Array[String] = []
	for y in range(hauteur):
		var jetons := PackedStringArray()
		for x in range(largeur):
			var bord := x == 0 or y == 0 or x == largeur - 1 or y == hauteur - 1
			var code := CodesDonjon.MUR if bord else CodesDonjon.SOL
			if not bord and x == 1 and y == 1:
				code = CodesDonjon.SORTIE
			jetons.append(code)
		lignes.append("  ".join(jetons))
	return lignes


## CHOISIR UNE BROSSE : un code de base (`plan` null), ou un placeable de la palette.
func choisir_brosse(code: String, placeable: FichePlaceable = null) -> void:
	_brosse = code
	_brosse_placeable = placeable
	# Choisir un code ou un placeable QUITTE le mode zone : une seule brosse est active à la fois.
	_brosse_zone = -1
	_rafraichir_les_brosses()
	_rafraichir_les_zones()


## MODE SÉLECTION : AUCUNE brosse active. Un clic sur la grille choisit la case (pour la lire à droite, poser
## l'arrivée, effacer un événement…) SANS la repeindre ni l'effacer. Choisir une brosse ou une zone rend la
## main à la peinture.
func choisir_selection() -> void:
	_brosse = ""
	_brosse_placeable = null
	_brosse_zone = -1
	_rafraichir_les_brosses()
	_rafraichir_les_zones()


## Vrai quand aucune brosse n'est active : le clic gauche (et le clic droit) ne fait que choisir la case.
func en_selection() -> bool:
	return _brosse.is_empty() and _brosse_placeable == null and _brosse_zone < 0


## La palette que l'étage peut porter : la sienne quand il en déclare une, sinon celle de son site
## (`FicheSite.get_palette_placeables`) — vide quand il n'y a ni l'une ni l'autre.
func palette_effective() -> Array[FichePlaceable]:
	var palette: Array[FichePlaceable] = []
	if _etage == null:
		return palette
	if not _etage.placeables.is_empty():
		for fiche in _etage.placeables:
			if fiche != null:
				palette.append(fiche)
		return palette
	var site := _site_de_l_etage()
	if site != null:
		for fiche in site.get_palette_placeables(_etage):
			if fiche != null:
				palette.append(fiche)
	return palette


## Peindre une case avec la brosse choisie (ou le code donné). Rend vrai si quelque chose a changé.
## Une brosse PLACEABLE fait les deux écritures : son code dans la grille ET le placeable posé sur la case
## (`evenements_cases`). Repeindre autre chose sur une case qui portait un placeable retire l'événement —
## sinon un placeable invisible resterait dans la partie.
func peindre(coord: Vector2i, code: String = "") -> bool:
	if _etage == null or not _coordonnee_valide(coord):
		return false
	var cible := (_brosse if code.is_empty() else code).strip_edges()
	if cible.is_empty():
		return false
	var placeable := _placeable_de_code(cible)
	var change := _etage.set_code_case(coord, cible)
	var brut: Variant = _etage.evenements_cases.get(coord, null)
	var evenement: Dictionary = brut if brut is Dictionary else {}
	if placeable != null:
		var pose: Dictionary = {"type": "PLACEABLE", "placeable": placeable}
		if evenement != pose:
			_etage.evenements_cases[coord] = pose
			change = true
	elif not evenement.is_empty() and str(evenement.get("type", "")) == "PLACEABLE":
		_etage.evenements_cases.erase(coord)
		change = true
	if not change:
		return false
	_marquer_modifie()
	_rafraichir_tout()
	return true


## LA GOMME : la case redevient du sol, et son événement disparaît (le clic droit de la grille).
func effacer_case(coord: Vector2i) -> bool:
	if _etage == null or not _coordonnee_valide(coord):
		return false
	var change := _etage.set_code_case(coord, CodesDonjon.SOL)
	if _etage.evenements_cases.erase(coord):
		change = true
	# La gomme remet la case à neuf : sa liaison propre (escalier/monte-charge) s'en va avec son événement.
	if _etage.connexions_cases.erase(coord):
		change = true
	if not change:
		return false
	_marquer_modifie()
	_rafraichir_tout()
	return true


## EFFACER L'ÉVÉNEMENT D'UNE CASE sans toucher à son code (un piège, une porte verrouillée à
## l'ancienne, un placeable posé dessus…).
func effacer_evenement(coord: Vector2i) -> bool:
	if _etage == null or not _etage.evenements_cases.has(coord):
		return false
	_etage.evenements_cases.erase(coord)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## POSER LE POINT D'ARRIVÉE DE L'ÉTAGE sur cette case (et, si un sens est donné, le regard d'arrivée).
func definir_arrivee(coord: Vector2i, direction: int = -1) -> bool:
	if _etage == null or not _coordonnee_valide(coord):
		return false
	_etage.position_arrivee_defaut = coord
	if direction >= 0:
		_etage.direction_arrivee_defaut = posmod(direction, 4)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## BRANCHER OU DÉBRANCHER UN ESCALIER : le `.tres` de l'étage que mène l'escalier supérieur (M) ou inférieur (S).
## Un chemin vide débranche la connexion ; un chemin non vide doit désigner un vrai DonjonEtage.
func definir_chemin_de_connexion(est_superieure: bool, chemin: String) -> bool:
	if _etage == null:
		return false
	var cible := chemin.strip_edges()
	if not cible.is_empty():
		if not ResourceLoader.exists(cible) or not (load(cible) is DonjonEtage):
			return false
	if _chemin_de_connexion(est_superieure) == cible:
		return false
	if est_superieure:
		_etage.chemin_etage_superieur = cible
	else:
		_etage.chemin_etage_inferieur = cible
	_marquer_modifie()
	_rafraichir_tout()
	return true


## POSER LA CASE D'ARRIVÉE D'UNE CONNEXION dans l'étage cible (jamais dans celui-ci).
func definir_arrivee_de_connexion(est_superieure: bool, coord: Vector2i) -> bool:
	if _etage == null or coord.x < 0 or coord.y < 0:
		return false
	if _position_de_connexion(est_superieure) == coord:
		return false
	if est_superieure:
		_etage.pos_arrivee_superieur = coord
	else:
		_etage.pos_arrivee_inferieur = coord
	_marquer_modifie()
	_rafraichir_tout()
	return true


## ==============================================================================
## LES LIAISONS PROPRES À UNE CASE (escalier / monte-charge)
## ==============================================================================

## Vrai pour un chemin de fichier qui existe et charge bien un `DonjonEtage`.
func _est_un_etage(chemin: String) -> bool:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return false
	return load(chemin) is DonjonEtage


## LES DESTINATIONS TELLES QUE LA CASE LES PORTE, recopiées et normalisées pour l'édition : les entrées vides
## (chemin « ») sont GARDÉES ici pour qu'une ligne qu'on vient d'ajouter reste visible et éditable — c'est
## `DonjonEtage.destinations_de_case` qui les ignore au moment de jouer.
func _destinations_brutes(coord: Vector2i) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if _etage == null:
		return liste
	var brut: Variant = _etage.connexions_cases.get(coord, null)
	if not (brut is Array):
		return liste
	for entree in brut as Array:
		if not (entree is Dictionary):
			continue
		var copie := (entree as Dictionary).duplicate()
		copie["chemin"] = str(copie.get("chemin", "")).strip_edges()
		var arrivee: Variant = copie.get("arrivee", null)
		copie["arrivee"] = arrivee if arrivee is Vector2i else Vector2i(1, 1)
		liste.append(copie)
	return liste


func _position_brute(entree: Dictionary) -> Vector2i:
	var brut: Variant = entree.get("arrivee", null)
	return brut if brut is Vector2i else Vector2i(1, 1)


func _ecrire_destinations_brutes(coord: Vector2i, liste: Array[Dictionary]) -> void:
	if _etage == null:
		return
	if liste.is_empty():
		_etage.connexions_cases.erase(coord)
	else:
		_etage.connexions_cases[coord] = liste


## AJOUTER UNE DESTINATION À UNE CASE (le monte-charge en veut plusieurs) : un chemin vide crée la ligne à
## compléter par « Choisir… » ; un chemin fourni doit désigner un vrai étage. Rend l'index de la nouvelle
## destination, ou -1 si la case ou l'arrivée est invalide.
func ajouter_destination_de_case(coord: Vector2i, chemin: String = "", arrivee: Vector2i = Vector2i(1, 1)) -> int:
	if _etage == null or not _coordonnee_valide(coord) or arrivee.x < 0 or arrivee.y < 0:
		return -1
	var cible := chemin.strip_edges()
	if not cible.is_empty() and not _est_un_etage(cible):
		return -1
	var liste := _destinations_brutes(coord)
	liste.append({"chemin": cible, "arrivee": arrivee})
	_ecrire_destinations_brutes(coord, liste)
	var index := liste.size() - 1
	_marquer_modifie()
	_rafraichir_tout()
	return index


## CHOISIR L'ÉTAGE CIBLE D'UNE DESTINATION DE CASE (ou vider la cible avec « »).
func regler_chemin_de_destination(coord: Vector2i, index: int, chemin: String) -> bool:
	if _etage == null:
		return false
	var liste := _destinations_brutes(coord)
	if index < 0 or index >= liste.size():
		return false
	var cible := chemin.strip_edges()
	if not cible.is_empty() and not _est_un_etage(cible):
		return false
	if str(liste[index].get("chemin", "")) == cible:
		return false
	liste[index]["chemin"] = cible
	_ecrire_destinations_brutes(coord, liste)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## ÉCRIT LA CASE D'ARRIVÉE D'UNE DESTINATION SANS RECONSTRUIRE LA LISTE (geste des boîtes x/y : sinon la
## boîte qui déclenche le signal serait détruite sous le curseur).
func _ecrire_arrivee_de_destination(coord: Vector2i, index: int, arrivee: Vector2i) -> bool:
	if _etage == null or arrivee.x < 0 or arrivee.y < 0:
		return false
	var liste := _destinations_brutes(coord)
	if index < 0 or index >= liste.size():
		return false
	if _position_brute(liste[index]) == arrivee:
		return false
	liste[index]["arrivee"] = arrivee
	_ecrire_destinations_brutes(coord, liste)
	_marquer_modifie()
	return true


## POSER LA CASE D'ARRIVÉE D'UNE DESTINATION DE CASE (case dans l'étage cible, pas celui-ci).
func definir_arrivee_de_destination(coord: Vector2i, index: int, arrivee: Vector2i) -> bool:
	if not _ecrire_arrivee_de_destination(coord, index, arrivee):
		return false
	_rafraichir_tout()
	return true


## RETIRER UNE DESTINATION D'UNE CASE ; retirer la dernière efface la liaison de la case (elle reprend alors
## les Connexions (Escaliers) de l'étage).
func retirer_destination_de_case(coord: Vector2i, index: int) -> bool:
	if _etage == null:
		return false
	var liste := _destinations_brutes(coord)
	if index < 0 or index >= liste.size():
		return false
	liste.remove_at(index)
	_ecrire_destinations_brutes(coord, liste)
	_marquer_modifie()
	_rafraichir_tout()
	return true


func _chemin_de_connexion(est_superieure: bool) -> String:
	if _etage == null:
		return ""
	return _etage.chemin_etage_superieur if est_superieure else _etage.chemin_etage_inferieur


func _position_de_connexion(est_superieure: bool) -> Vector2i:
	if _etage == null:
		return Vector2i.ZERO
	return _etage.pos_arrivee_superieur if est_superieure else _etage.pos_arrivee_inferieur


func _charger_l_etage_cible(chemin: String) -> DonjonEtage:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return null
	var chargee: Resource = load(chemin)
	return chargee as DonjonEtage


func _etage_cible_de_la_connexion(est_superieure: bool) -> DonjonEtage:
	return _charger_l_etage_cible(_chemin_de_connexion(est_superieure))


## CHANGER LA TAILLE DE LA GRILLE. Le contenu qui rentre est gardé ; ce qui dépasse (cases ET
## événements) est abandonné — c'est ce que le bouton promet.
func redimensionner(largeur: int, hauteur: int) -> bool:
	if _etage == null or largeur < 1 or hauteur < 1:
		return false
	if largeur == _etage.get_largeur() and hauteur == _etage.get_hauteur():
		return false
	var lignes: Array[String] = []
	for y in range(hauteur):
		var jetons := PackedStringArray()
		for x in range(largeur):
			if y < _etage.get_hauteur() and x < _etage.get_largeur():
				jetons.append(_etage.get_code_case(Vector2i(x, y)))
			else:
				jetons.append(CodesDonjon.MUR)
		lignes.append("  ".join(jetons))
	_etage.carte_grille = lignes
	for coord in _etage.evenements_cases.keys():
		if not _coordonnee_valide(coord):
			_etage.evenements_cases.erase(coord)
	# Les ZONES DE RENCONTRE peintes hors de la grille retaillée s'en vont aussi (comme les événements).
	for coord in _etage.zones_rencontres.keys():
		if not _coordonnee_valide(coord):
			_etage.zones_rencontres.erase(coord)
	# Les LIAISONS PROPRES AUX CASES hors de la grille retaillée aussi.
	for coord in _etage.connexions_cases.keys():
		if not (coord is Vector2i) or not _coordonnee_valide(coord as Vector2i):
			_etage.connexions_cases.erase(coord)
	if not _coordonnee_valide(_etage.position_arrivee_defaut):
		_etage.position_arrivee_defaut = Vector2i.ZERO
	_marquer_modifie()
	_rafraichir_tout()
	return true


## GÉNÉRER LA CARTE DE L'ÉTAGE OUVERT : un donjon ou une caverne tirés par `GenerateurDeDonjon`, posés
## dans `carte_grille`, avec l'arrivée et le sens d'arrivée que le générateur a choisis. Les événements,
## rencontres fixes, zones et liaisons par case de l'ancienne grille sont EFFACÉS (leurs coordonnées ne
## désignent plus rien) ; les liaisons inter-étages (chemins d'escalier) et la fiche de l'étage restent.
## Rend faux s'il n'y a pas d'étage ouvert ou si la génération n'a rien produit. Rien n'est enregistré :
## c'est « Enregistrer » qui écrit, comme pour toute peinture. `parametres` (facultatif) porte les réglages
## propres à l'algorithme (voir `GenerateurDeDonjon.PARAMETRES`) ; absent, chaque réglage prend son défaut.
func generer(
		algorithme: int, largeur: int, hauteur: int, graine: int = 0, parametres: Dictionary = {}
	) -> bool:
	if _etage == null:
		return false
	var resultat := GenerateurDeDonjon.generer(algorithme, largeur, hauteur, graine, parametres)
	if resultat.is_empty():
		return false
	_etage.carte_grille.assign(resultat["grille"])
	_etage.position_arrivee_defaut = resultat["arrivee"]
	_etage.direction_arrivee_defaut = int(resultat["direction"])
	_etage.evenements_cases.clear()
	_etage.rencontres_fixes.clear()
	_etage.zones_rencontres.clear()
	_etage.connexions_cases.clear()
	_case_selectionnee = Vector2i(-1, -1)
	_marquer_modifie()
	_rafraichir_tout()
	if _etat != null:
		_etat.text = Traduction.texte_formate("EDITEUR_CARTE_GENERATION_TEXT_OK", [int(resultat["graine"])])
	return true


## AJOUTER UN PLACEABLE À LA PALETTE DE L'ÉTAGE. Un étage qui empruntait la palette de son site la
## reçoit d'abord ENTIÈRE : sinon sa première entrée aurait masqué celle du site, et ses placeables
## auraient disparu de la palette sans qu'on ait rien retiré.
func ajouter_placeable_a_la_palette(fiche: FichePlaceable) -> bool:
	if _etage == null or fiche == null or _etage.placeables.has(fiche):
		return false
	_materialiser_la_palette()
	_etage.placeables.append(fiche)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## RETIRER UN PLACEABLE DE LA PALETTE. S'il venait de la palette du site, la palette du site est
## d'abord recopiée sur l'étage (moins celui-ci) : la règle du spécifique qui prime, à la lettre.
func retirer_placeable_de_la_palette(fiche: FichePlaceable) -> bool:
	if _etage == null or fiche == null or not palette_effective().has(fiche):
		return false
	_materialiser_la_palette()
	_etage.placeables.erase(fiche)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## ==============================================================================
## LA FICHE DE RENCONTRE & LE TRÉSOR DE L'ÉTAGE (`DonjonEtage.table_rencontre` + son bloc de trésor)
## ==============================================================================
##
## ⭐ LA FICHE DE RENCONTRE de l'étage (`DonjonEtage.table_rencontre`, une `FicheRencontre`) est la MÊME
## ressource que celles que la carte du monde tire (événements de voyage, sites) : elle porte les rencontres
## aléatoires (poids, créatures, bornes, distance) ET le trésor qui s'y ajoute à la victoire (or, chance des
## objets, tirages, objets pondérés).
##
## ⭐ LE TRÉSOR DE L'ÉTAGE (`DonjonEtage` : `goldvalue`, `chance_de_tresor`, `tirages_de_tresor`,
## `table_de_tresor`) vit SUR LE NIVEAU : c'est le repli des coffres, des événements et des boss — jamais
## celui des rencontres. `EditeurDeTable` montre les deux blocs, l'un sous l'autre.
##
## Tout se règle ici et non dans l'Éditeur de données (F10) ni dans l'inspecteur : rencontres et objets sont
## des `Array[Dictionary]` imbriquées — F10 les affiche en lecture seule, et l'inspecteur les montre en
## dictionnaires bruts. `EditeurDeTable` en fait des lignes lisibles : poids, créature, bornes, distance,
## objet, quantité, « Toujours ». Les tables de trésor NOMMÉES du catalogue (`FicheTresor`, partagées par
## les créatures, les placeables, les fiches de rencontre et les étages) restent, elles, dans F10 /
## l'inspecteur.

## LES FICHES DE RENCONTRE DU PROJET : celles de `res://Resources/Encounters` (la famille `FicheRencontre` du
## catalogue), tous sous-dossiers balayés. Il n'y en a plus à côté des niveaux : `Resources/Levels` ne porte
## que des niveaux.
static func fichiers_de_tables() -> Array[String]:
	var trouves: Array[String] = []
	for chemin in CatalogueDeDonnees.fichiers(CatalogueDeDonnees.dossiers_pour("FicheRencontre")):
		if load(chemin) is FicheRencontre:
			trouves.append(chemin)
	return trouves


## CRÉER UNE FICHE DE RENCONTRE VIDE POUR CET ÉTAGE, DANS `res://Resources/Encounters`
## (« <identifiant>_table.tres »), ET LA LUI RATTACHER. Rend la fiche, ou null si le fichier existe déjà
## (rien n'est alors écrit) ou si aucun étage n'est ouvert.
func creer_une_table() -> FicheRencontre:
	if _etage == null or _chemin.is_empty():
		return null
	DirAccess.make_dir_recursive_absolute(dossier_des_rencontres)
	var base := _etage.id_etage.strip_edges()
	if base.is_empty():
		base = _chemin.get_file().get_basename()
	var slug := _en_slug(base + "_table")
	if slug.is_empty():
		return null
	var chemin := dossier_des_rencontres.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		_etat.text = Traduction.texte("EDITEUR_CARTE_TABLE_TEXT_FICHE_NOM") % dossier_des_rencontres
		return null
	var neuve := FicheRencontre.new()
	if ResourceSaver.save(neuve, chemin) != OK:
		_etat.text = Traduction.texte("EDITEUR_CARTE_TABLE_TEXT_OK")
		return null
	neuve.take_over_path(chemin)
	_etage.table_rencontre = neuve
	if _editeur_de_table != null:
		_editeur_de_table.poser(neuve, _etage)
	_marquer_modifie()
	_rafraichir_tout()
	return neuve


## RATTACHER UNE FICHE DE RENCONTRE EXISTANTE À L'ÉTAGE — ou, avec null, DÉTACHER celle qu'il portait. La
## fiche n'est pas réécrite ici : c'est le fichier de l'étage qui change (sa référence) à « Enregistrer ».
func choisir_une_table(nouvelle: FicheRencontre) -> bool:
	if _etage == null or _etage.table_rencontre == nouvelle:
		return false
	_etage.table_rencontre = nouvelle
	if _editeur_de_table != null:
		if nouvelle == null:
			fermer_l_editeur_de_table()
		else:
			_editeur_de_table.poser(nouvelle, _etage)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## OUVRIR L'ÉDITEUR DES RENCONTRES & TRÉSORS DE L'ÉTAGE par-dessus l'éditeur de cartes. Rend l'écran, ou null
## si l'étage n'a pas de fiche de rencontre (il faut d'abord « ＋ Nouvelle » ou « Choisir… »).
func ouvrir_l_editeur_de_table() -> EditeurDeTable:
	if _etage == null or _etage.table_rencontre == null:
		return null
	if _panneau_table == null:
		_construire_le_panneau_de_la_table()
	if _editeur_de_table == null or _panneau_table == null:
		return null
	# La fiche ET l'étage : l'écran édite le trésor de la fiche puis le trésor de repli du niveau.
	_editeur_de_table.poser(_etage.table_rencontre, _etage)
	_panneau_table.visible = true
	return _editeur_de_table


## REFERMER LE PANNEAU DE LA TABLE. Les modifications non enregistrées RESTENT en mémoire sur la fiche et sur
## l'étage (l'étage porte la même ressource) : elles s'écrivent au prochain « Enregistrer ».
func fermer_l_editeur_de_table() -> void:
	if _panneau_table != null:
		_panneau_table.visible = false
	_rafraichir_la_table()


## L'ÉCRAN DE LA TABLE, s'il a déjà été bâti (null tant qu'on ne l'a jamais ouvert).
func editeur_de_table() -> EditeurDeTable:
	return _editeur_de_table


## ==============================================================================
## L'ÉDITEUR D'UN PLACEABLE DE LA PALETTE (`FichePlaceable`)
## ==============================================================================
##
## Chaque placeable de la palette (un coffre, une porte, un autel, le gardien d'une salle) est une fiche à part,
## rangée dans `res://Resources/Placeables` : « Modifier… » sur sa ligne ouvre `EditeurDePlaceable` par-dessus
## l'éditeur de cartes, comme « Modifier… » des rencontres & trésors. Le niveau porte les MÊMES ressources (sa
## palette et ses cases), donc le modifier marque aussi le niveau.

## OUVRIR L'ÉDITEUR D'UN PLACEABLE. Sans `fiche`, il s'ouvre sur le placeable de la brosse choisie, sinon sur
## celui de la case sélectionnée, sinon sur le premier de la palette. Rend l'écran, ou null si l'étage n'a aucun
## placeable.
func ouvrir_l_editeur_de_placeable(fiche: FichePlaceable = null) -> EditeurDePlaceable:
	if _etage == null:
		return null
	var cible := fiche
	if cible == null:
		cible = _brosse_placeable
	if cible == null:
		var brut: Variant = _etage.evenements_cases.get(_case_selectionnee, null)
		if brut is Dictionary:
			cible = CaseDonjon.get_placeable(brut)
	if cible == null:
		var palette := palette_effective()
		if not palette.is_empty():
			cible = palette[0]
	if cible == null:
		return null
	if _panneau_placeable == null:
		_construire_le_panneau_du_placeable()
	if _editeur_de_placeable == null or _panneau_placeable == null:
		return null
	_editeur_de_placeable.poser(cible)
	_panneau_placeable.visible = true
	return _editeur_de_placeable


## REFERMER LE PANNEAU DE L'ÉDITEUR DE PLACEABLE. Les modifications non enregistrées RESTENT en mémoire sur la
## fiche (la palette et les cases portent la même ressource) : elles s'écrivent au prochain « Enregistrer ».
func fermer_l_editeur_de_placeable() -> void:
	if _panneau_placeable != null:
		_panneau_placeable.visible = false
	_rafraichir_la_palette()
	_rafraichir_la_case()


## L'ÉCRAN DU PLACEABLE, s'il a déjà été bâti (null tant qu'on ne l'a jamais ouvert).
func editeur_de_placeable() -> EditeurDePlaceable:
	return _editeur_de_placeable


## ==============================================================================
## LES ZONES DE RENCONTRE — des FicheRencontre PEINTES sur la grille
## ==============================================================================
##
## Chaque zone porte SA FICHE DE RENCONTRE — ses rencontres et le trésor de cette fiche (voir
## DonjonEtage.tables_rencontres et zones_rencontres) — et une case peinte l'emporte sur celle de l'étage.
## ⚠️ Le TRÉSOR DE L'ÉTAGE (le repli des coffres) n'en dépend pas : il vit sur le niveau. La zone se range À CÔTÉ du
## code de la case : peindre une zone ne change jamais le code (« . », « # », « P »…), qui porte le
## déplacement, la vue et les événements.

## AJOUTER UNE ZONE DE RENCONTRE à l'étage, avec sa table (null = à choisir). Rend son INDEX (0 = la
## première zone), ou -1 sans étage ouvert.
func ajouter_une_zone(table_donjon: FicheRencontre = null) -> int:
	if _etage == null:
		return -1
	_etage.tables_rencontres.append(table_donjon)
	_marquer_modifie()
	_rafraichir_tout()
	return _etage.tables_rencontres.size() - 1


## RÉGLER LA FICHE DE RENCONTRE D'UNE ZONE (null pour la laisser sans fiche : ses cases retombent alors sur
## celle de l'étage). Rend vrai si quelque chose a changé.
func regler_la_table_de_la_zone(index: int, table_donjon: FicheRencontre) -> bool:
	if _etage == null or index < 0 or index >= _etage.tables_rencontres.size():
		return false
	if _etage.tables_rencontres[index] == table_donjon:
		return false
	_etage.tables_rencontres[index] = table_donjon
	_marquer_modifie()
	_rafraichir_tout()
	return true


## CRÉER UNE FICHE DE RENCONTRE POUR UNE ZONE : un fichier `FicheRencontre` vide dans
## `res://Resources/Encounters` (« <identifiant>_zone<N>.tres »), rattaché aussitôt à la zone. Null si le
## fichier existe déjà, sans étage, ou si la zone n'existe pas.
func creer_une_table_pour_la_zone(index: int) -> FicheRencontre:
	if _etage == null or _chemin.is_empty():
		return null
	if index < 0 or index >= _etage.tables_rencontres.size():
		return null
	DirAccess.make_dir_recursive_absolute(dossier_des_rencontres)
	var base := _etage.id_etage.strip_edges()
	if base.is_empty():
		base = _chemin.get_file().get_basename()
	var slug := _en_slug("%s_zone%d" % [base, index + 1])
	if slug.is_empty():
		return null
	var chemin := dossier_des_rencontres.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		if _etat != null:
			_etat.text = (
				Traduction.texte("EDITEUR_CARTE_TABLE_POUR_LA_ZONE_TEXT_FICHE_NOM")
				% [dossier_des_rencontres, chemin.get_file()]
			)
		return null
	var neuve := FicheRencontre.new()
	if ResourceSaver.save(neuve, chemin) != OK:
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_CARTE_TABLE_POUR_LA_ZONE_TEXT_ECHEC_CREATION")
		return null
	neuve.take_over_path(chemin)
	_etage.tables_rencontres[index] = neuve
	_marquer_modifie()
	_rafraichir_tout()
	return neuve


## RETIRER UNE ZONE DE L'ÉTAGE : sa table quitte le tableau, les cases qu'elle peignait redeviennent sans
## zone (elles retombent sur la fiche de l'étage), et les zones suivantes glissent d'un cran.
func retirer_la_zone(index: int) -> bool:
	if _etage == null or index < 0 or index >= _etage.tables_rencontres.size():
		return false
	_etage.tables_rencontres.remove_at(index)
	var restantes: Dictionary = {}
	for coord in _etage.zones_rencontres:
		var z := int(_etage.zones_rencontres[coord])
		if z == index:
			continue
		if z > index:
			z -= 1
		restantes[coord] = z
	_etage.zones_rencontres = restantes
	if _brosse_zone == index:
		_brosse_zone = -1
	elif _brosse_zone > index:
		_brosse_zone -= 1
	_marquer_modifie()
	_rafraichir_tout()
	return true


## CHOISIR LA BROSSE « ZONE DE RENCONTRE » : le clic gauche peint cette zone sur la grille, le clic droit
## l'efface. Index -1 = quitter le mode zone (la brosse de code/placeable déjà choisie reprend la main).
func choisir_zone(index: int) -> void:
	if _etage == null and index >= 0:
		return
	if index < -1:
		return
	if _etage != null and index >= _etage.tables_rencontres.size():
		return
	_brosse_zone = index
	if index >= 0:
		_brosse_placeable = null
	_rafraichir_les_brosses()
	_rafraichir_les_zones()


## LA ZONE CHOISIE POUR LA BROSSE (-1 = aucune : l'éditeur peint des codes et des placeables).
func brosse_zone() -> int:
	return _brosse_zone


## PEINDRE UNE ZONE SUR UNE CASE (celle de la brosse si `index` est absent). Le CODE de la case ne bouge
## pas : la zone se range à côté (voir DonjonEtage.zones_rencontres). Rend vrai si quelque chose a changé.
func peindre_zone(coord: Vector2i, index: int = -1) -> bool:
	if _etage == null or not _coordonnee_valide(coord):
		return false
	var cible := index if index >= 0 else _brosse_zone
	if cible < 0 or cible >= _etage.tables_rencontres.size():
		return false
	if int(_etage.zones_rencontres.get(coord, -1)) == cible:
		return false
	_etage.zones_rencontres[coord] = cible
	_marquer_modifie()
	_rafraichir_tout()
	return true


## EFFACER LA ZONE D'UNE CASE (le clic droit en mode zone) : la case redevient sans zone, son code et son
## événement ne bougent pas.
func effacer_zone(coord: Vector2i) -> bool:
	if _etage == null or not _etage.zones_rencontres.has(coord):
		return false
	_etage.zones_rencontres.erase(coord)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## CRÉER UN PLACEABLE NEUF : un `FichePlaceable` écrit dans `dossier` (par défaut
## `res://Resources/Placeables`), avec son identifiant, son nom et son code de grille — et l'ajouter aussitôt
## à la palette de l'étage. Le reste de sa fiche (image, piège, serrure, usage, butin) s'édite dans
## l'Éditeur de données (F10), famille « Placeables ».
func creer_placeable(
	nom: String, code: String, dossier: String = DOSSIER_DES_PLACEABLES
) -> FichePlaceable:
	var nom_propre := nom.strip_edges()
	var code_propre := code.strip_edges()
	if _etage == null or nom_propre.is_empty() or code_propre.is_empty() or code_propre.contains(" "):
		return null
	var slug := _en_slug(nom_propre)
	if slug.is_empty():
		return null
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := dossier.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		return null
	var fiche := FichePlaceable.new()
	fiche.id = slug
	fiche.nom = nom_propre
	fiche.code = code_propre
	if ResourceSaver.save(fiche, chemin) != OK:
		return null
	fiche.take_over_path(chemin)
	ajouter_placeable_a_la_palette(fiche)
	return fiche


## ==============================================================================
## LES MATÉRIAUX — plusieurs murs, plusieurs portes, des niches dans un même étage (`Materiau`)
## ==============================================================================
##
## La table des matériaux vit SUR L'ÉTAGE (`DonjonEtage.materiaux`) et c'est elle que la vue du donjon lit
## (`DonjonEtage.texture_de_case`) : une brosse de matériau ne fait qu'écrire son CODE dans la grille, comme
## une brosse de base. La différence est ce que ce code MONTRE. Un matériau est un fichier `.tres` à part
## (`res://Resources/Materiaux`), partageable entre étages.

## LES MATÉRIAUX DE L'ÉTAGE OUVERT (vide sans étage).
func materiaux() -> Array[Materiau]:
	if _etage == null:
		return []
	return _etage.materiaux


## LE MATÉRIAU QUI HABILLE CE CODE — la lecture de `DonjonEtage.materiau_de_case` (code exact, puis famille).
func materiau_pour(code: String) -> Materiau:
	if _etage == null:
		return null
	return _etage.materiau_de_case(code)


## L'ÉTAGE OUVERT PORTE-T-IL DÉJÀ UN MATÉRIAU DE CE CODE (le code exact) ?
func _a_un_materiau_de_code(code: String) -> bool:
	if _etage == null:
		return false
	for materiau in _etage.materiaux:
		if materiau != null and materiau.code.strip_edges() == code:
			return true
	return false


## CHOISIR UN MATÉRIAU COMME BROSSE : peindre pose son CODE dans la grille de l'étage. Un matériau de
## SURFACE — le PLAFOND (`CodesDonjon.PLAFOND`, « ^ ») — ne se peint pas : son code n'est pas une case de la
## grille, il nomme le plafond de l'étage (voir `DonjonEtage`).
func choisir_materiau(materiau: Materiau) -> void:
	if materiau == null or materiau.code.strip_edges().is_empty():
		return
	if materiau.code.strip_edges() == CodesDonjon.PLAFOND:
		return
	choisir_brosse(materiau.code)


## CRÉER UN MATÉRIAU POUR L'ÉTAGE : un \`Materiau\` écrit dans \`dossier\` (par défaut \`dossier_des_materiaux\`)
## et ajouté aussitôt à la table de l'étage — il devient une brosse de la palette. \`chemin_texture\`,
## \`chemin_surcouche\` (images, \`res://…\`) et \`chemin_modele\` (un .gltf, pour un escalier, une porte, une
## torche) sont facultatifs : il en faut AU MOINS UN. Les cartes \`_e\` (lueur) de même nom sont trouvées seules
## dans le même dossier. Rend null — sans rien écrire — si le nom ou le code est vide, le code avec un espace,
## le code déjà porté par un matériau de l'étage, aucune image ni modèle, ou le fichier déjà présent.
func creer_materiau(
	nom: String, code: String, chemin_texture: String, chemin_surcouche: String = "", dossier: String = "",
	chemin_modele: String = ""
) -> Materiau:
	var nom_propre := nom.strip_edges()
	var code_propre := code.strip_edges()
	if _etage == null or nom_propre.is_empty() or code_propre.is_empty() or code_propre.contains(" "):
		return null
	if _a_un_materiau_de_code(code_propre):
		return null
	var texture := _charger_texture(chemin_texture)
	var modele := _charger_modele(chemin_modele)
	if texture == null and modele == null:
		return null
	var slug := _en_slug(nom_propre)
	if slug.is_empty():
		return null
	var dossier_cible := dossier if not dossier.is_empty() else dossier_des_materiaux
	DirAccess.make_dir_recursive_absolute(dossier_cible)
	var chemin := dossier_cible.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		return null
	var materiau := Materiau.new()
	materiau.code = code_propre
	materiau.nom = nom_propre
	materiau.texture = texture
	materiau.emissive = _soeur_de_l_image(chemin_texture, "_e")
	materiau.normale = _soeur_de_l_image(chemin_texture, "_n")
	materiau.modele = modele
	var surcouche := _charger_texture(chemin_surcouche)
	if surcouche != null:
		materiau.surcouche = surcouche
		materiau.emissive_surcouche = _soeur_de_l_image(chemin_surcouche, "_e")
		materiau.normale_surcouche = _soeur_de_l_image(chemin_surcouche, "_n")
	if ResourceSaver.save(materiau, chemin) != OK:
		return null
	materiau.take_over_path(chemin)
	_etage.materiaux.append(materiau)
	_marquer_modifie()
	_rafraichir_tout()
	return materiau


## PORTER UN MATÉRIAU DÉJÀ ÉCRIT à la table de l'étage (sans le réécrire). Refusé s'il y est déjà.
func ajouter_materiau(materiau: Materiau) -> bool:
	if _etage == null or materiau == null or _etage.materiaux.has(materiau):
		return false
	_etage.materiaux.append(materiau)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## RETIRER UN MATÉRIAU DE LA TABLE DE L'ÉTAGE. Les cases qui portent son code retombent sur le mur de
## l'étage (ou la forme dessinée de repli) : rien d'autre ne change, le code reste dans la grille.
func retirer_materiau(materiau: Materiau) -> bool:
	if _etage == null or materiau == null or not _etage.materiaux.has(materiau):
		return false
	_etage.materiaux.erase(materiau)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## LES IMAGES PROPOSÉES pour un matériau : celles de \`DOSSIER_DES_TEXTURES\` et de ses sous-dossiers, SANS les
## cartes \`_n\` (normales, pas encore lues) et \`_e\` (lueur : elle accompagne son image).
func chemins_de_textures() -> Array[String]:
	var trouves: Array[String] = []
	_ramasser_les_images(DOSSIER_DES_TEXTURES, trouves)
	trouves.sort()
	return trouves


## LES MODÈLES 3D PROPOSÉS pour un matériau : les .gltf / .glb du dossier des modèles et de ses sous-dossiers.
func chemins_de_modeles() -> Array[String]:
	var trouves: Array[String] = []
	_ramasser_les_modeles(DOSSIER_DES_MODELES, trouves)
	trouves.sort()
	return trouves


func _ramasser_les_modeles(dossier: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for fichier in acces.get_files():
		if EXTENSIONS_DE_MODELE.has(fichier.get_extension().to_lower()):
			trouves.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		_ramasser_les_modeles(dossier.path_join(sous_dossier), trouves)


func _ramasser_les_images(dossier: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for fichier in acces.get_files():
		if not EXTENSIONS_D_IMAGE.has(fichier.get_extension().to_lower()):
			continue
		var base := fichier.get_basename()
		if base.ends_with("_n") or base.ends_with("_e"):
			continue
		trouves.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		_ramasser_les_images(dossier.path_join(sous_dossier), trouves)


## L'image d'un chemin (\`res://…\`), ou null si le chemin est vide ou l'image introuvable.
func _charger_texture(chemin: String) -> Texture2D:
	var propre := chemin.strip_edges()
	if propre.is_empty() or not ResourceLoader.exists(propre):
		return null
	return load(propre) as Texture2D


## Le MODÈLE 3D d'un chemin (\`res://…\`), ou null si le chemin est vide ou le fichier introuvable.
func _charger_modele(chemin: String) -> PackedScene:
	var propre := chemin.strip_edges()
	if propre.is_empty() or not ResourceLoader.exists(propre):
		return null
	return load(propre) as PackedScene


## LA CARTE SŒUR d'une image (« foo.png » → « foo_e.png » dans le même dossier), ou null si elle n'existe pas.
func _soeur_de_l_image(chemin: String, suffixe: String) -> Texture2D:
	var propre := chemin.strip_edges()
	if propre.is_empty():
		return null
	var dossier := propre.get_base_dir()
	var base := propre.get_file().get_basename()
	for extension in EXTENSIONS_D_IMAGE:
		var candidat := dossier.path_join(base + suffixe + "." + extension)
		if ResourceLoader.exists(candidat):
			return load(candidat) as Texture2D
	return null


## LES REPROCHES QUE L'ÉDITEUR FAIT À L'ÉTAGE OUVERT — ce qui coince se verra en jeu, donc on le dit tout de
## suite : un code de placeable en double ou déjà pris par un code de base, une case au code inconnu, une
## arrivée dans un mur, aucune case d'entrée.
func avertissements() -> Array[String]:
	var liste: Array[String] = []
	if _etage == null:
		return liste
	var par_code: Dictionary = {}
	for fiche in palette_effective():
		if fiche == null:
			continue
		var code := fiche.code.strip_edges()
		var nom := fiche.nom if not fiche.nom.strip_edges().is_empty() else fiche.resource_path.get_file()
		if code.is_empty():
			liste.append(Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_EMPTY") % nom)
			continue
		if par_code.has(code):
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_DEUX_PLACEABLES") % [code, par_code[code], nom]
			)
		else:
			par_code[code] = nom
		if code_est_de_base(code):
			# ⚠️ CE N'EST PAS TOUJOURS UNE FAUTE : un placeable qui EST la variante d'un objet de base — une porte
			# de crypte au code « PV », un coffre au code « C », un gardien au code « B » — DOIT garder le code de
			# base, parce que c'est la famille du code qui pilote le comportement du jeu. La note est donc une
			# information, pas un cri : elle dit seulement comment le jeu lira la case.
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_CODE_DEJA")
				% [code, nom]
			)
	# Les MATÉRIAUX : un matériau sans code n'habille rien, et deux matériaux du même code se cachent l'un
	# l'autre (le premier de la table est celui que `materiau_de_case` rend).
	var noms_par_code_materiau: Dictionary = {}
	for entree: Variant in _etage.materiaux:
		if not (entree is Materiau):
			continue
		var materiau := entree as Materiau
		var code_materiau: String = materiau.code.strip_edges()
		if code_materiau.is_empty():
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_MATERIAU_CODE")
				% materiau.nom_lisible()
			)
			continue
		if noms_par_code_materiau.has(code_materiau):
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_DEUX_MATERIAUX")
				% [code_materiau, noms_par_code_materiau[code_materiau], materiau.nom_lisible()]
			)
		else:
			noms_par_code_materiau[code_materiau] = materiau.nom_lisible()
	# Les codes posés dans la grille qui ne sont ni de base, ni dans la palette, ni habités par un matériau.
	var inconnus: Dictionary = {}
	for y in range(_etage.get_hauteur()):
		for x in range(_etage.get_largeur()):
			var code := _etage.get_code_case(Vector2i(x, y))
			if code.is_empty() or code_est_de_base(code) or par_code.has(code) \
					or _etage.materiau_de_case(code) != null:
				continue
			inconnus[code] = int(inconnus.get(code, 0)) + 1
	for code in inconnus:
		liste.append(
			Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_GRILLE_PORTE")
			% [int(inconnus[code]), str(code)]
		)
	# L'arrivée : hors grille ou dans un mur.
	var arrivee := _etage.position_arrivee_defaut
	if not _coordonnee_valide(arrivee):
		liste.append(
			Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_POINT_ARRIVEE")
			% [arrivee.x, arrivee.y, _etage.get_largeur(), _etage.get_hauteur()]
		)
	elif _etage.est_mur(arrivee):
		liste.append(Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_MUR") % [arrivee.x, arrivee.y])
	# LES LIAISONS INTER-ÉTAGES : les Connexions (Escaliers) globales et les destinations propres à une case.
	# Un chemin introuvable ou qui n'est pas un étage, une arrivée hors grille ou dans un mur de l'étage cible.
	liste.append_array(_reproches_de_liaison(
		Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_7"),
		_etage.chemin_etage_superieur,
		_etage.pos_arrivee_superieur
	))
	liste.append_array(_reproches_de_liaison(
		Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_8"),
		_etage.chemin_etage_inferieur,
		_etage.pos_arrivee_inferieur
	))
	for coord_brut in _etage.connexions_cases.keys():
		if not (coord_brut is Vector2i):
			continue
		var coord := coord_brut as Vector2i
		if not _coordonnee_valide(coord):
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_9") % [coord.x, coord.y]
			)
			continue
		var destinations := _destinations_brutes(coord)
		for entree in destinations:
			var chemin := str(entree.get("chemin", ""))
			if chemin.is_empty():
				liste.append(
					Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_CASE_DESTINATION") % [coord.x, coord.y]
				)
			else:
				liste.append_array(_reproches_de_liaison(
					Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_11") % [coord.x, coord.y],
					chemin,
					_position_brute(entree)
				))
	# L'entrée : sans une case E, l'équipe ne peut pas ressortir par la grille.
	if _nombre_de_cases_de_famille(CodesDonjon.SORTIE) == 0:
		liste.append(
			Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_AUCUNE_CASE")
			% CodesDonjon.SORTIE
		)
	# Les ZONES DE RENCONTRE : une zone sans fiche de rencontre rend la main à celle de l'étage, et une case
	# peinte d'un index qui n'existe plus (étage retaillé à la main, fichier modifié) ne désigne rien.
	for i in range(_etage.tables_rencontres.size()):
		if _etage.tables_rencontres[i] == null:
			liste.append(
				Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_ZONE_RENCONTRE") % (i + 1)
			)
	var zones_orphelines := 0
	for coord in _etage.zones_rencontres:
		var z := int(_etage.zones_rencontres[coord])
		if z < 0 or z >= _etage.tables_rencontres.size():
			zones_orphelines += 1
	if zones_orphelines > 0:
		liste.append(
			Traduction.texte("EDITEUR_CARTE_AVERTISSEMENTS_TEXT_CASE_PORTENT") % zones_orphelines
		)
	return liste


## LES REPROCHES D'UNE LIAISON INTER-ÉTAGES (chemin vide = pas de liaison, donc rien à dire) : chemin
## introuvable ou qui n'est pas un `DonjonEtage`, case d'arrivée hors de la grille ou dans un mur de l'étage cible.
func _reproches_de_liaison(contexte: String, chemin: String, arrivee: Vector2i) -> Array[String]:
	var liste: Array[String] = []
	if chemin.is_empty():
		return liste
	if not ResourceLoader.exists(chemin):
		liste.append(Traduction.texte("EDITEUR_CARTE_REPROCHES_DE_LIAISON_TEXT_ETAGE_INTROUVABLE") % [contexte, chemin])
		return liste
	var chargee: Resource = load(chemin)
	if not (chargee is DonjonEtage):
		liste.append(Traduction.texte("EDITEUR_CARTE_REPROCHES_DE_LIAISON_TEXT_ETAGE") % [contexte, chemin])
		return liste
	var cible := chargee as DonjonEtage
	if arrivee.x < 0 or arrivee.y < 0 or arrivee.x >= cible.get_largeur() or arrivee.y >= cible.get_hauteur():
		liste.append(
			Traduction.texte("EDITEUR_CARTE_REPROCHES_DE_LIAISON_TEXT_ARRIVEE_TOMBE")
			% [contexte, arrivee.x, arrivee.y, cible.nom_affiche, cible.get_largeur(), cible.get_hauteur()]
		)
	elif cible.est_mur(arrivee):
		liste.append(
			Traduction.texte("EDITEUR_CARTE_REPROCHES_DE_LIAISON_TEXT_ARRIVEE_MUR")
			% [contexte, arrivee.x, arrivee.y, cible.nom_affiche]
		)
	return liste


## CE CODE EST-IL DÉJÀ PRIS PAR `CodesDonjon` ? (Murs, sol, portes, coffres, escaliers, sortie, boss,
## téléporteur — familles comprises : « C1 » est un coffre.)
static func code_est_de_base(code: String) -> bool:
	if code.strip_edges().is_empty():
		return false
	if CodesDonjon.est_mur(code):
		return true
	for entree in CODES_DE_BASE:
		if CodesDonjon.est_de_famille(code, str(entree["code"])):
			return true
	return false


## LE ZOOM DE LA GRILLE (en pixels par case), borné pour que la grille reste lisible.
func regler_le_zoom(taille: int) -> void:
	_taille_case = clampi(taille, ZOOM_MIN, ZOOM_MAX)
	_rafraichir_la_grille()


## DÉPLACE LA GRILLE DANS SA FENÊTRE : ajoute `delta` au défilement du conteneur (bouton du milieu maintenu, ou
## Espace + clic gauche sur la grille). Un delta positif va vers la droite ou le bas.
func defiler_la_carte(delta: Vector2) -> void:
	if _defilement_grille == null:
		return
	_defilement_grille.scroll_horizontal += int(round(delta.x))
	_defilement_grille.scroll_vertical += int(round(delta.y))


# ==============================================================================
# L'INTERFACE — bâtie en code, comme l'Éditeur de données : la scène n'est qu'une racine
# ==============================================================================

func _construire_l_interface() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.075, 0.08, 0.105)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_%s" % cote, 12)
	add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)

	# --- La barre du haut : l'étage à ouvrir, et les gestes du fichier ---
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 8)
	colonne.add_child(barre)
	var titre := Label.new()
	titre.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TITLE_EDITEUR_CARTES")
	barre.add_child(titre)
	barre.add_child(VSeparator.new())
	barre.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TITLE_ETAGE")))
	_choix_etage = OptionButton.new()
	_choix_etage.custom_minimum_size = Vector2(280, 0)
	_choix_etage.item_selected.connect(_choisir_etage)
	barre.add_child(_choix_etage)
	barre.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_NOUVEAU"), _demander_un_niveau_neuf,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CREER_NIVEAU")
	))
	barre.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_GENERER"), _demander_une_generation,
		Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_TIP")
	))
	barre.add_child(_bouton(
		Traduction.texte("COMMON_ENREGISTRER_TEXT"), func() -> void: enregistrer(),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_ECRIRE_ETAGE")
	))
	_etat = _etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AUCUN_ETAGE"))
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	barre.add_child(_etat)

	# --- Les reproches : visibles tout le temps, au-dessus du corps ---
	_avertissements_label = _etiquette("")
	_avertissements_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_avertissements_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))
	_avertissements_label.visible = false
	colonne.add_child(_avertissements_label)

	var corps := HBoxContainer.new()
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_theme_constant_override("separation", 10)
	colonne.add_child(corps)

	# --- La colonne de gauche : les brosses, la taille de la grille, le zoom ---
	# Elle DÉFILE : brosses de base + placeables de l'étage + tous ses matériaux dépassent la hauteur de
	# l'écran, et le bas (taille de la grille, zoom) devenait inatteignable.
	var defilement_gauche := ScrollContainer.new()
	defilement_gauche.custom_minimum_size = Vector2(290, 0)
	defilement_gauche.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corps.add_child(defilement_gauche)
	var gauche := VBoxContainer.new()
	gauche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauche.add_theme_constant_override("separation", 6)
	defilement_gauche.add_child(gauche)

	# --- L'OUTIL SÉLECTION : sans brosse active, un clic sur la grille ne repeint plus rien ---
	gauche.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_OUTIL")))
	_btn_selection = Button.new()
	_btn_selection.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_SELECTIONNER_CASE")
	_btn_selection.toggle_mode = true
	_btn_selection.button_group = _groupe_brosses
	_btn_selection.focus_mode = Control.FOCUS_NONE
	_btn_selection.tooltip_text = Traduction.texte(
		"EDITEUR_CARTE_INTERFACE_TIP_CLIQUEZ_CASE"
	)
	_btn_selection.pressed.connect(choisir_selection)
	gauche.add_child(_btn_selection)

	# --- Les CODES DE BASE qui n'ont NI matériau NI placeable dans l'étage (reconstruits à chaque
	# rafraîchissement : un code déjà couvert ailleurs n'est pas montré deux fois) ---
	gauche.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AUTRES_CODES")))
	_grille_brosses_de_base = GridContainer.new()
	_grille_brosses_de_base.columns = 2
	_grille_brosses_de_base.add_theme_constant_override("h_separation", 4)
	_grille_brosses_de_base.add_theme_constant_override("v_separation", 4)
	gauche.add_child(_grille_brosses_de_base)
	_note_brosses_de_base = _etiquette("")
	_note_brosses_de_base.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_brosses_de_base.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AIDE)
	_note_brosses_de_base.add_theme_font_size_override("font_size", 12)
	_note_brosses_de_base.visible = false
	gauche.add_child(_note_brosses_de_base)

	gauche.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_PLACEABLES_PALETTE")))
	_brosses_placeables = VBoxContainer.new()
	_brosses_placeables.add_theme_constant_override("separation", 4)
	gauche.add_child(_brosses_placeables)

	# --- Les MATÉRIAUX : ce que chaque code MONTRE (murs, portes, niches, grilles…) ---
	gauche.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_MATERIAUX_CHAQUE")))
	_brosses_materiaux = VBoxContainer.new()
	_brosses_materiaux.add_theme_constant_override("separation", 4)
	gauche.add_child(_brosses_materiaux)
	var gestes_materiau := HBoxContainer.new()
	gauche.add_child(gestes_materiau)
	gestes_materiau.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_MATERIAU"), _demander_un_materiau_neuf,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_FABRIQUER_MATERIAU")
	))
	gestes_materiau.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_EXISTANT"), _demander_un_materiau_existant,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TIP_MATERIAU_EXISTANT")
	))
	var note_materiaux := _etiquette(Traduction.texte(
		"EDITEUR_CARTE_INTERFACE_TEXT_MATERIAU_HABILLE"
	))
	note_materiaux.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_materiaux.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AIDE)
	note_materiaux.add_theme_font_size_override("font_size", 12)
	gauche.add_child(note_materiaux)
	# Premier remplissage (aucun étage encore ouvert : tous les codes de base sont proposés).
	_rafraichir_les_brosses_de_base()

	gauche.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_TAILLE_GRILLE")))
	var ligne_taille := HBoxContainer.new()
	gauche.add_child(ligne_taille)
	ligne_taille.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_LONGUEUR_ABREGE")))
	_spin_largeur = SpinBox.new()
	_spin_largeur.min_value = 3.0
	_spin_largeur.max_value = 80.0
	_spin_largeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_taille.add_child(_spin_largeur)
	ligne_taille.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_HAUTEUR_ABREGE")))
	_spin_hauteur = SpinBox.new()
	_spin_hauteur.min_value = 3.0
	_spin_hauteur.max_value = 80.0
	_spin_hauteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_taille.add_child(_spin_hauteur)
	gauche.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_REDIMENSIONNER"),
		func() -> void: redimensionner(int(_spin_largeur.value), int(_spin_hauteur.value)),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHANGER_NOMBRE")
	))

	var ligne_zoom := HBoxContainer.new()
	gauche.add_child(ligne_zoom)
	ligne_zoom.add_child(_bouton(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_15"), func() -> void: regler_le_zoom(_taille_case - ZOOM_PAS)))
	ligne_zoom.add_child(_bouton(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_16"), func() -> void: regler_le_zoom(_taille_case + ZOOM_PAS)))

	# --- Le centre : le canevas, dans un défilement ---
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override("separation", 4)
	corps.add_child(centre)
	_defilement_grille = ScrollContainer.new()
	_defilement_grille.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement_grille.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.add_child(_defilement_grille)
	_grille = GrilleDeCarte.new()
	_grille.name = "GrilleDeCarte"
	_grille.case_cliquee.connect(_sur_clic_de_case)
	_grille.case_survolee.connect(_sur_survol_de_case)
	_grille.molette.connect(func(tournee: int) -> void: regler_le_zoom(_taille_case + tournee * 6))
	_grille.deplacement.connect(defiler_la_carte)
	_defilement_grille.add_child(_grille)
	_curseur = _etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_SURVOLEZ_GRILLE"))
	centre.add_child(_curseur)

	# --- La colonne de droite : la case, la table de placeables, la fiche de l'étage ---
	var defilement_droite := ScrollContainer.new()
	defilement_droite.custom_minimum_size = Vector2(430, 0)
	defilement_droite.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corps.add_child(defilement_droite)
	var droite := VBoxContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	droite.add_theme_constant_override("separation", 6)
	defilement_droite.add_child(droite)

	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CASE_SELECTIONNEE")))
	_resume_case = _etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CLIQUEZ_CASE"))
	_resume_case.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_case)
	var gestes_case := HBoxContainer.new()
	droite.add_child(gestes_case)
	_btn_arrivee = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_ARRIVEE_ICI"), func() -> void: definir_arrivee(_case_selectionnee),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_POSER_POINT")
	)
	gestes_case.add_child(_btn_arrivee)
	_btn_sens = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_TOURNER_SENS"),
		func() -> void:
			if _etage != null:
				definir_arrivee(_etage.position_arrivee_defaut, _etage.direction_arrivee_defaut + 1),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_FAIRE_TOURNER")
	)
	gestes_case.add_child(_btn_sens)
	_btn_effacer_evenement = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_EFFACER_EVENEMENT"), func() -> void: effacer_evenement(_case_selectionnee),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_RETIRER_EVENEMENT")
	)
	droite.add_child(_btn_effacer_evenement)

	# --- Les LIAISONS PROPRES À LA CASE SÉLECTIONNÉE : un escalier à débouchés multiples, un monte-charge ---
	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_LIAISONS_CASE")))
	_resume_connexions_case = _etiquette("")
	_resume_connexions_case.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_connexions_case)
	_liste_connexions_case = VBoxContainer.new()
	_liste_connexions_case.add_theme_constant_override("separation", 6)
	droite.add_child(_liste_connexions_case)
	_btn_connexion_case = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_DESTINATION_CASE"),
		_ajouter_une_destination_a_la_case_selectionnee,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AJOUTER_DESTINATION")
	)
	droite.add_child(_btn_connexion_case)
	var note_connexions_case := _etiquette(Traduction.texte(
		"EDITEUR_CARTE_INTERFACE_TEXT_SELECTIONNEZ_CASE"
	))
	note_connexions_case.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_connexions_case.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note_connexions_case.add_theme_font_size_override("font_size", 12)
	droite.add_child(note_connexions_case)

	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_TABLE_PLACEABLES")))
	_resume_palette = _etiquette("")
	_resume_palette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_palette)
	_liste_palette = VBoxContainer.new()
	_liste_palette.add_theme_constant_override("separation", 4)
	droite.add_child(_liste_palette)
	var gestes_palette := HBoxContainer.new()
	droite.add_child(gestes_palette)
	gestes_palette.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AJOUTER"), _demander_un_placeable_existant,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TIP_PLACEABLE_EXISTANT")
	))
	gestes_palette.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CREER"), _demander_un_placeable_neuf,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TIP_PLACEABLE_NEUF")
	))
	var note_palette := _etiquette(Traduction.texte(
		"EDITEUR_CARTE_INTERFACE_TEXT_CHAQUE_LIGNE"
	))
	note_palette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_palette.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AIDE)
	note_palette.add_theme_font_size_override("font_size", 12)
	droite.add_child(note_palette)

	# --- La fiche de rencontre & le trésor de l'étage (`FicheRencontre` + `DonjonEtage`) ---
	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_34")))
	_resume_table = _etiquette("")
	_resume_table.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_table)
	var gestes_table := HBoxContainer.new()
	droite.add_child(gestes_table)
	_btn_modifier_table = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_35"), ouvrir_l_editeur_de_table,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_OUVRIR_EDITEUR")
	)
	gestes_table.add_child(_btn_modifier_table)
	_btn_table_existante = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"), _demander_une_table,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TIP_TABLE_EXISTANTE")
	)
	gestes_table.add_child(_btn_table_existante)
	_btn_table_neuve = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_NOUVELLE"), creer_une_table,
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_FABRIQUER_FICHE")
	)
	gestes_table.add_child(_btn_table_neuve)
	var note_table := _etiquette(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_FICHE_RENCONTRE")
	)
	note_table.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_table.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note_table.add_theme_font_size_override("font_size", 12)
	droite.add_child(note_table)

	# --- Les ZONES DE RENCONTRE : des tables peintes sur la grille ---
	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_ZONES_RENCONTRE")))
	_resume_zones = _etiquette("")
	_resume_zones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_zones)
	_liste_zones = VBoxContainer.new()
	_liste_zones.add_theme_constant_override("separation", 4)
	droite.add_child(_liste_zones)
	_btn_zone_neuve = _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_42"), func() -> void: ajouter_une_zone(null),
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_43")
	)
	droite.add_child(_btn_zone_neuve)
	var note_zones := _etiquette(Traduction.texte(
		"EDITEUR_CARTE_INTERFACE_TEXT_ZONE_PEINT"
	))
	note_zones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_zones.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note_zones.add_theme_font_size_override("font_size", 12)
	droite.add_child(note_zones)

	droite.add_child(_titre(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_FICHE_ETAGE")))
	var ligne_nom := HBoxContainer.new()
	droite.add_child(ligne_nom)
	ligne_nom.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_NOM_AFFICHE")))
	_champ_nom = LineEdit.new()
	_champ_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_nom.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement or _etage == null:
			return
		_etage.nom_affiche = texte
		_marquer_modifie()
	)
	ligne_nom.add_child(_champ_nom)
	var ligne_id := HBoxContainer.new()
	droite.add_child(ligne_id)
	ligne_id.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_IDENTIFIANT")))
	_champ_id = LineEdit.new()
	_champ_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_id.tooltip_text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TIP_SLUG_QUETES")
	_champ_id.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement or _etage == null:
			return
		_etage.id_etage = texte
		_marquer_modifie()
	)
	ligne_id.add_child(_champ_id)
	var ligne_rencontre := HBoxContainer.new()
	droite.add_child(ligne_rencontre)
	ligne_rencontre.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_RENCONTRE")))
	_champ_rencontre = SpinBox.new()
	_champ_rencontre.min_value = 0.0
	_champ_rencontre.max_value = 100.0
	_champ_rencontre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_rencontre.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement or _etage == null:
			return
		_etage.taux_rencontre_par_pas = int(valeur)
		_marquer_modifie()
	)
	ligne_rencontre.add_child(_champ_rencontre)
	_resume_arrivee = _etiquette("")
	_resume_arrivee.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_arrivee)

	# --- Les CONNEXIONS (ESCALIERS) : chemins vers les étages et cases d'arrivée chez eux ---
	_ajouter_les_connexions(droite)

	var note := _etiquette(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_TEXTURES_RENCONTRES")
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note.add_theme_font_size_override("font_size", 12)
	droite.add_child(note)

	var aide := _etiquette(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CLIC_GAUCHE")
	)
	aide.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	aide.add_theme_font_size_override("font_size", 12)
	colonne.add_child(aide)


## LA SECTION « CONNEXIONS (ESCALIERS) » — les mêmes champs que l'inspecteur de Godot, avec en plus la case
## d'arrivée qu'on peut cliquer directement sur la grille de l'étage cible.
func _ajouter_les_connexions(parent: VBoxContainer) -> void:
	parent.add_child(_titre(Traduction.texte("EDITEUR_CARTE_CONNEXIONS_TEXT_CONNEXIONS_ESCALIERS")))
	var note_connexions := _etiquette(Traduction.texte(
		"EDITEUR_CARTE_CONNEXIONS_TEXT_CHEMIN_DESIGNE"
	))
	note_connexions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_connexions.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note_connexions.add_theme_font_size_override("font_size", 12)
	parent.add_child(note_connexions)
	_construire_une_connexion(parent, true)
	_construire_une_connexion(parent, false)


func _construire_une_connexion(parent: VBoxContainer, est_superieure: bool) -> void:
	var libelle := Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_ESCALIER_MONTANT") \
		if est_superieure else Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_ESCALIER_DESCENDANT")
	parent.add_child(_etiquette(libelle))
	var ligne_chemin := HBoxContainer.new()
	parent.add_child(ligne_chemin)
	var champ := LineEdit.new()
	champ.editable = false
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ.placeholder_text = Traduction.texte("EDITEUR_CARTE_CONNEXION_PLACEHOLDER_AUCUN_ETAGE")
	ligne_chemin.add_child(champ)
	ligne_chemin.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"),
		func() -> void: _demander_le_chemin_de_connexion(est_superieure),
		Traduction.texte("EDITEUR_CARTE_CONNEXION_PLACEHOLDER_CHOISIR_PROJET")
	))
	ligne_chemin.add_child(_bouton(
		"✕", func() -> void: definir_chemin_de_connexion(est_superieure, ""),
		Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_DEBRANCHER_CET")
	))
	var ligne_pos := HBoxContainer.new()
	parent.add_child(ligne_pos)
	ligne_pos.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_ARRIVEE")))
	var spin_x := SpinBox.new()
	spin_x.min_value = 0.0
	spin_x.max_value = 999.0
	spin_x.prefix = "x "
	spin_x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_x.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement or _etage == null:
			return
		var coord := _position_de_connexion(est_superieure)
		coord.x = int(valeur)
		definir_arrivee_de_connexion(est_superieure, coord)
	)
	ligne_pos.add_child(spin_x)
	var spin_y := SpinBox.new()
	spin_y.min_value = 0.0
	spin_y.max_value = 999.0
	spin_y.prefix = "y "
	spin_y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_y.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement or _etage == null:
			return
		var coord := _position_de_connexion(est_superieure)
		coord.y = int(valeur)
		definir_arrivee_de_connexion(est_superieure, coord)
	)
	ligne_pos.add_child(spin_y)
	var bouton_grille := _bouton(
		Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_CHOISIR_GRILLE"),
		func() -> void: _choisir_l_arrivee_sur_la_grille(est_superieure),
		Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_OUVRIR_GRILLE")
	)
	ligne_pos.add_child(bouton_grille)
	if est_superieure:
		_champ_connexion_superieure = champ
		_spin_arrivee_superieure_x = spin_x
		_spin_arrivee_superieure_y = spin_y
		_bouton_grille_connexion_superieure = bouton_grille
	else:
		_champ_connexion_inferieure = champ
		_spin_arrivee_inferieure_x = spin_x
		_spin_arrivee_inferieure_y = spin_y
		_bouton_grille_connexion_inferieure = bouton_grille


## LES AUTRES ÉTAGES DU PROJET (tous ceux de `fichiers_d_etages`, sauf celui ouvert : un escalier ne se relie
## pas à lui-même).
func _autres_etages() -> Array[String]:
	var chemins: Array[String] = []
	for chemin in fichiers_d_etages():
		if chemin == _chemin:
			continue
		chemins.append(chemin)
	return chemins


func _libelle_de_menu_d_etage(chemin: String) -> String:
	var cible := load(chemin) as DonjonEtage
	var libelle := chemin.trim_prefix("res://")
	if cible != null and not cible.nom_affiche.strip_edges().is_empty():
		libelle = "%s — %s" % [cible.nom_affiche, libelle]
	return libelle


## LE MENU « CHOISIR… » D'UNE CONNEXION : les autres étages du projet, plus « aucun » pour débrancher.
func _demander_le_chemin_de_connexion(est_superieure: bool) -> void:
	if _etage == null:
		return
	var chemins := _autres_etages()
	var menu := PopupMenu.new()
	menu.name = "MenuConnexion"
	menu.add_item(Traduction.texte("EDITEUR_CARTE_CHEMIN_DE_CONNEXION_TEXT_AUCUN_DEBRANCHER"), 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(_libelle_de_menu_d_etage(chemins[i]), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("EDITEUR_CARTE_CHEMIN_DE_CONNEXION_TEXT_EMPTY"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(func(id: int) -> void:
		menu.queue_free()
		if id == 0:
			definir_chemin_de_connexion(est_superieure, "")
		elif id > 0 and id <= chemins.size():
			definir_chemin_de_connexion(est_superieure, chemins[id - 1])
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


## LA GRILLE DE L'ÉTAGE CIBLE POUR UNE CONNEXION D'ÉTAGE : un clic sur une case pose la case d'arrivée.
func _choisir_l_arrivee_sur_la_grille(est_superieure: bool) -> void:
	var cible := _etage_cible_de_la_connexion(est_superieure)
	if cible == null:
		return
	var actuelle := _position_de_connexion(est_superieure)
	_ouvrir_le_choix_de_case_cible(cible, actuelle, func(coord: Vector2i) -> void:
		definir_arrivee_de_connexion(est_superieure, coord)
	)


## LA GRILLE DE L'ÉTAGE CIBLE, dans une fenêtre : un clic gauche sur une case rend la coordonnée à `au_choix`
## (qui l'écrit sur la liaison — celle de l'étage ou celle de la case sélectionnée).
func _ouvrir_le_choix_de_case_cible(cible: DonjonEtage, arrivee_actuelle: Vector2i, au_choix: Callable) -> void:
	if cible == null:
		return
	var dialogue := AcceptDialog.new()
	dialogue.name = "ChoixArriveeConnexion"
	dialogue.title = Traduction.texte("EDITEUR_CARTE_CHOIX_DE_CASE_CIBLE_TEXT_ARRIVEE") % cible.nom_affiche
	dialogue.ok_button_text = Traduction.texte("COMMON_FERMER_TEXT")
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	dialogue.add_child(boite)
	var lecture := _etiquette(
		Traduction.texte("EDITEUR_CARTE_CHOIX_DE_CASE_CIBLE_TEXT_3") \
		% [arrivee_actuelle.x, arrivee_actuelle.y]
	)
	boite.add_child(lecture)
	var defilement := ScrollContainer.new()
	boite.add_child(defilement)
	var grille_cible := GrilleDeCarte.new()
	grille_cible.name = "GrilleDeLaCible"
	grille_cible.etage = cible
	grille_cible.taille_case = 36
	grille_cible.coord_selectionnee = arrivee_actuelle
	var taille := grille_cible.taille_du_dessin()
	grille_cible.custom_minimum_size = taille
	grille_cible.size = taille
	defilement.add_child(grille_cible)
	defilement.custom_minimum_size = Vector2(minf(taille.x, 640.0), minf(taille.y, 480.0))
	grille_cible.case_survolee.connect(func(coord: Vector2i) -> void:
		if coord.x < 0 or coord.y < 0:
			return
		lecture.text = Traduction.texte("EDITEUR_CARTE_CHOIX_DE_CASE_CIBLE_TEXT_SURVOL_CLIQUEZ") \
			% [coord.x, coord.y]
	)
	grille_cible.case_cliquee.connect(func(coord: Vector2i, bouton: int) -> void:
		if bouton != MOUSE_BUTTON_LEFT:
			return
		au_choix.call(coord)
		lecture.text = Traduction.texte("EDITEUR_CARTE_CHOIX_DE_CASE_CIBLE_TEXT_5") % [coord.x, coord.y]
		grille_cible.coord_selectionnee = coord
		grille_cible.actualiser()
		dialogue.hide()
		dialogue.queue_free()
	)
	add_child(dialogue)
	dialogue.popup_centered()


# ------------------------------------------------------------------------------
# LES LIAISONS DE LA CASE SÉLECTIONNÉE (escalier à débouchés multiples / monte-charge)
# ------------------------------------------------------------------------------

func _ajouter_une_destination_a_la_case_selectionnee() -> void:
	if _etage == null or not _coordonnee_valide(_case_selectionnee):
		return
	ajouter_destination_de_case(_case_selectionnee)


## LE MENU « CHOISIR L'ÉTAGE CIBLE » D'UNE DESTINATION DE CASE : les autres étages du projet.
func _demander_le_chemin_d_une_destination(coord: Vector2i, index: int) -> void:
	if _etage == null:
		return
	var chemins := _autres_etages()
	var menu := PopupMenu.new()
	menu.name = "MenuDestinationCase"
	for i in range(chemins.size()):
		menu.add_item(_libelle_de_menu_d_etage(chemins[i]), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("EDITEUR_CARTE_CHEMIN_DE_CONNEXION_TEXT_EMPTY"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(func(id: int) -> void:
		menu.queue_free()
		if id > 0 and id <= chemins.size():
			regler_chemin_de_destination(coord, index, chemins[id - 1])
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


## LA GRILLE DE L'ÉTAGE CIBLE D'UNE DESTINATION DE CASE : un clic pose la case d'arrivée chez lui.
func _choisir_l_arrivee_d_une_destination_sur_la_grille(coord: Vector2i, index: int) -> void:
	var liste := _destinations_brutes(coord)
	if index < 0 or index >= liste.size():
		return
	var entree := liste[index]
	var cible := _charger_l_etage_cible(str(entree.get("chemin", "")))
	if cible == null:
		return
	var actuelle := _position_brute(entree)
	_ouvrir_le_choix_de_case_cible(cible, actuelle, func(pos: Vector2i) -> void:
		definir_arrivee_de_destination(coord, index, pos)
	)


## UNE LIGNE DE DESTINATION DE CASE : le bouton de l'étage cible + « ✕ », puis x / y + « Grille… ».
func _ligne_de_destination_de_case(coord: Vector2i, index: int, entree: Dictionary) -> VBoxContainer:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 2)
	var ligne_cible := HBoxContainer.new()
	bloc.add_child(ligne_cible)
	var chemin := str(entree.get("chemin", ""))
	var texte_cible := (
		_libelle_de_l_etage_cible(chemin) if not chemin.is_empty()
		else Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_2")
	)
	var bouton_cible := _bouton(
		texte_cible,
		func() -> void: _demander_le_chemin_d_une_destination(coord, index),
		chemin if not chemin.is_empty() else Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_3")
	)
	bouton_cible.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_cible.clip_text = true
	ligne_cible.add_child(bouton_cible)
	var retirer := _bouton(
		"✕", func() -> void: retirer_destination_de_case(coord, index),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_RETIRER_DESTINATION")
	)
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne_cible.add_child(retirer)
	var ligne_pos := HBoxContainer.new()
	bloc.add_child(ligne_pos)
	ligne_pos.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_CONNEXION_TEXT_ARRIVEE")))
	var arrivee := _position_brute(entree)
	var spin_x := SpinBox.new()
	spin_x.min_value = 0.0
	spin_x.max_value = 999.0
	spin_x.prefix = "x "
	spin_x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_x.value = float(arrivee.x)
	spin_x.value_changed.connect(func(valeur: float) -> void:
		_sur_coordonnee_de_destination_modifiee(coord, index, true, int(valeur))
	)
	ligne_pos.add_child(spin_x)
	var spin_y := SpinBox.new()
	spin_y.min_value = 0.0
	spin_y.max_value = 999.0
	spin_y.prefix = "y "
	spin_y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_y.value = float(arrivee.y)
	spin_y.value_changed.connect(func(valeur: float) -> void:
		_sur_coordonnee_de_destination_modifiee(coord, index, false, int(valeur))
	)
	ligne_pos.add_child(spin_y)
	var cible := _charger_l_etage_cible(chemin)
	var bouton_grille := _bouton(
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_GRILLE"),
		func() -> void: _choisir_l_arrivee_d_une_destination_sur_la_grille(coord, index),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_OUVRIR_GRILLE") % cible.nom_affiche \
		if cible != null else Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_CHOISISSEZ_ABORD")
	)
	bouton_grille.disabled = cible == null
	ligne_pos.add_child(bouton_grille)
	return bloc


## UNE BOÎTE x/y D'UNE DESTINATION A CHANGÉ : on écrit la coordonnée sans reconstruire la liste (sinon la
## boîte qui a déclenché le signal serait détruite sous le curseur), puis on relit l'état et les reproches.
func _sur_coordonnee_de_destination_modifiee(coord: Vector2i, index: int, est_x: bool, valeur: int) -> void:
	if _en_rafraichissement or _etage == null:
		return
	var liste := _destinations_brutes(coord)
	if index < 0 or index >= liste.size():
		return
	var pos := _position_brute(liste[index])
	if est_x:
		pos.x = valeur
	else:
		pos.y = valeur
	if _ecrire_arrivee_de_destination(coord, index, pos):
		_rafraichir_l_etat()
		_rafraichir_les_avertissements()


## LA LISTE DES DESTINATIONS DE LA CASE SÉLECTIONNÉE, reconstruite à chaque rafraîchissement.
func _rafraichir_les_connexions_de_case() -> void:
	if _resume_connexions_case == null:
		return
	if _liste_connexions_case != null:
		for enfant in _liste_connexions_case.get_children():
			_liste_connexions_case.remove_child(enfant)
			enfant.queue_free()
	var a_une_case := _etage != null and _coordonnee_valide(_case_selectionnee)
	if _btn_connexion_case != null:
		_btn_connexion_case.disabled = not a_une_case
	if not a_une_case:
		_resume_connexions_case.text = Traduction.texte(
			"EDITEUR_CARTE_CONNEXIONS_DE_CASE_TEXT_SELECTIONNEZ_CASE"
		)
		return
	var coord := _case_selectionnee
	var code := _etage.get_code_case(coord)
	var destinations := _destinations_brutes(coord)
	if destinations.is_empty():
		_resume_connexions_case.text = Traduction.texte(
			"EDITEUR_CARTE_CONNEXIONS_DE_CASE_TEXT_2"
		) % [coord.x, coord.y, code]
		return
	_resume_connexions_case.text = Traduction.texte(
		"EDITEUR_CARTE_CONNEXIONS_DE_CASE_TEXT_3"
	) % [coord.x, coord.y, code, destinations.size()]
	for i in range(destinations.size()):
		_liste_connexions_case.add_child(_ligne_de_destination_de_case(coord, i, destinations[i]))


func _etiquette(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	return etiquette


## UNE NOTE DANS UN DIALOGUE : un texte qui revient à la ligne, avec une largeur minimale FIXÉE.
## ⚠️ Dans une fenêtre AcceptDialog, un Label `autowrap` sans largeur minimale voit sa taille calculée sur
## 1 pixel de large : il demande alors des milliers de pixels de haut, la fenêtre s'étire hors écran et ses
## boutons (Générer…, Créer, Annuler) disparaissent en bas. `largeur` est celle de la colonne du dialogue.
func _note_de_dialogue(texte: String, largeur: float) -> Label:
	var note := _etiquette(texte)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.custom_minimum_size.x = largeur
	return note


func _titre(texte: String) -> Label:
	var etiquette := _etiquette(texte)
	etiquette.add_theme_font_size_override("font_size", 14)
	etiquette.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	return etiquette


func _bouton(texte: String, action: Callable, infobulle: String = "") -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.tooltip_text = infobulle
	bouton.pressed.connect(action)
	return bouton


## CTRL+S ENREGISTRE, COMME DANS L'ÉDITEUR DE DONNÉES — et rien d'autre ne réagit au clavier.
func _unhandled_key_input(evenement: InputEvent) -> void:
	var touche := evenement as InputEventKey
	if touche == null or not touche.pressed or not touche.ctrl_pressed:
		return
	if touche.keycode != KEY_S:
		return
	enregistrer()
	accept_event()


# ==============================================================================
# LES GESTES DE L'INTERFACE
# ==============================================================================

func _remplir_les_etages() -> void:
	_choix_etage.clear()
	for chemin in fichiers_d_etages():
		_choix_etage.add_item(chemin.get_file().get_basename())
		_choix_etage.set_item_metadata(_choix_etage.item_count - 1, chemin)
	if _choix_etage.item_count == 0 and _etat != null:
		_etat.text = Traduction.texte("EDITEUR_CARTE_ETAGES_TEXT") % DOSSIER_DES_ETAGES
	_selectionner_l_etage_courant()


func _selectionner_l_etage_courant() -> void:
	if _choix_etage == null:
		return
	for i in range(_choix_etage.item_count):
		if str(_choix_etage.get_item_metadata(i)) == _chemin:
			_choix_etage.select(i)
			return


func _choisir_etage(index: int) -> void:
	if _choix_etage == null or index < 0:
		return
	var chemin := str(_choix_etage.get_item_metadata(index))
	if chemin == _chemin:
		return
	if _modifie:
		var fenetre := ConfirmationDialog.new()
		fenetre.title = Traduction.texte("EDITEUR_DONNEES_FAMILLE_TEXT")
		fenetre.dialog_text = (
			Traduction.texte("EDITEUR_DONNEES_SELECTION_TEXT_2")
			% [_chemin.get_file(), chemin.get_file()]
		)
		fenetre.ok_button_text = Traduction.texte("COMMON_OUI_ABANDONNER_TEXT")
		fenetre.confirmed.connect(func() -> void:
			fenetre.queue_free()
			charger(chemin)
		)
		fenetre.canceled.connect(func() -> void:
			fenetre.queue_free()
			_selectionner_l_etage_courant()
		)
		add_child(fenetre)
		fenetre.popup_centered()
		return
	charger(chemin)


func _sur_clic_de_case(coord: Vector2i, bouton: int) -> void:
	if _etage == null or not _coordonnee_valide(coord):
		return
	_case_selectionnee = coord
	if en_selection():
		# MODE SÉLECTION : le clic choisit la case, il ne repeint ni n'efface rien.
		pass
	elif _brosse_zone >= 0:
		# EN MODE ZONE, le clic ne touche QUE la zone : le code, l'événement et le placeable de la case
		# restent tels quels. Le clic droit efface la zone de la case.
		if bouton == MOUSE_BUTTON_RIGHT:
			effacer_zone(coord)
		else:
			peindre_zone(coord, _brosse_zone)
	elif bouton == MOUSE_BUTTON_RIGHT:
		effacer_case(coord)
	else:
		peindre(coord)
	# Même quand rien n'a changé (on repeint la même chose), la case doit se montrer sélectionnée.
	_rafraichir_tout()


func _sur_survol_de_case(coord: Vector2i) -> void:
	_afficher_le_survol(coord)


## CE QUE LIT LA LIGNE DE SURVOL. Elle se relit à CHAQUE rafraîchissement (et pas seulement quand la souris
## bouge) : après un clic qui peint ou gomme la case sous le curseur, la ligne annoncerait encore l'ANCIEN
## code de la case.
func _afficher_le_survol(coord: Vector2i) -> void:
	if _curseur == null:
		return
	if _etage == null or not _coordonnee_valide(coord):
		_curseur.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_SURVOLEZ_GRILLE")
		return
	var texte := Traduction.texte("EDITEUR_CARTE_SURVOL_TEXT_SURVOL_CODE") % [
		coord.x, coord.y, _etage.get_code_case(coord)
	]
	var zone: int = _etage.index_de_zone(coord)
	if zone >= 0:
		texte += Traduction.texte("EDITEUR_CARTE_SURVOL_TEXT_ZONE") % (zone + 1)
	var materiau: Materiau = _etage.materiau_de_case(_etage.get_code_case(coord))
	if materiau != null:
		texte += Traduction.texte("EDITEUR_CARTE_SURVOL_TEXT_NOTE") % materiau.nom_lisible()
	_curseur.text = texte


func _demander_un_niveau_neuf() -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_NOUVEAU_NIVEAU")
	fenetre.ok_button_text = Traduction.texte("COMMON_CREER_TEXT")
	fenetre.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(480, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_NOM_FICHIER")))
	var champ := LineEdit.new()
	champ.placeholder_text = Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_PLACEHOLDER_EX_CRYPTES")
	colonne.add_child(champ)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_PLACEHOLDER_DONJON_OU")))
	var choix := OptionButton.new()
	choix.add_item(Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_AUCUN_RATTACHER"))
	var sites: Array[FicheSite] = []
	for site in DefinitionsSites.get_tous():
		if site != null and site.est_un_donjon():
			sites.append(site)
			choix.add_item("%s (%s)" % [site.nom, site.id])
	colonne.add_child(choix)
	colonne.add_child(_note_de_dialogue(
		Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_NIVEAU_NAIT"), 480.0
	))
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var site_choisi: FicheSite = null
		if choix.selected >= 1 and choix.selected - 1 < sites.size():
			site_choisi = sites[choix.selected - 1]
		var erreur := nouveau(champ.text, DOSSIER_DES_ETAGES, site_choisi)
		if erreur == ERR_ALREADY_EXISTS:
			_etat.text = Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_ERR_ALREADY_EXISTS")
		elif erreur != OK:
			_etat.text = Traduction.texte("EDITEUR_CARTE_NIVEAU_NEUF_TEXT_OK") % erreur
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


## LA FENÊTRE « GÉNÉRER » : le menu des algorithmes de `GenerateurDeDonjon`, leurs réglages propres
## (`PARAMETRES`, reconstruits au changement d'algorithme), la taille et la graine (0 = au hasard). Le
## résultat remplace la grille de l'étage ouvert (voir `generer`).
func _demander_une_generation() -> void:
	if _etage == null:
		return
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_TITRE")
	fenetre.ok_button_text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_GENERER")
	fenetre.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(460, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_ALGORITHME")))
	var choix := OptionButton.new()
	choix.name = "ChoixAlgorithme"
	var algorithmes: Array[int] = []
	for entree in GenerateurDeDonjon.ALGORITHMES:
		algorithmes.append(int(entree["id"]))
		choix.add_item(Traduction.texte(str(entree["nom"])))
	colonne.add_child(choix)
	# LES RÉGLAGES PROPRES À L'ALGORITHME CHOISI, reconstruits à chaque changement : chaque ligne est une
	# étiquette (son aide en infobulle) et un SpinBox entier, borné par `GenerateurDeDonjon.PARAMETRES`.
	var section_parametres := VBoxContainer.new()
	section_parametres.name = "ParametresGeneration"
	section_parametres.add_theme_constant_override("separation", 4)
	colonne.add_child(section_parametres)
	var spins: Dictionary = {}
	var construire_les_parametres := func(index: int) -> void:
		for enfant in section_parametres.get_children():
			section_parametres.remove_child(enfant)
			enfant.queue_free()
		spins.clear()
		var algo_courant: int = algorithmes[clampi(index, 0, algorithmes.size() - 1)]
		for definition in GenerateurDeDonjon.parametres_de(algo_courant):
			var ligne := HBoxContainer.new()
			ligne.add_theme_constant_override("separation", 8)
			section_parametres.add_child(ligne)
			var aide := Traduction.texte(str(definition["aide"]))
			var etiquette := _etiquette(Traduction.texte(str(definition["nom"])))
			etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			etiquette.tooltip_text = aide
			ligne.add_child(etiquette)
			var spin := SpinBox.new()
			spin.name = "Param_%s" % str(definition["cle"])
			spin.min_value = float(definition["min"])
			spin.max_value = float(definition["max"])
			spin.step = 1.0
			spin.rounded = true
			spin.value = float(definition["defaut"])
			spin.custom_minimum_size = Vector2(110, 0)
			spin.tooltip_text = aide
			ligne.add_child(spin)
			spins[str(definition["cle"])] = spin
	choix.item_selected.connect(construire_les_parametres)
	construire_les_parametres.call(0)
	var ligne_taille := HBoxContainer.new()
	colonne.add_child(ligne_taille)
	ligne_taille.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_LARGEUR")))
	var spin_largeur := SpinBox.new()
	spin_largeur.min_value = GenerateurDeDonjon.LARGEUR_MINIMALE
	spin_largeur.max_value = GenerateurDeDonjon.LARGEUR_MAXIMALE
	spin_largeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_largeur.value = clampi(
		_etage.get_largeur(), GenerateurDeDonjon.LARGEUR_MINIMALE, GenerateurDeDonjon.LARGEUR_PROPOSEE
	)
	ligne_taille.add_child(spin_largeur)
	ligne_taille.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_HAUTEUR")))
	var spin_hauteur := SpinBox.new()
	spin_hauteur.min_value = GenerateurDeDonjon.HAUTEUR_MINIMALE
	spin_hauteur.max_value = GenerateurDeDonjon.HAUTEUR_MAXIMALE
	spin_hauteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_hauteur.value = clampi(
		_etage.get_hauteur(), GenerateurDeDonjon.HAUTEUR_MINIMALE, GenerateurDeDonjon.HAUTEUR_PROPOSEE
	)
	ligne_taille.add_child(spin_hauteur)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_GRAINE")))
	var spin_graine := SpinBox.new()
	spin_graine.min_value = 0.0
	spin_graine.max_value = 999999999.0
	spin_graine.value = 0.0
	colonne.add_child(spin_graine)
	colonne.add_child(_note_de_dialogue(
		Traduction.texte("EDITEUR_CARTE_GENERATION_TEXT_NOTE"), 460.0
	))
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var algorithme: int = algorithmes[clampi(choix.selected, 0, algorithmes.size() - 1)]
		var valeurs: Dictionary = {}
		for cle in spins.keys():
			var spin: SpinBox = spins[cle] as SpinBox
			valeurs[str(cle)] = int(spin.value)
		generer(algorithme, int(spin_largeur.value), int(spin_hauteur.value), int(spin_graine.value), valeurs)
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


func _demander_un_placeable_neuf() -> void:
	if _etage == null:
		return
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_TEXT_NOUVEAU_PLACEABLE")
	fenetre.ok_button_text = Traduction.texte("COMMON_CREER_TEXT")
	fenetre.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(460, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_TEXT_NOM_PLACEABLE")))
	var champ_nom := LineEdit.new()
	champ_nom.placeholder_text = Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_PLACEHOLDER")
	colonne.add_child(champ_nom)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_PLACEHOLDER_CODE_GRILLE")))
	var champ_code := LineEdit.new()
	champ_code.placeholder_text = Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_PLACEHOLDER_3")
	colonne.add_child(champ_code)
	colonne.add_child(_note_de_dialogue(
		Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_NOTE"), 460.0
	))
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var cree := creer_placeable(champ_nom.text, champ_code.text)
		if cree == null:
			_etat.text = Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_TEXT_PLACEABLE_NON")
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


## LE DIALOGUE « ＋ Matériau… » : nom, code, image, surcouche facultative. Les images se choisissent par la
## fenêtre commune `ChoixDeRessource` (les cartes `_n`/`_e` accompagnent leur image, voir `creer_materiau`).
func _demander_un_materiau_neuf() -> void:
	if _etage == null:
		return
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_NOUVEAU_MATERIAU")
	fenetre.ok_button_text = Traduction.texte("COMMON_CREER_TEXT")
	fenetre.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(520, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_NOM_MATERIAU")))
	var champ_nom := LineEdit.new()
	champ_nom.placeholder_text = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_PLACEHOLDER_EX_MUR")
	colonne.add_child(champ_nom)
	colonne.add_child(_etiquette(Traduction.texte("EDITEUR_CARTE_PLACEABLE_NEUF_PLACEHOLDER_CODE_GRILLE")))
	var champ_code := LineEdit.new()
	champ_code.placeholder_text = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_PLACEHOLDER_EX_CRYPTE")
	colonne.add_child(champ_code)
	# ⚠️ L'état mutable passe par un dictionnaire : GDScript capture les variables locales par valeur.
	var choix := { "texture": "", "surcouche": "", "modele": "" }
	var ligne_image := HBoxContainer.new()
	colonne.add_child(ligne_image)
	var etiquette_image := _etiquette(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_IMAGE_AUCUNE"))
	etiquette_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_image.clip_text = true
	ligne_image.add_child(etiquette_image)
	ligne_image.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"),
		func() -> void:
			_choisir_une_image_de_materiau(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_IMAGE_MATERIAU"), func(chemin: String) -> void:
				choix["texture"] = chemin
				etiquette_image.text = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_IMAGE") % chemin.get_file()
			),
		Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_10")
	))
	var ligne_surcouche := HBoxContainer.new()
	colonne.add_child(ligne_surcouche)
	var etiquette_surcouche := _etiquette(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_SURCOUCHE_AUCUNE"))
	etiquette_surcouche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_surcouche.clip_text = true
	ligne_surcouche.add_child(etiquette_surcouche)
	ligne_surcouche.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"),
		func() -> void:
			_choisir_une_image_de_materiau(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_SURCOUCHE_MATERIAU"), func(chemin: String) -> void:
				choix["surcouche"] = chemin
				etiquette_surcouche.text = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_SURCOUCHE") % chemin.get_file()
			),
		Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_14")
	))
	var ligne_modele := HBoxContainer.new()
	colonne.add_child(ligne_modele)
	var etiquette_modele := _etiquette(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_MODELE_AUCUN"))
	etiquette_modele.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_modele.clip_text = true
	ligne_modele.add_child(etiquette_modele)
	ligne_modele.add_child(_bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"),
		func() -> void:
			_choisir_un_modele_de_materiau(Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_MODELE_MATERIAU"), func(chemin: String) -> void:
				choix["modele"] = chemin
				etiquette_modele.text = Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_MODELE") % chemin.get_file()
			),
		Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_CHOISIR_MODELE")
	))
	colonne.add_child(_note_de_dialogue(
		Traduction.texte("EDITEUR_CARTE_MATERIAU_NEUF_TEXT_FICHIER_ECRIT"), 520.0
	))
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var cree := creer_materiau(
			champ_nom.text, champ_code.text, str(choix["texture"]), str(choix["surcouche"]), "",
			str(choix["modele"]))
		if cree == null:
			_etat.text = Traduction.texte(
				"EDITEUR_CARTE_MATERIAU_NEUF_TEXT_MATERIAU_NON"
			)
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


## LA FENÊTRE DE CHOIX D'UNE IMAGE de matériau : les images de `DOSSIER_DES_TEXTURES`, rendues par leur
## chemin à l'appelant.
func _choisir_une_image_de_materiau(titre: String, au_choix: Callable) -> void:
	var chemins := chemins_de_textures()
	if chemins.is_empty():
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_PLACEABLE_TEXTURE_TEXT_EMPTY") % DOSSIER_DES_TEXTURES
		return
	ChoixDeRessource.ouvrir(self, titre, chemins, func(ressource: Resource) -> void:
		if ressource is Texture2D and not ressource.resource_path.is_empty():
			au_choix.call(ressource.resource_path)
	)


## LA FENÊTRE DE CHOIX D'UN MODÈLE 3D de matériau : les .gltf / .glb du dossier des modèles, rendus par leur
## chemin à l'appelant.
func _choisir_un_modele_de_materiau(titre: String, au_choix: Callable) -> void:
	var chemins := chemins_de_modeles()
	if chemins.is_empty():
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_PLACEABLE_MODELE_TEXT_EMPTY") % DOSSIER_DES_MODELES
		return
	ChoixDeRessource.ouvrir(self, titre, chemins, func(ressource: Resource) -> void:
		if ressource is PackedScene and not ressource.resource_path.is_empty():
			au_choix.call(ressource.resource_path)
	)


## LE MENU « ＋ Existant… » : les matériaux déjà écrits dans `DOSSIER_DES_MATERIAUX`.
func _demander_un_materiau_existant() -> void:
	if _etage == null:
		return
	var chemins := CatalogueDeDonnees.fichiers([DOSSIER_DES_MATERIAUX])
	if chemins.is_empty():
		_etat.text = (
			Traduction.texte("EDITEUR_CARTE_MATERIAU_EXISTANT_TEXT") % DOSSIER_DES_MATERIAUX
		)
		return
	var menu := PopupMenu.new()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].get_file().get_basename(), i)
		menu.set_item_metadata(i, chemins[i])
	menu.id_pressed.connect(func(id: int) -> void:
		var materiau := load(str(menu.get_item_metadata(id))) as Materiau
		if materiau != null:
			ajouter_materiau(materiau)
		menu.queue_free()
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


func _demander_un_placeable_existant() -> void:
	if _etage == null:
		return
	var chemins := CatalogueDeDonnees.fichiers([DOSSIER_DES_PLACEABLES])
	if chemins.is_empty():
		_etat.text = (
			Traduction.texte("EDITEUR_CARTE_PLACEABLE_EXISTANT_TEXT") % DOSSIER_DES_PLACEABLES
		)
		return
	var menu := PopupMenu.new()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].get_file().get_basename(), i)
		menu.set_item_metadata(i, chemins[i])
	menu.id_pressed.connect(func(id: int) -> void:
		var fiche := load(str(menu.get_item_metadata(id))) as FichePlaceable
		if fiche != null:
			ajouter_placeable_a_la_palette(fiche)
		menu.queue_free()
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


# ==============================================================================
# LE RAFRAÎCHISSEMENT — une seule porte, appelée après chaque geste
# ==============================================================================

func _rafraichir_tout() -> void:
	if _etage == null:
		if _grille != null:
			_grille.etage = null
			_grille.actualiser()
		if _etat != null:
			_etat.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AUCUN_ETAGE")
		return
	_en_rafraichissement = true
	_rafraichir_la_grille()
	_rafraichir_les_brosses()
	_rafraichir_les_materiaux()
	_rafraichir_la_palette()
	_rafraichir_la_case()
	_rafraichir_la_table()
	_rafraichir_les_zones()
	_rafraichir_les_champs()
	_rafraichir_les_avertissements()
	_en_rafraichissement = false
	_rafraichir_l_etat()
	if _grille != null:
		_afficher_le_survol(_grille.coord_survolee)


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	if _etage == null or _chemin.is_empty():
		_etat.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_AUCUN_ETAGE")
		return
	var marque := Traduction.texte("EDITEUR_DONNEES_ETAT_TEXT_MODIFIE_NON") if _modifie else Traduction.texte("EDITEUR_DONNEES_ETAT_TEXT_ENREGISTRE")
	_etat.text = "%s%s" % [_chemin.trim_prefix("res://").trim_prefix("user://"), marque]


func _rafraichir_la_grille() -> void:
	if _grille == null:
		return
	_grille.etage = _etage
	_grille.taille_case = _taille_case
	_grille.coord_selectionnee = _case_selectionnee
	var taille := _grille.taille_du_dessin()
	_grille.custom_minimum_size = taille
	_grille.size = taille
	_grille.actualiser()


## ⭐ LES CODES DE BASE QUI RESTENT À PEINDRE ICI : un code qui a déjà son MATÉRIAU dans la table de
## l'étage (même code exact) se peint par la brosse de ce matériau ; un code qui a un PLACEABLE dans la
## palette se peint par la brosse de ce placeable (qui écrit le code ET pose la fiche). Le montrer une
## troisième fois n'apprenait rien. Sans étage ouvert, tous les codes de base sont là.
func codes_de_base_montres() -> Array[String]:
	var codes: Array[String] = []
	for entree in CODES_DE_BASE:
		var code := str(entree["code"])
		if _etage != null and _code_a_deja_sa_brosse(code):
			continue
		codes.append(code)
	return codes


## CE CODE DE BASE A-T-IL DÉJÀ SA BROSSE AILLEURS dans l'éditeur (un matériau de ce code, ou un placeable de
## la palette qui porte ce code) ?
func _code_a_deja_sa_brosse(code: String) -> bool:
	if _etage == null:
		return false
	for materiau in _etage.materiaux:
		if materiau != null and materiau.code.strip_edges() == code:
			return true
	for fiche in palette_effective():
		if fiche != null and fiche.code.strip_edges() == code:
			return true
	return false


## Reconstruit la grille des brosses de code de base à partir de `codes_de_base_montres`.
func _rafraichir_les_brosses_de_base() -> void:
	if _grille_brosses_de_base == null:
		return
	for enfant in _grille_brosses_de_base.get_children():
		_grille_brosses_de_base.remove_child(enfant)
		enfant.queue_free()
	_brosses_de_base.clear()
	var montres := codes_de_base_montres()
	for entree in CODES_DE_BASE:
		var code := str(entree["code"])
		if not montres.has(code):
			continue
		var bouton := Button.new()
		var nom_du_code := Traduction.texte(str(entree["nom"]))
		bouton.text = "%s  %s" % [code, nom_du_code]
		bouton.tooltip_text = Traduction.texte("EDITEUR_CARTE_BROSSES_DE_BASE_TIP") % [code, nom_du_code]
		bouton.toggle_mode = true
		bouton.button_group = _groupe_brosses
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.set_pressed_no_signal(_brosse_zone < 0 and _brosse_placeable == null and _brosse == code)
		bouton.pressed.connect(choisir_brosse.bind(code))
		_grille_brosses_de_base.add_child(bouton)
		_brosses_de_base[code] = bouton
	if _note_brosses_de_base != null:
		var vide: bool = montres.is_empty() and _etage != null
		_note_brosses_de_base.visible = vide
		if vide:
			_note_brosses_de_base.text = Traduction.texte(
				"EDITEUR_CARTE_BROSSES_DE_BASE_TEXT"
			)


func _rafraichir_les_brosses() -> void:
	if _btn_selection != null:
		_btn_selection.set_pressed_no_signal(en_selection())
	if _brosses_placeables == null:
		return
	_rafraichir_les_brosses_de_base()
	for enfant in _brosses_placeables.get_children():
		_brosses_placeables.remove_child(enfant)
		enfant.queue_free()
	if _etage == null:
		return
	for fiche in palette_effective():
		var bouton := Button.new()
		var code := fiche.code.strip_edges() if not fiche.code.strip_edges().is_empty() else Traduction.texte("EDITEUR_CARTE_BROSSES_TEXT")
		bouton.text = "%s  %s" % [code, fiche.nom]
		bouton.toggle_mode = true
		bouton.button_group = _groupe_brosses
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.clip_text = true
		bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bouton.tooltip_text = Traduction.texte("EDITEUR_CARTE_BROSSES_TIP") % [fiche.nom, code]
		if not fiche.resource_path.is_empty():
			bouton.tooltip_text += "\n" + fiche.resource_path
		bouton.set_pressed_no_signal(_brosse_zone < 0 and _brosse_placeable == fiche)
		bouton.pressed.connect(choisir_brosse.bind(fiche.code, fiche))
		_brosses_placeables.add_child(bouton)


## LA LISTE DES MATÉRIAUX DE L'ÉTAGE : une ligne par matériau (sa brosse qui peint son code, et « ✕ » qui
## le retire de la table). Vide tant qu'aucun étage n'est ouvert.
func _rafraichir_les_materiaux() -> void:
	if _brosses_materiaux == null:
		return
	for enfant in _brosses_materiaux.get_children():
		_brosses_materiaux.remove_child(enfant)
		enfant.queue_free()
	if _etage == null:
		return
	for entree: Variant in _etage.materiaux:
		if not (entree is Materiau):
			continue
		var materiau := entree as Materiau
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 4)
		var bouton := Button.new()
		bouton.text = "%s  %s" % [materiau.code, materiau.nom_lisible()]
		bouton.toggle_mode = true
		bouton.button_group = _groupe_brosses
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.clip_text = true
		bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.tooltip_text = Traduction.texte("EDITEUR_CARTE_MATERIAUX_TIP_PEINDRE_CODE") % [materiau.code, materiau.nom_lisible()]
		if materiau.code.strip_edges() == CodesDonjon.PLAFOND:
			bouton.disabled = true
			bouton.tooltip_text = Traduction.texte(
				"EDITEUR_CARTE_MATERIAUX_TIP_SURFACE_MATERIAU"
			) % materiau.code
		if not materiau.resource_path.is_empty():
			bouton.tooltip_text += "\n" + materiau.resource_path
		bouton.set_pressed_no_signal(
			_brosse_zone < 0 and _brosse_placeable == null and _brosse == materiau.code
		)
		bouton.pressed.connect(choisir_materiau.bind(materiau))
		ligne.add_child(bouton)
		var retirer := _bouton(
			"✕", func() -> void: retirer_materiau(materiau),
			Traduction.texte("EDITEUR_CARTE_MATERIAUX_TEXT")
		)
		retirer.custom_minimum_size = Vector2(30, 0)
		ligne.add_child(retirer)
		_brosses_materiaux.add_child(ligne)


func _rafraichir_la_palette() -> void:
	if _liste_palette == null or _resume_palette == null:
		return
	for enfant in _liste_palette.get_children():
		_liste_palette.remove_child(enfant)
		enfant.queue_free()
	if _etage == null:
		_resume_palette.text = ""
		return
	var empruntee := _etage.placeables.is_empty()
	var site := _site_de_l_etage()
	var palette := palette_effective()
	if empruntee and site != null:
		_resume_palette.text = (
			Traduction.texte("EDITEUR_CARTE_PALETTE_TEXT_PALETTE_EMPRUNTEE")
			% site.nom
		)
	elif palette.is_empty():
		_resume_palette.text = (
			Traduction.texte("EDITEUR_CARTE_PALETTE_TEXT_AUCUN_PLACEABLE")
		)
	else:
		_resume_palette.text = Traduction.texte("EDITEUR_CARTE_PALETTE_TEXT_SINON") % palette.size()
	for fiche in palette:
		if fiche != null:
			_liste_palette.add_child(_ligne_de_palette(fiche))


func _ligne_de_palette(fiche: FichePlaceable) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	var etiquette_code := _etiquette(
		fiche.code.strip_edges() if not fiche.code.strip_edges().is_empty() else Traduction.texte("EDITEUR_CARTE_BROSSES_TEXT")
	)
	etiquette_code.custom_minimum_size = Vector2(84, 0)
	ligne.add_child(etiquette_code)
	var etiquette_nom := _etiquette(fiche.nom)
	etiquette_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_nom.clip_text = true
	etiquette_nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# L'info-bulle porte le fichier ET le résumé de l'éditeur de placeable (butin, gardien, fouille, piège…).
	etiquette_nom.tooltip_text = "%s\n%s" % [fiche.resource_path, EditeurDePlaceable.resume(fiche)]
	ligne.add_child(etiquette_nom)
	# ⭐ « Modifier… » ouvre l'éditeur du placeable (EditeurDePlaceable) par-dessus l'écran de cartes.
	var modifier := _bouton(
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_PALETTE_TEXT_MODIFIER"), func() -> void: ouvrir_l_editeur_de_placeable(fiche),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_PALETTE_TEXT_OUVRIR_EDITEUR")
	)
	modifier.custom_minimum_size = Vector2(84, 0)
	ligne.add_child(modifier)
	var retirer := _bouton("✕", func() -> void: retirer_placeable_de_la_palette(fiche),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_PALETTE_TEXT_RETIRER_PLACEABLE"))
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(retirer)
	return ligne


func _rafraichir_la_case() -> void:
	if _resume_case == null:
		return
	_rafraichir_les_connexions_de_case()
	var a_une_case := _etage != null and _coordonnee_valide(_case_selectionnee)
	if _btn_arrivee != null:
		_btn_arrivee.disabled = not a_une_case
	if _btn_sens != null:
		_btn_sens.disabled = _etage == null
	var a_un_evenement := a_une_case and _etage.evenements_cases.has(_case_selectionnee)
	if _btn_effacer_evenement != null:
		_btn_effacer_evenement.disabled = not a_un_evenement
	if not a_une_case:
		_resume_case.text = Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CLIQUEZ_CASE")
		return
	var code := _etage.get_code_case(_case_selectionnee)
	var lignes: Array[String] = [
		Traduction.texte("EDITEUR_CARTE_CASE_TEXT_CASE_CODE") % [_case_selectionnee.x, _case_selectionnee.y, code]
	]
	var materiau: Materiau = _etage.materiau_de_case(code)
	if materiau != null:
		lignes.append(Traduction.texte("EDITEUR_CARTE_CASE_TEXT_MATERIAU_CODE") % [materiau.nom_lisible(), materiau.code])
	var index_zone: int = _etage.index_de_zone(_case_selectionnee)
	if index_zone >= 0:
		var table_de_la_zone: FicheRencontre = null
		if index_zone < _etage.tables_rencontres.size():
			table_de_la_zone = _etage.tables_rencontres[index_zone]
		var resume_zone := Traduction.texte("EDITEUR_CARTE_CASE_TEXT_FICHE_RENCONTRE")
		if table_de_la_zone != null:
			resume_zone = EditeurDeTable.resume(table_de_la_zone)
		lignes.append(Traduction.texte("EDITEUR_CARTE_CASE_TEXT_ZONE_RENCONTRE") % [index_zone + 1, resume_zone])
	var brut: Variant = _etage.evenements_cases.get(_case_selectionnee, null)
	var evenement: Dictionary = brut if brut is Dictionary else {}
	if not evenement.is_empty():
		var placeable := CaseDonjon.get_placeable(evenement)
		if placeable != null:
			lignes.append(Traduction.texte("EDITEUR_CARTE_CASE_TEXT_PLACEABLE_CODE") % [placeable.nom, placeable.code])
		else:
			var resume := Traduction.texte("EDITEUR_CARTE_CASE_TEXT_SINON") % str(evenement.get("type", "?"))
			var message := str(evenement.get("message", ""))
			if not message.is_empty():
				resume += "\n« %s »" % message
			lignes.append(resume)
	_resume_case.text = "\n".join(PackedStringArray(lignes))


func _rafraichir_la_table() -> void:
	var a_une_table := _etage != null and _etage.table_rencontre != null
	if _btn_modifier_table != null:
		_btn_modifier_table.disabled = not a_une_table
	if _btn_table_existante != null:
		_btn_table_existante.disabled = _etage == null
	if _btn_table_neuve != null:
		_btn_table_neuve.disabled = _etage == null
	if _resume_table == null:
		return
	if _etage == null:
		_resume_table.text = ""
		return
	var lignes: Array[String] = []
	if not a_une_table:
		lignes.append(
			Traduction.texte("EDITEUR_CARTE_TABLE_TEXT_AUCUNE_FICHE")
		)
	else:
		var la_table := _etage.table_rencontre
		var nom_fichier := Traduction.texte("COMMON_SANS_FICHIER_TEXT")
		if not la_table.resource_path.is_empty():
			nom_fichier = la_table.resource_path.get_file()
		lignes.append("%s — %s" % [nom_fichier, EditeurDeTable.resume(la_table)])
	# ⭐ Le trésor de l'étage se montre TOUJOURS, même sans fiche de rencontre : les coffres et les boss
	# l'utilisent, eux, sans fiche.
	lignes.append(
		Traduction.texte("EDITEUR_CARTE_TABLE_TEXT_TRESOR_ETAGE")
		% EditeurDeTable.resume_du_tresor_de_l_etage(_etage)
	)
	_resume_table.text = "\n".join(PackedStringArray(lignes))


## LE PANNEAU DES ZONES DE RENCONTRE : le résumé et une ligne par zone (choisir la brosse, la fiche, ✕).
## ⚠️ Les lignes sont reconstruites à chaque rafraîchissement, comme la liste de la palette : leurs boutons
## « Zone n°… » entrent dans le MÊME groupe de brosses que les codes et les placeables, donc une seule brosse
## reste allumée.
func _rafraichir_les_zones() -> void:
	if _liste_zones == null:
		return
	for enfant in _liste_zones.get_children():
		_liste_zones.remove_child(enfant)
		enfant.queue_free()
	if _etage == null:
		if _resume_zones != null:
			_resume_zones.text = ""
		if _btn_zone_neuve != null:
			_btn_zone_neuve.disabled = true
		return
	if _btn_zone_neuve != null:
		_btn_zone_neuve.disabled = false
	if _resume_zones == null:
		return
	if _etage.tables_rencontres.is_empty():
		_resume_zones.text = (
			Traduction.texte("EDITEUR_CARTE_ZONES_TEXT_AUCUNE_ZONE")
		)
		return
	_resume_zones.text = (
		Traduction.texte("EDITEUR_CARTE_ZONES_TEXT_ZONE_PEINTE") % _etage.tables_rencontres.size()
	)
	for i in range(_etage.tables_rencontres.size()):
		_liste_zones.add_child(_ligne_de_zone(i))


## UNE LIGNE DE ZONE : le bouton-brosse, la fiche de rencontre (ou « — aucune — »), « Choisir… », « ＋ » et « ✕ ».
func _ligne_de_zone(index: int) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)
	var bouton_zone := Button.new()
	bouton_zone.text = Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TEXT_ZONE") % (index + 1)
	bouton_zone.toggle_mode = true
	bouton_zone.button_group = _groupe_brosses
	bouton_zone.focus_mode = Control.FOCUS_NONE
	bouton_zone.custom_minimum_size = Vector2(78, 0)
	bouton_zone.tooltip_text = Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TIP")
	bouton_zone.set_pressed_no_signal(_brosse_zone == index)
	bouton_zone.pressed.connect(choisir_zone.bind(index))
	ligne.add_child(bouton_zone)
	var la_table: FicheRencontre = _etage.tables_rencontres[index]
	var etiquette := _etiquette("")
	if la_table == null:
		etiquette.text = Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TEXT_AUCUNE_FICHE")
	else:
		var nom_fichier := Traduction.texte("COMMON_SANS_FICHIER_TEXT")
		if not la_table.resource_path.is_empty():
			nom_fichier = la_table.resource_path.get_file()
		etiquette.text = "%s — %s" % [nom_fichier, EditeurDeTable.resume(la_table)]
		etiquette.tooltip_text = la_table.resource_path
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.clip_text = true
	etiquette.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ligne.add_child(etiquette)
	var choisir := _bouton(
		Traduction.texte("EDITEUR_CARTE_INTERFACE_TEXT_CHOISIR"), _demander_une_table_pour_la_zone.bind(index),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TEXT_PRENDRE_FICHERENCONT")
	)
	ligne.add_child(choisir)
	var creer := _bouton(
		"＋", func() -> void: creer_une_table_pour_la_zone(index),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TEXT_CREER_FICHE")
	)
	creer.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(creer)
	var retirer := _bouton(
		"✕", func() -> void: retirer_la_zone(index),
		Traduction.texte("EDITEUR_CARTE_LIGNE_DE_ZONE_TEXT_RETIRER_ZONE")
	)
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(retirer)
	return ligne


## LE MENU « CHOISIR… » D'UNE ZONE : les fiches de rencontre du projet, plus « aucune » pour détacher celle de la zone.
func _demander_une_table_pour_la_zone(index: int) -> void:
	if _etage == null or index < 0 or index >= _etage.tables_rencontres.size():
		return
	var chemins := fichiers_de_tables()
	var menu := PopupMenu.new()
	menu.add_item(Traduction.texte("EDITEUR_CARTE_TABLE_POUR_LA_ZONE_TEXT_AUCUNE_REPLI"), 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("EDITEUR_CARTE_TABLE_POUR_LA_ZONE_TEXT_EMPTY"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(func(id: int) -> void:
		menu.queue_free()
		if id == 0:
			regler_la_table_de_la_zone(index, null)
		elif id > 0 and id <= chemins.size():
			regler_la_table_de_la_zone(index, load(chemins[id - 1]) as FicheRencontre)
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


func _rafraichir_les_champs() -> void:
	if _etage == null:
		return
	if _champ_nom != null:
		_champ_nom.text = _etage.nom_affiche
	if _champ_id != null:
		_champ_id.text = _etage.id_etage
	if _champ_rencontre != null:
		_champ_rencontre.value = float(_etage.taux_rencontre_par_pas)
	if _spin_largeur != null:
		_spin_largeur.value = float(_etage.get_largeur())
	if _spin_hauteur != null:
		_spin_hauteur.value = float(_etage.get_hauteur())
	if _resume_arrivee != null:
		var arrivee := _etage.position_arrivee_defaut
		var sens: String = NOMS_DES_SENS[posmod(_etage.direction_arrivee_defaut, 4)]
		_resume_arrivee.text = Traduction.texte("EDITEUR_CARTE_CHAMPS_TEXT") % [arrivee.x, arrivee.y, sens]
	_rafraichir_les_connexions()


## LE NOM LISIBLE D'UN ÉTAGE CIBLE pour le champ (le chemin complet reste dans l'infobulle) : deux étages du
## même donjon partagent leur dossier, le nom affiché les distingue d'un coup d'œil.
func _libelle_de_l_etage_cible(chemin: String) -> String:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return ""
	var cible := load(chemin) as DonjonEtage
	if cible != null and not cible.nom_affiche.strip_edges().is_empty():
		return cible.nom_affiche
	return chemin.get_file().get_basename()


func _rafraichir_les_connexions() -> void:
	if _etage == null:
		return
	var chemin_sup := _etage.chemin_etage_superieur
	if _champ_connexion_superieure != null:
		_champ_connexion_superieure.text = _libelle_de_l_etage_cible(chemin_sup)
		_champ_connexion_superieure.tooltip_text = chemin_sup if not chemin_sup.is_empty() \
			else Traduction.texte("EDITEUR_CARTE_CONNEXIONS_TEXT_3")
	if _spin_arrivee_superieure_x != null:
		_spin_arrivee_superieure_x.value = float(_etage.pos_arrivee_superieur.x)
	if _spin_arrivee_superieure_y != null:
		_spin_arrivee_superieure_y.value = float(_etage.pos_arrivee_superieur.y)
	var cible_sup := _etage_cible_de_la_connexion(true)
	if _bouton_grille_connexion_superieure != null:
		_bouton_grille_connexion_superieure.disabled = cible_sup == null
		_bouton_grille_connexion_superieure.tooltip_text = (
			Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_OUVRIR_GRILLE") % cible_sup.nom_affiche
			if cible_sup != null
			else Traduction.texte("EDITEUR_CARTE_CONNEXIONS_TEXT_4")
		)
	var chemin_inf := _etage.chemin_etage_inferieur
	if _champ_connexion_inferieure != null:
		_champ_connexion_inferieure.text = _libelle_de_l_etage_cible(chemin_inf)
		_champ_connexion_inferieure.tooltip_text = chemin_inf if not chemin_inf.is_empty() \
			else Traduction.texte("EDITEUR_CARTE_CONNEXIONS_TEXT_5")
	if _spin_arrivee_inferieure_x != null:
		_spin_arrivee_inferieure_x.value = float(_etage.pos_arrivee_inferieur.x)
	if _spin_arrivee_inferieure_y != null:
		_spin_arrivee_inferieure_y.value = float(_etage.pos_arrivee_inferieur.y)
	var cible_inf := _etage_cible_de_la_connexion(false)
	if _bouton_grille_connexion_inferieure != null:
		_bouton_grille_connexion_inferieure.disabled = cible_inf == null
		_bouton_grille_connexion_inferieure.tooltip_text = (
			Traduction.texte("EDITEUR_CARTE_LIGNE_DE_DESTINATION_DE_CASE_TEXT_OUVRIR_GRILLE") % cible_inf.nom_affiche
			if cible_inf != null
			else Traduction.texte("EDITEUR_CARTE_CONNEXIONS_TEXT_6")
		)


func _rafraichir_les_avertissements() -> void:
	if _avertissements_label == null:
		return
	var liste := avertissements()
	_avertissements_label.text = "\n".join(PackedStringArray(liste))
	_avertissements_label.visible = not liste.is_empty()


## LE PANNEAU DE LA TABLE — bâti une seule fois, gardé caché entre deux ouvertures. Il couvre tout
## l'éditeur de cartes (un fond sombre arrête la souris, comme l'Éditeur de données sur le jeu) et porte
## l'`EditeurDeTable` au centre.
## LE CADRE D'UN PANNEAU PLEIN ÉCRAN : un fond sombre qui arrête la souris, et un cadre au centre où se pose
## l'écran (l'éditeur de table, l'éditeur de placeable). Rend [le panneau, le MarginContainer interne].
func _construire_un_panneau(nom: String) -> Array:
	var panneau := Control.new()
	panneau.name = nom
	panneau.set_anchors_preset(Control.PRESET_FULL_RECT)
	panneau.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panneau)
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.035, 0.05, 0.82)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panneau.add_child(fond)
	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_%s" % cote, 40)
	panneau.add_child(marge)
	var cadre := PanelContainer.new()
	marge.add_child(cadre)
	var marge_interne := MarginContainer.new()
	for cote in ["left", "right", "top", "bottom"]:
		marge_interne.add_theme_constant_override("margin_%s" % cote, 16)
	cadre.add_child(marge_interne)
	return [panneau, marge_interne]


func _construire_le_panneau_de_la_table() -> void:
	var cadre := _construire_un_panneau("PanneauDeLaTable")
	_panneau_table = cadre[0] as Control
	var marge_interne := cadre[1] as MarginContainer
	_editeur_de_table = EditeurDeTable.new()
	_editeur_de_table.name = "EditeurDeTable"
	_editeur_de_table.demande_de_fermer.connect(fermer_l_editeur_de_table)
	_editeur_de_table.table_modifiee.connect(_sur_table_modifiee)
	marge_interne.add_child(_editeur_de_table)


## LE PANNEAU DE L'ÉDITEUR DE PLACEABLE — même cadre que celui de la table, gardé caché entre deux ouvertures.
func _construire_le_panneau_du_placeable() -> void:
	var cadre := _construire_un_panneau("PanneauDuPlaceable")
	_panneau_placeable = cadre[0] as Control
	var marge_interne := cadre[1] as MarginContainer
	_editeur_de_placeable = EditeurDePlaceable.new()
	_editeur_de_placeable.name = "EditeurDePlaceable"
	_editeur_de_placeable.demande_de_fermer.connect(fermer_l_editeur_de_placeable)
	_editeur_de_placeable.placeable_modifie.connect(_sur_placeable_modifie)
	marge_interne.add_child(_editeur_de_placeable)


## LE PLACEABLE A CHANGÉ : la palette et les cases portent la même ressource, donc le niveau est à enregistrer
## lui aussi (la marque « MODIFIÉ » et la confirmation avant de changer d'étage s'appuient dessus).
func _sur_placeable_modifie() -> void:
	_marquer_modifie()
	_rafraichir_la_palette()
	_rafraichir_la_case()
	_rafraichir_les_avertissements()


## LA TABLE A CHANGÉ : le niveau porte la même ressource, donc lui aussi est à enregistrer (la marque
## « MODIFIÉ » et la confirmation avant de changer d'étage s'appuient dessus).
func _sur_table_modifiee() -> void:
	_marquer_modifie()
	_rafraichir_la_table()


## LE MENU « CHOISIR… » : les fiches de rencontre du projet, plus « aucune » pour détacher celle de l'étage.
func _demander_une_table() -> void:
	if _etage == null:
		return
	var chemins := fichiers_de_tables()
	var menu := PopupMenu.new()
	menu.add_item(Traduction.texte("EDITEUR_CARTE_TABLE_TEXT_AUCUNE_DETACHER"), 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("EDITEUR_CARTE_TABLE_POUR_LA_ZONE_TEXT_EMPTY"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(func(id: int) -> void:
		menu.queue_free()
		if id == 0:
			choisir_une_table(null)
		elif id > 0 and id <= chemins.size():
			choisir_une_table(load(chemins[id - 1]) as FicheRencontre)
	)
	add_child(menu)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


# ==============================================================================
# LES PETITES MAINS
# ==============================================================================

func _marquer_modifie() -> void:
	_modifie = true
	_rafraichir_l_etat()


func _coordonnee_valide(coord: Vector2i) -> bool:
	if _etage == null or coord.x < 0 or coord.y < 0:
		return false
	return coord.x < _etage.get_largeur() and coord.y < _etage.get_hauteur()


## Le placeable de la palette dont le code est celui-là (le premier, s'il y a un doublon — que
## `avertissements` signale par ailleurs).
func _placeable_de_code(code: String) -> FichePlaceable:
	for fiche in palette_effective():
		if fiche != null and fiche.code.strip_edges() == code.strip_edges():
			return fiche
	return null


## LE SITE QUI PORTE CET ÉTAGE, s'il y en a un : c'est lui qui prête sa palette quand l'étage n'en déclare
## pas (et qui dit « ce niveau fait partie de ce donjon »).
func _site_de_l_etage() -> FicheSite:
	if _etage == null:
		return null
	for site in DefinitionsSites.get_tous():
		if site != null and site.levels.has(_etage):
			return site
	return null


## COPIER SUR L'ÉTAGE LA PALETTE EMPRUNTÉE À SON SITE : appelée juste avant la première modification de la
## palette, pour que l'héritage ne soit pas rompu par une seule entrée.
func _materialiser_la_palette() -> void:
	if _etage == null or not _etage.placeables.is_empty():
		return
	var site := _site_de_l_etage()
	if site == null:
		return
	for herite in site.get_palette_placeables(_etage):
		if herite != null and not _etage.placeables.has(herite):
			_etage.placeables.append(herite)


func _nombre_de_cases_de_famille(famille_code: String) -> int:
	var total := 0
	for y in range(_etage.get_hauteur()):
		for x in range(_etage.get_largeur()):
			if CodesDonjon.est_de_famille(_etage.get_code_case(Vector2i(x, y)), famille_code):
				total += 1
	return total


## Un nom de fichier sûr, tiré d'un nom donné : minuscules, chiffres et « _ ».
static func _en_slug(texte: String) -> String:
	# `to_snake_case()` COLLE l'apostrophe (« autel d'essai » → « autel_dessai ») : on remplace les
	# apostrophes et les tirets par des espaces AVANT, pour que « L'Autel d'essai » donne « l_autel_d_essai ».
	var brut := texte.strip_edges().to_lower().replace("'", " ").replace("’", " ").replace("-", " ")
	brut = brut.to_snake_case()
	var sortie := ""
	for i in range(brut.length()):
		var c := brut[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_":
			sortie += c
	return sortie.strip_edges().trim_prefix("_").trim_suffix("_")
