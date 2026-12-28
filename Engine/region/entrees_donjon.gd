class_name EntreesDonjon
extends RefCounted

## Les entrées de donjon déjà trouvées — « les points E débloqués ».
##
## Une entrée est une case de la famille `CodesDonjon.SORTIE` (le « E »), ce que `Dungeon.est_a_l_entree`
## reconnaît pour proposer la sortie vers la carte. On en débloque une en METTANT LE PIED DESSUS, et rien
## d'autre : pas de liste écrite dans une ressource, pas de coordonnée devinée par le moteur. « Le premier
## se débloque immédiatement » tombe tout seul : on arrive sur la case entrée du premier étage.
##
## Forme du stockage (donnée de PARTIE, voir SaveData.entrees_debloquees) :
##     `{ String: Array[Dictionary] }` — l'identifiant du donjon → ses entrées connues, dans l'ordre où on
##     les a trouvées, chacune `{ "etage": String, "case": Vector2i }`.
##
## L'étage est gardé par le CHEMIN de sa ressource, comme `PartyData.map` : un INDICE dans
## `FicheSite.levels` se casserait dès que les niveaux sont réordonnés. Le NOM de l'étage n'est jamais
## recopié, il se relit dans la ressource (voir get_nom), donc il suit ses renommages.
##
## Ce fichier ne touche ni à la sauvegarde ni à un écran : il reçoit le dictionnaire de la partie, le lit et
## le complète. C'est `GameState` qui l'appelle et qui sauvegarde.


## Note une entrée. Rend VRAI si c'est une NOUVELLE — c'est ce que l'appelant raconte au joueur, et cela
## évite d'annoncer deux fois la même trouvaille.
static func debloquer(
	entrees: Dictionary, site: FicheSite, etage: DonjonEtage, case: Vector2i
) -> bool:
	if entrees == null or site == null or etage == null or etage.resource_path.is_empty():
		return false
	var liste: Array = entrees.get(site.id, [])
	for entree in liste:
		if str(entree.get("etage", "")) == etage.resource_path \
				and entree.get("case", Vector2i.ZERO) == case:
			return false
	liste.append({"etage": etage.resource_path, "case": case})
	entrees[site.id] = liste
	return true


## Les entrées connues d'un donjon, dans l'ordre où on les a trouvées. Liste VIDE quand on n'en connaît
## aucune : l'écran retombe alors sur la porte ordinaire.
static func du_donjon(entrees: Dictionary, site: FicheSite) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if entrees == null or site == null:
		return liste
	for entree in entrees.get(site.id, []):
		if entree is Dictionary:
			liste.append(entree)
	return liste


## L'ÉTAGE d'une entrée, tel que le site le déclare (voir la note sur les chemins de ressource). Si le site
## ne déclare plus cet étage, on essaie quand même de charger la ressource : une entrée trouvée en jeu ne
## doit pas se perdre parce que l'étage a été retiré de la liste du site.
static func get_etage(site: FicheSite, chemin: String) -> DonjonEtage:
	if chemin.is_empty():
		return null
	if site != null:
		for etage in site.get_etages():
			if etage.resource_path == chemin:
				return etage
	if ResourceLoader.exists(chemin):
		return load(chemin) as DonjonEtage
	return null


## Le NOM DE L'ÉTAGE, pour l'écrire sous les coordonnées : `nom_affiche` (ce que l'écran du donjon affiche
## déjà), sinon l'identifiant, sinon rien — jamais un chemin de fichier dans un menu.
static func get_nom(site: FicheSite, entree: Dictionary) -> String:
	var etage := get_etage(site, str(entree.get("etage", "")))
	if etage == null:
		return ""
	if not etage.nom_affiche.is_empty():
		return etage.nom_affiche
	return etage.id_etage


## Le LIBELLÉ D'UNE ENTRÉE : « 1, 1 : Niveau 1 », « 12, 18 : Niveau 1 ». Les coordonnées d'abord, l'étage
## ensuite : c'est ce qui distingue deux entrées du MÊME étage.
static func get_libelle(site: FicheSite, entree: Dictionary) -> String:
	var case: Vector2i = entree.get("case", Vector2i.ZERO)
	var nom := get_nom(site, entree)
	if nom.is_empty():
		return "%d, %d" % [case.x, case.y]
	return "%d, %d : %s" % [case.x, case.y, nom]


## La case existe-t-elle encore dans cet étage ? Une entrée est notée parce qu'on a marché dessus, mais les
## niveaux sont retaillés à la main : une grille rétrécie laisse des entrées dans le vide, et redescendre
## par là poserait l'équipe hors de la carte. L'appelant retombe alors sur la case d'arrivée — ce que
## `Vector2i.ZERO` veut déjà dire pour `GameState.placer_equipe_dans_le_donjon`.
static func case_valable(etage: DonjonEtage, case: Vector2i) -> bool:
	if etage == null:
		return false
	if case.x < 0 or case.y < 0:
		return false
	return case.x < etage.get_largeur() and case.y < etage.get_hauteur()
