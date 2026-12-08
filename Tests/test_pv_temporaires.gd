extends Node

## LES PV TEMPORAIRES : des points EMPRUNTÉS.
##
## La règle, telle qu'elle a été posée :
##   • une capacité — un sort, une potion — en DONNE, et les PV courants peuvent alors DÉPASSER le
##     maximum (`EffectTarget.PV_TEMPORAIRES` porté par un effet de SOIN) ;
##   • ils sont les DERNIERS de la réserve, donc les PREMIERS que les dégâts retirent ;
##   • au bout de leur durée ils sont REPRIS — et comme ils n'étaient que prêtés, l'échéance peut
##     TUER : à 12 PV avec un emprunt de 15 en cours, 12 − 15 laisse la fiche à zéro.
##
## ⚠️ C'EST UN EMPRUNT, PAS UN COMPTOIR À PART : la fiche n'a qu'un nombre de PV. « Prêter » des
## points, c'est les ajouter à ce nombre ; les reprendre, c'est les en retirer — d'où la mort
## possible. Un compteur séparé ne pourrait jamais tuer personne, et ce n'est pas la règle voulue.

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


## Une fiche qui a des PV et un maximum, rien de plus : les emprunts ne dépendent d'aucun catalogue.
func _combattant(nom: String, pv_max: int, pv_actuels: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv_max
	fiche.pv_actuels = pv_actuels
	return fiche


## L'EFFET QU'ÉCRIRAIT UN SORT DE PRÊT (« False Life », une potion de vigueur) : un SOIN dont la
## cible est PV_TEMPORAIRES — la valeur, les dés et la durée d'un soin servent donc tels quels.
func _effet_emprunt(formule: String, tours: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.PV_TEMPORAIRES
	effet.formule = formule
	effet.duree_tours = tours
	return effet


func _effet_soin(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet


## ==============================================================================
## 1. LA RÈGLE : LE PRÊT DÉPASSE LE MAXIMUM
## ==============================================================================

func test_l_emprunt_depasse_le_maximum() -> void:
	_debut("Des PV temporaires peuvent porter la réserve AU-DESSUS du maximum")

	var perso := _combattant("Alys", 20, 12)
	_egal(perso.get_pv_temporaires(), 0, "Aucun emprunt au départ")

	var phrase := perso.ajouter_pv_temporaires(15, "False Life", 3)
	_egal(perso.pv_actuels, 27, "12 + 15 : la réserve DÉPASSE le maximum, et c'est voulu")
	_egal(perso.get_pv_temporaires(), 15, "…et l'emprunt est inscrit, avec son montant")
	_verifier(perso.est_vivant(), "Un emprunt ne tue pas celui qui le reçoit")
	_verifier(phrase.contains("15 PV temporaires"), "Le journal dit ce qui a été prêté")
	_verifier(phrase.contains("3 tours"), "…et pour combien de temps")
	_egal(perso.pv_temporaires.size(), 1, "Une seule entrée pour un seul prêt")

	# Le nom de la cible d'effet : c'est ce que lisent les résumés et les info-bulles.
	_egal(
		GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.PV_TEMPORAIRES), "PV temporaires",
		"La cible d'effet se nomme"
	)
	# ⭐ ET L'ÉNUMÉRÉ EST PROLONGÉ, JAMAIS REBRANCHÉ : les .tres et les parties sauvegardent cet
	# index, donc PV_TEMPORAIRES doit garder le sien À JAMAIS — une entrée neuve se met à la FIN,
	# quelle que soit sa place dans la liste (c'est ce qui en fait une entrée d'énuméré stable).
	_egal(
		GameConstants.EffectTarget.PV_TEMPORAIRES, 48,
		"PV_TEMPORAIRES garde son index d'origine (48) : l'énuméré se prolonge, il ne se rebranche pas"
	)

	_fin("Des PV temporaires peuvent porter la réserve AU-DESSUS du maximum")


func test_les_degats_retirent_l_emprunt_d_abord() -> void:
	_debut("Les dégâts mangent d'abord les points empruntés, puis les vrais")

	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 3)
	_egal(perso.pv_actuels, 27, "La réserve en cours vaut 27")

	# 15 dégâts : l'emprunt y passe EN ENTIER, les PV réels n'ont pas bougé.
	perso.subir_degats(15)
	_egal(perso.pv_actuels, 12, "L'emprunt a encaissé les 15 premiers points")
	_verifier(perso.est_vivant(), "…et le combattant tient toujours debout")

	# Au-delà, c'est la réserve réelle qui paie.
	perso.subir_degats(5)
	_egal(perso.pv_actuels, 7, "Les coups suivants entament les vrais PV")

	_fin("Les dégâts mangent d'abord les points empruntés, puis les vrais")


## ==============================================================================
## 2. L'ÉCHÉANCE : LES POINTS SONT REPRIS
## ==============================================================================

func test_l_echeance_reprend_les_points() -> void:
	_debut("Au bout de sa durée, l'emprunt est REPRIS — une seule fois")

	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 2)
	_egal(perso.pv_actuels, 27, "La réserve a reçu les 15 points")

	var premier := perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 27, "Au premier tour, l'emprunt court encore")
	_egal(perso.get_pv_temporaires(), 15, "…il est toujours inscrit")
	_verifier(not "\n".join(premier).contains("rend 15"), "…et rien n'est repris")

	var second := perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 12, "Au deuxième tour, l'échéance reprend les 15 points")
	_egal(perso.get_pv_temporaires(), 0, "L'emprunt est soldé")
	_verifier("\n".join(second).contains("rend 15 PV temporaires"), "Le journal le dit")
	_verifier(perso.est_vivant(), "12 PV : le combattant est toujours là")

	# ⚠️ On ne paie pas deux fois.
	var troisieme := perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 12, "Un tour de plus ne retire rien : l'emprunt est soldé")
	_verifier(not "\n".join(troisieme).contains("PV temporaires"), "…et le journal se tait")

	_fin("Au bout de sa durée, l'emprunt est REPRIS — une seule fois")


func test_l_echeance_peut_tuer() -> void:
	_debut("Perdre des points empruntés peut TUER : 12 PV, un emprunt de 15")

	# C'est l'exemple qui a posé la règle : on emprunte 15, on encaisse 15 (l'emprunt y passe), et
	# l'échéance reprend pourtant les 15 — il ne reste rien.
	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 1)
	perso.subir_degats(15)
	_egal(perso.pv_actuels, 12, "L'emprunt a encaissé le coup")

	var logs := perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 0, "L'échéance ramène la fiche à zéro")
	_verifier(not perso.est_vivant(), "…et le combattant tombe : les points n'étaient que prêtés")
	_verifier("\n".join(logs).contains("succombe"), "Le journal dit pourquoi")

	_fin("Perdre des points empruntés peut TUER : 12 PV, un emprunt de 15")


func test_deux_emprunts_rendent_chacun_le_sien() -> void:
	_debut("Deux emprunts en cours rendent chacun SON montant, à SON heure")

	var perso := _combattant("Alys", 20, 20)
	perso.ajouter_pv_temporaires(10, "Bouclier", 1)
	perso.ajouter_pv_temporaires(5, "Potion", 3)
	_egal(perso.pv_actuels, 35, "Les deux prêts se cumulent")
	_egal(perso.get_pv_temporaires(), 15, "…et le total emprunté est leur somme")

	perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 25, "Seul le premier est arrivé à échéance")
	_egal(perso.get_pv_temporaires(), 5, "Le second court toujours")

	perso.traiter_debut_tour()
	perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 20, "Trois tours plus tard, il ne reste que les vrais PV")
	_egal(perso.get_pv_temporaires(), 0, "Aucun emprunt en cours")

	_fin("Deux emprunts en cours rendent chacun SON montant, à SON heure")


func test_un_emprunt_sans_duree_est_permanent() -> void:
	_debut("Un emprunt sans durée ne se rembourse jamais")

	var perso := _combattant("Alys", 20, 10)
	perso.ajouter_pv_temporaires(8, "Don permanent", 0)
	_egal(perso.get_pv_temporaires(), 8, "Le prêt est inscrit")

	for _tour in 10:
		perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 18, "Dix tours ne l'entament pas : sa durée est PERMANENT")
	_egal(perso.get_pv_temporaires(), 8, "…il est toujours là")

	_fin("Un emprunt sans durée ne se rembourse jamais")


## ==============================================================================
## 3. LE SOIN ET LE REPOS (deux voisins qu'il ne fallait pas casser)
## ==============================================================================

func test_un_soin_ne_retire_jamais_rien() -> void:
	_debut("Au-dessus du maximum, un soin ne rend RIEN — il ne retire surtout pas")

	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 5)
	_egal(perso.pv_actuels, 27, "La réserve est au-dessus du maximum")

	# ⭐ Sans le garde-fou, « le maximum moins la réserve » devenait un rendu NÉGATIF : un soin
	# retirait des PV à qui en avait trop.
	_egal(perso.rendre_pv(8), 0, "Un soin ne rend rien quand on est au-dessus du maximum")
	_egal(perso.pv_actuels, 27, "…et n'enlève rien non plus")

	var bas := _combattant("Blessé", 20, 5)
	_egal(bas.rendre_pv(8), 8, "Sous le maximum, il rend bien ce qu'il peut")
	_egal(bas.pv_actuels, 13, "…et la réserve monte d'autant")

	# La version du CAMP dit la même chose, sans toucher à l'emprunt.
	var phrase := perso.appliquer_effet_hors_combat(_effet_soin("1d6"), "Soin léger")
	_verifier(phrase.contains("déjà tous ses PV"), "Au camp aussi, on ne soigne pas au-dessus du maximum")
	_egal(perso.pv_actuels, 27, "…et l'emprunt reste intact")
	_egal(perso.get_pv_temporaires(), 15, "…avec son montant")

	_fin("Au-dessus du maximum, un soin ne rend RIEN — il ne retire surtout pas")


func test_le_repos_rembourse_les_emprunts() -> void:
	_debut("Une nuit rembourse les emprunts : on ne dort pas sur des points prêtés")

	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 5)
	_egal(perso.pv_actuels, 27, "On se couche avec 27 PV")

	var logs := perso.se_reposer_selon(QualiteRepos.camp())
	_egal(perso.get_pv_temporaires(), 0, "Le repos solde l'emprunt")
	_verifier(perso.pv_actuels <= perso.get_pv_max_totale(),
		"…et la réserve redescend sous son maximum (%d/%d)" % [perso.pv_actuels, perso.get_pv_max_totale()])
	_verifier(perso.pv_actuels >= 12, "Le repos rend ensuite ce qu'il doit rendre (%d)" % perso.pv_actuels)
	_verifier("\n".join(logs).contains("rend 15 PV temporaires"), "Le journal le dit")

	_fin("Une nuit rembourse les emprunts : on ne dort pas sur des points prêtés")


func test_le_camp_peut_preter() -> void:
	_debut("Un sort de camp peut prêter des PV — et il tient ce que sa durée annonce")

	var perso := _combattant("Alys", 20, 10)
	var long := _effet_emprunt("10", 3)
	long.duree_type = GameConstants.EffectDuration.HOURS
	var phrase := perso.appliquer_effet_hors_combat(long, "Faux Life")
	_egal(perso.pv_actuels, 20, "Les 10 points prêtés portent la réserve à 20")
	_egal(perso.get_pv_temporaires(), 10, "L'emprunt est inscrit")
	_verifier(phrase.contains("10 PV temporaires"), "Le camp le dit aussi")

	# ⚠️ Un emprunt à durée LONGUE (des heures) tient la SORTIE ENTIÈRE, comme les renforts de camp :
	# le décompte au tour n'existe pas hors des combats (voir DUREE_LONGUE_HORS_COMBAT).
	_egal(
		int(perso.pv_temporaires[0].get("tours", 0)), FicheEntite.DUREE_LONGUE_HORS_COMBAT,
		"Un emprunt à durée longue couvre la sortie"
	)

	# …et un emprunt de camp à durée COURTE garde la sienne : c'est la donnée qui décide.
	var court := _combattant("Blessé", 20, 10)
	court.appliquer_effet_hors_combat(_effet_emprunt("10", 3), "Bouclier bref")
	_egal(int(court.pv_temporaires[0].get("tours", 0)), 3, "Un emprunt à durée courte garde ses 3 tours")

	_fin("Un sort de camp peut prêter des PV — et il tient ce que sa durée annonce")


## ==============================================================================
## 4. LA SAUVEGARDE (un emprunt en cours doit survivre à la partie qu'on range)
## ==============================================================================

func test_l_emprunt_part_dans_la_sauvegarde() -> void:
	_debut("Un emprunt en cours survit à un aller-retour sur disque")

	var perso := _combattant("Alys", 20, 12)
	perso.ajouter_pv_temporaires(15, "False Life", 4)

	var chemin := "user://fiche_pv_temporaires_test.tres"
	_egal(ResourceSaver.save(perso, chemin), OK, "La fiche s'écrit sur le disque")

	var relue: FicheEntite = load(chemin)
	_verifier(relue != null, "La fiche se relit")
	if relue != null:
		_egal(relue.pv_actuels, 27, "Les PV en cours (emprunt compris) survivent")
		_egal(relue.get_pv_temporaires(), 15, "L'emprunt survit")
		_egal(int(relue.pv_temporaires[0].get("tours", 0)), 4, "…avec son échéance")

	if FileAccess.file_exists(chemin):
		DirAccess.remove_absolute(chemin)

	_fin("Un emprunt en cours survit à un aller-retour sur disque")
