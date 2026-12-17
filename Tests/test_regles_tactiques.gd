extends Node

## ⭐⭐⭐ CE QU'UNE CRÉATURE APPORTE AU PLATEAU, ET DANS QUEL ORDRE ON JOUE (13 déc. 2026).
##
## Le mouvement (« vitesse_cases, avec un défaut quand rien n'est déclaré »), la place sur la grille (le
## gabarit), l'image à poser, et LA FILE D'INITIATIVE — celle du crawler, que l'écran de combat et le combat
## tactique doivent jouer à l'identique.
##
## ⚠️ AUCUNE VALEUR N'EST RECOPIÉE : le défaut de mouvement, la table des gabarits et le prix d'une place se
## LISENT dans GameConstants, et les attentes en découlent.
## ⚠️ L'INITIATIVE NE SE TESTE PAS AVEC DE VRAIS DÉS : le hasard du jet appartient au système de règles (les
## tests de ReglesD20 et ReglesD100 le couvrent déjà). Ici, un SYSTÈME TRUQUÉ rend les jets qu'on lui donne,
## et c'est l'ORDRE — le tri, et l'Agilité maximale calculée une fois — que l'on éprouve.

var echecs: Array[String] = []


## ==============================================================================
## UN SYSTÈME DE RÈGLES TRUQUÉ : il rend les jets qu'on a écrits, et retient ce qu'on lui a passé
## ==============================================================================

class ReglesTruquees extends ReglesCombat:
	var jets: Dictionary = {}
	var agilite_recue: int = -1

	func jet_initiative(cible: FicheEntite, agilite_maximale: int = 0) -> int:
		agilite_recue = agilite_maximale
		return int(jets.get(cible, 0))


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


func _creature(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


func _image(couleur: Color) -> ImageTexture:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(couleur)
	return ImageTexture.create_from_image(image)


## ==============================================================================
## 1. LES POINTS DE MOUVEMENT
## ==============================================================================

func test_les_points_de_mouvement() -> void:
	_debut("La vitesse de la fiche parle, et le défaut du jeu répond aux autres")

	# ⚠️⚠️ LES HÉROS D'AUJOURD'HUI N'ÉCRIVENT AUCUNE VITESSE : c'est le défaut du jeu qui les fait marcher, et
	# c'est cette ligne qui dit que rien n'a changé pour eux.
	var muet := _creature("Muet")
	_egal(muet.vitesse_cases, 0.0, "Une fiche neuve ne déclare aucune vitesse")
	_egal(
		ReglesTactiques.points_de_mouvement(muet),
		GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT,
		"…et se déplace donc du nombre de cases par défaut du jeu"
	)

	# Une vitesse déclarée parle pour elle.
	var rapide := _creature("Rapide")
	rapide.vitesse_cases = 3.0
	_egal(ReglesTactiques.points_de_mouvement(rapide), 3, "Une fiche qui déclare sa vitesse s'en sert")

	# ⚠️ ON NE PREND QUE LES CASES ENTIÈRES : une demi-case ne fait pas un pas.
	var demi := _creature("Demi")
	demi.vitesse_cases = 2.5
	_egal(ReglesTactiques.points_de_mouvement(demi), 2, "Une vitesse de 2,5 donne deux cases, pas trois")

	_egal(ReglesTactiques.points_de_mouvement(null), 0, "Sans fiche, il n'y a pas de mouvement du tout")

	# ⭐⭐ LES EFFETS S'AJOUTENT AU PAS (17 déc. 2026, demande de l'auteur : « on peut peut-être ajouter +2 speed
	# pour le mode tactique ? ») : le total se lit sur la FICHE, jamais sur le champ nu — c'est ce qui permet à
	# « Hâte » d'allonger le pas. ⚠️ Le test MONTE son effet : aucune valeur du catalogue n'est recopiée.
	var hate := EffetCapacite.new()
	hate.type = GameConstants.Effect.BOOST
	hate.cible_stat = GameConstants.EffectTarget.VITESSE_CASES
	hate.formule = "2"
	muet.appliquer_effet_hors_combat(hate, "Hâte")
	_egal(
		ReglesTactiques.points_de_mouvement(muet),
		GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT + 2,
		"Un effet de vitesse s'ajoute au pas : la créature sans vitesse marche le défaut, PLUS ses deux cases"
	)
	rapide.appliquer_effet_hors_combat(hate, "Hâte")
	_egal(ReglesTactiques.points_de_mouvement(rapide), 3 + 2, "…et à une vitesse déclarée, il s'ajoute aussi")

	var entrave := EffetCapacite.new()
	entrave.type = GameConstants.Effect.CURSE
	entrave.cible_stat = GameConstants.EffectTarget.VITESSE_CASES
	entrave.formule = "99"
	var immobile := _creature("Immobile")
	immobile.appliquer_effet_hors_combat(entrave, "Entraves")
	_egal(
		ReglesTactiques.points_de_mouvement(immobile), 0,
		"Un malus ne fait jamais reculer : le plancher est zéro, jamais un mouvement négatif"
	)

	_fin("La vitesse de la fiche parle, et le défaut du jeu répond aux autres")


## ==============================================================================
## 2. LA PLACE SUR LA GRILLE
## ==============================================================================

func test_la_place_sur_la_grille() -> void:
	_debut("La place d'une créature est son gabarit, et rien d'autre")

	# ⭐ LA TABLE EST AILLEURS (GameConstants.cases_du_gabarit) : ici, on vérifie seulement que l'adaptateur la
	# LIT, pour tous les gabarits — c'est ce qui doit échouer s'il se mettait à en coder un en dur.
	for gabarit in [
		GameConstants.Gabarit.TRES_PETITE,
		GameConstants.Gabarit.PETITE,
		GameConstants.Gabarit.MOYENNE,
		GameConstants.Gabarit.GRANDE,
		GameConstants.Gabarit.ENORME,
		GameConstants.Gabarit.GIGANTESQUE,
	]:
		var creature := _creature("Gabarit %d" % gabarit)
		creature.gabarit = gabarit
		_egal(
			ReglesTactiques.taille(creature),
			GameConstants.cases_du_gabarit(gabarit),
			"La place d'un gabarit %d est celle de la table" % gabarit
		)

	_egal(ReglesTactiques.taille(null), Vector2i.ONE, "Sans fiche, une créature tient sur une case")

	_fin("La place d'une créature est son gabarit, et rien d'autre")


## ==============================================================================
## 3. L'IMAGE À POSER
## ==============================================================================

func test_l_image_a_poser() -> void:
	_debut("Le sprite de carte d'abord, le portrait ensuite, rien s'il n'y a rien")

	var sprite := _image(Color.RED)
	var portrait := _image(Color.BLUE)

	# Un monstre : son sprite de carte.
	var monstre := _creature("Gobelin")
	monstre.sprite = sprite
	monstre.icon = portrait
	_egal(ReglesTactiques.image_de(monstre), sprite, "Le sprite de carte passe avant tout")

	# Un héros : pas de sprite de carte, mais un portrait.
	var heros := _creature("Héros")
	heros.icon = portrait
	_egal(ReglesTactiques.image_de(heros), portrait, "Sans sprite de carte, le portrait prend le relais")

	# Ni l'un ni l'autre : rien — et un écran affiche son vide.
	_egal(ReglesTactiques.image_de(_creature("Rien")), null, "Sans image, il n'y a pas d'image")
	_egal(ReglesTactiques.image_de(null), null, "…et sans fiche non plus")

	_fin("Le sprite de carte d'abord, le portrait ensuite, rien s'il n'y a rien")


## ==============================================================================
## 4. LA FILE D'INITIATIVE
## ==============================================================================

func test_la_file_d_initiative() -> void:
	_debut("La file d'initiative classe du plus vif au plus lent, et calcule l'Agilité maximale une fois")

	var premier := _creature("Premier")
	var deuxieme := _creature("Deuxième")
	var troisieme := _creature("Troisième")
	premier.agilite = 4
	deuxieme.agilite = 9
	troisieme.agilite = 15

	var regles := ReglesTruquees.new()
	regles.jets[premier] = 12
	regles.jets[deuxieme] = 18
	regles.jets[troisieme] = 15

	var combattants: Array[FicheEntite] = [premier, deuxieme, troisieme]
	var ordre := ReglesTactiques.ordre_initiative(combattants, regles)

	# ⭐ DU PLUS VIF AU PLUS LENT : c'est ce qui doit échouer si le tri s'inversait.
	_egal(ordre.size(), combattants.size(), "Tout le monde est dans la file")
	_egal(ordre[0], deuxieme, "Celui qui a le meilleur jet passe le premier")
	_egal(ordre[1], troisieme, "…puis le deuxième")
	_egal(ordre[2], premier, "…et le dernier ferme la marche")

	# ⭐⭐ L'AGILITÉ MAXIMALE SE CALCULE SUR TOUT LE MONDE, UNE FOIS : c'est la marge du d100, et elle doit être
	# celle de la créature la plus agile EN PRÉSENCE — les deux camps compris, puisqu'on ne lui passe qu'eux.
	_egal(regles.agilite_recue, 15, "L'Agilité maximale passée au jet est celle de la plus agile")

	# ⚠️ UNE FILE VIDE, UN COMBATTANT NUL : rien ne casse, et rien ne sort.
	_egal(ReglesTactiques.ordre_initiative([] as Array[FicheEntite], regles).size(), 0, "Une file vide reste vide")
	var avec_un_trou: Array[FicheEntite] = [premier, null, troisieme]
	_egal(
		ReglesTactiques.ordre_initiative(avec_un_trou, regles).size(),
		2,
		"Un combattant nul ne compte pas dans la file"
	)

	_fin("La file d'initiative classe du plus vif au plus lent, et calcule l'Agilité maximale une fois")
