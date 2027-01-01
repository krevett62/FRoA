extends Node

## ⭐⭐⭐ UNE ÉTAPE = AU PLUS UN ÉVÉNEMENT (bug signalé par l'auteur, 16 déc. 2026 : « en voyage sur la carte de
## la région j'ai deux évènements qui se sont déclenchés simultanément sur la même étape » — et sa règle :
## « on est censé tirer un évènement seulement par étape (si on règle cette constante sur 2 ça fait un
## évènement possible toutes les 2h, mais là il est réglé à 4 on ne doit avoir qu'un évènement toutes les 4h
## maximum) »).
##
## ⚠️⚠️ LA CAUSE ÉTAIT DANS `Voyage.tirer_evenements` : il comptait les JETS EN HEURES (`ceil(heures)`), donc
## une étape de 4 h jugeait QUATRE fois — et deux dés peuvent sortir. Le nombre de jets est le nombre de
## CRÉNEAUX (`heures / GameConstants.HEURES_PAR_CRENEAU`), ce qui vaut 1 pour l'étape que `worldmap.gd`
## demande (il passe `minf(HEURES_PAR_CRENEAU, restant)`).
##
## ⚠️⚠️ LA CONSTANTE EST LUE, JAMAIS RECOPIÉE : l'auteur la règle entre deux essais. Et ⭐ l'essai MONTE ses
## propres objets (une région et son événement) : il ne lit aucun .tres de l'auteur.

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


## Une région qui déclenche À COUP SÛR (chance de 100 par heure) et qui n'a qu'un seul événement tirable : le
## nombre d'événements venus est donc exactement le nombre de jets.
func _region_qui_declenche_toujours() -> FicheRegion:
	var region := FicheRegion.new()
	region.chance_evenement_par_heure = 100.0
	var evenement := EvenementVoyage.new()
	evenement.id = "essai_a_coup_sur"
	var liste: Array[EvenementVoyage] = [evenement]
	region.evenements = liste
	return region


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE CŒUR DU BUG : une étape de HEURES_PAR_CRENEAU heures ne juge QU'UNE fois. C'est ce que l'auteur a
## demandé, et c'est ce que le jeu ne faisait pas (quatre jets pour quatre heures).
func test_une_etape_ne_rend_qu_un_evenement() -> void:
	_debut("une étape ne rend qu'un événement")
	var region := _region_qui_declenche_toujours()
	var venus := Voyage.tirer_evenements(GameConstants.HEURES_PAR_CRENEAU, region)
	_egal(venus.size(), 1,
		"une étape de %s h juge une seule fois" % str(GameConstants.HEURES_PAR_CRENEAU))
	_fin("une étape ne rend qu'un événement")


## ⭐⭐ LA CONSTANTE RESTE LA MESURE : deux étapes valent deux jets, quelle que soit la longueur qu'il lui donne.
func test_chaque_creneau_juge_une_fois() -> void:
	_debut("chaque créneau juge une fois")
	var region := _region_qui_declenche_toujours()
	var deux_etapes := GameConstants.HEURES_PAR_CRENEAU * 2.0
	var venus := Voyage.tirer_evenements(deux_etapes, region)
	_egal(venus.size(), 2, "deux créneaux de %s h jugent deux fois" % str(GameConstants.HEURES_PAR_CRENEAU))
	_fin("chaque créneau juge une fois")


## ⚠️ Une étape plus courte (la dernière d'un trajet) juge quand même une fois ; et un trajet de zéro heure,
## pas du tout : c'est l'autre bout de la borne.
func test_une_etape_courte_juge_quand_meme() -> void:
	_debut("une étape courte juge quand même")
	var region := _region_qui_declenche_toujours()
	var courte := Voyage.tirer_evenements(GameConstants.HEURES_PAR_CRENEAU / 2.0, region)
	_egal(courte.size(), 1, "une demi-étape juge une fois")
	var nulle := Voyage.tirer_evenements(0.0, region)
	_egal(nulle.size(), 0, "un trajet de zéro heure ne juge pas")
	_fin("une étape courte juge quand même")
