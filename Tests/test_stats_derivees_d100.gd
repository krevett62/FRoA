extends Node

## LES QUATRE STATISTIQUES DÉRIVÉES DU d100 : Att, Mag, Def, Mdf.
##
## Le classeur d'origine ne fait pas attaquer avec la Force : chaque fiche porte quatre valeurs
## DÉRIVÉES, chacune partant d'une caractéristique et recevant en plus les bonus de
## l'équipement (les colonnes E- de Party data). Il n'y a pas de classe d'armure dans ce
## système : `ParametresD100.stat_defense` vaut « defense ».
##
## ⚠️ « attaque » existe dans les DEUX systèmes mais ne s'y calcule pas pareil : table de la
## classe en d20, Force en d100. Ce fichier suit donc le système EN PLACE (même méthode que
## Tests/test_configuration.gd pour PV_MAX_AU_NIVEAU_1) : il passe dans les deux cas, et le
## jour où la partie passera en d100, il vérifiera réellement la branche d100.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Une fiche aux caractéristiques choisies (le reste à 10).
func _fiche(force: int, constitution: int, intelligence: int, mental: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.force = force
	perso.constitution = constitution
	perso.intelligence = intelligence
	perso.mental = mental
	return perso


## ==============================================================================
## 1. LA DÉRIVATION ELLE-MÊME
## ==============================================================================

func test_les_derivations_du_classeur() -> void:
	_debut("Att = For, Mag = Int, Def = Con, Mdf = Men")

	# La table de dérivation, telle que le classeur la donne
	_egal(GameConstants.get_source_stat_derivee("attaque"), "force", "L'attaque part de la Force")
	_egal(GameConstants.get_source_stat_derivee("magie"), "intelligence", "La magie part de l'Intelligence")
	_egal(GameConstants.get_source_stat_derivee("defense"), "constitution", "La défense part de la Constitution")
	_egal(GameConstants.get_source_stat_derivee("mdf"), "mental", "La défense magique part du Mental")
	_egal(GameConstants.get_source_stat_derivee("force"), "", "Une caractéristique n'est pas une dérivée")

	# Chaque dérivée est une caractéristique du moteur (rien d'inventé)
	for cle in GameConstants.STATS_DERIVEES_D100:
		_verifier(
			GameConstants.STATS_DERIVEES_D100[cle] in GameConstants.CARACTERISTIQUES,
			"« %s » part bien d'une caractéristique du moteur" % cle
		)

	# Les noms affichés. ⚠️ ILS SUIVENT LE SYSTÈME EN PLACE, comme tout ce fichier : en SRPG le Mdf s'écrit
	# « Résistance », ailleurs « Défense magique ». On demande donc à la table du système ce qu'elle dit,
	# au lieu d'écrire un libellé en dur — les mots appartiennent à l'auteur et changeront sans que ce
	# fichier bronche. (C'est Tests/test_stats_derivees_par_systeme.gd qui vérifie le mécanisme des deux.)
	var mots_du_moment: Dictionary = GameConstants.NOMS_STATS_DERIVEES_SRPG \
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.SRPG \
			else GameConstants.NOMS_STATS_DERIVEES_D100
	_egal(
		GameConstants.get_nom_stat_derivee("mdf"), Traduction.texte(str(mots_du_moment["mdf"])),
		"Le Mdf s'affiche en clair"
	)
	_egal(
		GameConstants.get_nom_stat_derivee("magie"), Traduction.texte(str(mots_du_moment["magie"])),
		"La Magie aussi"
	)
	_egal(GameConstants.get_nom_stat_derivee("inconnu"), "inconnu", "Un nom inconnu se rend tel quel")

	# Sur une fiche : une dérivée vaut exactement la caractéristique dont elle part
	var perso := _fiche(12, 7, 9, 6)
	_egal(perso.get_stat_totale("magie"), 9, "Mag vaut l'Intelligence de la fiche")
	_egal(perso.get_stat_totale("defense"), 7, "Def vaut la Constitution de la fiche")
	_egal(perso.get_stat_totale("mdf"), 6, "Mdf vaut le Mental de la fiche")

	# « attaque » suit le système de la partie (et le dit)
	if GameConstants.SYSTEME_DE_REGLES == GameConstants.SystemeRegles.D100:
		_egal(perso.get_stat_totale("attaque"), 12, "En d100, l'Attaque vaut la Force")
	else:
		# ⚠️ La fiche est mise en 3e édition : c'est celle qui n'ajoute AUCUN terme de niveau, donc
		# l'Attaque y vaut exactement le champ écrit par la classe (0 ici). Les trois éditions ont
		# leur propre fichier (Tests/test_editions_d20.gd).
		# ⭐⭐⭐⭐⭐ ET ELLE LE DIT (`terme_attaque = "0"`) : depuis le 5 janv. 2027 le terme est une DONNÉE,
		# portée par la classe et la fiche — et une fiche muette suit sa CLASSE, qui est ici celle de la
		# fiche nue (MONSTRE, celle par défaut), laquelle porte la maîtrise.
		perso.edition = GameConstants.EditionD20.EDITION_3
		perso.terme_attaque = "0"
		_egal(perso.get_stat_totale("attaque"), 0, "En d20, l'Attaque vient de la table de la classe")
	_egal(perso.get_stat_totale("classe_armure"), 10, "La classe d'armure reste celle du d20")

	_fin("Att = For, Mag = Int, Def = Con, Mdf = Men")


## ==============================================================================
## 2. L'ÉQUIPEMENT S'AJOUTE À LA DÉRIVÉE, PAS SEULEMENT À LA CARACTÉRISTIQUE
## ==============================================================================

func test_l_equipement_des_derivees() -> void:
	_debut("L'équipement peut renforcer une dérivée sans toucher à sa caractéristique")

	# Le cas du classeur : chez Alys, Def 11 = Con 6 + E-Def 5. Une armure ajoute à la
	# DÉFENSE (bonus_classe_armure), pas à la Constitution.
	var perso := _fiche(10, 6, 10, 10)
	var armure := FicheItem.new()
	armure.nom = "Cotte de mailles"
	armure.bonus_classe_armure = 5
	perso.equipement[GameConstants.SlotType.TORSE] = armure

	_egal(perso.get_stat_totale("defense"), 11, "Def = Con 6 + E-Def 5 (l'exemple du classeur)")
	_egal(perso.get_stat_totale("constitution"), 6, "…et la Constitution n'a pas bougé")

	# Une arme ou un objet qui touche mieux sans donner de Force : E-Att, distinct de E-For
	var gantelets := FicheItem.new()
	gantelets.nom = "Gantelets du tueur"
	gantelets.bonus_attaque = 2
	gantelets.bonus_force = 1
	gantelets.bonus_magie = 3
	gantelets.bonus_mdf = 4
	perso.equipement[GameConstants.SlotType.MAIN_D] = gantelets

	_egal(perso.get_stat_totale("force"), 11, "La Force gagne son propre bonus")
	_egal(perso.get_stat_totale("magie"), 13, "La Magie gagne E-Mag (Int 10 + 3)")
	_egal(perso.get_stat_totale("mdf"), 14, "Le Mdf gagne E-Mdf (Men 10 + 4)")
	if GameConstants.SYSTEME_DE_REGLES == GameConstants.SystemeRegles.D100:
		_egal(perso.get_stat_totale("attaque"), 13, "En d100 : E-For + E-Att comptent (For 11 + 2)")

	# Les bonus d'objet s'affichent (E-Mag / E-Mdf ont leur libellé)
	var texte := gantelets.get_bonus_texte()
	_verifier(texte.contains("MAG +3") and texte.contains("MDF +4"), "Les dérivées s'affichent : %s" % texte)

	_fin("L'équipement peut renforcer une dérivée sans toucher à sa caractéristique")


## ==============================================================================
## 3. (RETIRÉ) LES RÈGLES DU d100 S'EN SERVAIENT
## ==============================================================================
##
## ⚠️⚠️ ESSAI RETIRÉ LE 24 déc. 2026, SUR VERDICT DE L'AUTEUR (« c'est ok on ne touche à rien ! »),
## et non rafistolé. Il affirmait que les règles du d100 lisent la défense et l'attaque par leur nom
## de FICHE (« Con + armure » = 11, « attaque » = 15). C'était vrai tant qu'une attaque SANS pouvoir
## passait par ces noms ; depuis la décision de l'auteur — `parametres_de(null)` →
## `parametres_de_l_attaque_de_base()`, constantes `ATTAQUE_DE_BASE_STAT_*` — la paire de touche d'une
## attaque de base est DEXTÉRITÉ / AGILITÉ. Mesuré, sans capacité, dans les TROIS systèmes :
## `bonus_attaque` rend la Dextérité de la fiche (10) et `valeur_defense` son Agilité (10), quand la
## fiche dit 15 (Force) et 11 (Con 6 + armure 5). L'essai ne pouvait donc plus passer qu'en mentant
## sur la règle : il n'a plus sa place ici.


## ==============================================================================
## 4. LES ÉTATS PEUVENT VISER UNE DÉRIVÉE
## ==============================================================================

func test_les_etats_sur_les_derivees() -> void:
	_debut("Un buff ou un debuff peut viser une statistique dérivée")

	var perso := _fiche(10, 10, 10, 10)
	var magie_avant := perso.get_stat_totale("magie")

	# Un BUFF de Magie : le toucher magique monte, l'Intelligence ne bouge pas — c'est
	# exactement ce que séparent les colonnes EffAtt / EffBon du classeur.
	var buff := EffetCapacite.new()
	buff.type = GameConstants.Effect.BOOST
	buff.cible_stat = GameConstants.EffectTarget.MAGIE
	perso.ajouter_etat("Bénédiction", buff, 3)
	_egal(perso.get_stat_totale("magie"), magie_avant + 3, "La Magie gagne le buff")
	_egal(perso.get_stat_totale("intelligence"), 10, "…sans que l'Intelligence bouge")

	# Un DEBUFF de Défense
	var malus := EffetCapacite.new()
	malus.type = GameConstants.Effect.CURSE
	malus.cible_stat = GameConstants.EffectTarget.DEFENSE
	perso.ajouter_etat("Malédiction", malus, 2)
	_egal(perso.get_stat_totale("defense"), 8, "La Défense subit le debuff (Con 10 − 2)")

	# L'Attaque : elle se renforce sans que la Force bouge (et inversement)
	var attaque_avant := perso.get_stat_totale("attaque")
	var bravoure := EffetCapacite.new()
	bravoure.type = GameConstants.Effect.BOOST
	bravoure.cible_stat = GameConstants.EffectTarget.ATTAQUE
	perso.ajouter_etat("Bravoure", bravoure, 2)
	_egal(perso.get_stat_totale("attaque"), attaque_avant + 2, "L'Attaque gagne le buff")
	_egal(perso.get_stat_totale("force"), 10, "…et la Force ne bouge pas")

	# La défense magique aussi
	var mdf_avant := perso.get_stat_totale("mdf")
	var bouclier := EffetCapacite.new()
	bouclier.type = GameConstants.Effect.BOOST
	bouclier.cible_stat = GameConstants.EffectTarget.MDF
	perso.ajouter_etat("Barrière", bouclier, 4)
	_egal(perso.get_stat_totale("mdf"), mdf_avant + 4, "Le Mdf gagne le buff")

	# ⚠️ Un effet « toutes les caractéristiques » touche les CARACTÉRISTIQUES, et la dérivée
	# suit par construction : elle ne doit donc pas être comptée deux fois.
	var tous := EffetCapacite.new()
	tous.type = GameConstants.Effect.BOOST
	tous.cible_stat = GameConstants.EffectTarget.ALL_STATS
	perso.ajouter_etat("Grâce", tous, 1)
	_egal(perso.get_stat_totale("force"), 11, "Toutes les caractéristiques gagnent 1")
	_egal(
		perso.get_stat_totale("magie"), magie_avant + 4,
		"La Magie suit l'Intelligence (+1) et garde son propre buff (+3), sans double compte"
	)

	_fin("Un buff ou un debuff peut viser une statistique dérivée")


## ==============================================================================
## 5. L'AFFICHAGE SUIT LE SYSTÈME
## ==============================================================================

func test_l_affichage_de_la_fiche() -> void:
	_debut("La fiche de personnage affiche les statistiques de son système")

	# Le popup se teste sans sa scène : seule sa mise en forme nous intéresse ici.
	var popup := PopupFichePerso.new()
	popup.perso_actuel = _fiche(12, 8, 9, 7)

	var fiche := popup._texte_onglet_caracteristiques()
	var status := popup._texte_onglet_status()

	# La vérité du système est dans GameState (GameConstants ne porte qu'un défaut) : c'est ce
	# que la fiche lit, c'est donc ce que le test doit interroger.
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		_verifier(fiche.contains("Att : 12"), "L'Attaque affichée est la Force de la fiche")
		_verifier(fiche.contains("Mag : 9"), "La Magie vient de l'Intelligence")
		_verifier(fiche.contains("Déf : 8"), "La Défense vient de la Constitution")
		_verifier(fiche.contains("Mdf : 7"), "Le Mdf vient du Mental")
		_verifier(not fiche.contains("CA :"), "Le d100 n'affiche pas de classe d'armure")
		_verifier(not fiche.contains("VIG "), "…ni de défenses de sauvegarde, qui n'existent pas")
		_verifier(fiche.contains("RM : ") and fiche.contains(" %"), "La RM s'affiche en pourcentage")
		_verifier(
			not status.contains("SR :") and not fiche.contains("SR :"),
			"Ni Status ni Caractéristiques n'ont d'en-tête SR/PEN en d100"
		)
		_verifier(not status.contains("RÉDUCTIONS"), "…et pas de réductions non plus")
	else:
		_verifier(fiche.contains("CA : 10"), "Le d20 affiche sa classe d'armure")
		_verifier(fiche.contains("Attaque :"), "…et son bonus d'attaque")
		_verifier(not fiche.contains("Déf :"), "Le d20 n'affiche pas les dérivées du d100")
		_verifier(fiche.contains("VIG "), "Les trois défenses de sauvegarde suivent la CA")
		_verifier(fiche.contains("RM : ") and fiche.contains(" %"), "La RM s'affiche en pourcentage")
		# ⭐ Les résistances de SORTS du d20 vivent désormais sous la RM, sur Caractéristiques : elles
		# ont quitté Status, où elles ouvraient l'onglet.
		_verifier(
			fiche.contains("SR :") and fiche.contains("PEN :"),
			"Caractéristiques porte SR et PEN, sous la RM"
		)
		_verifier(fiche.contains("DR :") and fiche.contains("ER :"), "…puis DR et ER")
		_verifier(not status.contains("SR :"), "…et Status ne les répète plus")
		_verifier(not status.contains("CA :"), "La CA ne se répète pas dans Status")
		_verifier(status.contains("RÉDUCTIONS"), "…qui garde les réductions")

	# La réserve de magie porte le nom de son système, comme partout ailleurs
	if popup.perso_actuel.mp_max > 0:
		_verifier(
			fiche.contains(GameConstants.get_nom_reserve_magie()),
			"La réserve s'appelle %s" % GameConstants.get_nom_reserve_magie()
		)

	# Le popup est un Node, pas une Resource : sans cette libération explicite, il survit à la
	# fin du test et Godot le signale (« resources still in use at exit »).
	popup.perso_actuel = null
	popup.free()

	_fin("La fiche de personnage affiche les statistiques de son système")


## ==============================================================================
## ON NE CUMULE PAS DEUX RENFORTS SUR LA MÊME VALEUR
## ==============================================================================

## Pose un renfort (ou un malus, si la valeur est négative) : c'est exactement ce que le combat
## fait quand il applique un pouvoir du classeur (voir ParametresD100.effet_du_classeur).
func _renforcer(perso: FicheEntite, cible: GameConstants.EffectTarget, valeur: int, nom: String) -> void:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST if valeur >= 0 else GameConstants.Effect.CURSE
	effet.cible_stat = cible
	effet.formule = str(absi(valeur))
	perso.ajouter_etat(nom, effet, absi(valeur), -1, "", true)


## ⭐ SUR UNE VALEUR, SEUL LE MEILLEUR COMPTE : deux renforts sur la Dextérité ne font pas +5 +8,
## mais +8. C'est la règle du classeur, qui ne tient qu'UNE cellule par statistique (les colonnes
## « M-<stat> » de sa Battle sheet) et l'efface avant d'en reposer une autre. Deux valeurs
## DIFFÉRENTES s'additionnent, un renfort l'emporte sur un malus qui vise la même valeur, et les
## DONS (les capacités passives) s'ajoutent toujours : ce sont des sources fixes, pas des buffs.
func test_on_ne_cumule_pas_deux_renforts() -> void:
	_debut("Deux renforts sur la même valeur ne se cumulent pas")

	var perso := FicheEntite.new()
	perso.nom = "Hahn"
	perso.dexterite = 20
	perso.force = 20
	_egal(perso.get_stat_totale("dexterite"), 20, "Au départ, la Dextérité, c'est sa base")

	# Deux renforts sur la MÊME statistique : le meilleur compte, jamais leur somme.
	_renforcer(perso, GameConstants.EffectTarget.DEX, 5, "Vision faible")
	_egal(perso.get_stat_totale("dexterite"), 25, "Un premier renfort s'applique")
	_renforcer(perso, GameConstants.EffectTarget.DEX, 8, "Vision forte")
	_egal(perso.get_stat_totale("dexterite"), 28, "Le plus fort REMPLACE le premier (+8, pas +13)")

	# Un renfort qui vise une AUTRE statistique s'additionne normalement.
	_renforcer(perso, GameConstants.EffectTarget.FOR, 3, "WarCry")
	_egal(perso.get_stat_totale("force"), 23, "Une autre statistique s'additionne")
	_egal(perso.get_stat_totale("dexterite"), 28, "…et la Dextérité ne bouge pas")

	# « Toutes les caractéristiques » visite CHACUNE d'elles : le meilleur des deux s'applique.
	_renforcer(perso, GameConstants.EffectTarget.ALL_STATS, 12, "Reinforce")
	_egal(perso.get_stat_totale("dexterite"), 32,
		"Un renfort global compte comme visant la Dextérité : +12, pas +8 +12")
	_egal(perso.get_stat_totale("force"), 32,
		"…et pour la Force, +12 remplace le +3, sans s'y ajouter")

	# ⭐ ET C'EST LE DERNIER POSÉ QUI COMMANDE : « on utilise le timestamp, le dernier s'applique ».
	# Un malus posé après un renfort l'emporte donc, même plus faible : le renfort tombe.
	_renforcer(perso, GameConstants.EffectTarget.DEX, -8, "Flash")
	_egal(perso.get_stat_totale("dexterite"), 12, "Un malus posé en DERNIER s'applique : 20 − 8")
	_egal(perso.get_stat_totale("force"), 32, "…mais il ne touche que la Dextérité")

	# Reposer le renfort le remet en tête : c'est encore le dernier qui commande.
	_renforcer(perso, GameConstants.EffectTarget.ALL_STATS, 12, "Reinforce")
	_egal(perso.get_stat_totale("dexterite"), 32, "Un renfort reposé reprend la main (+12)")

	# Entre deux malus, c'est le PIRE qui compte — le plus fort de la famille du dernier posé.
	_renforcer(perso, GameConstants.EffectTarget.DEX, -3, "Malheur")
	_renforcer(perso, GameConstants.EffectTarget.DEX, -9, "Grand malheur")
	_egal(perso.get_stat_totale("dexterite"), 11, "Deux malus : le pire gagne (20 − 9)")
	_renforcer(perso, GameConstants.EffectTarget.ALL_STATS, 12, "Reinforce")
	_egal(perso.get_stat_totale("dexterite"), 32, "…et un renfort les efface tous les deux")

	# Les DONS, eux, s'ADDITIONNENT : ce sont des sources fixes et permanentes.
	var don := FicheCapacite.new()
	don.nom = "Peau de pierre"
	don.type = GameConstants.TypeCapacite.PASSIF
	var don_effet := EffetCapacite.new()
	don_effet.type = GameConstants.Effect.BOOST
	don_effet.cible_stat = GameConstants.EffectTarget.DEX
	don_effet.formule = "2"
	don.effets.append(don_effet)
	perso.dons.append(don)
	_egal(perso.get_stat_totale("dexterite"), 34, "Un don s'ajoute au meilleur des états (+2)")

	_fin("Deux renforts sur la même valeur ne se cumulent pas")
