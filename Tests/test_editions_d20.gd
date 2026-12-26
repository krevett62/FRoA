extends Node

## LES TROIS ÉDITIONS DU d20.
##
## Le moteur fait tourner trois variantes de « d20 ascendant » (voir GameConstants.EditionD20). Ce
## qui les SÉPARE tient dans une seule question : **qu'ajoute le NIVEAU aux nombres ?**
##
##   • 3e : la progression d'ATTAQUE de la classe — une FORMULE écrite dans son champ `attaque` (voir
##     GameConstants.PROGRESSIONS_D_ATTAQUE_3E), les compétences payées en points répartis à chaque montée,
##     et un terme de niveau sur les SAUVEGARDES
##     (« 2 + niveau/2 » pour celles que la classe maîtrise, « niveau/3 » pour les autres) ;
##   • 4e : la moitié du niveau (arrondie vers le bas) sur TOUT ce qui se compare — attaque, CA,
##     défenses, compétences, initiative ;
##   • 5e : le bonus de maîtrise (2 + (niveau-1)/4) sur l'attaque, et sur les compétences et les
##     sauvegardes MAÎTRISÉES seulement, au prorata du degré (à demi = la moitié, expertise = le
##     double).
##
## ⚠️ L'édition se porte sur l'ENTITÉ, jamais sur la partie : c'est ce qui permet à une créature de
## 3e et à une de 5e de se battre dans le même combat, chacune avec sa propre règle. Le test le
## vérifie sur TROIS fiches de même niveau et de mêmes caractéristiques : tout ce qui les distingue
## vient de leur édition.

var echecs: Array[String] = []

## Le niveau des trois témoins : 9, parce qu'il tombe sur un palier des trois formules
## (9 / 2 = 4 en 4e, 2 + 8/4 = 4 en 5e).
const NIVEAU := 9
const NIVEAU_4E := 4
const NIVEAU_5E := 4


## ==============================================================================
## 1. LE TERME DE CHAQUE ÉDITION
## ==============================================================================

func test_le_terme_de_chaque_edition() -> void:
	_debut("Le niveau 9 : la 3e n'ajoute rien, la 4e et la 5e ajoutent 4")
	_egal(_temoin(GameConstants.EditionD20.EDITION_3).get_bonus_edition(), 0, "La 3e n'ajoute rien")
	_egal(_temoin(GameConstants.EditionD20.EDITION_4).get_bonus_edition(), NIVEAU_4E, "La 4e : 9/2 = 4")
	_egal(_temoin(GameConstants.EditionD20.EDITION_5).get_bonus_edition(), NIVEAU_5E, "La 5e : 2 + 8/4 = 4")

	# Le bonus de maîtrise de 5e est EXACTEMENT la table d'attaque par défaut de DefinitionClasse :
	# c'est ce qui fait de la 5e l'édition par défaut du moteur.
	# ⚠️ ON LA LIT PAR `get_attaque`, jamais en indexant la table : une progression peut s'écrire en
	# table OU en formule (voir DefinitionClasse._valeur et Formules.valeur_de_progression), et ce test
	# n'a pas à savoir laquelle des deux le moteur a choisie.
	for niveau in range(1, 19):
		var fiche := _temoin(GameConstants.EditionD20.EDITION_5)
		fiche.level = niveau
		var defaut := DefinitionClasse.new()
		var couverte := defaut.attaque is Array and niveau <= (defaut.attaque as Array).size()
		var attendu := defaut.get_attaque(niveau) if couverte else 2 + int(float(niveau - 1) / 4.0)
		_egal(
			fiche.get_bonus_edition(), attendu,
			"Le bonus de maîtrise de 5e au niveau %d" % niveau
		)
	_fin("Le niveau 9 : la 3e n'ajoute rien, la 4e et la 5e ajoutent 4")


## ==============================================================================
## 2. CE QUE CHAQUE ÉDITION TOUCHE
## ==============================================================================

func test_ce_que_chaque_edition_touche() -> void:
	_debut("Trois fiches de même niveau : seule l'édition change les totaux")
	var trois := _temoin(GameConstants.EditionD20.EDITION_3)
	var quatre := _temoin(GameConstants.EditionD20.EDITION_4)
	var cinq := _temoin(GameConstants.EditionD20.EDITION_5)

	# --- L'ATTAQUE : le champ est le même sur les trois (10), seule l'édition ajoute.
	_egal(trois.get_stat_totale("attaque"), 10, "3e : la table de la classe porte tout")
	_egal(quatre.get_stat_totale("attaque"), 10 + NIVEAU_4E, "4e : la moitié du niveau s'ajoute")
	_egal(cinq.get_stat_totale("attaque"), 10 + NIVEAU_5E, "5e : le bonus de maîtrise s'ajoute")

	# --- LA CA : la 4e seulement.
	_egal(trois.get_stat_totale("classe_armure"), 15, "3e : la CA ne bouge pas")
	_egal(quatre.get_stat_totale("classe_armure"), 15 + NIVEAU_4E, "4e : la moitié du niveau sur la CA")
	_egal(cinq.get_stat_totale("classe_armure"), 15, "5e : la CA ne bouge pas")

	# --- L'INITIATIVE : la 4e seulement.
	_egal(quatre.get_stat_totale("initiative"), NIVEAU_4E, "4e : la moitié du niveau sur l'initiative")
	_egal(cinq.get_stat_totale("initiative"), 0, "5e : l'initiative ne bouge pas")

	# --- LES COMPÉTENCES : la 4e les touche TOUTES (et paie en plus l'entraînement de celles qui
	# sont entraînées), la 5e seulement celles dont le degré n'est pas nul, au prorata du degré.
	_egal(trois.get_stat_totale("perception"), 2, "3e : le bonus écrit, rien de plus")
	_egal(
		quatre.get_stat_totale("perception"),
		2 + NIVEAU_4E + FicheEntite.BONUS_ENTRAINEMENT_EDITION_4,
		"4e : la moitié du niveau, PLUS l'entraînement fixe de ce qui est entraîné"
	)
	_egal(
		quatre.get_stat_totale("survie"), NIVEAU_4E,
		"4e : toutes les compétences y ont droit, même celles que personne n'a choisies"
	)
	_egal(cinq.get_stat_totale("perception"), 2 + NIVEAU_5E, "5e : maîtrisée (1.0), bonus entier")
	_egal(cinq.get_stat_totale("crochetage"), 0, "5e : non maîtrisée, aucun bonus")
	_egal(
		cinq.get_stat_totale("discretion"), NIVEAU_5E / 2, "5e : à demi (0.5), la moitié"
	)

	var expert := _temoin(GameConstants.EditionD20.EDITION_5)
	expert.degres_competences = { "perception": 2.0 }
	_egal(expert.get_stat_totale("perception"), 2 + NIVEAU_5E * 2, "5e : expertise (2.0), le double")

	# --- LES SAUVEGARDES : LES TROIS ÉDITIONS en ajoutent un, et la même question leur est posée — la
	# fiche maîtrise la VOLONTÉ (voir _temoin), donc sa Vigueur suit la règle ORDINAIRE.
	# ⚠️⚠️ LES NOMBRES SE LISENT SUR LES FORMULES DU CATALOGUE, jamais recopiés : ce que ce passage
	# vérifie, c'est la RÈGLE (quelle formule pour quelle sauvegarde, et quelle édition touche quoi), pas
	# un barème — les deux valeurs de la 3e sont faites pour être réglées (voir GameConstants).
	var trois_maitrisee := Formules.valeur(
		GameConstants.TERME_SAUVEGARDE_MAITRISEE_EDITION_3, NIVEAU, false
	)
	var trois_ordinaire := Formules.valeur(
		GameConstants.TERME_SAUVEGARDE_ORDINAIRE_EDITION_3, NIVEAU, false
	)
	_verifier(
		trois_maitrisee > trois_ordinaire,
		"3e : la sauvegarde maîtrisée passe devant l'ordinaire (%d contre %d)" % [
			trois_maitrisee, trois_ordinaire
		]
	)
	_egal(trois.get_stat_totale("volonte"), 3 + trois_maitrisee, "3e : maîtrisée, la formule de sa classe")
	_egal(trois.get_stat_totale("vigueur"), 1 + trois_ordinaire, "3e : non maîtrisée, la seconde formule")
	_egal(quatre.get_stat_totale("volonte"), 3 + NIVEAU_4E, "4e : toutes les sauvegardes")
	_egal(five_save(cinq, "volonte"), 3 + NIVEAU_5E, "5e : maîtrisée")
	_egal(cinq.get_stat_totale("vigueur"), 1, "5e : non maîtrisée, aucun bonus")

	# ⚠️⚠️ ET CE QUE LE TERME DE LA 3e NE DOIT ATTEINDRE SOUS AUCUN PRÉTEXTE : son ATTAQUE (sa table de
	# classe porte tout) et ses COMPÉTENCES (payées en points, donc le RANG). C'est le vrai risque de ce
	# changement, et il se mesure sur les TROIS sauvegardes ET sur les deux autres grandeurs.
	for sauvegarde in GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE:
		_verifier(
			trois.get_terme_edition(sauvegarde) > 0,
			"3e : la sauvegarde « %s » reçoit bien son terme" % sauvegarde
		)
	_egal(trois.get_terme_edition("attaque"), 0, "3e : l'attaque reste à la table de sa classe")
	_egal(
		trois.get_terme_edition("perception"), trois.get_rang_competence("perception"),
		"3e : une compétence garde son RANG, et ne prend pas le terme des sauvegardes"
	)

	# --- CE QUI N'EST JAMAIS TOUCHÉ : les points de vie, les réserves, les dégâts.
	_egal(quatre.get_stat_totale("pv_max"), 40, "Les PV ne suivent pas le niveau (ni 4e ni 5e)")
	_egal(cinq.get_stat_totale("mp_max"), 5, "Les réserves non plus")
	_fin("Trois fiches de même niveau : seule l'édition change les totaux")


## ==============================================================================
## 3. L'ÉDITION SUIT LA FICHE, PAS LA PARTIE
## ==============================================================================

func test_l_edition_suit_la_fiche() -> void:
	_debut("Deux créatures d'éditions différentes dans le même combat")
	var ancien := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var trois := _temoin(GameConstants.EditionD20.EDITION_3)
	var cinq := _temoin(GameConstants.EditionD20.EDITION_5)
	_egal(trois.get_stat_totale("attaque"), 10, "L'une reste à sa table")
	_egal(cinq.get_stat_totale("attaque"), 10 + NIVEAU_5E, "L'autre reçoit son bonus de maîtrise")

	# ⚠️ Hors du d20, le terme ne s'applique pas : une fiche du d100 porte elle aussi une édition
	# (à sa valeur par défaut), et un bonus de maîtrise n'y aurait aucun sens. En d100 l'Attaque se
	# DÉDUIT de la Force (« Att = For + l'écart de la fiche ») : c'est ce total-là qu'on attend, sans
	# les 4 points de la 5e.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_egal(
		cinq.get_stat_totale("attaque"), cinq.get_stat_totale("force") + cinq.bonus_attaque,
		"En d100, aucune édition ne s'applique"
	)
	_egal(cinq.get_bonus_edition(), NIVEAU_5E, "…même si le terme de l'édition se calcule toujours")
	GameState.systeme_de_regles = ancien
	_fin("Deux créatures d'éditions différentes dans le même combat")


## ==============================================================================
## 4. LES CLASSES DE MONSTRES
## ==============================================================================

func test_les_monstres_ont_leur_classe() -> void:
	_debut("Une classe de monstre porte son édition, et la fiche la recopie")
	# ⚠️⚠️ AUCUNE CLASSE N'EST NOMMÉE ICI, ET C'EST VOULU. Ce test nommait `MONSTRE_3ED` / `MONSTRE_4ED` /
	# `MONSTRE_5ED` : l'auteur les a remplacés par des familles de types de créatures par édition (encore sans
	# définition, il les pose en placeholder) — et la suite ne compilait plus du tout, sans qu'aucune ligne de
	# moteur ne soit en cause. On cherche donc les classes DE MONSTRE **par leur archétype**, et on lit ce
	# qu'elles portent : un renommage de l'énuméré ne peut plus tuer ce fichier.
	var verifiees := 0
	for id_classe in GameConstants.Classes.values():
		if DefinitionsPersonnage.ARCHETYPE_PAR_CLASSE.get(id_classe) != DefinitionsPersonnage.Archetype.MONSTRE:
			continue
		var def_classe: DefinitionClasse = DefinitionsPersonnage.get_classe(id_classe)
		if def_classe == null:
			# ⚠️ Une classe SANS définition n'est pas une faute : c'est un placeholder de l'énuméré, posé pour
			# plus tard (voir la fin de GameConstants.Classes). Ce test ne juge que ce qui existe.
			continue
		verifiees += 1
		# LA RÈGLE QUE CE TEST DÉFEND : la fiche d'un monstre prend l'édition de SA CLASSE, et c'est elle qui
		# suit la progression (voir DefinitionClasse.edition et FicheEntite.appliquer_definition_classe).
		var monstre := FicheEntite.new()
		monstre.classe = id_classe
		monstre.appliquer_definition_classe()
		# ⭐⭐⭐⭐⭐ LA RÈGLE DEPUIS LE 5 JANV. 2027 (décision de l'auteur : « laisse la fiche en prioritaire si elle
		# l'écrit ») : la fiche MUETTE (`EDITION_SELON_LA_CLASSE`) joue l'édition de sa classe — c'est `get_edition()`
		# qui le dit, jamais le champ, qui peut porter -1.
		_egal(
			monstre.get_edition(), def_classe.edition,
			"%s : la fiche d'un monstre prend l'édition de sa classe" % def_classe.nom
		)
		# ⚠️ LE BESTIAIRE ÉCRIT SES NOMBRES : une classe de monstre ne porte pas de table d'attaque. Le d100
		# est exempté — ses attaques viennent de ses propres règles (ReglesD100), pas d'une table de classe.
		if DefinitionsPersonnage.SYSTEMES_PAR_CLASSE.get(id_classe) != GameConstants.SystemeRegles.D100:
			_verifier(
				def_classe.attaque.is_empty(),
				"%s : sans table d'attaque — le bestiaire écrit ses nombres" % def_classe.nom
			)
	_verifier(verifiees > 0, "Le catalogue porte au moins une classe de monstre définie")
	_fin("Une classe de monstre porte son édition, et la fiche la recopie")


## ==============================================================================

## ==============================================================================
## 5. LA PROGRESSION D'ATTAQUE DE LA 3e (demande de l'auteur, 25 déc. 2026)
## ==============================================================================

func test_la_progression_d_attaque_de_la_troisieme() -> void:
	_debut("3e : l'attaque suit la progression de sa CLASSE, et le défaut ne change rien")

	# 1. LE DÉFAUT, D'ABORD — c'est la promesse qui accompagne ce réglage : une classe qui ne déclare RIEN
	#    (une formule VIDE) laisse le terme à 0, donc la fiche garde exactement son `bonus_attaque`.
	var sans := _fiche_avec_progression("", NIVEAU)
	sans.bonus_attaque = 10
	_egal(sans.get_terme_edition("attaque"), 0, "Formule vide : aucun terme, exactement comme avant")
	_egal(sans.get_stat_totale("attaque"), 10, "…et la fiche garde son attaque telle quelle")

	# 2. LES TROIS PROGRESSIONS, lues par la même porte que le combat. ⚠️ AUCUNE VALEUR N'EST RECOPIÉE :
	#    les formules viennent du CATALOGUE (`GameConstants.PROGRESSIONS_D_ATTAQUE_3E`, où vivent les trois
	#    progressions du livre), et l'essai vérifie en plus qu'elles s'ORDONNENT comme l'auteur les a
	#    décrites — c'est ça, la règle ; leurs valeurs, elles, se règlent au catalogue.
	var progressions: Array[String] = []
	for formule in GameConstants.PROGRESSIONS_D_ATTAQUE_3E:
		if not formule.is_empty():
			progressions.append(formule)
	_egal(progressions.size(), 3, "Le catalogue propose les trois progressions du livre")

	var terme := {}
	for formule in progressions:
		var fiche := _fiche_avec_progression(formule, NIVEAU)
		terme[formule] = fiche.get_terme_edition("attaque")
		_egal(
			terme[formule], Formules.valeur(formule, NIVEAU, false),
			"Le terme de « %s » est bien la formule que la classe déclare" % formule
		)
	_verifier(
		terme[progressions[0]] > terme[progressions[1]]
			and terme[progressions[1]] > terme[progressions[2]],
		"Le combattant progresse plus vite que le clerc, qui progresse plus vite que le magicien (%s)"
			% str(terme)
	)

	# 3. ET ELLE ARRIVE DANS L'ATTAQUE : le total est le champ de la fiche PLUS ce terme.
	var combattant := _fiche_avec_progression(progressions[0], NIVEAU)
	combattant.bonus_attaque = 10
	_egal(
		combattant.get_stat_totale("attaque"),
		10 + terme[progressions[0]],
		"Le total de l'attaque ajoute la progression de la classe à ce que porte la fiche"
	)

	# 4. ⭐⭐⭐⭐⭐ CE QU'ELLE DEVIENT, DEPUIS LE 5 JANV. 2027 : le terme d'attaque et la table d'attaque sont des
	#    DONNÉES, lues sur la fiche puis sur sa CLASSE, et « terme + table » s'applique aux TROIS éditions
	#    (c'est la demande de l'auteur : « on lit l'attaque quelle que soit l'édition : terme + table »). Une
	#    fiche de 4e ou de 5e dont la CLASSE porte une progression de 3e reçoit donc cette progression :
	#    l'édition de la fiche ne l'annule plus, c'est la donnée qui parle. Ce qu'un catalogue fait de
	#    différent d'une édition à l'autre, c'est écrire « 0 » (3e), « niveau / 2 » (4e) ou la maîtrise (5e)
	#    sur la classe — et la fiche, si elle veut autre chose que sa classe.
	# ⚠️ LA COMMUTATION PAR ÉDITION N'EXISTE PLUS POUR L'ATTAQUE. `get_bonus_edition()` demeure — il sert
	#    encore la CA, l'initiative, les sauvegardes et les compétences — mais il n'est plus ce qui décide
	#    de l'attaque.
	for edition in [GameConstants.EditionD20.EDITION_4, GameConstants.EditionD20.EDITION_5]:
		var autre := _fiche_avec_progression(
			progressions[0], NIVEAU, edition
		)
		autre.bonus_attaque = 10
		_egal(
			autre.get_terme_edition("attaque"), Formules.valeur(progressions[0], NIVEAU, false),
			"Le terme + la table de la CLASSE s'appliquent quelle que soit l'édition de la fiche"
		)
	_egal(
		combattant.get_terme_edition("perception"), combattant.get_rang_competence("perception"),
		"3e : une compétence garde son RANG"
	)
	_fin("3e : l'attaque suit la progression de sa CLASSE, et le défaut ne change rien")


## ⚠️⚠️ POURQUOI UNE FICHE À CLASSE INJECTÉE : aucune classe du projet ne déclare encore de progression
## d'attaque de 3e (le défaut, AUCUNE, est justement ce qui garantit qu'aucune ne bouge). Éprouver la règle
## demande donc une définition montée à la main — et la voie normale (`DefinitionsPersonnage`) est un
## catalogue statique, sans porte d'écriture. On surcharge la LECTURE de la classe, comme les espions de
## `test_application_effets.gd` surchargent leurs règles. Rien n'est écrit dans les .tres du projet.
class FicheAvecProgression extends FicheEntite:
	var def_classe: DefinitionClasse = null

	func get_definition_classe() -> DefinitionClasse:
		return def_classe


## La fiche de cet essai : un niveau, une édition, et la FORMULE de progression que sa classe déclare.
func _fiche_avec_progression(
	progression: String,
	niveau: int,
	edition: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_3
) -> FicheEntite:
	var fiche := FicheAvecProgression.new()
	fiche.nom = "Témoin de progression"
	fiche.edition = edition
	fiche.level = niveau
	var def_classe := DefinitionClasse.new()
	def_classe.nom = "Classe de l'essai"
	def_classe.edition = edition
	def_classe.attaque = progression
	fiche.def_classe = def_classe
	return fiche


## Un témoin : trois fiches IDENTIQUES (mêmes caractéristiques, mêmes champs, même niveau), dont
## seule l'édition change. Tout écart mesuré vient donc de l'édition.
func _temoin(edition: GameConstants.EditionD20) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin"
	fiche.edition = edition
	fiche.level = NIVEAU
	fiche.bonus_attaque = 10
	# ⭐⭐⭐⭐⭐ LE TERME D'ATTAQUE EST UNE DONNÉE (5 janv. 2027) : il ne se calcule plus d'après l'édition de la
	# fiche, il se LIT sur la fiche puis sur sa classe. Le témoin doit donc l'écrire, comme le fait la classe
	# de chaque édition — sans quoi, muet et SANS CLASSE, il suivrait celle du catalogue par défaut (MONSTRE),
	# qui porte la maîtrise, et les trois éditions se confondraient.
	fiche.terme_attaque = terme_de_l_edition(edition)
	# ⚠️ Les degrés se rangent sous l'identifiant CANONIQUE de la compétence : « Crochetage » et
	# « Désamorçage » ne sont qu'un seul savoir (GameConstants.COMPETENCES), donc une seule entrée.
	# Le crochetage, lui, n'est maîtrisé par personne : il reste à 0 dans les trois éditions.
	fiche.classe_armure = 15
	fiche.vigueur = 1
	fiche.reflexe = 2
	fiche.volonte = 3
	fiche.pv_max = 40
	fiche.mp_max = 5
	fiche.perception = 2
	fiche.degres_competences = { "perception": 1.0, "discretion": 0.5 }
	fiche.sauvegardes_maitrisees = ["volonte"] as Array[String]
	return fiche


## Ce qu'une CLASSE déclare comme terme d'attaque dans chaque édition — les formules du catalogue, LISES
## ici et jamais recopiées (voir GameConstants.TERME_DEMI_NIVEAU et DD_BONUS_DE_MAITRISE). C'est le « terme »
## de la règle « terme + table, quelle que soit l'édition » : la 3e n'en veut aucun, la 4e prend la moitié du
## niveau, la 5e la maîtrise.
func terme_de_l_edition(edition: GameConstants.EditionD20) -> String:
	match edition:
		GameConstants.EditionD20.EDITION_4:
			return GameConstants.TERME_DEMI_NIVEAU
		GameConstants.EditionD20.EDITION_5:
			return GameConstants.DD_BONUS_DE_MAITRISE
	return "0"


## Le total d'une sauvegarde, lu comme le fait le moteur (par get_stat_totale), mais en nommant
## l'intention : « la sauvegarde de Volonté de cette fiche ».
func five_save(fiche: FicheEntite, nom: String) -> int:
	return fiche.get_stat_totale(nom)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
