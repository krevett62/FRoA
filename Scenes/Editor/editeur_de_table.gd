class_name EditeurDeTable
extends VBoxContainer

## ⭐⭐⭐⭐⭐ L'ÉDITEUR DE LA TABLE DE RENCONTRES & DE TRÉSORS D'UN ÉTAGE (28 déc. 2026).
##
## Demande de l'auteur : « Dans le map creator tu peux aussi ajouter l'édition des tables de
## rencontres/trésor ou c'est mieux de les laisser à l'inspecteur ? »
##
## ⚠️⚠️ CE QU'IL ÉDITE, C'EST LA `TableDonjon` DE L'ÉTAGE (`DonjonEtage.table_donjon`) : ses
## RENCONTRES ALÉATOIRES (`rencontres_possibles`, chaque entrée = un poids et des groupes de créatures)
## et ses TRÉSORS (`or_min`/`or_max`/`or_des`, `nombre_items`, `objets_possibles`). C'est la table qui
## se trouve À CÔTÉ DU NIVEAU (`Resources/Levels/cryptes_cendregarde_table.tres`) et que le donjon tire
## à chaque pas et à chaque victoire.
##
## ⚠️⚠️⚠️ POURQUOI ICI ET PAS DANS L'ÉDITEUR DE DONNÉES (F10) NI DANS L'INSPECTEUR : les deux listes
## sont des `Array[Dictionary]` IMBRIQUÉES (des ressources et des tableaux dans des dictionnaires).
## Le formulaire générique de F10 les affiche donc en LECTURE SEULE (« à régler dans l'inspecteur de
## Godot »), et l'inspecteur montre ces dictionnaires en texte brut — illisible pour composer une
## rencontre. Ici, chaque entrée est une LIGNE LISIBLE : un poids, une créature à choisir dans le
## bestiaire, ses bornes min/max et sa distance de combat ; côté trésor, un objet, son poids, sa
## quantité en dés et sa case « Toujours ».
##
## ⚠️ LES CLÉS QUE L'ÉCRAN NE CONNAÎT PAS SONT CONSERVÉES : une entrée de table du classeur porte
## aussi « nom », « niveau », « minlvl »/« maxlvl » (voir `TableDonjon.rencontres_possibles`) et une
## vieille entrée d'objet peut porter « qté » ou « chance ». On relit la copie de l'entrée, on ne
## touche QUE la clé qu'on règle, et les autres traversent l'écriture intactes.
##
## ⚠️ L'ÉCRAN N'ÉCRIT JAMAIS TOUT SEUL : il modifie la `TableDonjon` en mémoire et annonce
## `table_modifiee` ; c'est « Enregistrer » (`enregistrer()`) qui écrit son fichier.
##
## ⚠️ LES VALEURS D'ENUMÉRATION ET LES LISTES NE SONT PAS RECOPIÉES : les distances se lisent sur
## `GameConstants.Distance`, les créatures dans `IaSpecifiques.DOSSIER_DES_MONSTRES`, les objets dans
## `CatalogueObjets.DOSSIER`.

## La table a changé en mémoire (l'écran appelant suit sa marque « modifié »).
signal table_modifiee
## Le bouton « Fermer » a été pressé — c'est l'écran qui porte le panneau qui referme.
signal demande_de_fermer

const COULEUR_D_AIDE := Color(0.62, 0.65, 0.72)
const COULEUR_D_AVERTISSEMENT := Color(1.0, 0.72, 0.45)
## Le nombre de groupes qu'une rencontre peut faire naître : la zone de combat en montre cinq au plus
## (`TableDonjon.tirer_rencontre` s'arrête à 5). L'éditeur refuse donc le sixième groupe.
const GROUPES_MAX := 5
## Les clés reconnues par `regler_groupe` / `regler_objet` — toute autre est refusée, pour qu'une
## faute de frappe ne crée pas une clé morte dans la donnée.
const CLES_DE_GROUPE: Array[String] = ["fiche", "min", "max", "distance"]
const CLES_D_OBJET: Array[String] = ["item", "poids", "qte", "toujours"]

var _table: TableDonjon = null
var _modifie: bool = false
var _en_rafraichissement: bool = false
## Les chemins candidats par classe, balayés une fois (1 000 créatures et 1 400 objets : on ne relit
## pas ces dossiers à chaque clic sur « ＋ Groupe »).
var _candidats: Dictionary = {}
## Les bornes min/max des groupes affichés, pour les relire après un écrêtage : « i:g » → SpinBox.
var _spins_min: Dictionary = {}
var _spins_max: Dictionary = {}

# --- Les contrôles ---
var _titre: Label = null
var _etat: Label = null
var _btn_enregistrer: Button = null
var _problemes_label: Label = null
var _champ_groupes_monstres: LineEdit = null
var _section_rencontres: VBoxContainer = null
var _champ_or_des: LineEdit = null
var _champ_or_min: SpinBox = null
var _champ_or_max: SpinBox = null
var _champ_nombre_items: LineEdit = null
var _section_objets: VBoxContainer = null


func _ready() -> void:
	_construire_l_interface()
	_rafraichir_tout()


# ==============================================================================
# LA PORTE PUBLIQUE — ce que le map creator appelle, ce que les essais interrogent
# ==============================================================================

## MONTRER UNE TABLE : l'écran s'y attache et la relit. ⚠️ Reposer la MÊME table garde sa marque
## « modifié » — fermer puis rouvrir le panneau ne l'efface pas ; c'est une AUTRE table qui repart
## propre.
func poser(table_donjon: TableDonjon) -> void:
	if table_donjon != _table:
		_modifie = false
	_table = table_donjon
	_rafraichir_tout()


func table() -> TableDonjon:
	return _table


func est_modifie() -> bool:
	return _modifie


## ENREGISTRER LA TABLE DANS SON FICHIER (celui qui l'a fait charger, ou celui que `EditeurDeCarte` a
## créé à côté du niveau). Rend l'erreur de Godot ; `OK` quand tout va bien.
func enregistrer() -> int:
	if _table == null:
		return ERR_UNCONFIGURED
	if _table.resource_path.is_empty():
		if _etat != null:
			_etat.text = "Cette table n'a pas de fichier : enregistrez d'abord le niveau, ou créez-en une."
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_table, _table.resource_path)
	if erreur == OK:
		_modifie = false
		_rafraichir_l_etat()
	elif _etat != null:
		_etat.text = "ÉCHEC de l'enregistrement (erreur %d) : rien n'a été écrit." % erreur
	return erreur


## LE RÉSUMÉ D'UNE TABLE, en une ligne (« 4 rencontre(s), 4 objet(s), or 5–20 ») — le map creator
## l'affiche à côté du niveau, et les essais s'en servent pour lire ce que l'écran annonce.
static func resume(table_donjon: TableDonjon) -> String:
	if table_donjon == null:
		return ""
	var morceaux: Array[String] = [
		"%d rencontre(s)" % table_donjon.rencontres_possibles.size(),
		"%d objet(s)" % table_donjon.objets_possibles.size(),
	]
	if not table_donjon.or_des.strip_edges().is_empty():
		morceaux.append("or en dés %s" % table_donjon.or_des.strip_edges())
	else:
		morceaux.append("or %d–%d" % [table_donjon.or_min, table_donjon.or_max])
	return ", ".join(PackedStringArray(morceaux))


## LES DISTANCES DE COMBAT, lues sur l'énuméré du moteur : [{"valeur": int, "nom": String}].
## ⚠️ Rien n'est recopié : si l'auteur ajoute ou renomme une distance, le menu suit.
static func distances_de_combat() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for nom in GameConstants.Distance.keys():
		liste.append({"valeur": int(GameConstants.Distance[nom]), "nom": str(nom).capitalize()})
	return liste


## ⭐ LE LIBELLÉ D'UN CANDIDAT DANS LA FENÊTRE DE CHOIX : son nom de fichier, PUIS le nom de son
## sous-dossier entre crochets — « giant_rat  [d20_edited] » (28 déc. 2026, demande de l'auteur :
## « indiquer le dossier de la ressource (juste le nom de son sous-dossier) en plus de son nom pour
## faciliter la sélection »). Le sous-dossier est le dossier qui CONTIENT le fichier (`get_base_dir`),
## pas le dossier de départ du balayage : les bestiaires d20 et Wizardry, ou les objets de chaque
## système, portent des noms de fichiers qui se ressemblent, et sans son dossier on ne sait pas
## laquelle des deux fiches on prend.
static func libelle_de_candidat(chemin: String) -> String:
	var nom := chemin.get_file().get_basename()
	var sous_dossier := chemin.get_base_dir().get_file()
	if sous_dossier.is_empty():
		return nom
	return "%s  [%s]" % [nom, sous_dossier]


## ==============================================================================
## LES RENCONTRES ALÉATOIRES — les gestes
## ==============================================================================

func regler_groupes_monstres(formule: String) -> bool:
	if _table == null:
		return false
	var propre := formule.strip_edges()
	if propre == _table.groupes_monstres:
		return false
	_table.groupes_monstres = propre
	_signaler_modification()
	return true


## AJOUTER UNE RENCONTRE VIDE (aucun groupe : il faudra lui en donner un). Rend son rang, ou -1.
func ajouter_rencontre(poids: int = 10) -> int:
	if _table == null:
		return -1
	_table.rencontres_possibles.append({"poids": maxi(1, poids), "groupes": []})
	_signaler_modification()
	_rafraichir_tout()
	return _table.rencontres_possibles.size() - 1


func retirer_rencontre(index: int) -> bool:
	if _table == null or index < 0 or index >= _table.rencontres_possibles.size():
		return false
	_table.rencontres_possibles.remove_at(index)
	_signaler_modification()
	_rafraichir_tout()
	return true


## LE POIDS D'UNE RENCONTRE. ⚠️ Jamais 0 ni négatif : un poids nul deviendrait 1 au tirage
## (`TableDonjon.tirer_entree_ponderee`), autant l'écrire tout de suite. Les vieilles clés « weight »
## et « chance » sont retirées — « poids » l'emporte sur elles, en garder une laisserait croire
## qu'elle décide encore quelque chose.
func regler_poids(index: int, poids: int) -> bool:
	if _table == null or index < 0 or index >= _table.rencontres_possibles.size():
		return false
	var entree: Dictionary = _table.rencontres_possibles[index].duplicate()
	var valeur := maxi(1, poids)
	if int(entree.get("poids", -1)) == valeur and not entree.has("weight") and not entree.has("chance"):
		return false
	entree["poids"] = valeur
	entree.erase("weight")
	entree.erase("chance")
	_table.rencontres_possibles[index] = entree
	_signaler_modification()
	return true


## AJOUTER UN GROUPE DE CRÉATURES À UNE RENCONTRE : la créature, une fois, au corps à corps par
## défaut. Refusé au-delà de `GROUPES_MAX` (la zone de combat n'en montre que cinq).
func ajouter_groupe(index: int, fiche: FicheEntite) -> bool:
	if _table == null or fiche == null or index < 0 or index >= _table.rencontres_possibles.size():
		return false
	var entree: Dictionary = _table.rencontres_possibles[index].duplicate()
	var groupes := _groupes_de(entree)
	if groupes.size() >= GROUPES_MAX:
		return false
	groupes.append({
		"fiche": fiche, "min": 1, "max": 1, "distance": GameConstants.Distance.CLOSE
	})
	entree["groupes"] = groupes
	_table.rencontres_possibles[index] = entree
	_signaler_modification()
	_rafraichir_tout()
	return true


func retirer_groupe(index: int, groupe: int) -> bool:
	if _table == null or index < 0 or index >= _table.rencontres_possibles.size():
		return false
	var entree: Dictionary = _table.rencontres_possibles[index].duplicate()
	var groupes := _groupes_de(entree)
	if groupe < 0 or groupe >= groupes.size():
		return false
	groupes.remove_at(groupe)
	entree["groupes"] = groupes
	_table.rencontres_possibles[index] = entree
	_signaler_modification()
	_rafraichir_tout()
	return true


## RÉGLER UN CHAMP D'UN GROUPE : « fiche » (une FicheEntite), « min » / « max » (au moins 1, et les
## bornes restent dans le bon sens — l'essai du catalogue l'exige), « distance » (un membre de
## `GameConstants.Distance`, ramené dans l'énuméré).
func regler_groupe(index: int, groupe: int, cle: String, valeur: Variant) -> bool:
	if _table == null or index < 0 or index >= _table.rencontres_possibles.size():
		return false
	if not CLES_DE_GROUPE.has(cle):
		return false
	var entree: Dictionary = _table.rencontres_possibles[index].duplicate()
	var groupes := _groupes_de(entree)
	if groupe < 0 or groupe >= groupes.size():
		return false
	var cible: Variant = groupes[groupe]
	if not (cible is Dictionary):
		return false
	var modifie: Dictionary = (cible as Dictionary).duplicate()
	match cle:
		"fiche":
			if not (valeur is FicheEntite):
				return false
			modifie["fiche"] = valeur
		"min":
			var minimum := maxi(1, int(valeur))
			modifie["min"] = minimum
			modifie["max"] = maxi(minimum, int(modifie.get("max", minimum)))
		"max":
			var maximum := maxi(1, int(valeur))
			var minimum := maxi(1, int(modifie.get("min", maximum)))
			modifie["min"] = mini(minimum, maximum)
			modifie["max"] = maximum
		"distance":
			var bornes := _bornes_des_distances()
			modifie["distance"] = clampi(int(valeur), bornes.x, bornes.y)
	if _memes_valeurs(modifie, cible):
		return false
	groupes[groupe] = modifie
	entree["groupes"] = groupes
	_table.rencontres_possibles[index] = entree
	_signaler_modification()
	return true


## ==============================================================================
## LES TRÉSORS — les gestes
## ==============================================================================

func regler_or_des(formule: String) -> bool:
	if _table == null:
		return false
	var propre := formule.strip_edges()
	if propre == _table.or_des:
		return false
	_table.or_des = propre
	_signaler_modification()
	return true


## L'OR MINIMUM ET MAXIMUM (lus seulement quand `or_des` est vide). Les bornes restent dans le bon
## sens : monter le minimum au-dessus du maximum remonte le maximum avec lui.
func regler_or_min(valeur: int) -> bool:
	if _table == null:
		return false
	var minimum := maxi(0, valeur)
	if minimum == _table.or_min and _table.or_max >= minimum:
		return false
	_table.or_min = minimum
	_table.or_max = maxi(_table.or_max, minimum)
	_signaler_modification()
	return true


func regler_or_max(valeur: int) -> bool:
	if _table == null:
		return false
	var maximum := maxi(0, valeur)
	if maximum == _table.or_max and _table.or_min <= maximum:
		return false
	_table.or_max = maximum
	_table.or_min = mini(_table.or_min, maximum)
	_signaler_modification()
	return true


func regler_nombre_items(formule: String) -> bool:
	if _table == null:
		return false
	var propre := formule.strip_edges()
	if propre == _table.nombre_items:
		return false
	_table.nombre_items = propre
	_signaler_modification()
	return true


## AJOUTER UN OBJET POSSIBLE À LA TABLE (poids 10, quantité « 1 »). Rend son rang, ou -1.
func ajouter_objet(fiche: FicheItem, poids: int = 10) -> int:
	if _table == null or fiche == null:
		return -1
	_table.objets_possibles.append({"item": fiche, "poids": maxi(0, poids), "qte": "1"})
	_signaler_modification()
	_rafraichir_tout()
	return _table.objets_possibles.size() - 1


func retirer_objet(index: int) -> bool:
	if _table == null or index < 0 or index >= _table.objets_possibles.size():
		return false
	_table.objets_possibles.remove_at(index)
	_signaler_modification()
	_rafraichir_tout()
	return true


## RÉGLER UN CHAMP D'UN OBJET : « item » (une FicheItem), « poids » (0 = JAMAIS, c'est la règle des
## butins), « qte » (une formule de dés, « 1 » par défaut), « toujours » (donné à chaque fois, sans
## tirage). ⚠️ Comme pour les rencontres, les vieilles clés « qté », « chance » et « weight » sont
## retirées quand on écrit la clé canonique — et « toujours » n'est écrite que si elle est vraie,
## pour garder les tables du projet lisibles comme avant.
func regler_objet(index: int, cle: String, valeur: Variant) -> bool:
	if _table == null or index < 0 or index >= _table.objets_possibles.size():
		return false
	if not CLES_D_OBJET.has(cle):
		return false
	var entree: Dictionary = _table.objets_possibles[index].duplicate()
	match cle:
		"item":
			if not (valeur is FicheItem):
				return false
			entree["item"] = valeur
		"poids":
			entree["poids"] = maxi(0, int(valeur))
			entree.erase("weight")
			entree.erase("chance")
		"qte":
			var formule := str(valeur).strip_edges()
			entree["qte"] = "1" if formule.is_empty() else formule
			entree.erase("qté")
		"toujours":
			if bool(valeur):
				entree["toujours"] = true
			else:
				entree.erase("toujours")
	if _memes_valeurs(entree, _table.objets_possibles[index]):
		return false
	_table.objets_possibles[index] = entree
	_signaler_modification()
	return true


## ==============================================================================
## LES REPROCHES — ce qui produirait une table qui ne donne rien
## ==============================================================================

func problemes() -> Array[String]:
	var liste: Array[String] = []
	if _table == null:
		return liste
	for i in range(_table.rencontres_possibles.size()):
		var entree: Variant = _table.rencontres_possibles[i]
		if not (entree is Dictionary):
			continue
		var groupes := _groupes_de((entree as Dictionary).duplicate())
		if groupes.is_empty():
			liste.append("⚠ Rencontre %d : aucune créature — elle ne fera rien naître." % (i + 1))
		for g in range(groupes.size()):
			var groupe: Variant = groupes[g]
			if not (groupe is Dictionary):
				continue
			var fiche: Variant = (groupe as Dictionary).get("fiche", null)
			if fiche == null or not (fiche is FicheEntite):
				liste.append("⚠ Rencontre %d, groupe %d : aucune créature choisie." % [i + 1, g + 1])
	for i in range(_table.objets_possibles.size()):
		var entree: Variant = _table.objets_possibles[i]
		if not (entree is Dictionary):
			continue
		var item: Variant = (entree as Dictionary).get("item", null)
		if item == null or not (item is FicheItem):
			liste.append("⚠ Objet %d : aucune fiche d'objet choisie — il sera ignoré au tirage." % (i + 1))
	return liste


# ==============================================================================
# L'INTERFACE — bâtie en code, comme le reste des éditeurs du projet
# ==============================================================================

func _construire_l_interface() -> void:
	add_theme_constant_override("separation", 8)

	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 8)
	add_child(entete)
	_titre = Label.new()
	_titre.add_theme_font_size_override("font_size", 16)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre.clip_text = true
	_titre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	entete.add_child(_titre)
	_etat = Label.new()
	entete.add_child(_etat)
	_btn_enregistrer = _bouton("Enregistrer la table", func() -> void: enregistrer())
	_btn_enregistrer.tooltip_text = "Écrire la table dans son fichier .tres. Le « Enregistrer » du map creator l'écrit aussi."
	entete.add_child(_btn_enregistrer)
	entete.add_child(_bouton("Fermer", func() -> void: demande_de_fermer.emit()))

	_problemes_label = Label.new()
	_problemes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problemes_label.add_theme_color_override("font_color", COULEUR_D_AVERTISSEMENT)
	_problemes_label.visible = false
	add_child(_problemes_label)

	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defilement)
	var contenu := VBoxContainer.new()
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 6)
	defilement.add_child(contenu)

	# --- Les rencontres aléatoires ---
	contenu.add_child(_titre_de_section("RENCONTRES ALÉATOIRES"))
	contenu.add_child(_texte_d_aide(
		"Chaque rencontre sort selon son POIDS. Ses créatures naissent dans les quantités et à la "
		+ "distance de chaque groupe. Une entrée du classeur garde son nom et sa plage de niveaux."
	))
	contenu.add_child(_texte_d_aide(
		"Tirages : « 1d1 » tire une seule rencontre de la liste, « 1d3 » en compose plusieurs "
		+ "(la zone de combat montre cinq groupes au plus)."
	))
	var ligne_tirages := HBoxContainer.new()
	ligne_tirages.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_tirages)
	ligne_tirages.add_child(_etiquette("Tirages (formule de dés)"))
	_champ_groupes_monstres = LineEdit.new()
	_champ_groupes_monstres.custom_minimum_size = Vector2(90, 0)
	_champ_groupes_monstres.tooltip_text = (
		"« 1d1 » = une seule rencontre de la liste. « 1d3 » = en compose plusieurs "
		+ "(la zone de combat montre cinq groupes au plus)."
	)
	_champ_groupes_monstres.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_groupes_monstres(texte)
	)
	ligne_tirages.add_child(_champ_groupes_monstres)
	_section_rencontres = VBoxContainer.new()
	_section_rencontres.add_theme_constant_override("separation", 6)
	contenu.add_child(_section_rencontres)
	contenu.add_child(_bouton(
		"＋ Rencontre", func() -> void: ajouter_rencontre(),
		"Ajouter une rencontre possible : donnez-lui un poids, puis une ou plusieurs créatures."
	))

	# --- Les trésors ---
	contenu.add_child(_titre_de_section("TRÉSORS"))
	contenu.add_child(_texte_d_aide(
		"L'or en dés l'emporte sur la fourchette. Les objets sont tirés selon leur poids — "
		+ "un poids de 0 les écarte pour de bon, « Toujours » les donne à chaque fois sans tirage."
	))
	var ligne_or := HBoxContainer.new()
	ligne_or.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_or)
	ligne_or.add_child(_etiquette("Or en dés"))
	_champ_or_des = LineEdit.new()
	_champ_or_des.custom_minimum_size = Vector2(120, 0)
	_champ_or_des.placeholder_text = "ex. 3d6*10"
	_champ_or_des.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_or_des(texte)
	)
	ligne_or.add_child(_champ_or_des)
	ligne_or.add_child(_etiquette("ou de"))
	_champ_or_min = _spin(0, 999999, "Minimum de la fourchette d'or (lue seulement quand la formule est vide).")
	_champ_or_min.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_or_min(int(valeur))
		_relire_la_fourchette()
	)
	ligne_or.add_child(_champ_or_min)
	ligne_or.add_child(_etiquette("à"))
	_champ_or_max = _spin(0, 999999, "Maximum de la fourchette d'or.")
	_champ_or_max.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_or_max(int(valeur))
		_relire_la_fourchette()
	)
	ligne_or.add_child(_champ_or_max)
	var ligne_objets := HBoxContainer.new()
	ligne_objets.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_objets)
	ligne_objets.add_child(_etiquette("Objets tirés (formule)"))
	_champ_nombre_items = LineEdit.new()
	_champ_nombre_items.custom_minimum_size = Vector2(90, 0)
	_champ_nombre_items.tooltip_text = "Combien d'objets sont tirés dans la liste : « 1d1 » en donne un, « 0 » aucun."
	_champ_nombre_items.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_nombre_items(texte)
	)
	ligne_objets.add_child(_champ_nombre_items)
	contenu.add_child(_texte_d_aide("Nombre d'objets tirés : « 1d1 » en donne un de la liste, 0 aucun."))
	_section_objets = VBoxContainer.new()
	_section_objets.add_theme_constant_override("separation", 4)
	contenu.add_child(_section_objets)
	contenu.add_child(_bouton(
		"＋ Objet", _ajouter_un_objet,
		"Choisir un objet du catalogue à ajouter aux trésors possibles de l'étage."
	))


# ==============================================================================
# LE RAFRAÎCHISSEMENT
# ==============================================================================

func _rafraichir_tout() -> void:
	if _section_rencontres == null:
		return
	_en_rafraichissement = true
	_rafraichir_l_etat()
	_remplir_les_rencontres()
	_remplir_les_objets()
	_afficher_les_valeurs()
	_en_rafraichissement = false
	_rafraichir_les_problemes()


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	var a_une_table := _table != null
	if _btn_enregistrer != null:
		_btn_enregistrer.disabled = not a_une_table
	if _titre != null:
		if not a_une_table:
			_titre.text = "TABLE DE RENCONTRES & TRÉSORS"
		else:
			var nom_fichier := "sans fichier"
			if not _table.resource_path.is_empty():
				nom_fichier = _table.resource_path.get_file().get_basename()
			_titre.text = "TABLE DE RENCONTRES & TRÉSORS — %s" % nom_fichier
	if _etat == null:
		return
	if not a_une_table:
		_etat.text = "Aucune table."
		return
	_etat.text = "●  MODIFIÉ — non enregistré" if _modifie else "●  enregistrée"


func _rafraichir_les_problemes() -> void:
	if _problemes_label == null:
		return
	var liste := problemes()
	_problemes_label.text = "\n".join(PackedStringArray(liste))
	_problemes_label.visible = not liste.is_empty()


## LES CHAMPS SIMPLES (formules, fourchette d'or). ⚠️ Un `LineEdit` ne se réécrit que s'il diffère,
## pour ne pas déplacer le curseur pendant que l'auteur tape.
func _afficher_les_valeurs() -> void:
	if _table == null:
		return
	_ecrire_texte(_champ_groupes_monstres, _table.groupes_monstres)
	_ecrire_texte(_champ_or_des, _table.or_des)
	_ecrire_texte(_champ_nombre_items, _table.nombre_items)
	_relire_la_fourchette()


func _relire_la_fourchette() -> void:
	if _table == null:
		return
	_en_rafraichissement = true
	if _champ_or_min != null and int(_champ_or_min.value) != _table.or_min:
		_champ_or_min.value = float(_table.or_min)
	if _champ_or_max != null and int(_champ_or_max.value) != _table.or_max:
		_champ_or_max.value = float(_table.or_max)
	_en_rafraichissement = false


func _remplir_les_rencontres() -> void:
	for enfant in _section_rencontres.get_children():
		_section_rencontres.remove_child(enfant)
		enfant.queue_free()
	_spins_min.clear()
	_spins_max.clear()
	if _table == null:
		return
	if _table.rencontres_possibles.is_empty():
		_section_rencontres.add_child(_texte_d_aide(
			"Aucune rencontre aléatoire : l'étage ne tirera rien. « ＋ Rencontre » en ajoute une."
		))
		return
	for i in range(_table.rencontres_possibles.size()):
		_section_rencontres.add_child(_carte_de_rencontre(i))


func _carte_de_rencontre(index: int) -> PanelContainer:
	var entree: Dictionary = {}
	if _table.rencontres_possibles[index] is Dictionary:
		entree = _table.rencontres_possibles[index]
	var carte := PanelContainer.new()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 4)
	carte.add_child(boite)

	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 6)
	boite.add_child(entete)
	var etiquette := Label.new()
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.clip_text = true
	etiquette.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	etiquette.text = "Rencontre %d" % (index + 1)
	var details := _details_de_rencontre(entree)
	if not details.is_empty():
		etiquette.text += "  —  " + details
	entete.add_child(etiquette)
	entete.add_child(_etiquette("Poids"))
	var poids := _spin(1, 9999, "Plus le poids est élevé, plus la rencontre sort souvent.")
	poids.custom_minimum_size = Vector2(84, 0)
	poids.value = float(maxi(1, int(entree.get("poids", entree.get("weight", entree.get("chance", 10))))))
	poids.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		if regler_poids(index, int(valeur)):
			_rafraichir_les_problemes()
	)
	entete.add_child(poids)
	entete.add_child(_bouton("✕", func() -> void: retirer_rencontre(index), "Retirer cette rencontre"))

	var groupes := _groupes_de(entree)
	if groupes.is_empty():
		boite.add_child(_texte_d_aide("Aucune créature : cette rencontre ne fera rien naître."))
	for g in range(groupes.size()):
		boite.add_child(_ligne_de_groupe(index, g, groupes[g]))
	boite.add_child(_bouton(
		"＋ Groupe de créatures", _choisir_une_creature_pour.bind(index),
		"Choisir dans le bestiaire la créature que ce groupe fera naître."
	))
	return carte


## CE QUI NE SE RÈGLE PAS ICI MAIS RESTE DANS L'ENTRÉE : son nom, son niveau, sa plage — c'est la
## marque des tables du classeur (`Resources/Encounters`). On le montre en lecture.
func _details_de_rencontre(entree: Dictionary) -> String:
	var morceaux: Array[String] = []
	var nom := str(entree.get("nom", ""))
	if not nom.is_empty():
		morceaux.append(nom)
	var minimum := int(entree.get("minlvl", 0))
	var maximum := int(entree.get("maxlvl", 0))
	if minimum > 0 or maximum > 0:
		morceaux.append("niveaux %d–%d" % [minimum, maximum])
	return " · ".join(PackedStringArray(morceaux))


func _ligne_de_groupe(index: int, groupe: int, groupe_lu: Variant) -> HBoxContainer:
	var donnees: Dictionary = groupe_lu if groupe_lu is Dictionary else {}
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)

	var fiche: FicheEntite = null
	if donnees.get("fiche", null) is FicheEntite:
		fiche = donnees["fiche"] as FicheEntite
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.clip_text = true
	bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bouton.custom_minimum_size = Vector2(240, 0)
	bouton.text = _nom_de_la_creature(fiche)
	bouton.tooltip_text = "Choisir une autre créature du bestiaire"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_choisir_une_creature_pour_groupe.bind(index, groupe))
	ligne.add_child(bouton)

	ligne.add_child(_etiquette("de"))
	var minimum := maxi(1, int(donnees.get("min", 1)))
	var maximum := maxi(minimum, int(donnees.get("max", minimum)))
	var spin_min := _spin(1, 99, "Nombre minimum de créatures de ce groupe.")
	spin_min.custom_minimum_size = Vector2(64, 0)
	spin_min.value = float(minimum)
	ligne.add_child(spin_min)
	ligne.add_child(_etiquette("à"))
	var spin_max := _spin(1, 99, "Nombre maximum de créatures de ce groupe.")
	spin_max.custom_minimum_size = Vector2(64, 0)
	spin_max.value = float(maximum)
	ligne.add_child(spin_max)
	_spins_min["%d:%d" % [index, groupe]] = spin_min
	_spins_max["%d:%d" % [index, groupe]] = spin_max
	spin_min.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_groupe(index, groupe, "min", int(valeur))
		_relire_les_bornes(index, groupe)
	)
	spin_max.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_groupe(index, groupe, "max", int(valeur))
		_relire_les_bornes(index, groupe)
	)

	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.tooltip_text = "Distance de départ du groupe dans la zone de combat."
	for distance in distances_de_combat():
		choix.add_item(str(distance["nom"]), int(distance["valeur"]))
	var distance_lue := int(donnees.get("distance", GameConstants.Distance.CLOSE))
	var rang := choix.get_item_index(distance_lue)
	if rang >= 0:
		choix.select(rang)
	choix.item_selected.connect(func(rang_choisi: int) -> void:
		if _en_rafraichissement:
			return
		regler_groupe(index, groupe, "distance", choix.get_item_id(rang_choisi))
	)
	ligne.add_child(choix)

	ligne.add_child(_bouton("✕", func() -> void: retirer_groupe(index, groupe), "Retirer ce groupe"))
	return ligne


func _relire_les_bornes(index: int, groupe: int) -> void:
	var lu := _groupe_de(index, groupe)
	if lu.is_empty():
		return
	_en_rafraichissement = true
	var cle := "%d:%d" % [index, groupe]
	var spin_min: SpinBox = _spins_min.get(cle, null) as SpinBox
	var spin_max: SpinBox = _spins_max.get(cle, null) as SpinBox
	var minimum := maxi(1, int(lu.get("min", 1)))
	var maximum := maxi(minimum, int(lu.get("max", minimum)))
	if spin_min != null and int(spin_min.value) != minimum:
		spin_min.value = float(minimum)
	if spin_max != null and int(spin_max.value) != maximum:
		spin_max.value = float(maximum)
	_en_rafraichissement = false


func _remplir_les_objets() -> void:
	for enfant in _section_objets.get_children():
		_section_objets.remove_child(enfant)
		enfant.queue_free()
	if _table == null:
		return
	if _table.objets_possibles.is_empty():
		_section_objets.add_child(_texte_d_aide(
			"Aucun objet dans les trésors : la table ne donnera que de l'or. « ＋ Objet » en ajoute un."
		))
		return
	for i in range(_table.objets_possibles.size()):
		var entree: Dictionary = {}
		if _table.objets_possibles[i] is Dictionary:
			entree = _table.objets_possibles[i]
		_section_objets.add_child(_ligne_d_objet(i, entree))


func _ligne_d_objet(index: int, entree: Dictionary) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)

	var fiche: FicheItem = null
	if entree.get("item", null) is FicheItem:
		fiche = entree["item"] as FicheItem
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.clip_text = true
	bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bouton.custom_minimum_size = Vector2(280, 0)
	bouton.text = _nom_de_l_objet(fiche)
	bouton.tooltip_text = "Choisir un autre objet du catalogue"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_choisir_un_objet.bind(index))
	ligne.add_child(bouton)

	ligne.add_child(_etiquette("poids"))
	var poids := _spin(0, 9999, "Poids du tirage — 0 = jamais donné.")
	poids.custom_minimum_size = Vector2(80, 0)
	poids.value = float(int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))))
	poids.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "poids", int(valeur))
	)
	ligne.add_child(poids)

	ligne.add_child(_etiquette("qté"))
	var quantite := LineEdit.new()
	quantite.custom_minimum_size = Vector2(58, 0)
	quantite.text = str(entree.get("qte", entree.get("qté", "1")))
	quantite.tooltip_text = "Quantité donnée : une formule de dés (« 1 », « 1d3 »)."
	quantite.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "qte", texte)
	)
	ligne.add_child(quantite)

	var toujours := CheckBox.new()
	toujours.text = "Toujours"
	toujours.focus_mode = Control.FOCUS_NONE
	toujours.tooltip_text = "Donné à chaque fois, sans tirage (la récompense fixe)."
	toujours.set_pressed_no_signal(bool(entree.get("toujours", false)))
	toujours.toggled.connect(func(actif: bool) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "toujours", actif)
	)
	ligne.add_child(toujours)

	ligne.add_child(_bouton("✕", func() -> void: retirer_objet(index), "Retirer cet objet"))
	return ligne


# ==============================================================================
# LE CHOIX D'UNE RESSOURCE — fenêtre avec filtre (1 000 créatures, 1 400 objets)
# ==============================================================================

func _choisir_une_creature_pour(index: int) -> void:
	_choisir_une_ressource(
		"Créature de la rencontre %d" % (index + 1), "FicheEntite",
		IaSpecifiques.DOSSIER_DES_MONSTRES,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheEntite
			if fiche != null:
				ajouter_groupe(index, fiche)
	)


func _choisir_une_creature_pour_groupe(index: int, groupe: int) -> void:
	_choisir_une_ressource(
		"Créature du groupe", "FicheEntite", IaSpecifiques.DOSSIER_DES_MONSTRES,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheEntite
			if fiche != null:
				regler_groupe(index, groupe, "fiche", fiche)
				_rafraichir_tout()
	)


func _choisir_un_objet(index: int) -> void:
	_choisir_une_ressource(
		"Objet %d" % (index + 1), "FicheItem", CatalogueObjets.DOSSIER,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheItem
			if fiche != null:
				regler_objet(index, "item", fiche)
				_rafraichir_tout()
	)


func _ajouter_un_objet() -> void:
	_choisir_une_ressource(
		"Objet à ajouter", "FicheItem", CatalogueObjets.DOSSIER,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheItem
			if fiche != null:
				ajouter_objet(fiche)
	)


## ⚠️ L'ÉTAT MUTABLE D'UNE FERMETURE PASSE PAR UN DICTIONNAIRE : GDScript capture les variables
## locales PAR VALEUR — un `var choix := ""` modifié dans un rappel serait resté vide dans l'autre.
func _choisir_une_ressource(
	titre: String, classe: String, dossier: String, au_choix: Callable
) -> void:
	var chemins := _chemins_candidats(classe, dossier)
	if chemins.is_empty():
		if _etat != null:
			_etat.text = "Aucun fichier de ce type dans %s." % dossier
		return
	var fenetre := ConfirmationDialog.new()
	fenetre.title = titre
	fenetre.ok_button_text = "Choisir"
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(480, 480)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(_etiquette(
		"%d fichier(s) — chaque ligne montre le nom et son sous-dossier ; tapez pour filtrer :"
		% chemins.size()
	))
	var filtre := LineEdit.new()
	filtre.placeholder_text = "Filtrer par nom ou par dossier…"
	colonne.add_child(filtre)
	var liste := ItemList.new()
	liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	liste.custom_minimum_size = Vector2(0, 380)
	colonne.add_child(liste)
	fenetre.add_child(colonne)
	var choix := {"chemin": ""}
	var remplir := func(texte: String) -> void:
		liste.clear()
		var cherche := texte.strip_edges().to_lower()
		for chemin in chemins:
			# ⚠️ LE FILTRE CHERCHE DANS LE LIBELLÉ ENTIER (nom ET sous-dossier) : taper « d20_wizardry »
			# ramène le bestiaire de ce dossier, où qu'en soit le fichier.
			if not cherche.is_empty() and not libelle_de_candidat(chemin).to_lower().contains(cherche):
				continue
			liste.add_item(libelle_de_candidat(chemin))
			var rang := liste.item_count - 1
			liste.set_item_metadata(rang, chemin)
			liste.set_item_tooltip(rang, chemin.trim_prefix("res://"))
		choix["chemin"] = ""
		if liste.item_count > 0:
			liste.select(0)
			choix["chemin"] = str(liste.get_item_metadata(0))
	remplir.call("")
	filtre.text_changed.connect(remplir)
	liste.item_selected.connect(func(rang: int) -> void:
		choix["chemin"] = str(liste.get_item_metadata(rang))
	)
	liste.item_activated.connect(func(rang: int) -> void:
		var chemin := str(liste.get_item_metadata(rang))
		fenetre.queue_free()
		var charge := _charger_le_candidat(chemin)
		if charge != null:
			au_choix.call(charge)
	)
	fenetre.confirmed.connect(func() -> void:
		var chemin := str(choix["chemin"])
		fenetre.queue_free()
		if chemin.is_empty():
			return
		var charge := _charger_le_candidat(chemin)
		if charge != null:
			au_choix.call(charge)
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


## ⚠️ ON NE CHARGE PAS TOUS LES CANDIDATS D'UN COUP (1 400 objets) : le dossier se balaie en
## CHEMINS, et seule la fiche choisie se charge. La liste montre le nom du fichier (le slug) : il
## porte déjà le nom de la créature ou de l'objet.
func _chemins_candidats(classe: String, dossier: String) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves := CatalogueDeDonnees.fichiers([dossier])
	_candidats[classe] = trouves
	return trouves


func _charger_le_candidat(chemin: String) -> Resource:
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as Resource


func _nom_de_la_creature(fiche: FicheEntite) -> String:
	if fiche == null:
		return "(choisir une créature)"
	if not fiche.nom.strip_edges().is_empty():
		return fiche.nom
	return fiche.resource_path.get_file().get_basename()


func _nom_de_l_objet(fiche: FicheItem) -> String:
	if fiche == null:
		return "(choisir un objet)"
	var nom_lu: Variant = fiche.get("nom")
	if nom_lu != null and not str(nom_lu).strip_edges().is_empty():
		return str(nom_lu)
	return fiche.resource_path.get_file().get_basename()


# ==============================================================================
# LES PETITES MAINS
# ==============================================================================

func _signaler_modification() -> void:
	_modifie = true
	_rafraichir_l_etat()
	_rafraichir_les_problemes()
	table_modifiee.emit()


## ⚠️ `Dictionary` PORTE DES RÉFÉRENCES : les groupes d'une entrée sont relus en COPIE, pour que
## chaque écriture repasse par l'entrée et par la table — et jamais par une modification de travers.
func _groupes_de(entree: Dictionary) -> Array:
	var brut: Variant = entree.get("groupes", null)
	if brut is Array:
		return (brut as Array).duplicate()
	var vide: Array = []
	return vide


func _groupe_de(index: int, groupe: int) -> Dictionary:
	if _table == null or index < 0 or index >= _table.rencontres_possibles.size():
		return {}
	if not (_table.rencontres_possibles[index] is Dictionary):
		return {}
	var groupes := _groupes_de(_table.rencontres_possibles[index])
	if groupe < 0 or groupe >= groupes.size():
		return {}
	if groupes[groupe] is Dictionary:
		return groupes[groupe]
	return {}


func _bornes_des_distances() -> Vector2i:
	var distances := distances_de_combat()
	if distances.is_empty():
		return Vector2i.ZERO
	var mini_valeur := 2147483647
	var maxi_valeur := -2147483648
	for distance in distances:
		mini_valeur = mini(mini_valeur, int(distance["valeur"]))
		maxi_valeur = maxi(maxi_valeur, int(distance["valeur"]))
	return Vector2i(mini_valeur, maxi_valeur)


## DEUX DICTIONNAIRES PORTENT-ILS EXACTEMENT LES MÊMES VALEURS ? Comparaison superficielle, clé par
## clé : les valeurs sont des fiches, des nombres ou du texte.
func _memes_valeurs(a: Dictionary, b: Variant) -> bool:
	if not (b is Dictionary):
		return false
	var autre := b as Dictionary
	if a.size() != autre.size():
		return false
	for cle in a.keys():
		if not autre.has(cle):
			return false
		if a[cle] != autre[cle]:
			return false
	return true


func _etiquette(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	return etiquette


func _titre_de_section(texte: String) -> Label:
	var etiquette := _etiquette(texte)
	etiquette.add_theme_font_size_override("font_size", 14)
	etiquette.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	return etiquette


func _texte_d_aide(texte: String) -> Label:
	var etiquette := _etiquette(texte)
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.add_theme_font_size_override("font_size", 12)
	etiquette.add_theme_color_override("font_color", COULEUR_D_AIDE)
	return etiquette


func _bouton(texte: String, action: Callable, infobulle: String = "") -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.tooltip_text = infobulle
	bouton.pressed.connect(action)
	return bouton


func _spin(minimum: int, maximum: int, infobulle: String = "") -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = float(minimum)
	spin.max_value = float(maximum)
	spin.rounded = true
	spin.tooltip_text = infobulle
	return spin


## ⚠️ POSER LE TEXTE PAR CODE N'ÉMET PAS `text_changed` (mesuré dans le projet) : on n'a donc rien à
## couper ici — mais on ne réécrit que s'il diffère, pour ne pas déplacer le curseur de l'auteur.
func _ecrire_texte(champ: LineEdit, valeur: String) -> void:
	if champ != null and champ.text != valeur:
		champ.text = valeur
