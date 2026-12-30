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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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
## 3. LA PARENTHÈSE D'UNE CAPACITÉ DU d100 (16 déc. 2026)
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

	# ⚠️ MOT_DU_JET et MOT_DU_TOUCHER_AUTO sont des CLÉS de traduction (voir `JournalDeCombat`) : le journal écrit
	# leur TEXTE, et c'est lui que ces essais cherchent dans la ligne.
	var mot_du_jet: String = Traduction.texte(JournalDeCombat.MOT_DU_JET)
	var mot_du_toucher_auto: String = Traduction.texte(JournalDeCombat.MOT_DU_TOUCHER_AUTO)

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
	# ⭐⭐⭐ CE QUE LA RÈGLE A MESURÉ POUR LES DÉGÂTS (voir ReglesD100.valeurs_degats et ResultatAttaque.formule_degats) :
	# l'essai le monte comme la règle le remplit, sinon il éprouverait une ligne que le jeu n'écrit jamais.
	coup.formule_degats = {
		"stat_degats": "magie",
		"valeur_stat": 96,
		"modificateur": 160,
		"nom_defense": "mdf",
		"defense": 12,
		"valeur": 256,
		"facteur": 1.0,
	}

	# ① L'OPTION ALLUMÉE : tout le bloc du jet est remplacé par le mot que l'auteur a écrit.
	params.touche_toujours = true
	var avec: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, params.seuil_touche, "128", GameConstants.TypeDegats.FEU, params
	)
	_verifier(
		avec.begins_with(mot_du_toucher_auto),
		"« %s » ouvre la parenthèse : « %s »" % [mot_du_toucher_auto, avec]
	)
	# ⚠️⚠️ L'ESSAI CHERCHAIT LE NOMBRE DU JET DANS TOUTE LA LIGNE (24 déc. 2026), et il tombait pour une
	# raison bête : le code couleur du feu est « #dc143c », qui contient « 43 ». On vérifie donc ce que la
	# règle dit vraiment — le BLOC DU JET a disparu (ni mot, ni seuil, ni attaque de l'attaque), remplacé
	# par le mot du toucher automatique.
	_verifier(
		not avec.contains(mot_du_jet),
		"…et le mot du JET n'y est plus : il ne décidait rien, le pouvoir touche de toute façon"
	)
	_verifier(
		not avec.contains(str(coup.attaque)) and not avec.contains("seuil"),
		"…ni l'attaque ni le seuil : le bloc du jet est REMPLACÉ, pas raccourci — « %s »" % avec
	)
	_verifier(avec.contains("dégâts"), "…mais les dégâts restent, avec leur élément")
	# ⭐⭐⭐ LE NOM DE LA STAT **ET SA VALEUR** (demande de l'auteur du 16 déc. 2026 : « Sur les dégâts de la capacité
	# magie et mdf n'affichent pas leur valeurs à côté ») : sans le 96, le lecteur voit un nom et un bonus sans
	# pouvoir savoir ce que la stat pesait.
	_verifier(
		avec.contains("%s %d" % [params.stat_degats, coup.formule_degats["valeur_stat"]]),
		"…et la stat de dégâts y est AVEC SA VALEUR : « %s »" % avec
	)
	_verifier(
		avec.contains("%s %d" % [coup.formule_degats["nom_defense"], coup.formule_degats["defense"]]),
		"…et la stat qui défend les dégâts aussi, avec la sienne"
	)
	# ⚠️ Le facteur ne parle QUE s'il a changé quelque chose : à 1, celui de l'essai se tait.
	_verifier(not avec.contains("×"), "Un facteur de 1 ne s'écrit pas")
	coup.formule_degats["facteur"] = 0.5
	var attenue: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, params.seuil_touche, "128", GameConstants.TypeDegats.FEU, params
	)
	_verifier(
		attenue.contains("×0,5"),
		"Un facteur qui AMOINDRIT s'écrit, en français : « %s »" % attenue
	)
	coup.formule_degats["facteur"] = 1.0

	# ② L'OPTION ÉTEINTE : le jet revient, avec ce qui attaque, ce qui défend, et le seuil du classeur.
	params.touche_toujours = false
	var sans: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, params.seuil_touche, "128", GameConstants.TypeDegats.FEU, params
	)
	_verifier(sans.contains(mot_du_jet), "Sans l'option, le jet revient : « %s »" % sans)
	_verifier(sans.contains(str(coup.jet)), "…avec son dé")
	_verifier(sans.contains(params.stat_attaque), "…et la stat qui attaque, nommée par le classeur")
	_verifier(sans.contains(params.stat_defense), "…et celle qui défend, nommée elle aussi")
	_verifier(sans.contains(params.seuil_touche), "…et le seuil du classeur")

	# ③ LE d20 N'EST PAS TOUCHÉ : sans les colonnes du classeur (`null`), c'est EXACTEMENT le texte d'avant.
	var d20: String = JournalDeCombat.detail_du_coup_de_pouvoir(
		coup, "", "8", GameConstants.TypeDegats.MAGIQUE
	)
	_verifier(d20.contains(mot_du_jet), "Un pouvoir du d20 garde son jet : « %s »" % d20)
	_verifier(
		not d20.contains(mot_du_toucher_auto),
		"…et ne connaît pas « %s » : la forme d100 ne déborde pas sur son système" % mot_du_toucher_auto
	)

	_fin("La parenthèse d'une capacité du d100 suit la forme dictée par l'auteur")


## ⭐⭐⭐ LE JET DE L'EFFET SECONDAIRE, DIT COMME CELUI DE LA TOUCHE (16 déc. 2026, dernière clause de la phrase de
## l'auteur : « et si effet secondaire : jet vs seuil comme pour l'attaque avec les détails »).
##
## ⚠️⚠️ CE QUI ÉTAIT FAUX AVANT : l'effet secondaire s'affichait sur sa PROPRE ligne — « Sauvegarde de X : mdf 12
## contre 30 : raté » —, sans son DÉ, alors que la règle en lance un depuis toujours
## (`ReglesD100.resoudre_effet_secondaire` : `DiceUtils.random_int(1, DICE_BASE)`). Le dé ne remontait simplement pas
## jusqu'au journal : la règle ne rendait qu'un oui/non.
##
## ⚠️ L'ESSAI MONTE SES VALEURS (aucune donnée du catalogue) : il éprouve la FORME — le dé, ce qui attaque, ce qui
## défend, le seuil, le verdict — et les deux cas que la règle distingue.
func test_le_jet_de_l_effet_secondaire_se_dit_comme_celui_de_la_touche() -> void:
	_debut("Le jet de l'effet secondaire se dit comme celui de la touche")
	# Les deux mots sont des CLÉS de traduction : la ligne écrite porte leur TEXTE.
	var mot_du_jet: String = Traduction.texte(JournalDeCombat.MOT_DU_JET)
	var mot_du_toucher_auto: String = Traduction.texte(JournalDeCombat.MOT_DU_TOUCHER_AUTO)

	# Ce que la règle rend d'un jet ordinaire (voir ReglesD100.details_effet_secondaire) : tout est déjà mesuré.
	var details := {
		"reussi": false,
		"tire": true,
		"touche_toujours": false,
		"jet": 45,
		"valeur": 41,
		"seuil": 30,
		"valeur_attaque": 8,
		"valeur_defense": 12,
		"stat_attaque": "mental",
		"stat_defense": "mdf",
	}
	var ligne: String = JournalDeCombat.detail_de_l_effet_secondaire(details)
	_verifier(ligne.contains(mot_du_jet), "L'effet secondaire porte son jet : « %s »" % ligne)
	_verifier(ligne.contains("45"), "…avec le dé que la RÈGLE a lancé (pas un dé relancé ici)")
	_verifier(ligne.contains("mental"), "…et la stat qui attaque, nommée par le classeur")
	_verifier(ligne.contains("mdf"), "…et celle qui défend")
	_verifier(ligne.contains("30"), "…et le seuil, comme sur une attaque")
	_verifier(ligne.contains("raté"), "…et le verdict, que le joueur doit pouvoir lire")

	# « Toujours réussi » (l'option du classeur) ne tire AUCUN dé : on le dit, plutôt qu'un « Jet 0 » inventé.
	details["touche_toujours"] = true
	details["reussi"] = true
	details["tire"] = false
	details["jet"] = 0
	var toujours: String = JournalDeCombat.detail_de_l_effet_secondaire(details)
	_verifier(
		toujours.contains(mot_du_toucher_auto),
		"Un effet secondaire toujours réussi dit « %s » : « %s »" % [mot_du_toucher_auto, toujours]
	)
	_verifier(not toujours.contains(mot_du_jet), "…et n'affiche aucun dé")

	# Un système sans colonnes de classeur n'a rien à dire : c'est le d20, et sa ligne ne change pas d'un mot.
	_egal(
		JournalDeCombat.detail_de_l_effet_secondaire({}), "",
		"Sans les valeurs du classeur, le journal se tait (le d20 garde sa ligne)"
	)

	# ⭐⭐⭐ UN SEUIL DE 0 (« Eff TV » du classeur : « réussit toujours ») REÇOIT LE MÊME TRAITEMENT QUE L'OPTION DITE
	# « TOUCHE TOUJOURS » (accord de l'auteur, 16 déc. 2026 : « même traitement en effet bien vu ») : le dé ne décide
	# rien, il ne s'affiche pas.
	var seuil_nul := {
		"reussi": true, "tire": true, "touche_toujours": false,
		"jet": 45, "valeur": 41, "seuil": 0,
		"valeur_attaque": 8, "valeur_defense": 12,
		"stat_attaque": "", "stat_defense": "",
	}
	var nul: String = JournalDeCombat.detail_de_l_effet_secondaire(seuil_nul)
	_verifier(
		nul.contains(mot_du_toucher_auto),
		"Un seuil de 0 dit « %s » comme la touche : « %s »" % [mot_du_toucher_auto, nul]
	)

	# ⚠️⚠️ MAIS LE SEUIL DE 0 N'EST PAS UN MENSONGE : un ÉCHEC CRITIQUE le rate quand même (voir
	# ReglesD100.details_effet_secondaire) — et là le dé COMPTE, donc on le montre.
	seuil_nul["reussi"] = false
	seuil_nul["jet"] = 3
	var nul_rate: String = JournalDeCombat.detail_de_l_effet_secondaire(seuil_nul)
	_verifier(
		nul_rate.contains(mot_du_jet),
		"Un seuil de 0 raté MONTRE son dé (l'échec critique l'a bien manqué) : « %s »" % nul_rate
	)
	_verifier(not nul_rate.contains(mot_du_toucher_auto), "…et ne prétend pas que la touche était sûre")

	_fin("Le jet de l'effet secondaire se dit comme celui de la touche")
