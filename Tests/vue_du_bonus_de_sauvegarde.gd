extends Control

## ⭐⭐⭐⭐⭐ HARNAIS : LE BONUS DE SAUVEGARDE ET LA LISTE D'ÉTATS D'UNE RACE, TELS QUE L'ÉDITEUR DE DONNÉES LES MONTRE
## (25 déc. 2026 — demande de l'auteur : « Pour l'éditeur oui le but c'est de le rendre plus attractif et pratique pour
## l'édition (pour le moment j'utilise encore l'inspecteur plus rapide) »).
##
## ⚠️ CE QU'ON DOIT LIRE À L'ÉCRAN, de haut en bas :
##   1. `bonus_sauvegarde_contre` — des lignes « clé : valeur » : un menu de type par ligne, un montant où le NÉGATIF est
##      permis (« +2 contre le feu, -1 contre le froid »), le ✕ de retrait, et le bouton d'ajout d'une entrée. Avant, ce
##      champ disait « à régler dans l'inspecteur de Godot » ;
##   2. `statuts_immunises` — une liste d'états en CASES À COCHER, avec le CHAMP DE FILTRE au-dessus (elle passe
##      `MENU_LONG` mots). Avant, c'était « — » : un `PackedStringArray`, que le formulaire ne voyait pas.
##
## ⚠️⚠️ LA FICHE EST FABRIQUÉE EN MÉMOIRE à partir d'une COPIE d'une race du catalogue : aucune fiche du projet n'est
## ouverte, et RIEN n'est enregistré (ce harnais n'appelle jamais `enregistrer()`).
##
## ⚠️ Rien n'est recopié des données : les types viennent de `Statuts.get_vocabulaire_du_bonus_de_sauvegarde()` et les
## états de `Statuts.get_ids_des_fichiers()`.

const CHEMIN_D_UNE_RACE: String = "res://Resources/Races/d20_custom/nain_race.tres"
## Le rang, dans le vocabulaire des types, des mots que la vue montre : « feu », « froid », et le dernier (« tout »).
const RANGS_A_MONTRER: Array[int] = [3, 4, -1]
## LE CHAMP QUE LA VUE AMÈNE SOUS LES YEUX : les deux se regardent l'un après l'autre, jamais ensemble (la liste des états
## fait trente-quatre lignes, et les cases du bonus seraient hors de l'écran).
const CHAMP_A_CADRER: String = "bonus_sauvegarde_contre"
## De combien de pixels on remonte depuis CE CHAMP : de quoi voir son champ de filtre, qui est sa première ligne (il est
## plus haut que lui dans le bloc, donc `ensure_control_visible` ne le montrerait pas).
const MARGE_AU_DESSUS_DU_CHAMP: int = 4

var _la_ressource: DefinitionRace = null
var _defilement: ScrollContainer = null
var _formulaire: FormulaireDeRessource = null


func _ready() -> void:
	var modele := load(CHEMIN_D_UNE_RACE) as DefinitionRace
	if modele == null:
		push_error("Harnais : la race %s ne se charge pas" % CHEMIN_D_UNE_RACE)
		return
	_la_ressource = modele.duplicate(true) as DefinitionRace
	_remplir_la_fiche()
	_montrer()
	await get_tree().process_frame
	await get_tree().process_frame
	_compter_et_cadrer()


## LE TÉMOIN : trois entrées de bonus (dont un malus et « tout »), et deux immunités.
func _remplir_la_fiche() -> void:
	var vocabulaire := Statuts.get_vocabulaire_du_bonus_de_sauvegarde()
	var bonus := _la_ressource.bonus_sauvegarde_contre.duplicate()
	var montants: Array[int] = [2, -1, 1]
	for i in range(mini(RANGS_A_MONTRER.size(), vocabulaire.size())):
		bonus[vocabulaire[RANGS_A_MONTRER[i]]] = montants[i]
	_la_ressource.bonus_sauvegarde_contre = bonus
	var etats := Statuts.get_ids_des_fichiers()
	var immunises := PackedStringArray()
	for i in range(mini(2, etats.size())):
		immunises.append(str(etats[i]))
	_la_ressource.statuts_immunises = immunises


func _montrer() -> void:
	var colonne := VBoxContainer.new()
	colonne.set_anchors_preset(Control.PRESET_FULL_RECT)
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)

	var titre := Label.new()
	titre.text = "LE BONUS DE SAUVEGARDE (lignes clé : valeur) ET LES ÉTATS IMMUNISÉS (cases + filtre)"
	colonne.add_child(titre)

	_defilement = ScrollContainer.new()
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defilement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_child(_defilement)

	_formulaire = FormulaireDeRessource.new()
	_formulaire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement.add_child(_formulaire)
	_formulaire.poser(_la_ressource)
	# ⚠️ LES GROUPES SONT REPLIÉS À L'OUVERTURE : sans ce geste, les deux champs seraient construits mais invisibles.
	_formulaire.deplier_tout(true)


## CE QUE L'ÉCRAN A VRAIMENT MONTÉ, puis le cadrage sur le champ des bonus.
func _compter_et_cadrer() -> void:
	var bonus: Variant = _formulaire.controles().get("bonus_sauvegarde_contre", null)
	if not (bonus is VBoxContainer):
		print("⚠️ le champ « bonus_sauvegarde_contre » n'est pas monté en lignes")
		return
	var lignes := 0
	var menus := 0
	var montants := 0
	for ligne in (bonus as VBoxContainer).get_children():
		for champ in ligne.get_children():
			if champ is OptionButton:
				menus += 1
			elif champ is SpinBox:
				montants += 1
		if champ_du_type(ligne, "Button"):
			lignes += 1
	print("BONUS — %d ligne(s) : %d menu(x) de type, %d montant(s), pour %d entrée(s) de la fiche" % [
		lignes, menus, montants, _la_ressource.bonus_sauvegarde_contre.size(),
	])
	var immunites: Variant = _formulaire.controles().get("statuts_immunises", null)
	if immunites is VBoxContainer:
		var cases := 0
		var filtres := 0
		for enfant in (immunites as VBoxContainer).get_children():
			if enfant is CheckBox:
				cases += 1
			elif enfant is LineEdit:
				filtres += 1
		print("IMMUNITÉS — %d case(s), %d champ(s) de filtre" % [cases, filtres])
		for enfant in (immunites as VBoxContainer).get_children():
			if enfant is LineEdit:
				print("  le filtre dit : « %s »" % (enfant as LineEdit).placeholder_text)
	var a_cadrer: Variant = _formulaire.controles().get(CHAMP_A_CADRER, null)
	if a_cadrer is Control:
		# ⚠️ LE DÉCALAGE SE MESURE SUR L'ÉCRAN (`global_position`), jamais sur `position` : le champ est posé dans le
		# conteneur de SON groupe, alors que le défilement compte depuis le formulaire entier.
		var ecart := int((a_cadrer as Control).global_position.y - _formulaire.global_position.y)
		_defilement.scroll_vertical = maxi(0, ecart - MARGE_AU_DESSUS_DU_CHAMP)
	else:
		print("⚠️ rien à cadrer : le champ « %s » n'est pas monté" % CHAMP_A_CADRER)


## Un enfant direct du type demandé (pour compter les lignes sans se poser sur leur contenu).
func champ_du_type(noeud: Node, classe: String) -> bool:
	for enfant in noeud.get_children():
		if enfant.is_class(classe):
			return true
	return false
