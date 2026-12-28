class_name ChoixDeRessource
extends ConfirmationDialog

## ⭐ LA FENÊTRE DE CHOIX D'UNE RESSOURCE DU PROJET — un filtre, une liste de fichiers, et la Resource
## choisie rendue à l'appelant. Elle sert à l'éditeur de table (`EditeurDeTable` : un objet, une créature) et
## à l'éditeur de placeable (`EditeurDePlaceable` : un objet, une créature, un effet) — les deux la demandent
## par `ouvrir`.
##
## ⚠️ ON NE CHARGE PAS TOUS LES CANDIDATS : la liste est bâtie sur des CHEMINS (le dossier se balaie sans rien
## charger), et seule la fiche choisie est lue — 1 400 objets ne se chargent pas pour faire une liste.
##
## Chaque ligne porte le NOM du fichier puis le nom de son SOUS-DOSSIER entre crochets
## (« giant_rat  [d20_edited] ») : les 1 000 créatures partagent le même dossier de départ, c'est le
## sous-dossier qui dit laquelle est laquelle. Le filtre cherche dans le libellé ENTIER (nom et dossier).

## Le chemin choisi, déjà chargé en `Resource` (jamais null : un fichier illisible est ignoré).
signal ressource_choisie(ressource: Resource)


## Le libellé d'un candidat dans la liste : son nom de fichier, puis le nom du sous-dossier qui le CONTIENT
## entre crochets — « giant_rat  [d20_edited] ». Le sous-dossier est celui qui contient le fichier
## (`get_base_dir`), pas le dossier de départ du balayage.
static func libelle(chemin: String) -> String:
	var nom := chemin.get_file().get_basename()
	var sous_dossier := chemin.get_base_dir().get_file()
	if sous_dossier.is_empty():
		return nom
	return "%s  [%s]" % [nom, sous_dossier]


## Ouvre la fenêtre dans `parent` : elle s'y ajoute (`add_child`) et se libère elle-même après le choix ou
## l'annulation. `chemins` sont les fichiers proposés ; `au_choix` reçoit la `Resource` chargée.
static func ouvrir(
	parent: Node, titre: String, chemins: Array[String], au_choix: Callable
) -> ChoixDeRessource:
	if parent == null or chemins.is_empty():
		return null
	var fenetre := ChoixDeRessource.new()
	fenetre.title = titre
	fenetre.ok_button_text = Traduction.texte("Choisir")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(480, 480)
	colonne.add_theme_constant_override("separation", 6)
	colonne.add_child(UiDEdition.etiquette(
		Traduction.texte("%d fichier(s) — chaque ligne montre le nom et son sous-dossier ; tapez pour filtrer :")
		% chemins.size()
	))
	var filtre := LineEdit.new()
	filtre.placeholder_text = Traduction.texte("Filtrer par nom ou par dossier…")
	colonne.add_child(filtre)
	var liste := ItemList.new()
	liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	liste.custom_minimum_size = Vector2(0, 380)
	colonne.add_child(liste)
	fenetre.add_child(colonne)
	# ⚠️ L'état mutable d'une fermeture passe par un dictionnaire : GDScript capture les variables locales PAR
	# VALEUR — un `var choix := ""` modifié dans un rappel serait resté vide dans l'autre.
	var choix := {"chemin": ""}
	var remplir := func(texte: String) -> void:
		liste.clear()
		var cherche := texte.strip_edges().to_lower()
		for chemin in chemins:
			if not cherche.is_empty() and not ChoixDeRessource.libelle(chemin).to_lower().contains(cherche):
				continue
			liste.add_item(ChoixDeRessource.libelle(chemin))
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
		fenetre._livrer(chemin, au_choix)
	)
	fenetre.confirmed.connect(func() -> void:
		var chemin := str(choix["chemin"])
		fenetre.queue_free()
		fenetre._livrer(chemin, au_choix)
	)
	fenetre.canceled.connect(fenetre.queue_free)
	parent.add_child(fenetre)
	fenetre.popup_centered()
	return fenetre


## Charge le fichier choisi et le donne à l'appelant (un fichier disparu ou illisible ne donne rien).
func _livrer(chemin: String, au_choix: Callable) -> void:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return
	var charge := load(chemin) as Resource
	if charge != null:
		ressource_choisie.emit(charge)
		au_choix.call(charge)
