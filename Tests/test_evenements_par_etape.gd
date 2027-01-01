extends Node

## ⭐⭐⭐ UNE ÉTAPE = AU PLUS UN ÉVÉNEMENT (bug signalé par l'auteur, 16 déc. 2026 : « en voyage sur la carte de
## la région j'ai deux évènements qui se sont déclenchés simultanément sur la même étape » — et sa règle :
## « on est censé tirer un évènement seulement par étape (si on règle cette constante sur 2 ça fait un
## évènement possible toutes les 2h, mais là il est réglé à 4 on ne doit avoir qu'un évènement toutes les 4h
## maximum) »).
##
## ⚠️⚠️ LA CAUSE ÉTAIT DANS `Voyage.tirer_evenements` : il comptait les JETS EN HEURES (`ceil(heures)`), donc
## une étape de 4 h jugeait QUATRE fois — et deux dés peuvent sortir. Le nombre de jets est le nombre de
## CRÉNEAUX.
##
## ⭐⭐⭐ DEPUIS LE 8 JAN. 2027 (demande de l'auteur), LA CADENCE D'UN CRÉNEAU EST UNE DONNÉE DE LA RÉGION, plus
## une constante du jeu : `FicheRegion.heures_entre_evenements` le jour, `heures_entre_evenements_nuit` la nuit
## (`FicheRegion.get_heures_par_creneau(la_nuit)`). `GameConstants.HEURES_PAR_CRENEAU` n'est plus que le DÉFAUT
## de la fiche. Les essais LISENT donc la cadence sur la région qu'ils se montent — ils ne recopient ni 4 h ni
## la constante. Et ⭐ l'essai MONTE ses propres objets (une région et son événement) : il ne lit aucun .tres de
## l'auteur.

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


## Une région qui déclenche À COUP SÛR (chance de 100 par heure, de JOUR comme de NUIT : la chance de nuit est
## une donnée à part, absolue, depuis le 8 jan. 2027 — ne régler que celle du jour rendait ce montage flaky la
## nuit) et qui n'a qu'un seul événement tirable : le nombre d'événements venus est donc exactement le nombre de
## jets.
func _region_qui_declenche_toujours() -> FicheRegion:
	var region := FicheRegion.new()
	region.chance_evenement_par_heure = 100
	region.chance_evenement_par_heure_nuit = 100
	var evenement := EvenementVoyage.new()
	evenement.id = "essai_a_coup_sur"
	var liste: Array[EvenementVoyage] = [evenement]
	region.evenements = liste
	return region


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE CŒUR DU BUG : une étape de la cadence de la région ne juge QU'UNE fois. C'est ce que l'auteur a
## demandé, et c'est ce que le jeu ne faisait pas (quatre jets pour quatre heures).
func test_une_etape_ne_rend_qu_un_evenement() -> void:
	_debut("une étape ne rend qu'un événement")
	var region := _region_qui_declenche_toujours()
	var cadence := region.get_heures_par_creneau(false)
	var venus := Voyage.tirer_evenements(cadence, region)
	_egal(venus.size(), 1, "une étape de %s h juge une seule fois" % str(cadence))
	_fin("une étape ne rend qu'un événement")


## ⭐⭐ LA CADENCE EST LA MESURE : deux créneaux valent deux jets, quelle que soit la longueur qu'elle donne.
func test_chaque_creneau_juge_une_fois() -> void:
	_debut("chaque créneau juge une fois")
	var region := _region_qui_declenche_toujours()
	var cadence := region.get_heures_par_creneau(false)
	var venus := Voyage.tirer_evenements(cadence * 2.0, region)
	_egal(venus.size(), 2, "deux créneaux de %s h jugent deux fois" % str(cadence))
	_fin("chaque créneau juge une fois")


## ⚠️ Une étape plus courte (la dernière d'un trajet) juge quand même une fois ; et un trajet de zéro heure,
## pas du tout : c'est l'autre bout de la borne.
func test_une_etape_courte_juge_quand_meme() -> void:
	_debut("une étape courte juge quand même")
	var region := _region_qui_declenche_toujours()
	var cadence := region.get_heures_par_creneau(false)
	var courte := Voyage.tirer_evenements(cadence / 2.0, region)
	_egal(courte.size(), 1, "une demi-étape juge une fois")
	var nulle := Voyage.tirer_evenements(0.0, region)
	_egal(nulle.size(), 0, "un trajet de zéro heure ne juge pas")
	_fin("une étape courte juge quand même")


## ⭐⭐⭐ LA CADENCE SE RÈGLE SUR LA RÉGION : en la divisant par deux, la même durée juge deux fois plus.
func test_la_cadence_se_regle_sur_la_region() -> void:
	_debut("la cadence se règle sur la région")
	var region := _region_qui_declenche_toujours()
	var cadence := region.get_heures_par_creneau(false)
	region.heures_entre_evenements = cadence / 2.0
	_egal(region.get_heures_par_creneau(false), cadence / 2.0,
		"La cadence du jour est celle que la région annonce")
	_egal(Voyage.tirer_evenements(cadence, region).size(), 2,
		"Cadence deux fois plus courte : la même durée juge deux fois")
	# Un réglage nul ou négatif rend la main au défaut du jeu (la constante), sans jamais diviser par zéro.
	region.heures_entre_evenements = 0.0
	_egal(region.get_heures_par_creneau(false), GameConstants.HEURES_PAR_CRENEAU,
		"Cadence à 0 : le défaut du jeu s'applique")
	_fin("la cadence se règle sur la région")


## ⭐⭐⭐ LA NUIT A SA PROPRE CADENCE (nombre d'heures avant chaque tirage, pas un pourcentage) : plus courte,
## elle fait juger plus souvent la même fenêtre de nuit ; à 0, elle suit le jour.
func test_la_cadence_de_nuit_est_reglable() -> void:
	_debut("la cadence de nuit est réglable")
	var region := _region_qui_declenche_toujours()
	var cadence := region.get_heures_par_creneau(false)
	region.heures_entre_evenements_nuit = cadence / 4.0
	_egal(region.get_heures_par_creneau(true), cadence / 4.0,
		"La cadence de nuit est celle que la région annonce")
	_egal(region.get_heures_par_creneau(false), cadence,
		"…et la journée garde la sienne")
	# Une fenêtre qui tient dans la nuit (23 h → 6 h au plus) : la nuit juge à SA cadence.
	var duree := minf(cadence, 6.0)
	var jets := Voyage.tirer_evenements(duree, region, TempsJeu.new(1, 23.0)).size()
	var attendus := int(ceil(duree / (cadence / 4.0)))
	_verifier(jets >= 1, "La nuit juge au moins une fois sur la fenêtre")
	_verifier(jets <= attendus,
		"Elle ne juge pas plus qu'un jet par créneau de nuit (%d sur %d au plus)" % [jets, attendus])
	# Cadence de nuit à 0 : la nuit suit la cadence du jour.
	region.heures_entre_evenements_nuit = 0.0
	_egal(region.get_heures_par_creneau(true), cadence, "Cadence de nuit à 0 : la nuit suit le jour")
	_fin("la cadence de nuit est réglable")
