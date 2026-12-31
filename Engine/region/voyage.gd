class_name Voyage

## Les VOYAGES entre lieux : distance, durée de marche et événements de route.
##
## Tout est piloté par les données de la région (FicheRegion) :
##   - l'ÉCHELLE (`pixels_par_heure`) transforme une distance en heures de marche ;
##   - la TABLE d'événements (EvenementVoyage, avec leur poids) décide de ce qui arrive ;
##   - la FRÉQUENCE (`chance_evenement_par_heure` — « par heure » est le NOM du champ, pas l'unité du jet)
##     se juge UNE FOIS PAR CRÉNEAU D'UNE ÉTAPE, si bien qu'un long trajet est plus risqué qu'un saut de
##     puce (voir `tirer_evenements`, qui compte les créneaux).
##
## Ajouter un événement = déposer une ressource dans la table de la région. Aucun code.
##
## CONTRAT : ces fonctions calculent et touchent les FICHES, jamais GameState ; l'or, les objets et le
## combat éventuel reviennent à l'appelant (l'écran de carte).


## Distance « à vol d'oiseau » entre deux lieux, en pixels de la carte du monde
static func distance(depuis: FicheSite, vers: FicheSite) -> float:
	if depuis == null or vers == null:
		return 0.0
	return depuis.position_carte.distance_to(vers.position_carte)


## Durée du trajet en heures, selon l'échelle de la région
static func duree_heures(depuis: FicheSite, vers: FicheSite, region: FicheRegion = null) -> float:
	if region == null:
		return 0.0
	return region.get_heures(distance(depuis, vers))


## ==============================================================================
## LE TRAJET EN COURS (une équipe EN CHEMIN)
## ==============================================================================

## On part : le trajet s'inscrit sur l'ÉQUIPE (PartyData), pas sur l'écran — c'est ce qui permet de
## reprendre une route interrompue (combat de route, nuit de camp, jeu fermé entre deux étapes).
## La distance TOTALE vient de `distance()`, en pixels de la carte, comme `FicheRegion.pixels_par_heure`.
static func commencer(equipe: PartyData, depuis: FicheSite, vers: FicheSite) -> bool:
	if equipe == null or depuis == null or vers == null:
		return false
	equipe.voyage_depart = depuis.id
	equipe.voyage_arrivee = vers.id
	equipe.voyage_porte_id = ""
	equipe.voyage_depart_point = depuis.position_carte
	equipe.voyage_distance_totale = distance(depuis, vers)
	equipe.voyage_distance_parcourue = 0.0
	return true


## Partir vers une PORTE : on marche vers un POINT de la carte (LiaisonRegion.depart), pas vers un lieu.
## Même trajet que vers un lieu — mêmes champs, même fatigue, mêmes événements de route : seul le BOUT
## change de nature. La porte est citée par son IDENTIFIANT (voir PartyData.voyage_porte_id), pour
## qu'une partie rechargée sache quel passage elle visait.
static func commencer_vers_porte(equipe: PartyData, depuis: Vector2, porte: LiaisonRegion) -> bool:
	if equipe == null or porte == null:
		return false
	# Une route de ZÉRO PIXEL n'est pas une route : debout sur une porte, « Voyager » vers cette porte
	# ferait une marche de longueur nulle, donc une équipe « arrivée » sans avoir bougé. Le refus est
	# ici, au niveau du moteur : aucun trajet ne commence vers l'endroit où l'on se trouve.
	if depuis.distance_to(porte.depart) < 1.0:
		return false
	equipe.voyage_depart = ""
	equipe.voyage_arrivee = ""
	equipe.voyage_porte_id = porte.id
	equipe.voyage_depart_point = depuis
	equipe.voyage_distance_totale = depuis.distance_to(porte.depart)
	equipe.voyage_distance_parcourue = 0.0
	return true


## Partir d'un POINT vers un LIEU — le trajet d'une équipe qui se tient SUR UNE PORTE (elle n'est alors
## à aucun lieu, voir GameState.est_sur_une_porte) et qui rejoint un lieu de la région.
##
## L'ARRIVÉE reste un LIEU, donc un IDENTIFIANT : tout le jeu sait situer une équipe À UN LIEU (le hub,
## le donjon, « reprendre une exploration »). Le point de départ n'a pas à être nommé : l'écran le relit
## de la porte (PartyData.porte_id, que l'arrivée efface — voir worldmap._arriver_a_destination).
static func commencer_depuis_un_point(equipe: PartyData, depuis: Vector2, vers: FicheSite) -> bool:
	if equipe == null or vers == null:
		return false
	equipe.voyage_depart = ""
	equipe.voyage_arrivee = vers.id
	equipe.voyage_porte_id = ""
	equipe.voyage_depart_point = depuis
	equipe.voyage_distance_totale = depuis.distance_to(vers.position_carte)
	equipe.voyage_distance_parcourue = 0.0
	return true


## Ce qu'il reste à marcher, en heures, déduit de la distance parcourue : c'est le SEUL calcul du temps
## restant (voir PartyData : la distance est la source).
static func get_heures_restantes(equipe: PartyData, region: FicheRegion = null) -> float:
	if equipe == null or region == null:
		return 0.0
	return region.get_heures(maxf(0.0, equipe.voyage_distance_totale - equipe.voyage_distance_parcourue))


## La distance déjà parcourue, en pixels de la carte.
static func get_distance_parcourue(equipe: PartyData) -> float:
	return 0.0 if equipe == null else equipe.voyage_distance_parcourue


## Le lieu d'ARRIVÉE d'un trajet : on le cherche comme partout ailleurs — d'abord dans la RÉGION (c'est
## elle qui déclare ses lieux, voir GameState.get_site_equipe), puis dans le catalogue global.
##
## Ne regarder que le catalogue laisserait un lieu déclaré par sa seule région sans position d'arrivée :
## l'interpolation rendrait le POINT DE DÉPART, et `_viser` en conclurait qu'on est déjà arrivé.
static func _site_du_trajet(region: FicheRegion, id: String) -> FicheSite:
	if id.is_empty():
		return null
	if region != null:
		var du_pays := region.get_site(id)
		if du_pays != null:
			return du_pays
	return DefinitionsSites.get_site(id)


## Où en est une équipe en chemin, en pixels de carte — LES TROIS SORTES DE TRAJET, UNE SEULE RÈGLE.
##
## Il y a trois façons de marcher : vers un LIEU (`voyage_arrivee`), vers une PORTE (`voyage_porte_id`),
## et DEPUIS une porte que l'on vient de franchir (voir `commencer_depuis_un_point`). Elles ne doivent
## avoir qu'UNE interpolation, celle-ci.
##
## `ancre` est le point de départ fourni par l'appelant — le lieu quitté ou la porte d'où l'on part
## (voir worldmap._ancre_de_l_equipe).
static func get_position_du_trajet(
		equipe: PartyData, ancre: Vector2, region: FicheRegion = null) -> Vector2:
	if equipe == null or not equipe.est_en_chemin():
		return ancre
	# Le départ est celui du trajet lui-même (PartyData.voyage_depart_point) : un changement de
	# destination en cours de route repart donc du POINT où l'on était. `ancre` n'est que le REPLI
	# d'un trajet d'avant ce champ.
	var depart: Vector2 = equipe.voyage_depart_point if equipe.voyage_depart_point != Vector2.ZERO else ancre
	# VERS UNE PORTE : le bout est son POINT DE CARTE — une porte n'est pas un lieu (voir LiaisonRegion).
	if not equipe.voyage_porte_id.is_empty():
		var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
		if porte == null:
			return depart
		return get_position_sur_un_segment(depart, porte.depart, equipe.voyage_distance_parcourue)
	var arrivee := _site_du_trajet(region, equipe.voyage_arrivee)
	if arrivee == null:
		return depart
	return get_position_sur_un_segment(depart, arrivee.position_carte, equipe.voyage_distance_parcourue)


## La même position, vue depuis la FICHE du lieu de départ : le calcul n'existe qu'une fois, au-dessus.
static func get_position(equipe: PartyData, depuis: FicheSite) -> Vector2:
	if depuis == null:
		return Vector2.ZERO
	return get_position_du_trajet(equipe, depuis.position_carte)


## Où l'on se trouve sur un segment, à la distance déjà parcourue — LE calcul, à un seul endroit.
## Il prend deux points et c'est tout : il trace aussi bien la route vers une ville que celle vers une
## PORTE (qui n'est pas un lieu, voir LiaisonRegion).
static func get_position_sur_un_segment(depart: Vector2, arrivee: Vector2, parcourue: float) -> Vector2:
	var vecteur := arrivee - depart
	var longueur := vecteur.length()
	if longueur <= 0.0:
		return depart
	return depart + vecteur.normalized() * clampf(parcourue, 0.0, longueur)


## Viser quelque chose en cours de route — UN LIEU (voir `viser_une_porte` pour une porte). C'est le geste
## de la carte : cliquer une destination la mémorise (réécrit la route), et « Voyager » fait l'étape
## suivante vers elle.
##
## LE TRAJET REPART DE LÀ OÙ L'ON SE TROUVE (voir `get_position_du_trajet`) : la distance se recalcule
## depuis cette position, donc revenir sur ses pas coûte ce qu'on a déjà marché, et un clic de trop ne
## coûte rien tant qu'aucune étape n'a été faite. La PORTE VISÉE s'efface quand on vise un lieu, et
## l'inverse aussi : ils ne vont jamais ensemble. `ancre` ne sert que de REPLI pour un trajet d'avant
## `voyage_depart_point` (voir worldmap._ancre_de_l_equipe).
static func viser_un_lieu(
		equipe: PartyData, ancre: Vector2, lieu: FicheSite, region: FicheRegion = null) -> bool:
	if lieu == null:
		return false
	return _viser(equipe, ancre, lieu.position_carte, lieu.id, "", region)


## La même chose vers une PORTE — son bout est son POINT DE CARTE (`LiaisonRegion.depart`), et l'arrivée
## s'écrit par son IDENTIFIANT (voir PartyData.voyage_porte_id) : en arrivant, on sait quelle porte l'on
## visait, et donc quel passage proposer.
static func viser_une_porte(
		equipe: PartyData, ancre: Vector2, porte: LiaisonRegion, region: FicheRegion = null) -> bool:
	if porte == null:
		return false
	return _viser(equipe, ancre, porte.depart, "", porte.id, region)


## LE CŒUR DES DEUX, ET LE SEUL ENDROIT QUI RÉÉCRIT UNE ROUTE : la nouvelle ligne part du point où l'on
## est, l'autre sorte de but est effacée (un lieu OU une porte, jamais les deux), et une cible à moins
## d'un pixel est refusée — une route de zéro pixel n'est pas une route (même invariant que
## `commencer_vers_porte`).
##
## Rend faux quand il n'y a rien à changer : pas d'équipe, pas de trajet en cours, pas de cible, ou une
## cible qui est l'endroit où l'on se tient déjà.
static func _viser(
		equipe: PartyData, ancre: Vector2, cible: Vector2, lieu_id: String, porte_id: String,
		region: FicheRegion = null) -> bool:
	if equipe == null:
		return false
	if not equipe.est_en_chemin():
		return false
	var ici := get_position_du_trajet(equipe, ancre, region)
	if ici.distance_to(cible) < 1.0:
		return false
	equipe.voyage_porte_id = porte_id
	equipe.voyage_arrivee = lieu_id
	# La nouvelle ligne part de l'ENDROIT OÙ L'ON EST, pas du lieu qu'on a quitté : c'est ce que
	# `voyage_depart_point` porte, et ce dont le pion repart aussi (voir get_position_du_trajet).
	equipe.voyage_depart_point = ici
	equipe.voyage_distance_totale = ici.distance_to(cible)
	equipe.voyage_distance_parcourue = 0.0
	return true


## Avancer sur la route : une étape ajoute les pixels que valent ses heures (voir
## FicheRegion.get_distance). La distance ne dépasse jamais la totale. Rend les heures restantes.
static func avancer(equipe: PartyData, heures: float, region: FicheRegion = null) -> float:
	if equipe == null or region == null or heures <= 0.0:
		return get_heures_restantes(equipe, region)
	equipe.voyage_distance_parcourue = minf(
		equipe.voyage_distance_totale,
		equipe.voyage_distance_parcourue + region.get_distance(heures)
	)
	return get_heures_restantes(equipe, region)


## L'ARRIVÉE : l'équipe n'est plus en chemin. C'est la seule chose qui efface le trajet — un combat, un
## camp ou une halte le laissent en place, exprès.
static func terminer(equipe: PartyData) -> void:
	if equipe == null:
		return
	equipe.voyage_depart = ""
	equipe.voyage_arrivee = ""
	equipe.voyage_porte_id = ""
	equipe.voyage_depart_point = Vector2.ZERO
	equipe.voyage_distance_totale = 0.0
	equipe.voyage_distance_parcourue = 0.0


## Un texte lisible : « sur place », « 40 min », « 16 h 13 », « 1 j 3 h »
static func get_texte_duree(heures: float) -> String:
	if heures <= 0.0:
		return Traduction.texte("COMMON_SUR_PLACE_TEXT")
	var total_minutes := int(round(heures * 60.0))
	# Divisions entières voulues : on découpe des heures en journées et en minutes
	@warning_ignore("integer_division")
	var heures_totales := total_minutes / 60
	var minutes := total_minutes % 60
	if heures_totales == 0:
		return Traduction.texte("INTERET_TEXTE_DE_MINUTES_TEXT") % minutes
	@warning_ignore("integer_division")
	var jours := heures_totales / 24
	var reste := heures_totales % 24
	if jours > 0:
		return (
			Traduction.texte("COMMON_DUREE_JOURS_HEURES_TEXT") % [jours, reste]
			if reste > 0
			else Traduction.texte("COMMON_DUREE_JOURS_TEXT") % jours
		)
	if minutes > 0:
		return Traduction.texte("COMMON_DUREE_HEURES_MINUTES_TEXT") % [heures_totales, minutes]
	return Traduction.texte("COMMON_DUREE_HEURES_TEXT") % heures_totales


## Les événements qui surviennent pendant un trajet de `heures` heures : UN JET PAR CRÉNEAU D'UNE ÉTAPE
## (`GameConstants.HEURES_PAR_ETAPE` heures, la constante qui règle aussi la longueur du pas).
##
## Chaque créneau juge SA TABLE ET SA CHANCE, selon le moment du jour (la nuit si `temps` est fourni) :
##   • LA TABLE : celle de la nuit si la région en déclare une (`FicheRegion.get_evenements_du_moment`) ;
##   • LA CHANCE : celle de la nuit si elle est renseignée (absolue), sinon celle du jour × `multiplicateur_nuit`.
## L'horloge n'est pas modifiée : c'est l'appelant qui fait avancer le temps (GameState.avancer_le_temps).
static func tirer_evenements(heures: float, region: FicheRegion, temps: TempsJeu = null) -> Array[EvenementVoyage]:
	var venus: Array[EvenementVoyage] = []
	if region == null or heures <= 0.0:
		return venus
	# UN JET PAR CRÉNEAU, PAS PAR HEURE : compter en `ceil(heures)` ferait juger quatre fois une étape
	# de 4 h, donc tomber deux événements sur la même étape. La règle est un événement toutes les
	# HEURES_PAR_ETAPE maximum, la constante qui règle AUSSI la longueur d'une étape (`worldmap.gd`
	# passe minf(HEURES_PAR_ETAPE, restant)).
	var nb_jets := maxi(1, int(round(heures / GameConstants.HEURES_PAR_ETAPE)))
	for i in range(nb_jets):
		var la_nuit := false
		if temps != null:
			# Le décalage se compte en HEURES, comme le créneau qu'il désigne : on juge à l'heure où
			# l'on entre dans ce créneau-là, pas à i heures du départ.
			la_nuit = temps.dupliquer_decale(float(i) * GameConstants.HEURES_PAR_ETAPE).est_nuit()
		var table := region.get_evenements_du_moment(la_nuit)
		if table.is_empty():
			continue
		var chance := float(region.chance_evenement_par_heure)
		if la_nuit:
			# 0 = « non renseignée » (le défaut du champ) : c'est alors le multiplicateur qui parle.
			if region.chance_evenement_par_heure_nuit > 0:
				chance = float(region.chance_evenement_par_heure_nuit)
			else:
				chance *= maxf(0.0, region.multiplicateur_nuit)
		if DiceUtils.get_value("1d100") <= chance:
			var evenement := tirer_evenement(table)
			if evenement != null:
				venus.append(evenement)
	return venus


## Combien d'heures d'un trajet se font de nuit : c'est ce que raconte le journal de route.
static func get_heures_de_nuit(heures: float, temps: TempsJeu = null) -> float:
	if temps == null or heures <= 0.0:
		return 0.0
	var total := 0.0
	var restant := heures
	var moment := temps
	while restant > 0.0:
		var pas := minf(1.0, restant)
		if moment.est_nuit():
			total += pas
		moment = moment.dupliquer_decale(pas)
		restant -= pas
	return total


## Tirage pondéré : le poids d'un événement est sa fréquence relative (une table de
## rencontres, en somme). Même logique que FicheRencontre.tirer_rencontre().
static func tirer_evenement(evenements: Array[EvenementVoyage]) -> EvenementVoyage:
	var total := 0
	for evenement in evenements:
		if evenement != null:
			total += maxi(0, evenement.poids)
	if total <= 0:
		return null
	var tirage := DiceUtils.get_value("1d%d" % total)
	var cumul := 0
	for evenement in evenements:
		if evenement == null:
			continue
		cumul += maxi(0, evenement.poids)
		if tirage <= cumul:
			return evenement
	return null


## Les membres visés par un événement : toute la troupe (ALL), ou un seul au hasard
static func get_cibles(evenement: EvenementVoyage, membres: Array[FicheEntite]) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return cibles
	if evenement == null or evenement.cible == GameConstants.Target.ALL:
		return vivants
	cibles.append(vivants[DiceUtils.get_value("1d%d" % vivants.size()) - 1])
	return cibles


## Qui ramasse une trouvaille : un membre VIVANT de la troupe, au hasard — même tirage que `get_cibles`
## pour « un seul au hasard ».
##
## Rend null quand personne ne peut la prendre (plus personne debout, ou pas d'équipe) : c'est alors la
## bourse de la guilde qui la reçoit, et c'est l'APPELANT qui le décide.
static func get_trouveur(membres: Array[FicheEntite]) -> FicheEntite:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return null
	return vivants[DiceUtils.get_value("1d%d" % vivants.size()) - 1]


## L'objet qu'une mésaventure emporte : un objet du sac d'un membre VIVANT du groupe, NON ÉQUIPÉ et
## droppable — un objet de quête (`droppable = false`) ne se perd pas.
##
## La bourse de la guilde est hors jeu : elle vit EN VILLE (c'est le stockage), et un voleur de grand
## chemin ne fouille pas un coffre qu'on n'a pas avec soi.
##
## Rend { "membre": FicheEntite, "objet": FicheItem } — l'appelant a besoin de savoir QUI perd pour le
## dire. Un dictionnaire VIDE si personne ne porte rien qui puisse se perdre.
static func tirer_objet_a_perdre(membres: Array[FicheEntite]) -> Dictionary:
	var candidats: Array[Dictionary] = []
	for membre in membres:
		if membre == null or not membre.est_vivant():
			continue
		for objet in membre.inventaire:
			if objet == null or not objet.droppable:
				continue
			# Ce qu'un membre PORTE ne se perd pas.
			if membre.est_equipe(objet):
				continue
			candidats.append({ "membre": membre, "objet": objet })
	if candidats.is_empty():
		return {}
	return candidats[DiceUtils.get_value("1d%d" % candidats.size()) - 1]


## Applique un événement. Renvoie un dictionnaire, tout ce que l'appelant ne peut pas
## deviner restant à sa charge :
##   logs        : Array[String]   — les lignes à montrer au joueur
##   or          : int             — l'or gagné (négatif si perdu), à appliquer à la bourse
##   objets      : Array[FicheItem]— des COPIES des objets trouvés — les `objet_gagne` fixes, puis le
##                   tirage de la `fiche_tresor` s'il y en a une —, à ranger (voir Voyage.get_trouveur :
##                   c'est l'APPELANT qui sait dans quel sac, et qui écrit donc la ligne du journal)
##   perte_objet : bool            — vrai si un objet a VRAIMENT été perdu. Le moteur l'a DÉJÀ RETIRÉ du sac
##                   d'un membre, et la ligne du journal le nomme : l'appelant n'a rien à faire
##                   (voir tirer_objet_a_perdre pour les conditions)
##   rencontre   : FicheRencontre  — non nul si l'événement débouche sur un combat
##   statut_du_combat : String     — le PREMIER état à poser À L'ENTRÉE EN COMBAT, vide s'il n'y en a pas (la
##                                   blessure d'une embuscade appartient à la bagarre, jamais à la route)
##   statuts_du_combat : Array[String] — TOUS les états portés par les effets à poser à l'entrée en combat,
##                                   dans l'ordre des effets (vide s'il n'y en a pas) ; `statut_du_combat` en
##                                   est le premier
##   (épreuve seulement — voir EvenementVoyage.a_un_test) :
##   reussi, qui, resultat : le verdict du test de l'événement, celui qui l'a tenté et son `ResultatCompetence`
##                   (le même vocabulaire que `Voyage.tirer_evenement_de_route_calme`)
##
## `regles` : le système de jeu (défaut : `GameState.get_regles()`). Lui seul décide si un événement en d100
## résout sa `capacite_d100` ou ses `effets`.
##
## Les EFFETS sont appliqués PAR `ApplicationEffets`, comme ceux d'un piège : sauvegarde de chaque effet,
## dégâts mitigés, états portés par `EffetCapacite.statuts_infliges` (et son `niveau_effet`). Un événement qui
## annonce un combat ne pose PAS ses états sur la route : ils sont retirés des effets et rendus à l'appelant
## (voir `worldmap._lancer_combat`).
static func appliquer_evenement(
		evenement: EvenementVoyage, membres: Array[FicheEntite], regles: ReglesCombat = null
) -> Dictionary:
	var logs: Array[String] = []
	var objets: Array[FicheItem] = []
	var statuts_du_combat: Array[String] = []
	var resultat := {
		"logs": logs,
		"or": 0,
		"objets": objets,
		"perte_objet": false,
		"rencontre": null,
		"statut_du_combat": "",
		"statuts_du_combat": statuts_du_combat,
		# L'embuscade et la fuite que cet événement autorise (voir EvenementVoyage.surprise_possible /
		# fuite_possible) : elles voyagent avec le combat, comme le statut qu'il pose — c'est l'écran de carte
		# qui les transmettra.
		"surprise_possible": true,
		"fuite_possible": true,
	}
	if evenement == null:
		return resultat

	var nom_evenement := evenement.get_nom_affiche()
	if not nom_evenement.is_empty():
		logs.append(nom_evenement)
	var texte_evenement := evenement.get_texte_affiche()
	if not texte_evenement.is_empty():
		logs.append(texte_evenement)

	# Les CIBLES de l'événement : calculées une fois, elles servent à ses effets comme à sa capacité d100.
	var cibles := get_cibles(evenement, membres)
	var systeme: ReglesCombat = regles if regles != null else GameState.get_regles()

	# L'ÉPREUVE PORTÉE PAR L'ÉVÉNEMENT (voir EvenementVoyage.a_un_test) : l'événement se résout par un test
	# (compétence ou caractéristique), et l'ISSUE choisie — `resultat_reussite` ou `resultat_echec` — porte
	# ses effets, ses gains et ses pertes. Comme un lieu (`PointInteret`), sauf qu'ici personne ne choisit
	# qui tente : la cible de l'épreuve en décide (toute l'équipe avec son meilleur, ou un membre vivant
	# tiré au sort sans pondération). Les champs de résultat directs de l'événement sont alors remplacés
	# par ceux de l'issue, exactement comme un `evenement_reussite` de lieu remplace son geste et son gain.
	if evenement.a_un_test():
		var epreuve := resoudre_le_test_d_evenement(evenement, membres, systeme)
		if epreuve.is_empty() or epreuve.get("verdict", null) == null:
			return resultat
		var verdict: ResultatCompetence = epreuve["verdict"]
		var qui: FicheEntite = epreuve["qui"]
		resultat["resultat"] = verdict
		resultat["qui"] = qui
		resultat["reussi"] = verdict.reussi
		logs.append("%s : %s" % [qui.nom, verdict.get_texte(str(epreuve["nom_du_test"]))])
		var issue: EvenementVoyage = (
			evenement.resultat_reussite if verdict.reussi else evenement.resultat_echec
		)
		if issue == null or issue == evenement:
			return resultat
		var cibles_issue: Array[FicheEntite] = []
		for cible in (epreuve["cibles"] as Array):
			if cible is FicheEntite:
				cibles_issue.append(cible as FicheEntite)
		var recit := appliquer_evenement(issue, cibles_issue, systeme)
		for ligne_issue in recit["logs"]:
			logs.append(str(ligne_issue))
		resultat["or"] += int(recit["or"])
		for objet_issue in recit["objets"]:
			if objet_issue is FicheItem:
				objets.append(objet_issue as FicheItem)
		if bool(recit["perte_objet"]):
			resultat["perte_objet"] = true
		if recit["rencontre"] != null:
			resultat["rencontre"] = recit["rencontre"]
		resultat["surprise_possible"] = bool(recit["surprise_possible"])
		resultat["fuite_possible"] = bool(recit["fuite_possible"])
		for statut_issue in recit["statuts_du_combat"]:
			statuts_du_combat.append(str(statut_issue))
		if str(resultat["statut_du_combat"]).is_empty() and not statuts_du_combat.is_empty():
			resultat["statut_du_combat"] = statuts_du_combat[0]
		return resultat

	# EN d100 AVEC une capacité du classeur, c'est ELLE qui résout l'événement (comme un piège en d100) : ses
	# `effets` ne sont alors PAS appliqués en plus. En d20, la capacité est ignorée.
	if systeme is ReglesD100 and evenement.capacite_d100 != null:
		for phrase in lancer_la_capacite_d100(evenement, cibles, systeme as ReglesD100):
			logs.append(phrase)
	elif not evenement.effets.is_empty() and not cibles.is_empty():
		var effets_a_appliquer: Array[EffetCapacite] = []
		for effet in evenement.effets:
			if effet == null:
				continue
			# L'état d'un événement qui annonce un combat attend l'ENTRÉE EN COMBAT : la blessure d'une
			# embuscade appartient à la BAGARRE, le groupe ne doit pas se promener sur la route avec un
			# « Dégâts continus » qui court alors que personne n'a encore frappé. Les états portés par
			# les effets sont donc retirés de ce qui s'applique maintenant et rendus à l'appelant.
			if evenement.rencontre != null and not effet.statuts_infliges.is_empty():
				for id_etat in effet.statuts_infliges:
					if not statuts_du_combat.has(id_etat):
						statuts_du_combat.append(id_etat)
				# Un effet qui ne fait QUE poser des états n'a plus rien à faire sur la route.
				if effet.type == GameConstants.Effect.STATUT:
					continue
				var sans_etat: EffetCapacite = effet.duplicate() as EffetCapacite
				sans_etat.statuts_infliges = PackedStringArray()
				effets_a_appliquer.append(sans_etat)
			else:
				effets_a_appliquer.append(effet)
		if not effets_a_appliquer.is_empty():
			# Même porte que les pièges : sauvegarde de CHAQUE effet (un effet qui n'en déclare pas n'en fait
			# jouer aucune), dégâts mitigés, fatigue, soins, bénédictions, malédictions et états — ces derniers
			# avec leurs chances, leur sauvegarde et leur niveau (`EffetCapacite.niveau_effet`).
			for phrase in ApplicationEffets.appliquer(
				effets_a_appliquer,
				cibles,
				systeme,
				true,
				EffetCapacite.dd_par_defaut_sans_lanceur(),
				"",
				nom_evenement if not nom_evenement.strip_edges().is_empty() else evenement.id,
				GameConstants.TypeSauvegarde.AUCUNE,
				GameConstants.Abilities.NONE,
				0,
				null, 0, [], null, {}
			):
				logs.append(phrase)

	if not statuts_du_combat.is_empty():
		resultat["statut_du_combat"] = statuts_du_combat[0]

	if not evenement.or_gain.is_empty():
		var gain := maxi(0, DiceUtils.get_value(evenement.or_gain))
		if gain > 0:
			resultat["or"] += gain
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_GAIN") % gain)
	if not evenement.or_perte.is_empty():
		var perte := maxi(0, DiceUtils.get_value(evenement.or_perte))
		if perte > 0:
			resultat["or"] -= perte
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_PERTE") % perte)

	# Les objets ne sont pas nommés ici : c'est l'appelant qui les range, et lui seul sait DANS QUEL SAC
	# (voir `get_trouveur`) — c'est donc lui qui écrit la ligne, en nommant celui qui trouve.
	for modele in evenement.objet_gagne:
		if modele == null:
			continue
		objets.append(modele.creer_copie())
	# LA TABLE DE TRÉSOR DE L'ÉVÉNEMENT, EN PLUS des objets fixes : le hasard de la table ne remplace pas la
	# récompense écrite d'avance. Même porte que tous les autres butins (`FicheTresor.tirer_butin` →
	# `Butin.tirer_butin`) : l'or du trésor tombe toujours, ses entrées « toujours » aussi, sa chance ne
	# décide que de ses tirages. Ses objets sont remis en COPIE, comme ceux de `objet_gagne`.
	if evenement.fiche_tresor != null:
		var butin: Dictionary = evenement.fiche_tresor.tirer_butin()
		var or_du_tresor := int(butin.get("gold", 0))
		if or_du_tresor > 0:
			resultat["or"] += or_du_tresor
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_GAIN") % or_du_tresor)
		for modele in (butin.get("items", []) as Array):
			if modele is FicheItem:
				objets.append((modele as FicheItem).creer_copie())

	# La perte d'un objet se joue ICI, sur les membres : le moteur choisit la victime et l'objet (voir
	# tirer_objet_a_perdre : un objet du sac, non équipé, qu'on peut lâcher), le retire, et NOMME celui
	# qui perd. Pour la trouvaille, c'est l'APPELANT qui écrit la ligne, lui seul sachant dans quel sac
	# ranger l'objet trouvé.
	if evenement.perte_objet:
		var prise := tirer_objet_a_perdre(get_cibles(evenement, membres))
		if prise.is_empty():
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_EMPTY"))
		else:
			var victime: FicheEntite = prise["membre"]
			var objet: FicheItem = prise["objet"]
			victime.retirer_item(objet)
			resultat["perte_objet"] = true
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_SINON") % [victime.nom, objet.get_nom_affiche()])
	resultat["rencontre"] = evenement.rencontre
	# L'embuscade et la fuite se décident sur l'ÉVÉNEMENT, pas sur le tirage ni sur la fiche : un événement qui
	# ne surprend pas son monde, ou dont on ne doit pas pouvoir fuir, le dit une fois, ici, et le combat suit
	# (voir GameState.lancer_combat).
	resultat["surprise_possible"] = evenement.surprise_possible
	resultat["fuite_possible"] = evenement.fuite_possible
	return resultat


## LE TEST PORTÉ PAR UN ÉVÉNEMENT (voir `EvenementVoyage.a_un_test`) : qui tente, sur quoi, et le verdict.
## Même loi que la route calme (`_meilleur_sur`) quand la cible est l'ÉQUIPE : un seul jet, par le meilleur
## du groupe sur ce qui est testé (compétence ou caractéristique), et le résultat s'applique à toute la
## troupe vivante. Quand la cible est `AU_HASARD`, UN membre vivant est tiré au sort à poids ÉGAL (non
## pondéré, voir `GameConstants.CiblageEvenement`) : c'est lui qui tente, avec SES chiffres, et lui seul
## reçoit l'issue.
##
## Rend `{ "qui": FicheEntite, "cibles": Array[FicheEntite], "verdict": ResultatCompetence, "nom_du_test": String }`,
## ou un dictionnaire VIDE s'il n'y a pas d'épreuve, de règles, ou plus personne debout pour tenter.
static func resoudre_le_test_d_evenement(
		evenement: EvenementVoyage, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"qui": null,
		"cibles": [] as Array[FicheEntite],
		"verdict": null,
		"nom_du_test": "",
	}
	if evenement == null or regles == null or not evenement.a_un_test():
		return {}
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return {}
	var qui: FicheEntite = null
	var cibles: Array[FicheEntite] = []
	if evenement.test_cible == GameConstants.CiblageEvenement.AU_HASARD:
		qui = vivants[DiceUtils.get_value("1d%d" % vivants.size()) - 1]
		cibles.append(qui)
	else:
		cibles = vivants
		var competence := evenement.test_competence.strip_edges()
		if not competence.is_empty():
			qui = Fouille.get_meilleur_pour(vivants, competence, regles)
		else:
			qui = _meilleur_pour_caracteristique(vivants, evenement.test_caracteristique)
	if qui == null:
		return {}
	var verdict: ResultatCompetence = null
	var competence_testee := evenement.test_competence.strip_edges()
	if not competence_testee.is_empty():
		verdict = regles.resoudre_competence(
			qui, competence_testee, evenement.test_difficulte, false,
			evenement.test_cible_d100, evenement.test_difficulte_d100
		)
	else:
		verdict = regles.resoudre_caracteristique(
			qui, evenement.test_caracteristique, evenement.test_difficulte,
			evenement.test_cible_d100, evenement.test_difficulte_d100
		)
	if verdict == null or not verdict.valide:
		return {}
	retour["qui"] = qui
	retour["cibles"] = cibles
	retour["verdict"] = verdict
	retour["nom_du_test"] = evenement.get_nom_du_test()
	return retour


## Le membre vivant au meilleur score sur une CARACTÉRISTIQUE (sa valeur TOTALE, objets, états et dons
## compris) : le pendant de `Fouille.get_meilleur_pour` pour une épreuve de caractéristique.
static func _meilleur_pour_caracteristique(
		membres: Array[FicheEntite], caracteristique: GameConstants.Abilities) -> FicheEntite:
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	if nom_stat.is_empty():
		return null
	var meilleur: FicheEntite = null
	var meilleur_score := 0
	for membre in membres:
		if membre == null or not membre.est_vivant():
			continue
		var score := membre.get_stat_totale(nom_stat)
		if meilleur == null or score > meilleur_score:
			meilleur = membre
			meilleur_score = score
	return meilleur


## EN d100, la CAPACITÉ DU CLASSEUR d'un événement (`EvenementVoyage.capacite_d100`) est résolue COMME UN
## POUVOIR : même porte qu'un sort lancé (`ActionsDeCombat.lancer_une_capacite`) — jet de touche, seuils,
## valeur, élément, résistance, état, second jet. Le mécanisme n'est pas une créature : la source est neutre
## (`ActionsDeCombat.source_neutre`, nommée du nom de l'événement) et rien ne s'AJOUTE aux colonnes de la
## capacité. Ni coût payé (`payer_le_cout` faux) ni son de lancement (`jouer_le_son` faux : l'écran de carte a
## la musique de l'événement). Les `effets` de l'événement ne sont pas appliqués en plus (voir
## `appliquer_evenement`).
static func lancer_la_capacite_d100(
		evenement: EvenementVoyage, cibles: Array[FicheEntite], regles: ReglesD100
) -> Array[String]:
	var logs: Array[String] = []
	if evenement == null or regles == null or evenement.capacite_d100 == null or cibles.is_empty():
		return logs
	var nom_evenement := evenement.get_nom_affiche()
	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, ActionsDeCombat.source_neutre(nom_evenement), evenement.capacite_d100, cibles,
		0, null, [], {"payer_le_cout": false}, false
	)
	if not bool(rapport.get("valide", false)):
		return logs
	var nom_source := nom_evenement
	if nom_source.strip_edges().is_empty():
		nom_source = evenement.capacite_d100.nom
	# Une cible que le pouvoir a RATÉE ne reçoit rien : le journal le dit, comme le raté d'un piège.
	for detail in (rapport.get("par_cible", []) as Array):
		var ligne: Dictionary = detail
		var cible := ligne.get("cible") as FicheEntite
		var coup := ligne.get("resultat") as ResultatAttaque
		if coup != null and not bool(ligne.get("touche", true)):
			logs.append(Traduction.texte_formate("PIEGE_ATTAQUE_TEXT_RATE", [
				nom_source,
				cible.nom if cible != null else "",
				JournalDeCombat.chiffres_du_coup(coup),
				JournalDeCombat.phrase_de_l_issue(coup),
			]))
		for phrase in (ligne.get("phrases", []) as Array):
			logs.append(str(phrase))
	return logs


## ==============================================================================
## LA ROUTE CALME : LES ÉVÉNEMENTS AUTOMATIQUES
## ==============================================================================

## Quand une étape ne déclenche RIEN : on tire un événement de la table de la route calme (`Minor/` du
## dossier d'événements de voyage de la partie, voir `EvenementsVoyage`), on lui associe une compétence, et
## le jet réussi donne son `gain` ; le jet raté laisse la route silencieuse.
##
## La table est lue par l'APPELANT (`EvenementsVoyage.get_mineurs()`, voir `worldmap`) : `evenements` n'est
## passé que pour éprouver la loi avec une table à soi, ou vide pour vérifier le silence.
##
## Un échec est SILENCIEUX : `logs` revient VIDE, l'appelant garde sa ligne « La route est calme. ». Un seul
## jet par étape, par le MEILLEUR du groupe sur chacune des compétences de l'événement (voir `_meilleur_sur`).
## Comme tout ce module, rien n'est rangé dans GameState : les réserves, l'or et les objets reviennent à
## l'appelant (voir le contrat en tête de fichier).
##
## Rend un dictionnaire :
##   id, nom, texte : ce qu'on raconte (vides quand rien n'a été tenté)
##   competence     : l'identifiant de la compétence qui a jugé
##   dd             : la difficulté jouée
##   qui            : FicheEntite — celui qui s'y est collé, null si personne n'a pu tenter
##   resultat       : ResultatCompetence — le jet, ou null (le détail est dedans)
##   reussi         : bool — faux = SILENCE (un échec, ou personne pour tenter)
##   ressources     : Dictionary — { clé de FicheRessource : quantité } à ajouter aux réserves
##   or             : int — l'or gagné, à ajouter à la bourse
##   objets         : Array[FicheItem] — des COPIES, à ranger (voir get_trouveur : c'est l'appelant qui sait
##                    dans quel sac, et qui écrit donc la ligne)
##   logs           : Array[String] — les lignes à montrer, VIDES quand le jet échoue
static func tirer_evenement_de_route_calme(
		membres: Array[FicheEntite],
		regles: ReglesCombat,
		evenements: Array[EvenementVoyage] = [] as Array[EvenementVoyage]) -> Dictionary:
	var retour := {
		"id": "",
		"nom": "",
		"texte": "",
		"competence": "",
		"dd": 0,
		"qui": null,
		"resultat": null,
		"reussi": false,
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
		"logs": [] as Array[String],
	}
	if evenements.is_empty() or membres.is_empty() or regles == null:
		return retour

	# Tirage PONDÉRÉ : c'est le POIDS de l'événement qui décide (voir `tirer_evenement`), un poids NUL le
	# met en réserve sans le retirer de la table.
	var evenement := tirer_evenement(evenements)
	if evenement == null:
		return retour
	retour["id"] = evenement.id
	retour["nom"] = evenement.get_nom_affiche()
	retour["texte"] = evenement.get_texte_affiche()
	retour["dd"] = evenement.dd

	# LE MEILLEUR DU GROUPE SUR CET ÉVÉNEMENT, et la compétence avec laquelle il s'y colle.
	var choix := _meilleur_sur(evenement.competences, membres, regles)
	if choix.is_empty():
		return retour
	var qui: FicheEntite = choix["membre"]
	var competence := str(choix["competence"])
	retour["qui"] = qui
	retour["competence"] = competence

	# UN SEUL JET POUR L'ÉTAPE : le système de règles juge (score passif + dé), et c'est tout. En d100, la
	# cible et la difficulté d100 de l'événement remplacent le DD d20.
	var verdict := regles.resoudre_competence(
		qui, competence, int(retour["dd"]), false, evenement.cible_d100, evenement.difficulte_d100
	)
	retour["resultat"] = verdict
	if verdict == null or not verdict.valide or not verdict.reussi:
		# SILENCE : on ne raconte pas une tentative ratée. La route reste calme.
		return retour

	retour["reussi"] = true
	var logs: Array[String] = retour["logs"]
	logs.append(str(retour["nom"]))
	if not str(retour["texte"]).is_empty():
		logs.append(str(retour["texte"]))
	# En d100, le « DD » affiché est le seuil en % joué par le jet.
	var difficulte_affichee := (
		int(retour["dd"]) if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
		else verdict.total
	)
	logs.append(Traduction.texte("VOYAGE_TIRER_EVENEMENT_DE_ROUTE_CALME_TEXT_REUSSIT_TEST") % [
		qui.nom,
		GameConstants.get_nom_competence(competence),
		difficulte_affichee,
		verdict.detail if not verdict.detail.is_empty() else Traduction.texte("COMMON_REUSSI_TEXT"),
	])
	appliquer_un_gain(evenement.gain, retour)
	return retour


## Ce que « trouver quelque chose » veut dire — le seul endroit qui le sait. Le vocabulaire est celui des
## événements de route (« ressource » avec sa « formule » de dés, « objet », « or »), et il sert aussi aux
## points d'intérêt (voir `FicheSite.gain`) : un filon qui rend du matériel parle comme une cueillette de
## chemin.
##
## Il REMPLIT le dictionnaire de retour (ressources, or, objets) et y écrit la phrase qui va avec : c'est
## l'écran qui applique ce retour (voir worldmap._appliquer_un_retour).
static func appliquer_un_gain(donnee: Variant, retour: Dictionary) -> void:
	# UN GAIN, OU PLUSIEURS : un événement de route en donne un (« ressource » avec sa « formule », « or »,
	# « objet »), un LIEU peut en donner plusieurs d'un coup (une tombe rend des pierres précieuses ET des
	# potions de soin). On normalise ICI, une fois : les deux formes se comportent pareil au-dehors.
	if donnee is Array:
		for un_gain in donnee:
			appliquer_un_gain(un_gain, retour)
		return
	if not (donnee is Dictionary):
		return
	var gain: Dictionary = donnee
	var logs: Array[String] = retour["logs"]
	var ressources: Dictionary = retour["ressources"]
	var objets: Array[FicheItem] = retour["objets"]
	if gain.is_empty():
		return

	if gain.has("ressource"):
		var cle := str(gain["ressource"])
		var quantite := maxi(0, DiceUtils.get_value(str(gain.get("formule", "1"))))
		if quantite > 0:
			ressources[cle] = int(ressources.get(cle, 0)) + quantite
			# Le nom de la ressource passe AVANT la quantité : « 1 Trousses de soins » se lit mal, et le
			# libellé long est au pluriel (c'est celui des écrans de détail, voir FicheRessource).
			logs.append("  %s : +%d." % [Ressources.get_nom(cle), quantite])
	elif gain.has("or"):
		var or_gagne := maxi(0, DiceUtils.get_value(str(gain["or"])))
		if or_gagne > 0:
			retour["or"] = int(retour["or"]) + or_gagne
			logs.append(Traduction.texte("VOYAGE_EVENEMENT_TEXT_GAIN") % or_gagne)
	elif gain.has("objet"):
		var designation: Variant = gain["objet"]
		# Deux façons de donner un objet, et les deux sont bonnes :
		#   • un TEXTE — identifiant exact, chemin de fichier, nom affiché (voir CatalogueObjets.trouver) ;
		#   • l'OBJET LUI-MÊME, que l'inspecteur de Godot accepte de poser dans le dictionnaire d'un gain : le
		#     `.tres` porte alors `ExtResource("…")`, et la valeur n'est plus une chaîne du tout.
		# On ne la CONVERTIT donc jamais en texte : `str()` d'une ressource rend « (chemin):<Resource#…> », que
		# le catalogue ne peut pas reconnaître.
		# Même forme que le vocabulaire des donjons, qui accepte « la ressource ELLE-MÊME, ou un dictionnaire
		# qui la nomme » (voir CaseDonjon.get_placeable).
		var modele: FicheItem = null
		if designation is FicheItem:
			modele = designation
		elif designation is Resource:
			# Une ressource d'un autre genre, ou relue sans son script : c'est son CHEMIN qui parle.
			modele = CatalogueObjets.trouver(designation.resource_path)
		else:
			modele = CatalogueObjets.trouver(str(designation))
		if modele == null:
			# Le journal doit pouvoir LIRE ce qui a été refusé : un objet se nomme par son CHEMIN, jamais par
			# le texte que `str()` fabrique pour une ressource.
			var lu: String = designation.resource_path if designation is Resource else str(designation)
			logs.append(
				(
					Traduction.texte("VOYAGE_GAIN_TEXT_CATALOGUE_CONNAIT")
				) % lu
			)
			return
		var quantite := maxi(1, DiceUtils.get_value(str(gain.get("formule", "1"))))
		for _exemplaire in range(quantite):
			objets.append(modele.creer_copie())


## Le meilleur du groupe sur l'UNE des compétences de l'événement, et laquelle : c'est lui qui tente, une
## seule fois. Le score est celui du SYSTÈME (« qui a le meilleur score passif »), donc stable — même
## règle que Fouille.get_meilleur_pour, mais ici sur PLUSIEURS compétences. Rend un dictionnaire vide
## quand personne ne peut tenter (plus personne debout).
static func _meilleur_sur(
		competences: Array[String],
		membres: Array[FicheEntite],
		regles: ReglesCombat) -> Dictionary:
	var meilleur := {}
	var meilleur_score := 0
	for competence in competences:
		var id_competence := str(competence)
		var candidat := Fouille.get_meilleur_pour(membres, id_competence, regles)
		if candidat == null:
			continue
		var score := Fouille.get_score_pour(candidat, id_competence, regles)
		if meilleur.is_empty() or score > meilleur_score:
			meilleur = { "membre": candidat, "competence": id_competence }
			meilleur_score = score
	return meilleur
