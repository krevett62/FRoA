class_name PopupDuCoup
extends Control

## ⭐⭐⭐ LA FENÊTRE D'UN COUP (21 déc. 2026) — le style « Fire Emblem » : l'attaquant à gauche, le défenseur à droite,
## le fond du champ de bataille derrière eux, et sous chaque nom SA barre de vie (et sa réserve de magie quand il en
## a une) avec ce qu'il a pour toucher.
##
## Demande de l'auteur : « attaquant à gauche, défenseur à droite, on affiche les noms de chacun, un background […]
## puis la barre de vie (et mp si existante) de chacun et les valeurs importantes pour toucher […] attention pas les
## valeurs de la fiche, mais les valeurs modifiées en % avec l'esquive adverse et les équipements utilisés ».
## ⚠️⚠️ LES BONUS/MALUS D'ARMES ET DE MAGIES (le « triangle » de FE) viendront plus tard, quand ce mode sera plus
## stable — c'est lui qui l'a dit, et la fenêtre est faite pour les accueillir : ils prendront une ligne de plus sous
## les chiffres, sans que rien d'autre bouge.
##
## ⚠️⚠️ ELLE NE CALCULE RIEN : les chiffres viennent d'`ApercuDuCoup` — donc des MÊMES fonctions que le combat —, et
## les barres viennent de la vignette partagée (`HeroBattleCard`), donc des mêmes lectures que le reste du jeu. Une
## fenêtre qui recomposerait un pourcentage finirait par annoncer autre chose que ce que le dé juge.
##
## ⚠️ ELLE NE DÉCIDE RIEN NON PLUS : qui est un héros, quel fond se pose derrière, et QUAND elle s'ouvre appartiennent
## à l'ÉCRAN, qui le lui passe (voir `ouvrir`). Elle le montre, et elle se ferme sur un clic.

## Émis quand le joueur referme la fenêtre (un clic, ou un `fermer` demandé par l'écran). ⚠️ C'est ce que l'écran
## attend pour reprendre son récit : la fenêtre ne sait pas ce qui vient après, et c'est voulu.
signal ferme

## ⚠️ LA VIGNETTE SE CHARGE PAR SON CHEMIN, ET C'EST VOULU : elle n'a jamais eu de `class_name` (le projet la prend
## par sa scène), et la fenêtre a besoin de son TYPE pour lui parler. Une constante préchargée le donne sans inscrire
## un nom nouveau au catalogue global du jeu — et sans dépendre d'un balayage de l'éditeur.
const CarteDeCombat := preload("res://Scenes/Hub/hero_battle_card.gd")

@onready var fond: TextureRect = find_child("Fond", true, false)
@onready var vignette_attaquant: CarteDeCombat = find_child("VignetteAttaquant", true, false)
@onready var vignette_defenseur: CarteDeCombat = find_child("VignetteDefenseur", true, false)
@onready var lignes_attaquant: VBoxContainer = find_child("LignesAttaquant", true, false)
@onready var lignes_defenseur: VBoxContainer = find_child("LignesDefenseur", true, false)
@onready var conseil: Label = find_child("Conseil", true, false)
## ⭐⭐⭐ LE TEXTE DU RÉSULTAT, entre les deux cartes et dans la bande claire (21 déc. 2026, demande de l'auteur :
## « texte affiché le résultat et effets du coup entre les deux infocards dans la zone blanche »).
@onready var resultat: Label = find_child("Resultat", true, false)

## Ce que la fenêtre dit au joueur pour qu'il sache qu'elle attend un geste. Un seul endroit : l'écran n'a pas à
## écrire ce mot, et il changera ici s'il en veut un autre.
const MOT_DE_SORTIE := "Clic pour continuer"

## ⚠️ LES CHIFFRES SONT ÉCRITS AVEC LES MOTS DU JOURNAL (« Toucher », « Critique », « dégâts ») : le lecteur lit le
## même coup dans les deux, et il n'y a donc qu'un vocabulaire à changer le jour où il en veut un autre.
const MOT_DE_TOUCHE := "Toucher"
const MOT_DE_CRITIQUE := "Critique"
const MOT_DE_DEGATS := "Dégâts"

## Les couleurs des lignes de chiffres, par le vocabulaire du journal partagé : les DÉGÂTS prennent la couleur qui
## blesse (voir `GameConstants.COULEUR_DEGATS`), les deux pourcentages se lisent en clair, et le nom de l'arme est
## plus sourd — c'est la ligne qu'on lit en dernier.
const COULEUR_D_UN_CHIFFRE := Color(0.94, 0.95, 1.0)
const COULEUR_DE_L_ARME := Color(0.74, 0.76, 0.84)


func _ready() -> void:
	if conseil != null:
		conseil.text = MOT_DE_SORTIE


## OUVRIR LA FENÊTRE SUR UN COUP — c'est la SEULE porte, et tout ce qu'elle a besoin de savoir vient de l'appelant :
##   • `regles` — les règles du combat EN COURS (`ReglesStrategiques` au mode stratégique), d'où viennent les nombres ;
##   • `attaquant`, `defenseur` — les deux fiches, dans l'ordre de l'écran (le premier à gauche) ;
##   • `image` — LE FOND du champ de bataille. ⚠️ L'écran le choisit, pas la fenêtre : c'est lui qui sait d'où vient
##     le décor (le fond du terrain de la mission, ceux du lieu, la réserve) — voir `CombatTactique._poser_le_decor`,
##     qui suit exactement la même règle ;
##   • `attaquant_est_un_heros`, `defenseur_est_un_heros` — de quel côté chacun se bat. ⚠️ LA FENÊTRE NE LE DEVINE
##     PAS : seul l'écran sait qui il a mis d'un côté ou de l'autre (voir `CombatTactique._est_du_cote_des_heros`), et
##     c'est ce qui donne sa couleur au nom ;
##   • `capacite` — le POUVOIR qui frappe, quand c'en est un (aucune = l'attaque de base, l'arme tenue).
func ouvrir(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite, image: Texture2D,
		attaquant_est_un_heros: bool, defenseur_est_un_heros: bool, capacite: FicheCapacite = null) -> void:
	if fond != null:
		fond.texture = image
	# ⭐⭐⭐ LES DEUX PANNEAUX, PAR LA PORTE UNIQUE DE L'APERÇU : ce sont exactement les nombres que le combat jugera,
	# l'esquive adverse et l'équipement tenu compris (voir ApercuDuCoup).
	var panneaux := ApercuDuCoup.des_deux_cotes(regles, attaquant, defenseur, capacite)
	_remplir_un_cote(vignette_attaquant, lignes_attaquant, panneaux.get("attaquant", {}), attaquant,
		attaquant_est_un_heros, HORIZONTAL_ALIGNMENT_LEFT)
	_remplir_un_cote(vignette_defenseur, lignes_defenseur, panneaux.get("defenseur", {}), defenseur,
		defenseur_est_un_heros, HORIZONTAL_ALIGNMENT_RIGHT)
	visible = true


## REFERMER : elle se cache et le dit. ⚠️ ELLE NE SE LIBÈRE PAS ELLE-MÊME — c'est l'écran qui la garde et qui décide
## s'il la réutilise au coup suivant (ce qu'il fera : une fenêtre par coup, c'est une fenêtre de trop).
func fermer() -> void:
	if not visible:
		return
	visible = false
	ferme.emit()


## ⭐⭐⭐ LE RÉSULTAT DU COUP, ÉCRIT ENTRE LES DEUX CARTES (21 déc. 2026, demande de l'auteur : « texte affiché le
## résultat et effets du coup entre les deux infocards dans la zone blanche »).
##
## ⚠️⚠️ LA FENÊTRE NE LE CALCULE PAS : c'est l'ÉCRAN qui a résolu le coup et qui sait ce qui est tombé — les dégâts, un
## état posé, une résistance, un coup raté. Elle l'écrit, exactement comme elle écrit les chiffres de l'aperçu : une
## fenêtre qui recomposerait le résultat finirait par annoncer autre chose que ce que le combat a jugé.
##
## ⚠️ VIDE = LA ZONE RESTE MUETTE, et c'est son état tant que l'écran n'a rien à dire : la place est prête, le texte
## viendra quand le coup sera résolu.
func montrer_le_resultat(texte: String, couleur: Color = COULEUR_D_UN_CHIFFRE) -> void:
	if resultat == null:
		return
	resultat.text = texte
	resultat.add_theme_color_override("font_color", couleur)


## Un côté : sa vignette (nom, image de combat, barres de PV et de MP) puis ses chiffres.
##
## ⭐⭐ LA VIGNETTE EST CELLE DU JEU (`HeroBattleCard`), donc les barres, les valeurs et l'image de combat sont
## EXACTEMENT celles du bandeau et des portraits — il n'y a pas deux façons de montrer une réserve de PV. On lui dit
## seulement deux choses : `en_combat` (elle montre alors l'image de combat, comme l'écran de combat) et
## `montrer_le_rang = false` (un duel n'a pas de rang d'initiative).
func _remplir_un_cote(vignette: CarteDeCombat, lignes: VBoxContainer, panneau: Dictionary,
		fiche: FicheEntite, est_un_heros: bool, alignement: int) -> void:
	if vignette != null and fiche != null:
		vignette.actualiser(fiche, 0, true, 0, false)
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# ⭐⭐⭐ CELUI DE DROITE REGARDE VERS LA GAUCHE (21 déc. 2026, demande de l'auteur : « le sprite à droite en
		# flip_h (ils regardent tous les deux du même côté) »). ⚠️ LA QUESTION N'EST PAS « HÉROS OU ENNEMI », MAIS « DE
		# QUEL CÔTÉ DE LA FENÊTRE » : c'est l'alignement qui le dit, et l'appelant le passe déjà — l'attaquant à gauche,
		# le défenseur à droite, quelle que soit leur allégeance. Les deux se font donc face, toujours.
		vignette.retourner_l_image(alignement == HORIZONTAL_ALIGNMENT_RIGHT)
		vignette.teinter_le_nom(GameConstants.COULEUR_ETIQUETTE_HEROS if est_un_heros
			else GameConstants.COULEUR_ETIQUETTE_ENNEMI)
	if lignes == null:
		return
	for enfant in lignes.get_children():
		lignes.remove_child(enfant)
		enfant.queue_free()
	for ligne in _les_lignes_de_chiffres(panneau):
		lignes.add_child(_une_ligne(str(ligne["texte"]), ligne["couleur"] as Color, alignement))


## LES CHIFFRES D'UN CÔTÉ, dans l'ordre où on les lit : ce qui touche, ce qui critique, ce que ça fait, et avec quoi.
##
## ⚠️ UN SYSTÈME QUI NE DONNE AUCUN POURCENTAGE (le d20, voir `ApercuDuCoup`) n'affiche pas de ligne vide : ses deux
## lignes disparaissent et la fenêtre ne montre que ce qu'elle sait dire.
## ⚠️ LES DÉGÂTS S'ÉCRIVENT EN FOURCHETTE quand les règles en annoncent une (« 4-7 »), et d'un seul chiffre quand les
## deux bornes se rejoignent : le système a une variance, et annoncer un chiffre unique mentirait d'un côté ou de
## l'autre. C'est le même choix que la fiche, qui écrit « 2d8+3 » plutôt qu'un total inventé.
func _les_lignes_de_chiffres(panneau: Dictionary) -> Array:
	var lignes: Array = []
	var toucher := int(panneau.get("toucher", -1))
	var critique := int(panneau.get("critique", -1))
	if toucher >= 0:
		lignes.append({ "texte": "%s %d %%" % [MOT_DE_TOUCHE, toucher], "couleur": COULEUR_D_UN_CHIFFRE })
	if critique >= 0:
		lignes.append({ "texte": "%s %d %%" % [MOT_DE_CRITIQUE, critique], "couleur": COULEUR_D_UN_CHIFFRE })
	var minimum := int(panneau.get("degats_min", 0))
	var maximum := int(panneau.get("degats_max", 0))
	var fourchette := str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
	lignes.append({ "texte": "%s %s" % [MOT_DE_DEGATS, fourchette], "couleur": GameConstants.COULEUR_DEGATS })
	var arme := str(panneau.get("arme", ""))
	if not arme.is_empty():
		lignes.append({ "texte": arme, "couleur": COULEUR_DE_L_ARME })
	return lignes


func _une_ligne(texte: String, couleur: Color, alignement: int) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiquette.horizontal_alignment = alignement as HorizontalAlignment
	etiquette.add_theme_font_size_override("font_size", 22)
	etiquette.add_theme_color_override("font_color", couleur)
	etiquette.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	etiquette.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
	return etiquette


## ⭐⚠️ LA FENÊTRE PREND LE CLIC, ELLE NE LE LAISSE PAS PASSER : c'est ce qui la referme, et c'est aussi ce qui
## empêche un clic de traverser jusqu'au plateau en dessous — l'écran qui l'ouvre attend d'ailleurs ce signal.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var souris := event as InputEventMouseButton
	if souris != null and souris.pressed and souris.button_index == MOUSE_BUTTON_LEFT:
		fermer()
		return
	if event.is_action_pressed("ui_accept"):
		fermer()
