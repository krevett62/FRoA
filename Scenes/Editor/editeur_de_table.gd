class_name EditeurDeTable
extends VBoxContainer

## L'ÉDITEUR DE LA FICHE DE RENCONTRE de l'étage (`DonjonEtage.table_rencontre`, une `FicheRencontre`) ET DU
## TRÉSOR DE L'ÉTAGE (`DonjonEtage` : son propre bloc de trésor, le repli des coffres, événements et boss).
##
## ⭐ La fiche de rencontre est la MÊME ressource que celles de la carte du monde (événements de voyage, sites) :
## `rencontres_possibles` (un poids et des groupes de créatures par entrée) et son bloc de trésor — celui qui
## s'ajoute aux dépouilles des rencontres aléatoires — `goldvalue`, `chance_de_tresor`, `tirages_de_tresor` et
## `table_de_tresor`. Le trésor de l'ÉTAGE, sous les rencontres, est le même bloc en second exemplaire : il ne
## sert qu'en repli (voir `ButinDuCombat`). Les deux blocs sont deux `BlocDeTresor` (le même widget que le
## butin des placeables) : l'écran ne fait que leur brancher la fiche et l'étage.
##
## Pourquoi ici et pas dans l'éditeur de données (F10) ni dans l'inspecteur : ces listes sont des
## `Array[Dictionary]` imbriquées, que F10 n'affiche qu'en lecture seule et que l'inspecteur montre en texte
## brut. Ici, chaque entrée est une ligne lisible : un poids, une créature, ses bornes min/max et sa distance,
## ou côté trésor un objet, son poids, sa quantité en dés et sa case « Toujours ».
##
## Les clés inconnues de l'écran sont conservées (« nom », « niveau », « minlvl »/« maxlvl », « qté »,
## « chance » — voir `FicheRencontre.rencontres_possibles`) : on relit la copie de l'entrée et on ne touche que
## la clé réglée.
##
## L'écran n'écrit jamais tout seul : il modifie la fiche (et le trésor de l'étage) en mémoire et annonce
## `table_modifiee` ; c'est « Enregistrer la fiche » (`enregistrer()`) qui écrit son fichier, et le
## « Enregistrer » du map creator qui écrit le niveau (son trésor vit sur le niveau). Aucune liste n'est
## recopiée : distances sur `GameConstants.Distance`, créatures dans `IaSpecifiques.DOSSIER_DES_MONSTRES`,
## objets dans `CatalogueObjets.DOSSIER`.

## La fiche ou le trésor de l'étage a changé en mémoire (l'écran appelant suit sa marque « modifié »).
signal table_modifiee
## Le bouton « Fermer » a été pressé — c'est l'écran qui porte le panneau qui referme.
signal demande_de_fermer

## Le nombre de groupes qu'une rencontre peut faire naître : la zone de combat en montre cinq au plus
## (`FicheRencontre.tirer_rencontre` s'arrête à 5). L'éditeur refuse donc le sixième groupe.
const GROUPES_MAX := 5
## Les clés reconnues par `regler_groupe` — toute autre est refusée, pour qu'une faute de frappe ne crée pas
## une clé morte dans la donnée.
const CLES_DE_GROUPE: Array[String] = ["fiche", "min", "max", "distance"]

var _table: FicheRencontre = null
## L'ÉTAGE dont le trésor de repli est édité du même coup (facultatif) : `DonjonEtage` porte exactement le même
## bloc de trésor que la fiche de rencontre — `goldvalue`, `chance_de_tresor`, `tirages_de_tresor`,
## `table_de_tresor` — et le même widget sert les deux (voir `BlocDeTresor`).
var _etage: DonjonEtage = null
var _modifie: bool = false
var _en_rafraichissement: bool = false
## Les chemins candidats par classe, balayés une fois (1 000 créatures et 1 400 objets : on ne relit pas ces
## dossiers à chaque clic sur « ＋ Groupe »).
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
## Les deux blocs de trésor : celui de la FICHE DE RENCONTRE, puis celui de l'ÉTAGE.
var _bloc_fiche: BlocDeTresor = null
var _bloc_etage: BlocDeTresor = null


func _ready() -> void:
	_construire_l_interface()
	_rafraichir_tout()


# ==============================================================================
# LA PORTE PUBLIQUE — ce que le map creator appelle
# ==============================================================================

## Montre une fiche de rencontre (et, si l'étage est donné, son trésor de repli) : l'écran s'y attache et les
## relit. Reposer la MÊME fiche garde sa marque « modifié » — fermer puis rouvrir le panneau ne l'efface pas ;
## c'est une AUTRE fiche qui repart propre.
func poser(fiche: FicheRencontre, etage: DonjonEtage = null) -> void:
	if fiche != _table:
		_modifie = false
	_table = fiche
	_etage = etage
	_rafraichir_tout()


func table() -> FicheRencontre:
	return _table


## L'étage dont le trésor est édité ici (null si l'écran n'édite qu'une fiche). ⚠️ Il s'appelle `etage_edite`
## et non `etage` : le paramètre `etage` de `poser` aurait masqué la méthode.
func etage_edite() -> DonjonEtage:
	return _etage


func est_modifie() -> bool:
	return _modifie


## Enregistre la FICHE DE RENCONTRE dans son fichier (celui qui l'a fait charger, ou celui que `EditeurDeCarte` a
## créé). Rend l'erreur de Godot ; `OK` quand tout va bien. ⚠️ Le trésor de l'ÉTAGE, lui, vit sur le niveau :
## c'est l'enregistrement du niveau (map creator) qui l'écrit.
func enregistrer() -> int:
	if _table == null:
		return ERR_UNCONFIGURED
	if _table.resource_path.is_empty():
		if _etat != null:
			_etat.text = Traduction.texte(
				"Cette fiche n'a pas de fichier : enregistrez d'abord le niveau, ou créez-en une."
			)
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_table, _table.resource_path)
	if erreur == OK:
		_modifie = false
		_rafraichir_l_etat()
	elif _etat != null:
		_etat.text = Traduction.texte("ÉCHEC de l'enregistrement (erreur %d) : rien n'a été écrit.") % erreur
	return erreur


## Le résumé d'une fiche de rencontre, en une ligne (« 4 rencontre(s), 4 objet(s), or 1d16+4, chance 25 % ») — le
## map creator l'affiche à côté du niveau.
static func resume(fiche: FicheRencontre) -> String:
	if fiche == null:
		return ""
	var morceaux: Array[String] = [
		Traduction.texte("%d rencontre(s)") % fiche.rencontres_possibles.size(),
		Traduction.texte("%d objet(s)") % fiche.table_de_tresor.size(),
	]
	if not fiche.a_un_tresor():
		morceaux.append(Traduction.texte("aucun trésor"))
		return ", ".join(PackedStringArray(morceaux))
	var or_lu := fiche.get_or_effectif().strip_edges()
	if not or_lu.is_empty():
		morceaux.append(Traduction.texte("or %s") % or_lu)
	var chance := fiche.get_chance_effective()
	if chance < 100:
		morceaux.append(Traduction.texte("chance %d %%") % chance)
	return ", ".join(PackedStringArray(morceaux))


## Le résumé du TRÉSOR DE L'ÉTAGE (son repli), en une ligne.
static func resume_du_tresor_de_l_etage(etage: DonjonEtage) -> String:
	if etage == null:
		return ""
	if not etage.a_un_tresor():
		return Traduction.texte("aucun trésor (les coffres ne donneront rien)")
	var morceaux: Array[String] = [Traduction.texte("%d objet(s)") % etage.table_de_tresor.size()]
	var or_lu := etage.get_or_effectif().strip_edges()
	morceaux.append(Traduction.texte("or %s") % or_lu if not or_lu.is_empty() else Traduction.texte("sans or"))
	var chance := etage.get_chance_effective()
	if chance < 100:
		morceaux.append(Traduction.texte("chance %d %%") % chance)
	return ", ".join(PackedStringArray(morceaux))


## Les distances de combat, lues sur l'énuméré du moteur (`UiDEdition.distances_de_combat`).
static func distances_de_combat() -> Array[Dictionary]:
	return UiDEdition.distances_de_combat()


## Le libellé d'un candidat dans la fenêtre de choix (« giant_rat  [d20_edited] »), voir `ChoixDeRessource.libelle`.
static func libelle_de_candidat(chemin: String) -> String:
	return ChoixDeRessource.libelle(chemin)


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


## Ajoute une rencontre vide (aucun groupe : il faudra lui en donner un). Rend son rang, ou -1.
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


## Le poids d'une rencontre. Jamais 0 ni négatif : un poids nul deviendrait 1 au tirage
## (`FicheRencontre.tirer_entree_ponderee`). Les vieilles clés « weight » et « chance » sont retirées — « poids »
## l'emporte sur elles.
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


## Ajoute un groupe de créatures à une rencontre : la créature, une fois, au corps à corps par défaut.
## Refusé au-delà de `GROUPES_MAX`.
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


## Règle un champ d'un groupe : « fiche » (une FicheEntite), « min » / « max » (au moins 1, et les bornes
## restent dans le bon sens), « distance » (un membre de `GameConstants.Distance`, ramené dans l'énuméré).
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
			var bornes := UiDEdition.bornes_des_distances()
			modifie["distance"] = clampi(int(valeur), bornes.x, bornes.y)
	if UiDEdition.memes_valeurs(modifie, cible):
		return false
	groupes[groupe] = modifie
	entree["groupes"] = groupes
	_table.rencontres_possibles[index] = entree
	_signaler_modification()
	return true


# ==============================================================================
## LES TRÉSORS — les gestes (les mêmes pour la fiche de rencontre et pour l'étage)
## ==============================================================================
##
## `sur_l_etage` = false (le défaut) : le trésor de la FICHE DE RENCONTRE (`FicheRencontre`, celui des rencontres
## aléatoires). `sur_l_etage` = true : le TRÉSOR DE L'ÉTAGE (`DonjonEtage`, le repli des coffres, événements et
## boss). Les deux sont deux `BlocDeTresor` branchés sur la fiche et sur l'étage : ces méthodes sont leur porte.

## L'or, en expression de dés ou en nombre. Vide = rien ; « 0 » ne compte pas comme un or déclaré.
func regler_goldvalue(formule: String, sur_l_etage: bool = false) -> bool:
	return _bloc(sur_l_etage).regler_goldvalue(formule)


## La chance, en pour cent, que les OBJETS de la table soient tirés (0 = jamais, 100 = toujours). L'or, lui,
## tombe de toute façon — c'est la règle de `Butin`.
func regler_chance_de_tresor(valeur: int, sur_l_etage: bool = false) -> bool:
	return _bloc(sur_l_etage).regler_chance_de_tresor(valeur)


## Combien de tirages dans la table : une formule de dés (« 1d1 » = un seul, « 0 » aucun).
func regler_tirages_de_tresor(formule: String, sur_l_etage: bool = false) -> bool:
	return _bloc(sur_l_etage).regler_tirages_de_tresor(formule)


## Ajoute un objet possible à la table (poids 10, quantité « 1 »). Rend son rang, ou -1.
func ajouter_objet(fiche: FicheItem, poids: int = 10, sur_l_etage: bool = false) -> int:
	return _bloc(sur_l_etage).ajouter_objet(fiche, poids)


func retirer_objet(index: int, sur_l_etage: bool = false) -> bool:
	return _bloc(sur_l_etage).retirer_objet(index)


## Règle un champ d'un objet : « item » (une FicheItem), « poids » (0 = JAMAIS), « qte » (formule de dés),
## « toujours » (donné à chaque fois, sans tirage) — voir `BlocDeTresor.regler_objet`.
func regler_objet(index: int, cle: String, valeur: Variant, sur_l_etage: bool = false) -> bool:
	return _bloc(sur_l_etage).regler_objet(index, cle, valeur)


# ==============================================================================
# LES PETITS LECTEURS DU BLOC DE TRÉSOR — la fiche (false) ou l'étage (true)
# ==============================================================================

## Le bloc de trésor visé : celui de l'étage quand `sur_l_etage`, sinon celui de la fiche. Un bloc sans cible
## (pas de fiche, pas d'étage) est débranché et répond non à tous les gestes.
func _bloc(sur_l_etage: bool) -> BlocDeTresor:
	var bloc := _bloc_etage if sur_l_etage else _bloc_fiche
	if bloc == null:
		bloc = BlocDeTresor.new()
		if sur_l_etage:
			_bloc_etage = bloc
		else:
			_bloc_fiche = bloc
	return bloc


func _lire_goldvalue(sur_l_etage: bool) -> String:
	if sur_l_etage:
		return _etage.goldvalue if _etage != null else ""
	return _table.goldvalue if _table != null else ""


func _ecrire_goldvalue(sur_l_etage: bool, valeur: String) -> void:
	if sur_l_etage:
		if _etage != null:
			_etage.goldvalue = valeur
	elif _table != null:
		_table.goldvalue = valeur


func _lire_chance(sur_l_etage: bool) -> int:
	if sur_l_etage:
		return _etage.chance_de_tresor if _etage != null else 0
	return _table.chance_de_tresor if _table != null else 0


func _ecrire_chance(sur_l_etage: bool, valeur: int) -> void:
	if sur_l_etage:
		if _etage != null:
			_etage.chance_de_tresor = valeur
	elif _table != null:
		_table.chance_de_tresor = valeur


func _lire_tirages(sur_l_etage: bool) -> String:
	if sur_l_etage:
		return _etage.tirages_de_tresor if _etage != null else ""
	return _table.tirages_de_tresor if _table != null else ""


func _ecrire_tirages(sur_l_etage: bool, valeur: String) -> void:
	if sur_l_etage:
		if _etage != null:
			_etage.tirages_de_tresor = valeur
	elif _table != null:
		_table.tirages_de_tresor = valeur


## Les entrées de la table, par RÉFÉRENCE : on les modifie sur place, comme la ressource.
func _lire_entrees(sur_l_etage: bool) -> Array[Dictionary]:
	if sur_l_etage:
		return _etage.table_de_tresor if _etage != null else [] as Array[Dictionary]
	return _table.table_de_tresor if _table != null else [] as Array[Dictionary]


func _lire_fiche_tresor(sur_l_etage: bool) -> FicheTresor:
	if sur_l_etage:
		return _etage.fiche_tresor if _etage != null else null
	return _table.fiche_tresor if _table != null else null


# ==============================================================================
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
			liste.append(Traduction.texte("⚠ Rencontre %d : aucune créature — elle ne fera rien naître.") % (i + 1))
		for g in range(groupes.size()):
			var groupe: Variant = groupes[g]
			if not (groupe is Dictionary):
				continue
			var fiche: Variant = (groupe as Dictionary).get("fiche", null)
			if fiche == null or not (fiche is FicheEntite):
				liste.append(Traduction.texte("⚠ Rencontre %d, groupe %d : aucune créature choisie.") % [i + 1, g + 1])
	liste.append_array(_bloc_fiche.problemes())
	liste.append_array(_bloc_etage.problemes())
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
	_btn_enregistrer = UiDEdition.bouton(Traduction.texte("Enregistrer la fiche"), func() -> void: enregistrer())
	_btn_enregistrer.tooltip_text = Traduction.texte(
		"Écrire la fiche de rencontre dans son fichier .tres. Le « Enregistrer » du map creator l'écrit aussi "
		+ "(et le niveau avec)."
	)
	entete.add_child(_btn_enregistrer)
	entete.add_child(UiDEdition.bouton("Fermer", func() -> void: demande_de_fermer.emit()))

	_problemes_label = Label.new()
	_problemes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problemes_label.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AVERTISSEMENT)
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
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("RENCONTRES ALÉATOIRES")))
	contenu.add_child(UiDEdition.texte_d_aide(
		Traduction.texte("Chaque rencontre sort selon son POIDS. Ses créatures naissent dans les quantités et à la "
		+ "distance de chaque groupe. Une entrée du classeur garde son nom et sa plage de niveaux.")
	))
	contenu.add_child(UiDEdition.texte_d_aide(
		Traduction.texte("Tirages : « 1d1 » tire une seule rencontre de la liste, « 1d3 » en compose plusieurs "
		+ "(la zone de combat montre cinq groupes au plus).")
	))
	var ligne_tirages := HBoxContainer.new()
	ligne_tirages.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_tirages)
	ligne_tirages.add_child(UiDEdition.etiquette(Traduction.texte("Tirages (formule de dés)")))
	_champ_groupes_monstres = LineEdit.new()
	_champ_groupes_monstres.custom_minimum_size = Vector2(90, 0)
	_champ_groupes_monstres.tooltip_text = (
		Traduction.texte("« 1d1 » = une seule rencontre de la liste. « 1d3 » = en compose plusieurs "
		+ "(la zone de combat montre cinq groupes au plus).")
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
	contenu.add_child(UiDEdition.bouton(
		Traduction.texte("＋ Rencontre"), func() -> void: ajouter_rencontre(),
		Traduction.texte("Ajouter une rencontre possible : donnez-lui un poids, puis une ou plusieurs créatures.")
	))

	# --- Le trésor de la fiche de rencontre (rencontres aléatoires seulement) ---
	_bloc_fiche = BlocDeTresor.new(
		Traduction.texte("TRÉSOR DE LA RENCONTRE (rencontres aléatoires seulement)"),
		Traduction.texte(
			"Ce que la fiche donne EN PLUS des dépouilles des monstres, quand le combat en est tiré. "
			+ "L'or tombe TOUJOURS ; la chance (en %) ne valide que les OBJETS. Un poids de 0 écarte un objet "
			+ "pour de bon, « Toujours » le donne à chaque fois sans tirage. Jamais tiré par un coffre ni un boss."
		)
	)
	contenu.add_child(_bloc_fiche)
	_bloc_fiche.modifie.connect(_signaler_modification)

	# --- Le trésor de l'étage (repli des coffres, événements et boss) ---
	_bloc_etage = BlocDeTresor.new(
		Traduction.texte("TRÉSOR DE L'ÉTAGE (repli des coffres, événements et boss)"),
		Traduction.texte(
			"Le trésor du NIVEAU : il sert quand un coffre ou un événement n'a pas de trésor à lui, et de REPLI "
			+ "pour un boss quand ni le gardien ni ses monstres n'en portent. Jamais pour les rencontres "
			+ "aléatoires (elles tirent le trésor de leur fiche). L'or tombe toujours, la chance ne valide que "
			+ "les objets."
		)
	)
	contenu.add_child(_bloc_etage)
	_bloc_etage.modifie.connect(_signaler_modification)


# ==============================================================================
# LE RAFRAÎCHISSEMENT
# ==============================================================================

func _rafraichir_tout() -> void:
	if _section_rencontres == null:
		return
	_en_rafraichissement = true
	_rafraichir_l_etat()
	_remplir_les_rencontres()
	_brancher_les_tresors()
	_afficher_les_valeurs()
	_en_rafraichissement = false
	_rafraichir_les_problemes()


## Branche (ou débranche) les deux blocs de trésor sur leur cible : la fiche de rencontre, l'étage.
func _brancher_les_tresors() -> void:
	if _table != null:
		_bloc_fiche.brancher(
			func() -> String: return _lire_goldvalue(false),
			func(valeur: String) -> void: _ecrire_goldvalue(false, valeur),
			func() -> int: return _lire_chance(false),
			func(valeur: int) -> void: _ecrire_chance(false, valeur),
			func() -> String: return _lire_tirages(false),
			func(valeur: String) -> void: _ecrire_tirages(false, valeur),
			func() -> Array[Dictionary]: return _lire_entrees(false),
			func() -> FicheTresor: return _lire_fiche_tresor(false)
		)
	else:
		_bloc_fiche.debrancher()
	if _etage != null:
		_bloc_etage.brancher(
			func() -> String: return _lire_goldvalue(true),
			func(valeur: String) -> void: _ecrire_goldvalue(true, valeur),
			func() -> int: return _lire_chance(true),
			func(valeur: int) -> void: _ecrire_chance(true, valeur),
			func() -> String: return _lire_tirages(true),
			func(valeur: String) -> void: _ecrire_tirages(true, valeur),
			func() -> Array[Dictionary]: return _lire_entrees(true),
			func() -> FicheTresor: return _lire_fiche_tresor(true)
		)
	else:
		_bloc_etage.debrancher()


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	var a_une_fiche := _table != null
	if _btn_enregistrer != null:
		_btn_enregistrer.disabled = not a_une_fiche
	if _titre != null:
		if not a_une_fiche:
			_titre.text = Traduction.texte("RENCONTRES & TRÉSORS")
		else:
			var nom_fichier := Traduction.texte("sans fichier")
			if not _table.resource_path.is_empty():
				nom_fichier = _table.resource_path.get_file().get_basename()
			_titre.text = Traduction.texte("RENCONTRES & TRÉSORS — %s") % nom_fichier
	# Le bloc du trésor de l'étage ne s'affiche que si l'écran édite bien un étage.
	if _bloc_etage != null:
		_bloc_etage.visible = _etage != null
	if _etat == null:
		return
	if not a_une_fiche:
		_etat.text = Traduction.texte("Aucune fiche.")
		return
	_etat.text = Traduction.texte("●  MODIFIÉ — non enregistré") if _modifie else Traduction.texte("●  enregistrée")


func _rafraichir_les_problemes() -> void:
	if _problemes_label == null:
		return
	var liste := problemes()
	_problemes_label.text = "\n".join(PackedStringArray(liste))
	_problemes_label.visible = not liste.is_empty()


## Les champs simples (formules, chance) et les listes d'objets des deux blocs de trésor.
func _afficher_les_valeurs() -> void:
	if _table == null:
		return
	UiDEdition.ecrire_texte(_champ_groupes_monstres, _table.groupes_monstres)
	_bloc_fiche.rafraichir()
	_bloc_etage.rafraichir()


func _remplir_les_rencontres() -> void:
	for enfant in _section_rencontres.get_children():
		_section_rencontres.remove_child(enfant)
		enfant.queue_free()
	_spins_min.clear()
	_spins_max.clear()
	if _table == null:
		return
	if _table.rencontres_possibles.is_empty():
		_section_rencontres.add_child(UiDEdition.texte_d_aide(
			Traduction.texte("Aucune rencontre aléatoire : l'étage ne tirera rien. « ＋ Rencontre » en ajoute une.")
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
	etiquette.text = Traduction.texte("Rencontre %d") % (index + 1)
	var details := _details_de_rencontre(entree)
	if not details.is_empty():
		etiquette.text += "  —  " + details
	entete.add_child(etiquette)
	entete.add_child(UiDEdition.etiquette("Poids"))
	var poids := UiDEdition.spin(1, 9999, Traduction.texte("Plus le poids est élevé, plus la rencontre sort souvent."))
	poids.custom_minimum_size = Vector2(84, 0)
	poids.value = float(maxi(1, int(entree.get("poids", entree.get("weight", entree.get("chance", 10))))))
	poids.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		if regler_poids(index, int(valeur)):
			_rafraichir_les_problemes()
	)
	entete.add_child(poids)
	entete.add_child(UiDEdition.bouton(
		"✕", func() -> void: retirer_rencontre(index), Traduction.texte("Retirer cette rencontre")
	))

	var groupes := _groupes_de(entree)
	if groupes.is_empty():
		boite.add_child(UiDEdition.texte_d_aide(Traduction.texte("Aucune créature : cette rencontre ne fera rien naître.")))
	for g in range(groupes.size()):
		boite.add_child(_ligne_de_groupe(index, g, groupes[g]))
	boite.add_child(UiDEdition.bouton(
		Traduction.texte("＋ Groupe de créatures"), _choisir_une_creature_pour.bind(index),
		Traduction.texte("Choisir dans le bestiaire la créature que ce groupe fera naître.")
	))
	return carte


## Ce qui ne se règle pas ici mais reste dans l'entrée : son nom, son niveau, sa plage — la marque des tables
## du classeur (`Resources/Encounters`). On le montre en lecture.
func _details_de_rencontre(entree: Dictionary) -> String:
	var morceaux: Array[String] = []
	var nom := str(entree.get("nom", ""))
	if not nom.is_empty():
		morceaux.append(nom)
	var minimum := int(entree.get("minlvl", 0))
	var maximum := int(entree.get("maxlvl", 0))
	if minimum > 0 or maximum > 0:
		morceaux.append(Traduction.texte("niveaux %d–%d") % [minimum, maximum])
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
	bouton.tooltip_text = Traduction.texte("Choisir une autre créature du bestiaire")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_choisir_une_creature_pour_groupe.bind(index, groupe))
	ligne.add_child(bouton)

	ligne.add_child(UiDEdition.etiquette("de"))
	var minimum := maxi(1, int(donnees.get("min", 1)))
	var maximum := maxi(minimum, int(donnees.get("max", minimum)))
	var spin_min := UiDEdition.spin(1, 99, Traduction.texte("Nombre minimum de créatures de ce groupe."))
	spin_min.custom_minimum_size = Vector2(64, 0)
	spin_min.value = float(minimum)
	ligne.add_child(spin_min)
	ligne.add_child(UiDEdition.etiquette("à"))
	var spin_max := UiDEdition.spin(1, 99, Traduction.texte("Nombre maximum de créatures de ce groupe."))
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
	choix.tooltip_text = Traduction.texte("Distance de départ du groupe dans la zone de combat.")
	for distance in UiDEdition.distances_de_combat():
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

	ligne.add_child(UiDEdition.bouton(
		"✕", func() -> void: retirer_groupe(index, groupe), Traduction.texte("Retirer ce groupe")
	))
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


# ==============================================================================
# LE CHOIX D'UNE RESSOURCE — la fenêtre commune `ChoixDeRessource`
# ==============================================================================

func _choisir_une_creature_pour(index: int) -> void:
	_choisir_une_ressource(
		Traduction.texte("Créature de la rencontre %d") % (index + 1), "FicheEntite",
		IaSpecifiques.DOSSIER_DES_MONSTRES,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheEntite
			if fiche != null:
				ajouter_groupe(index, fiche)
	)


func _choisir_une_creature_pour_groupe(index: int, groupe: int) -> void:
	_choisir_une_ressource(
		Traduction.texte("Créature du groupe"), "FicheEntite", IaSpecifiques.DOSSIER_DES_MONSTRES,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheEntite
			if fiche != null:
				regler_groupe(index, groupe, "fiche", fiche)
				_rafraichir_tout()
	)


## Ouvre la fenêtre de choix d'une ressource de `classe` rangée dans `dossier`, et donne la `Resource`
## choisie à `au_choix`.
func _choisir_une_ressource(titre: String, classe: String, dossier: String, au_choix: Callable) -> void:
	var chemins := _chemins_candidats(classe, dossier)
	if chemins.is_empty():
		if _etat != null:
			_etat.text = Traduction.texte("Aucun fichier de ce type dans %s.") % dossier
		return
	ChoixDeRessource.ouvrir(self, titre, chemins, au_choix)


func _chemins_candidats(classe: String, dossier: String) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves := CatalogueDeDonnees.fichiers([dossier])
	_candidats[classe] = trouves
	return trouves


func _nom_de_la_creature(fiche: FicheEntite) -> String:
	if fiche == null:
		return Traduction.texte("(choisir une créature)")
	if not fiche.nom.strip_edges().is_empty():
		return fiche.nom
	return fiche.resource_path.get_file().get_basename()


# ==============================================================================
# LES PETITES MAINS
# ==============================================================================

func _signaler_modification() -> void:
	_modifie = true
	_rafraichir_l_etat()
	_rafraichir_les_problemes()
	table_modifiee.emit()


## `Dictionary` porte des références : les groupes d'une entrée sont relus en COPIE, pour que chaque
## écriture repasse par l'entrée et par la table, jamais par une modification de travers.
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
