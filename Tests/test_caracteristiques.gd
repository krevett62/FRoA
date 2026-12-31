extends Node

## LES DIX CARACTÉRISTIQUES DU MOTEUR.
##
## Le moteur en porte dix (GameConstants.CARACTERISTIQUES) : une fiche de personnage comme de
## monstre les a toutes, même si son système n'en lit que six. C'est ce qui permet au même
## objet, à la même sauvegarde et au même journal de servir en d20 comme en d100.
##
## Chaque SYSTÈME choisit les siennes (STATS_SYSTEME_D20 / _D100) : c'est cette liste qui
## décide de ce qu'affiche la fiche, de ce que tire la création, et de ce que lisent les
## règles. Ce fichier vérifie les trois étages : les tables, la fiche (base + objet + état),
## et les écrans qui les listent.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ (11 déc. 2026) : la MÉTHODE et la PUISSANCE de création sont
## désormais des réglages du JOUEUR (voir Engine/jeu/options.gd), et ils passent AVANT ce que la
## configuration du jeu annonce. Sans cette ligne, ce fichier échouerait dès que l'auteur a choisi un tirage
## dans son menu — le piège qui a déjà fait tomber quatorze suites avec le mode de sauvegarde.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_creation.cfg"


func _debut(nom_test: String) -> void:
	echecs.clear()
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	Options.chemin = Options.CHEMIN_DEFAUT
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


func _soldat(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.force = 14
	perso.dexterite = 12
	return perso


## ==============================================================================
## 1. LES TABLES
## ==============================================================================

func test_les_dix_caracteristiques() -> void:
	_debut("Le moteur porte dix caractéristiques, toutes nommées et abrégées")

	_egal(GameConstants.CARACTERISTIQUES.size(), 10, "Dix caractéristiques")

	var vues := {}
	var cobaye := FicheEntite.new()
	for cle in GameConstants.CARACTERISTIQUES:
		_verifier(not vues.has(cle), "« %s » n'apparaît qu'une fois" % cle)
		vues[cle] = true
		_verifier(not GameConstants.get_abrege_stat(cle).is_empty(), "%s a une abréviation" % cle)
		_verifier(GameConstants.get_nom_caracteristique(cle) != cle, "%s a un nom affiché" % cle)
		# La fiche la porte vraiment : on l'écrit et on la relit par les deux chemins
		cobaye.set(cle, 15)
		_egal(cobaye.get(cle), 15, "Une fiche porte la caractéristique %s" % cle)
		_egal(cobaye.get_stat_totale(cle), 15, "…et get_stat_totale la rend aussi (%s)" % cle)
		cobaye.set(cle, 10)

	# Les quatre venues avec le d100, nommément
	for cle in ["agilite", "mental", "stat_9", "stat_10"]:
		_verifier(GameConstants.CARACTERISTIQUES.has(cle), "Le moteur porte « %s »" % cle)
	_egal(GameConstants.get_nom_caracteristique("agilite"), "Agilité", "Le nom de l'Agilité")
	_egal(GameConstants.get_nom_caracteristique("mental"), "Mental", "Le nom du Mental")
	_egal(
		GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.AGI), "Agilité",
		"Un effet sait viser l'Agilité"
	)

	_fin("Le moteur porte dix caractéristiques, toutes nommées et abrégées")


## ==============================================================================
## 2. LES CARACTÉRISTIQUES PAR SYSTÈME
## ==============================================================================

func test_les_caracteristiques_par_systeme() -> void:
	_debut("Chaque système a ses six caractéristiques, et ce ne sont pas les mêmes")

	var d20 := GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.D20)
	var d100 := GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.D100)

	_egal(d20.size(), 6, "Six caractéristiques en d20")
	_egal(d100.size(), 6, "Six en d100")
	_egal(d20, GameConstants.STATS_SYSTEME_D20, "get_stats_du_systeme rend bien la table du d20")
	_egal(d100, GameConstants.STATS_SYSTEME_D100, "…et celle du d100")

	_verifier(d20.has("sagesse") and d20.has("chance"), "Le d20 lit Sagesse et Chance")
	_verifier(not d20.has("agilite") and not d20.has("mental"), "…et ignore Agilité et Mental")
	_verifier(d100.has("agilite") and d100.has("mental"), "Le d100 lit Agilité et Mental")
	_verifier(not d100.has("sagesse") and not d100.has("chance"), "…et se passe de Sagesse et de Chance")

	for cle in d20 + d100:
		_verifier(GameConstants.CARACTERISTIQUES.has(cle), "« %s » fait partie des dix" % cle)

	# Les réserves ne sont dans aucune liste : elles attendent leur nom.
	for reserve in ["stat_9", "stat_10"]:
		_verifier(not d20.has(reserve), "Le d20 ne lit pas encore « %s »" % reserve)
		_verifier(not d100.has(reserve), "Le d100 non plus" )

	# Et la création tire celles du système de la partie, avec leurs noms.
	var cles := CreationPersonnage.get_stats_cles()
	_egal(cles, GameConstants.get_stats_du_systeme(GameState.systeme_de_regles), "La création suit le système du jeu")
	_egal(CreationPersonnage.get_stats_noms().size(), cles.size(), "Chaque caractéristique a son nom affiché")

	var tirage := CreationPersonnage.rouler_repartition()
	_egal(tirage.stats.size(), cles.size(), "Le tirage porte sur exactement ces caractéristiques")
	for cle in cles:
		_verifier(tirage.stats.has(cle), "Le tirage comprend %s" % cle)

	_fin("Chaque système a ses six caractéristiques, et ce ne sont pas les mêmes")


## ==============================================================================
## 3. LA FICHE : BASE + MATÉRIEL + ÉTATS
## ==============================================================================

func test_les_caracteristiques_de_la_fiche() -> void:
	_debut("Une fiche additionne sa base, son matériel et ses états")

	var perso := FicheEntite.new()
	perso.agilite = 14
	perso.mental = 12
	_egal(perso.get_stat_totale("agilite"), 14, "L'Agilité de base")
	_egal(perso.get_stat_totale("mental"), 12, "Le Mental de base")
	_egal(perso.get_stat_totale("stat_9"), 10, "Une réserve part à 10, comme les autres caractéristiques")
	_egal(perso.get_modificateur("agilite"), 2, "Agilité 14 -> +2")

	var gants := FicheItem.new()
	gants.nom = "Gants du chat"
	gants.emplacement = GameConstants.SlotType.ANNEAU_D
	gants.bonus_agilite = 3
	gants.bonus_mental = -2
	var resultat := perso.equiper_item(gants)
	_verifier(bool(resultat.get("succes", false)), "L'objet s'équipe (%s)" % resultat.get("message", ""))
	_egal(perso.get_stat_totale("agilite"), 17, "Le bonus d'Agilité de l'objet compte")
	_egal(perso.get_stat_totale("mental"), 10, "Un malus de Mental compte aussi")
	_egal(perso.get_stat_totale("force"), 10, "…sans toucher aux autres caractéristiques")
	_verifier(gants.get_bonus_texte().contains("AGI +3"), "Le résumé de l'objet nomme AGI : %s" % gants.get_bonus_texte())
	_verifier(gants.get_bonus_texte().contains("MEN -2"), "…et MEN")

	# ⭐ UNE CARACTÉRISTIQUE s'affaiblit par un état qui vise « toutes les caractéristiques » — un
	# poison, une malédiction. C'est ce qui prouve que _est_caracteristique() connaît les nouvelles.
	# (La fatigue, elle, ne touche QUE les jets : elle gêne les gestes sans affaiblir le corps —
	# voir test_fatigue.)
	var agilite_avant := perso.get_stat_totale("agilite")
	var affaiblissement := EffetCapacite.new()
	affaiblissement.type = GameConstants.Effect.CURSE
	affaiblissement.cible_stat = GameConstants.EffectTarget.ALL_STATS
	affaiblissement.formule = "2"
	perso.appliquer_effet_hors_combat(affaiblissement, "Essai")
	_egal(perso.get_stat_totale("agilite"), agilite_avant - 2, "« Toutes les caractéristiques » baisse l'Agilité")
	_egal(perso.get_stat_totale("stat_9"), 8, "…et jusqu'aux réserves")
	_egal(perso.get_stat_totale("force"), 8, "…sans oublier les caractéristiques classiques")
	perso.retirer_etats_de_source("Essai")

	_fin("Une fiche additionne sa base, son matériel et ses états")


## ==============================================================================
## 4. LES ÉCRANS
## ==============================================================================

func test_les_ecrans_listent_les_bonnes() -> void:
	_debut("La fiche affiche les caractéristiques du système de la partie")

	var affichees: Array = PopupFichePerso.get_caracteristiques_affichees()
	_egal(affichees.size(), 6, "Six lignes, exactement les caractéristiques du système")

	var du_systeme := GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles())
	_egal(du_systeme.size(), 6, "Six caractéristiques pour le système du jeu")
	for i in range(du_systeme.size()):
		_egal(affichees[i][1], du_systeme[i], "Ligne %d : la caractéristique du système" % i)
		_egal(affichees[i][0], GameConstants.get_abrege_stat(du_systeme[i]), "…sous son abréviation")

	# ⚠️ Les défenses ne SONT PLUS dans cette liste, et c'est volontaire : elles ne se lisent pas
	# comme un nombre nu. Les sauvegardes du d20 s'écrivent « +3 (13) » et la RM est un
	# pourcentage — c'est la fiche qui les écrit, chacune à sa place.
	# ⭐⭐⭐ ET ELLES SE LISENT AUX DEUX SOURCES QUI LES DÉTIENNENT, au lieu d'être recopiées ici
	# (24 déc. 2026) : l'ORDRE est celui des RÈGLES (`ReglesD20.DEFENSES_DE_SAUVEGARDE`) et les MOTS ceux du
	# CATALOGUE (`GameConstants.get_abrege_defense_de_sauvegarde`) — c'est exactement ce qui permet à la fiche
	# d'ADVERSAIRE d'écrire les trois mêmes lignes sans reprendre ceux de cet écran.
	var defenses: Array = PopupFichePerso.get_defenses_de_sauvegarde()
	_egal(defenses.size(), ReglesD20.DEFENSES_DE_SAUVEGARDE.size(), "Les trois défenses de sauvegarde du d20")
	_egal(defenses[0][1], ReglesD20.DEFENSES_DE_SAUVEGARDE[0], "…la première est celle que les règles nomment en premier")
	_egal(
		defenses[0][0], GameConstants.get_abrege_defense_de_sauvegarde(defenses[0][1]),
		"…et elle porte l'abréviation du catalogue"
	)

	_fin("La fiche affiche les caractéristiques du système de la partie")


## ==============================================================================
## 5. LE d100 LIT LA VRAIE AGILITÉ
## ==============================================================================

func test_le_d100_lit_l_agilite() -> void:
	_debut("Le d100 lit l'Agilité, et non la Dextérité")

	_egal(ReglesD100.STAT_AGILITE, "agilite", "Le d100 nomme la vraie Agilité")
	var regles := ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D100)
	_verifier(regles is ReglesD100, "Le système d100 se construit")

	var gauche := FicheEntite.new()
	var vif := FicheEntite.new()
	vif.agilite = 20
	# En d100, la caractéristique d'une compétence est prise comme un TOUT : sa valeur brute pèse sur le
	# seuil, sans passer par le modificateur du d20.
	var stat_competence := GameConstants.get_stat_caracteristique_competence("perception")
	vif.set(stat_competence, 20)
	_verifier(
		regles.seuil_competence(vif, "perception") > regles.seuil_competence(gauche, "perception"),
		"Plus la caractéristique de la compétence est haute, plus les chances de réussir augmentent"
	)

	# Une arme qui se réclame de l'Agilité l'utilise vraiment pour toucher.
	var arme := FicheItem.new()
	arme.nom = "Dague du vent"
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.AGILITY
	var resultat := vif.equiper_item(arme)
	_verifier(bool(resultat.get("succes", false)), "Une arme d'Agilité s'équipe (%s)" % resultat.get("message", ""))
	_egal(vif.get_caracteristique_arme(), GameConstants.Abilities.AGILITY, "L'arme se réclame de l'Agilité")
	_egal(
		vif.get_modificateur_attaque(), vif.get_modificateur("agilite"),
		"Son attaque suit l'Agilité (+%d)" % vif.get_modificateur("agilite")
	)

	_fin("Le d100 lit l'Agilité, et non la Dextérité")


## ==============================================================================
## 6. LA SAUVEGARDE
## ==============================================================================

func test_les_caracteristiques_sauvegardees() -> void:
	_debut("Les dix caractéristiques survivent à un aller-retour sur disque")

	var perso := _soldat("Mira")
	perso.agilite = 17
	perso.mental = 13
	perso.stat_9 = 12

	var chemin := "user://fiche_caracteristiques_test.tres"
	_egal(ResourceSaver.save(perso, chemin), OK, "La fiche s'écrit sur le disque")

	var relue: FicheEntite = load(chemin)
	_verifier(relue != null, "La fiche se relit")
	if relue != null:
		_egal(relue.agilite, 17, "L'Agilité survit")
		_egal(relue.mental, 13, "Le Mental survit")
		_egal(relue.stat_9, 12, "Une réserve survit aussi")
		_egal(relue.stat_10, 10, "Celle qu'on n'a pas touchée garde sa valeur")

	if FileAccess.file_exists(chemin):
		DirAccess.remove_absolute(chemin)

	_fin("Les dix caractéristiques survivent à un aller-retour sur disque")
