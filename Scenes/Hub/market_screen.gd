extends Control

## Le marchand du hub : acheter ce qu'il propose, revendre ce que la guilde possède (butin des
## coffres compris).
##
## ⭐⭐⭐ IL VEND DEPUIS SON RAYON, pas depuis un catalogue : ce qu'il a, ce qu'on lui a revendu, ce
## qu'il peut payer et le moment de sa prochaine livraison vivent dans son ÉTAT (`Boutique`, tenu par
## `GameState.get_boutique`). C'est `Marche.get_boutiques` qui dit quelles boutiques a le LIEU — un
## lieu d'avant les boutiques en reçoit une fabriquée pour lui, en quantité illimitée.
##
## Aucun prix n'est décidé ici : tout vient de `Marche` (ses fonctions « …_chez », celles qui tiennent
## compte du marchand). Et comme partout ailleurs, les règles n'écrivent rien de l'or de la PARTIE —
## c'est cet écran qui débite ou encaisse `GameState.gold`, puis sauvegarde.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)

@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_or: Label = find_child("LabelOr", true, false)
@onready var label_boutique: Label = find_child("LabelBoutique", true, false)
@onready var liste_boutique: VBoxContainer = find_child("ListeBoutique", true, false)
@onready var label_bourse: Label = find_child("LabelBourse", true, false)
@onready var liste_bourse: VBoxContainer = find_child("ListeBourse", true, false)
@onready var label_message: Label = find_child("LabelMessage", true, false)
@onready var label_detail: RichTextLabel = find_child("LabelDetail", true, false)
@onready var btn_retour: Button = find_child("BtnRetour", true, false)

## ⭐ L'OBJET DONT ON LIT LA DESCRIPTION (panneau de droite) : on le choisit en cliquant son NOM,
## dans la vitrine ou dans la bourse. `null` = rien de choisi.
var item_selectionne: FicheItem = null
## ⭐ LA BOUTIQUE DU LIEU (sa DÉFINITION) : un lieu peut en avoir plusieurs, et celle que le joueur a
## choisie est gardée tant qu'elle existe. `null` = ce lieu n'a pas de marchand.
var boutique_choisie: FicheBoutique = null
## ⭐ SON ÉTAT : le rayon tel qu'il est maintenant, les occasions rachetées, sa bourse (voir Boutique).
## Pris UNE fois par rafraîchissement — c'est son ouverture qui fait passer le temps (le réassort).
var etat_boutique: Boutique = null


func _ready() -> void:
	if label_titre != null:
		label_titre.text = "Marchand"
		if GameState.site_actuel != null:
			label_titre.text = "Marchand de %s" % GameState.site_actuel.nom
	if btn_retour != null:
		btn_retour.pressed.connect(_on_retour_pressed)
	_rafraichir()


## ==============================================================================
## AFFICHAGE
## ==============================================================================

func _rafraichir() -> void:
	# ⭐ LA BOUTIQUE DU LIEU D'ABORD, et son ÉTAT UNE SEULE FOIS : c'est lui qui porte le rayon, les
	# occasions et la bourse — et c'est son ouverture qui fait passer le temps (le réassort, voir
	# GameState.get_boutique).
	_choisir_boutique()
	if label_or != null:
		label_or.text = _texte_de_l_or()
	_rafraichir_boutique()
	_rafraichir_bourse()
	_rafraichir_detail()
	_rafraichir_message_de_reassort()


## ==============================================================================
## LA BOUTIQUE DU LIEU, ET SON ÉTAT
## ==============================================================================

## Les boutiques du LIEU où l'on se trouve (voir Marche.get_boutiques). Un lieu qui n'en déclare
## aucune reçoit un ÉTAL : un point de vente au rayon vide, où l'on ne fait que vendre.
func _get_boutiques() -> Array[FicheBoutique]:
	return Marche.get_boutiques(GameState.site_actuel)


## Choisit la boutique et prend son ÉTAT. On garde celle qu'on avait tant qu'elle existe : changer de
## ville ne doit pas garder la boutique de l'autre, mais un rafraîchissement ne doit pas la perdre.
func _choisir_boutique() -> void:
	var choix := _get_boutiques()
	if boutique_choisie == null or not choix.has(boutique_choisie):
		boutique_choisie = choix[0] if not choix.is_empty() else null
	etat_boutique = GameState.get_boutique(boutique_choisie) if boutique_choisie != null else null


## ⭐ L'OR, DES DEUX CÔTÉS : le nôtre, et celui du marchand — sans quoi le joueur ne comprendrait pas
## pourquoi un marchand refuse de lui racheter quoi que ce soit (voir FicheBoutique.or_boutique).
func _texte_de_l_or() -> String:
	var texte: String = GameState.get_texte_bourse()
	if boutique_choisie == null or etat_boutique == null:
		return texte
	var bourse := "bourse illimitée" if etat_boutique.or_restant < 0 \
		else "%d po" % etat_boutique.or_restant
	return "%s    •    %s : %s" % [texte, boutique_choisie.nom, bourse]


## ⭐ LE CHOIX DE LA BOUTIQUE, quand le lieu en a plusieurs (un forgeron, un apothicaire). Avec une
## seule, il n'y a rien à choisir : son nom dans le titre suffit.
##
## ⚠️⚠️⚠️ LA RANGÉE SE REPLIE, ELLE S'ALIGNE (25 déc. 2026, retour de l'auteur : « la fenêtre du marchand
## n'est pas figée et déborde en dehors de l'écran »). Une `HBoxContainer` pose ses boutons SUR UNE SEULE
## LIGNE : sa largeur minimale est la SOMME des leurs. Mesuré à Cendregarde, quatre boutiques :
## « Marché de Cendregarde », « L'Épicerie de Cendregarde », « L'Apothicaire », « Le Bazar de
## Cendregarde » ⇒ **1085 px demandés** pour une colonne de 608. Et comme `ScrollBoutique` a son
## défilement horizontal DÉSACTIVÉ, ce minimum remonte toute la chaîne (`ColBoutique` 536 → 1121,
## la ligne des colonnes **2065 px** pour une largeur de conception de 1920) : l'écran débordait de
## **145 px** et sortait de la fenêtre, à gauche comme à droite.
##
## ⭐⭐⭐⭐ UNE `HFlowContainer` REPLIE AU LIEU D'ÉLARGIR : sa largeur minimale est celle de son PLUS LARGE
## bouton, pas de leur somme. Les boutons passent donc à la ligne quand la colonne est étroite (deux par
## ligne ici) et l'écran tient dans la largeur de conception, quelle que soit la longueur des noms de
## boutiques — ce que la scène ne peut pas garantir, les noms venant des données.
func _rafraichir_selecteur() -> void:
	var choix := _get_boutiques()
	if choix.size() < 2:
		return
	var rangee := HFlowContainer.new()
	rangee.name = "Boutiques"
	rangee.add_theme_constant_override("h_separation", 6)
	rangee.add_theme_constant_override("v_separation", 6)
	for index in range(choix.size()):
		var btn := Button.new()
		btn.name = "Boutique_%d" % index
		btn.text = choix[index].nom
		btn.toggle_mode = true
		btn.button_pressed = choix[index] == boutique_choisie
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_boutique_choisie.bind(choix[index]))
		rangee.add_child(btn)
	liste_boutique.add_child(rangee)


func _on_boutique_choisie(fiche: FicheBoutique) -> void:
	boutique_choisie = fiche
	# ⚠️ Le détail suit : un objet de l'autre vitrine n'a plus rien à faire là.
	item_selectionne = null
	_rafraichir()


## Ce qu'il en reste, à côté du prix : « · ×3 », « · ∞ » quand le rayon est illimité.
func _texte_de_quantite(quantite: int) -> String:
	if quantite < 0:
		return "   ·   ∞"
	return "   ·   ×%d" % quantite


## Rien en vitrine : deux cas très différents, et le joueur doit savoir lequel.
func _texte_de_vitrine_vide() -> String:
	if not boutique_choisie.a_du_stock_a_l_ouverture():
		return "Rien à vendre : %s n'a pas d'assortiment. On ne peut que lui vendre — il revendra ce qu'on lui cède." % boutique_choisie.nom
	return "Rien en rayon pour l'instant : %s a tout vendu. Reviens après sa prochaine livraison." % boutique_choisie.nom


## ⭐ LA NOUVELLE DU RÉASSORT : la seule chose qu'un rayon neuf doit dire, sinon le joueur croit que
## la boutique a toujours été ainsi. On la dit UNE fois — c'est l'écran qui la vide après l'avoir dite.
func _rafraichir_message_de_reassort() -> void:
	if GameState.reassorts_recents.is_empty():
		return
	_ecrire_message(" ".join(GameState.reassorts_recents), true)
	GameState.reassorts_recents.clear()


func _rafraichir_boutique() -> void:
	if liste_boutique == null:
		return

	_vider(liste_boutique)
	if boutique_choisie == null:
		if label_boutique != null:
			label_boutique.text = "Marchandises"
		_ajouter_vide(liste_boutique, "Ce lieu n'a pas de marchand : on ne peut rien y acheter.")
		return

	_rafraichir_selecteur()
	var lignes: Array[Dictionary] = etat_boutique.lignes(boutique_choisie) if etat_boutique != null \
		else [] as Array[Dictionary]

	if label_boutique != null:
		# ⚠️ Le NOM DE LA BOUTIQUE seul : le lieu est déjà dans le titre de l'écran (« Marchand de
		# Cendregarde »), et « Marchandises de Marchandises » est ce que cela donnait pour le marchand
		# de secours d'une ville d'avant les boutiques.
		label_boutique.text = "%s (%d)" % [boutique_choisie.nom, lignes.size()]

	# ⭐⭐⭐ LES RESSOURCES SONT VENDUES PAR TOUS LES MARCHANDS (demande de l'auteur) : elles passent EN TÊTE
	# de la vitrine — un marchand en a toujours, même quand ses rayons sont vides — puis viennent les objets.
	_ajouter_les_ressources(liste_boutique)

	if lignes.is_empty():
		_ajouter_vide(liste_boutique, _texte_de_vitrine_vide())
		return

	# ⭐ CHAQUE LIGNE DIT CE QU'IL EN RESTE : c'est ce qui a changé avec les rayons. Une marchandise
	# épuisée reste visible (tant que la boutique ne la retire pas), son bouton éteint.
	for index in range(lignes.size()):
		var item: FicheItem = lignes[index]["item"]
		var quantite := int(lignes[index]["quantite"])
		var cout := Marche.prix_achat_chez(boutique_choisie, item)
		var achetable := quantite != 0 and cout > 0 and GameState.gold >= cout
		var explication := ""
		if quantite == 0:
			explication = "%s n'en a plus en rayon." % boutique_choisie.nom
		elif cout <= 0:
			explication = "%s n'est pas à vendre." % item.get_nom_affiche()
		elif GameState.gold < cout:
			explication = "Il manque %d po." % (cout - GameState.gold)
		liste_boutique.add_child(_creer_ligne_objet(
			item,
			"%d po%s" % [cout, _texte_de_quantite(quantite)],
			"Acheter",
			"Acheter_%d" % index,
			_on_acheter_pressed.bind(item),
			not achetable,
			explication))

## ⭐⭐⭐ LES RESSOURCES, EN TÊTE DE VITRINE (demande de l'auteur : « les ressources seront vendues par tous
## les marchands »). Ce ne sont pas des objets mais des QUANTITÉS : elles ont donc leurs propres rangées,
## au prix des constantes (GameConstants.RESSOURCES) — et sans stock : un marchand en a toujours.
func _ajouter_les_ressources(cible: Container) -> void:
	var titre := Label.new()
	titre.text = "── Ressources (vendues par tous les marchands) ──"
	titre.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	cible.add_child(titre)
	for cle in GameConstants.RESSOURCES:
		cible.add_child(_creer_ligne_ressource(cle))


## Une rangée de ressource : son nom, son prix, et le bouton qui l'achète. Le prix vient des constantes,
## et rien n'est décidé ici.
func _creer_ligne_ressource(cle: String) -> Control:
	var donnees: Dictionary = GameConstants.RESSOURCES[cle]
	var prix := int(donnees["prix"])
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)
	var nom := Label.new()
	nom.text = "%s — %d po" % [donnees["nom"], prix]
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(nom)
	var bouton := Button.new()
	bouton.name = "AcheterRessource_%s" % cle
	bouton.text = "Acheter"
	bouton.disabled = GameState.gold < prix
	bouton.tooltip_text = "" if GameState.gold >= prix else "Il manque %d po." % (prix - GameState.gold)
	bouton.pressed.connect(_on_acheter_ressource.bind(cle, prix))
	ligne.add_child(bouton)
	return ligne


## Acheter une ressource : l'or sort de la bourse, la quantité entre en réserve. ⚠️ Les ressources ne se
## REVENDENT pas (elles ne sont pas dans la bourse d'objets) : le marchand les vend, un point c'est tout.
func _on_acheter_ressource(cle: String, prix: int) -> void:
	if GameState.gold < prix:
		_ecrire_message("Il manque %d po." % (prix - GameState.gold), false)
		return
	GameState.gold -= prix
	GameState.ajouter_ressource(cle, 1)
	_rafraichir()
	_ecrire_message("%s : %d en réserve pour %d po." % [
		GameConstants.RESSOURCES[cle]["nom"], GameState.get_ressource(cle), prix
	], true)


func _rafraichir_bourse() -> void:
	if liste_bourse == null:
		return

	_vider(liste_bourse)
	var inventaire: Array[FicheItem] = []
	for item in GameState.inventaire_guilde:
		if item != null:
			inventaire.append(item)

	if label_bourse != null:
		label_bourse.text = "Votre bourse (%d)" % GameState.inventaire_guilde.size()

	if inventaire.is_empty():
		_ajouter_vide(liste_bourse, "Rien dans la bourse. Le butin des coffres arrive ici.")
		return

	# ⭐ LA BOURSE MONTRE TOUT, ET DIT POURQUOI. Un objet invendable — la dotation d'une classe, un
	# objet de quête — reste VISIBLE, son bouton désactivé et la raison dans l'info-bulle : avant, il
	# disparaissait de la liste, et le joueur ne pouvait plus rien en faire ni savoir qu'il l'avait.
	# Le seul chemin de sortie d'une pièce invendable est « Jeter », que l'objet peut refuser (quête).
	#
	# ⭐⭐ ET LE PRIX EST CELUI DU MARCHAND (Marche.prix_vente_chez, son taux de rachat), pas celui du
	# marchand anonyme : avec un vrai marchand, la même épée ne vaut pas la même chose partout. Son
	# bouton s'éteint aussi quand SA bourse ne suffit pas — il n'y a pas de vente à crédit.
	for index in range(inventaire.size()):
		var item: FicheItem = inventaire[index]
		var gain := Marche.prix_vente_chez(boutique_choisie, item)
		var rachete := boutique_choisie == null or boutique_choisie.rachete
		# ⭐ ET ELLE RACHÈTE PAR TYPE D'OBJET : c'est une règle de SA définition, pas une opinion de
		# l'écran — exactement la question que lui pose Boutique.vendre (voir achete_le_type).
		var accepte := boutique_choisie == null or boutique_choisie.achete_le_type(item.type)
		var vendable := Marche.peut_vendre(item) and rachete and accepte
		var paie := etat_boutique == null or etat_boutique.a_de_l_or(gain)
		var explication := ""
		if not rachete:
			explication = "%s ne rachète rien." % boutique_choisie.nom
		elif not Marche.peut_vendre(item):
			explication = "Ce marchand ne reprend pas cet objet."
		elif not accepte:
			explication = "%s ne rachète pas ce genre d'objet (%s)." % [
				boutique_choisie.nom, GameConstants.get_nom_type_item(item.type)
			]
		elif not paie:
			explication = "%s n'a plus de quoi payer %s (%d po)." % [
				boutique_choisie.nom, item.get_nom_affiche(), gain,
			]
		var ligne := _creer_ligne_objet(
			item,
			"repris %d po" % gain if vendable else "hors commerce",
			"Vendre",
			"Vendre_%d" % index,
			_on_vendre_pressed.bind(item),
			not (vendable and paie),
			explication)
		ligne.add_child(_creer_bouton_jeter(item, index))
		liste_bourse.add_child(ligne)


## ==============================================================================
## LA LIGNE D'UN OBJET, ET LE DÉTAIL QU'ELLE OUVRE
## ==============================================================================
## ⭐ LE NOM EST UN BOUTON : le cliquer remplit le panneau de détail (c'est ce qui manquait — on
## ne pouvait rien savoir d'un objet avant de l'acheter). L'action est à côté, et les deux lignes
## du marchand (vitrine et bourse) se construisent ici, une fois.

func _creer_ligne_objet(item: FicheItem, libelle_prix: String, action: String, nom_du_bouton: String,
		rappel: Callable, desactive: bool = false, explication: String = "") -> HBoxContainer:
	var ligne := HBoxContainer.new()

	var bouton_nom := Button.new()
	bouton_nom.name = "Objet"
	bouton_nom.text = "%s — %s" % [item.get_nom_affiche(), libelle_prix]
	if item == item_selectionne:
		bouton_nom.text = "▶ " + bouton_nom.text
	bouton_nom.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton_nom.focus_mode = Control.FOCUS_NONE
	bouton_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Le nom entier ET la description dans l'info-bulle : la même que le panneau de droite.
	bouton_nom.tooltip_text = DescriptionObjet.get_texte(item)
	bouton_nom.pressed.connect(_selectionner.bind(item))
	ligne.add_child(bouton_nom)

	var btn := Button.new()
	btn.name = nom_du_bouton
	btn.text = action
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = desactive
	if not explication.is_empty():
		btn.tooltip_text = explication
	btn.pressed.connect(rappel)
	ligne.add_child(btn)

	return ligne


## ⭐ LE BOUTON « JETER » : la sortie de secours d'une pièce invendable. Il n'est désactivé que pour
## ce que l'OBJET refuse (un objet de quête) — la règle est chez lui, pas ici (voir
## FicheItem.peut_etre_jete), et l'info-bulle dit pourquoi.
func _creer_bouton_jeter(item: FicheItem, index: int) -> Button:
	var btn := Button.new()
	btn.name = "Jeter_%d" % index
	btn.text = "Jeter"
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not item.peut_etre_jete()
	if btn.disabled:
		btn.tooltip_text = item.raison_de_ne_pas_etre_jete()
	btn.pressed.connect(_on_jeter_pressed.bind(item))
	return btn


func _selectionner(item: FicheItem) -> void:
	item_selectionne = item
	_rafraichir_boutique()
	_rafraichir_bourse()
	_rafraichir_detail()


## ⭐ LE TEXTE VIENT DE `DescriptionObjet` : c'est EXACTEMENT celui de la fiche de personnage. Ici,
## personne n'est en cause (ni équipement, ni comparaison) : on décrit l'objet, rien de plus.
func _rafraichir_detail() -> void:
	if label_detail == null:
		return
	if item_selectionne == null:
		label_detail.text = "[color=#%s]Clique sur le nom d'un objet — en vitrine ou dans ta bourse — pour lire sa description.[/color]" % DescriptionObjet.COULEUR_INFOS.to_html(false)
		return
	label_detail.text = DescriptionObjet.get_texte(item_selectionne)


func _vider(conteneur: VBoxContainer) -> void:
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()


func _ajouter_vide(conteneur: VBoxContainer, message: String) -> void:
	var label := Label.new()
	label.text = message
	label.modulate = COULEUR_INFO
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(500, 0)
	conteneur.add_child(label)


## ==============================================================================
## TRANSACTIONS
## ==============================================================================

func _on_acheter_pressed(modele: FicheItem) -> void:
	if etat_boutique == null:
		_ecrire_message("Il n'y a pas de marchand ici.", false)
		return
	# ⭐ C'EST LA BOUTIQUE QUI VEND : elle seule connaît son rayon (et elle encaisse au passage).
	var resultat := etat_boutique.acheter(boutique_choisie, modele, GameState.gold)
	if not resultat.succes:
		_ecrire_message(str(resultat.message), false)
		_rafraichir()
		return

	GameState.gold = maxi(0, GameState.gold - int(resultat.cout))
	# ⭐ On sélectionne ce qu'on vient d'acheter : la question suivante est toujours « bon, il fait
	# quoi ? » — la réponse est déjà à droite. C'est la COPIE que le rayon nous a cédée.
	var achete: FicheItem = resultat.item
	item_selectionne = achete
	GameState.ajouter_item_guilde(achete)
	GameState.sauvegarder_partie()

	_ecrire_message(str(resultat.message), true)
	_rafraichir()


func _on_vendre_pressed(item: FicheItem) -> void:
	if etat_boutique == null:
		_ecrire_message("Il n'y a pas de marchand ici.", false)
		return
	# ⭐ Elle PAIE avec SA bourse, et garde l'objet en mémoire : ce qu'on lui vend rejoint son rayon
	# si elle remet en rayon (voir Boutique.vendre et FicheBoutique.remet_en_rayon).
	var resultat := etat_boutique.vendre(boutique_choisie, item)
	if not resultat.succes:
		_ecrire_message(str(resultat.message), false)
		# ⚠️ Le refus peut venir de sa bourse : on réaffiche pour que le joueur la voie telle qu'elle est.
		_rafraichir()
		return

	GameState.retirer_item_guilde(item)
	GameState.gold += int(resultat.gain)
	GameState.sauvegarder_partie()

	# L'objet vendu n'est plus là : on ne décrit plus rien.
	if item_selectionne == item:
		item_selectionne = null

	_ecrire_message(str(resultat.message), true)
	_rafraichir()


## ⭐ JETER : l'objet quitte la bourse, définitivement. Aucun or ne rentre — c'est justement ce qui
## en fait la sortie d'une pièce invendable (la dotation d'une classe). L'objet de quête, lui, est
## refusé : la règle vit sur l'objet, cet écran ne fait que la présenter.
func _on_jeter_pressed(item: FicheItem) -> void:
	if not item.peut_etre_jete():
		_ecrire_message(item.raison_de_ne_pas_etre_jete(), false)
		return

	GameState.retirer_item_guilde(item)
	GameState.sauvegarder_partie()

	if item_selectionne == item:
		item_selectionne = null

	_ecrire_message("%s jeté." % item.get_nom_affiche(), true)
	_rafraichir()


func _on_retour_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
