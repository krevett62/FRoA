class_name Voyage

## Les VOYAGES entre lieux : distance, durée de marche et événements de route.
##
## Tout est piloté par les données de la région (FicheRegion), donc rien n'est codé en dur :
##   - l'ÉCHELLE (pixels_par_heure) transforme une distance en heures de marche ;
##   - la TABLE d'événements (EvenementVoyage, avec leur poids) décide de ce qui arrive ;
##   - la FRÉQUENCE (chance_evenement_par_heure — ⚠️ « par heure » est le NOM du champ, pas l'unité du jet)
##     se juge UNE FOIS PAR CRÉNEAU D'UNE ÉTAPE, si bien qu'un long trajet est plus risqué qu'un saut de puce,
##     sans table par distance. ⚠️⚠️ Un jet par heure — l'ancien compte — faisait tomber deux événements sur la
##     même étape : voir `tirer_evenements`, qui compte les créneaux.
##
## Ajouter un événement = déposer une ressource dans la table de la région. Aucun code.
##
## CONTRAT, comme pour les combats, les repos et le commerce : ces fonctions calculent et
## touchent les FICHES, jamais GameState. L'or, les objets et le combat éventuel reviennent
## à l'appelant (l'écran de carte), qui seul sait où les ranger.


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

## ⭐⭐ ON PART : le trajet s'inscrit sur l'ÉQUIPE (PartyData), pas sur l'écran. C'est ce qui permet de
## reprendre une route interrompue — par un combat de route, par une nuit de camp, ou parce qu'on a
## fermé le jeu entre deux étapes.
##
## ⚠️ La distance TOTALE se lit dans la région (l'échelle de la carte) : `distance()` la rend en pixels
## de la carte, exactement comme `FicheRegion.pixels_par_heure` les compte.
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


## ⭐⭐⭐ PARTIR VERS UNE PORTE : on marche vers un POINT de la carte (LiaisonRegion.depart), pas vers un lieu.
##
## ⚠️ C'est le MÊME trajet que vers un lieu — mêmes champs de distance, même fatigue, mêmes événements de
## route, mêmes étapes. Seul le BOUT change de nature. La porte est citée par son IDENTIFIANT (voir
## PartyData.voyage_porte_id) et non par un point recopié : une partie rechargée doit savoir quel passage
## elle visait, sinon l'arrivée ne pourrait plus rien proposer.
static func commencer_vers_porte(equipe: PartyData, depuis: Vector2, porte: LiaisonRegion) -> bool:
	if equipe == null or porte == null:
		return false
	# ⚠️⚠️ UNE ROUTE DE ZÉRO PIXEL N'EST PAS UNE ROUTE — et c'est ce qui a produit le raccourci trouvé par
	# l'auteur en jouant : debout sur une porte, « Voyager » vers CETTE porte faisait une marche de longueur
	# nulle, donc une route qui s'achevait dans la foulée et une équipe « arrivée » sans avoir bougé.
	# ⭐ On refuse ici, au niveau du moteur, plutôt que de guetter chaque appelant : aucun trajet ne se
	# commence vers l'endroit où l'on se trouve, et cela vaut pour toutes les façons d'y arriver.
	if depuis.distance_to(porte.depart) < 1.0:
		return false
	equipe.voyage_depart = ""
	equipe.voyage_arrivee = ""
	equipe.voyage_porte_id = porte.id
	equipe.voyage_depart_point = depuis
	equipe.voyage_distance_totale = depuis.distance_to(porte.depart)
	equipe.voyage_distance_parcourue = 0.0
	return true


## ⭐⭐ PARTIR D'UN POINT VERS UN LIEU — le trajet d'une équipe qui se tient SUR UNE PORTE (elle n'est alors à
## aucun lieu, voir GameState.est_sur_une_porte) et qui rejoint un lieu de la région.
##
## ⚠️⚠️ LE DÉPART EST UN POINT, L'ARRIVÉE RESTE UN LIEU : l'arrivée doit être un IDENTIFIANT, parce que tout
## le jeu sait situer une équipe À UN LIEU (le hub, le donjon, « reprendre une exploration »). Le point de
## départ, lui, n'a pas à être nommé : l'écran le relit de la porte sur laquelle l'équipe se tient encore
## (PartyData.porte_id, que l'arrivée efface — voir worldmap._arriver_a_destination).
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


## ⭐⭐ OÙ EST LE LIEU D'ARRIVÉE D'UN TRAJET : on le cherche COMME PARTOUT AILLEURS — d'abord dans la RÉGION (c'est
## elle qui déclare ses lieux, voir GameState.get_site_equipe), puis dans le catalogue global.
##
## ⚠️⚠️ NE REGARDER QUE LE CATALOGUE était un défaut latent : un trajet vers un lieu que SEULE sa région déclare
## n'avait plus de position d'arrivée, donc l'interpolation rendait le POINT DE DÉPART — un pion figé sur place,
## et `_viser` qui en concluait qu'on était déjà arrivé (elle refuse une route de zéro pixel). C'est un test de
## la carte qui l'a mis au jour, en fabriquant ses régions comme le jeu les fabrique.
static func _site_du_trajet(region: FicheRegion, id: String) -> FicheSite:
	if id.is_empty():
		return null
	if region != null:
		var du_pays := region.get_site(id)
		if du_pays != null:
			return du_pays
	return DefinitionsSites.get_site(id)


## ⭐⭐⭐ OÙ EN EST UNE ÉQUIPE EN CHEMIN, en pixels de carte — LES TROIS SORTES DE TRAJET, UNE SEULE RÈGLE.
##
## ⚠️⚠️ IL Y A TROIS FAÇONS DE MARCHER : vers un LIEU (`voyage_arrivee`), vers une PORTE (`voyage_porte_id`),
## et DEPUIS une porte que l'on vient de franchir (le départ n'est alors aucun lieu — voir
## `commencer_depuis_un_point`). Elles se ressemblent tellement qu'il ne doit y avoir qu'UNE interpolation,
## celle-ci. L'écran en avait sa copie (qui ne connaissait que la porte) et la réécriture de route avait la
## sienne (qui ne connaissait que le lieu) : c'est ce trou qui a produit le raccourci que l'auteur a fini par
## reproduire — changer de destination pendant une marche VERS une porte repartait du lieu QUITTÉ (l'arrivée
## du trajet étant vide, donc inconnue), la nouvelle route naissait de longueur nulle, et l'étape suivante
## « arrivait » sur la porte, à des lieues.
##
## `ancre` est le point de départ DU TRAJET — le lieu qu'on a quitté, ou la porte d'où l'on part : c'est
## l'APPELANT qui sait d'où l'équipe s'est élancée, le moteur n'a pas à le deviner (voir
## worldmap._ancre_de_l_equipe, seule réponse à cette question).
static func get_position_du_trajet(
		equipe: PartyData, ancre: Vector2, region: FicheRegion = null) -> Vector2:
	if equipe == null or not equipe.est_en_chemin():
		return ancre
	# ⭐⭐⭐ LE DÉPART EST CELUI DU TRAJET LUI-MÊME (PartyData.voyage_depart_point) : c'est ce qui fait qu'un
	# changement de destination en cours de route repart du POINT où l'on était, et que le pion suit vraiment la
	# ligne qu'on marche. `ancre` n'est plus que le REPLI d'un trajet d'avant ce champ — le lieu quitté, donc
	# l'ancien comportement : une position approchée vaut mieux qu'aucune.
	var depart: Vector2 = equipe.voyage_depart_point if equipe.voyage_depart_point != Vector2.ZERO else ancre
	# ⭐ VERS UNE PORTE : le bout est son POINT DE CARTE — une porte n'est pas un lieu (voir LiaisonRegion).
	if not equipe.voyage_porte_id.is_empty():
		var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
		if porte == null:
			return depart
		return get_position_sur_un_segment(depart, porte.depart, equipe.voyage_distance_parcourue)
	var arrivee := _site_du_trajet(region, equipe.voyage_arrivee)
	if arrivee == null:
		return depart
	return get_position_sur_un_segment(depart, arrivee.position_carte, equipe.voyage_distance_parcourue)


## La même position, vue depuis la FICHE du lieu de départ : une commodité pour qui l'a sous la main.
## ⚠️ Le calcul, lui, n'existe qu'UNE fois — juste au-dessus.
static func get_position(equipe: PartyData, depuis: FicheSite) -> Vector2:
	if depuis == null:
		return Vector2.ZERO
	return get_position_du_trajet(equipe, depuis.position_carte)


## ⭐⭐⭐ OÙ L'ON SE TROUVE SUR UN SEGMENT, à la distance déjà parcourue — LE calcul, à un seul endroit.
##
## ⚠️⚠️ IL PREND DEUX POINTS, ET C'EST TOUT : c'est ce qui lui permet de tracer aussi bien la route vers une
## ville que celle vers une PORTE (qui n'est pas un lieu, voir LiaisonRegion). Deux copies de cette
## interpolation finiraient par diverger, et le pion ne tomberait plus sur la route.
static func get_position_sur_un_segment(depart: Vector2, arrivee: Vector2, parcourue: float) -> Vector2:
	var vecteur := arrivee - depart
	var longueur := vecteur.length()
	if longueur <= 0.0:
		return depart
	return depart + vecteur.normalized() * clampf(parcourue, 0.0, longueur)


## ⭐⭐⭐ VISER QUELQUE CHOSE EN COURS DE ROUTE — UN LIEU, OU UNE PORTE. C'est LE geste de la carte, et c'est
## désormais le MÊME QUE LE CLIC : cliquer une destination la MÉMORISE (c'est-à-dire réécrit la route), et
## « Voyager » fait l'étape suivante vers elle. Demande de l'auteur, 7 déc. 2026 : « on clique sur le bouton
## d'un lieu -> destination enregistrée devient CE lieu (on ne voyage pas encore) ; on clique sur Voyager ->
## l'équipe se déplace vers la destination enregistrée par le dernier clic ». Il n'y a donc plus de bouton
## « changer de destination » : une seconde commande pour un seul but, et il avait raison de la trouver de trop.
##
## LE TRAJET REPART DE LÀ OÙ L'ON SE TROUVE : on garde la position (voir `get_position_du_trajet`) et la
## distance se recalcule depuis elle. Revenir sur ses pas coûte donc exactement ce qu'on a déjà marché —
## jamais la route entière qu'on n'a pas faite.
## ⭐⭐⭐ ET UN CLIC DE TROP NE COÛTE RIEN : tant qu'aucune étape n'a été faite, viser deux fois de suite repose
## la route sur le MÊME point de départ (voir `get_position_du_trajet`, qui part de `voyage_depart_point`). On
## peut donc cliquer, se raviser, cliquer ailleurs — et ne payer qu'en appuyant sur « Voyager ».
##
## `ancre` est le point d'où le trajet est parti (l'écran n'en a qu'une réponse : worldmap._ancre_de_l_equipe) ;
## il ne sert que de REPLI pour un trajet d'avant `voyage_depart_point`.
##
## La PORTE VISÉE S'EFFACE quand on vise un lieu, et l'inverse aussi — ils ne vont jamais ensemble, et c'est la
## correction du raccourci de l'auteur : « j'ai commencé une étape de voyage vers porte du nord puis en cliquant
## sur Cendregarde et de nouveau vers la porte du nord j'ai court-circuité tout le chemin ».
static func viser_un_lieu(
		equipe: PartyData, ancre: Vector2, lieu: FicheSite, region: FicheRegion = null) -> bool:
	if lieu == null:
		return false
	return _viser(equipe, ancre, lieu.position_carte, lieu.id, "", region)


## La même chose vers une PORTE — son bout est son POINT DE CARTE (`LiaisonRegion.depart`), et l'arrivée s'écrit
## par son IDENTIFIANT (voir PartyData.voyage_porte_id) : c'est ce qui permet, en arrivant, de savoir quelle
## porte l'on visait, et donc quel passage proposer.
##
## ⚠️⚠️ L'ÉCRAN NE POUVAIT PAS VISER UNE PORTE EN COURS DE ROUTE — le bouton « changer de destination » ne
## travaillait que sur un lieu choisi. Défaut signalé par l'auteur : « je ne peux pas changer de destination
## vers la route du nord ». Une porte est une destination comme une autre : c'est cette fonction qui le dit.
static func viser_une_porte(
		equipe: PartyData, ancre: Vector2, porte: LiaisonRegion, region: FicheRegion = null) -> bool:
	if porte == null:
		return false
	return _viser(equipe, ancre, porte.depart, "", porte.id, region)


## LE CŒUR DES DEUX, ET LE SEUL ENDROIT QUI RÉÉCRIT UNE ROUTE : la nouvelle ligne part du point où l'on est,
## l'autre sorte de but est effacée (un lieu OU une porte, jamais les deux), et une cible à moins d'un pixel est
## refusée — une route de zéro pixel n'est pas une route (même invariant que `commencer_vers_porte`).
##
## Rend faux quand il n'y a rien à changer : pas d'équipe, pas de trajet en cours, pas de cible, ou une cible
## qui est l'endroit où l'on se tient déjà. ⚠️ Ce refus n'est PAS une erreur à raconter : cliquer, pendant une
## route, le lieu que l'on vient d'atteindre veut simplement dire « continue ».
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
	# ⭐⭐⭐ ET LA NOUVELLE LIGNE PART DE L'ENDROIT OÙ L'ON EST — pas du lieu qu'on a quitté : c'est ce que
	# `voyage_depart_point` porte, et ce qui fait que le pion aussi repart d'ici (voir get_position_du_trajet).
	equipe.voyage_depart_point = ici
	equipe.voyage_distance_totale = ici.distance_to(cible)
	equipe.voyage_distance_parcourue = 0.0
	return true


## ⭐ AVANCER SUR LA ROUTE : une étape ajoute les pixels que valent ses heures (l'échelle de la région les
## convertit, voir FicheRegion.get_distance). La distance ne dépasse jamais la totale — on n'arrive pas
## plus loin que sa destination. Rend les heures qui restent après l'étape.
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
		return "sur place"
	var total_minutes := int(round(heures * 60.0))
	# Divisions entières voulues : on découpe des heures en journées et en minutes
	@warning_ignore("integer_division")
	var heures_totales := total_minutes / 60
	var minutes := total_minutes % 60
	if heures_totales == 0:
		return "%d min" % minutes
	@warning_ignore("integer_division")
	var jours := heures_totales / 24
	var reste := heures_totales % 24
	if jours > 0:
		return "%d j %d h" % [jours, reste] if reste > 0 else "%d j" % jours
	if minutes > 0:
		return "%d h %02d" % [heures_totales, minutes]
	return "%d h" % heures_totales


## Les événements qui surviennent pendant un trajet de `heures` heures : ⚠️ UN JET PAR CRÉNEAU D'UNE ÉTAPE
## (une étape vaut GameConstants.HEURES_PAR_ETAPE heures — c'est cette constante qui règle la longueur du pas),
## avec la chance par étape inscrite dans la région. Si on lui donne l'horloge,
## chaque heure est jugée À SON MOMENT DU JOUR : la nuit, la chance est multipliée par
## `région.multiplicateur_nuit`. L'horloge n'est pas modifiée — c'est l'appelant qui fait
## avancer le temps (GameState.avancer_le_temps).
##
## ⭐⭐ CHAQUE HEURE CHOISIT SA TABLE ET SA CHANCE (demande de l'auteur, 10 déc. 2026 : « pour les régions mettre
## une table pour les évènements nocturnes (ainsi on peut non seulement avoir une chance différente mais aussi
## une table différente la nuit!) ») :
##   • LA TABLE : celle de la nuit si la région en déclare une (`FicheRegion.get_evenements_du_moment`) ;
##   • LA CHANCE : celle de la nuit si elle est renseignée (absolue), sinon celle du jour × `multiplicateur_nuit`.
## ⚠️ ON NE SORT PLUS SUR UNE TABLE VIDE : une région qui n'a QUE des événements de nuit doit les voir sortir la
## nuit — c'est chaque heure qui juge, et la garde d'autrefois (table du jour vide = plus rien du tout) la
## rendait muette.
static func tirer_evenements(heures: float, region: FicheRegion, temps: TempsJeu = null) -> Array[EvenementVoyage]:
	var venus: Array[EvenementVoyage] = []
	if region == null or heures <= 0.0:
		return venus
	# ⚠️⚠️ UN JET PAR CRÉNEAU, PAS PAR HEURE (correction du 16 déc. 2026, bug vu par l'auteur : « deux
	# évènements qui se sont déclenchés simultanément sur la même étape »). Le compte se faisait en heures
	# (`ceil(heures)`) : une étape de 4 h jugeait donc QUATRE fois, et deux dés pouvaient sortir — c'est la
	# simultanéité que l'auteur a vue. Sa règle : « un évènement toutes les HEURES_PAR_ETAPE maximum », la
	# constante qui règle AUSSI la longueur d'une étape (`worldmap.gd` passe minf(HEURES_PAR_ETAPE, restant)).
	var nb_jets := maxi(1, int(round(heures / GameConstants.HEURES_PAR_ETAPE)))
	for i in range(nb_jets):
		var la_nuit := false
		if temps != null:
			# ⚠️ Le décalage se compte en HEURES, comme le créneau qu'il désigne : c'est à l'heure où l'on
			# entre dans ce créneau-là qu'on juge, pas à i heures du départ.
			la_nuit = temps.dupliquer_decale(float(i) * GameConstants.HEURES_PAR_ETAPE).est_nuit()
		var table := region.get_evenements_du_moment(la_nuit)
		if table.is_empty():
			continue
		var chance := float(region.chance_evenement_par_heure)
		if la_nuit:
			# ⚠️ 0 = « non renseignée » (le défaut du champ) : c'est alors le multiplicateur d'origine qui
			# parle, et rien ne change pour les régions qui ne règlent pas de chance de nuit.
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
## rencontres, en somme). Même logique que TableDonjon.tirer_rencontre().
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


## ⭐ QUI RAMASSE UNE TROUVAILLE : un membre VIVANT de la troupe, au hasard — demande de l'auteur :
## « quand un évènement offre une trouvaille on la range dans l'inventaire d'un des personnages de
## l'équipe active au hasard (et on change le texte par Guerrier1 trouve : nom de l'objet) ».
##
## Même tirage que `get_cibles` pour « un seul au hasard ». Rend null quand personne ne peut la prendre
## (plus personne debout, ou pas d'équipe) : c'est alors la bourse de la guilde qui la reçoit, et c'est
## l'APPELANT qui le décide — la règle du placement ne vit pas ici.
static func get_trouveur(membres: Array[FicheEntite]) -> FicheEntite:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return null
	return vivants[DiceUtils.get_value("1d%d" % vivants.size()) - 1]


## L'OBJET QU'UNE MÉSAVENTURE EMPORTE — ⭐⭐⭐ LES CONDITIONS SONT CELLES DE L'AUTEUR : « il faut que ce
## soit un objet du groupe qui observe ces conditions : non équipé, dans l'inventaire d'un des personnages
## du groupe qui subit l'évènement (et pas la bourse de l'équipe qui elle représente le stockage en ville)
## et un objet qui ne soit pas non-droppable (objet de quête) ».
##
## ⚠️ LA BOURSE DE LA GUILDE EST HORS JEU : elle vit EN VILLE (c'est le stockage), et un voleur de grand
## chemin ne fouille pas un coffre qu'on n'a pas avec soi. C'est un changement de règle : l'ancien code
## fouillait `GameState.inventaire_guilde` et exigeait en plus un objet « vendable », ce que l'auteur ne
## demande pas — un filou emporte aussi bien la potion que la dague.
## ⚠️ UN OBJET DE QUÊTE NE SE PERD PAS : `droppable = false` est la définition même d'un objet qu'on ne
## peut pas lâcher (14 dans le catalogue au 6 déc. 2026 : l'Œil de Vecna, la Main de Vecna…).
##
## Rend { "membre": FicheEntite, "objet": FicheItem } — l'appelant a besoin de savoir QUI perd pour le
## dire, comme la trouvaille nomme celui qui trouve. Un dictionnaire VIDE si personne ne porte rien qui
## puisse se perdre : l'appelant n'a alors aucune perte à raconter.
static func tirer_objet_a_perdre(membres: Array[FicheEntite]) -> Dictionary:
	var candidats: Array[Dictionary] = []
	for membre in membres:
		if membre == null or not membre.est_vivant():
			continue
		for objet in membre.inventaire:
			if objet == null or not objet.droppable:
				continue
			# ⚠️ Ce qu'un membre PORTE ne se perd pas : c'est la première condition de l'auteur.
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
##   objets      : Array[FicheItem]— des COPIES des objets trouvés, à ranger (voir Voyage.get_trouveur :
##                   c'est l'APPELANT qui sait dans quel sac, et qui écrit donc la ligne du journal)
##   perte_objet : bool            — vrai si un objet a VRAIMENT été perdu. ⚠️ Le moteur l'a DÉJÀ RETIRÉ
##                   du sac d'un membre, et la ligne du journal le nomme : l'appelant n'a rien à faire
##                   (voir tirer_objet_a_perdre pour les conditions)
##   rencontre   : TableDonjon     — non nul si l'événement débouche sur un combat
##   statut_du_combat : String     — l'état à poser À L'ENTRÉE EN COMBAT, vide s'il n'y en a pas (voir la
##                                   règle expliquée plus bas : la blessure d'une embuscade appartient à la
##                                   bagarre, jamais à la route)
static func appliquer_evenement(evenement: EvenementVoyage, membres: Array[FicheEntite]) -> Dictionary:
	var logs: Array[String] = []
	var objets: Array[FicheItem] = []
	var resultat := {
		"logs": logs,
		"or": 0,
		"objets": objets,
		"perte_objet": false,
		"rencontre": null,
		"statut_du_combat": "",
		# ⭐ L'EMBUSCADE QUE CET ÉVÉNEMENT AUTORISE (voir EvenementVoyage.surprise_possible) : elle voyage
		# avec le combat, comme le statut qu'il pose — c'est l'écran de carte qui la transmettra.
		"surprise_possible": true,
	}
	if evenement == null:
		return resultat

	if not evenement.nom.is_empty():
		logs.append(evenement.nom)
	if not evenement.texte.is_empty():
		logs.append(evenement.texte)

	for effet in evenement.effets:
		if effet == null:
			continue
		for cible in get_cibles(evenement, membres):
			# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE L'EFFET (12 janv. 2027) : un événement dont un effet vise un type précis
			# ne le fait subir qu'à ce type, dégâts compris.
			if not effet.s_applique_a_l_entite(cible):
				continue
			var lignes := PackedStringArray()
			if effet.type == GameConstants.Effect.DAMAGE:
				# Hors combat, le moteur refuse les dégâts (personne à frapper) : une
				# mésaventure de route frappe donc directement les points de vie — mais en
				# passant par la mitigation, comme tout le reste : une pluie glaciale ne
				# mord pas un personnage protégé du froid, et qui absorbe s'en nourrit.
				var montant := maxi(0, DiceUtils.get_value(effet.formule))
				# ⭐⭐ LA CATÉGORIE DE L'ÉVÉNEMENT DESCEND AVEC SES DÉGÂTS (7 janv. 2027) : une mésaventure de route
				# peut se prononcer — un maléfice d'un dieu n'est pas une pluie ordinaire — et elle traverse alors
				# une protection inférieure (voir GameConstants.rarete_perce). Le défaut ne se prononce pas.
				var defenses := ReglesCombat.mitiger(
					montant, effet.type_degats, cible, effet.categorie_de_la_source())
				if defenses.degats > 0:
					cible.subir_degats(defenses.degats)
					lignes.append("%s subit %d dégâts (%s)" % [cible.nom, defenses.degats, effet.formule])
				if defenses.soins > 0:
					cible.rendre_pv(defenses.soins)
					lignes.append("%s absorbe %d PV (%s)" % [cible.nom, defenses.soins, effet.formule])
			else:
				lignes.append(cible.appliquer_effet_hors_combat(effet, evenement.nom))
			for ligne in lignes:
				if not ligne.is_empty():
					logs.append("  " + ligne)

	# ⭐⭐⭐ L'ÉTAT D'UN ÉVÉNEMENT QUI ANNONCE UN COMBAT ATTEND L'ENTRÉE EN COMBAT. Défaut signalé par
	# l'auteur : « mes personnages se retrouvent tous avec des dégâts continus appliqués avant même le
	# début du combat ». La blessure d'une embuscade appartient à la BAGARRE : le groupe ne doit pas se
	# promener sur la route avec un « Dégâts continus » qui court alors que personne n'a encore frappé —
	# et, si le combat n'a pas lieu (une table vide), aucun état ne reste derrière lui.
	# ⚠️ C'est l'APPELANT qui le pose au bon moment (voir l'écran de carte, `_lancer_combat`) : le moteur
	# le lui rend, il ne le garde pas pour lui.
	# Un événement SANS combat (une pluie battante qui affaiblit, des guêpes) pose le sien tout de suite :
	# là, c'est le voyage lui-même qui est l'événement.
	if not evenement.statut_inflige.is_empty():
		if evenement.rencontre != null:
			resultat["statut_du_combat"] = evenement.statut_inflige
		else:
			for cible in get_cibles(evenement, membres):
				# ⭐ L'ÉVÉNEMENT PRÊTE SA FORCE À L'ÉTAT (voir EvenementVoyage.niveau_effet) : une
				# nuée plus nombreuse empoisonne plus fort, sans second état au catalogue.
				for phrase in cible.appliquer_statut(
						evenement.statut_inflige, -1, "", null, false, evenement.niveau_effet, true):
					logs.append("  " + phrase)

	if not evenement.or_gain.is_empty():
		var gain := maxi(0, DiceUtils.get_value(evenement.or_gain))
		if gain > 0:
			resultat["or"] += gain
			logs.append("  Vous ramassez %d po." % gain)
	if not evenement.or_perte.is_empty():
		var perte := maxi(0, DiceUtils.get_value(evenement.or_perte))
		if perte > 0:
			resultat["or"] -= perte
			logs.append("  Vous perdez %d po." % perte)

	# ⭐⭐ LES OBJETS NE SONT PAS NOMMÉS ICI : c'est l'appelant qui les range, et lui seul sait DANS QUEL
	# SAC (voir `get_trouveur`) — c'est donc lui qui écrit la ligne, en nommant celui qui trouve.
	for modele in evenement.objet_gagne:
		if modele == null:
			continue
		objets.append(modele.creer_copie())

	# ⭐⭐⭐ LA PERTE D'UN OBJET SE JOUE ICI, SUR LES MEMBRES : le moteur choisit la victime et l'objet
	# (voir tirer_objet_a_perdre : un objet du sac, non équipé, qu'on peut lâcher), le retire, et NOMME
	# celui qui perd — il a les fiches sous la main, donc il peut le dire.
	# ⚠️ C'est la différence avec la trouvaille : là-bas c'est l'APPELANT qui écrit la ligne, parce que
	# lui seul sait dans quel sac ranger l'objet trouvé. Ici la victime est tirée DANS `membres`.
	if evenement.perte_objet:
		var prise := tirer_objet_a_perdre(get_cibles(evenement, membres))
		if prise.is_empty():
			logs.append("  Personne ne porte rien qui puisse se perdre.")
		else:
			var victime: FicheEntite = prise["membre"]
			var objet: FicheItem = prise["objet"]
			victime.retirer_item(objet)
			resultat["perte_objet"] = true
			logs.append("  %s perd : %s." % [victime.nom, objet.get_nom_affiche()])
	resultat["rencontre"] = evenement.rencontre
	# ⭐⭐ L'EMBUSCADE SE DÉCIDE SUR L'ÉVÉNEMENT, PAS SUR LE TIRAGE : un événement qui ne surprend pas son
	# monde le dit une fois, ici, et le combat suit (voir GameState.lancer_combat).
	resultat["surprise_possible"] = evenement.surprise_possible
	return resultat


## ==============================================================================
## LA ROUTE CALME : LES ÉVÉNEMENTS AUTOMATIQUES
## ==============================================================================

## ⭐⭐ LE POIDS PAR DÉFAUT D'UNE LIGNE DE ROUTE CALME : une ligne qui n'en déclare pas vaut 10. C'est la valeur
## que portent les neuf lignes de la table de l'auteur, donc le tirage se comporte comme avant tant qu'il ne
## touche à rien — et c'est une donnée MUETTE qui ne change rien, comme partout ailleurs.
const POIDS_PAR_DEFAUT_ROUTE_CALME := 10


## La clé tirée dans une table d'événements, selon son `poids` : plus le poids est haut, plus la ligne sort
## souvent. ⚠️ UN POIDS NUL RETIRE LA LIGNE DES TIRAGES sans la supprimer — c'est ainsi qu'on garde une ligne
## en réserve (voir EvenementVoyage.poids) — et une table dont AUCUNE ligne ne pèse rend "" : l'appelant ne
## raconte alors rien, plutôt qu'un tirage qui ne respecterait plus la table.
static func tirer_une_cle(table: Dictionary) -> String:
	var total := 0
	for cle in table.keys():
		total += _poids_de(table[cle])
	if total <= 0:
		return ""
	var tirage := DiceUtils.get_value("1d%d" % total)
	var cumul := 0
	for cle in table.keys():
		cumul += _poids_de(table[cle])
		if tirage <= cumul:
			return str(cle)
	return ""


## Le poids d'une ligne : son `poids` déclaré, ou le défaut. ⚠️ Un poids négatif ne retire rien de plus
## qu'un poids nul : il vaut 0.
static func _poids_de(entree: Variant) -> int:
	if not (entree is Dictionary):
		return POIDS_PAR_DEFAUT_ROUTE_CALME
	return maxi(0, int((entree as Dictionary).get("poids", POIDS_PAR_DEFAUT_ROUTE_CALME)))


## ⭐⭐⭐ QUAND UNE ÉTAPE NE DÉCLENCHE RIEN (demande de l'auteur, 7 déc. 2026) : « des évènements "automatiques"
## de voyage quand la route est calme […] quand il ne se passe rien sur une étape (aucun évènement), on tire un
## élément de cette table au hasard auquel on associe une compétence. Le jet réussi on gagne une ressource, le
## jet raté l'évènement reste silencieux (la route est calme...). Un seul jet par étape, on prend le meilleur
## de l'équipe active. »
##
## ⚠️ LA TABLE VIT DANS constants.gd (GameConstants.EVENEMENTS_ROUTE_CALME) : y ajouter une ligne suffit, il
## n'y a rien à coder ici. ⭐⭐ CHAQUE LIGNE PORTE SON `poids` — demande de l'auteur (10 déc. 2026) : « à part
## les évènements de route calme auxquels j'aimerais que tu rajoute un poids stp ». C'est `tirer_une_cle` qui
## tire, et un poids NUL met une ligne en réserve sans la supprimer.
## ⚠️⚠️ UN ÉCHEC EST SILENCIEUX : on ne raconte RIEN d'une tentative ratée — `logs` revient VIDE, et c'est
## l'appelant qui garde sa ligne « La route est calme. ». Une herbe qu'on ne reconnaît pas ne se raconte pas.
## ⚠️ UN SEUL JET, LE MEILLEUR DU GROUPE : le groupe envoie son meilleur sur CHACUNE des compétences de
## l'événement, et c'est le meilleur des deux qui tente — jamais deux jets (voir `_meilleur_sur`).
## ⚠️ Comme tout ce module : rien n'est rangé dans GameState. Les réserves, l'or et les objets REVIENNENT à
## l'appelant, qui seul sait où les mettre (voir le contrat en tête de fichier).
## `table` n'existe que pour ÉPROUVER la loi avec une table à soi (voir test_evenements_de_route) : en jeu on
## ne le passe jamais, et la table de l'auteur est alors la seule source.
##
## Rend un dictionnaire :
##   id, nom, texte : ce qu'on raconte (vides quand rien n'a été tenté)
##   competence     : l'identifiant de la compétence qui a jugé
##   dd             : la difficulté jouée
##   qui            : FicheEntite — celui qui s'y est collé, null si personne n'a pu tenter
##   resultat       : ResultatCompetence — le jet, ou null (le détail est dedans)
##   reussi         : bool — faux = SILENCE (un échec, ou personne pour tenter)
##   ressources     : Dictionary — { clé de RESSOURCES : quantité } à ajouter aux réserves
##   or             : int — l'or gagné, à ajouter à la bourse
##   objets         : Array[FicheItem] — des COPIES, à ranger (voir get_trouveur : c'est l'appelant qui sait
##                    dans quel sac, et qui écrit donc la ligne)
##   logs           : Array[String] — les lignes à montrer, VIDES quand le jet échoue
static func tirer_evenement_de_route_calme(
		membres: Array[FicheEntite],
		regles: ReglesCombat,
		table: Dictionary = GameConstants.EVENEMENTS_ROUTE_CALME) -> Dictionary:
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
	if table.is_empty() or membres.is_empty() or regles == null:
		return retour

	# ⭐⭐ UN TIRAGE PONDÉRÉ (demande de l'auteur, 10 déc. 2026) : c'est le POIDS qui décide, plus le nombre de
	# lignes — ajouter une ligne rare ne change donc plus la fréquence des autres. Le défaut (10) est celui que
	# portent les neuf lignes de sa table : tant qu'il ne touche à rien, le tirage ne bouge pas.
	var id := tirer_une_cle(table)
	if id.is_empty():
		return retour
	var entree: Dictionary = table[id]
	retour["id"] = id
	retour["nom"] = str(entree.get("nom", id))
	retour["texte"] = str(entree.get("texte", ""))
	retour["dd"] = int(entree.get("dd", 0))

	# LE MEILLEUR DU GROUPE SUR CET ÉVÉNEMENT, et la compétence avec laquelle il s'y colle.
	var choix := _meilleur_sur(entree, membres, regles)
	if choix.is_empty():
		return retour
	var qui: FicheEntite = choix["membre"]
	var competence := str(choix["competence"])
	retour["qui"] = qui
	retour["competence"] = competence

	# ⭐⭐⭐ UN SEUL JET POUR L'ÉTAPE : le système de règles juge (score passif + dé), et c'est tout.
	var verdict := regles.resoudre_competence(qui, competence, int(retour["dd"]))
	retour["resultat"] = verdict
	if verdict == null or not verdict.valide or not verdict.reussi:
		# ⚠️ SILENCE : on ne raconte pas une tentative ratée. La route reste calme, un point c'est tout.
		return retour

	retour["reussi"] = true
	var logs: Array[String] = retour["logs"]
	logs.append(str(retour["nom"]))
	if not str(retour["texte"]).is_empty():
		logs.append(str(retour["texte"]))
	logs.append("  %s réussit son test de %s (DD %d) : %s." % [
		qui.nom,
		GameConstants.get_nom_competence(competence),
		int(retour["dd"]),
		verdict.detail if not verdict.detail.is_empty() else "réussi",
	])
	_appliquer_le_gain(entree, retour)
	return retour


## Ce qu'une entrée donne, une fois l'épreuve réussie. Trois formes, lues dans la ligne elle-même — voir la
## table dans constants.gd : « ressource », « objet » (par identifiant, via CatalogueObjets) ou « or ».
## ⚠️ UN OBJET INTROUVABLE SE DIT : une table qui nomme un objet qui n'existe pas doit le signaler, pas
## offrir un silence. C'est la même exigence que partout ailleurs dans le projet.
static func _appliquer_le_gain(entree: Dictionary, retour: Dictionary) -> void:
	appliquer_un_gain(entree.get("gain", {}), retour)


## ⭐⭐⭐ CE QUE « TROUVER QUELQUE CHOSE » VEUT DIRE — ET LE SEUL ENDROIT QUI LE SAIT. Le vocabulaire est
## celui des événements de route (« ressource » avec sa « formule » de dés, « objet », « or »), et il sert
## désormais AUSSI aux points d'intérêt (voir `FicheSite.gain`) : un filon qui rend du matériel parle donc
## exactement comme une cueillette de chemin — jets de dés, noms de ressources et phrases comprises.
## ⚠️ Il REMPLIT le dictionnaire de retour (ressources, or, objets) et y écrit la phrase qui va avec :
## c'est l'écran qui applique ce retour (voir worldmap._appliquer_un_retour), jamais cette règle.
static func appliquer_un_gain(donnee: Variant, retour: Dictionary) -> void:
	# ⭐⭐ UN GAIN, OU PLUSIEURS. Un événement de route en donne UN (« ressource » avec sa « formule », « or »,
	# « objet ») ; un LIEU peut en donner plusieurs d'un coup — une tombe rend des pierres précieuses ET des
	# potions de soin (demande de l'auteur, 7 déc. 2026). On normalise ICI, une fois : les deux formes se
	# comportent pareil au-dehors, et personne d'autre n'a à savoir qu'il y en a deux.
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
			# ⚠️ Le nom de la ressource passe AVANT la quantité : « 1 Trousses de soins » se lit mal, et le
			# libellé long est au pluriel (c'est celui des écrans de détail, voir RESSOURCES).
			logs.append("  %s : +%d." % [GameConstants.get_nom_ressource(cle), quantite])
	elif gain.has("or"):
		var or_gagne := maxi(0, DiceUtils.get_value(str(gain["or"])))
		if or_gagne > 0:
			retour["or"] = int(retour["or"]) + or_gagne
			logs.append("  Vous ramassez %d po." % or_gagne)
	elif gain.has("objet"):
		var designation: Variant = gain["objet"]
		# ⭐⭐⭐ DEUX FAÇONS DE DONNER UN OBJET, ET LES DEUX SONT BONNES (l'auteur s'y est heurté deux fois, le
		# 7 déc. 2026 : d'abord en écrivant un NOM AFFICHÉ, puis en POSANT l'objet) :
		#   • un TEXTE — identifiant exact, chemin de fichier, nom affiché (voir CatalogueObjets.trouver) ;
		#   • l'OBJET LUI-MÊME, que l'inspecteur de Godot accepte de poser dans le dictionnaire d'un gain : le
		#     `.tres` porte alors `ExtResource("…")`, et la valeur n'est plus une chaîne du tout.
		# ⚠️ On ne la CONVERTIT donc jamais en texte : `str()` d'une ressource rend « (chemin):<Resource#…> »,
		# que le catalogue ne peut pas reconnaître — c'est ce que le journal affichait, mot pour mot.
		# ⚠️ Même forme que le vocabulaire des donjons, qui accepte « la ressource ELLE-MÊME, ou un
		# dictionnaire qui la nomme » (voir CaseDonjon.get_placeable) : un seul vocabulaire, une seule façon.
		var modele: FicheItem = null
		if designation is FicheItem:
			modele = designation
		elif designation is Resource:
			# Une ressource d'un autre genre, ou relue sans son script : c'est son CHEMIN qui parle.
			modele = CatalogueObjets.trouver(designation.resource_path)
		else:
			modele = CatalogueObjets.trouver(str(designation))
		if modele == null:
			# ⚠️ Le journal doit pouvoir LIRE ce qui a été refusé : un objet se nomme par son CHEMIN, jamais par
			# le texte que `str()` fabrique pour une ressource.
			var lu: String = designation.resource_path if designation is Resource else str(designation)
			logs.append(
				(
					"  ⚠️ Le catalogue ne connaît pas l'objet « %s » — donnez l'identifiant de son fichier, "
					+ "ou son nom affiché, ou son chemin."
				) % lu
			)
			return
		var quantite := maxi(1, DiceUtils.get_value(str(gain.get("formule", "1"))))
		for _exemplaire in range(quantite):
			objets.append(modele.creer_copie())


## LE MEILLEUR DU GROUPE SUR L'UNE DES COMPÉTENCES DE L'ÉVÉNEMENT, et laquelle : c'est lui qui tente, une
## seule fois. Le score est celui du SYSTÈME (« qui a le meilleur score passif »), donc stable — même règle
## que Fouille.get_meilleur_pour, mais ici sur PLUSIEURS compétences, pour qu'un événement « survie ou
## médecine » envoie vraiment le meilleur des deux.
## Rend un dictionnaire vide quand personne ne peut tenter (plus personne debout).
static func _meilleur_sur(
		entree: Dictionary,
		membres: Array[FicheEntite],
		regles: ReglesCombat) -> Dictionary:
	var competences: Array = entree.get("competences", [] as Array)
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
