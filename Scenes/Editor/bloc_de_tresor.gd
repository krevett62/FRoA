class_name BlocDeTresor
extends VBoxContainer

## ⭐⭐⭐ UN BLOC DE TRÉSOR À L'ÉCRAN — le même widget pour TOUT ce qui porte le bloc de `Butin` :
##   • le trésor d'une fiche de rencontre (`FicheRencontre`) ;
##   • le trésor de repli d'un étage (`DonjonEtage`) ;
##   • le butin d'un placeable (`FichePlaceable.table_de_tresor`) ;
##   • et son BUTIN CACHÉ (`FichePlaceable.table_de_tresor_cache`, un second bloc du même écran).
##
## Le bloc ne connaît AUCUNE ressource : l'écran qui le pose lui BRANCHE ses accesseurs (`brancher`) et le bloc
## lit et écrit par eux. Une seule interface, donc une seule règle d'affichage et de geste pour tous les
## trésors du jeu.
##
## Ce qu'il montre, exactement la règle de `Butin` :
##   • l'OR (une formule de dés ou un nombre) — il tombe TOUJOURS quand il est déclaré ;
##   • la CHANCE, en pour cent, que les OBJETS soient tirés (0 = jamais, 100 = toujours) ;
##   • les TIRAGES (une formule : « 1d1 » en donne un, « 0 » aucun) ;
##   • les OBJETS de la table : leur poids (0 = JAMAIS), leur quantité en dés, et la case « Toujours »
##     (donné à chaque fois, sans tirage ni chance) ;
##   • la NOTE de la table de trésor partagée que la fiche cite (`fiche_tresor`) : elle commande tant qu'aucune
##     table propre n'est écrite (le spécifique prime, par bloc — voir `Butin`).
##
## ⚠️ Les clés inconnues d'une entrée d'objet (« note »…) sont conservées : on relit la copie de l'entrée et on
## ne touche QUE la clé réglée. Les vieilles clés « qté » / « chance » / « weight » sont retirées dès qu'on
## écrit la clé canonique.

## Quelque chose a changé dans le trésor (un champ, un objet ajouté ou retiré).
signal modifie

## Les clés d'une entrée d'objet que le bloc sait régler. Toute autre est refusée, pour qu'une faute de frappe
## ne crée pas une clé morte dans la donnée.
const CLES_D_OBJET: Array[String] = ["item", "poids", "qte", "toujours"]

# --- Les accesseurs branchés par l'écran (voir `brancher`) ---
var _lire_or: Callable
var _ecrire_or: Callable
var _lire_chance: Callable
var _ecrire_chance: Callable
var _lire_tirages: Callable
var _ecrire_tirages: Callable
## Rend le `Array[Dictionary]` des entrées PAR RÉFÉRENCE (c'est celui de la ressource ou de l'étage).
var _entrees: Callable
## Rend la `FicheTresor` que la fiche cite, ou null.
var _fiche_tresor: Callable
## Vrai quand le trésor visé existe : sans cible, le bloc reste inerte (ses gestes disent non).
var _actif: bool = false
var _en_rafraichissement: bool = false

# --- Les contrôles ---
var _champ_or: LineEdit = null
var _spin_chance: SpinBox = null
var _champ_tirages: LineEdit = null
var _section_objets: VBoxContainer = null
var _note_fiche: Label = null


## `titre` : le titre de la section (« TRÉSOR DE L'ÉTAGE »…) ; `aide` : la phrase qui explique à qui ce trésor
## sert. Les deux sont donnés par l'écran qui pose le bloc (voir `EditeurDeTable`, `EditeurDePlaceable`).
func _init(titre: String = "", aide: String = "") -> void:
	add_theme_constant_override("separation", 6)
	if not titre.is_empty():
		add_child(UiDEdition.titre_de_section(titre))
	if not aide.is_empty():
		add_child(UiDEdition.texte_d_aide(aide))

	var ligne_or := HBoxContainer.new()
	ligne_or.add_theme_constant_override("separation", 6)
	add_child(ligne_or)
	ligne_or.add_child(UiDEdition.etiquette(Traduction.texte("Or (dés ou nombre)")))
	_champ_or = LineEdit.new()
	_champ_or.custom_minimum_size = Vector2(140, 0)
	_champ_or.placeholder_text = Traduction.texte("ex. 1d16+4 (vide = rien)")
	_champ_or.tooltip_text = Traduction.texte(
		"L'or tombe TOUJOURS quand le trésor est tiré (une expression de dés ou un nombre ; "
		+ "vide = rien, « 0 » ne compte pas)."
	)
	_champ_or.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_goldvalue(texte)
	)
	ligne_or.add_child(_champ_or)

	var ligne_chance := HBoxContainer.new()
	ligne_chance.add_theme_constant_override("separation", 6)
	add_child(ligne_chance)
	ligne_chance.add_child(UiDEdition.etiquette(Traduction.texte("Chance des objets (%)")))
	_spin_chance = UiDEdition.spin(
		0, 100,
		Traduction.texte("La chance, en pour cent, que les OBJETS soient tirés : 0 = jamais, 100 = toujours. "
		+ "L'or tombe de toute façon.")
	)
	_spin_chance.custom_minimum_size = Vector2(84, 0)
	_spin_chance.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_chance_de_tresor(int(valeur))
	)
	ligne_chance.add_child(_spin_chance)

	var ligne_tirages := HBoxContainer.new()
	ligne_tirages.add_theme_constant_override("separation", 6)
	add_child(ligne_tirages)
	ligne_tirages.add_child(UiDEdition.etiquette(Traduction.texte("Objets tirés (formule)")))
	_champ_tirages = LineEdit.new()
	_champ_tirages.custom_minimum_size = Vector2(90, 0)
	_champ_tirages.tooltip_text = Traduction.texte(
		"Combien d'objets sont tirés dans la liste : « 1d1 » en donne un, « 0 » aucun."
	)
	_champ_tirages.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_tirages_de_tresor(texte)
	)
	ligne_tirages.add_child(_champ_tirages)

	_note_fiche = UiDEdition.texte_d_aide("")
	add_child(_note_fiche)

	_section_objets = VBoxContainer.new()
	_section_objets.add_theme_constant_override("separation", 4)
	add_child(_section_objets)
	add_child(UiDEdition.bouton(
		Traduction.texte("＋ Objet"), _choisir_un_objet,
		Traduction.texte("Choisir un objet du catalogue à ajouter aux trésors possibles.")
	))


# ==============================================================================
## LE BRANCHEMENT — ce que l'écran qui pose le bloc donne à lire et à écrire
# ==============================================================================

## `entrees` rend le `Array[Dictionary]` PAR RÉFÉRENCE ; `fiche_partagee` rend la `FicheTresor` citée (ou null).
func brancher(
	lire_or: Callable, ecrire_or: Callable,
	lire_chance: Callable, ecrire_chance: Callable,
	lire_tirages: Callable, ecrire_tirages: Callable,
	entrees: Callable, fiche_partagee: Callable
) -> void:
	_lire_or = lire_or
	_ecrire_or = ecrire_or
	_lire_chance = lire_chance
	_ecrire_chance = ecrire_chance
	_lire_tirages = lire_tirages
	_ecrire_tirages = ecrire_tirages
	_entrees = entrees
	_fiche_tresor = fiche_partagee
	_actif = true
	rafraichir()


## Plus de cible (aucune fiche posée, aucun étage) : le bloc se vide et ses gestes disent non.
func debrancher() -> void:
	_actif = false
	_en_rafraichissement = true
	UiDEdition.ecrire_texte(_champ_or, "")
	UiDEdition.ecrire_texte(_champ_tirages, "")
	_spin_chance.value = 0.0
	_note_fiche.text = ""
	for enfant in _section_objets.get_children():
		_section_objets.remove_child(enfant)
		enfant.queue_free()
	_en_rafraichissement = false


func est_actif() -> bool:
	return _actif


# ==============================================================================
## LES GESTES — les mêmes pour tous les trésors du jeu
# ==============================================================================

## L'or, en expression de dés ou en nombre. Vide = rien ; « 0 » ne compte pas comme un or déclaré.
func regler_goldvalue(formule: String) -> bool:
	if not _actif:
		return false
	var propre := formule.strip_edges()
	if propre == str(_lire_or.call()):
		return false
	_ecrire_or.call(propre)
	_signaler_modification()
	return true


## La chance, en pour cent, que les OBJETS de la table soient tirés (0 = jamais, 100 = toujours). L'or, lui,
## tombe de toute façon — c'est la règle de `Butin`.
func regler_chance_de_tresor(valeur: int) -> bool:
	if not _actif:
		return false
	var chance := clampi(valeur, 0, 100)
	if chance == int(_lire_chance.call()):
		return false
	_ecrire_chance.call(chance)
	_signaler_modification()
	return true


## Combien de tirages dans la table : une formule de dés (« 1d1 » = un seul, « 0 » aucun).
func regler_tirages_de_tresor(formule: String) -> bool:
	if not _actif:
		return false
	var propre := formule.strip_edges()
	if propre == str(_lire_tirages.call()):
		return false
	_ecrire_tirages.call(propre)
	_signaler_modification()
	return true


## Ajoute un objet possible à la table (poids 10, quantité « 1 »). Rend son rang, ou -1.
func ajouter_objet(fiche: FicheItem, poids: int = 10) -> int:
	if not _actif or fiche == null:
		return -1
	var table := _lire_entrees()
	table.append({"item": fiche, "poids": maxi(0, poids), "qte": "1"})
	_signaler_modification()
	rafraichir()
	return table.size() - 1


func retirer_objet(index: int) -> bool:
	if not _actif:
		return false
	var table := _lire_entrees()
	if index < 0 or index >= table.size():
		return false
	table.remove_at(index)
	_signaler_modification()
	rafraichir()
	return true


## Règle un champ d'un objet : « item » (une FicheItem), « poids » (0 = JAMAIS, la règle des butins),
## « qte » (une formule de dés, « 1 » par défaut), « toujours » (donné à chaque fois, sans tirage). Comme pour
## les rencontres, les vieilles clés « qté », « chance » et « weight » sont retirées quand on écrit la clé
## canonique ; « toujours » n'est écrite que si elle est vraie, pour garder les tables lisibles.
func regler_objet(index: int, cle: String, valeur: Variant) -> bool:
	if not _actif or not CLES_D_OBJET.has(cle):
		return false
	var table := _lire_entrees()
	if index < 0 or index >= table.size():
		return false
	var entree: Dictionary = table[index].duplicate()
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
			entree.erase(Traduction.texte("qté"))
		"toujours":
			if bool(valeur):
				entree["toujours"] = true
			else:
				entree.erase("toujours")
	if UiDEdition.memes_valeurs(entree, table[index]):
		return false
	table[index] = entree
	_signaler_modification()
	return true


## Ce qui produirait une table qui ne donne rien : une entrée sans objet (elle serait ignorée au tirage).
func problemes() -> Array[String]:
	var liste: Array[String] = []
	if not _actif:
		return liste
	var table := _lire_entrees()
	for i in range(table.size()):
		var entree: Variant = table[i]
		if not (entree is Dictionary):
			continue
		var item: Variant = (entree as Dictionary).get("item", null)
		if item == null or not (item is FicheItem):
			liste.append(
				Traduction.texte("⚠ Objet %d : aucune fiche d'objet choisie — il sera ignoré au tirage.") % (i + 1)
			)
	return liste


# ==============================================================================
## LA RELECTURE — les champs viennent de la cible, pas d'une copie
# ==============================================================================

## Relit les champs simples et la liste d'objets sur la cible. Un `LineEdit` ne se réécrit que s'il diffère,
## pour ne pas déplacer le curseur pendant la saisie.
func rafraichir() -> void:
	if not _actif:
		return
	_en_rafraichissement = true
	UiDEdition.ecrire_texte(_champ_or, str(_lire_or.call()))
	UiDEdition.ecrire_texte(_champ_tirages, str(_lire_tirages.call()))
	var chance := clampi(int(_lire_chance.call()), 0, 100)
	if int(_spin_chance.value) != chance:
		_spin_chance.value = float(chance)
	var partagee: Variant = _fiche_tresor.call()
	_note_fiche.text = (
		Traduction.texte("Table de trésor partagée citée : %s — elle commande tant qu'aucune table propre n'est écrite.")
		% (partagee as FicheTresor).get_nom()
	) if partagee is FicheTresor else ""
	_remplir_les_objets()
	_en_rafraichissement = false


func _remplir_les_objets() -> void:
	for enfant in _section_objets.get_children():
		_section_objets.remove_child(enfant)
		enfant.queue_free()
	if not _actif:
		return
	var table := _lire_entrees()
	if table.is_empty():
		_section_objets.add_child(UiDEdition.texte_d_aide(
			Traduction.texte("Aucun objet dans les trésors : seule une éventuelle table partagée ou l'or donnera "
			+ "quelque chose. « ＋ Objet » en ajoute un.")
		))
		return
	for i in range(table.size()):
		var entree: Dictionary = {}
		if table[i] is Dictionary:
			entree = table[i]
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
	bouton.tooltip_text = Traduction.texte("Choisir un autre objet du catalogue")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_choisir_un_objet.bind(index))
	ligne.add_child(bouton)

	ligne.add_child(UiDEdition.etiquette("poids"))
	var poids := UiDEdition.spin(0, 9999, Traduction.texte("Poids du tirage — 0 = jamais donné."))
	poids.custom_minimum_size = Vector2(80, 0)
	poids.value = float(int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))))
	poids.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "poids", int(valeur))
	)
	ligne.add_child(poids)

	ligne.add_child(UiDEdition.etiquette(Traduction.texte("qté")))
	var quantite := LineEdit.new()
	quantite.custom_minimum_size = Vector2(58, 0)
	quantite.text = str(entree.get("qte", entree.get(Traduction.texte("qté"), "1")))
	quantite.tooltip_text = Traduction.texte("Quantité donnée : une formule de dés (« 1 », « 1d3 »).")
	quantite.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "qte", texte)
	)
	ligne.add_child(quantite)

	var toujours := CheckBox.new()
	toujours.text = "Toujours"
	toujours.focus_mode = Control.FOCUS_NONE
	toujours.tooltip_text = Traduction.texte("Donné à chaque fois, sans tirage (la récompense fixe).")
	toujours.set_pressed_no_signal(bool(entree.get("toujours", false)))
	toujours.toggled.connect(func(actif: bool) -> void:
		if _en_rafraichissement:
			return
		regler_objet(index, "toujours", actif)
	)
	ligne.add_child(toujours)

	ligne.add_child(UiDEdition.bouton("✕", func() -> void: retirer_objet(index), Traduction.texte("Retirer cet objet")))
	return ligne


## Les entrées de la table, par RÉFÉRENCE (celle de la ressource ou de l'étage) : on les modifie sur place.
func _lire_entrees() -> Array[Dictionary]:
	if not _actif:
		return [] as Array[Dictionary]
	var lues: Variant = _entrees.call()
	if lues is Array[Dictionary]:
		return lues as Array[Dictionary]
	var vide: Array[Dictionary] = []
	return vide


func _choisir_un_objet(index: int) -> void:
	var chemins := CatalogueDeDonnees.fichiers([CatalogueObjets.DOSSIER])
	if chemins.is_empty():
		return
	ChoixDeRessource.ouvrir(
		self,
		Traduction.texte("Objet %d") % (index + 1),
		chemins,
		func(ressource: Resource) -> void:
			var fiche := ressource as FicheItem
			if fiche != null:
				regler_objet(index, "item", fiche)
				rafraichir()
	)


func _nom_de_l_objet(fiche: FicheItem) -> String:
	if fiche == null:
		return Traduction.texte("(choisir un objet)")
	var nom_lu: Variant = fiche.get("nom")
	if nom_lu != null and not str(nom_lu).strip_edges().is_empty():
		return str(nom_lu)
	return fiche.resource_path.get_file().get_basename()


func _signaler_modification() -> void:
	modifie.emit()
