extends Node

## ⭐⭐⭐ L'APERÇU D'UN COUP ET SA FENÊTRE (21 déc. 2026) — « les valeurs importantes pour toucher […] pas les
## valeurs de la fiche, mais les valeurs modifiées en % avec l'esquive adverse et les équipements utilisés ».
##
## ⚠️⚠️ CE QUE CET ESSAI VERROUILLE, ET C'EST LE CŒUR DE LA DEMANDE :
##   1. les deux pourcentages sont ceux du MODE, et ils BOUGENT quand l'esquive d'en face bouge ou quand l'arme tenue
##      change — sans quoi l'écran afficherait autre chose que ce que le dé juge ;
##   2. la fourchette de dégâts est celle des RÈGLES : le coup joué par le combat tombe DEDANS, toujours ;
##   3. ⭐⭐⭐ l'aperçu NE LANCE AUCUN DÉ : c'est mesuré par le tirage qui suit (même graine, même tirage, avec et sans
##      aperçu) — sans quoi un affichage décalerait tous les jets du combat, et le joueur rejouerait sa partie
##      autrement ;
##   4. la fenêtre se remplit, donne à chacun la couleur de SON camp, et se referme en émettant son signal.
##
## ⚠️ AUCUN CHIFFRE DU CATALOGUE N'EST RECOPIÉ : les valeurs attendues sont LUES sur les mêmes portes que le combat
## (`ReglesStrategiques.chances_de_toucher`, `bonus_de_toucher`) ou DÉDUITES d'une comparaison (plus d'agilité en face
## ⇒ moins de chances de toucher). Une donnée retouchée par l'auteur ne fait donc pas rougir cet essai.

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


## ⚠️ UN COMBATTANT MONTÉ ICI, jamais lu dans les ressources de l'auteur : ses caractéristiques sont posées par
## l'essai, et tout ce que les règles en tirent se LIT ensuite sur elles.
func _un_combattant(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.level = 5
	fiche.pv_max = 40
	fiche.pv_actuels = 33
	fiche.mp_max = 12
	fiche.mp_actuels = 8
	fiche.force = 8
	fiche.dexterite = 6
	fiche.agilite = 5
	fiche.intelligence = 4
	fiche.mental = 4
	fiche.chance = 5
	return fiche


## ⭐ L'ARME TENUE — montée ici elle aussi, et portée par la règle du jeu : un objet se porte par son TYPE et son
## EMPLACEMENT (`equiper_item` refuse un objet sans emplacement), et il doit être au sac avant d'être pris en main.
## C'est ce qui rend l'essai capable de mesurer la part de l'ÉQUIPEMENT dans les deux pourcentages.
func _poser_une_arme(fiche: FicheEntite, nom: String, bonus_toucher: int, bonus_critique: int) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = nom
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.bonus_toucher = bonus_toucher
	arme.bonus_critique = bonus_critique
	fiche.inventaire.append(arme)
	fiche.equiper_item(arme)
	return arme


## ==============================================================================
## 1. LES DEUX POURCENTAGES SONT CEUX DU MODE — ESQUIVE ADVERSE ET ÉQUIPEMENT COMPRIS
## ==============================================================================

func test_les_pourcentages_suivent_l_esquive_et_l_equipement() -> void:
	_debut("Les deux pourcentages suivent l'esquive d'en face et l'arme tenue")

	var regles := ReglesStrategiques.new()
	var attaquant := _un_combattant("L'attaquant de l'essai")
	var defenseur := _un_combattant("Le défenseur de l'essai")
	_poser_une_arme(attaquant, "L'arme de l'essai", 7, 3)

	var panneau := ApercuDuCoup.d_un_attaquant(regles, attaquant, defenseur)

	# ⭐⭐ LA VALEUR ATTENDUE SE LIT SUR LA PORTE DU MODE, bonus de l'arme compris — c'est exactement la promesse
	# « pas les valeurs de la fiche, mais les valeurs modifiées […] avec les équipements utilisés ».
	_egal(
		int(panneau["toucher"]),
		ReglesStrategiques.chances_de_toucher(attaquant, defenseur,
			ReglesStrategiques.bonus_de_toucher(attaquant)),
		"Le pourcentage de toucher est celui du mode, arme tenue comprise"
	)
	_egal(
		int(panneau["critique"]),
		ReglesStrategiques.chances_de_critique(attaquant, defenseur,
			ReglesStrategiques.bonus_de_critique(attaquant)),
		"…et celui de critique aussi"
	)
	_egal(str(panneau["arme"]), "L'arme de l'essai", "La fenêtre sait avec quoi il frappe")

	# ⚠️⚠️ LES DEUX DISCRIMINANTS, SANS LESQUELS L'ESSAI SERAIT VRAI PAR ACCIDENT : ce n'est pas la valeur NUE de la
	# fiche (le bonus de l'arme compte), et l'esquive d'en face compte vraiment.
	var nu := ReglesStrategiques.chances_de_toucher(attaquant, defenseur)
	_verifier(
		int(panneau["toucher"]) != nu or ReglesStrategiques.bonus_de_toucher(attaquant) == 0,
		"Le pourcentage n'est pas celui sans arme quand l'arme apporte un bonus"
	)
	var avant := int(panneau["toucher"])
	defenseur.agilite = attaquant.agilite + 6
	var apres := int(ApercuDuCoup.d_un_attaquant(regles, attaquant, defenseur)["toucher"])
	_verifier(apres < avant, "Plus d'agilité en face ⇒ moins de chances de toucher (%d puis %d)" % [avant, apres])

	_fin("Les deux pourcentages suivent l'esquive d'en face et l'arme tenue")


## ==============================================================================
## 2. LA FOURCHETTE DE DÉGÂTS EST CELLE DES RÈGLES
## ==============================================================================

## ⭐⭐⭐ L'ÉPREUVE LA PLUS FORTE : on fait JOUER le coup par le combat, et on vérifie que le chiffre qu'il a donné
## tombe dans la fourchette que la fenêtre annonçait. C'est la seule façon de prouver que l'aperçu ne raconte pas une
## autre histoire que le dé — et c'est ce qui compte pour le joueur.
func test_le_coup_joue_tombe_dans_la_fourchette_annoncee() -> void:
	_debut("Le coup joué par le combat tombe dans la fourchette de l'aperçu")

	var regles := ReglesStrategiques.new()
	var attaquant := _un_combattant("L'attaquant de l'essai")
	var defenseur := _un_combattant("Le défenseur de l'essai")
	# Une arme qui touche beaucoup : l'essai veut des coups qui PORTENT, sinon il ne vérifierait rien.
	_poser_une_arme(attaquant, "L'arme de l'essai", 60, 0)

	var annonce := ApercuDuCoup.d_un_attaquant(regles, attaquant, defenseur)
	var minimum := int(annonce["degats_min"])
	var maximum := int(annonce["degats_max"])
	_verifier(minimum <= maximum, "La fourchette est bien ordonnée (%d-%d)" % [minimum, maximum])
	# ⚠️⚠️ LE PLANCHER SE LIT SUR LA RÈGLE, JAMAIS EN DUR (24 déc. 2026) : cet essai exigeait « au moins 1 point »,
	# mais il éprouve le MODE STRATÉGIQUE, dont le plancher vaut 0 par décision de l'auteur (« en SRPG, les dégâts mini
	# sont bornés à 0, en d100 à 1 » — ses attaques frappent 1 à 3 fois, et trois coups faibles ne doivent pas valoir
	# trois points garantis). L'essai rougissait donc sur une règle juste, en réclamant celle de l'autre système.
	# ⭐ C'est la même leçon que partout ailleurs dans ce projet : le test DEMANDE la valeur, il ne la recopie pas.
	var plancher: int = regles.plancher_des_degats()
	_verifier(
		minimum >= plancher,
		"Un coup annonce au moins le plancher de son système (%d, plancher %d)" % [minimum, plancher]
	)

	# ⚠️ GRAINE FIXE : l'essai est reproductible, et une régression se voit au lieu de dépendre du hasard.
	seed(20261221)
	var portes := 0
	for i in 40:
		var resultat: ResultatAttaque = regles.resoudre_attaque(attaquant, defenseur)
		if not resultat.a_touche():
			continue
		portes += 1
		_verifier(
			resultat.degats >= minimum and resultat.degats <= maximum,
			"Les dégâts joués (%d) tombent dans la fourchette annoncée (%d-%d)" % [
				resultat.degats, minimum, maximum
			]
		)
	_verifier(portes > 0, "L'essai a bien vu des coups porter (%d sur 40)" % portes)

	_fin("Le coup joué par le combat tombe dans la fourchette de l'aperçu")


## ==============================================================================
## 3. L'APERÇU NE LANCE AUCUN DÉ
## ==============================================================================

## ⭐⭐⭐ C'EST LA RÈGLE QUI PROTÈGE LA PARTIE : un affichage qui tire des dés décale TOUS les jets qui suivent, et le
## joueur rejouerait la même partie sans les mêmes coups.
##
## ⚠️⚠️ LA MESURE EST DIRECTE : on remet la MÊME graine, on tire un nombre sans aperçu, puis on remet la graine, on
## appelle l'aperçu, et on retire un nombre. S'il a lancé quoi que ce soit, les deux nombres diffèrent.
func test_l_apercu_ne_lance_aucun_de() -> void:
	_debut("L'aperçu ne lance aucun dé")

	var regles := ReglesStrategiques.new()
	var attaquant := _un_combattant("L'attaquant de l'essai")
	var defenseur := _un_combattant("Le défenseur de l'essai")
	_poser_une_arme(attaquant, "L'arme de l'essai", 5, 2)

	seed(1234)
	var sans_apercu := DiceUtils.random_int(1, 1000000)

	seed(1234)
	ApercuDuCoup.des_deux_cotes(regles, attaquant, defenseur)
	var avec_apercu := DiceUtils.random_int(1, 1000000)

	_egal(avec_apercu, sans_apercu, "Le tirage qui suit est le même : l'aperçu n'a rien lancé")

	_fin("L'aperçu ne lance aucun dé")


## ==============================================================================
## 4. UN SYSTÈME SANS POURCENTAGE N'EN INVENTE PAS
## ==============================================================================

## ⚠️ LA RÈGLE DU PROJET (voir ResultatAttaque.pourcentage_toucher) : les deux pourcentages n'appartiennent qu'AU
## MODE STRATÉGIQUE — le d100 de base, lui, se raconte déjà avec son dé et sa valeur d'attaque. L'aperçu d'un
## système qui n'en donne pas laisse donc les deux clés à -1, et la fenêtre laisse tomber ces deux lignes-là au lieu
## d'écrire un chiffre inventé.
##
## ⚠️⚠️ L'ESSAI PASSE UN `ReglesD100` NU, et c'est le bon témoin : la famille d100 est celle que l'aperçu sert (le
## mode stratégique en descend), et le d100 nu est exactement un système qui n'a rien à dire de ses pourcentages.
func test_un_systeme_sans_pourcentage_n_en_invente_pas() -> void:
	_debut("Un système sans pourcentage n'en invente pas")

	var panneau := ApercuDuCoup.d_un_attaquant(ReglesD100.new(), _un_combattant("Le d100"),
		_un_combattant("La cible du d100"))

	_egal(int(panneau["toucher"]), -1, "Aucun pourcentage de toucher hors du mode stratégique")
	_egal(int(panneau["critique"]), -1, "…ni de critique")
	_verifier(int(panneau["degats_max"]) >= int(panneau["degats_min"]),
		"…mais sa fourchette de dégâts reste annoncée")

	_fin("Un système sans pourcentage n'en invente pas")


## ==============================================================================
## 5. LA FENÊTRE SE REMPLIT, DONNE À CHACUN SA COULEUR, ET SE REFERME
## ==============================================================================

func test_la_fenetre_se_remplit_et_se_ferme() -> void:
	_debut("La fenêtre se remplit, chacun a la couleur de son camp, et elle se ferme")

	var regles := ReglesStrategiques.new()
	var heros := _un_combattant("Le héros de l'essai")
	var monstre := _un_combattant("Le monstre de l'essai")
	_poser_une_arme(heros, "L'arme du héros", 5, 2)

	var scene_du_popup: PackedScene = load("res://Scenes/Battle/popup_du_coup.tscn") as PackedScene
	var popup: PopupDuCoup = scene_du_popup.instantiate() as PopupDuCoup
	add_child(popup)
	var fermetures := [0]
	popup.ferme.connect(func() -> void: fermetures[0] += 1)

	popup.ouvrir(regles, heros, monstre, null, true, false)

	_verifier(popup.visible, "La fenêtre s'ouvre")
	var vignette_du_heros := popup.find_child("VignetteAttaquant", true, false) as Button
	var vignette_du_monstre := popup.find_child("VignetteDefenseur", true, false) as Button
	var nom_du_heros := vignette_du_heros.find_child("LabelNom", true, false) as Label
	var nom_du_monstre := vignette_du_monstre.find_child("LabelNom", true, false) as Label
	_egal(nom_du_heros.text, heros.nom, "Le héros est nommé à gauche")
	_egal(nom_du_monstre.text, monstre.nom, "L'adversaire est nommé à droite")
	# ⭐⭐⭐ LA COULEUR DU CAMP : la vignette est faite pour un héros (vert) ; la fenêtre la repeint pour l'adversaire
	# avec l'autre couleur du MÊME couple de constantes — c'est la seule chose qu'elle décide du camp.
	_egal(nom_du_heros.get_theme_color("font_color"), GameConstants.COULEUR_ETIQUETTE_HEROS,
		"Le héros garde la couleur des siens")
	_egal(nom_du_monstre.get_theme_color("font_color"), GameConstants.COULEUR_ETIQUETTE_ENNEMI,
		"…et l'adversaire prend celle d'en face")

	# ⭐ SES CHIFFRES : le même panneau, écrit en lignes. On vérifie qu'il y a bien le pourcentage du mode et les
	# dégâts — les deux choses que l'auteur veut lire.
	var lignes := popup.find_child("LignesDefenseur", true, false) as VBoxContainer
	var textes := PackedStringArray()
	# ⚠️⚠️ LA BANDE N'EST PLUS UNE LISTE DE LABELS DEPUIS LE 22 DÉC. 2026 : elle range ses chiffres dans des rangées
	# (la barre de vie, la ligne des pastilles, des couplets), et le `as Label` rendait donc NUL sur le premier d'entre
	# eux — l'essai tombait sur « Invalid access to property or key 'text' on a base object of type 'Nil' », et il le
	# fait depuis ce jour-là. On ramasse donc TOUT ce qui écrit, où que ce soit dans la bande.
	for ligne in _tous_les_textes(lignes):
		textes.append(ligne)
	var tout_ecrit := " | ".join(textes)
	# ⚠️ MOT_DE_DEGATS et MOT_DE_TOUCHE sont des CLÉS de traduction (voir PopupDuCoup) : la fenêtre écrit leur texte.
	_verifier(tout_ecrit.contains(Traduction.texte(PopupDuCoup.MOT_DE_DEGATS)),
		"Les dégâts s'écrivent dans la fenêtre (%s)" % tout_ecrit)
	if ReglesStrategiques.new().pourcentages_du_coup(monstre, heros, null).get("toucher", -1) >= 0:
		_verifier(tout_ecrit.contains(Traduction.texte(PopupDuCoup.MOT_DE_TOUCHE)),
			"Et le pourcentage de toucher aussi (%s)" % tout_ecrit)

	# ⭐ ET ELLE SE REFERME EN LE DISANT : c'est ce que l'écran attend pour reprendre son récit.
	popup.fermer()
	_verifier(not popup.visible, "La fenêtre se cache quand on la referme")
	_egal(fermetures[0], 1, "…et elle le dit à l'écran qui l'a ouverte")

	remove_child(popup)
	popup.free()

	_fin("La fenêtre se remplit, chacun a la couleur de son camp, et elle se ferme")


## TOUT CE QUI S'ÉCRIT DANS UNE BANDE D'INFOCARDS, dans l'ordre où on le lit — les libellés, où qu'ils soient.
##
## ⚠️ LA DESCENTE EST NÉCESSAIRE (24 déc. 2026) : depuis que la bande range ses chiffres dans des rangées, ses enfants
## ne sont plus des labels, et un `as Label` sur le premier venu rend NUL — c'est exactement ce qui faisait rougir
## cette suite, sur un code qui, lui, allait bien.
func _tous_les_textes(racine: Node) -> PackedStringArray:
	var trouves := PackedStringArray()
	for enfant in racine.get_children():
		if enfant is Label:
			trouves.append((enfant as Label).text)
		trouves.append_array(_tous_les_textes(enfant))
	return trouves
