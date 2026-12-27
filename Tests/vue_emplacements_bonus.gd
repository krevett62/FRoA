extends Control

## ⭐⭐⭐⭐⭐ LA FORMULE, EN UNE LIGNE — CELLE DE L'AUTEUR, MOT POUR MOT (7 janv. 2027) :
##
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
##
## où `mod_incantation` est le modificateur de sa caractéristique d'incantation et `niveau_slot` le NIVEAU DU SORT (1 à 9).
## Elle s'écrit dans la classe (`formule_des_emplacements_bonus`) : vide, la règle est éteinte.
##
## LES TROIS TEMPS DU HARNAIS, ET C'EST LA CONSOLE QUI LES RACONTE :
##   1. AUCUNE FORMULE — l'état de ses classes aujourd'hui : la fiche se contente de la table de la classe ;
##   2. LA FORMULE EST ÉCRITE EN MÉMOIRE SEULEMENT (JAMAIS dans son .tres) : un personnage neuf, monté par LA PORTE DU
##      JEU, reçoit ses bonus — et ils ARRIVENT PLEINS, chaque niveau gardant son garde-fou (rien là où la classe n'a pas
##      déjà un emplacement) ;
##   3. LA CARACTÉRISTIQUE BOUGE EN DIRECT : on la baisse jusqu'au modificateur nul, puis on la remonte. La TABLE de la
##      classe ne bouge pas d'un iota — c'est le MAXIMUM qui suit, comme les PV suivent la Constitution — et ce qui a été
##      dépensé le reste (un objet qui change le modificateur en cours de journée se remplit au prochain repos).
##
## ⚠️ UN HARNAIS N'ÉCRIT JAMAIS DANS LES FICHES DU PROJET : dossier de sauvegardes, options et régions détournés vers le
## dossier d'essai, slot 8 — et la formule n'est écrite que dans la mémoire de cette exécution.

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"
## Le modificateur de l'exemple de l'auteur (« un personnage ayant +5 … aurait +2 slots de N1, et +1 slot de N2 à N5 »).
const MODIFICATEUR_MONTRÉ := 5
## ⭐⭐⭐⭐⭐ LA FORMULE QUE LE HARNAIS ÉCRIT, EN MÉMOIRE : c'est CELLE DE L'AUTEUR, mot pour mot (7 janv. 2027). Le harnais
## ne la recopie pas d'une classe — il la lui montre, puisqu'aucune de ses classes ne la porte encore.
const FORMULE_MONTRÉE := "max(0, (4 + mod_incantation - niveau_slot) / 4)"
## Ce qu'on cherche dans le catalogue : une classe qui lance (caractéristique d'incantation écrite) et dont la table
## d'emplacements a AU MOINS DEUX rangs remplis — le cas qui montre à la fois le bonus du premier rang et son plafond.
const RANGS_VOULUS := 2

var _def_classe: DefinitionClasse = null
var _perso: FicheEntite = null
var _fiche: PopupFichePerso = null
var _nom_stat := ""
var _niveau := 1
var _valeur_de_la_stat := 0


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais emplacements bonus"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"

	_def_classe = _une_classe_qui_lance()
	if _def_classe == null:
		print("⚠️ Aucune classe lanceuse à deux rangs d'emplacements dans le catalogue : rien à montrer.")
		return
	_nom_stat = FicheEntite.nom_stat_pour_ability(_def_classe.caracteristique_incantation)
	_valeur_de_la_stat = _valeur_pour_le_modificateur(MODIFICATEUR_MONTRÉ)
	_niveau = _le_niveau_a_deux_rangs(_def_classe)

	print("=== LA CLASSE DE LA FACE : %s (édition %s) ===" % [
		_def_classe.nom, GameConstants.get_nom_edition(_def_classe.edition)
	])
	print("  caractéristique d'incantation : %s · une valeur de %d donne %s" % [
		GameConstants.get_nom_caracteristique(_nom_stat), _valeur_de_la_stat,
		GameConstants.formater_modificateur(MODIFICATEUR_MONTRÉ)
	])
	print("  formule écrite dans la classe    : « %s »" % (
		"aucune (règle éteinte)" if _def_classe.formule_des_emplacements_bonus.is_empty()
		else _def_classe.formule_des_emplacements_bonus
	))
	print("  niveau montré                    : %d" % _niveau)

	# 1. LA RÈGLE TELLE QU'ELLE EST DANS SES DONNÉES — éteinte, le plus souvent.
	_dire_les_emplacements("1. LA RÈGLE EST ÉTEINTE (l'état de ses classes)", _monter_un_personnage())

	# 2. LA FORMULE ÉCRITE, EN MÉMOIRE SEULEMENT — et le personnage est monté APRÈS, donc ses bonus arrivent pleins.
	_def_classe.formule_des_emplacements_bonus = FORMULE_MONTRÉE
	print("\n--- la FORMULE DE L'AUTEUR est écrite sur la définition, en mémoire (aucun .tres n'est écrit) ---")
	print("    « %s »" % FORMULE_MONTRÉE)
	_perso = _monter_un_personnage()
	_dire_les_emplacements("2. LA RÈGLE ALLUMÉE — les bonus arrivent pleins", _perso)

	# ⚠️⚠️ QUELQUES SORTS DE SA CLASSE, SANS QUOI L'ONGLET DES SORTS N'ÉCRIT AUCUNE LIGNE D'EMPLACEMENTS : elle n'existe
	# que pour un lanceur qui a des sorts à lancer (« aucune capacité active » et l'en-tête disparaît — voir
	# popup_fiche_perso::_texte_onglet_sorts). Ils entrent par `apprendre_capacite`, le chemin d'un sort que la CLASSE
	# enseigne, et c'est la FICHE qui a dit lesquels lui sont proposables.
	print("  sorts appris pour la démonstration : %d" % _apprendre_des_sorts_de_sa_classe(_perso, 3))

	# 3. LA CARACTÉRISTIQUE BOUGE EN DIRECT. Le personnage est mis à l'écran AVANT qu'elle ne bouge, pour que l'onglet
	# des sorts montre l'état d'arrivée ; la console dit ensuite ce que les deux mouvements font au MAXIMUM.
	_mettre_le_personnage_a_l_ecran()
	_planifier(1.0, _montrer_les_sorts)
	_planifier(1.8, _faire_bouger_la_caracteristique)


func _planifier(secondes: float, geste: Callable) -> void:
	var attente := Timer.new()
	attente.wait_time = secondes
	attente.one_shot = true
	attente.timeout.connect(geste)
	add_child(attente)
	attente.start()


## ⭐⭐⭐ LE CŒUR DU POINT 3 : la caractéristique descend jusqu'au modificateur NUL, puis remonte — et RIEN de la table
## de la classe ne bouge. C'est la preuve que le bonus est une LECTURE (voir get_slots_max) et non une rangée de plus.
func _faire_bouger_la_caracteristique() -> void:
	print("\n--- la caractéristique bouge EN DIRECT (aucun repos, rien n'est réécrit) ---")
	var valeur_basse := _valeur_pour_le_modificateur(0)
	_perso.set(_nom_stat, valeur_basse)
	_dire_les_emplacements(
		"3a. caractéristique abaissée (%s = %d, modificateur nul)" % [_nom_stat, valeur_basse], _perso
	)
	_perso.set(_nom_stat, _valeur_de_la_stat)
	_dire_les_emplacements(
		"3b. caractéristique remontée (%s = %d)" % [_nom_stat, _valeur_de_la_stat], _perso
	)


## Ce que la fiche dit de ses emplacements, niveau de sort par niveau de sort : la LIGNE DE LA CLASSE (sa table, que le
## bonus ne touche jamais), le BONUS du modificateur, le MAXIMUM tel que la fiche le rend et ce qu'il en reste à dépenser.
func _dire_les_emplacements(moment: String, perso: FicheEntite) -> void:
	print("=== %s — %s, %s de niveau %d ===" % [
		moment, perso.nom, _def_classe.nom, perso.level
	])
	print("  modificateur lu par la fiche : %s (sur %s = %d)" % [
		GameConstants.formater_modificateur(perso.get_modificateur(_nom_stat)),
		_nom_stat, int(perso.get(_nom_stat))
	])
	# ⭐ LA LIGNE DE LA CLASSE (et de sa voie) POUR LE NIVEAU DU PERSONNAGE : c'est elle que le bonus vient augmenter, et
	# elle ne bouge JAMAIS — c'est le point du harnais. La garde du premier emplacement la relit telle quelle (voir
	# get_bonus_d_emplacements, qui lit `spell_slots_max` : la même ligne, sans le bonus).
	var ligne: Array = perso.get_emplacements_du_niveau(perso.level)
	print("  ligne d'emplacements de la fiche (classe + voie) au niveau %d : %s" % [perso.level, str(ligne)])
	var ecrit := ""
	for niveau in range(1, 10):
		var table: int = 0
		if niveau - 1 < ligne.size():
			table = int(ligne[niveau - 1])
		var bonus: int = perso.get_bonus_d_emplacements(niveau)
		var maximum: int = perso.get_slots_max(niveau)
		ecrit += "    N%d : classe %2d + bonus %2d = max %2d · à dépenser %d/%d\n" % [
			niveau, table, bonus, maximum, perso.get_slots_libres(niveau), maximum
		]
	print(ecrit.rstrip("\n"))


## ⭐⭐⭐⭐⭐ UNE CLASSE QUI LANCE, TROUVÉE PAR SA PROPRIÉTÉ (jamais par son identifiant) : du système de la partie, proposable
## au joueur, avec une caractéristique d'incantation ÉCRITE — sans elle il n'y a aucun modificateur à lire — et dont la
## table remplit au moins deux rangs, le cas qui montre le bonus du premier rang ET le plafond des suivants.
func _une_classe_qui_lance() -> DefinitionClasse:
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme():
		if not def_classe.proposable:
			continue
		if def_classe.caracteristique_incantation == GameConstants.Abilities.NONE:
			continue
		if _le_niveau_a_deux_rangs(def_classe) > 0:
			return def_classe
	return null


## ⭐ LES LIGNES D'EMPLACEMENTS D'UNE CLASSE, niveau par niveau (1 à 40), jusqu'à ce que la table se TAISE deux niveaux
## de suite. ⚠️ ON NE BORNE PAS PAR `niveau_max` : il vaut 0 dans ses fiches — c'est la table elle-même qui dit où elle
## s'arrête, et c'est la même lecture que le moteur fait (`DefinitionClasse.get_emplacements`, niveau par niveau).
func _les_lignes(de_la_classe: DefinitionClasse) -> Array:
	var lignes: Array = []
	var silences := 0
	var niveau := 1
	while silences < 2 and niveau <= 40:
		var ligne: Array[int] = de_la_classe.get_emplacements(niveau)
		var remplis := 0
		for valeur in ligne:
			if valeur > 0:
				remplis += 1
		if remplis == 0:
			silences += 1
		else:
			silences = 0
		lignes.append(ligne)
		niveau += 1
	return lignes


## Combien de rangs de sorts une ligne d'emplacements remplit.
func _les_rangs_remplis(ligne: Array) -> int:
	var remplis := 0
	for valeur in ligne:
		if int(valeur) > 0:
			remplis += 1
	return remplis


## Le plus PETIT niveau où la table de la classe remplit au moins deux rangs de sorts — celui que le harnais montre, pour
## rester près de la naissance (et parce que c'est là que le garde-fou du premier emplacement se voit le mieux). 0 quand
## la classe n'a jamais deux rangs d'emplacements : elle ne peut pas montrer la règle, le harnais en cherche une autre.
func _le_niveau_a_deux_rangs(de_la_classe: DefinitionClasse) -> int:
	var niveau := 1
	for ligne in _les_lignes(de_la_classe):
		if _les_rangs_remplis(ligne) >= RANGS_VOULUS:
			return niveau
		niveau += 1
	return 0


## La valeur de caractéristique qui donne ce modificateur — CHERCHÉE AVEC LE LECTEUR DE LA FICHE, jamais recopiée : les
## éditions n'ont pas la même table de modificateurs, et c'est la fiche qui décide laquelle parle.
func _valeur_pour_le_modificateur(modificateur_voulu: int) -> int:
	var sonde := FicheEntite.new()
	sonde.race = GameConstants.Races.HUMAIN
	sonde.appliquer_race()
	for valeur in range(3, 61):
		sonde.set(_nom_stat, valeur)
		if sonde.get_modificateur(_nom_stat) >= modificateur_voulu:
			return valeur
	return 20


## Un personnage de la classe de la face, monté PAR LA PORTE DU JEU : `appliquer_definition_classe` donne ce que sa classe
## accorde, puis chaque montée passe par `augmenter_niveau` — et la caractéristique d'incantation est posée AVANT, sans
## quoi les bonus n'arriveraient pas avec la naissance (voir FicheEntite._ajuster_emplacements).
func _monter_un_personnage() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = _def_classe.id
	perso.race = GameConstants.Races.HUMAIN
	perso.appliquer_race()
	perso.set(_nom_stat, _valeur_de_la_stat)
	perso.pv_max = 10
	perso.pv_actuels = 10
	perso.appliquer_definition_classe()
	while perso.level < _niveau:
		perso.augmenter_niveau()
	return perso


## Le personnage à l'écran, par la même porte que le jeu (guilde, équipe active) : la fiche s'ouvre sur lui.
func _mettre_le_personnage_a_l_ecran() -> void:
	GameState.guilde_personnages.append(_perso)
	var equipe := GameState.creer_equipe("Les emplacements bonus")
	GameState.ajouter_membre(equipe, _perso)
	GameState.definir_equipe_active(equipe)

	_fiche = (load(CHEMIN_FICHE) as PackedScene).instantiate() as PopupFichePerso
	add_child(_fiche)
	_fiche.ouvrir(_perso)


## ⭐⭐⭐ QUELQUES SORTS DE SA CLASSE, TROUVÉS PAR LA PORTE DE LA FICHE ELLE-MÊME (`_ajouter_candidat`) : c'est elle qui
## sait ce qui lui est proposable (édition, appartenance à la classe, effets réels, emplacement du niveau). Ils entrent
## ensuite par `apprendre_capacite`, le chemin d'un sort que la CLASSE enseigne.
##
## ⚠️⚠️ POURQUOI LA DÉMONSTRATION EN A BESOIN : la ligne des emplacements (« N1 : 6/6 ») est écrite dans l'EN-TÊTE de
## l'onglet des sorts, et cet en-tête n'existe que pour un lanceur qui a des sorts à lancer — un grimoire vide affiche
## « aucune capacité active », sans une seule ligne d'emplacements (voir popup_fiche_perso::_texte_onglet_sorts).
func _apprendre_des_sorts_de_sa_classe(perso: FicheEntite, combien: int) -> int:
	var appris := 0
	for cap in CatalogueCapacites.get_par_categorie("Sort", _def_classe.systeme):
		if appris >= combien:
			break
		var candidats: Array[FicheCapacite] = []
		perso._ajouter_candidat(candidats, cap, perso.get_capacites_connues())
		if candidats.is_empty():
			continue
		if perso.apprendre_capacite(cap.get_identifiant()) != null:
			appris += 1
	return appris


## L'onglet des sorts, où la fiche écrit ses emplacements (« N1 : X/Y ») — c'est là que le bonus se lit à l'écran.
func _montrer_les_sorts() -> void:
	for enfant in _fiche.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text.to_lower().begins_with("sorts"):
			bouton.pressed.emit()
			print("--- la fiche est montrée sur ses sorts (ligne des emplacements) ---")
			return
	print("⚠️ L'onglet des sorts n'a pas été trouvé.")
