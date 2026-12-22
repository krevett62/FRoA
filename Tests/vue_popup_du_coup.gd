extends Control

## ⭐⭐⭐ UNE VUE DE LA FENÊTRE D'UN COUP (21 déc. 2026) — l'attaquant à gauche, le défenseur à droite, le fond du
## champ de bataille derrière eux, et sous chaque nom ses barres de vie et de magie avec ce qu'il a pour toucher.
##
## ⚠️ C'EST UNE VUE, PAS UN ESSAI : elle ne vérifie rien, elle MONTRE. Ce qui se vérifie vit dans
## `Tests/test_apercu_du_coup.gd` — les deux pourcentages, la fourchette de dégâts, et le fait que l'aperçu ne lance
## aucun dé (sans quoi un affichage décalerait tous les jets du combat).
##
## ⚠️ LES DEUX COMBATTANTS SONT MONTÉS ICI, et le fond vient de la porte habituelle du jeu (`FondsDeCombat`, qui
## choisit dans la réserve quand aucun lieu n'en déclare) : la vue ne recopie donc aucune donnée de l'auteur, et elle
## montre bien ce que montrera une partie.
##
## ⚠️ LE MILIEU DE LA FENÊTRE EST VIDE, ET C'EST NORMAL : les deux combattants qui s'y font face, puis les bonus et
## malus d'armes et de magies (le « triangle » de Fire Emblem), viennent plus tard — décision de l'auteur, le temps
## que ce mode soit stable.

## L'image du duel, choisie par la règle du jeu et non par cette vue.
@onready var popup: PopupDuCoup = find_child("PopupDuCoup", true, false)


## ⭐⭐⭐ UNE FICHE DU CATALOGUE QUI PORTE UNE SÉRIE D'ANIMATIONS — la première trouvée, nulle quand il n'y en a
## aucune. ⚠️ ELLE EST CHERCHÉE, PAS NOMMÉE : la vue ne recopie donc ni un chemin ni une donnée de l'auteur, et elle
## continue de marcher quand le catalogue bouge.
func _une_fiche_animee() -> FicheEntite:
	for dossier in ["res://Resources/Characters", "res://Resources/Monsters"]:
		var trouvee := _chercher_dans(dossier)
		if trouvee != null:
			return trouvee
	return null


func _chercher_dans(dossier: String) -> FicheEntite:
	var d := DirAccess.open(dossier)
	if d == null:
		return null
	for sous_dossier in d.get_directories():
		var dedans := _chercher_dans(dossier.path_join(sous_dossier))
		if dedans != null:
			return dedans
	for fichier in d.get_files():
		if not fichier.ends_with(".tres"):
			continue
		var fiche: FicheEntite = load(dossier.path_join(fichier)) as FicheEntite
		if fiche != null and fiche.get_animations_classiques() != null:
			return fiche
	return null


## ⚠️ UN COMBATTANT MONTÉ ICI : ses caractéristiques sont posées par la vue, et tout ce que les règles en tirent se
## lit ensuite sur elles.
func _un_combattant(nom: String, force: int, dexterite: int, agilite: int, mental: int, chance: int,
		pv: int, pv_max: int, mp: int, mp_max: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.level = 5
	fiche.force = force
	fiche.dexterite = dexterite
	fiche.agilite = agilite
	fiche.intelligence = mental
	fiche.mental = mental
	fiche.chance = chance
	fiche.pv_max = pv_max
	fiche.pv_actuels = pv
	fiche.mp_max = mp_max
	fiche.mp_actuels = mp
	return fiche


## ⭐ L'ARME SE PORTE PAR LA RÈGLE DU JEU (type + emplacement, et l'objet au sac avant d'être pris en main) : c'est
## elle qui donne à la fenêtre son bonus de toucher, son nom, ET SON ATTAQUE.
##
## ⚠️⚠️ `bonus_attaque` N'EST PAS UN DÉTAIL DE DÉCOR : la stat « attaque » du jeu vaut 3 pour une fiche nue et 33 pour
## la même avec une arme à +30 (mesuré) — c'est elle que les règles comptent pour les DÉGÂTS (`ParametresD100.stat_degats`).
## Sans arme, la fenêtre annonce donc « Dégâts 1 » des deux côtés : vrai, mais laid, et la capture ne montrerait pas
## ce qu'une partie affiche.
func _une_arme(fiche: FicheEntite, nom: String, bonus_toucher: int, bonus_critique: int,
		bonus_attaque: int) -> void:
	var arme := FicheItem.new()
	arme.nom = nom
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.bonus_toucher = bonus_toucher
	arme.bonus_critique = bonus_critique
	arme.bonus_attaque = bonus_attaque
	fiche.inventaire.append(arme)
	fiche.equiper_item(arme)


func _ready() -> void:
	if popup == null:
		return
	var regles := ReglesStrategiques.new()
	var heros := _un_combattant("Boyd", 11, 8, 7, 4, 6, 24, 32, 9, 12)
	_une_arme(heros, "Hache de fer", 5, 2, 28)
	var adversaire := _un_combattant("Lashiec", 14, 6, 9, 7, 4, 40, 40, 0, 0)
	_une_arme(adversaire, "Épée longue", 0, 0, 46)

	# ⭐⭐⭐ LES DEUX COMBATTANTS PORTENT UNE VRAIE PLANCHE DU CATALOGUE (22 déc. 2026). La vue les fabrique elle-même
	# pour tenir des chiffres lisibles, et ils n'avaient donc AUCUNE série d'animations : les gestes du duel et le
	# resserrement des armes de corps à corps étaient invisibles ici, et c'est la vue qui le disait. On emprunte
	# l'image et la série à une fiche RÉELLE (la même ressource, aucun chemin recopié), et la vue montre enfin ce
	# qu'une partie montre.
	#
	# ⚠️ SI LE CATALOGUE N'EN A AUCUNE, la vue reste ce qu'elle était : deux combattants muets qui prouvent le reste
	# (les chiffres, le verdict) sans jamais tomber.
	var modele := _une_fiche_animee()
	if modele != null:
		for fiche in [heros, adversaire]:
			fiche.sprite = modele.get_sprite_classique()
			fiche.animations = modele.get_animations_classiques()
	popup.ouvrir(regles, heros, adversaire, FondsDeCombat.de_reserve(), true, false)

	# ⭐⭐⭐ LA VUE MONTRE AUSSI CE QUE LA FENÊTRE A DE PLUS NEUF (21 déc. 2026) : LE VERDICT entre les deux cartes, et
	# les GESTES du duel. ⚠️ Ce n'est pas un essai de plus — c'est ce qui permet de VOIR la fenêtre telle qu'une partie
	# la montre, sans jouer une partie : la ligne de résultat est écrite avec des COULEURS, donc elle prouve du même
	# coup que le RichTextLabel les lit au lieu d'afficher les balises.
	#
	# ⚠️⚠️ LES GESTES SE VOIENT DEPUIS LE 22 DÉC. 2026, ET C'EST LE BUT DE LA VUE : les deux combattants sont FABRIQUÉS
	# ici (pour tenir des chiffres lisibles), et ils EMPRUNTENT donc une vraie série du catalogue (voir
	# `_une_fiche_animee`, quelques lignes plus haut) — la porte `jouer_le_geste` les anime pour de bon, avec le
	# grossissement de la fenêtre et le resserrement des armes de corps à corps. C'est ce qui permet de VOIR un duel
	# sans jouer une partie.
	popup.montrer_le_resultat(
		"%s frappe : [b]12 dégâts[/b] — %s" % [
			"[color=#ff8866]Boyd[/color]",
			"[color=#8fd3ff]touché[/color]",
		]
	)
	popup.jouer_les_gestes(true)
