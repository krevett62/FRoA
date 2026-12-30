extends Control

## LE HARNAIS DE LA FICHE DE PERSONNAGE.
##
## Il fabrique en code un personnage, son équipement et des objets À NOMS LONGS, puis ouvre la
## fiche : c'est ainsi qu'on VÉRIFIE à l'écran que rien n'est tronqué, que les trois colonnes
## tiennent, et que le bouton de la bourse d'équipe est bien là.
##
## ⚠️ Même esprit que le harnais du donjon (`Tests/vue_donjon3d.tscn`) : aucune ressource du projet
## n'est touchée, tout est fait en code — et le lieu a une AUBERGE, sans quoi la bourse reste
## cachée (voir `PopupFichePerso._a_acces_a_la_bourse`).
##
## Pour regarder une autre facette : changer les objets ci-dessous, ou appeler `ouvrir()` en
## lecture seule (la fiche de combat) ou en mode « équipement seul ».

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"

## Ce qu'on veut REGARDER, comme le `demo_placeables` du harnais du donjon :
##   • le DÉTAIL du premier objet du sac (le panneau de droite) ;
##   • la fenêtre de la BOURSE D'ÉQUIPE (déposer / reprendre).
## ⚠️ Le harnais APPUIE sur les boutons (signal `pressed`) au lieu de cliquer : `run_scene` ne fait
## pas toujours passer les clics de souris, et appuyer passe de toute façon par le VRAI chemin de
## code — c'est donc un meilleur contrôle d'écran.
@export var montrer_le_detail: bool = true
@export var ouvrir_la_bourse: bool = false
## Ouvre l'onglet Status (les résistances par type, les dons, les compétences et leurs sigles) —
## un clic injecté n'atteint pas ces boutons-là, donc le harnais appuie sur le bouton lui-même.
@export var ouvrir_le_status: bool = false
## ⭐⭐⭐ LE SYSTÈME À MONTRER (21 déc. 2026) : la feuille change de BRANCHE selon le système de la PARTIE
## (voir PopupFichePerso.est_le_d20) — c'est donc le seul moyen de REGARDER la feuille SRPG sans jouer une
## partie SRPG. Le d20 par défaut : le harnais montre exactement ce qu'il montrait.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐⭐ LE PERSONNAGE À MONTRER, quand on en veut un VRAI : un chemin de ressource, par exemple
## res://Resources/Characters/Roster_SRPG/Boyd.tres. Vide = le guerrier fabriqué en code, plus bas.
@export_file("*.tres") var personnage: String = ""


func _ready() -> void:
	# ⭐⭐⭐ LE SYSTÈME D'ABORD : la feuille, ses sigles et sa ligne de sac le lisent tous — c'est lui qui
	# décide de la BRANCHE qu'on regarde (voir PopupFichePerso.est_le_d20).
	GameState.systeme_de_regles = systeme
	# ⚠️ LE HARNAIS MONTRE AUSSI LES CLASSES D'UN AUTRE SYSTÈME (BARDE du d20, FE_WARRIOR/GENERIC du SRPG) :
	# sans repli fabriqué par le code, le dossier doit être déclaré pour que la fiche trouve sa définition.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)

	# ⭐ LE LIEU ENSUITE : c'est lui qui autorise la bourse d'équipe (l'auberge de Cendregarde).
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.gold = 137

	var perso := _le_personnage()
	var fiche: PopupFichePerso = (load(CHEMIN_FICHE) as PackedScene).instantiate()
	add_child(fiche)
	fiche.ouvrir(perso)

	if montrer_le_detail:
		var premier := _premier_objet_du_sac(fiche)
		if premier != null:
			premier.pressed.emit()

	if ouvrir_la_bourse:
		var bouton := fiche.find_child("BtnBourseEquipe", true, false) as Button
		if bouton != null and bouton.visible:
			bouton.pressed.emit()

	if ouvrir_le_status:
		var onglet := fiche.find_child("BtnOngletDefenses", true, false) as Button
		if onglet != null:
			onglet.pressed.emit()


## Le premier bouton d'objet du sac : on l'atteint par l'ARBRE, parce que les lignes sont
## construites à la volée (voir `PopupFichePerso._rafraichir_inventaire`).
func _premier_objet_du_sac(fiche: PopupFichePerso) -> Button:
	var liste := fiche.find_child("ListeInventaire", true, false) as VBoxContainer
	if liste == null or liste.get_child_count() == 0:
		return null
	var ligne := liste.get_child(0) as HBoxContainer
	if ligne == null or ligne.get_child_count() == 0:
		return null
	return ligne.get_child(0) as Button


## ⭐⭐⭐ LE PERSONNAGE MONTRÉ : celui qu'on a demandé, ou celui fabriqué en code juste en dessous. Un chemin de
## ressource permet de regarder une fiche RÉELLE — celle du SRPG, par exemple
## (res://Resources/Characters/Roster_SRPG/Boyd.tres) : c'est la feuille que l'auteur veut voir, avec sa classe,
## son XP et ses six caractéristiques.
## ⚠️ RIEN N'EST ÉCRIT : la fiche est seulement LUE (son palier de charge est recalculé en mémoire, jamais
## enregistré — le harnais ne sauvegarde aucune partie).
func _le_personnage() -> FicheEntite:
	if personnage.is_empty():
		return _le_guerrier()
	var chargee: Resource = load(personnage)
	if chargee is FicheEntite:
		return chargee as FicheEntite
	push_warning("Harnais de la fiche : %s n'est pas une fiche de personnage." % personnage)
	return _le_guerrier()


## Un personnage de niveau 3, de quoi remplir les trois colonnes — et de quoi VOIR les formes
## récentes : les trois nombres d'une caractéristique (valeur, modificateur, renfort), la
## dissimulation sous la RM, les résistances de sorts du d20, et les sigles de compétences.
func _le_guerrier() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Guerrier"
	perso.classe = GameConstants.Classes.BARDE
	perso.race = GameConstants.Races.HUMAIN
	perso.edition = GameConstants.EditionD20.EDITION_5
	perso.level = 3
	perso.pv_max = 30
	perso.pv_actuels = 22
	perso.force = 18
	perso.constitution = 14
	perso.dexterite = 12
	perso.intelligence = 10
	perso.sagesse = 11
	perso.chance = 9

	# ⭐ La DISSIMULATION : un pourcentage de chances de faire rater un coup, qui s'écrit sous son
	# sigle, JUSTE SOUS la RM — et même à zéro (c'est ce que l'auteur voulait voir).
	perso.dissimulation = 0

	# ⭐ LA BÉNÉDICTION : l'état que l'auteur avait sur sa fiche — un renfort qui modifie une
	# caractéristique de base, et que le « [+1] » vient donc annoncer.
	perso.appliquer_statut("blessing")

	# ⭐ LES SIGLES : le barde a la demi-maîtrise sur tout ce qu'il ne maîtrise pas (« D »), donc une
	# seule compétence maîtrisée suffit à faire voir le « M » à côté. Le degré est le SEUL sigle :
	# « hors classe » ne se dit plus (il ne change rien au calcul).
	var de_classe := perso.get_competences_de_classe()
	if de_classe.size() > 0:
		perso.definir_degre_competence(de_classe[0], FicheEntite.MAITRISE)

	# Un objet ÉQUIPÉ : la ligne « Sur Torse : … » du détail en a besoin pour exister.
	var cotte := _un_objet("Cotte de mailles naine", GameConstants.TypeItem.ARMURE, GameConstants.SlotType.TORSE, 150)
	cotte.poids = 12.5
	cotte.bonus_classe_armure = 4
	cotte.description = "Des mailles serrées, ajustées par un forgeron de la montagne."
	perso.equiper_item(cotte)

	# Le sac : deux noms très longs et un objet à dégâts, pour éprouver l'affichage.
	var hache := _un_objet("Greataxe", GameConstants.TypeItem.ARME, GameConstants.SlotType.DEUX_MAINS, 30)
	hache.poids = 7.0
	hache.description = "Heavy: small creatures have disadvantage on attack rolls with heavy weapons. A heavy weapon's size and bulk make it too large for a small creature to use effectively."
	perso.inventaire.append(hache)

	perso.inventaire.append(_un_objet("Greatsword of the Fallen Kings", GameConstants.TypeItem.ARME, GameConstants.SlotType.DEUX_MAINS, 240))
	perso.inventaire.append(_un_objet("Dague rouillée", GameConstants.TypeItem.ARME, GameConstants.SlotType.MAIN_G, 2))

	var potion := _un_objet("Potion de soins", GameConstants.TypeItem.CONSOMMABLE, GameConstants.SlotType.AUCUN, 50)
	potion.poids = 0.5
	potion.description = "Rend 2d4+2 points de vie."
	perso.inventaire.append(potion)

	# La réserve de la guilde : de quoi éprouver la fenêtre « Bourse d'équipe ».
	var butin := _un_objet("Écu de bois de Cendregarde", GameConstants.TypeItem.BOUCLIER, GameConstants.SlotType.MAIN_G, 12)
	butin.poids = 2.5
	GameState.ajouter_item_guilde(butin)
	GameState.ajouter_item_guilde(_un_objet("Perle noire", GameConstants.TypeItem.TRESOR, GameConstants.SlotType.AUCUN, 100))
	return perso


func _un_objet(nom: String, type: GameConstants.TypeItem, emplacement: GameConstants.SlotType, valeur: int) -> FicheItem:
	var item := FicheItem.new()
	item.nom = nom
	item.type = type
	item.emplacement = emplacement
	item.valeur_or = valeur
	item.poids = 1.0
	return item
