extends Node

## LES RITUELS : les capacités qu'on ne lance PAS dans un combat.
##
## Deux drapeaux, deux questions DIFFÉRENTES (voir FicheCapacite) :
##   • `sort_de_camp` — « se lance AUSSI au camp » : le soin de 5e, qui combat ET repose ;
##   • `rituel`       — « ne se lance QU'au camp » : le rappel, la carte du donjon, le repos.
## Le premier est écrit par l'import de 5e sur ses sorts de soin ; le second est le drapeau NEUF,
## celui qui écarte une capacité de la liste des actions d'un combat.
##
## ⚠️ LE VERROU N'EST PAS `peut_lancer()` : au camp, la fiche lance ses sorts par le même
## `peut_lancer` (voir popup_fiche_perso) — un rituel doit donc rester lançable là-bas. Ce qui
## l'écarte d'un combat est la LISTE : FicheEntite.get_capacites_utilisables() (le choix de l'IA et
## l'interface) et la liste d'actions de Combat._remplir_liste_sorts, toutes deux par
## `FicheCapacite.est_utilisable_en_combat()`.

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


## Une capacité ACTIF à volonté : le cas le plus simple, celui qui se lancerait sans aucun drapeau.
func _capacite(nom: String, au_camp: bool = false, rituel: bool = false) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.sort_de_camp = au_camp
	cap.rituel = rituel
	return cap


func _fiche(caps: Array) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	for cap in caps:
		perso.capacites_innées.append(cap)
	return perso


## Tous les .tres d'un dossier, sous-dossiers compris : les catalogues rangent leurs fichiers par
## système (d20_custom, d100…), donc s'arrêter au premier niveau ne mesurerait rien.
func _fichiers(dossier: String) -> PackedStringArray:
	var trouve := PackedStringArray()
	var d := DirAccess.open(dossier)
	if d == null:
		return trouve
	for sous_dossier in d.get_directories():
		trouve.append_array(_fichiers("%s/%s" % [dossier, sous_dossier]))
	for f in d.get_files():
		if f.ends_with(".tres"):
			trouve.append("%s/%s" % [dossier, f])
	return trouve


## Toutes les capacités portées par un fichier du catalogue : le fichier EST une capacité, ou bien
## une fiche qui en connaît (monstre, héros) — c'est là que vivent les sorts de camp importés.
func _capacites_de(ressource: Resource) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	if ressource is FicheCapacite:
		liste.append(ressource)
	elif ressource is FicheEntite:
		liste.assign((ressource as FicheEntite).get_capacites_connues())
	return liste


## ==============================================================================
## 1. LE DRAPEAU NEUF : UN RITUEL SORT DES LISTES DE COMBAT
## ==============================================================================

func test_le_drapeau_du_moteur() -> void:
	_debut("Un rituel est connu ET lançable, mais absent des listes d'un combat")

	var repos := _capacite("Repos du pèlerin", false, true)
	var boule := _capacite("Boule de feu")
	var perso := _fiche([repos, boule])

	# …il est CONNU : la fiche doit pouvoir le montrer, et l'atelier le proposer.
	_verifier(perso.get_capacites_connues().has(repos), "Le rituel est connu de la fiche")
	# ⚠️ …et il reste LANÇABLE : c'est ce qui fait marcher le bouton du camp. Le drapeau ne touche pas
	# au verrou des règles (`peut_lancer`, que le camp lit aussi), seulement aux listes de combat.
	_verifier(perso.peut_lancer(repos), "Il reste lançable — sans quoi le camp ne pourrait plus le lancer")
	# …mais il n'est pas une ACTION de combat.
	_verifier(not perso.get_capacites_utilisables().has(repos),
		"Il est absent des capacités utilisables d'un combat (ni pour l'IA, ni pour l'interface)")
	_verifier(perso.get_capacites_utilisables().has(boule), "…où la capacité ordinaire est, elle")
	_verifier(perso.get_capacites_de_camp().has(repos), "…et il est dans les sorts de camp de la fiche")
	_verifier(not perso.get_capacites_de_camp().has(boule), "La boule de feu, elle, n'est pas un sort de camp")

	# Une capacité PASSIVE n'est lançable nulle part : elle n'a rien à faire dans la liste du camp.
	var passive := _capacite("Peau de pierre", true, true)
	passive.type = GameConstants.TypeCapacite.PASSIF
	var autre := _fiche([passive])
	_verifier(not autre.get_capacites_de_camp().has(passive),
		"Une capacité passive n'est pas un sort de camp : elle ne se lance pas")

	# ⭐ LE MÊME PIÈGE QUE POUR LES CAPACITÉS HORS RÈGLES : un rituel marqué « attaque de base » ne
	# doit pas être choisi pour une salve — une salve EST un combat, et le drapeau du rituel passe donc
	# avant celui de l'attaque.
	var fourbe := _capacite("Coup du soir", false, true)
	fourbe.basic_attack = true
	var monstre := _fiche([fourbe])
	_egal(monstre.get_attaques_de_base().size(), 0, "Un rituel n'est jamais une attaque de salve")
	_egal(monstre.get_attaque_de_base(0), null, "…et il ne reste rien à frapper avec")

	_fin("Un rituel est connu ET lançable, mais absent des listes d'un combat")


## ==============================================================================
## 2. LES DEUX DRAPEAUX NE DISENT PAS LA MÊME CHOSE
## ==============================================================================

func test_les_deux_drapeaux() -> void:
	_debut("« Aussi au camp » et « rituel » sont deux questions différentes")

	# Le soin de 5e : il combat ET il repose. C'est le cas que le drapeau neuf ne doit PAS casser —
	# se soigner pendant un combat est le geste le plus courant du jeu.
	var soin := _capacite("Soin", true, false)
	_verifier(soin.est_utilisable_au_camp(), "Un sort de soin se lance au camp")
	_verifier(soin.est_utilisable_en_combat(), "…et il reste lançable EN COMBAT : on se soigne sous les coups")

	# Le rituel : ni en combat, ni perdu pour autant.
	var rappel := _capacite("Rappel", false, true)
	_verifier(rappel.est_utilisable_au_camp(), "Un rituel se lance au camp")
	_verifier(not rappel.est_utilisable_en_combat(), "…et jamais en combat")

	# ⭐ Marquer le rituel SUFFIT : une capacité qui ne se lance qu'au camp n'a pas à être marquée deux
	# fois — le camp la range avec ses sorts de lui-même.
	_verifier(rappel.est_utilisable_au_camp(), "Le drapeau du rituel la range parmi les sorts de camp")

	var ordinaire := _capacite("Éclair")
	_verifier(not ordinaire.est_utilisable_au_camp(), "Une capacité ordinaire ne se lance pas au camp")
	_verifier(ordinaire.est_utilisable_en_combat(), "…elle est faite pour le combat")

	# Marquée des deux côtés : le plus strict gagne, et c'est le rituel.
	var tout := _capacite("Tour de magie", true, true)
	_verifier(tout.est_utilisable_au_camp() and not tout.est_utilisable_en_combat(),
		"Marquée des deux côtés, elle ne se lance qu'au camp : c'est le drapeau le plus strict qui décide")

	# Et la liste du camp ne dépend que de ces deux drapeaux, jamais du conteneur où la capacité est
	# rangée : un sort de camp peut venir d'un objet, d'un don ou du grimoire.
	var perso := _fiche([soin, rappel, ordinaire])
	_egal(perso.get_capacites_de_camp().size(), 2, "Deux sorts de camp sur trois capacités connues")
	_egal(perso.get_capacites_utilisables().size(), 2, "…et deux actions de combat (soin et éclair)")

	_fin("« Aussi au camp » et « rituel » sont deux questions différentes")


## ==============================================================================
## 3. L'ANIMATION D'UNE CAPACITÉ (FicheCapacite.effet_visuel)
## ==============================================================================

func test_l_animation_suit_la_copie() -> void:
	_debut("L'animation liée à une capacité est un ASSET : elle se copie avec la fiche, et reste vide par défaut")

	# ⭐ C'est l'arène qui rend ce point nécessaire : l'atelier travaille sur une COPIE de la fiche
	# (duplicate(true)) et c'est cette copie qui part au combat. Une animation perdue à la copie ne se
	# jouerait donc jamais dans un essai lancé depuis l'atelier.
	var scene := PackedScene.new()
	var racine := CPUParticles2D.new()
	racine.name = "Explosion"
	scene.pack(racine)
	racine.free()

	var cap := _capacite("Boule de feu")
	_egal(cap.effet_visuel, null, "Aucune animation par défaut : rien ne se joue tout seul")
	cap.effet_visuel = scene

	var copie := cap.duplicate(true) as FicheCapacite
	_verifier(copie.effet_visuel != null, "La copie garde l'animation liée")
	var posee: Node = copie.effet_visuel.instantiate()
	_verifier(posee is CPUParticles2D, "…et c'est bien la scène liée que le combat rejouera")
	posee.free()

	# La fiche d'un COMBATTANT se copie elle aussi (l'arène duplique ses fiches) : la capacité y garde
	# son animation, parce qu'elle n'est qu'une référence partagée.
	var perso := _fiche([cap])
	var double := perso.duplicate(true) as FicheEntite
	var dedans := double.get_capacites_connues()[0]
	_verifier(dedans.effet_visuel != null and dedans.rituel == false,
		"La copie d'une fiche emmène ses capacités telles quelles")

	_fin("L'animation liée à une capacité est un ASSET : elle se copie avec la fiche, et reste vide par défaut")


## ==============================================================================
## 4. LES CATALOGUES (ce qui existe aujourd'hui ne bouge pas)
## ==============================================================================

func test_les_catalogues_ne_bougent_pas() -> void:
	_debut("Le drapeau neuf est ADDITIF : aucun sort de camp existant n'est reclassé")

	var avec_le_drapeau := 0
	var reclasses := 0
	var par_dossier := {}
	for racine in ["res://Resources/Spells", "res://Resources/Powers", "res://Resources/Monsters",
			"res://Resources/Characters"]:
		var compte := 0
		for chemin in _fichiers(racine):
			var ressource: Resource = load(chemin)
			if ressource == null:
				continue
			for cap in _capacites_de(ressource):
				if cap == null or not cap.sort_de_camp:
					continue
				avec_le_drapeau += 1
				compte += 1
				if not cap.est_utilisable_en_combat():
					reclasses += 1
		if compte > 0:
			par_dossier[racine] = compte

	print("  %d capacité(s) « sort de camp » au catalogue : %s" % [
		avec_le_drapeau, str(par_dossier)
	])
	# ⚠️ La mesure qui compte : ces capacités — les soins de 5e importés, les pouvoirs du classeur,
	# les sorts innés des monstres — se lancent toujours en combat. En écarter une est une décision de
	# CONTENU (cocher sa case), et elle se prend sur les données, jamais ici.
	_verifier(avec_le_drapeau > 100, "Les sorts de camp existants sont bien là (%d)" % avec_le_drapeau)
	_egal(reclasses, 0, "Aucune n'est écartée du combat : le drapeau neuf est vierge partout")
	_verifier(par_dossier.size() >= 3, "…et ils viennent de plusieurs catalogues : %s" % str(par_dossier))

	_fin("Le drapeau neuf est ADDITIF : aucun sort de camp existant n'est reclassé")
