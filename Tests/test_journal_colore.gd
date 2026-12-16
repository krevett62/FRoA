extends Node

## ⭐⭐⭐ LE VOCABULAIRE DU JOURNAL, ÉPROUVÉ SANS AUCUN ÉCRAN (14 déc. 2026).
##
## Décision de l'auteur : « Le module écrit déjà en couleur […] rendra les mêmes couleurs quel que soit
## l'utilisateur final. » La palette et les trois façons de colorer vivent donc dans GameConstants, une fois pour
## toutes — un piège, un autel, un sort et un coup d'épée se lisent de la même façon.
##
## ⚠️ ON N'ÉCRIT AUCUNE COULEUR EN DUR ICI : on éprouve la FORME (les balises) et le FAIT que deux camps ne
## s'écrivent pas de la même couleur. Recopier « #dc143c » serait recopier une donnée du jeu, qui tombe le jour
## où l'auteur change sa palette — et il vient justement de dire qu'il y en a une seule.

var echecs: Array[String] = []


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


## Une ligne colorée doit s'OUVRIR par sa balise et SE FERMER par elle : c'est tout ce qu'un RichTextLabel
## demande, et c'est ce qu'on éprouve ici.
func _est_balisee(texte: String) -> bool:
	return texte.begins_with("[color=#") and texte.ends_with("[/color]")


## ==============================================================================
## 1. UN NOM SE LIT SELON SON CAMP
## ==============================================================================

## ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : un héros et un monstre ne s'écrivent PAS de la même couleur. Un test qui se
## contenterait de lire la balise passerait aussi bien si les deux camps partageaient la même teinte — et c'est
## précisément ce qu'un écran ne veut pas.
func test_un_nom_se_lit_selon_son_camp() -> void:
	_debut("Un nom de héros et un nom de monstre ne s'écrivent pas de la même couleur")

	var heros := GameConstants.colorer_un_nom("Alpha", true)
	var monstre := GameConstants.colorer_un_nom("Griffu", false)

	_verifier(_est_balisee(heros), "Un nom de héros est coloré : « %s »" % heros)
	_verifier(_est_balisee(monstre), "Un nom de monstre est coloré : « %s »" % monstre)
	_verifier(heros.contains("Alpha"), "…et le nom s'y trouve, entier")
	_verifier(monstre.contains("Griffu"), "…des deux côtés")
	_verifier(
		heros != monstre,
		"Un héros et un monstre ne s'écrivent pas de la même couleur — la seule chose qui distingue les deux"
	)

	_fin("Un nom de héros et un nom de monstre ne s'écrivent pas de la même couleur")


## ==============================================================================
## 2. UNE CAPACITÉ ET UNE LIGNE
## ==============================================================================

## ⭐⭐ Le nom d'un sort se colore par le même chemin qu'un nom de créature, et une ligne entière s'enveloppe
## dans la couleur de son événement. C'est cette enveloppe que l'écran de combat pose depuis toujours, et que
## les pièges et les autels poseront désormais aussi.
func test_une_capacite_et_une_ligne_se_colorent() -> void:
	_debut("Un nom de capacité et une ligne entière se colorent par le même vocabulaire")

	var capacite := GameConstants.colorer_une_capacite("Boule de feu")
	_verifier(_est_balisee(capacite), "Un nom de capacité est coloré : « %s »" % capacite)
	_verifier(capacite.contains("Boule de feu"), "…et le nom s'y trouve, entier")

	var ligne := GameConstants.colorer_une_ligne("Round 2", GameConstants.COULEUR_SEPARATEUR_LOG)
	_verifier(_est_balisee(ligne), "Une ligne entière est colorée : « %s »" % ligne)
	_verifier(ligne.contains("Round 2"), "…et son texte s'y trouve, entier")

	_fin("Un nom de capacité et une ligne entière se colorent par le même vocabulaire")


## ==============================================================================
## 3. LA PARENTHÈSE D'UNE CAPACITÉ DU d100 (20 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LA FORME DICTÉE PAR L'AUTEUR, ses mots : « la ligne doit se lire NomA lance Capacité sur NomB (si option
## touche toujours -> toucher auto sinon Jet|stat attaque|stat defense [seuil], XXX dégâts de "Element" [stats
## degats|effet pouvoir|stat defense degats] et si effet secondaire : jet vs seuil comme pour l'attaque avec les
## détails…) ».
##
## ⚠️⚠️ LE DÉFAUT QU'ON FERME ICI, et l'auteur l'a montré par sa capture : `nathu.tres` porte
## `touche_toujours = true`, et le journal affichait quand même « Jet 89 | Att 128 (seuil 0) | Déf 0 | 187 dégâts
## de lumière ». Un dé que le joueur croyait décisif alors que le pouvoir touche de toute façon.
##
## ⚠️⚠️ L'ESSAI MONTE SON PROPRE POUVOIR, selon la règle du projet (l'auteur règle ses données entre deux essais :
## un essai ne lit jamais une valeur du catalogue, il en éprouve le MÉCANISME). Les valeurs ci-dessous ne sont donc
## pas « les siennes » : elles sont là pour que chaque morceau de la parenthèse soit RECONNAISSABLE.
func test_la_parenthese_d100_suit_la_forme_demandee() -> void:
	_debut("La parenthèse d'une capacité du d100 suit la forme dictée par l'auteur")

	var params := ParametresD100.new()
	params.stat_attaque = "magie"
	params.stat_defense = "mdf"
	params.seuil_touche = "40"
	params.stat_degats = "magie"
	params.modificateur_degats = "160"
	params.stat_defense_degats = "mdf"

	var coup := ResultatAttaque.new()
	coup.issue = ResultatAttaque.Issue.TOUCHE
	coup.jet = 43
	coup.attaque = 128
	coup.defense = 0
	coup.degats = 187

	# ① L'OPTION ALLUMÉE : tout le bloc du jet est remplacé par le mot que l'auteur a écrit.
	params.touche_toujours = true
	var avec: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, params.seuil_touche, "128", GameConstants.TypeDegats.FEU, params
	)
	_verifier(
		avec.begins_with(JournalDeCombat.MOT_DU_TOUCHER_AUTO),
		"« %s » ouvre la parenthèse : « %s »" % [JournalDeCombat.MOT_DU_TOUCHER_AUTO, avec]
	)
	_verifier(
		not avec.contains(str(coup.jet)),
		"…et LE DÉ N'Y EST PLUS : il ne décidait rien, le pouvoir touche de toute façon"
	)
	_verifier(avec.contains("dégâts"), "…mais les dégâts restent, avec leur élément")
	_verifier(
		avec.contains(params.stat_degats),
		"…et la stat de dégâts du classeur y est, NOMMÉE (« %s »)" % params.stat_degats
	)

	# ② L'OPTION ÉTEINTE : le jet revient, avec ce qui attaque, ce qui défend, et le seuil du classeur.
	params.touche_toujours = false
	var sans: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, params.seuil_touche, "128", GameConstants.TypeDegats.FEU, params
	)
	_verifier(sans.contains(JournalDeCombat.MOT_DU_JET), "Sans l'option, le jet revient : « %s »" % sans)
	_verifier(sans.contains(str(coup.jet)), "…avec son dé")
	_verifier(sans.contains(params.stat_attaque), "…et la stat qui attaque, nommée par le classeur")
	_verifier(sans.contains(params.stat_defense), "…et celle qui défend, nommée elle aussi")
	_verifier(sans.contains(params.seuil_touche), "…et le seuil du classeur")

	# ③ LE d20 N'EST PAS TOUCHÉ : sans les colonnes du classeur (`null`), c'est EXACTEMENT le texte d'avant.
	var d20: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, "", "8", GameConstants.TypeDegats.MAGIQUE
	)
	_verifier(d20.contains(JournalDeCombat.MOT_DU_JET), "Un pouvoir du d20 garde son jet : « %s »" % d20)
	_verifier(
		not d20.contains(JournalDeCombat.MOT_DU_TOUCHER_AUTO),
		"…et ne connaît pas « %s » : la forme d100 ne déborde pas sur son système" % JournalDeCombat.MOT_DU_TOUCHER_AUTO
	)

	_fin("La parenthèse d'une capacité du d100 suit la forme dictée par l'auteur")
