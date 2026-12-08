class_name EntreesDonjon
extends RefCounted

## ⭐⭐⭐ LES ENTRÉES DE DONJON DÉJÀ TROUVÉES — « les points E débloqués ».
##
## Demande de l'auteur : « il va falloir ajouter un paramètre dans la sauvegarde (non lié à l'équipe, mais à
## la partie) -> les points E "débloqués" dans un donjon (il faut ID du donjon et coordonnées du point) par
## défaut le premier se débloque immédiatement (vu qu'on entre par cet étage) et une fois qu'on en a
## débloqué plusieurs dans le donjon A le bouton "entrer dans A" propose les différentes entrées déjà
## visitées (ex 1,1: Niveau 1 - 12,18: Niveau 1 - 17,2: Niveau 4) si le joueur avait "visité" déjà trois
## zones de sortie du donjon A ».
##
## ⭐ QU'EST-CE QU'UNE ENTRÉE ? Une case de la famille `CodesDonjon.SORTIE` (le « E ») — exactement ce que
## `Dungeon.est_a_l_entree` reconnaît pour proposer la sortie vers la carte. On en débloque donc une en
## METTANT LE PIED DESSUS, et rien d'autre ne la débloque : pas de liste écrite dans une ressource, pas de
## coordonnée devinée par le moteur. « Le premier se débloque immédiatement » tombe alors tout seul : on
## arrive dans un donjon sur la case entrée de son premier étage.
##
## ⭐ LA FORME DU STOCKAGE (une donnée de PARTIE : voir SaveData.entrees_debloquees)
##     `{ String: Array[Dictionary] }` — l'identifiant du donjon → ses entrées connues, dans l'ordre où on
##     les a trouvées, chacune `{ "etage": String, "case": Vector2i }`.
##
## ⚠️ L'ÉTAGE EST GARDÉ PAR LE CHEMIN DE SA RESSOURCE, comme `PartyData.map` : un INDICE dans
## `FicheSite.levels` se casserait dès que l'auteur réordonne ses niveaux dans l'inspecteur, et une
## sauvegarde ne doit pas mourir d'un glisser-déposer. Le NOM de l'étage, lui, n'est jamais recopié : il se
## relit dans la ressource (voir get_nom), donc il suit ses renommages.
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
## aucune : l'écran retombe alors sur la porte ordinaire, exactement comme avant cette règle.
static func du_donjon(entrees: Dictionary, site: FicheSite) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if entrees == null or site == null:
		return liste
	for entree in entrees.get(site.id, []):
		if entree is Dictionary:
			liste.append(entree)
	return liste


## L'ÉTAGE d'une entrée, tel que le site le déclare (voir la note sur les chemins de ressource). ⚠️ Si le
## site ne déclare plus cet étage, on essaie quand même de charger la ressource : une entrée trouvée en jeu
## ne doit pas se perdre parce que l'auteur a oublié de la remettre dans la liste du site.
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


## LE NOM DE L'ÉTAGE, pour l'écrire sous les coordonnées. On lit `nom_affiche` — ce que l'écran du donjon
## affiche déjà de son étage —, sinon l'identifiant, sinon rien : jamais un chemin de fichier dans un menu.
static func get_nom(site: FicheSite, entree: Dictionary) -> String:
	var etage := get_etage(site, str(entree.get("etage", "")))
	if etage == null:
		return ""
	if not etage.nom_affiche.is_empty():
		return etage.nom_affiche
	return etage.id_etage


## LE LIBELLÉ D'UNE ENTRÉE, dans la forme que l'auteur a donnée : « 1, 1 : Niveau 1 »,
## « 12, 18 : Niveau 1 », « 17, 2 : Niveau 4 ». Les coordonnées d'abord, l'étage ensuite : c'est ce qui
## distingue deux entrées du MÊME étage.
static func get_libelle(site: FicheSite, entree: Dictionary) -> String:
	var case: Vector2i = entree.get("case", Vector2i.ZERO)
	var nom := get_nom(site, entree)
	if nom.is_empty():
		return "%d, %d" % [case.x, case.y]
	return "%d, %d : %s" % [case.x, case.y, nom]


## ⚠️ LA CASE EXISTE-T-ELLE ENCORE DANS CET ÉTAGE ? Une entrée est notée parce qu'on a marché dessus, donc
## elle était dans la grille ce jour-là. Mais l'auteur retaille ses niveaux à la main : une grille rétrécie
## laisse des entrées dans le vide, et redescendre par là poserait l'équipe hors de la carte. L'appelant
## retombe alors sur la case d'arrivée — ce que `Vector2i.ZERO` veut déjà dire pour
## `GameState.placer_equipe_dans_le_donjon`.
static func case_valable(etage: DonjonEtage, case: Vector2i) -> bool:
	if etage == null:
		return false
	if case.x < 0 or case.y < 0:
		return false
	return case.x < etage.get_largeur() and case.y < etage.get_hauteur()
