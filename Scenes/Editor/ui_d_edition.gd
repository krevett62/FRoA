class_name UiDEdition
extends RefCounted

## ⭐ LES PETITES MAINS COMMUNES AUX ÉDITEURS D'ÉCRAN — l'éditeur de table (`EditeurDeTable`), le bloc de
## trésor (`BlocDeTresor`) et l'éditeur de placeable (`EditeurDePlaceable`) bâtissent leurs interfaces en
## code, avec les mêmes étiquettes, les mêmes boutons, les mêmes curseurs et les mêmes couleurs.
##
## Une seule écriture, comme pour tout le reste : une règle d'aspect qui change (la couleur d'une aide, la
## taille d'un titre) se règle ici et les trois écrans suivent.
##
## ⚠️ Aucune règle du jeu ici : ce fichier ne fait que du décor.

const COULEUR_D_AIDE := Color(0.62, 0.65, 0.72)
const COULEUR_D_AVERTISSEMENT := Color(1.0, 0.72, 0.45)
const COULEUR_DE_TITRE := Color(0.85, 0.88, 1.0)


static func etiquette(texte: String) -> Label:
	var cree := Label.new()
	cree.text = texte
	return cree


static func titre_de_section(texte: String) -> Label:
	var cree := UiDEdition.etiquette(texte)
	cree.add_theme_font_size_override("font_size", 14)
	cree.add_theme_color_override("font_color", COULEUR_DE_TITRE)
	return cree


static func texte_d_aide(texte: String) -> Label:
	var cree := UiDEdition.etiquette(texte)
	cree.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cree.add_theme_font_size_override("font_size", 12)
	cree.add_theme_color_override("font_color", COULEUR_D_AIDE)
	return cree


static func bouton(texte: String, action: Callable, infobulle: String = "") -> Button:
	var cree := Button.new()
	cree.text = texte
	cree.focus_mode = Control.FOCUS_NONE
	cree.tooltip_text = infobulle
	cree.pressed.connect(action)
	return cree


static func spin(minimum: int, maximum: int, infobulle: String = "") -> SpinBox:
	var cree := SpinBox.new()
	cree.min_value = float(minimum)
	cree.max_value = float(maximum)
	cree.rounded = true
	cree.tooltip_text = infobulle
	return cree


## Poser le texte par code n'émet pas `text_changed` — mais on ne réécrit que s'il diffère, pour ne pas
## déplacer le curseur pendant la saisie.
static func ecrire_texte(champ: LineEdit, valeur: String) -> void:
	if champ != null and champ.text != valeur:
		champ.text = valeur


## Deux dictionnaires portent-ils exactement les mêmes valeurs ? Comparaison superficielle, clé par clé : les
## valeurs sont des fiches, des nombres ou du texte.
static func memes_valeurs(a: Dictionary, b: Variant) -> bool:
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


## Les distances de combat, lues sur l'énuméré du moteur : [{"valeur": int, "nom": String}].
## Rien n'est recopié : une distance ajoutée ou renommée suit toute seule.
static func distances_de_combat() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for nom in GameConstants.Distance.keys():
		liste.append({"valeur": int(GameConstants.Distance[nom]), "nom": str(nom).capitalize()})
	return liste


## Les bornes de l'énuméré des distances : `Vector2i(minimum, maximum)`.
static func bornes_des_distances() -> Vector2i:
	var distances := UiDEdition.distances_de_combat()
	if distances.is_empty():
		return Vector2i.ZERO
	var mini_valeur := 2147483647
	var maxi_valeur := -2147483648
	for distance in distances:
		mini_valeur = mini(mini_valeur, int(distance["valeur"]))
		maxi_valeur = maxi(maxi_valeur, int(distance["valeur"]))
	return Vector2i(mini_valeur, maxi_valeur)


## Un menu déroulant rempli des membres d'un énuméré (`GameConstants.Target`, `TypeSauvegarde`, `Abilities`…).
## Rend `[menu, rang_de_la_valeur]` : le menu est déjà sélectionné sur `valeur_courante` quand elle y est. Le
## rang `-1` veut dire « elle n'est pas dans l'énuméré » (l'appelant décide alors de ne rien sélectionner).
static func menu_d_enumere(enumere: Dictionary, valeur_courante: int, infobulle: String = "") -> Array:
	var menu := OptionButton.new()
	menu.focus_mode = Control.FOCUS_NONE
	menu.tooltip_text = infobulle
	var rang := -1
	for nom in enumere.keys():
		menu.add_item(str(nom), int(enumere[nom]))
		if int(enumere[nom]) == valeur_courante:
			rang = menu.item_count - 1
	if rang >= 0:
		menu.select(rang)
	return [menu, rang]
