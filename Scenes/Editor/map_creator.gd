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

## Là où vivent les étages du projet (et les tables de rencontres, que `fichiers_d_etages` écarte).
const DOSSIER_DES_ETAGES := "res://Resources/Levels"
## Là où vivent les placeables du projet — le dossier que l'Éditeur de données (F10) propose aussi.
const DOSSIER_DES_PLACEABLES := "res://Resources/Placeables"
## Les noms du regard d'arrivée, dans l'ordre des quatre sens de `GrilleDeCarte.VECTEURS`.
const NOMS_DES_SENS: Array[String] = ["Nord", "Est", "Sud", "Ouest"]

## Les codes de base de `CodesDonjon`, avec le mot que le joueur lit. Ils sont LUS sur les constantes de
## `CodesDonjon`, jamais recopiés : le jour où l'un change, l'éditeur suit.
const CODES_DE_BASE: Array[Dictionary] = [
	{"code": CodesDonjon.SOL, "nom": "Sol"},
	{"code": CodesDonjon.MUR, "nom": "Mur"},
	{"code": CodesDonjon.MUR_TORCHE, "nom": "Mur à torche"},
	{"code": CodesDonjon.PORTE, "nom": "Porte"},
	{"code": CodesDonjon.PORTE_VERROUILLEE, "nom": "Porte verrouillée"},
	{"code": CodesDonjon.COFFRE, "nom": "Coffre"},
	{"code": CodesDonjon.ESCALIER_BAS, "nom": "Escalier bas"},
	{"code": CodesDonjon.ESCALIER_HAUT, "nom": "Escalier haut"},
	{"code": CodesDonjon.SORTIE, "nom": "Entrée / sortie"},
	{"code": CodesDonjon.BOSS, "nom": "Salle du boss"},
	{"code": CodesDonjon.TELEPORTEUR, "nom": "Téléporteur"},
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
var _case_selectionnee: Vector2i = Vector2i(-1, -1)
var _en_rafraichissement: bool = false

# --- Les contrôles ---
var _choix_etage: OptionButton = null
var _etat: Label = null
var _avertissements_label: Label = null
var _grille: GrilleDeCarte = null
var _curseur: Label = null
var _groupe_brosses: ButtonGroup = ButtonGroup.new()
var _brosses_de_base: Dictionary = {}
var _brosses_placeables: VBoxContainer = null
var _resume_case: Label = null
var _btn_arrivee: Button = null
var _btn_sens: Button = null
var _btn_effacer_evenement: Button = null
var _resume_palette: Label = null
var _liste_palette: VBoxContainer = null
var _champ_nom: LineEdit = null
var _champ_id: LineEdit = null
var _champ_rencontre: SpinBox = null
var _resume_arrivee: Label = null
var _spin_largeur: SpinBox = null
var _spin_hauteur: SpinBox = null
var _resume_table: Label = null
var _btn_modifier_table: Button = null
var _btn_table_existante: Button = null
var _btn_table_neuve: Button = null
## Le panneau plein écran de l'éditeur de la table (`EditeurDeTable`), bâti à la première ouverture puis
## gardé caché : son état « modifié » survit ainsi à une fermeture.
var _panneau_table: Control = null
var _editeur_de_table: EditeurDeTable = null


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
			_etat.text = Traduction.texte("ILLISIBLE : %s") % chemin
		return false
	var chargee: Resource = load(chemin)
	if not (chargee is DonjonEtage):
		if _etat != null:
			_etat.text = Traduction.texte("ILLISIBLE : %s") % chemin
		return false
	_etage = chargee as DonjonEtage
	_chemin = chemin
	_modifie = false
	_case_selectionnee = Vector2i(-1, -1)
	_brosse_placeable = null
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
		_etat.text = Traduction.texte("ÉCHEC de la création (erreur %d) : rien n'a été écrit.") % erreur
		return erreur
	neuf.take_over_path(chemin)
	if site != null and not site.levels.has(neuf):
		site.levels.append(neuf)
		if not site.resource_path.is_empty():
			ResourceSaver.save(site, site.resource_path)
	_remplir_les_etages()
	charger(chemin)
	return OK


## Enregistrer l'étage ouvert dans son fichier — et sa table de rencontres & trésors si elle a des
## modifications en attente (la table est un fichier à part, à côté du niveau ; « Enregistrer » du niveau
## l'écrit aussi). Rend l'erreur de Godot.
func enregistrer() -> int:
	if _etage == null or _chemin.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_etage, _chemin)
	if erreur != OK:
		_etat.text = Traduction.texte("ÉCHEC de l'enregistrement (erreur %d) : rien n'a été écrit.") % erreur
		return erreur
	if _editeur_de_table != null and _etage.table_donjon != null \
			and _editeur_de_table.table() == _etage.table_donjon \
			and _editeur_de_table.est_modifie():
		var erreur_table := _editeur_de_table.enregistrer()
		if erreur_table != OK:
			_etat.text = (
				Traduction.texte("ÉCHEC de l'enregistrement de la table (erreur %d) — le niveau, lui, est écrit.")
				% erreur_table
			)
			return erreur_table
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
	_rafraichir_les_brosses()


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
	if not _coordonnee_valide(_etage.position_arrivee_defaut):
		_etage.position_arrivee_defaut = Vector2i.ZERO
	_marquer_modifie()
	_rafraichir_tout()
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
## LA TABLE DE RENCONTRES & TRÉSORS DE L'ÉTAGE (`DonjonEtage.table_donjon`, une `TableDonjon`)
## ==============================================================================

## Elle se règle ici et non dans l'Éditeur de données (F10) ni dans l'inspecteur : ses rencontres et ses
## objets sont des `Array[Dictionary]` imbriquées — F10 les affiche en lecture seule, et l'inspecteur les
## montre en dictionnaires bruts. `EditeurDeTable` en fait des lignes lisibles : poids, créature, bornes,
## distance, objet, quantité, « Toujours ». Les tables de trésor NOMMÉES du catalogue (`FicheTresor`,
## partagées par les créatures et les placeables) restent, elles, dans F10 / l'inspecteur.

## LES TABLES DE RENCONTRES DU PROJET : les `TableDonjon` des dossiers de la famille (Resources/
## Encounters) ET ceux rangés à côté des niveaux (Resources/Levels porte les deux sortes de `.tres`).
static func fichiers_de_tables() -> Array[String]:
	var dossiers := CatalogueDeDonnees.dossiers_pour("TableDonjon")
	if not dossiers.has(DOSSIER_DES_ETAGES):
		dossiers.append(DOSSIER_DES_ETAGES)
	var trouves: Array[String] = []
	for chemin in CatalogueDeDonnees.fichiers(dossiers):
		if load(chemin) is TableDonjon:
			trouves.append(chemin)
	return trouves


## CRÉER UNE TABLE VIDE POUR CET ÉTAGE, À CÔTÉ DE SON FICHIER (« <identifiant>_table.tres »), ET LA LUI
## RATTACHER. Rend la table, ou null si le fichier existe déjà (rien n'est alors écrit) ou si aucun étage
## n'est ouvert.
func creer_une_table() -> TableDonjon:
	if _etage == null or _chemin.is_empty():
		return null
	var dossier := _chemin.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dossier)
	var base := _etage.id_etage.strip_edges()
	if base.is_empty():
		base = _chemin.get_file().get_basename()
	var slug := _en_slug(base + "_table")
	if slug.is_empty():
		return null
	var chemin := dossier.path_join(slug + ".tres")
	if FileAccess.file_exists(chemin):
		_etat.text = Traduction.texte("Une table de ce nom existe déjà à côté du niveau — rien n'a été écrit.")
		return null
	var neuve := TableDonjon.new()
	if ResourceSaver.save(neuve, chemin) != OK:
		_etat.text = Traduction.texte("ÉCHEC de la création de la table : rien n'a été écrit.")
		return null
	neuve.take_over_path(chemin)
	_etage.table_donjon = neuve
	if _editeur_de_table != null:
		_editeur_de_table.poser(neuve)
	_marquer_modifie()
	_rafraichir_tout()
	return neuve


## RATTACHER UNE TABLE EXISTANTE À L'ÉTAGE — ou, avec null, DÉTACHER celle qu'il portait. La table n'est pas
## réécrite ici : c'est le fichier de l'étage qui change (sa référence) à « Enregistrer ».
func choisir_une_table(nouvelle: TableDonjon) -> bool:
	if _etage == null or _etage.table_donjon == nouvelle:
		return false
	_etage.table_donjon = nouvelle
	if _editeur_de_table != null:
		if nouvelle == null:
			fermer_l_editeur_de_table()
		else:
			_editeur_de_table.poser(nouvelle)
	_marquer_modifie()
	_rafraichir_tout()
	return true


## OUVRIR L'ÉDITEUR DE LA TABLE DE L'ÉTAGE par-dessus l'éditeur de cartes. Rend l'écran de table, ou null si
## l'étage n'a pas de table (il faut d'abord « ＋ Nouvelle » ou « Choisir… »).
func ouvrir_l_editeur_de_table() -> EditeurDeTable:
	if _etage == null or _etage.table_donjon == null:
		return null
	if _panneau_table == null:
		_construire_le_panneau_de_la_table()
	if _editeur_de_table == null or _panneau_table == null:
		return null
	_editeur_de_table.poser(_etage.table_donjon)
	_panneau_table.visible = true
	return _editeur_de_table


## REFERMER LE PANNEAU DE LA TABLE. Les modifications non enregistrées RESTENT en mémoire sur la table
## (l'étage porte la même ressource) : elles s'écrivent au prochain « Enregistrer ».
func fermer_l_editeur_de_table() -> void:
	if _panneau_table != null:
		_panneau_table.visible = false
	_rafraichir_la_table()


## L'ÉCRAN DE LA TABLE, s'il a déjà été bâti (null tant qu'on ne l'a jamais ouvert).
func editeur_de_table() -> EditeurDeTable:
	return _editeur_de_table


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
			liste.append(Traduction.texte("⚠ « %s » n'a pas de code : impossible de la peindre.") % nom)
			continue
		if par_code.has(code):
			liste.append(
				Traduction.texte("⚠ Deux placeables partagent le code « %s » : « %s » et « %s ».") % [code, par_code[code], nom]
			)
		else:
			par_code[code] = nom
		if code_est_de_base(code):
			liste.append(
				Traduction.texte("⚠ Le code « %s » de « %s » est déjà un code de base : le jeu le lira comme tel.")
				% [code, nom]
			)
	# Les codes posés dans la grille qui ne sont ni de base ni dans la palette.
	var inconnus: Dictionary = {}
	for y in range(_etage.get_hauteur()):
		for x in range(_etage.get_largeur()):
			var code := _etage.get_code_case(Vector2i(x, y))
			if code.is_empty() or code_est_de_base(code) or par_code.has(code):
				continue
			inconnus[code] = int(inconnus.get(code, 0)) + 1
	for code in inconnus:
		liste.append(
			Traduction.texte("⚠ La grille porte %d case(s) au code inconnu « %s » (ni code de base, ni placeable de la palette).")
			% [int(inconnus[code]), str(code)]
		)
	# L'arrivée : hors grille ou dans un mur.
	var arrivee := _etage.position_arrivee_defaut
	if not _coordonnee_valide(arrivee):
		liste.append(
			Traduction.texte("⚠ Le point d'arrivée (%d, %d) tombe HORS de la grille (%d × %d).")
			% [arrivee.x, arrivee.y, _etage.get_largeur(), _etage.get_hauteur()]
		)
	elif _etage.est_mur(arrivee):
		liste.append(Traduction.texte("⚠ Le point d'arrivée (%d, %d) est DANS UN MUR.") % [arrivee.x, arrivee.y])
	# L'entrée : sans une case E, l'équipe ne peut pas ressortir par la grille.
	if _nombre_de_cases_de_famille(CodesDonjon.SORTIE) == 0:
		liste.append(
			Traduction.texte("· Aucune case d'entrée « %s » : l'équipe n'aura pas de case de sortie dans ce niveau.")
			% CodesDonjon.SORTIE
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
	titre.text = Traduction.texte("ÉDITEUR DE CARTES DE DONJON")
	barre.add_child(titre)
	barre.add_child(VSeparator.new())
	barre.add_child(_etiquette(Traduction.texte("Étage")))
	_choix_etage = OptionButton.new()
	_choix_etage.custom_minimum_size = Vector2(280, 0)
	_choix_etage.item_selected.connect(_choisir_etage)
	barre.add_child(_choix_etage)
	barre.add_child(_bouton(
		"Nouveau", _demander_un_niveau_neuf,
		Traduction.texte("Créer un niveau vide, et au choix le rattacher à un donjon (ses étages).")
	))
	barre.add_child(_bouton(
		"Enregistrer", func() -> void: enregistrer(),
		Traduction.texte("Écrire l'étage dans son fichier (Ctrl+S). Rien n'est écrit avant ce geste.")
	))
	_etat = _etiquette(Traduction.texte("Aucun étage ouvert."))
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
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(260, 0)
	gauche.add_theme_constant_override("separation", 6)
	corps.add_child(gauche)

	gauche.add_child(_titre(Traduction.texte("BROSSES — CODES DE BASE")))
	var grille_brosses := GridContainer.new()
	grille_brosses.columns = 2
	grille_brosses.add_theme_constant_override("h_separation", 4)
	grille_brosses.add_theme_constant_override("v_separation", 4)
	gauche.add_child(grille_brosses)
	for entree in CODES_DE_BASE:
		var code := str(entree["code"])
		var bouton := Button.new()
		bouton.text = "%s  %s" % [code, str(entree["nom"])]
		bouton.tooltip_text = Traduction.texte("Peindre « %s » (%s)") % [code, str(entree["nom"])]
		bouton.toggle_mode = true
		bouton.button_group = _groupe_brosses
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.pressed.connect(choisir_brosse.bind(code))
		grille_brosses.add_child(bouton)
		_brosses_de_base[code] = bouton

	gauche.add_child(_titre(Traduction.texte("PLACEABLES — LA PALETTE DE L'ÉTAGE")))
	_brosses_placeables = VBoxContainer.new()
	_brosses_placeables.add_theme_constant_override("separation", 4)
	gauche.add_child(_brosses_placeables)

	gauche.add_child(_titre(Traduction.texte("TAILLE DE LA GRILLE")))
	var ligne_taille := HBoxContainer.new()
	gauche.add_child(ligne_taille)
	ligne_taille.add_child(_etiquette("L"))
	_spin_largeur = SpinBox.new()
	_spin_largeur.min_value = 3.0
	_spin_largeur.max_value = 80.0
	_spin_largeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_taille.add_child(_spin_largeur)
	ligne_taille.add_child(_etiquette("H"))
	_spin_hauteur = SpinBox.new()
	_spin_hauteur.min_value = 3.0
	_spin_hauteur.max_value = 80.0
	_spin_hauteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_taille.add_child(_spin_hauteur)
	gauche.add_child(_bouton(
		"Redimensionner",
		func() -> void: redimensionner(int(_spin_largeur.value), int(_spin_hauteur.value)),
		Traduction.texte("Changer le nombre de cases : ce qui rentre est gardé, ce qui dépasse est abandonné.")
	))

	var ligne_zoom := HBoxContainer.new()
	gauche.add_child(ligne_zoom)
	ligne_zoom.add_child(_bouton(Traduction.texte("Zoom −"), func() -> void: regler_le_zoom(_taille_case - ZOOM_PAS)))
	ligne_zoom.add_child(_bouton(Traduction.texte("Zoom +"), func() -> void: regler_le_zoom(_taille_case + ZOOM_PAS)))

	# --- Le centre : le canevas, dans un défilement ---
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override("separation", 4)
	corps.add_child(centre)
	var defilement_grille := ScrollContainer.new()
	defilement_grille.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement_grille.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.add_child(defilement_grille)
	_grille = GrilleDeCarte.new()
	_grille.name = "GrilleDeCarte"
	_grille.case_cliquee.connect(_sur_clic_de_case)
	_grille.case_survolee.connect(_sur_survol_de_case)
	_grille.molette.connect(func(tournee: int) -> void: regler_le_zoom(_taille_case + tournee * 6))
	defilement_grille.add_child(_grille)
	_curseur = _etiquette(Traduction.texte("Survolez la grille pour lire une case."))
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

	droite.add_child(_titre(Traduction.texte("CASE SÉLECTIONNÉE")))
	_resume_case = _etiquette(Traduction.texte("Cliquez une case pour la voir."))
	_resume_case.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_case)
	var gestes_case := HBoxContainer.new()
	droite.add_child(gestes_case)
	_btn_arrivee = _bouton(
		Traduction.texte("Arrivée ici"), func() -> void: definir_arrivee(_case_selectionnee),
		Traduction.texte("Poser le point d'arrivée de l'étage sur la case sélectionnée.")
	)
	gestes_case.add_child(_btn_arrivee)
	_btn_sens = _bouton(
		Traduction.texte("Tourner le sens"),
		func() -> void:
			if _etage != null:
				definir_arrivee(_etage.position_arrivee_defaut, _etage.direction_arrivee_defaut + 1),
		Traduction.texte("Faire tourner le regard d'arrivée (Nord → Est → Sud → Ouest).")
	)
	gestes_case.add_child(_btn_sens)
	_btn_effacer_evenement = _bouton(
		Traduction.texte("Effacer l'événement"), func() -> void: effacer_evenement(_case_selectionnee),
		Traduction.texte("Retirer l'événement de la case (piège, porte verrouillée, placeable…) sans changer la grille.")
	)
	droite.add_child(_btn_effacer_evenement)

	droite.add_child(_titre(Traduction.texte("TABLE DE PLACEABLES")))
	_resume_palette = _etiquette("")
	_resume_palette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_palette)
	_liste_palette = VBoxContainer.new()
	_liste_palette.add_theme_constant_override("separation", 4)
	droite.add_child(_liste_palette)
	var gestes_palette := HBoxContainer.new()
	droite.add_child(gestes_palette)
	gestes_palette.add_child(_bouton(
		Traduction.texte("＋ Ajouter…"), _demander_un_placeable_existant,
		"Porter à la palette un placeable déjà écrit dans res://Resources/Placeables."
	))
	gestes_palette.add_child(_bouton(
		Traduction.texte("＋ Créer…"), _demander_un_placeable_neuf,
		"Écrire un nouveau FichePlaceable (nom + code) dans res://Resources/Placeables et l'ajouter à la palette."
	))

	# --- La table de rencontres & trésors de l'étage (`TableDonjon`) ---
	droite.add_child(_titre(Traduction.texte("RENCONTRES & TRÉSORS DE L'ÉTAGE")))
	_resume_table = _etiquette("")
	_resume_table.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	droite.add_child(_resume_table)
	var gestes_table := HBoxContainer.new()
	droite.add_child(gestes_table)
	_btn_modifier_table = _bouton(
		Traduction.texte("Modifier la table…"), ouvrir_l_editeur_de_table,
		Traduction.texte("Ouvrir l'éditeur de la table de l'étage : rencontres aléatoires (poids, créatures, bornes, "
		+ "distance) et trésors (or, objets, poids, quantités, « Toujours »).")
	)
	gestes_table.add_child(_btn_modifier_table)
	_btn_table_existante = _bouton(
		Traduction.texte("Choisir…"), _demander_une_table,
		"Prendre une TableDonjon déjà écrite (Resources/Levels ou Resources/Encounters) — ou aucune."
	)
	gestes_table.add_child(_btn_table_existante)
	_btn_table_neuve = _bouton(
		Traduction.texte("＋ Nouvelle"), creer_une_table,
		Traduction.texte("Fabriquer une table vide à côté de ce niveau (<identifiant>_table.tres) et la lui rattacher.")
	)
	gestes_table.add_child(_btn_table_neuve)
	var note_table := _etiquette(
		"La table est le fichier TableDonjon de l'étage : elle se tire à chaque pas (rencontre) et à "
		+ "chaque victoire (butin). Les tables du classeur (Resources/Encounters) gardent leur nom et "
		+ "leur plage de niveaux, que l'éditeur laisse intacts."
	)
	note_table.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_table.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note_table.add_theme_font_size_override("font_size", 12)
	droite.add_child(note_table)

	droite.add_child(_titre(Traduction.texte("FICHE DE L'ÉTAGE")))
	var ligne_nom := HBoxContainer.new()
	droite.add_child(ligne_nom)
	ligne_nom.add_child(_etiquette(Traduction.texte("Nom affiché")))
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
	ligne_id.add_child(_etiquette("Identifiant"))
	_champ_id = LineEdit.new()
	_champ_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_id.tooltip_text = Traduction.texte("Le slug que les quêtes et les liaisons entre étages citent.")
	_champ_id.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement or _etage == null:
			return
		_etage.id_etage = texte
		_marquer_modifie()
	)
	ligne_id.add_child(_champ_id)
	var ligne_rencontre := HBoxContainer.new()
	droite.add_child(ligne_rencontre)
	ligne_rencontre.add_child(_etiquette(Traduction.texte("Rencontre par pas (%)")))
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
	var note := _etiquette(
		Traduction.texte("Textures, rencontres fixes et événements de case : Éditeur de données (F10), "
		+ "famille « Étages de donjon » — et l'inspecteur de Godot.")
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	note.add_theme_font_size_override("font_size", 12)
	droite.add_child(note)

	var aide := _etiquette(
		Traduction.texte("Clic gauche : peindre la brosse choisie · Clic droit : gomme (sol + événement) · "
		+ "Molette : zoom · Ctrl+S : enregistrer")
	)
	aide.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72))
	aide.add_theme_font_size_override("font_size", 12)
	colonne.add_child(aide)


func _etiquette(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	return etiquette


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
		_etat.text = Traduction.texte("Aucun étage dans %s.") % DOSSIER_DES_ETAGES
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
		fenetre.title = Traduction.texte("Modifications non enregistrées")
		fenetre.dialog_text = (
			Traduction.texte("« %s » a des modifications non enregistrées.\nLes abandonner pour ouvrir « %s » ?")
			% [_chemin.get_file(), chemin.get_file()]
		)
		fenetre.ok_button_text = Traduction.texte("Oui, abandonner")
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
	if bouton == MOUSE_BUTTON_RIGHT:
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
		_curseur.text = Traduction.texte("Survolez la grille pour lire une case.")
		return
	_curseur.text = Traduction.texte("Survol : (%d, %d) — code « %s »") % [
		coord.x, coord.y, _etage.get_code_case(coord)
	]


func _demander_un_niveau_neuf() -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("Nouveau niveau de donjon")
	fenetre.ok_button_text = Traduction.texte("Créer")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(480, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("Nom du fichier (sans « .tres ») :")))
	var champ := LineEdit.new()
	champ.placeholder_text = Traduction.texte("ex. cryptes_niveau_2")
	colonne.add_child(champ)
	colonne.add_child(_etiquette(Traduction.texte("Donjon où ranger ce niveau (optionnel) :")))
	var choix := OptionButton.new()
	choix.add_item(Traduction.texte("— aucun, à rattacher plus tard —"))
	var sites: Array[FicheSite] = []
	for site in DefinitionsSites.get_tous():
		if site != null and site.est_un_donjon():
			sites.append(site)
			choix.add_item("%s (%s)" % [site.nom, site.id])
	colonne.add_child(choix)
	var note := _etiquette(
		Traduction.texte("Le niveau naît avec des murs autour, du sol dedans et l'entrée en (1, 1). "
		+ "Le rattacher à un donjon l'ajoute à ses étages (FicheSite.levels).")
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	colonne.add_child(note)
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var site_choisi: FicheSite = null
		if choix.selected >= 1 and choix.selected - 1 < sites.size():
			site_choisi = sites[choix.selected - 1]
		var erreur := nouveau(champ.text, DOSSIER_DES_ETAGES, site_choisi)
		if erreur == ERR_ALREADY_EXISTS:
			_etat.text = Traduction.texte("Un niveau de ce nom existe déjà — rien n'a été écrit.")
		elif erreur != OK:
			_etat.text = Traduction.texte("Création impossible (erreur %d) : rien n'a été écrit.") % erreur
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


func _demander_un_placeable_neuf() -> void:
	if _etage == null:
		return
	var fenetre := ConfirmationDialog.new()
	fenetre.title = Traduction.texte("Nouveau placeable")
	fenetre.ok_button_text = Traduction.texte("Créer")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(460, 0)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(Traduction.texte("Nom du placeable (ce que le joueur lit) :")))
	var champ_nom := LineEdit.new()
	champ_nom.placeholder_text = Traduction.texte("ex. Autel de la crypte")
	colonne.add_child(champ_nom)
	colonne.add_child(_etiquette(Traduction.texte("Code dans la grille (un seul mot, sans espace) :")))
	var champ_code := LineEdit.new()
	champ_code.placeholder_text = Traduction.texte("ex. AUTEL")
	colonne.add_child(champ_code)
	var note := _etiquette(
		"Le fichier s'écrit dans res://Resources/Placeables/<nom>.tres. Le reste de sa fiche "
		+ "(image, piège, serrure, usage, butin…) s'édite à F10, famille « Placeables »."
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	colonne.add_child(note)
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(func() -> void:
		var cree := creer_placeable(champ_nom.text, champ_code.text)
		if cree == null:
			_etat.text = Traduction.texte("Placeable non créé (nom ou code vide, code avec espace, ou fichier déjà présent).")
		fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


func _demander_un_placeable_existant() -> void:
	if _etage == null:
		return
	var chemins := CatalogueDeDonnees.fichiers([DOSSIER_DES_PLACEABLES])
	if chemins.is_empty():
		_etat.text = (
			Traduction.texte("Aucun placeable dans %s — créez-en un avec « ＋ Créer… ».") % DOSSIER_DES_PLACEABLES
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
			_etat.text = Traduction.texte("Aucun étage ouvert.")
		return
	_en_rafraichissement = true
	_rafraichir_la_grille()
	_rafraichir_les_brosses()
	_rafraichir_la_palette()
	_rafraichir_la_case()
	_rafraichir_la_table()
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
		_etat.text = Traduction.texte("Aucun étage ouvert.")
		return
	var marque := Traduction.texte("  ●  MODIFIÉ — non enregistré") if _modifie else Traduction.texte("  ●  enregistré")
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


func _rafraichir_les_brosses() -> void:
	if _brosses_placeables == null:
		return
	for code in _brosses_de_base:
		var bouton: Button = _brosses_de_base[code]
		bouton.set_pressed_no_signal(_brosse_placeable == null and str(code) == _brosse)
	for enfant in _brosses_placeables.get_children():
		_brosses_placeables.remove_child(enfant)
		enfant.queue_free()
	if _etage == null:
		return
	for fiche in palette_effective():
		var bouton := Button.new()
		var code := fiche.code.strip_edges() if not fiche.code.strip_edges().is_empty() else Traduction.texte("(sans code)")
		bouton.text = "%s  %s" % [code, fiche.nom]
		bouton.toggle_mode = true
		bouton.button_group = _groupe_brosses
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.clip_text = true
		bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bouton.tooltip_text = Traduction.texte("%s — code « %s »") % [fiche.nom, code]
		if not fiche.resource_path.is_empty():
			bouton.tooltip_text += "\n" + fiche.resource_path
		bouton.set_pressed_no_signal(_brosse_placeable == fiche)
		bouton.pressed.connect(choisir_brosse.bind(fiche.code, fiche))
		_brosses_placeables.add_child(bouton)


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
			Traduction.texte("Palette empruntée au site « %s » — la première modification en donne une propre à l'étage.")
			% site.nom
		)
	elif palette.is_empty():
		_resume_palette.text = (
			Traduction.texte("Aucun placeable dans la palette : ajoutez-en un, ou créez-en un (« ＋ Créer… »).")
		)
	else:
		_resume_palette.text = Traduction.texte("Palette propre à l'étage — %d placeable(s).") % palette.size()
	for fiche in palette:
		if fiche != null:
			_liste_palette.add_child(_ligne_de_palette(fiche))


func _ligne_de_palette(fiche: FichePlaceable) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	var etiquette_code := _etiquette(
		fiche.code.strip_edges() if not fiche.code.strip_edges().is_empty() else Traduction.texte("(sans code)")
	)
	etiquette_code.custom_minimum_size = Vector2(84, 0)
	ligne.add_child(etiquette_code)
	var etiquette_nom := _etiquette(fiche.nom)
	etiquette_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_nom.clip_text = true
	etiquette_nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	etiquette_nom.tooltip_text = fiche.resource_path
	ligne.add_child(etiquette_nom)
	var retirer := _bouton("✕", func() -> void: retirer_placeable_de_la_palette(fiche),
		Traduction.texte("Retirer ce placeable de la palette de l'étage"))
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(retirer)
	return ligne


func _rafraichir_la_case() -> void:
	if _resume_case == null:
		return
	var a_une_case := _etage != null and _coordonnee_valide(_case_selectionnee)
	if _btn_arrivee != null:
		_btn_arrivee.disabled = not a_une_case
	if _btn_sens != null:
		_btn_sens.disabled = _etage == null
	var a_un_evenement := a_une_case and _etage.evenements_cases.has(_case_selectionnee)
	if _btn_effacer_evenement != null:
		_btn_effacer_evenement.disabled = not a_un_evenement
	if not a_une_case:
		_resume_case.text = Traduction.texte("Cliquez une case pour la voir.")
		return
	var code := _etage.get_code_case(_case_selectionnee)
	var lignes: Array[String] = [
		Traduction.texte("Case (%d, %d) — code « %s »") % [_case_selectionnee.x, _case_selectionnee.y, code]
	]
	var brut: Variant = _etage.evenements_cases.get(_case_selectionnee, null)
	var evenement: Dictionary = brut if brut is Dictionary else {}
	if not evenement.is_empty():
		var placeable := CaseDonjon.get_placeable(evenement)
		if placeable != null:
			lignes.append(Traduction.texte("Placeable : %s (code « %s »)") % [placeable.nom, placeable.code])
		else:
			var resume := Traduction.texte("Événement : %s") % str(evenement.get("type", "?"))
			var message := str(evenement.get("message", ""))
			if not message.is_empty():
				resume += "\n« %s »" % message
			lignes.append(resume)
	_resume_case.text = "\n".join(PackedStringArray(lignes))


func _rafraichir_la_table() -> void:
	var a_une_table := _etage != null and _etage.table_donjon != null
	if _btn_modifier_table != null:
		_btn_modifier_table.disabled = not a_une_table
	if _btn_table_existante != null:
		_btn_table_existante.disabled = _etage == null
	if _btn_table_neuve != null:
		_btn_table_neuve.disabled = _etage == null
	if _resume_table == null:
		return
	if not a_une_table:
		_resume_table.text = (
			Traduction.texte("Aucune table : l'étage ne tire ni rencontre aléatoire ni butin de table. "
			+ "« ＋ Nouvelle » en fabrique une à côté du niveau.")
		)
		return
	var la_table := _etage.table_donjon
	var nom_fichier := Traduction.texte("sans fichier")
	if not la_table.resource_path.is_empty():
		nom_fichier = la_table.resource_path.get_file()
	_resume_table.text = "%s — %s" % [nom_fichier, EditeurDeTable.resume(la_table)]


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
		_resume_arrivee.text = Traduction.texte("Arrivée : (%d, %d) — regard %s.") % [arrivee.x, arrivee.y, sens]


func _rafraichir_les_avertissements() -> void:
	if _avertissements_label == null:
		return
	var liste := avertissements()
	_avertissements_label.text = "\n".join(PackedStringArray(liste))
	_avertissements_label.visible = not liste.is_empty()


## LE PANNEAU DE LA TABLE — bâti une seule fois, gardé caché entre deux ouvertures. Il couvre tout
## l'éditeur de cartes (un fond sombre arrête la souris, comme l'Éditeur de données sur le jeu) et porte
## l'`EditeurDeTable` au centre.
func _construire_le_panneau_de_la_table() -> void:
	var panneau := Control.new()
	panneau.name = "PanneauDeLaTable"
	panneau.set_anchors_preset(Control.PRESET_FULL_RECT)
	panneau.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panneau)
	_panneau_table = panneau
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
	_editeur_de_table = EditeurDeTable.new()
	_editeur_de_table.name = "EditeurDeTable"
	_editeur_de_table.demande_de_fermer.connect(fermer_l_editeur_de_table)
	_editeur_de_table.table_modifiee.connect(_sur_table_modifiee)
	marge_interne.add_child(_editeur_de_table)


## LA TABLE A CHANGÉ : le niveau porte la même ressource, donc lui aussi est à enregistrer (la marque
## « MODIFIÉ » et la confirmation avant de changer d'étage s'appuient dessus).
func _sur_table_modifiee() -> void:
	_marquer_modifie()
	_rafraichir_la_table()


## LE MENU « CHOISIR… » : les tables du projet, plus « aucune » pour détacher celle de l'étage.
func _demander_une_table() -> void:
	if _etage == null:
		return
	var chemins := fichiers_de_tables()
	var menu := PopupMenu.new()
	menu.add_item(Traduction.texte("— aucune (détacher la table) —"), 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("(aucune table dans le projet)"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(func(id: int) -> void:
		menu.queue_free()
		if id == 0:
			choisir_une_table(null)
		elif id > 0 and id <= chemins.size():
			choisir_une_table(load(chemins[id - 1]) as TableDonjon)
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
