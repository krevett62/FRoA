extends Control
## ==============================================================================
## MISE AU POINT DES COMBATS
## ==============================================================================
##
## Écran de DÉVELOPPEMENT : hors du parcours de jeu. Il n'écrit rien dans la partie en cours
## (voir _mettre_de_cote / _restituer) et sert à deux choses :
##   - ESSAYER une ressource à peine écrite (un monstre, une capacité, une arme) sans monter un
##     donjon ni une sauvegarde ;
##   - ÉQUILIBRER : « ce groupe-là, contre mon équipe, ça donne quoi ? ».
##
## LES DEUX SYSTÈMES. Le choix des règles bascule GameConstants.SYSTEME_DE_REGLES le temps de
## l'essai (c'est une `static var` : rien d'autre ne l'écrit, et un redémarrage remet la valeur du
## projet). Comme les deux systèmes ne se mélangent jamais, la liste des monstres se limite au
## SYSTÈME QUE LE CHEMIN DE LA FICHE NOMME (« d20 », « d100 ») : tout `Resources/Monsters` est
## parcouru, sous-dossiers compris, et un dossier de travail comme `d20_wizardry` compte comme un
## autre. Charger une rencontre du classeur bascule toute seule sur le sien.
##
## ⭐ TOUS LES SOUS-DOSSIERS COMPTENT, des deux côtés : les monstres, les personnages ET les
## rencontres sont cherchés récursivement (voir _fichiers). L'indication entre parenthèses d'une
## entrée est son dossier IMMÉDIAT — c'est ce qui distingue deux fiches homonymes.
##
## UNE RENCONTRE GARNIT LES CINQ SLOTS. Une rencontre porte déjà ses créatures, leurs quantités et
## leur distance : c'est l'unité naturelle d'équilibrage, et le chemin le plus court.
##
## Le combat se joue SANS attaque surprise (un essai doit être reproductible) et la fuite reste
## possible. À la fin, on revient ici : les essais s'enchaînent.
##
## ⚠️ Un essai ne doit JAMAIS s'enregistrer dans la partie : le combat de victoire sauvegarde tout
## seul (voir combat.gd), on neutralise donc la cible le temps de l'essai (voir _mettre_de_cote).

const DOSSIER_JOUEURS := "res://Resources/Characters"
const DOSSIER_MONSTRES := "res://Resources/Monsters"
const DOSSIER_RENCONTRES := "res://Resources/Encounters"
const NB_JOUEURS: int = 6
const NB_MONSTRES: int = 5
const AUCUN := "— aucun —"

## Ce que l'essai met de côté (et rend au retour) : la partie en cours ne doit pas bouger.
static var _slot_mis_de_cote: Variant = null
static var _equipe_mise_de_cote: PartyData = null
static var _equipe_d_essai: PartyData = null
## Le système de règles de la PARTIE, lui aussi mis de côté : le sélecteur de l'arène l'écrit pour
## ses essais (voir _sur_systeme_change), et la partie ne doit pas en sortir changée.
static var _systeme_mis_de_cote: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES
## ⭐ UN ESSAI EST EN COURS : la partie est mise de côté, et c'est _restituer — au RETOUR du combat
## — qui la lui rendra. C'est le SEUL témoin qui distingue « on quitte l'arène pour le hub » (il
## faut rendre son système à la partie) de « on part lancer l'essai » (il faut le lui laisser).
##
## ⚠️ Ne JAMAIS prendre « l'équipe mise de côté n'est pas nulle » pour ce témoin : une partie SANS
## équipe active — on ouvre l'arène depuis le menu, sans avoir chargé de partie — met justement
## `null` de côté, et _exit_tree croirait alors qu'aucun essai n'est lancé : il rendrait son système
## à la partie au moment même du changement de scène, et le combat s'ouvrirait en d20 quel que soit
## le mode choisi.
static var _essai_en_cours: bool = false
## ⭐ CE QUE L'ARÈNE SE RAPPELLE d'un passage à l'autre (voir la section 7) : le système, la
## rencontre, et pour chaque emplacement sa fiche, sa quantité, sa distance et son niveau. Un essai se
## juge souvent en le rejouant avec UNE chose changée ; tout resélectionner à la main coûtait plus
## cher que l'essai lui-même. Comme le reste de ce bloc, ce n'est PAS de la partie.
static var _memoire: Dictionary = {}

var _choix_systeme: OptionButton
## ⭐⭐⭐ LA CASE DU MODE TACTIQUE (16 déc. 2026, demande de l'auteur : « une case à cocher mode tactique sur l'écran
## de combat debug comme ça je peux passer d'un mode à l'autre sans quitter et éditer ma config à chaque fois »).
##
## ⚠️⚠️ ELLE N'ÉCRIT AUCUN FICHIER : elle pose le drapeau sur la CONFIGURATION ACTIVE, en mémoire, le temps de
## l'essai — c'est `GameState.lancer_combat` qui lit `ConfigurationPartie.ecran_de_combat()`. Et elle est RENDUE en
## quittant l'arène (voir `_mettre_de_cote` / `_restituer`) : sans ça, un essai sur le plateau laisserait la partie
## du joueur en tactique, ce qui est exactement le genre de surprise qu'on ne veut pas.
var _case_plateau: CheckBox
## Le drapeau de la configuration tel qu'il était AVANT l'essai : c'est lui qu'on rend.
var _plateau_mis_de_cote: bool = false
var _choix_table: OptionButton
var _choix_entree: OptionButton
var _choix_joueur: Array[OptionButton] = []
var _choix_monstre: Array[OptionButton] = []
var _quantites: Array[SpinBox] = []
var _distances: Array[OptionButton] = []
## Le NIVEAU auquel l'arène fait monter chaque combattant (voir _selecteur_de_niveau) : un héros
## comme un monstre, ce qui permet de regarder la variante « niveau 12 » du même profil.
var _niveaux_joueur: Array[SpinBox] = []
var _niveaux_monstre: Array[SpinBox] = []
var _message: Label
var _tables: Array[TableDonjon] = []
## ⭐ LES MODÈLES PRÉPARÉS, par emplacement (« j0 »…« j5 » pour l'équipe, « m0 »…« m4 » pour les
## monstres) : la COPIE d'une fiche que l'ATELIER règle — équipement, sac, capacités, dissimulation —
## et que l'essai engage ensuite. Voir _fiche_preparee : un modèle se rebâtit tout seul quand sa
## ligne change de fiche ou de niveau, et il vit dans la MÉMOIRE de l'arène (comme les autres choix).
var _prepares: Dictionary = {}


## La fiche de personnage, la même que celle du donjon et du combat (lecture seule ici).
var popup_fiche_perso: PopupFichePerso = null

## L'ATELIER : il règle la fiche d'un emplacement — objets par emplacement, sac, capacités avec leur
## coût et leurs usages, dissimulation — sans jamais écrire un fichier (voir EditeurCombattant).
## Un seul écran pour les dix emplacements : il suit la fiche qu'on lui donne.
var atelier: EditeurCombattant = null


func _ready() -> void:
	# ⭐ ON REVIENT D'UN ESSAI (le combat nous renvoie ici) : la partie retrouve ce que l'essai lui
	# avait emprunté, puis l'écran se rebâtit tout seul — le sélecteur suit alors le système rendu à
	# la partie (voir _remplir_systemes). C'est _essai_en_cours qui le dit, jamais l'équipe mise de
	# côté, qui peut être nulle sans qu'aucun essai n'ait été lancé.
	if _essai_en_cours:
		_restituer()
	else:
		# On ENTRE dans l'arène : on met le système de la partie de côté avant que le sélecteur
		# (ou le lancement) ne l'écrive. C'est le seul moment où il est encore intact.
		_systeme_mis_de_cote = GameState.systeme_de_regles
		_configuration_mise_de_cote = ConfigurationPartie.active
	_construire_interface()
	_remplir_systemes()
	# ⭐⭐⭐ LA CONFIGURATION S'APPLIQUE AVANT QUE LES LISTES NE SE GARNISSENT (15 déc. 2026). La liste des
	# joueurs lit le roster de la configuration ACTIVE : garnie avant, elle lit encore celle de la partie.
	_appliquer_la_configuration_choisie()
	_remplir_joueurs()
	_remplir_tables()
	_remplir_monstres()
	# ⭐⭐⭐ LA REPRISE VIENT EN DERNIER, ET C'EST ELLE QUI COMMANDE : elle repose les choix de l'auteur sur
	# des listes DÉJÀ GARNIES. ⚠️⚠️ Ne rien regarnir après elle : `_remplir_*` VIDE sa liste avant de la
	# remplir, donc un appel tardif efface ce que la reprise vient de reposer — c'est exactement le bug du
	# 15 déc. 2026 (« mes choix précédents ne reviennent pas »), causé par un `_remplir_joueurs()` déplacé
	# après cette ligne.
	if restaurer_les_choix():
		_message.text = "Vos choix du dernier essai sont repris — changez ce que vous voulez, puis lancez."
	else:
		_message.text = "Choisissez les deux camps, puis lancez : le combat s'ouvre et vous reviendrez ici."
	# ⭐ Et la configuration FINALE, celle que la reprise a pu changer : c'est elle qui décide dans quel
	# système l'arène lit ses fiches (voir _ecrire_le_systeme_de_l_ecran).
	_ecrire_le_systeme_de_l_ecran()


## ==============================================================================
## 1. L'INTERFACE
## ==============================================================================

func _exit_tree() -> void:
	# ⭐ On retient les choix de l'essai en cours avant de quitter l'écran : c'est par ici que passent
	# les deux sorties (partir LANCER un essai, ou rentrer au hub), et au retour du combat l'arène
	# repartira de là (voir restaurer_les_choix).
	memoriser_les_choix()
	# On quitte l'arène pour de bon (retour au hub) : on rend son système à la partie. SAUF quand on
	# part LANCER un essai — _essai_en_cours dit lequel des deux, et c'est _restituer, au retour du
	# combat, qui rendra le sien à la partie.
	if not _essai_en_cours:
		GameState.systeme_de_regles = _systeme_mis_de_cote
		# ⭐⭐⭐ ET LA CONFIGURATION AVEC : l'arène applique celle qu'elle teste (`appliquer`), donc elle
		# doit rendre la sienne à la partie. Sans cette ligne, un essai d100 resterait collé à la partie.
		ConfigurationPartie.active = _configuration_mise_de_cote


func _construire_interface() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var fond := ColorRect.new()
	fond.color = Color(0.07, 0.07, 0.10)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 14)
	add_child(marge)

	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 28)
	marge.add_child(colonnes)

	# ⭐⭐ LA COLONNE DE GAUCHE EST RESSERRÉE (16 déc. 2026, demande de l'auteur) : elle poussait celle des monstres
	# hors de la fenêtre. ⚠️⚠️ C'ÉTAIT VRAI MÊME AVANT que les listes ne changent de largeur : une colonne coûte la
	# SOMME de ses contrôles (numéro + liste + Fiche + Préparer + niveau), et 470 était donc un minimum théorique que
	# le contenu dépassait largement. Les largeurs sont maintenant des largeurs (voir _liste) et ce minimum les suit.
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(600, 0)
	gauche.add_theme_constant_override("separation", 4)
	colonnes.add_child(gauche)

	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 4)
	colonnes.add_child(droite)

	_titre(gauche, "CONFIGURATION (système, classes, races, roster, monstres)")
	_choix_systeme = _liste(gauche, 250.0)

	# ⭐⭐⭐ LA CASE DU MODE TACTIQUE (16 déc. 2026, demande de l'auteur) : passer d'un écran de combat à l'autre
	# sans quitter l'arène et sans éditer une configuration entre deux essais.
	# ⚠️ Elle vaut pour L'ESSAI, pas pour la partie : le drapeau est posé sur la configuration ACTIVE, en mémoire,
	# et rendu en quittant l'arène (voir `_mettre_de_cote` / `_restituer`).
	_case_plateau = CheckBox.new()
	# ⚠️⚠️ ÉTIQUETTE COURTE, INFOBULLE D'UNE SEULE LIGNE (17 déc. 2026, retour de l'auteur : « quand on clique sur
	# tactique le texte se décale au dessous de la case à cocher »). L'étiquette d'origine faisait 58 caractères et
	# l'infobulle quatre lignes : celle-ci s'ouvrait juste sous la case et recouvrait la ligne « RENCONTRE » — c'est
	# ce texte-là qu'on voyait descendre sous la coche. Les deux sont maintenant courts, et une étiquette courte ne
	# peut plus glisser sous sa propre coche, quelle que soit la largeur de la fenêtre.
	_case_plateau.text = "Mode tactique (prochain combat)"
	# ⚠️⚠️ LE LIBELLÉ EST ANCRÉ À GAUCHE, ET C'EST LA VRAIE CAUSE DU BUG (17 déc. 2026, retour de l'auteur : « le
	# texte bouge au dessus de la case à cocher quand le curseur de la souris passe sur le bouton »). Mesuré à
	# l'écran : la coche est dessinée à la marge du style, mais le LIBELLÉ, lui, se centrait dans le bouton — les deux
	# se recouvraient donc de quelques pixels (la coche par-dessus le « M » de « Mode »), et le décalage changeait
	# avec la longueur du texte et l'état du bouton. Le texte du bouton suit maintenant l'ancrage de la coche.
	_case_plateau.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# ⚠️ ET UN ÉCART FRANC ENTRE LA COCHE ET LE TEXTE : l'écart par défaut du thème (quelques pixels) collait presque
	# le libellé à la case. Un peu d'air, et la ligne se lit.
	_case_plateau.add_theme_constant_override("h_separation", 12)
	# ⚠️⚠️ ET LA CASE SE RÉDUIT À SON CONTENU (17 déc. 2026, la vraie correction) : dans une colonne, un bouton
	# occupe TOUTE la largeur qu'on lui donne, et la coche comme le libellé se placent dans ce grand cadre — la
	# coche à la marge, le libellé selon son ancrage, d'où le recouvrement de quelques pixels que l'auteur a
	# photographié (« le texte bouge au dessus de la case à cocher »). En la faisant tenir à son contenu
	# (`SIZE_SHRINK_BEGIN`), les deux se suivent sans jeu : la coche, puis son texte.
	_case_plateau.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_case_plateau.custom_minimum_size = Vector2(0, 32)
	gauche.add_child(_case_plateau)
	# ⚠️⚠️ AUCUNE INFOBULLE, ET LES MARGES DE CONTENU DE TOUS LES ÉTATS ÉPINGLÉES SUR CELLES DU STYLE NORMAL
	# (17 déc. 2026, retour de l'auteur : « le texte bouge au dessus de la case à cocher quand le curseur de la
	# souris passe sur le bouton… si la case n'est pas cochée pas de problème »).
	# ⚠️⚠️⚠️ LA VRAIE CAUSE, MESURÉE (17 déc. 2026) : une `CheckBox` porte DEUX styles de plus que les autres boutons,
	# et ce sont eux qui ont des marges de contenu de **4 px** là où le style normal du projet en donne **30/12**
	# (relevé à l'écran dans les quatre états, marges gauches lues sur place) :
	#   • `hover_pressed`  -> 4/4  ⚠️ c'est LUI : il s'applique quand le bouton est appuyé ET survolé, et une case
	#     cochée EST « appuyée » — le défaut n'apparaissait donc QUE cochée, et SEULEMENT la souris sur le bouton,
	#     exactement les deux conditions de l'auteur : « ça arrive dès que je coche la case + la souris est au-dessus
	#     du bouton. Si la case n'est pas cochée pas de problème » ;
	#   • `hover_checked`  -> 4/4  ⚠️ le même état sous son autre nom, selon la version.
	# Godot prend les marges du style de l'état COURANT : coche et libellé se décalaient alors de 26 px vers la
	# gauche et de 8 px vers le haut, et la coche venait mordre la première lettre du texte.
	# On impose donc à TOUS les états les marges du style normal — les deux états « survolé + appuyé » compris : la
	# ligne ne bouge plus d'un pixel, cochée ou non, survolée ou non.
	# ⚠️ APRÈS `add_child` : avant, le nœud n'est pas encore dans l'arbre et le thème du projet ne le coiffe pas
	# encore — on épinglerait alors les marges du thème par défaut.
	var marges: StyleBox = _case_plateau.get_theme_stylebox("normal")
	if marges != null:
		for etat in [
			"hover", "pressed", "hover_pressed", "hover_checked", "focus", "disabled",
			"checked", "checked_disabled",
		]:
			var style := (_case_plateau.get_theme_stylebox(etat) as StyleBox).duplicate() as StyleBox
			if style == null:
				continue
			style.content_margin_left = marges.content_margin_left
			style.content_margin_top = marges.content_margin_top
			style.content_margin_right = marges.content_margin_right
			style.content_margin_bottom = marges.content_margin_bottom
			_case_plateau.add_theme_stylebox_override(etat, style)

	_titre(gauche, "RENCONTRE (garnit les cinq emplacements d'un coup)")
	var ligne_rencontre := HBoxContainer.new()
	ligne_rencontre.add_theme_constant_override("separation", 6)
	gauche.add_child(ligne_rencontre)
	_choix_table = _liste(ligne_rencontre, 345.0)
	_choix_entree = _liste(ligne_rencontre, 455.0)

	_titre(gauche, "ÉQUIPE (six emplacements)")
	for i in range(NB_JOUEURS):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		gauche.add_child(ligne)
		var numero := Label.new()
		numero.text = "%d." % (i + 1)
		numero.custom_minimum_size = Vector2(18, 0)
		ligne.add_child(numero)
		var liste := _liste(ligne, 330.0)
		_choix_joueur.append(liste)
		_bouton_fiche(ligne, liste)
		_bouton_atelier(ligne, liste)
		_niveaux_joueur.append(_selecteur_de_niveau(ligne))

	_titre(droite, "MONSTRES (cinq emplacements)")
	for i in range(NB_MONSTRES):
		_ligne_monstre(droite, i)

	droite.add_child(HSeparator.new())
	var lancer := Button.new()
	lancer.text = "LANCER LE COMBAT"
	lancer.custom_minimum_size = Vector2(0, 40)
	lancer.pressed.connect(_lancer)
	droite.add_child(lancer)

	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(540, 0)
	_message.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	droite.add_child(_message)

	_choix_systeme.item_selected.connect(_sur_systeme_change)
	_choix_table.item_selected.connect(_sur_table_choisie)
	_choix_entree.item_selected.connect(_sur_entree_choisie)

	# LA FICHE DE PERSONNAGE, en lecture seule : la même scène que le donjon et le combat, donc
	# elle suit le système choisi ci-dessus (CA et Attaque en d20 ; Att/Mag/Déf/Mdf et TP en
	# d100). Elle ne s'ouvre QUE par le bouton « Fiche » posé à côté de chaque emplacement :
	# choisir un héros ou un monstre dans une liste ne l'affiche plus, sinon on ne pourrait pas
	# garnir dix emplacements sans voir dix fiches se succéder.
	popup_fiche_perso = preload("res://Scenes/Hub/popup_fiche_perso.tscn").instantiate() as PopupFichePerso
	popup_fiche_perso.name = "PopupFichePerso"
	add_child(popup_fiche_perso)

	# ⭐ L'ATELIER, posé lui aussi une fois pour toutes : il s'ouvre depuis le bouton « Préparer » de
	# chaque emplacement, et le même écran sert aux dix (il suit la fiche qu'on lui donne).
	atelier = preload("res://Scenes/Debug/editeur_combattant.tscn").instantiate() as EditeurCombattant
	atelier.name = "Atelier"
	add_child(atelier)


## Un bouton « Fiche » à côté d'un sélecteur : on ouvre la fiche de ce qui est choisi À VOLONTÉ.
## C'est le seul moyen de comparer les deux systèmes côte à côte — changer le sélecteur de
## système rebâtit la fiche, il ne la rouvre pas, et on veut pouvoir basculer entre les deux
## pour regarder les nuances (les onglets, les défenses, les coûts).
func _bouton_fiche(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = "Fiche"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(58, 0)
	bouton.tooltip_text = "Ouvrir la fiche de ce qui est choisi ici"
	bouton.pressed.connect(_sur_bouton_fiche.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_fiche(liste: OptionButton) -> void:
	_sur_fiche_choisie(liste.selected, liste)


## Le bouton de l'ATELIER, à côté de « Fiche » : il règle la fiche de l'emplacement — les objets,
## le sac, les capacités et leur coût, la dissimulation — et c'est cette fiche préparée que l'essai
## engagera. Aucun fichier n'est écrit : un essai ne laisse rien derrière lui.
func _bouton_atelier(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = "Préparer"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(76, 0)
	bouton.tooltip_text = "Régler l'équipement, le sac, les capacités et la dissimulation de cette fiche"
	bouton.pressed.connect(_sur_bouton_atelier.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_atelier(liste: OptionButton) -> void:
	if atelier == null:
		return
	var fiche := _fiche_preparee(liste)
	if fiche == null:
		_message.text = "Choisissez d'abord une fiche sur cette ligne."
		return
	atelier.ouvrir(fiche, "Atelier — %s   (%s, emplacement %d)" % [
		fiche.nom, "équipe" if _cle_de_la_ligne(liste).begins_with("j") else "monstres",
		int(_cle_de_la_ligne(liste).substr(1)) + 1
	])


## ⭐ LA FICHE QUE L'ESSAI ENGAGERA, et que l'atelier règle. Elle est construite UNE fois par ligne
## (une copie du modèle, montée au niveau demandé — jamais la ressource elle-même), puis gardée dans
## la mémoire de l'arène : on prépare, on essaie, on ajuste, on réessaie, et rien n'est réécrit.
##
## ⚠️ Elle se REBÂTIT dès que la ligne change de FICHE — un modèle préparé ne doit pas survivre à un
## autre choix, sinon l'emplacement engagerait quelqu'un d'autre que ce qu'on y lit et l'atelier
## réglerait une fiche que personne ne verrait.
##
## ⚠️ Et quand la ligne change de NIVEAU, elle garde sa préparation : voir plus bas.
func _fiche_preparee(liste: OptionButton) -> FicheEntite:
	var cle := _cle_de_la_ligne(liste)
	if cle.is_empty() or liste == null or liste.selected < 0:
		return null
	var chemin: String = str(liste.get_item_metadata(liste.selected))
	if chemin.is_empty():
		return null
	var niveau := _niveau_de(liste)
	var memoire: Dictionary = _prepares.get(cle, {})
	var deja: FicheEntite = memoire.get("fiche")
	var meme_fiche := deja != null and str(memoire.get("chemin", "")) == chemin
	var niveau_precedent := int(memoire.get("niveau", 0))
	if meme_fiche and niveau_precedent == niveau:
		return deja

	# ⭐ LE NIVEAU CHANGE, LA PRÉPARATION RESTE. Deux cas, et ils ne se traitent pas de la même façon :
	#   • LE NIVEAU MONTE : c'est la copie DÉJÀ PRÉPARÉE qui monte d'autant — l'équipement, les
	#     capacités, les états et la dissimulation réglés dans l'atelier sont donc conservés. C'est le
	#     geste courant : on prépare un combattant, puis on regarde ce qu'il donne plus haut.
	#   • LE NIVEAU REDESCEND : le moteur ne sait pas défaire une montée (FicheEntite.passer_au_niveau
	#     ne descend jamais), il faut donc repartir du modèle au niveau neuf — et c'est
	#     _rejouer_la_preparation() qui reporte alors, un par un, ce que l'atelier avait réglé. Sans
	#     lui, tout revenait par défaut dès qu'on touchait au niveau.
	# ⚠️ Une fiche d'un AUTRE modèle (la ligne a changé de combattant) repart toujours du modèle : là,
	# c'est bien quelqu'un d'autre qui entre dans l'arène.
	if meme_fiche and niveau > niveau_precedent:
		deja.passer_au_niveau(niveau)
		# ⭐⭐⭐ ET IL ARRIVE PLEIN (17 déc. 2026 — retour de l'auteur : « les pv des personnages d20 dans l'arène ne
		# sont pas au maximum si on change leur niveau […] avant de commencer un combat »). Le maximum a bougé avec
		# le niveau, et la copie portait les PV de l'ancien : c'est la MÊME règle que la guilde de départ en jeu, lue
		# au même endroit (voir FicheEntite.arriver_plein, qui porte le pourquoi).
		deja.arriver_plein()
		_prepares[cle] = { "fiche": deja, "chemin": chemin, "niveau": niveau }
		return deja

	var modele: FicheEntite = load(chemin)
	if modele == null:
		return null
	# Un essai ne salit pas la ressource : c'est la COPIE qui monte de niveau, comme partout ailleurs
	# dans cet écran. Un monstre garde son profil et grandit dans sa CLASSE DE MONSTRE.
	var fiche: FicheEntite = modele.duplicate(true)
	fiche.passer_au_niveau(niveau)
	if meme_fiche:
		_rejouer_la_preparation(deja, fiche)
	# ⭐⭐⭐ UN COMBATTANT PRÉPARÉ ENTRE PLEIN (17 déc. 2026) : le modèle est un INSTANTANÉ, et le maximum se LIT au
	# niveau demandé (voir FicheEntite.arriver_plein, la même règle que la guilde de départ). Sans elle, tout
	# combattant préparé arrivait avec les PV écrits dans le .tres — mesuré : quatre points manquants, à tous les
	# niveaux, et davantage dès que la Constitution montait.
	fiche.arriver_plein()
	_prepares[cle] = { "fiche": fiche, "chemin": chemin, "niveau": niveau }
	return fiche


## ⭐ REPORTER UNE PRÉPARATION SUR UNE COPIE NEUVE. Elle ne sert qu'au cas où la copie préparée ne peut
## PAS être gardée : quand le niveau REDESCEND (voir _fiche_preparee) et qu'il faut repartir du modèle.
##
## Ce qui est reporté est EXACTEMENT ce que l'atelier sait régler (voir editeur_combattant.gd) :
##   • le sac, et l'équipement ;
##   • les capacités INNÉES et leurs surcharges de PORTEUR (le coût, les usages, la marque d'attaque de
##     base) — celles du catalogue, elles, n'ont jamais bougé ;
##   • les états en cours ;
##   • la dissimulation.
##   • la chance de l'IA (`ai_bit`) et les poids de ses pouvoirs (`ai_block`) : ils se règlent dans
##     l'atelier, donc ils voyagent avec le reste.
## Le reste — PV, caractéristiques, tables de classe, réserves, capacités apprises — est l'œuvre de la
## MONTÉE DE NIVEAU : il vient donc tout seul du niveau neuf, et le recopier serait une faute.
##
## ⚠️ Une pièce que le niveau neuf ne permet plus (un objet qui exige un niveau supérieur) est REFUSÉE
## par les règles, comme dans une partie : l'écran le dit plutôt que de forcer la main.
func _rejouer_la_preparation(source: FicheEntite, cible: FicheEntite) -> void:
	if source == null or cible == null:
		return
	var refuses := PackedStringArray()
	# 1. Le SAC d'abord, l'équipement ensuite : equiper_item() retire l'objet du sac.
	cible.inventaire.assign(source.inventaire)
	for slot in source.equipement.keys():
		var objet: FicheItem = source.equipement.get(slot)
		if objet == null:
			continue
		var pose := cible.equiper_item(objet)
		if not bool(pose.get("succes", false)):
			refuses.append(objet.get_nom_affiche())
	# 2. Les capacités, et les surcharges qui valent POUR CE PORTEUR.
	for capacite in source.capacites_innées:
		if capacite != null and not cible.capacites_innées.has(capacite):
			cible.capacites_innées.append(capacite)
	cible.cout_capacites = source.cout_capacites.duplicate()
	cible.usages_max_capacites = source.usages_max_capacites.duplicate()
	cible.attaque_de_base_capacites = source.attaque_de_base_capacites.duplicate()
	# 3. Les états, posés par le même chemin qu'une partie : l'immunité d'une race s'y applique aussi.
	for id: String in source.get_statuts_actifs():
		cible.appliquer_statut(id)
	# 4. La dissimulation et la chance de l'IA : deux champs NUS de la fiche, ils se recopient tels
	# quels (leur total, lui, se recalcule : objets et états compris). Les poids de l'IA sont une
	# TABLE : copie PROFONDE, sinon les deux fiches partageraient les mêmes lignes.
	cible.dissimulation = source.dissimulation
	cible.ai_bit = source.ai_bit
	cible.ai_block = source.ai_block.duplicate(true)
	if not refuses.is_empty():
		_message.text = "Niveau changé — pièce(s) refusée(s) à ce niveau : %s" % ", ".join(refuses)


## La clé d'un emplacement dans la mémoire de l'arène — « j0 »…« j5 » pour l'équipe, « m0 »…« m4 »
## pour les monstres. Le tableau de sélecteurs dit lequel : c'est le même repérage que _niveau_de.
func _cle_de_la_ligne(liste: OptionButton) -> String:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return "j%d" % index
	index = _choix_monstre.find(liste)
	if index >= 0:
		return "m%d" % index
	return ""


## Une fiche choisie dans un emplacement ouvre la fiche de personnage : c'est ainsi qu'on voit ce
## que le système choisi affiche, pour un héros comme pour un monstre. Une entrée « aucun » ne fait
## rien. La fiche est en LECTURE SEULE, exactement comme en combat.
##
## ⭐ On ouvre LA FICHE PRÉPARÉE (voir _fiche_preparee), c'est-à-dire celle que l'essai engagera :
## l'atelier et la fiche parlent donc enfin du MÊME combattant. Afficher la ressource du roster
## montrerait toujours une fiche vierge de tout ce qu'on vient d'y régler — un niveau, un objet, une
## dissimulation — et ferait croire que « Préparer » n'a rien fait.
##
## ⚠️ Une COPIE : l'écran est en lecture seule, mais rien de ce qu'on regarde ne doit pouvoir
## abîmer la préparation — c'est elle qui jouera l'essai suivant.
func _sur_fiche_choisie(_index: int, liste: OptionButton) -> void:
	if popup_fiche_perso == null:
		return
	var preparee := _fiche_preparee(liste)
	if preparee == null:
		return
	popup_fiche_perso.ouvrir(preparee.duplicate(true), true)


## Le niveau demandé pour la ligne qui porte cette liste. Les tableaux de sélecteurs sont
## PARALLÈLES à ceux des listes, remplis dans le même ordre (voir _construire_interface et
## _ligne_monstre) — c'est vrai de _choix_monstre / _quantites / _distances depuis toujours.
func _niveau_de(liste: OptionButton) -> int:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return int(_niveaux_joueur[index].value)
	index = _choix_monstre.find(liste)
	if index >= 0 and index < _niveaux_monstre.size():
		return int(_niveaux_monstre[index].value)
	return 1


func _titre(parent: Node, texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	parent.add_child(label)


## ⭐⭐⭐ LA FABRIQUE DE TOUTES LES LISTES DE L'ARÈNE (16 déc. 2026). ⚠️⚠️ `custom_minimum_size` EST UN MINIMUM, PAS
## UNE TAILLE : un `OptionButton` de Godot calcule son minimum sur son PLUS LONG ÉLÉMENT (`fit_to_longest_item`,
## vrai par défaut), donc la liste s'élargissait toute seule dès qu'une fiche portait un nom long — MESURÉ sur la
## capture de l'auteur : 290 px demandés, 545 px obtenus — et elle poussait la colonne des monstres hors de l'écran.
## ⭐⭐ LES DEUX PROPRIÉTÉS VONT ENSEMBLE : `fit_to_longest_item = false` empêche le minimum de suivre le contenu, et
## `clip_text = true` (déjà là) rogne le texte trop long. La largeur demandée devient donc LA largeur, fixe — c'est
## ce que l'auteur demandait : « que les menus déroulants ne changent pas de largeur ».
## ⚠️ ET ON NE RÉDUIT PAS LA POLICE POUR AUTANT : on resserre les contrôles, jamais le texte.
func _liste(parent: Node, largeur: float) -> OptionButton:
	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(largeur, 26)
	liste.clip_text = true
	liste.fit_to_longest_item = false
	parent.add_child(liste)
	return liste


func _ligne_monstre(parent: Node, index: int) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	parent.add_child(ligne)

	var numero := Label.new()
	numero.text = "%d." % (index + 1)
	numero.custom_minimum_size = Vector2(18, 0)
	ligne.add_child(numero)

	_choix_monstre.append(_liste(ligne, 340.0))
	_bouton_fiche(ligne, _choix_monstre.back())
	_bouton_atelier(ligne, _choix_monstre.back())

	var quantite := SpinBox.new()
	quantite.min_value = 1
	quantite.max_value = 12
	quantite.value = 1
	quantite.custom_minimum_size = Vector2(62, 0)
	_quantites.append(quantite)
	ligne.add_child(quantite)

	var distance := _liste(ligne, 150.0)
	_distances.append(distance)
	_remplir_distances(distance)

	_niveaux_monstre.append(_selecteur_de_niveau(ligne))


## Le NIVEAU auquel l'arène amène le combattant de cet emplacement : c'est passer_au_niveau() qui
## travaille, donc les tables, la croissance, les réserves et le plafond de la classe (ou de la
## race) jouent exactement comme dans une partie. Un monstre garde son profil et gagne les niveaux
## de sa CLASSE DE MONSTRE (Minion, Élite, Champion, Boss) : de quoi fabriquer une variante forte
## du même monstre sans écrire une seconde fiche.
##
## ⚠️ Ça ne DESCEND jamais : demander un niveau plus bas ne déshabille pas une fiche déjà montée.
func _selecteur_de_niveau(parent: Node) -> SpinBox:
	var etiquette := Label.new()
	etiquette.text = "Niv"
	etiquette.custom_minimum_size = Vector2(26, 0)
	parent.add_child(etiquette)

	var niveau := SpinBox.new()
	niveau.min_value = 1
	# ⚠️⚠️ LE PLAFOND EST `MAX_LEVEL`, PAS 100 (18 déc. 2026 — l'auteur : « le niveau semble cappé à 100,
	# alors qu'on a une constante MAX_LEVEL »). Le 100 était écrit EN CLAIR ici, et c'était le seul endroit
	# du projet à le faire : la boîte de l'atelier lisait déjà la constante, et les deux écrans se
	# contredisaient donc sur ce qu'un combattant peut atteindre.
	niveau.max_value = GameConstants.MAX_LEVEL
	niveau.value = 1
	niveau.custom_minimum_size = Vector2(58, 0)
	niveau.tooltip_text = "Niveau visé : l'arène y amène le combattant (jamais vers le bas)"
	parent.add_child(niveau)
	return niveau


## ==============================================================================
## 2. LES LISTES (elles suivent le système choisi)
## ==============================================================================

## ⭐⭐⭐ LES CONFIGURATIONS PROPOSÉES PAR L'ARÈNE (demande de l'auteur, 15 déc. 2026 : « on ne peut pas
## faire sélectionner un des éléments du dossier "config" à l'arène ? »).
##
## ⚠️⚠️ POURQUOI C'EST LA BONNE FAÇON DE LIRE, ET PLUS SEULEMENT LE SYSTÈME : les définitions de
## classes et de races sont lues dans les dossiers que la CONFIGURATION nomme
## (`DefinitionsPersonnage.definir_dossiers_du_jeu`, appelé par `ConfigurationPartie.appliquer`).
## L'arène n'écrivait que `GameState.systeme_de_regles` : elle testait donc du d100 avec les dossiers
## d20 — et le moteur retombait sur les classes construites EN CODE (`_fabriquer_classe`), qui ne
## suivaient pas les corrections écrites dans `Resources/Classes`. C'est ce qui faisait qu'un héros
## paraissait « garder une vieille version » : la ressource corrigée n'était jamais lue.
##
## La liste est celle du disque, comme partout ailleurs : un dossier de configuration ajouté se voit
## sans toucher à ce fichier.
var _configurations: Array[String] = []

## ⚠️⚠️ LA CONFIGURATION ACTIVE DE LA PARTIE, MISE DE CÔTÉ À L'ENTRÉE ET RENDUE À LA SORTIE. Sans
## elle, un essai d100 laisserait la partie en d100 : `ConfigurationPartie.appliquer` fait de la
## configuration choisie l'ACTIVE (`active = self`), et c'est elle que lisent le mode de montée et les
## autres réglages de partie. Même contrat que `_systeme_mis_de_cote`, et pour la même raison.
var _configuration_mise_de_cote: ConfigurationPartie = null


func _remplir_systemes() -> void:
	# ⚠️ LA RECHERCHE SE FAIT PAR LE NOM, jamais par la position dans l'énuméré : le jour où les systèmes changent
	# d'ordre, l'arène ouvrira toujours sur le même.
	_configurations.clear()
	for configuration in ConfigurationPartie.charger_du_dossier("res://Resources/Configuration"):
		if configuration == null:
			continue
		_configurations.append(configuration.resource_path)

	_choix_systeme.clear()
	for chemin in _configurations:
		var configuration := ConfigurationPartie.charger(chemin)
		if configuration == null:
			continue
		# ⭐ Le système reste dans les MÉTADONNÉES : c'est lui que lisent les autres listes de l'écran
		# (les monstres, la fiche) pour se garnir. Le nom affiché, lui, est celui de la configuration.
		_choix_systeme.add_item(configuration.nom_du_jeu)
		_choix_systeme.set_item_metadata(
			_choix_systeme.item_count - 1, configuration.systeme_de_regles
		)

	# ⚠️ LA REPRISE GAGNE : un choix repris du dernier essai (restaurer_les_choix, appelé plus tard) reste le choix
	# de l'auteur — ce défaut ne s'applique donc qu'à une arène fraîche.
	var vise: Variant = GameState.systeme_de_regles
	for indice in _choix_systeme.item_count:
		if str(GameConstants.get_nom_systeme(_choix_systeme.get_item_metadata(indice))).to_lower().contains("d100"):
			vise = _choix_systeme.get_item_metadata(indice)
			break
	_selectionner_valeur(_choix_systeme, vise)

	# ⚠️ LA CASE DU MODE TACTIQUE SUIT LA CONFIGURATION ACTIVE, au premier passage : on voit donc d'un coup d'œil
	# ce que la PARTIE utilise aujourd'hui. ⭐ La reprise gagne, comme pour le système juste au-dessus : c'est
	# `restaurer_les_choix` qui repasse après, et un essai repris retrouve son propre choix.
	var active := ConfigurationPartie.get_active()
	if active != null:
		_case_plateau.button_pressed = active.combat_sur_le_plateau


func _remplir_distances(liste: OptionButton) -> void:
	liste.clear()
	var cles: Array = GameConstants.Distance.keys()
	for cle in cles:
		liste.add_item(str(cle))
		liste.set_item_metadata(liste.item_count - 1, GameConstants.Distance[cle])
	liste.selected = maxi(0, cles.find("CLOSE"))


func _remplir_joueurs() -> void:
	# ⭐⭐⭐ LE ROSTER DE LA CONFIGURATION, PAS TOUS LES PERSONNAGES DU PROJET (demande de l'auteur,
	# 15 déc. 2026 : « le fichier de config ne charge pas le roster, j'ai aussi les personnages d20 en
	# d100 »). L'arène listait `Resources/Characters` en entier : les quinze fiches y passaient, d20
	# comprises. La configuration dit laquelle charger — c'est elle qui décide, et l'arène la suit.
	#
	# ⚠️ Repli sur le dossier général quand la configuration n'en nomme aucun : l'arène doit toujours
	# proposer quelque chose, même avec une configuration vide ou sans roster.
	var dossier := DOSSIER_JOUEURS
	var configuration := ConfigurationPartie.get_active()
	if configuration != null:
		var sien := configuration.get_roster()
		if not sien.is_empty():
			# ⚠️ `get_roster` peut rendre un CHEMIN complet ou un simple NOM relatif aux
			# personnages : c'est la convention de `lister_rosters`, et on la respecte.
			dossier = sien if sien.begins_with("res://") else "%s/%s" % [DOSSIER_JOUEURS, sien]
	var chemins := _fichiers(dossier)
	chemins.sort()
	for liste in _choix_joueur:
		var garde: int = maxi(0, liste.selected)
		liste.clear()
		liste.add_item(AUCUN)
		liste.set_item_metadata(0, "")
		for chemin in chemins:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


func _remplir_monstres() -> void:
	var systeme: int = int(_choix_systeme.get_item_metadata(_choix_systeme.selected))
	# ⭐⭐⭐ LE DOSSIER DE MONSTRES DE LA CONFIGURATION PASSE EN PREMIER (demande de l'auteur, 15 déc.
	# 2026). Ce champ n'existe QUE pour l'arène : en jeu, une rencontre est une ressource qui nomme
	# elle-même ses créatures, donc aucun dossier n'est jamais lu (voir ConfigurationPartie).
	#
	# ⚠️ Quand il est rempli, on le lit TEL QUEL et sans filtre : la configuration EST le système, il
	# n'y a plus rien à trier. Sinon — le cas de toutes les configurations d'avant — on garde le
	# comportement d'origine, qui range les monstres par le mot porté par leur chemin.
	var du_systeme := PackedStringArray()
	var dossier := ""
	var configuration := ConfigurationPartie.get_active()
	if configuration != null:
		dossier = configuration.dossier_monstres
	if not dossier.is_empty():
		du_systeme = _fichiers(dossier)
	for chemin in (PackedStringArray() if not dossier.is_empty() else _fichiers(DOSSIER_MONSTRES)):
		# Tous les sous-dossiers sont déjà là (voir _fichiers) : ce qui range un monstre dans un
		# système, c'est le mot que porte son CHEMIN, pas son dossier immédiat. Une fiche qui ne
		# nomme aucun système est « non classée » et suit celui qu'on regarde — l'arène est un outil
		# de mise au point, elle ne cache jamais un fichier qu'on vient d'écrire.
		var sien := _systeme_du_chemin(chemin)
		if sien < 0 or sien == systeme:
			du_systeme.append(chemin)
	if du_systeme.is_empty():
		# ⚠️ Le repli ne vaut QUE pour l'ancien chemin : une configuration qui nomme un dossier vide
		# ne doit pas se rabattre sur tout le catalogue, sinon elle ne veut plus rien dire.
		if dossier.is_empty():
			du_systeme = _fichiers(DOSSIER_MONSTRES) # repli : un système sans dossier dédié montre tout
	du_systeme.sort()

	for liste in _choix_monstre:
		var garde: int = liste.selected
		liste.clear()
		liste.add_item(AUCUN)
		liste.set_item_metadata(0, "")
		for chemin in du_systeme:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


func _remplir_tables() -> void:
	_tables.clear()
	_choix_table.clear()
	# ⭐⭐⭐ LE DOSSIER DE RENCONTRES DE LA CONFIGURATION PASSE EN PREMIER (demande de l'auteur, 15 déc.
	# 2026). Il n'a aucun effet en jeu : c'est l'arène qui a besoin d'une liste, et elle ne doit pas
	# proposer les rencontres d'un autre jeu. Vide, on garde le dossier général — le comportement
	# d'avant.
	var dossier := DOSSIER_RENCONTRES
	var configuration := ConfigurationPartie.get_active()
	if configuration != null and not configuration.dossier_rencontres.is_empty():
		dossier = configuration.dossier_rencontres
	for chemin in _fichiers(dossier):
		var table: TableDonjon = load(chemin)
		if table != null and not table.rencontres_possibles.is_empty():
			_tables.append(table)
			# ⚠️ Le dossier affiché entre parenthèses est nettoyé de son slash final : un dossier
			# écrit « .../d100_ps4/ » donne un chemin avec un double slash, dont `get_file()` est vide.
			_choix_table.add_item("%s  (%s)" % [
				chemin.get_file().get_basename(), _dossier_de(chemin)
			])
	_choix_table.add_item(AUCUN)
	_choix_table.selected = 0
	_remplir_entrees()


## Le NOM du dossier qui porte un chemin, robuste au slash final (voir _libelle_fiche).
func _dossier_de(chemin: String) -> String:
	var dossier := chemin.get_base_dir()
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	return dossier.get_file()


func _remplir_entrees() -> void:
	_choix_entree.clear()
	var index: int = _choix_table.selected
	if index < 0 or index >= _tables.size():
		_choix_entree.add_item(AUCUN)
		_choix_entree.selected = 0
		return
	_choix_entree.add_item("— au hasard —")
	for entree in _tables[index].rencontres_possibles:
		_choix_entree.add_item(_libelle_entree(entree))
	_choix_entree.selected = 0


## ==============================================================================
## 3. LES CHOIX
## ==============================================================================

## ⭐ LE SYSTÈME QUE L'ARÈNE LIT. Tant qu'elle est ouverte, c'est SON sélecteur qui décide : c'est
## lui qui dit comment une fiche se lit (les libellés « CA »/« Déf », les caractéristiques du d100),
## quels monstres sont proposés, et dans quel système se jouera l'essai suivant.
##
## La PARTIE, elle, n'en perd rien : son système est mis de côté en entrant l'arène
## (_systeme_mis_de_cote) et lui est rendu en sortant (_exit_tree). Sans cette reprise, on revenait
## d'un essai en d100 avec un sélecteur en d100… et des fiches affichées en d20 — parce que
## _restituer venait de rendre le sien à la partie. Deux choses distinctes, et c'est la seconde qui
## doit être vraie ici : la partie garde son système, l'OUTIL lit le sien.
func _ecrire_le_systeme_de_l_ecran() -> void:
	_appliquer_la_configuration_choisie()


## ⭐⭐⭐ APPLIQUER LA CONFIGURATION QUE LE SÉLECTEUR MONTRE (demande de l'auteur, 15 déc. 2026).
##
## C'est LE geste qui manquait : poser le SYSTÈME ne suffit pas. Les dossiers de définitions (classes,
## races) viennent de la configuration, et c'est `ConfigurationPartie.appliquer` qui les fait relire
## par `DefinitionsPersonnage` — sans lui, le moteur garde les dossiers du jeu et retombe sur les
## classes construites en code.
##
## ⚠️ `appliquer(false)` : la partie et sa guilde ne sont PAS touchées, aucun roster n'est chargé ici.
## C'est l'arène qui garnit sa propre liste de joueurs, depuis le roster de la configuration.
##
## ⚠️⚠️ `appliquer` fait aussi de cette configuration l'ACTIVE (`active = self`). C'est celle que
## lisent `get_mode_montee` et les autres réglages de partie : l'arène la met donc de côté à l'entrée et
## la rend à la sortie (voir _configuration_mise_de_cote), exactement comme le système de la partie.
func _appliquer_la_configuration_choisie() -> void:
	var index := _choix_systeme.selected
	if index < 0 or index >= _configurations.size():
		return
	var configuration := ConfigurationPartie.charger(_configurations[index])
	if configuration == null:
		return
	configuration.appliquer(false)
	# ⚠️ `appliquer` recopie le système de la configuration dans la partie : c'est ce que faisait
	# l'ancien sélecteur, et les autres listes de l'écran (monstres, fiches) continuent de le lire là.
	_remplir_monstres()


func _sur_systeme_change(index: int) -> void:
	# Le sélecteur ÉCRIT le système de la partie ET applique la configuration : c'est un outil d'essai,
	# et c'est ainsi qu'on voit la fiche, les monstres et les règles basculer ENSEMBLE.
	# ⚠️ Une partie réelle n'en change jamais, et une configuration ne réécrit aucun fichier.
	if index < 0 or index >= _configurations.size():
		return
	# ⚠️⚠️ ON SE SERT DU PARAMÈTRE, ET CE N'EST PAS COSMÉTIQUE : `_appliquer_la_configuration_choisie` lit
	# `_choix_systeme.selected`, jamais l'index reçu. Le widget, lui, met `selected` à jour AVANT d'émettre —
	# mais un appel qui passe l'index sans y toucher ne changeait donc RIEN, et c'est exactement ce qu'a attrapé
	# `test_un_essai_ne_laisse_pas_son_systeme_a_la_partie` : le sélecteur semblait changer de système, et la
	# partie gardait le sien. On synchronise donc la liste sur ce qu'on nous dit d'appliquer.
	if _choix_systeme.selected != index:
		_choix_systeme.selected = index
	_appliquer_la_configuration_choisie()
	# ⭐⭐ LES JOUEURS SUIVENT : le roster vient de la configuration, donc la liste change avec elle.
	_remplir_joueurs()
	# ⭐⭐ ET LES RENCONTRES AUSSI (correctif du 15 déc. 2026 : « je n'ai que celles du d100 quel que
	# soit le fichier de config choisi ») : leur dossier vient lui aussi de la configuration, et
	# `_remplir_tables` regarnit les entrées dans la foulée. Sans cet appel, changer de configuration
	# laissait la liste des rencontres de la précédente.
	_remplir_tables()


func _sur_table_choisie(_index: int) -> void:
	_remplir_entrees()


## Choisir une rencontre garnit les cinq emplacements : c'est le chemin le plus court.
func _sur_entree_choisie(index: int) -> void:
	var index_table: int = _choix_table.selected
	if index_table < 0 or index_table >= _tables.size():
		return
	var table: TableDonjon = _tables[index_table]
	var groupes: Array = []
	var libelle: String = ""
	if index <= 0:
		# « au hasard » : le tirage de la table, qui compose une rencontre complète
		var tirage: Array[Dictionary] = table.tirer_rencontre(0)
		groupes = tirage
		libelle = "tirage de %s (%d groupe(s))" % [
			_choix_table.get_item_text(index_table), tirage.size()
		]
	else:
		var entree: Dictionary = table.rencontres_possibles[index - 1]
		groupes = entree.get("groupes", [])
		libelle = _libelle_entree(entree)

	_vider_monstres()
	_garnir_monstres(groupes)
	_message.text = "Rencontre chargée : %s" % libelle


func _garnir_monstres(groupes: Array) -> void:
	var slot: int = 0
	for groupe in groupes:
		if slot >= NB_MONSTRES:
			break
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		# Une rencontre du classeur dit à quel système elle appartient par son dossier.
		_suivre_le_systeme_de(fiche.resource_path)
		_choisir_fiche(_choix_monstre[slot], fiche)
		# Une entrée de table donne des bornes (min/max) ; un tirage donne une quantité.
		_quantites[slot].value = int(groupe.get("quantite", groupe.get("min", 1)))
		_choisir_valeur(_distances[slot], int(groupe.get("distance", GameConstants.Distance.CLOSE)))
		slot += 1


func _vider_monstres() -> void:
	for i in range(_choix_monstre.size()):
		_choix_monstre[i].selected = 0
		_quantites[i].value = 1
		_niveaux_monstre[i].value = 1
		_remplir_distances(_distances[i])


## Bascule le sélecteur sur le système de la fiche qu'on vient de charger (une rencontre du
## classeur dit le sien par son chemin, où qu'elle soit rangée). Un chemin muet ne change rien :
## rien n'est plus déroutant qu'un sélecteur qui bouge tout seul.
func _suivre_le_systeme_de(chemin: String) -> void:
	var cible := _systeme_du_chemin(chemin)
	if cible < 0 or int(_choix_systeme.get_item_metadata(_choix_systeme.selected)) == cible:
		return
	_selectionner_valeur(_choix_systeme, cible)
	_remplir_monstres()


## ==============================================================================
## 4. LE LANCEMENT
## ==============================================================================

## La moitié vérifiable du lancement : elle prépare l'équipe d'essai et le système de règles,
## sans changer de scène (c'est GameState.lancer_combat qui s'en charge, juste après).
func preparer_l_essai() -> bool:
	var joueurs := _joueurs_choisis()
	if joueurs.is_empty():
		_message.text = "Choisissez au moins un personnage (colonne de gauche)."
		return false
	var rencontre := _rencontre_choisie()
	if rencontre.is_empty():
		_message.text = "Choisissez au moins un monstre (colonne de droite)."
		return false
	if GameState.equipes.size() >= GameConstants.MAX_EQUIPES:
		_message.text = "Trop d'équipes en jeu : terminez d'abord un essai en cours."
		return false

	GameState.systeme_de_regles = int(
		_choix_systeme.get_item_metadata(_choix_systeme.selected)
	) as GameConstants.SystemeRegles
	_mettre_de_cote()
	var equipe := GameState.creer_equipe("Essai (mise au point)")
	_equipe_d_essai = equipe
	for fiche in joueurs:
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = rencontre
	return true


func _lancer() -> void:
	if not preparer_l_essai():
		return
	GameState.lancer_combat(_rencontre_choisie(), GameConstants.DEBUG_COMBAT, null, false, true)


func _joueurs_choisis() -> Array[FicheEntite]:
	var choisis: Array[FicheEntite] = []
	for liste in _choix_joueur:
		var preparee := _fiche_preparee(liste)
		if preparee == null:
			continue
		# ⭐ LE COMBAT REÇOIT UNE COPIE : il blesse, il tue, il dépense les emplacements et les
		# usages. L'emplacement garde donc sa préparation intacte pour l'essai suivant — c'est tout
		# l'intérêt de pouvoir rejouer le même combat avec une seule chose changée.
		choisis.append(preparee.duplicate(true))
	return choisis


func _rencontre_choisie() -> Array[Dictionary]:
	var rencontre: Array[Dictionary] = []
	for i in range(_choix_monstre.size()):
		var preparee := _fiche_preparee(_choix_monstre[i])
		if preparee == null:
			continue
		rencontre.append({
			"fiche": preparee.duplicate(true),
			"quantite": int(_quantites[i].value),
			"distance": int(_distances[i].get_item_metadata(_distances[i].selected)),
		})
	return rencontre


## ==============================================================================
## 5. LA PARTIE EN COURS EST PRÊTÉE, PAS VOLÉE
## ==============================================================================

## Le combat de victoire sauvegarde tout seul (voir combat.gd) : on neutralise la cible le temps
## de l'essai, et on met l'équipe active du joueur de côté.
func _mettre_de_cote() -> void:
	_slot_mis_de_cote = GameState.slot_actuel
	_equipe_mise_de_cote = GameState.equipe_active # peut être nulle : c'est _essai_en_cours qui compte
	_essai_en_cours = true
	GameState.slot_actuel = GameState.SLOT_AUCUN
	# ⭐⭐⭐ ET LE MODE DE COMBAT AVEC (16 déc. 2026, la case de l'arène) : la case pose le drapeau sur la
	# configuration ACTIVE — c'est `ConfigurationPartie.ecran_de_combat()` que lit `GameState.lancer_combat` pour
	# ouvrir l'une ou l'autre scène — et la valeur d'origine est mise de côté pour être rendue.
	# ⚠️⚠️ EN MÉMOIRE SEULEMENT : aucun `.tres` de l'auteur n'est écrit, jamais.
	var active := ConfigurationPartie.get_active()
	if active != null:
		_plateau_mis_de_cote = active.combat_sur_le_plateau
		active.combat_sur_le_plateau = _case_plateau != null and _case_plateau.button_pressed


func _restituer() -> void:
	GameState.slot_actuel = int(_slot_mis_de_cote)
	# ⭐⭐⭐ ET LA CONFIGURATION AVEC, sur CE chemin aussi (le retour d'un essai combattu) : l'arène a
	# appliqué la sienne avant de lancer le combat, elle rend donc la sienne à la partie.
	ConfigurationPartie.active = _configuration_mise_de_cote
	# ⭐⭐⭐ ET LE MODE DE COMBAT AUSSI (16 déc. 2026) : un essai sur le plateau ne laisse pas la partie du joueur
	# en tactique — c'est la promesse de la case de l'arène, et elle vaut sur les DEUX chemins de retour.
	var active := ConfigurationPartie.get_active()
	if active != null:
		active.combat_sur_le_plateau = _plateau_mis_de_cote
	# Le système de la partie, rendu tel qu'il était : un essai en d100 ne laisse pas la partie
	# en d100 (le sélecteur suit d'ailleurs tout seul, voir _remplir_systemes).
	GameState.systeme_de_regles = _systeme_mis_de_cote
	_essai_en_cours = false
	if _equipe_d_essai != null:
		GameState.equipes.erase(_equipe_d_essai)
		_equipe_d_essai = null
	if _equipe_mise_de_cote != null:
		var equipe: PartyData = _equipe_mise_de_cote
		_equipe_mise_de_cote = null
		if not GameState.definir_equipe_active(equipe):
			GameState.equipe_active = equipe # elle explorait : on la remet sans la déranger
	else:
		# La partie n'avait AUCUNE équipe active en entrant : elle n'en a toujours pas, et l'équipe
		# d'essai ne doit pas rester derrière (elle vient d'être retirée de la liste).
		GameState.equipe_active = null


## ==============================================================================
## 6. OUTILS
## ==============================================================================

## ⭐ LE SYSTÈME D'UNE FICHE, lu dans son CHEMIN (« d20 », « d100 » quelque part dans son dossier) :
## c'est ce qui permet de ranger des monstres où l'on veut sous `Resources/Monsters` — un dossier de
## travail `d20_wizardry`, un sous-dossier `d20_custom/mes_essais` — sans que les deux systèmes ne se
## croisent jamais.
##
## ⚠️ La RÈGLE vit dans GameConstants.systeme_du_chemin : l'atelier de l'arène range ses objets et ses
## capacités avec la même, et deux lectures d'un même chemin finiraient par diverger. Ici, on ne fait
## que garder le nom que les appelants de cet écran connaissent.
##
## Rend -1 quand le chemin ne dit rien : c'est à l'appelant de décider.
func _systeme_du_chemin(chemin: String) -> int:
	return GameConstants.systeme_du_chemin(chemin)


## Tous les .tres d'un dossier, SOUS-DOSSIERS COMPRIS : c'est ce qui fait que l'arène voit un
## dossier de travail dès qu'on le crée. ⚠️ La RÈGLE vit dans GameConstants.fichiers_de, que
## l'atelier lit aussi : ici, on ne garde que le nom que les appelants de cet écran connaissent.
## L'ordre est celui du disque, les appelants trient.
func _fichiers(dossier: String) -> PackedStringArray:
	return GameConstants.fichiers_de(dossier)


func _libelle_fiche(chemin: String) -> String:
	var fiche: FicheEntite = load(chemin)
	var nom: String = fiche.nom if fiche != null else chemin.get_file().get_basename()
	# ⚠️⚠️ LE DOSSIER AFFICHÉ ENTRE PARENTHÈSES, ROBUSTE AU SLASH FINAL (correctif du 15 déc. 2026 :
	# « le dossier entre parenthèses n'affiche rien juste () »). `GameConstants.fichiers_de` colle
	# `dossier + "/"` : un dossier écrit avec un slash final donne donc un « ...//fichier.tres », dont
	# `get_base_dir()` garde le slash et dont `get_file()` rend une chaîne VIDE. On nettoie les DEUX
	# avant de prendre le nom — sans toucher au fichier lu, qui reste le chemin d'origine.
	var dossier := chemin.get_base_dir().trim_suffix("/")
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	var dossier_nom := dossier.get_file()
	return "%s   (%s)" % [nom, dossier_nom]


func _libelle_entree(entree: Dictionary) -> String:
	var creatures := PackedStringArray()
	for groupe in entree.get("groupes", []):
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		var minimum: int = int(groupe.get("min", 1))
		var maximum: int = int(groupe.get("max", minimum))
		var quantite: String = str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
		creatures.append("%s x%s" % [fiche.nom, quantite])
	var detail := " + ".join(creatures)
	var nom: String = str(entree.get("nom", "")).strip_edges()
	if nom.is_empty():
		return detail if not detail.is_empty() else "rencontre"
	return "%s — %s" % [nom, detail] if not detail.is_empty() else nom


func _selectionner_valeur(liste: OptionButton, valeur: int) -> void:
	for i in range(liste.item_count):
		if int(liste.get_item_metadata(i)) == valeur:
			liste.selected = i
			return
	liste.selected = 0


func _choisir_valeur(liste: OptionButton, valeur: int) -> void:
	_selectionner_valeur(liste, valeur)


func _choisir_fiche(liste: OptionButton, fiche: FicheEntite) -> void:
	if fiche.resource_path.is_empty():
		return
	_choisir_chemin(liste, fiche.resource_path)


## Bascule une liste sur l'entrée dont la MÉTADONNÉE est ce chemin — une fiche de personnage ou de
## monstre (voir _remplir_joueurs). Un chemin vide, c'est l'entrée « — aucun — » : c'est une valeur
## comme une autre, et la liste revient dessus (c'est ainsi qu'on retrouve un emplacement vidé).
## ⭐⭐⭐ UNE RENCONTRE FAIT ENTRER SES MONSTRES DANS LA LISTE (correctif du 15 déc. 2026 : « les
## rencontres préfabriquées ne préremplissent plus aucun monstre »).
##
## ⚠️ LA CAUSE : depuis que la configuration peut RESTREINDRE la liste des monstres à un dossier
## (`dossier_monstres`), une rencontre qui nomme une créature venue d'ailleurs ne trouvait plus sa
## case — la rencontre se chargeait, mais l'emplacement restait sur « — aucun — ».
##
## ⭐⭐ LA RÈGLE DE L'ARÈNE S'APPLIQUE ICI AUSSI : elle ne cache jamais un fichier qu'on lui désigne.
## Un monstre absent de la liste y est donc AJOUTÉ plutôt que perdu — c'est le seul moyen qu'une
## rencontre se garnisse toujours, quel que soit le dossier configuré.
func _choisir_chemin(liste: OptionButton, chemin: String) -> void:
	if chemin.is_empty():
		liste.selected = 0
		return
	for i in range(liste.item_count):
		if str(liste.get_item_metadata(i)) == chemin:
			liste.selected = i
			return
	liste.add_item("   %s   (%s)" % [_libelle_de(chemin), _dossier_de(chemin)])
	liste.set_item_metadata(liste.item_count - 1, chemin)
	liste.selected = liste.item_count - 1


## Le NOM d'une créature, sans son dossier : la moitié de `_libelle_fiche`, pour l'entrée ajoutée.
func _libelle_de(chemin: String) -> String:
	var fiche: FicheEntite = load(chemin)
	return fiche.nom if fiche != null else chemin.get_file().get_basename()


## ==============================================================================
## 7. LA MÉMOIRE DE L'ARÈNE
## ==============================================================================
##
## Un essai se juge souvent en le REJOUANT avec une seule chose changée. Sans mémoire, il fallait
## resélectionner le système, la table, la rencontre, les six héros, les cinq monstres, leurs
## quantités, leurs distances et leurs niveaux — à chaque retour du combat, c'est-à-dire à chaque
## essai. L'arène se rappelle donc ses choix d'un passage à l'autre.
##
## ⚠️ Ce n'est PAS de la partie : c'est rangé à côté du matériel mis de côté (voir plus haut), et
## jamais dans GameState. Un essai ne doit rien laisser derrière lui, et la mémoire d'un outil de mise
## au point n'a rien à faire dans une sauvegarde.
##
## ⚠️ On retient des VALEURS — le chemin d'une fiche, la valeur d'une distance — et jamais des index :
## une fiche ajoutée dans un dossier décale tous les index, et l'arène rejouerait alors un autre
## monstre que celui qu'on avait choisi. Seule exception, l'ENTRÉE d'une rencontre : elle n'a pas de
## nom stable, on la relit donc dans la table retenue, avec la même liste qu'au moment du choix.


## Le CHEMIN de la configuration que le sélecteur montre, ou vide s'il n'y en a pas : c'est ce que la
## mémoire de l'arène retient (voir memoriser_les_choix). ⚠️ Une seule définition, comme partout : un index
## se décalerait dès qu'un fichier de configuration s'ajoute, et c'est le bug qu'on vient de corriger.
func _chemin_de_la_configuration(index: int) -> String:
	if index < 0 or index >= _configurations.size():
		return ""
	return _configurations[index]


## Ce que l'arène retient en quittant l'écran (voir _exit_tree : on part lancer un essai, ou on rentre
## au hub — les deux passent par là).
func memoriser_les_choix() -> void:
	var table := ""
	var index_table: int = _choix_table.selected
	if index_table >= 0 and index_table < _tables.size():
		table = _tables[index_table].resource_path
	_memoire = {
		"systeme": int(_choix_systeme.get_item_metadata(_choix_systeme.selected)),
		# ⭐⭐⭐ LA CONFIGURATION PAR SON CHEMIN (correctif du 15 déc. 2026 : « quand le combat se termine
		# en arène il me charge une configuration différente »). Le SYSTÈME ne suffit plus : depuis que
		# le sélecteur liste des FICHIERS, deux configurations peuvent porter le même système (« defaut »
		# et « defaut_d20 » sont toutes deux d20) — restaurer le système retombait donc sur l'autre.
		# Même règle que la rencontre, juste en dessous : on retient le chemin, pas un index ni un code.
		"configuration": _chemin_de_la_configuration(_choix_systeme.selected),
		"table": table,
		"entree": _choix_entree.selected,
		"joueurs": _chemins_des(_choix_joueur),
		"monstres": _chemins_des(_choix_monstre),
		"distances": _valeurs_des(_distances),
		"quantites": _nombres_des(_quantites),
		"niveaux_joueur": _nombres_des(_niveaux_joueur),
		"niveaux_monstre": _nombres_des(_niveaux_monstre),
		# ⭐ Les MODÈLES PRÉPARÉS partent avec les choix : sans eux, revenir d'un essai rendrait un
		# emplacement réglé au matin vide de tout ce qu'on y avait mis — et il faudrait tout refaire
		# entre deux essais, ce qui est exactement ce que cette mémoire existe pour éviter.
		"prepares": _prepares,
		# ⭐⭐⭐ LE MODE DE COMBAT CHOISI part avec les choix, comme le reste (16 déc. 2026) : revenir d'un essai
		# sur le plateau doit rendre l'arène DANS L'ÉTAT où on l'a laissée, sinon la case se décocherait à chaque
		# retour et il faudrait la recocher — exactement ce que cette case existe pour éviter.
		"plateau": _case_plateau != null and _case_plateau.button_pressed,
	}


## Repose les choix retenus dans les sélecteurs. Rend false s'il n'y avait rien à reprendre (premier
## passage de la session).
##
## ⚠️ À appeler APRÈS les _remplir_* (voir _ready) : le système retenu décide quels monstres la liste
## propose, et la rencontre se relit dans la table retenue.
func restaurer_les_choix() -> bool:
	if _memoire.is_empty():
		return false
	# ⭐⭐⭐ LA CONFIGURATION D'ABORD, PAR SON CHEMIN (correctif du 15 déc. 2026). Avant elle, on restaurait
	# le SYSTÈME : deux configurations du même système existant, la reprise retombait sur l'autre fichier.
	# ⚠️ Le repli sur le système reste, pour une mémoire écrite par une version antérieure.
	#
	# ⚠️⚠️ ET ON LA PASSE PAR LA PORTE DU CHANGEMENT DE SYSTÈME (correctif du 21 déc. 2026 — l'auteur a vu « la liste
	# des rencontres retournée sur celle du d100, et les monstres décalés ») : poser `.selected` n'ÉMET PAS
	# `item_selected` — c'est Godot — donc la configuration de la PARTIE restait celle qu'un écran frais venait
	# d'appliquer (le d100 du défaut). Les rencontres se garnissaient pour ELLE, et la liste des monstres, n'étant plus
	# celle du bon dossier, ne retrouvait plus les fiches retenues par leur chemin : `_poser_les_chemins` ne posait
	# rien, et les sélecteurs restaient sur les index que la nouvelle liste leur avait laissés — « décalés ».
	# ⚠️ `_sur_systeme_change` est la MÊME porte que le clic : elle applique la configuration, puis regarnit les
	# joueurs, les rencontres et leurs entrées, et la liste des monstres.
	var configuration := str(_memoire.get("configuration", ""))
	var retrouvee := false
	if not configuration.is_empty():
		for i in range(_configurations.size()):
			if _configurations[i] == configuration:
				retrouvee = true
				_sur_systeme_change(i)
				break
	if not retrouvee:
		var systeme: int = int(_memoire.get("systeme", -1))
		if systeme >= 0:
			_selectionner_valeur(_choix_systeme, systeme)
			_sur_systeme_change(_choix_systeme.selected)
	# ⭐⭐⭐ LE MODE DE COMBAT REPRIS, comme le reste (16 déc. 2026) : on revient d'un essai sur le plateau, la case
	# est donc encore cochée. ⚠️ Le défaut est l'état COURANT de la case (celui que `_remplir_systemes` vient de
	# poser d'après la configuration active), pas une valeur écrite ici.
	if _case_plateau != null:
		_case_plateau.button_pressed = bool(_memoire.get("plateau", _case_plateau.button_pressed))
	# La rencontre, par le CHEMIN de sa table : un index bougerait si un fichier s'ajoutait.
	var table := str(_memoire.get("table", ""))
	if not table.is_empty():
		for i in range(_tables.size()):
			if _tables[i].resource_path == table:
				_choix_table.selected = i
				_remplir_entrees()
				_choix_entree.selected = clampi(
					int(_memoire.get("entree", 0)), 0, maxi(0, _choix_entree.item_count - 1))
				break
	_poser_les_chemins(_choix_joueur, _memoire.get("joueurs", []))
	_poser_les_chemins(_choix_monstre, _memoire.get("monstres", []))
	_poser_les_valeurs(_distances, _memoire.get("distances", []))
	_poser_les_nombres(_quantites, _memoire.get("quantites", []))
	_poser_les_nombres(_niveaux_joueur, _memoire.get("niveaux_joueur", []))
	_poser_les_nombres(_niveaux_monstre, _memoire.get("niveaux_monstre", []))
	# Les modèles préparés (voir memoriser_les_choix) : ils reviennent tels quels, et _fiche_preparee
	# les rendra à la ligne qui les réclame — à condition qu'elle porte toujours la même fiche au même
	# niveau, sinon il en rebâtit un.
	_prepares = _memoire.get("prepares", {})
	return true


## Efface la mémoire (les tests s'en servent : elle est PARTAGÉE et survit aux scènes — c'est tout son
## intérêt — mais elle ne doit pas décider du sort d'un essai qui n'a rien à voir).
static func oublier_les_choix() -> void:
	_memoire = {}


## Les chemins retenus par une famille de listes ("" pour l'entrée « — aucun — »).
func _chemins_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append("")
			continue
		sortie.append(str(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les valeurs d'énuméré retenues par une famille de listes (les distances).
func _valeurs_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append(-1)
			continue
		sortie.append(int(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les nombres retenus par une famille de boîtes (quantités et niveaux).
func _nombres_des(boites: Array) -> Array:
	var sortie: Array = []
	for boite in boites:
		sortie.append(int((boite as SpinBox).value))
	return sortie


func _poser_les_chemins(listes: Array, chemins: Array) -> void:
	for i in range(mini(listes.size(), chemins.size())):
		_choisir_chemin(listes[i], str(chemins[i]))


func _poser_les_valeurs(listes: Array, valeurs: Array) -> void:
	for i in range(mini(listes.size(), valeurs.size())):
		var valeur: int = int(valeurs[i])
		if valeur >= 0:
			_selectionner_valeur(listes[i], valeur)


func _poser_les_nombres(boites: Array, nombres: Array) -> void:
	for i in range(mini(boites.size(), nombres.size())):
		(boites[i] as SpinBox).value = float(int(nombres[i]))
