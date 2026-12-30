extends Node

## Tests de la couche de règles (Engine/regles) : la résolution d'une attaque doit être
## sortie de l'écran de combat, renvoyée dans un ResultatAttaque neutre, et n'écrire
## nulle part (c'est l'appelant qui applique les dégâts).
##
## Les jets sont forcés en choisissant une graine dont le PREMIER d20 vaut la valeur
## voulue : la résolution commence toujours par le jet de touche, donc la graine suffit
## (et les dés de dégâts sont déterministes : "1d1").

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

## ⭐ LE MOT QUI SAUTE AUX YEUX : un coup qui ACHÈVE sa cible l'écrit, juste après ses dégâts. Sur un
## groupe de cinq monstres identiques, le sprite, la pile de sprites et le compteur ne montrent pas
## qu'il en est tombé un : la ligne du journal, elle, le dit.
func test_la_marque_de_mort_dans_le_journal() -> void:
	_debut("Le journal annonce « (mort) » quand un coup achève sa cible")

	# L'écran n'a pas besoin d'être monté : on ne teste qu'une mise en forme, et `regles` suffit à
	# lui donner le vocabulaire du système (voir _formater_log_attaque).
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.regles = ReglesCombat.pour_systeme(GameState.get_systeme_de_regles())

	var attaquant := FicheEntite.new()
	attaquant.nom = "Hahn"
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	cible.pv_max = 10
	cible.pv_actuels = 3

	var resultat := ResultatAttaque.new()
	resultat.valide = true
	resultat.issue = ResultatAttaque.Issue.TOUCHE
	resultat.jet = 15
	resultat.attaque = 30
	resultat.defense = 12
	resultat.degats = 3

	var debout: String = ecran._formater_log_attaque(attaquant, cible, resultat)
	_verifier(debout.contains("3 dégâts"), "Un coup qui ne tue pas écrit ses dégâts : %s" % debout)
	_verifier(not debout.contains("(mort)"), "…et rien de plus : la cible est encore debout")

	cible.subir_degats(3)
	_verifier(not cible.est_vivant(), "Ce coup-là l'achève")
	var acheve: String = ecran._formater_log_attaque(attaquant, cible, resultat)
	_verifier(acheve.contains("3 dégâts"), "La ligne garde ses dégâts : %s" % acheve)
	_verifier(acheve.contains("(mort)"), "…et annonce la mort, à la fin")

	ecran.free()
	_fin("Le journal annonce « (mort) » quand un coup achève sa cible")


## ⭐⭐⭐ LES DÉTAILS D'UN COUP SE REPLIENT DANS LA PARENTHÈSE (16 déc. 2026, demande de l'auteur : « ce n'est pas
## possible d'avoir les détails de l'attaque entre parenthèses après celle-ci sans une ligne XXXX attaque en plus ? et
## le détail des dégâts également » — sa forme exacte : « Chaz utilise Nathu sur Lashiec (toucher auto ou
## jet|att [seuil]|defense| 203 dégâts de lumière […] ) »).
##
## ⚠️⚠️ CE QUE CET ESSAI TIENt, ET QUI A CHANGÉ : la ligne d'un coup ÉTAIT DEUX LIGNES (l'annonce, puis les chiffres
## à la ligne suivante), et la ligne d'un pouvoir finissait par «  →  ses bilans ». Les deux replient maintenant leurs
## détails DANS UNE PARENTHÈSE, à la fin de la MÊME ligne — pour l'écran classique comme pour le plateau, parce que
## c'est le journal partagé qui compose les mots (voir JournalDeCombat.detail_du_coup_de_pouvoir).
func test_les_details_d_un_coup_se_replient_dans_la_parenthese() -> void:
	var nom := "Les détails d'un coup se replient dans la parenthèse, sur la même ligne"
	_debut(nom)

	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.regles = ReglesCombat.pour_systeme(GameState.get_systeme_de_regles())

	var attaquant := FicheEntite.new()
	attaquant.nom = "Hahn"
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"

	var resultat := ResultatAttaque.new()
	resultat.valide = true
	resultat.issue = ResultatAttaque.Issue.TOUCHE
	resultat.jet = 15
	resultat.attaque = 30
	resultat.defense = 12
	resultat.degats = 7

	# 1. L'ATTAQUE D'ARME : UNE ligne, et ses quatre chiffres dans la parenthèse de la fin.
	var coup: String = ecran._formater_log_attaque(attaquant, cible, resultat)
	_egal(coup.split("\n").size(), 1, "L'attaque d'arme tient en UNE ligne : « %s »" % coup)
	_verifier(coup.ends_with(")"), "…et se termine par la parenthèse de ses détails : « %s »" % coup)
	var dedans := coup.substr(coup.find("(") + 1)
	dedans = dedans.substr(0, dedans.length() - 1)
	_egal(dedans.split(" | ").size(), 4, "…où les chiffres se lisent en quatre temps : « %s »" % dedans)
	_verifier(dedans.contains("7 dégâts"), "…les dégâts compris : « %s »" % dedans)

	# 2. LE POUVOIR : le dé, le seuil du classeur ET les dégâts de son ÉLÉMENT, joints dans la même parenthèse —
	# c'est la ligne exacte que l'auteur a écrite, et c'est le journal qui la compose, donc les deux écrans la lisent.
	# ⚠️⚠️ APPELÉ PAR SON NOM, ET PAR UNE `Callable` VALIDÉE : cet essai doit pouvoir tourner AUSSI sur le journal
	# d'AVANT ce chantier, pour que son rouge dise la vérité (« deux lignes au lieu d'une »). Un appel direct ne
	# COMPILERAIT même pas là-bas — et un `call` qui lève ferait mourir la face avant qu'elle ne rende ses rouges,
	# ce qui est le pire des deux (le piège est déjà arrivé au projet).
	var journal: GDScript = load("res://Engine/combat/journal_de_combat.gd")
	var composeur := Callable(journal, "detail_du_coup_de_pouvoir")
	var pouvoir: String = ""
	if composeur.is_valid():
		pouvoir = str(composeur.call(resultat, "40", "+9", GameConstants.TypeDegats.LUMIERE))
	_verifier(
		pouvoir.contains("%s 15" % Traduction.texte(JournalDeCombat.MOT_DU_JET)),
		"Le pouvoir dit son dé : « %s »" % pouvoir
	)
	_verifier(pouvoir.contains("(seuil 40)"), "…le seuil du classeur à côté de sa valeur : « %s »" % pouvoir)
	_verifier(
		pouvoir.contains("de lumière"),
		"…et les dégâts de SON élément, pas un « 7 dégâts » nu : « %s »" % pouvoir
	)

	# 3. LA LIGNE D'UN POUVOIR : ses bilans dans la parenthèse, et plus la flèche d'avant.
	var cap := FicheCapacite.new()
	cap.nom = "Nathu"
	var ligne: String = ecran._ligne_de_capacite(
		attaquant, cap, [pouvoir] as Array[String], "utilise", [cible] as Array[FicheEntite]
	)
	_egal(ligne.split("\n").size(), 1, "La ligne du pouvoir tient en UNE ligne : « %s »" % ligne)
	_verifier(ligne.ends_with(")"), "…et se termine par sa parenthèse : « %s »" % ligne)
	_verifier(not ligne.contains("→"), "…sans la flèche d'avant : « %s »" % ligne)
	_verifier(ligne.contains(pouvoir), "…et le détail du coup s'y lit tel quel : « %s »" % ligne)

	# 4. ⭐⭐ « TOUCHER AUTO » : un pouvoir qui n'a tiré AUCUN dé (un soin écrit à la main, un renfort, un sommeil)
	# le dit à la place qu'occuperait le jet — c'est la première moitié de la forme demandée. ⚠️ Et SEULEMENT s'il a
	# réellement fait quelque chose : un pouvoir qui ne produit rien garde sa seule ligne, sans parenthèse vide.
	var rapport := {
		"par_cible": [ {
			"cible": cible,
			"resultat": null,
			"resiste": false,
			"lignes": [ { "cible": cible, "phrases": ["Le gobelin subit 3 dégâts"] } ],
		} ],
	}
	# ⚠️ Le mot lui-même se LIT dans le journal (jamais recopié), et par son nom pour la même raison que ci-dessus :
	# sur le journal d'avant ce chantier, la carte des constantes ne le porte pas encore.
	var mot_du_toucher_auto: String = Traduction.texte(str(
		(journal.get_script_constant_map() as Dictionary).get("MOT_DU_TOUCHER_AUTO", "")
	))
	var bilans := JournalDeCombat.bilans_de_capacite(JournalDeCombat.bilans_du_rapport(
		rapport, cap, func(qui: FicheEntite) -> String: return qui.nom
	))
	_egal(
		bilans.size(), 2,
		"Le pouvoir sans dé dit « %s » PUIS ce qu'il a fait : %s" % [mot_du_toucher_auto, bilans]
	)
	_verifier(
		not bilans.is_empty() and bilans[0] == mot_du_toucher_auto,
		"…et le mot vient EN PREMIER, à la place du jet : %s" % [bilans]
	)

	# ⚠️ Le pendant : un pouvoir qui ne fait RIEN à sa cible ne dit rien du tout — pas de parenthèse pour un vide.
	var rien := JournalDeCombat.bilans_de_capacite(JournalDeCombat.bilans_du_rapport(
		{ "par_cible": [ { "cible": cible, "resultat": null, "resiste": false, "lignes": [] } ] },
		cap, func(qui: FicheEntite) -> String: return qui.nom
	))
	_egal(rien.size(), 0, "Un pouvoir qui ne produit rien ne dit RIEN : %s" % [rien])

	ecran.free()
	_fin(nom)


## ⭐ LA DEXTÉRITÉ MAXIMALE D'UNE ARMURE (d20) : la CA d'un héros se CALCULE — 10 plus sa Dextérité
## du moment (voir FicheEntite.get_stat_totale) — et le plafond de l'armure limite cette part, sans
## jamais toucher à la caractéristique, qui continue de servir les sauvegardes, les compétences et
## l'initiative.
func test_le_plafond_de_dexterite_des_armures() -> void:
	_debut("Une armure limite — ou annule — la Dextérité qui compte dans la CA")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var heros := FicheEntite.new()
	heros.nom = "Hahn"
	# ⭐⭐ DEPUIS L'UNIFICATION DU 5 JANV. 2027, LA CLASSE NE CHANGE PLUS RIEN AU CALCUL DE LA CA : tout le monde
	# part de son socle (le champ `classe_armure`, 10 par défaut) et y ajoute sa Dextérité du moment. On lui donne
	# quand même une classe, parce que c'est ce que porte la fiche d'un héros.
	heros.classe = GameConstants.Classes.GUERRIER
	heros.dexterite = 18 # modificateur +4
	heros.classe_armure = FicheEntite.BASE_DE_LA_CA # le champ ne porte QUE la base ; la Dextérité est lue
	_egal(heros.get_modificateur("dexterite"), 4, "La Dextérité 18 donne +4")
	_egal(heros.get_stat_totale("classe_armure"), 14, "Sans armure, la CA est 10 + la Dextérité")
	_egal(heros.get_plafond_de_dexterite(), -1, "Sans armure, aucun plafond")
	_egal(heros.get_modificateur_dexterite_pour_la_ca(), 4, "…et la Dextérité passe en entier")

	# Une armure de cuir clouté, qui laisse +2 : la CA devient « 10 + 2 ».
	var cuir := FicheItem.new()
	cuir.nom = "Armure de cuir clouté"
	cuir.type = GameConstants.TypeItem.ARMURE
	cuir.emplacement = GameConstants.SlotType.TORSE
	cuir.max_dexterity_bonus = 2
	heros.equiper_item(cuir)
	_egal(heros.get_plafond_de_dexterite(), 2, "L'armure plafonne la Dextérité à +2")
	_egal(heros.get_modificateur_dexterite_pour_la_ca(), 2, "…donc la CA n'en garde que +2")
	_egal(heros.get_stat_totale("classe_armure"), 12, "…et la CA descend de 14 à 12")
	_egal(heros.get_stat_totale("dexterite"), 18, "La CARACTÉRISTIQUE, elle, ne bouge pas")
	_verifier(cuir.get_bonus_texte().contains("Dextérité max : +2"),
		"Et la fiche de l'objet l'annonce : %s" % cuir.get_bonus_texte())

	# Une armure lourde, qui l'annule : la CA devient « 10 + 0 ».
	cuir.max_dexterity_bonus = 0
	_egal(heros.get_stat_totale("classe_armure"), 10, "Une armure lourde annule la Dextérité : 10")
	_egal(heros.get_modificateur_dexterite_pour_la_ca(), 0, "…le modificateur pour la CA tombe à 0")

	# ⚠️ Le plafond ne retire QUE ce que la fiche a mis au-dessus de 10 : un renfort de Dextérité ne
	# fait donc pas plonger la CA, puisque la CA ne l'a jamais reçu (elle lit le champ, pas la
	# caractéristique du moment).
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.DEX
	effet.formule = "10"
	heros.ajouter_etat("Renfort", effet, 10, -1, "", true)
	_egal(heros.get_modificateur("dexterite"), 9, "Le renfort monte la Dextérité (18 + 10 = 28)")
	_egal(heros.get_stat_totale("classe_armure"), 10,
		"…sans faire bouger la CA d'une armure qui l'annule")

	# Une seconde pièce qui plafonne plus bas l'emporte : c'est toujours la plus restrictive.
	var casque := FicheItem.new()
	casque.nom = "Casque fermé"
	casque.type = GameConstants.TypeItem.ARMURE
	casque.emplacement = GameConstants.SlotType.TETE
	casque.max_dexterity_bonus = 1
	heros.equiper_item(casque)
	_egal(heros.get_plafond_de_dexterite(), 0, "Le plafond retenu est le PLUS restrictif des deux")
	_egal(heros.get_modificateur_dexterite_pour_la_ca(), 0, "…donc la CA ne garde rien de la Dextérité")

	GameState.systeme_de_regles = systeme_avant
	_fin("Une armure limite — ou annule — la Dextérité qui compte dans la CA")


## ⭐⭐ LA CA DU d20 SE CALCULE (bug de l'auteur : « il ne prend que l'équipement en compte et oublie
## la dextérité »). Tout le monde part de son SOCLE — le champ `classe_armure`, 10 par défaut — et y ajoute sa
## Dextérité DU MOMENT, plafonnée par ses armures.
## ⚠️⚠️ UNE CRÉATURE FAISAIT EXCEPTION jusqu'au 5 janv. 2027 (elle portait sa CA finale et n'y touchait pas) :
## l'exception est retirée. Sa fiche porte désormais la valeur NETTE de son compendium — la passe des 563 fiches
## du bestiaire a retiré la Dextérité de leur champ, sans changer une seule CA jouée (913 fiches mesurées).
func test_la_ca_se_calcule_et_se_repare() -> void:
	_debut("La CA du d20 se calcule — et les fiches d'avant la règle se réparent")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# 1. Un HÉROS : 10 + la Dextérité, qui SUIT la caractéristique.
	var heros := FicheEntite.new()
	heros.nom = "Recrue"
	heros.race = GameConstants.Races.HUMAIN
	heros.classe = GameConstants.Classes.GUERRIER
	heros.classe_armure = FicheEntite.BASE_DE_LA_CA
	heros.dexterite = 10
	_egal(heros.get_stat_totale("classe_armure"), 10, "Dextérité 10 : la CA est la base")
	heros.dexterite = 16
	_egal(heros.get_stat_totale("classe_armure"), 13, "Dextérité 16 (+3) : la CA monte à 13")
	heros.dexterite = 8
	_egal(heros.get_stat_totale("classe_armure"), 9, "Dextérité 8 (−1) : elle descend à 9")

	# 2. ⭐⭐ UNE CRÉATURE AUSSI CALCULE — c'est l'unification du 5 janv. 2027. Sa fiche porte la valeur NETTE de
	# son compendium (le total MOINS la Dextérité), et le moteur y ajoute sa Dextérité : elle joue donc exactement
	# la CA de son compendium, comme avant, mais c'est l'ÉCRITURE de la fiche qui a changé, pas le résultat.
	var bete := FicheEntite.new()
	bete.nom = "Dragon"
	bete.classe = GameConstants.Classes.MONSTRE
	bete.dexterite = 16
	var part := bete.get_modificateur_dexterite_pour_la_ca()
	bete.classe_armure = 19 - part
	_egal(bete.get_stat_totale("classe_armure"), 19, "Une créature joue la CA de son compendium (écrite nette)")
	bete.dexterite = 10
	_egal(bete.get_stat_totale("classe_armure"), 19 - part,
		"…et sa Dextérité du moment s'y ajoute, comme à tout le monde")

	# 3. LE CAS DE L'AUTEUR, tel que sa fiche est écrite : Dextérité 13, champ au défaut (10) — sa CA
	# ignorait la Dextérité. Elle vaut maintenant 10 + 1, plus son armure.
	var guerrier := FicheEntite.new()
	guerrier.nom = "Guerrier1"
	guerrier.race = GameConstants.Races.HUMAIN
	guerrier.classe = GameConstants.Classes.GUERRIER
	guerrier.dexterite = 13
	_egal(guerrier.classe_armure, FicheEntite.BASE_DE_LA_CA, "Son champ est resté au défaut (10)")
	_egal(guerrier.get_stat_totale("classe_armure"), 11, "Sa CA : 10 + 1 de Dextérité")
	var mailles := FicheItem.new()
	mailles.nom = "Armure d'écailles"
	mailles.type = GameConstants.TypeItem.ARMURE
	mailles.emplacement = GameConstants.SlotType.TORSE
	mailles.bonus_classe_armure = 3
	guerrier.inventaire.append(mailles)
	guerrier.equiper_item(mailles)
	_egal(guerrier.get_stat_totale("classe_armure"), 14, "Avec son armure (+3) : 14, comme attendu")

	GameState.systeme_de_regles = systeme_avant
	_fin("La CA du d20 se calcule, la Dextérité comprise")


## ⭐ LES EXCEPTIONS DE CLASSE DU d20 : certaines ajoutent le modificateur d'une caractéristique à un
## total — « le moine ajoute sa Sagesse à sa CA », « le paladin son Charisme à toutes ses
## sauvegardes ». Toutes passent par le même chemin : un don PASSIF dont l'effet déclare sa SOURCE
## (EffetCapacite.stat_source) au lieu d'écrire une valeur dans `formule`.
func test_les_exceptions_de_classe() -> void:
	_debut("Un don de classe ajoute une CARACTÉRISTIQUE à un total, EN SUPPLÉMENT")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# LE MOINE : sa Sagesse s'ajoute à sa CA, où la Dextérité est DÉJÀ comprise.
	var moine := FicheEntite.new()
	moine.nom = "Rune"
	moine.classe = GameConstants.Classes.MOINE # sans classe, la fiche serait lue comme un MONSTRE
	moine.sagesse = 18 # +4
	moine.dexterite = 14 # +2
	moine.classe_armure = FicheEntite.BASE_DE_LA_CA # le champ ne porte que la base (la Dextérité est lue)
	_egal(moine.get_stat_totale("classe_armure"), 12, "Sans don, la CA est 10 + la Dextérité (12)")
	moine.dons.append(
		_don_de_caracteristique(GameConstants.EffectTarget.AC, GameConstants.Abilities.WISDOM))
	_egal(moine.get_stat_totale("classe_armure"), 16,
		"Le moine y AJOUTE sa Sagesse (+4) : on ne remplace rien, la Dextérité est toujours là")

	# Et le plafond d'une armure ne touche QUE la Dextérité : la Sagesse du moine, elle, reste.
	var armure := FicheItem.new()
	armure.nom = "Armure lourde d'épreuve"
	armure.type = GameConstants.TypeItem.ARMURE
	armure.emplacement = GameConstants.SlotType.TORSE
	armure.max_dexterity_bonus = 0
	moine.equiper_item(armure)
	_egal(moine.get_stat_totale("classe_armure"), 14,
		"Une armure qui annule la Dextérité laisse la Sagesse du moine : 10 + 4")

	# LE PALADIN : son Charisme s'ajoute à TOUTES ses sauvegardes (Vigueur, Réflexe, Volonté).
	var paladin := FicheEntite.new()
	paladin.nom = "Raja"
	paladin.chance = 16 # +3
	var avant := {
		"vigueur": paladin.get_stat_totale("vigueur"),
		"reflexe": paladin.get_stat_totale("reflexe"),
		"volonte": paladin.get_stat_totale("volonte"),
	}
	paladin.dons.append(
		_don_de_caracteristique(GameConstants.EffectTarget.ALL_SAVES, GameConstants.Abilities.CHANCE))
	for cle: String in ["vigueur", "reflexe", "volonte"]:
		_egal(paladin.get_stat_totale(cle), int(avant[cle]) + 3,
			"Le serment ajoute son Charisme (+3) à la sauvegarde de %s" % cle)

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don de classe ajoute une CARACTÉRISTIQUE à un total, EN SUPPLÉMENT")


## Un don PASSIF qui ajoute le modificateur d'une caractéristique à un total — le moine et sa
## Sagesse, le paladin et son Charisme. `formule` est ignorée : c'est la caractéristique qui donne la
## valeur (voir EffetCapacite.stat_source).
func _don_de_caracteristique(cible: GameConstants.EffectTarget,
		source: GameConstants.Abilities) -> FicheCapacite:
	var don := FicheCapacite.new()
	don.nom = "Exception de classe"
	don.type = GameConstants.TypeCapacite.PASSIF
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = cible
	effet.formule = "0" # ignorée : la valeur vient de la caractéristique
	effet.stat_source = source
	don.effets.append(effet)
	return don


## ⭐ LA DÉFAITE RENVOIE LÀ D'OÙ L'ON VIENT quand c'est un ESSAI DE L'ARÈNE : sans cela, perdre une
## manche de mise au point éjectait vers la ville au lieu de laisser relancer un essai. Partout
## ailleurs (le donjon), la règle du jeu ne bouge pas : une défaite ramène en ville.
func test_la_defaite_renvoie_a_l_arene() -> void:
	_debut("La défaite d'un essai renvoie à l'arène, celle d'un donjon en ville")
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var retour_avant := GameState.scene_retour_combat

	GameState.scene_retour_combat = GameConstants.DEBUG_COMBAT
	_egal(ecran._scene_de_retour_apres_defaite(), GameConstants.DEBUG_COMBAT,
		"Un essai perdu revient à l'arène de mise au point")

	GameState.scene_retour_combat = GameConstants.DUNGEON_SCENE
	_egal(ecran._scene_de_retour_apres_defaite(), GameConstants.TOWN_HUB,
		"Une défaite en donjon ramène en ville, comme avant")

	GameState.scene_retour_combat = ""
	_egal(ecran._scene_de_retour_apres_defaite(), GameConstants.TOWN_HUB,
		"Et une scène lancée sans retour connu retombe en ville, jamais sur une scène vide")

	ecran.free()
	GameState.scene_retour_combat = retour_avant
	_fin("La défaite d'un essai renvoie à l'arène, celle d'un donjon en ville")


## ⭐⭐⭐ OÙ SE DÉROULE LE COMBAT — c'est ce que l'écran demande pour choisir la BONNE règle de surprise : dans
## un donjon, un 1d100 nu ; dehors, `1d20 + Perception du groupe − Discrétion des adversaires` (voir ReglesD20
## et les quatre seuils dans GameConstants).
##
## Demande de l'auteur, 10 déc. 2026 : « pour la surprise hors des donjons (en donjon je ne sais plus je crois
## que c'est un simple % +- c'est bien comme ça) ».
func test_ou_se_deroule_le_combat() -> void:
	_debut("L'écran sait où il se bat, et le dit aux règles")
	var retour_avant := GameState.scene_retour_combat

	GameState.scene_retour_combat = GameConstants.DUNGEON_SCENE
	_verifier(GameState.le_combat_se_deroule_en_donjon(), "Un retour vers le donjon : on s'y bat")

	GameState.scene_retour_combat = GameConstants.WORLDMAP
	_verifier(not GameState.le_combat_se_deroule_en_donjon(), "Un retour vers la carte : on se bat dehors")

	# ⚠️ LA CONTRE-ÉPREUVE : la carte n'est pas la seule scène d'extérieur — une ville, un camp, une auberge de
	# relais… tout ce qui n'est pas le donjon compte comme « dehors ». Sans cela, le test passerait même si la
	# réponse était « c'est la carte » au lieu de « c'est un donjon ».
	GameState.scene_retour_combat = GameConstants.TOWN_HUB
	_verifier(not GameState.le_combat_se_deroule_en_donjon(), "Une ville, c'est dehors aussi")

	GameState.scene_retour_combat = retour_avant
	_fin("L'écran sait où il se bat, et le dit aux règles")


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


## Attaquant : FOR 16 (modificateur +3), arme de force à dégâts déterministes (1d1+3 = 4)
func _creer_attaquant() -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = "Ragnar"
	# ⚠️ Ce fichier vérifie les RÈGLES, pas les ÉDITIONS : la 3e est celle qui n'ajoute aucun terme
	# de niveau, donc les totaux attendus sont ceux du livre. Les trois éditions ont leur fichier
	# (Tests/test_editions_d20.gd).
	# ⭐⭐⭐⭐⭐ ET LA FICHE LE DIT (`terme_attaque = "0"`) : depuis le 5 janv. 2027 le terme d'attaque est une
	# DONNÉE, portée par la classe et la fiche — une fiche muette suit sa CLASSE, et celle-ci n'en déclarant
	# aucune, elle est lue comme un MONSTRE, dont la classe porte la maîtrise.
	entite.edition = GameConstants.EditionD20.EDITION_3
	entite.terme_attaque = "0"
	entite.force = 16
	entite.pv_max = 40
	entite.pv_actuels = 40
	entite.classe_armure = 10
	entite.degats = "1d1"
	entite.equiper_item(_creer_arme())
	return entite


func _creer_arme() -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Épée de test"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	arme.effet_value = "1d1"
	arme.effet_type = GameConstants.TypeDegats.TRANCHANT
	arme.portee = 1
	return arme


func _creer_cible(classe_armure: int) -> FicheEntite:
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	# 3e édition : sa classe d'armure reste exactement celle qu'on lui donne.
	cible.edition = GameConstants.EditionD20.EDITION_3
	cible.pv_max = 50
	cible.pv_actuels = 50
	cible.classe_armure = classe_armure
	return cible


## Graine dont le premier d20 vaut `jet` (la résolution commence par ce jet)
func _graine_pour_jet(jet: int) -> int:
	for graine in range(1, 500):
		seed(graine)
		if DiceUtils.random_int(1, 20) == jet:
			return graine
	return -1


## Résout une attaque avec un jet de touche imposé
func _resoudre_avec_jet(regles: ReglesCombat, attaquant: FicheEntite, cible: FicheEntite, jet: int) -> ResultatAttaque:
	var graine := _graine_pour_jet(jet)
	if graine < 0:
		echecs.append("Aucune graine ne donne un jet de %d" % jet)
		return ResultatAttaque.new()
	seed(graine)
	return regles.resoudre_attaque(attaquant, cible)


## ==============================================================================
## 1. LE SYSTÈME ACTIF
## ==============================================================================

func test_systeme_actif() -> void:
	_debut("Le système d20 est celui du jeu")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()

	_egal(regles.nom_du_systeme(), "d20 (D&D / Wizardry)", "Le système se nomme")
	_egal(regles.bonus_attaque(attaquant), 3, "Bonus d'attaque = caractéristique de l'arme")
	_egal(regles.valeur_defense(_creer_cible(13)), 13, "Défense visée = classe d'armure")
	_egal(regles.texte_attaque(attaquant), "+3", "Ce qui attaque = le bonus TOTAL, en modificateur")

	# Sans arme, l'attaque naturelle se fait de Force — plus le TERME DE L'ÉDITION : une fiche neuve
	# est en 5e, donc elle porte la maîtrise de son niveau, une fiche de 3e la Force seule.
	# ⭐⭐⭐⭐⭐ DEPUIS LE 5 JANV. 2027, LE TERME SE LIT (fiche, sinon classe) ET NE SE CALCULE PLUS de l'édition :
	# la fiche de 3e ci-dessous doit donc DIRE qu'elle n'en veut aucun, sinon elle suivrait encore la classe
	# par défaut (MONSTRE) et sa maîtrise.
	var nu := FicheEntite.new()
	nu.nom = "Nu"
	nu.force = 10
	_egal(regles.texte_attaque(nu), "+2", "Fiche de 5e : maîtrise de niveau 1 (+2), Force +0")
	nu.edition = GameConstants.EditionD20.EDITION_3
	nu.terme_attaque = "0"
	_egal(regles.texte_attaque(nu), "+0", "Fiche de 3e : Force +0, aucun terme de niveau")

	# ⭐ La maîtrise et l'arme magique comptent AUTANT que la caractéristique : le journal montre
	# leur somme — c'est elle qui rejoint le dé pour atteindre la CA —, jamais la seule Force.
	var veteran := _creer_attaquant()
	veteran.bonus_attaque = 2
	veteran.get_arme_equipee().bonus_attaque = 3
	_egal(regles.texte_attaque(veteran), "+8", "FOR +3, maîtrise +2, arme magique +3 : « +8 »")

	# Une arme sans caractéristique n'annonce plus « aucun détail » : le reste du bonus demeure.
	var arbaletrier := FicheEntite.new()
	arbaletrier.nom = "Arbalétrier"
	arbaletrier.edition = GameConstants.EditionD20.EDITION_3
	arbaletrier.terme_attaque = "0"
	arbaletrier.force = 16
	arbaletrier.bonus_attaque = 2
	var arbalete := _creer_arme()
	arbalete.effet_ability = GameConstants.Abilities.NONE
	arbaletrier.equiper_item(arbalete)
	_egal(regles.texte_attaque(arbaletrier), "+2", "Arme sans caractéristique : la maîtrise reste")

	_fin("Le système d20 est celui du jeu")


## ==============================================================================
## 2. LES QUATRE ISSUES
## ==============================================================================

func test_coup_critique() -> void:
	_debut("Le 20 naturel touche et critique")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()
	# Classe d'armure inatteignable : seul le 20 naturel peut toucher
	var cible := _creer_cible(30)

	var resultat := _resoudre_avec_jet(regles, attaquant, cible, 20)

	_egal(resultat.issue, ResultatAttaque.Issue.CRITIQUE, "Un 20 naturel est un coup critique")
	_verifier(resultat.est_critique(), "est_critique() le confirme")
	_verifier(resultat.a_touche(), "a_touche() le confirme")
	_egal(resultat.jet, 20, "Le dé est repris dans le résultat")
	_egal(resultat.attaque, 23, "Score d'attaque = 20 + 3")
	_egal(resultat.defense, 30, "Défense visée reprise")
	_egal(resultat.degats, 6, "Dégâts = 4 (1d1+3) majorés de 50 %")
	_egal(cible.pv_actuels, 50, "Les règles n'appliquent AUCUN dégât : c'est l'appelant qui décide")

	_fin("Le 20 naturel touche et critique")


func test_echec_critique() -> void:
	_debut("Le 1 naturel échoue malgré le score")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()
	# Bonus énorme : le score dépasserait largement la défense, mais le 1 l'emporte
	attaquant.bonus_attaque = 50
	var cible := _creer_cible(10)

	var resultat := _resoudre_avec_jet(regles, attaquant, cible, 1)

	_egal(resultat.issue, ResultatAttaque.Issue.ECHEC_CRITIQUE, "Un 1 naturel est un échec critique")
	_verifier(not resultat.a_touche(), "L'attaque n'a pas porté")
	_egal(resultat.degats, 0, "Aucun dégât")
	_verifier(resultat.attaque > resultat.defense, "Le score dépassait la défense : le 1 l'emporte quand même")

	_fin("Le 1 naturel échoue malgré le score")


func test_touche_et_rate() -> void:
	_debut("Touche et raté par comparaison à la classe d'armure")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()

	# 10 + 3 = 13 : touche une défense de 13, rate une défense de 14
	var touche := _resoudre_avec_jet(regles, attaquant, _creer_cible(13), 10)
	_egal(touche.issue, ResultatAttaque.Issue.TOUCHE, "13 contre 13 : touché")
	_verifier(touche.a_touche(), "a_touche() le confirme")
	_egal(touche.degats, 4, "Dégâts pleins (1d1 + 3)")

	var rate := _resoudre_avec_jet(regles, attaquant, _creer_cible(14), 10)
	_egal(rate.issue, ResultatAttaque.Issue.RATE, "13 contre 14 : raté")
	_verifier(not rate.a_touche(), "L'attaque n'a pas porté")
	_egal(rate.degats, 0, "Aucun dégât")
	_egal(rate.jet, 10, "Le dé est tout de même renvoyé, pour le journal")

	_fin("Touche et raté par comparaison à la classe d'armure")


func test_cible_morte() -> void:
	_debut("Aucune résolution contre une cible morte")

	var regles: ReglesCombat = ReglesD20.new()
	var cible := _creer_cible(10)
	cible.pv_actuels = 0

	var resultat := regles.resoudre_attaque(_creer_attaquant(), cible)

	_verifier(not resultat.valide, "Le résultat est marqué invalide")
	_egal(resultat.degats, 0, "Aucun dégât")
	_egal(resultat.issue, ResultatAttaque.Issue.RATE, "Aucune issue particulière")

	_fin("Aucune résolution contre une cible morte")


## ==============================================================================
## 3. MITIGATION (résistances puis réductions)
## ==============================================================================

## L'écran de combat ne décide pas son système : il prend CELUI DE LA PARTIE (GameState), comme
## le donjon et les fiches — c'est ce qui donne au d100 sa formule d'initiative et ses seuils.
## Le d20 étant le défaut du moteur, une partie en d20 ne voit AUCUNE différence.
func test_le_combat_suit_le_systeme_de_la_partie() -> void:
	_debut("L'écran de combat joue avec le système de règles de la partie")

	# La scène n'est PAS ajoutée à l'arbre : on ne vérifie que le choix des règles, qui ne lit
	# que la partie (aucun nœud n'est touché, aucun combat n'est monté).
	var ecran: Node = (load("res://Scenes/Battle/combat.tscn") as PackedScene).instantiate()
	var systeme_avant := GameState.systeme_de_regles

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var regles_d20 := ecran.call("_regles_de_la_partie") as ReglesCombat
	_verifier(regles_d20 is ReglesD20, "En d20, le combat joue en d20 — exactement comme avant")
	_egal(regles_d20.nom_du_systeme().contains("d20"), true, "…et il le dit")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles_d100 := ecran.call("_regles_de_la_partie") as ReglesCombat
	_verifier(regles_d100 is ReglesD100, "En d100, le combat bascule sur les règles du d100")
	_egal(
		regles_d100.nom_du_systeme().contains("d20"), false,
		"…et ce n'est plus le d20 : l'initiative, elle, passe sur l'Agilité"
	)

	GameState.systeme_de_regles = systeme_avant
	ecran.free()
	_fin("L'écran de combat joue avec le système de règles de la partie")


## La SURPRISE et la FUITE : un seul jet par rencontre, jugé par le système. Le d20 jette un
## 1d100 nu (la surprise y est affaire de chance) et juge la fuite sur l'écart de Dextérité ;
## le d100 ajoute l'écart d'Agilité au jet et RÉUTILISE ce même jet pour fuir (GetAgiDiff), avec
## le seuil de 35 du VBA. L'écran de combat, lui, ne connaît ni dés ni seuils.
func test_surprise_et_fuite() -> void:
	_debut("Surprise et fuite : un jet par système, et la même règle des deux côtés")

	var agile := _creer_cible(10)
	agile.nom = "Agile"
	agile.agilite = 100
	agile.dexterite = 100
	var lourd := _creer_cible(10)
	lourd.nom = "Lourd"
	lourd.agilite = 0
	lourd.dexterite = 0

	var camp_agile: Array[FicheEntite] = [agile]
	var camp_lourd: Array[FicheEntite] = [lourd]

	# --- d20 DANS UN DONJON : un 1d100 nu, les bandes du jeu (elles vivent dans GameConstants) ---
	var d20 := ReglesD20.new()
	var jets_ok := true
	for i in range(50):
		var jet := d20.jet_de_surprise(camp_agile, camp_lourd)
		if jet < 1 or jet > 100:
			jets_ok = false
	_verifier(jets_ok, "Dans un donjon, le d20 jette un 1d100 : les camps ne changent rien")
	_verifier(
		not d20.le_groupe_est_surpris(GameConstants.SURPRISE_DONJON_SEUIL_GROUPE),
		"Le seuil bas du donjon n'est pas la bascule"
	)
	_verifier(
		d20.le_groupe_est_surpris(GameConstants.SURPRISE_DONJON_SEUIL_GROUPE - 1),
		"Sous le seuil bas du donjon : le groupe est pris de court"
	)
	_verifier(
		not d20.les_ennemis_sont_surpris(GameConstants.SURPRISE_DONJON_SEUIL_ENNEMIS),
		"Le seuil haut du donjon n'est pas la bascule non plus"
	)
	_verifier(
		d20.les_ennemis_sont_surpris(GameConstants.SURPRISE_DONJON_SEUIL_ENNEMIS + 1),
		"Au-dessus : les ennemis sont pris de court"
	)

	# --- d20 HORS D'UN DONJON : `1d20 + Perception du groupe − Discrétion des adversaires` (l'auteur).
	# ⚠️ ON ÉCARTE LES CARACTÉRISTIQUES pour que le résultat soit CERTAIN, sans quoi on ne mesurerait qu'un
	# hasard : la Perception lit la Sagesse, la Discrétion lit la Dextérité (voir le catalogue des compétences).
	var guetteur := _creer_cible(10)
	guetteur.sagesse = 100
	var sournois := _creer_cible(10)
	sournois.dexterite = 100
	var lambin := _creer_cible(10)
	lambin.dexterite = 1
	var bande: Array[FicheEntite] = [guetteur]
	var planque: Array[FicheEntite] = [lambin]
	var embusqueurs: Array[FicheEntite] = [sournois]

	var surprend := true
	var dernier_jet := 0
	for i in range(50):
		dernier_jet = d20.jet_de_surprise(bande, planque, false)
		surprend = surprend and d20.les_ennemis_sont_surpris(dernier_jet, false)
	_verifier(
		surprend,
		"Perception très haute contre Discrétion très basse : on surprend toujours (dernier jet : %d)" % dernier_jet
	)
	var surpris_du_groupe := true
	var dernier_jet_du_groupe := 0
	for i in range(50):
		dernier_jet_du_groupe = d20.jet_de_surprise(planque, embusqueurs, false)
		surpris_du_groupe = surpris_du_groupe and d20.le_groupe_est_surpris(dernier_jet_du_groupe, false)
	_verifier(
		surpris_du_groupe,
		"Sans guetteur contre des adversaires très discrets : c'est NOUS qui sommes pris de court (dernier jet : %d)" % dernier_jet_du_groupe
	)

	# ⚠️ LES BANDES DE L'EXTÉRIEUR : elles se lisent dans GameConstants, et elles ne sont pas celles du donjon.
	_verifier(
		not d20.le_groupe_est_surpris(GameConstants.SURPRISE_EXTERIEUR_SEUIL_GROUPE, false),
		"Le seuil bas de l'extérieur n'est pas la bascule"
	)
	_verifier(
		d20.le_groupe_est_surpris(GameConstants.SURPRISE_EXTERIEUR_SEUIL_GROUPE - 1, false),
		"Sous lui : le groupe est pris de court"
	)
	_verifier(
		not d20.les_ennemis_sont_surpris(GameConstants.SURPRISE_EXTERIEUR_SEUIL_ENNEMIS, false),
		"Le seuil haut de l'extérieur n'est pas la bascule"
	)
	_verifier(
		d20.les_ennemis_sont_surpris(GameConstants.SURPRISE_EXTERIEUR_SEUIL_ENNEMIS + 1, false),
		"Au-dessus : les ennemis sont pris de court"
	)
	# ⭐ La contre-épreuve du RÉGIME : les deux bandes ne sont pas les mêmes dedans et dehors, sinon le
	# paramètre ne servirait à rien. Un jet juste au-dessus du seuil de l'extérieur surprend dehors — et ne
	# surprend pas dans un donjon, où le seuil est bien plus haut.
	var juste_dehors := GameConstants.SURPRISE_EXTERIEUR_SEUIL_ENNEMIS + 1
	_verifier(
		d20.les_ennemis_sont_surpris(juste_dehors, false) and not d20.les_ennemis_sont_surpris(juste_dehors, true),
		"Un même jet (%d) ne se juge pas pareil dehors et dans un donjon" % juste_dehors
	)

	# La fuite du d20 lit la DEXTÉRITÉ : le camp agile (100 contre 0) fuit toujours, l'autre jamais.
	_verifier(d20.fuite_reussie(camp_agile, camp_lourd), "1d20 + 100 atteint toujours 8")
	var lourd_fuit := false
	for i in range(50):
		if d20.fuite_reussie(camp_lourd, camp_agile):
			lourd_fuit = true
	_verifier(not lourd_fuit, "1d20 − 100 n'atteint jamais 8 : le camp lourd ne fuit pas")

	# --- d100 : 1d100 + l'écart d'Agilité, et le MÊME jet pour la fuite ---
	var d100 := ReglesD100.new()
	var d100_ok := true
	for i in range(50):
		if d100.jet_de_surprise(camp_agile, camp_lourd) < 101:
			d100_ok = false
	_verifier(d100_ok, "Agilité 100 contre 0 : le jet dépasse toujours 100")
	_verifier(
		d100.les_ennemis_sont_surpris(d100.jet_de_surprise(camp_agile, camp_lourd)),
		"…donc l'équipe surprend"
	)
	_verifier(
		d100.le_groupe_est_surpris(d100.jet_de_surprise(camp_lourd, camp_agile)),
		"…et se fait surprendre quand l'écart s'inverse"
	)

	_verifier(d100.fuite_reussie(camp_agile, camp_lourd), "Le camp agile fuit (jet ≥ 35, toujours)")
	var lourd_fuit_d100 := false
	for i in range(50):
		if d100.fuite_reussie(camp_lourd, camp_agile):
			lourd_fuit_d100 = true
	_verifier(not lourd_fuit_d100, "Le camp lourd ne fuit jamais (jet ≤ 0)")

	# Les deux bandes sont ATTEIGNABLES à égalité d'Agilité : c'est exactement ce que le « +50 »
	# erroné rendait impossible (un jet toujours supérieur à 50 ne pouvait jamais être sous 10).
	var egal: Array[FicheEntite] = [_creer_cible(10)]
	egal[0].agilite = 10
	var vu_groupe := false
	var vu_ennemis := false
	for i in range(300):
		var jet := d100.jet_de_surprise(egal, egal)
		vu_groupe = vu_groupe or d100.le_groupe_est_surpris(jet)
		vu_ennemis = vu_ennemis or d100.les_ennemis_sont_surpris(jet)
	_verifier(vu_groupe, "À égalité, le groupe peut être pris de court (bande 1..9)")
	_verifier(vu_ennemis, "…et il peut aussi surprendre (bande 91..100)")

	# La classe de base ne sait rien faire : ce sont les systèmes qui la remplissent.
	var base := ReglesCombat.new()
	_egal(base.jet_de_surprise(camp_agile, camp_lourd), 50, "Le contrat de base rend 50")
	_verifier(not base.fuite_reussie(camp_agile, camp_lourd), "…et ne laisse jamais fuir")
	_verifier(not base.le_groupe_est_surpris(1), "…et ne surprend personne")

	_fin("Surprise et fuite : un jet par système, et la même règle des deux côtés")


## L'INITIATIVE du d20 : `1d20 + le modificateur de Dextérité + le total « initiative » de la
## fiche`. C'est le seul endroit du combat où un total de la fiche (un don, un objet, un état)
## s'ajoute directement à un dé — et l'Agilité maximale du combat, elle, ne le concerne pas :
## c'est la règle du d100.
func test_initiative() -> void:
	_debut("L'initiative du d20 : 1d20 + mod Dextérité + le total de la fiche")

	var regles: ReglesCombat = ReglesD20.new()

	# Sans bonus : le dé brut. 50 jets suffisent à couvrir la plage utile sans être lent.
	var neutre := _creer_cible(10)
	neutre.dexterite = 10
	neutre.initiative = 0
	var bornes_ok := true
	var vus := {}
	for i in range(50):
		var jet := regles.jet_initiative(neutre)
		vus[jet] = true
		if jet < 1 or jet > 20:
			bornes_ok = false
	_verifier(bornes_ok, "Un personnage sans bonus jette entre 1 et 20")
	_verifier(vus.size() > 5, "Le dé est bien tiré (vu : %s)" % str(vus.keys()))

	# Un personnage vif : Dextérité 16 → +3, plus un don « Réflexes du félin » de +2.
	var vif := _creer_cible(10)
	vif.dexterite = 16
	vif.initiative = 2
	var bornes_vif := true
	for i in range(50):
		var jet := regles.jet_initiative(vif)
		if jet < 1 + 3 + 2 or jet > 20 + 3 + 2:
			bornes_vif = false
	_verifier(bornes_vif, "Le modificateur de Dextérité ET le total d'initiative s'ajoutent (6 à 25)")

	# L'Agilité maximale du combat est une affaire de d100 : le d20 ne la lit pas.
	var bornes_max := true
	for i in range(50):
		var jet := regles.jet_initiative(vif, 40)
		if jet < 6 or jet > 25:
			bornes_max = false
	_verifier(bornes_max, "Le d20 ignore l'Agilité maximale qu'on lui passe")

	# La classe de base ne sait rien faire : ce sont les systèmes qui la remplissent.
	_egal(ReglesCombat.new().jet_initiative(vif, 40), 0, "Le contrat de base rend 0 (aucun système)")

	_fin("L'initiative du d20 : 1d20 + mod Dextérité + le total de la fiche")


## Le DR (réduction de dégâts) est une réduction PLATE : des points retirés au coup, jamais des
## pourcents. C'est un target « comme les autres » — un effet peut le viser comme le champ `dr`,
## et c'est cet effet qui donne son sens à « Peau de fer ».
func test_reduction_de_degats() -> void:
	_debut("Le DR est une réduction plate, et il ne touche pas les résistances")

	var regles: ReglesCombat = ReglesD20.new()
	var cible := _creer_cible(20)
	cible.dr = 3

	_egal(cible.get_reduction_totale(GameConstants.TypeDegats.TRANCHANT), 3, "Le DR retire des points")
	_egal(
		cible.get_resistance_totale(GameConstants.TypeDegats.TRANCHANT), 0,
		"…et ne touche PAS l'échelle des résistances"
	)
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 7,
		"10 dégâts tranchants − 3 de DR = 7"
	)
	_egal(cible.get_reduction_totale(GameConstants.TypeDegats.FEU), 0, "Le DR ne couvre pas le feu")
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.FEU, cible), 10,
		"…et n'arrête donc pas une boule de feu"
	)

	# Un EFFET qui vise DR compte exactement comme le champ.
	var peau := FicheCapacite.new()
	peau.nom = "Peau de fer"
	peau.type = GameConstants.TypeCapacite.PASSIF
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.DR
	effet.formule = "2"
	peau.effets = [effet] as Array[EffetCapacite]
	cible.dons = [peau] as Array[FicheCapacite]

	_egal(cible.get_stat_totale("dr"), 5, "Le champ et l'effet s'additionnent (3 + 2)")
	_egal(cible.get_reduction_totale(GameConstants.TypeDegats.TRANCHANT), 5, "…et la réduction les suit")
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 5,
		"10 − 5 de DR = 5"
	)

	# ER reste ce qu'il est : une résistance ÉLÉMENTAIRE, en pourcentage.
	var bouclier := EffetCapacite.new()
	bouclier.type = GameConstants.Effect.BOOST
	bouclier.cible_stat = GameConstants.EffectTarget.ER
	bouclier.formule = "50"
	var cape := FicheCapacite.new()
	cape.nom = "Cape élémentaire"
	cape.type = GameConstants.TypeCapacite.PASSIF
	cape.effets = [bouclier] as Array[EffetCapacite]
	cible.dons = [peau, cape] as Array[FicheCapacite]
	_egal(cible.get_stat_totale("er"), 50, "ER est lu par la fiche")
	_egal(cible.get_resistance_totale(GameConstants.TypeDegats.FEU), 50, "…et il protège du feu, en %")
	_egal(cible.get_resistance_totale(GameConstants.TypeDegats.TRANCHANT), 0, "…mais pas du tranchant")
	_egal(cible.get_stat_totale("dr"), 5, "Et DR ne bouge pas pour autant")

	_fin("Le DR est une réduction plate, et il ne touche pas les résistances")


func test_mitigation() -> void:
	_debut("Résistances et réductions appliquées par les règles")

	var regles: ReglesCombat = ReglesD20.new()
	var cible := _creer_cible(10)

	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 10,
		"Sans résistance, les dégâts passent entiers"
	)

	cible.resistances[GameConstants.TypeDegats.TRANCHANT] = 50
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 5,
		"Une résistance de 50 % divise les dégâts"
	)

	cible.reduction[GameConstants.TypeDegats.TRANCHANT] = 3
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 3,
		"La réduction fixe s'applique AVANT la résistance (10 − 3 = 7, puis 50 % = 3)"
	)

	cible.reduction[GameConstants.TypeDegats.TRANCHANT] = 99
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, cible), 0,
		"Les dégâts ne deviennent jamais négatifs"
	)

	cible.resistances[GameConstants.TypeDegats.FEU] = 100
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.FEU, cible), 0,
		"Une résistance de 100 % annule tout"
	)

	_egal(regles.appliquer_defenses(10, GameConstants.TypeDegats.TRANCHANT, null), 10, "Sans cible, rien n'est réduit")

	_fin("Résistances et réductions appliquées par les règles")


func test_resistance_de_la_cible_dans_l_attaque() -> void:
	_debut("Les résistances de la cible modifient les dégâts de l'attaque")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()
	var cible := _creer_cible(10)
	cible.resistances[GameConstants.TypeDegats.TRANCHANT] = 50

	var resultat := _resoudre_avec_jet(regles, attaquant, cible, 10)

	_egal(resultat.issue, ResultatAttaque.Issue.TOUCHE, "L'attaque touche")
	_egal(resultat.degats, 2, "4 dégâts réduits de moitié")

	_fin("Les résistances de la cible modifient les dégâts de l'attaque")


## ==============================================================================
## 4. LES RÈGLES NE MODIFIENT RIEN (contrat central)
## ==============================================================================

func test_aucun_effet_de_bord() -> void:
	_debut("La résolution n'écrit jamais dans les fiches")

	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()
	var cible := _creer_cible(10)

	var pv_attaquant := attaquant.pv_actuels
	var pv_cible := cible.pv_actuels
	var etats_cible := cible.etats_actifs.size()

	for i in range(50):
		regles.resoudre_attaque(attaquant, cible)

	_egal(cible.pv_actuels, pv_cible, "Les PV de la cible sont intacts")
	_egal(attaquant.pv_actuels, pv_attaquant, "Ceux de l'attaquant aussi")
	_egal(cible.etats_actifs.size(), etats_cible, "Aucun état n'est ajouté")

	# C'est l'appelant qui applique le résultat (comme le fait combat.gd)
	var resultat := _resoudre_avec_jet(regles, attaquant, cible, 10)
	cible.subir_degats(resultat.degats)
	_egal(cible.pv_actuels, pv_cible - 4, "L'appelant applique bien les dégâts renvoyés")

	_fin("La résolution n'écrit jamais dans les fiches")


## ==============================================================================
## 5. LE JOURNAL DE COMBAT (l'écran ne doit rien avoir perdu au passage)
## ==============================================================================

func test_journal_de_combat() -> void:
	_debut("Le journal de combat garde sa mise en forme")

	# L'écran de combat lui-même : seule sa fonction de mise en forme est sollicitée
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var regles: ReglesCombat = ReglesD20.new()
	var attaquant := _creer_attaquant()
	var cible := _creer_cible(13)

	# Touche : 10 + 3 = 13 contre une CA de 13, dégâts 1d1+3 = 4
	var ligne: String = ecran._formater_log_attaque(attaquant, cible, _resoudre_avec_jet(regles, attaquant, cible, 10))
	print("   ", ligne.replace("\n", " / "))
	_verifier(ligne.contains("Ragnar"), "Le nom de l'attaquant est cité")
	_verifier(ligne.contains("Gobelin"), "Celui de la cible aussi")
	# ⭐ L'ORDRE QUE LE JOUEUR LIT : le dé brut, le bonus TOTAL qui s'y ajoute, la CA visée, le bilan.
	# Le mot de la défense vient du système (« CA » en d20, « Déf » en d100), et la caractéristique
	# seule ne s'affiche plus : le total la contient déjà.
	_verifier(ligne.contains("Jet 10 | Attaque +3 | CA 13"), "Jet, bonus total et CA : %s" % ligne)
	_verifier(not ligne.contains("FOR"), "La caractéristique seule a disparu du journal")
	_verifier(ligne.contains("4 dégâts"), "Les dégâts sont annoncés")

	# Échec critique (1 naturel) et raté (2 + 3 = 5 contre 13)
	var echec: String = ecran._formater_log_attaque(attaquant, cible, _resoudre_avec_jet(regles, attaquant, cible, 1))
	_verifier(echec.contains("Échec critique"), "Le 1 naturel s'annonce comme avant")

	var rate: String = ecran._formater_log_attaque(attaquant, cible, _resoudre_avec_jet(regles, attaquant, cible, 2))
	_verifier(rate.contains("Raté"), "Un raté s'annonce comme avant")

	# ⭐ LE COUP DE LA MAIN GAUCHE SE DIT : une salve peut porter plusieurs coups qui ne diffèrent que
	# par les dégâts, et sans étiquette le journal serait illisible (voir
	# FicheEntite.get_attaques_de_la_main_secondaire). L'étiquette est le nom de l'emplacement, donc
	# elle suit GameConstants — un coup ordinaire ne la porte pas.
	var gauche: String = ecran._formater_log_attaque(
		attaquant, cible, _resoudre_avec_jet(regles, attaquant, cible, 10), true)
	_verifier(gauche.contains("(Main gauche)"), "Le coup de la main secondaire est étiqueté : %s" % gauche)
	_verifier(not ligne.contains("Main gauche"), "…et un coup ordinaire ne l'est pas")
	_verifier(gauche.contains("Jet 10 | Attaque +3 | CA 13"), "…et l'étiquette ne touche pas aux chiffres")

	# ⭐ LE MÊME JOURNAL EN d100 : la ligne garde sa forme. ⚠️ DEPUIS LE 5 JANV. 2027, ses deux mots ne suivent plus
	# seulement le système : ils NOMMENT la statistique que la règle a lue (voir plus bas). C'est toujours
	# GameConstants qu'on bascule — pas l'écran, qui ne fait que les lire.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var ecran_d100: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran_d100.regles = ReglesD100.new()
	# ⚠️ LE COUP SE RÉSOUT UNE SEULE FOIS ET SE GARDE : c'est LUI qui porte les deux statistiques que la règle a
	# lues, et le relire depuis la ligne obligerait à relancer un dé — ce que cet essai ne fait pas.
	var coup_d100: ResultatAttaque = ecran_d100.regles.resoudre_attaque(attaquant, cible)
	var ligne_d100: String = ecran_d100._formater_log_attaque(attaquant, cible, coup_d100)
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	print("   ", ligne_d100.replace("\n", " / "))
	# ⭐⭐⭐⭐⭐ EN d100, LA LIGNE NOMME LA STATISTIQUE QUE LA RÈGLE A LUE (5 janv. 2027 — retour de l'auteur : « il
	# indique att def pour la touche alors que c'est dextérité agilité mais les valeurs en revanche semblent bonnes
	# juste les labels des stats »). « Att »/« Déf » ne sont plus que le DÉFAUT, celui des pouvoirs qui déclarent les
	# dérivées du classeur ; une attaque de PERSONNAGE touche sur la Dextérité contre l'Agilité, et c'est la règle qui
	# le sait — la présentation ne devine rien (voir GameConstants.get_nom_de_la_stat_de_touche).
	# ⚠️⚠️ LES DEUX MOTS SE LISENT DANS LE CATALOGUE, jamais recopiés ici : cet essai écrivait « Att » et « Déf » en
	# dur, et c'est pour cela qu'il est tombé le jour où l'affichage a suivi la donnée — c'est LUI qu'on répare.
	for statistique in [coup_d100.stat_attaque, coup_d100.stat_defense]:
		var mot := GameConstants.get_nom_de_la_stat_de_touche(statistique)
		_verifier(
			not mot.is_empty() and ligne_d100.contains(mot),
			"En d100, le journal nomme « %s », la statistique que la règle a lue : %s" % [mot, ligne_d100]
		)
	_verifier(
		not ligne_d100.contains("CA") and not ligne_d100.contains("Défense"),
		"…et jamais les mots du d20"
	)
	ecran_d100.free()

	# Critique : 4 dégâts majorés de 50 % → 6
	var crit: String = ecran._formater_log_attaque(attaquant, cible, _resoudre_avec_jet(regles, attaquant, cible, 20))
	_verifier(crit.contains("CRITIQUE : 6 dégâts"), "Le critique détaille ses dégâts majorés")

	# Cible morte : message dédié, comme avant
	cible.pv_actuels = 0
	var mort: String = ecran._formater_log_attaque(attaquant, cible, regles.resoudre_attaque(attaquant, cible))
	_verifier(mort.contains("plus de cible valide"), "Une cible morte donne le message d'origine")

	ecran.free()
	_fin("Le journal de combat garde sa mise en forme")


## ==============================================================================
## 6. LA RÉSISTANCE AU-DELÀ DE 100 % (la cible se nourrit de l'élément)
## ==============================================================================

func test_absorption() -> void:
	_debut("Une résistance au-delà de 100 % rend les dégâts d'un élément en PV")

	var regles: ReglesCombat = ReglesD20.new()
	var cible := _creer_cible(10)

	# En dessous de 100 %, c'est une réduction ordinaire : rien ne se nourrit
	var neutre := regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, cible)
	_egal(neutre.degats, 10, "Sans résistance, tout passe")
	_egal(neutre.soins, 0, "…et rien n'est rendu")
	_verifier(not neutre.a_absorbe(), "Le résultat ne signale aucune absorption")
	_egal(neutre.get_texte_absorption(), "", "Aucune mention pour le journal")

	# 150 % : la cible se nourrit de la moitié des dégâts BRUTS, et n'encaisse RIEN
	cible.resistances[GameConstants.TypeDegats.FEU] = 150
	var nourri := regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, cible)
	_egal(nourri.degats, 0, "Au-delà de 100 %, rien n'atteint la cible")
	_egal(nourri.soins, 5, "…et l'excédent des dégâts bruts devient des PV")
	_egal(nourri.get_texte_absorption(), "Absorbe 5", "Mention prête pour le journal")

	# La réduction est ignorée : elle n'a plus rien à réduire
	cible.reduction[GameConstants.TypeDegats.FEU] = 99
	_egal(
		regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, cible).soins, 5,
		"Une réduction ne touche pas à ce qui nourrit"
	)

	# 200 % : tout est rendu (100 % de plus que le seuil). C'est l'ancienne « absorption de
	# 100 % » : absorber tout un élément, c'est 200 % de résistance.
	cible.reduction.clear()
	cible.resistances[GameConstants.TypeDegats.FEU] = 200
	var double := regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, cible)
	_egal(double.soins, 10, "200 % : les 10 dégâts deviennent 10 PV")
	_egal(double.degats, 0, "Aucun dégât")

	# De l'autre côté de l'échelle, une faiblesse augmente les dégâts
	cible.resistances[GameConstants.TypeDegats.FEU] = -50
	var faible := regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, cible)
	_egal(faible.soins, 0, "Une faiblesse ne rend rien")
	_egal(faible.degats, 15, "…et augmente les dégâts de moitié")

	_egal(regles.resoudre_defenses(10, GameConstants.TypeDegats.FEU, null).degats, 10, "Sans cible, rien n'est réduit")

	# Et l'attaque d'arme apporte le soin dans son résultat : c'est le contrat de l'écran
	var attaquant := _creer_attaquant()
	var defenseur := _creer_cible(10)
	defenseur.resistances[GameConstants.TypeDegats.TRANCHANT] = 200
	var resultat := _resoudre_avec_jet(regles, attaquant, defenseur, 10)
	_egal(resultat.issue, ResultatAttaque.Issue.TOUCHE, "L'attaque touche")
	_egal(resultat.degats, 0, "La cible nourrie n'encaisse rien")
	_egal(resultat.soins, 4, "…et les 4 dégâts de l'arme deviennent des PV")

	# L'équipement compte comme la fiche : un bouclier qui NOURRIT porte une résistance > 100
	var defenseur_objet := _creer_cible(10)
	var bouclier := FicheItem.new()
	bouclier.nom = "Bouclier absorbeur"
	bouclier.type = GameConstants.TypeItem.BOUCLIER
	bouclier.emplacement = GameConstants.SlotType.MAIN_G
	bouclier.bonus_resistances = { GameConstants.TypeDegats.TRANCHANT: 200 }
	defenseur_objet.equiper_item(bouclier)
	_egal(
		_resoudre_avec_jet(regles, attaquant, defenseur_objet, 10).soins, 4,
		"Le bouclier qui nourrit rend les PV à la place de la fiche"
	)

	_fin("Une résistance au-delà de 100 % nourrit la cible au lieu de la blesser")


## ==============================================================================
## 6. LE BILAN D'UNE CAPACITÉ (ce que le journal dit d'un pouvoir)
## ==============================================================================

func test_le_bilan_des_capacites() -> void:
	_debut("Le journal dit ce qu'une capacité a fait")

	# L'écran de combat lui-même : seules ses fonctions de MISE EN MOTS sont sollicitées.
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()

	# --- Les mots d'un coup ---
	_egal(ecran._phrase_degats(7, GameConstants.TypeDegats.FEU), "7 dégâts de feu", "Les dégâts et leur élément")
	_egal(ecran._phrase_degats(1, GameConstants.TypeDegats.ACIDE), "1 dégât d'acide", "Le singulier, et l'élision")
	_egal(ecran._phrase_degats(4, GameConstants.TypeDegats.AUCUN), "4 dégâts", "Sans élément, on ne dit rien de plus")
	_egal(ecran._phrase_soin(8, GameConstants.EffectTarget.HP), "+8 PV", "Un soin nomme la réserve qu'il remplit")
	_egal(ecran._phrase_drain(12, GameConstants.EffectTarget.MP), "12 mana drainés", "Un drain aussi")
	_egal(ecran._phrase_modificateur(GameConstants.EffectTarget.DEX, 2), "Dextérité +2", "Un renfort, signé")
	_egal(ecran._phrase_modificateur(GameConstants.EffectTarget.AGI, -3), "Agilité -3", "Une malédiction, négative")

	# --- La ligne du journal : l'action, puis ce qui s'est passé ---
	var cap := FicheCapacite.new()
	cap.nom = "Foi"
	var lanceur := _creer_attaquant()
	var cible := _creer_cible(10)
	var bilans: Array[String] = ["35 dégâts de feu"]
	_verifier(
		ecran._ligne_de_capacite(lanceur, cap, bilans, "utilise").contains("35 dégâts de feu"),
		"La ligne d'un pouvoir PORTE son bilan"
	)
	_verifier(
		not ecran._ligne_de_capacite(lanceur, cap, [] as Array[String], "lance").contains("→"),
		"Un pouvoir qui ne fait rien garde sa seule ligne — pas de flèche vers du vide"
	)

	# ⭐⭐ SUR QUI LE POUVOIR EST TOMBÉ — demande de l'auteur : « quand un ennemi attaque avec une capacité
	# peux-tu préciser la cible (si elle ne cible qu'un personnage) ou alors préciser « sur le groupe »
	# pour un pouvoir global ? ». Le nom est coloré par _nom_colore, d'où deux vérifications.
	var sur_un: String = ecran._ligne_de_capacite(lanceur, cap, bilans, "utilise", [cible] as Array[FicheEntite])
	_verifier(
		sur_un.contains("sur ") and sur_un.contains("Gobelin"),
		"Un pouvoir sur UN personnage le NOMME : %s" % sur_un
	)
	var sur_le_groupe: String = ecran._ligne_de_capacite(
		lanceur, cap, bilans, "lance", [cible, lanceur] as Array[FicheEntite]
	)
	_verifier(
		sur_le_groupe.contains("sur le groupe"),
		"Un pouvoir qui en prend plusieurs dit « sur le groupe » : %s" % sur_le_groupe
	)
	var sur_soi: String = ecran._ligne_de_capacite(lanceur, cap, bilans, "lance", [lanceur] as Array[FicheEntite])
	_verifier(
		sur_soi.contains("sur lui-même"),
		"Un pouvoir lancé sur soi ne se nomme pas deux fois : %s" % sur_soi
	)
	_verifier(
		not ecran._ligne_de_capacite(lanceur, cap, bilans, "utilise").contains("sur "),
		"Sans cible connue, on n'invente personne"
	)

	# Un sort de groupe : chaque cible est NOMMÉE, sinon on ne saurait pas qui a pris quoi.
	var deux: Array[Dictionary] = [
		{ "cible": lanceur, "texte": "12 dégâts de feu" },
		{ "cible": cible, "texte": "8 dégâts de feu" },
	]
	var phrases: Array[String] = ecran._formater_bilans_de_capacite(deux)
	_egal(phrases.size(), 2, "Une phrase par cible")
	_verifier(phrases[0].begins_with("Ragnar :"), "Le nom de la cible est dit quand il y en a plusieurs : %s" % phrases[0])
	_verifier(phrases[1].begins_with("Gobelin :"), "…et il suit la bonne cible")

	# Une seule cible : pas de nom, il n'apprendrait rien.
	var une: Array[Dictionary] = [{ "cible": cible, "texte": "8 dégâts de feu" }]
	_egal(ecran._formater_bilans_de_capacite(une)[0], "8 dégâts de feu", "Sur une cible unique, le bilan se lit seul")

	ecran.free()
	_fin("Le journal dit ce qu'une capacité a fait")


## ==============================================================================
## 7. LE COUP D'UN POUVOIR DU CLASSEUR (d100)
## ==============================================================================

func test_un_pouvoir_d100_frappe_avec_ses_parametres() -> void:
	_debut("Un pouvoir du classeur frappe vraiment, et son bilan le dit")

	# ⚠️ AVANT ce travail, le combat ne résolvait JAMAIS un pouvoir d100 : il n'appliquait que les
	# EFFETS de la capacité, or le classeur met ses seuils, sa variance et son élément dans les
	# PARAMÈTRES — les 165 pouvoirs qui n'ont aucun effet ne faisaient donc rien du tout, tout en
	# payant leur mana. C'est frapper_avec_capacite qui les résout, par les règles du système.
	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.regles = ReglesD100.new()

	var pouvoir: FicheCapacite = load("res://Resources/Powers/d100_ps4/foi.tres")
	_verifier(pouvoir != null, "Le pouvoir Foi est au catalogue")
	if pouvoir == null:
		ecran.free()
		GameState.systeme_de_regles = systeme_avant
		_fin("Un pouvoir du classeur frappe vraiment, et son bilan le dit")
		return
	_egal(pouvoir.effets.size(), 0, "Foi ne porte AUCUN effet : tout est dans ses paramètres d100")

	var alys := FicheEntite.new()
	alys.nom = "Alys"
	alys.pv_max = 200
	alys.pv_actuels = 200
	alys.intelligence = 40
	var cible := FicheEntite.new()
	cible.nom = "Xanafalgue"
	cible.pv_max = 500
	cible.pv_actuels = 500
	cible.mental = 1

	var pv_avant := cible.pv_actuels
	var resultat: ResultatAttaque = ecran.frapper_avec_capacite(alys, pouvoir, cible)
	_verifier(resultat.valide, "Le pouvoir se résout")
	# `touche_toujours` du classeur : un pouvoir qui ne rate jamais, donc le test est stable.
	_verifier(resultat.a_touche(), "…et il porte (attaque %d contre défense %d)" % [resultat.attaque, resultat.defense])
	_verifier(resultat.degats > 0, "Les dégâts viennent de ses PARAMÈTRES (%d)" % resultat.degats)
	_egal(cible.pv_actuels, pv_avant - resultat.degats, "La cible les encaisse pour de bon")

	_egal(
		ecran.regles.element_effectif(alys, pouvoir), GameConstants.TypeDegats.FEU,
		"Foi est un pouvoir de FEU (colonne DamElem du classeur)"
	)
	var phrase: String = ecran._phrase_du_coup(resultat, GameConstants.TypeDegats.FEU)
	print("   ", phrase)
	_verifier(phrase.contains("dégâts de feu"), "…et le journal sait l'écrire : « %s »" % phrase)

	# ⚠️ Un pouvoir BIENVEILLANT ne passe pas par là : le résoudre comme un coup serait un crime.
	_verifier(
		not ecran._pouvoir_hostile(load("res://Resources/Powers/d100_ps4/vision.tres")),
		"Vision vise les alliés : il n'est pas hostile, donc jamais frappé"
	)

	GameState.systeme_de_regles = systeme_avant
	ecran.free()
	_fin("Un pouvoir du classeur frappe vraiment, et son bilan le dit")


## ==============================================================================
## 8. LES RENFORTS, LES SOINS ET LES AFFAIBLISSEMENTS DU CLASSEUR (d100)
## ==============================================================================

## ⭐ LE CLASSEUR DONNE UNE VALEUR À TOUT, PAR LA MÊME FORMULE — un coup, mais aussi un soin, un
## renfort et un affaiblissement : `(statistique associée + DamVal) × DamFactor − défense`, écarté de
## ± Variance %. Ce qui change d'un pouvoir à l'autre, c'est le couple « Type » / « Target », qui dit
## ce qu'on en FAIT (voir ParametresD100.effet_du_classeur, et combat.gd qui l'applique).
func test_les_renforts_et_les_soins_du_classeur() -> void:
	_debut("Un renfort, un soin et un affaiblissement du classeur valent leurs colonnes")

	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.regles = ReglesD100.new()

	# ⚠️ AVANT, ces pouvoirs ne faisaient RIEN : le classeur n'écrit ni la statistique ni la valeur
	# d'un renfort dans ses colonnes Eff* (elles sont vides), et l'import ne lisait que celles-là.
	# C'est « Boost » + « Target » qui le décrivent, et les colonnes « Dam* » qui le chiffrent.
	var vision: FicheCapacite = load("res://Resources/Powers/d100_ps4/vision.tres")
	_verifier(vision != null, "Vision est au catalogue")
	var params: ParametresD100 = vision.parametres_d100
	_egal(params.type_effet, GameConstants.Effect.BOOST, "Vision RENFORCE")
	_egal(params.cible_effet, GameConstants.EffectTarget.DEX, "…la Dextérité (colonne Target)")
	_egal(params.stat_degats, "magie", "…de la valeur de sa colonne DamAtt")
	_egal(params.modificateur_degats, "0", "…sans valeur ajoutée (colonne DamVal)")
	_verifier(params.agit_autrement_que_des_degats(), "Un renfort n'est pas un coup")

	var mage := FicheEntite.new()
	mage.nom = "Hahn"
	mage.intelligence = 40 # en d100, la Magie vaut l'Intelligence (plus le bonus des objets)
	mage.pv_max = 200
	mage.pv_actuels = 200
	var allie := FicheEntite.new()
	allie.nom = "Alys"
	allie.dexterite = 20
	allie.pv_max = 200
	allie.pv_actuels = 50

	# La valeur : Magie 40 + 0, SANS variance (la colonne est à 0) — donc exacte, sans tirage.
	var renfort: ResultatAttaque = ecran.regles.resoudre_capacite(mage, allie, vision)
	_verifier(renfort.valide, "Le renfort se résout")
	_egal(renfort.degats, 40, "Il vaut la Magie du lanceur, plus DamVal")

	var effet: EffetCapacite = params.effet_du_classeur(renfort.degats, GameConstants.TypeDegats.AUCUN)
	_egal(effet.type, GameConstants.Effect.BOOST, "Le classeur en fait un RENFORT")
	_egal(effet.cible_stat, GameConstants.EffectTarget.DEX, "…de Dextérité")
	_egal(effet.formule, "40", "…de la valeur qu'il vient de calculer")
	_egal(effet.duree_type, GameConstants.EffectDuration.PERMANENT,
		"…sans durée : le classeur n'en donne jamais")

	# La statistique change POUR DE BON, et rien ne l'use : le classeur pose ses renforts sur la
	# « Battle sheet », et seuls un Dispel ou la fin du combat les effacent.
	var avant := allie.get_stat_totale("dexterite")
	allie.ajouter_etat("Vision", effet, renfort.degats, -1, "", true)
	_egal(allie.get_stat_totale("dexterite"), avant + 40,
		"La Dextérité monte de 40 (%d → %d)" % [avant, avant + 40])
	for i in range(5):
		allie.traiter_debut_tour()
	_egal(allie.get_stat_totale("dexterite"), avant + 40, "…et cinq tours plus tard, elle tient encore")

	# LE SOIN : même formule, mais la valeur se pose sur les PV.
	var pouvoir_soin: FicheCapacite = load("res://Resources/Powers/d100_ps4/res.tres")
	_verifier(pouvoir_soin != null, "« Res » est au catalogue")
	var p_soin: ParametresD100 = pouvoir_soin.parametres_d100
	_egal(p_soin.type_effet, GameConstants.Effect.HEAL, "Res SOIGNE")
	_egal(p_soin.cible_effet, GameConstants.EffectTarget.HP, "…les points de vie")
	var soin: ResultatAttaque = ecran.regles.resoudre_capacite(mage, allie, pouvoir_soin)
	# Magie 40 + DamVal 16 = 56, à ± 12,5 % (la colonne Variance), tronqué : de 49 à 63.
	_verifier(soin.degats >= 49 and soin.degats <= 63,
		"Le soin vaut Magie + 16, à ± 12,5 %% : %d" % soin.degats)
	var effet_soin: EffetCapacite = p_soin.effet_du_classeur(soin.degats, GameConstants.TypeDegats.SOIN)
	_egal(effet_soin.type, GameConstants.Effect.HEAL, "…et c'est un soin, pas un coup")
	var phrase_soin: String = allie.appliquer_effet_hors_combat(effet_soin, "Res")
	_egal(allie.pv_actuels, 50 + soin.degats, "Les PV remontent du soin calculé : %s" % phrase_soin)

	# L'AFFAIBLISSEMENT : le classeur donne sa valeur en GRANDEUR, et c'est le TYPE de l'effet qui
	# la fait descendre (voir FicheEntite._modificateurs : un CURSE retire sa valeur).
	# ⚠️ Sur une fiche À PART, sans renfort : sur une même valeur, seul le MEILLEUR des deux compte
	# (voir Tests/test_stats_derivees_d100.gd::test_on_ne_cumule_pas_deux_renforts), un malus ne
	# pourrait donc pas entamer le renfort de Vision posé juste au-dessus.
	var flash: FicheCapacite = load("res://Resources/Powers/d100_ps4/flash.tres")
	_verifier(flash != null, "« Flash » est au catalogue")
	var p_flash: ParametresD100 = flash.parametres_d100
	_egal(p_flash.type_effet, GameConstants.Effect.CURSE, "« Flash » AFFAIBLIT")
	_egal(p_flash.cible_effet, GameConstants.EffectTarget.DEX, "…la Dextérité")
	var victime := FicheEntite.new()
	victime.nom = "Xanafalgue"
	victime.dexterite = 30
	var effet_flash: EffetCapacite = p_flash.effet_du_classeur(10, GameConstants.TypeDegats.AUCUN)
	_egal(effet_flash.formule, "10", "Sa valeur s'écrit en grandeur, jamais en négatif")
	victime.ajouter_etat("Flash", effet_flash, 10, -1, "", true)
	_egal(victime.get_stat_totale("dexterite"), 20, "…et la Dextérité descend : 30 → 20")

	# UN POUVOIR SANS VALEUR ne frappe pas : son travail est l'état qu'il inflige, et le classeur ne
	# lui donne aucune colonne de dégâts. Sans ce garde-fou, un « Poison mist » annoncerait un
	# « 1 dégât » que personne n'a jamais écrit (voir ParametresD100.porte_une_valeur).
	var brume: FicheCapacite = load("res://Resources/Powers/d100_ps4/poison_mist.tres")
	_verifier(brume != null, "« Poison mist » est au catalogue")
	_verifier(not brume.parametres_d100.porte_une_valeur, "Un pouvoir d'ÉTAT n'a aucune valeur")
	_verifier(not brume.parametres_d100.agit_autrement_que_des_degats(), "…donc il ne frappe pas")
	_egal(brume.get_etat_pose(), "poison", "…il empoisonne, et c'est tout ce qu'il fait")

	GameState.systeme_de_regles = systeme_avant
	ecran.free()
	_fin("Un renfort, un soin et un affaiblissement du classeur valent leurs colonnes")
