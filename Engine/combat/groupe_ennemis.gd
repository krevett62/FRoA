class_name GroupeEnnemis
extends RefCounted

var index_slot: int = 0 # De 0 à 4 (correspond à tes 5 TextureRect)
var nom_groupe: String = "" # Ex: "Gobelins"
var distance: GameConstants.Distance = GameConstants.Distance.CLOSE
var membres: Array[FicheEntite] = [] # Les instances dupliquées des monstres

func _init(_index: int, fiche_modele: FicheEntite, quantite: int, _distance: GameConstants.Distance) -> void:
	index_slot = _index
	# ⭐⭐⭐ UN GROUPE PEUT NAÎTRE VIDE, ET MÊME SANS MODÈLE (21 déc. 2026) : c'est l'emplacement d'ALLIÉ de la troupe,
	# qui attend sa première invocation (voir `Combat.groupe_des_allies`). Sans ce garde, `fiche_modele.nom` plantait
	# sur un groupe sans modèle — or c'est exactement ce qu'un emplacement vide est.
	nom_groupe = fiche_modele.nom if fiche_modele != null else ""
	distance = _distance
	
	for i in range(quantite):
		var instance := accueillir(fiche_modele)
		if instance != null and quantite > 1:
			instance.nom = "%s %s" % [fiche_modele.nom, char(65 + i)] # "Gobelin A", "Gobelin B"...


## ⭐ ACCUEILLIR UN MONSTRE dans ce groupe : il entre en scène DUPLIQUÉ (jamais la ressource du
## catalogue, qui sert toutes les rencontres), son équipement synchronisé et ses objets rendus
## uniques. C'est LA règle d'un monstre qui entre en jeu, et elle vit ici pour qu'il n'y ait qu'une
## façon de le faire — l'import, une rencontre, et une IA spécifique qui fait naître un renfort.
##
## `position` < 0 ajoute à la fin ; sinon on s'insère à cet endroit (un patron du classeur place ses
## créatures à des places précises : c'est ainsi que le Commandball fait naître ses deux mines).
func accueillir(modele: FicheEntite, position: int = -1) -> FicheEntite:
	var instance := _instance_de(modele)
	if instance == null:
		return null
	if position < 0 or position >= membres.size():
		membres.append(instance)
	else:
		membres.insert(position, instance)
	return instance


## Remplace un membre par une autre fiche, À SA PLACE : c'est la MÉTAMORPHOSE du classeur — l'infant
## worm qui devient un ver des sables, Profound Darkness I qui devient II. La nouvelle forme entre en
## scène neuve (ses PV sont les siens), et le combat la voit au tour suivant.
func remplacer(index: int, modele: FicheEntite) -> FicheEntite:
	if index < 0 or index >= membres.size():
		return null
	var instance := _instance_de(modele)
	if instance == null:
		return null
	membres[index] = instance
	return instance


## ⭐⭐⭐ UNE INSTANCE D'UN MODÈLE, SANS BANDE AUTOUR (21 déc. 2026) : la MÊME règle qu'`accueillir` — dupliquée,
## ses PV à elle, son équipement synchronisé, ses objets rendus uniques, l'identité de son espèce gardée — mais
## pour une créature qui n'appartient à aucune bande d'ennemis : un ALLIÉ INVOQUÉ par la troupe (voir
## CombatTactical.faire_naitre_pres_de et Combat.faire_naitre_pres_de, les deux seules naissances côté joueur).
##
## ⚠️ ELLE EST STATIQUE PARCE QU'ELLE NE SE SERT D'AUCUN GROUPE : c'est la fabrication d'un combattant, pas
## l'accueil dans une bande. C'est la règle d'un monstre qui entre en scène, en un seul endroit.
static func instance_de(modele: FicheEntite) -> FicheEntite:
	if modele == null:
		return null
	# IMPORTANT : duplicate(true) pour que chaque créature ait ses propres PV !
	var instance: FicheEntite = modele.duplicate(true)
	instance.synchroniser_equipement()
	instance.rendre_objets_uniques()
	# ⭐⭐⭐ L'INSTANCE GARDE L'IDENTITÉ DE SON ESPÈCE (voir FicheEntite.modele_source) : `duplicate()` ne
	# recopie PAS `resource_path` (mesuré le 10 déc. 2026), donc sans cette ligne la mémoire de la partie
	# retenait « Skeleton A » et « Skeleton B » comme deux créatures à connaître — deux jets, deux savoirs,
	# pour une seule espèce.
	instance.modele_source = Identification.get_cle(modele)
	# ⭐⭐⭐ ET SES PV SONT TIRÉS DE SES DÉS DE VIE, SI LE JOUEUR L'A DEMANDÉ (demande de l'auteur, 25 déc. 2026) :
	# c'est ICI que la règle passe, et nulle part ailleurs — « la règle d'un monstre qui entre en jeu » est déjà
	# cette porte, un seul endroit. ⭐⭐ ELLE VAUT POUR TOUT CE QUI ENTRE EN SCÈNE : les bandes d'une rencontre
	# (`_init` → `accueillir`, les trois façons de monter un combat), un RENFORT qu'une IA fait naître en cours de
	# combat, un ALLIÉ INVOQUÉ par la troupe (par `accueillir` dans l'emplacement d'allié, ou par cette porte
	# directement — voir CombatTactical._faire_naitre_d_une_invocation), et la nouvelle forme d'une métamorphose
	# (`remplacer`). C'est la demande de l'auteur : « les créatures invoquées alliées comme ennemis devraient avoir
	# le même traitement à partir du moment où l'option est activée ».
	# ⚠️⚠️ JAMAIS POUR UN HÉROS : la troupe ne passe pas par ici (sa fiche EST la partie, voir equipe_joueurs), et
	# ses PV sont gagnés niveau après niveau.
	# ⚠️ Une fiche SANS dés de vie écrits n'est pas touchée : elle garde ses PV (voir la règle, et le bestiaire du
	# d100, qui n'en écrit aucun).
	instance.tirer_les_pv_de_ses_des_de_vie()
	return instance


## La règle d'un monstre qui entre en scène, lue par une bande : elle n'ajoute rien à `instance_de`.
func _instance_de(modele: FicheEntite) -> FicheEntite:
	return instance_de(modele)

func get_vivants() -> Array[FicheEntite]:
	return membres.filter(func(m: FicheEntite): return m.est_vivant())

func est_elimine() -> bool:
	return get_vivants().is_empty()

func get_premier_vivant() -> FicheEntite:
	var vivants := get_vivants()
	return vivants[0] if not vivants.is_empty() else null

## ⭐⭐⭐ CE QUE L'ÉTIQUETTE DU COMBAT ÉCRIT — ET ELLE SE TAIT TANT QUE L'IDENTITÉ N'EST PAS OUVERTE (défaut
## signalé par l'auteur, 10 déc. 2026 : elle annonçait « Skeleton A » avant le moindre jet, ce qui vidait de
## son sens tout le savoir gagné au début du combat). C'est la règle de `DescriptionAdversaire.get_titre`,
## interrogée avec le RANG connu de la créature : au premier seuil on lit le nom de l'ESPÈCE (`nom_groupe` —
## le nom d'origine, celui dont la fiche parle ; la lettre qui range les membres du groupe, « Squelette A »,
## n'a rien à y faire), et avant lui le nom d'attente de la créature (`nom_inconnu`), ou « ??? » à défaut.
## ⚠️ LE RANG SE LIT AU MOMENT DE L'AFFICHAGE, PAS À LA CONSTRUCTION : l'étiquette est posée avant
## l'identification (voir combat.gd, qui les rafraîchit après le jet) et le vrai nom monte alors tout seul.
func get_texte_affichage() -> String:
	var vivants := get_vivants()
	if vivants.is_empty():
		return ""
	var premier: FicheEntite = vivants[0]
	return "%s (%d)" % [
		DescriptionAdversaire.get_titre(premier, Identification.get_rang_connu(premier), nom_groupe),
		vivants.size(),
	]


## La distance du groupe, pour l'infobulle de son emplacement. Elle occupait autrefois l'étiquette
## elle-même (« Gobelin des caves (2) [CLOSE] ») : sur un emplacement étroit elle se faisait couper
## par le panneau des actions, et deux étiquettes voisines se chevauchaient.
func get_texte_distance() -> String:
	return "Distance : %s" % GameConstants.Distance.keys()[distance - 1]
