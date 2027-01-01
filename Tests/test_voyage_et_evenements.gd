extends Node

## LES ÉVÉNEMENTS DE VOYAGE : CHANGER DE DESTINATION, QUI RAMASSE UNE TROUVAILLE, ET CE QUI NE DOIT
## PAS TOMBER AVANT LE COMBAT.
##
## Écrit après les signalements de l'auteur :
##   • « on doit pouvoir changer la destination (retourner vers la ville par exemple) avant d'avoir
##     terminé son voyage […] on fait une étape toutes les 4 h, on doit pouvoir modifier à ce moment » ;
##   • « quand un évènement offre une trouvaille on la range dans l'inventaire d'un des personnages de
##     l'équipe active au hasard (et on change le texte par Guerrier1 trouve : nom de l'objet) » ;
##   • « j'ai subi une attaque et avant même de commencer le combat je subis 5 tours de dégâts continus ».
##
## ⭐⭐⭐ ET LA RÉPONSE À CE DERNIER : l'auteur a précisé que ce qui le gênait était l'ÉTAT POSÉ SUR LE
## GROUPE avant la bagarre (« mes personnages se retrouvent tous avec des dégâts continus appliqués avant
## même le début du combat ») — et il avait raison : un événement qui annonce un combat ne pose plus son
## état sur la route, il le REND à l'appelant, et c'est l'entrée en combat qui le pose (voir les deux
## derniers tests). Un événement SANS combat pose le sien tout de suite.
##
## ⚠️ Les changements de l'ÉCRAN (boutons bloqués, « Retour au hub », le trajet qui n'est plus oublié
## quand un combat l'interrompt) se mesurent sur la carte elle-même : voir le harnais d'écran.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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


## Un membre de test : 30 PV, bien vivant.
func _membre(nom_membre: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_membre
	perso.pv_max = 30
	perso.pv_actuels = 30
	perso.constitution = 12
	return perso


## Un événement du catalogue, par son identifiant (les .tres vivent dans le dossier d'événements de la partie).
func _evenement(id: String) -> EvenementVoyage:
	return EvenementsVoyage.get_par_id(id)


## ==============================================================================
## 1. CHANGER DE DESTINATION EN COURS DE ROUTE
## ==============================================================================

## ⭐⭐⭐ LE CŒUR DE LA DEMANDE : le trajet REPART DE LÀ OÙ L'ON SE TROUVE, jamais du lieu de départ.
## Revenir sur ses pas coûte donc exactement ce qu'on a déjà marché — pas la route entière.
func test_changer_de_destination_repart_de_la_position() -> void:
	var titre := "Changer de destination repart de la case où l'on se tient"
	_debut(titre)
	var region := DefinitionsRegions.get_region_par_defaut()
	_verifier(region != null and region.get_sites().size() >= 2, "La région par défaut a au moins deux lieux")
	if region == null or region.get_sites().size() < 2:
		_fin(titre)
		return
	var depart := region.get_site_de_depart()
	# Une destination ATTEIGNABLE, choisie dans les DONNÉES de la région (jamais un identifiant en dur).
	var arrivee: FicheSite = null
	for site in region.get_sites():
		if site != null and site != depart and Voyage.est_joignable(region, depart.case_carte, site.case_carte):
			arrivee = site
			break
	_verifier(arrivee != null, "Un chemin mène quelque part depuis %s" % depart.nom)
	if arrivee == null:
		_fin(titre)
		return

	var equipe := PartyData.new()
	_verifier(Voyage.commencer(equipe, region, depart, arrivee), "Le trajet commence sur la grille hexagonale")
	var totale := equipe.voyage_distance_totale
	_verifier(totale > 0.0, "Le trajet a un coût en heures (%f h)" % totale)

	# À MI-CHEMIN : la moitié du coût du chemin est parcourue. La CASE où l'équipe se tient se lit sur le
	# chemin hexagonal (voir Voyage.get_case_du_trajet).
	equipe.voyage_distance_parcourue = totale / 2.0
	var case_milieu := Voyage.get_case_du_trajet(equipe, region, depart.case_carte)
	_verifier(
		case_milieu != depart.case_carte and case_milieu != arrivee.case_carte,
		"À mi-chemin, l'équipe est sur une case intermédiaire (%s)" % case_milieu
	)
	var cout_jusqu_ici := Voyage.duree_heures(region, depart.case_carte, case_milieu)
	_verifier(
		cout_jusqu_ici <= totale / 2.0 + 0.0001,
		"Elle a déjà marché le coût de son chemin (%.2f h sur %.2f h)" % [cout_jusqu_ici, totale]
	)

	# ⭐ LE DEMI-TOUR : on revient au lieu de départ. Ce qui reste à marcher est le chemin depuis sa CASE.
	var demi_tour := Voyage.viser_un_lieu(equipe, depart.case_carte, depart, region)
	_verifier(demi_tour, "Le changement de destination est accepté")
	var attendu := Voyage.duree_heures(region, case_milieu, depart.case_carte)
	_verifier(
		absf(equipe.voyage_distance_totale - attendu) < 0.01,
		"Rebrousser chemin coûte le trajet depuis sa case (%.2f h, attendu %.2f h)" % [
			equipe.voyage_distance_totale, attendu
		]
	)
	_verifier(
		equipe.voyage_distance_totale < totale,
		"…et JAMAIS la route entière (%.2f < %.2f)" % [equipe.voyage_distance_totale, totale]
	)
	_egal(equipe.voyage_arrivee, depart.id, "L'équipe marche maintenant vers le lieu de départ")
	_verifier(equipe.est_en_chemin(), "Elle est toujours en chemin")
	_egal(equipe.voyage_depart_case, case_milieu, "La nouvelle route part de la case où l'équipe se tenait")

	# VERS UN AUTRE LIEU : le coût se mesure depuis la case où elle se tient, pas depuis le départ.
	var autre: FicheSite = null
	for site in region.get_sites():
		if site != null and site != depart and site != arrivee \
				and site.case_carte != case_milieu \
				and Voyage.est_joignable(region, case_milieu, site.case_carte):
			autre = site
			break
	if autre != null:
		var attendu_autre := Voyage.duree_heures(region, case_milieu, autre.case_carte)
		_verifier(
			Voyage.viser_un_lieu(equipe, depart.case_carte, autre, region),
			"On peut viser un autre lieu depuis la route"
		)
		_verifier(
			absf(equipe.voyage_distance_totale - attendu_autre) < 0.01,
			"La nouvelle route part de la case de l'équipe (%.2f h, attendu %.2f h)" % [
				equipe.voyage_distance_totale, attendu_autre
			]
		)
	else:
		print("(pas de troisième lieu joignable depuis la mi-chemin : la seconde mesure est sautée)")

	# HORS TRAJET, on ne change rien : il n'y a pas de route à réécrire.
	var arretee := PartyData.new()
	_verifier(
		not Voyage.viser_un_lieu(arretee, depart.case_carte, arrivee, region),
		"Sans trajet en cours, changer de destination ne fait rien"
	)

	_fin(titre)


## ==============================================================================
## 2. QUI RAMASSE UNE TROUVAILLE
## ==============================================================================

## ⭐⭐ DEMANDE DE L'AUTEUR : l'objet va dans le sac d'UN MEMBRE VIVANT AU HASARD, et le texte nomme
## celui qui le trouve. Le moteur rend des copies et ne nomme personne (c'est l'appelant qui sait dans
## quel sac) ; le tirage, lui, vit avec les autres règles de ciblage du voyage (`Voyage.get_trouveur`).
func test_la_trouvaille_se_range_dans_un_sac() -> void:
	_debut("La trouvaille se range dans un sac")
	var trouvaille := _evenement("trouvaille")
	_verifier(trouvaille != null, "L'événement « trouvaille » existe au catalogue")
	if trouvaille == null:
		_fin("La trouvaille se range dans un sac")
		return

	var equipe: Array[FicheEntite] = [_membre("Guerrier1"), _membre("Guerrier2"), _membre("Mage1")]
	for membre in equipe:
		# Un sac de départ : on vérifie que l'objet s'AJOUTE, il ne remplace personne.
		var bourse := FicheItem.new()
		bourse.nom = "Bourse"
		membre.recevoir_item(bourse)

	var compte_rendu := Voyage.appliquer_evenement(trouvaille, equipe)
	var objets: Array = compte_rendu["objets"]
	_egal(objets.size(), 1, "Une trouvaille donne un objet")
	if objets.is_empty():
		_fin("La trouvaille se range dans un sac")
		return

	# ⚠️ Le moteur ne dit plus « Vous trouvez » : c'est l'écran qui nomme celui qui ramasse.
	var nomme_par_le_moteur := false
	for ligne in compte_rendu["logs"]:
		if str(ligne).contains("Vous trouvez"):
			nomme_par_le_moteur = true
	_verifier(
		not nomme_par_le_moteur,
		"Le moteur ne nomme plus la trouvaille : l'appelant écrit « qui trouve »"
	)

	var trouveur := Voyage.get_trouveur(equipe)
	_verifier(trouveur != null, "Un membre vivant ramasse")
	if trouveur == null:
		_fin("La trouvaille se range dans un sac")
		return

	var objet: FicheItem = objets[0]
	var sacs_avant := trouveur.inventaire.size()
	_verifier(trouveur.recevoir_item(objet), "Le sac reçoit l'objet")
	_egal(trouveur.inventaire.size(), sacs_avant + 1, "L'objet s'ajoute au sac, il ne le remplace pas")
	_verifier(trouveur.inventaire.has(objet), "C'est bien CET objet qui est dans le sac")
	print("  %s trouve : %s." % [trouveur.nom, objet.get_nom_affiche()])
	var sacs := PackedStringArray()
	for membre in equipe:
		sacs.append("%s=%d" % [membre.nom, membre.inventaire.size()])
	print("  sacs : ", ", ".join(sacs))

	# Un seul objet pour la troupe : un seul sac s'alourdit.
	var porteurs := 0
	for membre in equipe:
		for item in membre.inventaire:
			if item == objet:
				porteurs += 1
	_egal(porteurs, 1, "Un seul membre le porte")

	# Personne debout : c'est la bourse de la guilde qui la reçoit (l'appelant le décide).
	var morts: Array[FicheEntite] = [_membre("Tombé")]
	morts[0].pv_actuels = 0
	_verifier(Voyage.get_trouveur(morts) == null, "Un membre mort ne ramasse rien")
	_verifier(Voyage.get_trouveur([] as Array[FicheEntite]) == null, "Sans équipe, personne ne ramasse")

	_fin("La trouvaille se range dans un sac")


## ==============================================================================
## 3. L'ÉTAT D'UN ÉVÉNEMENT QUI ANNONCE UN COMBAT : POSÉ À L'ENTRÉE EN COMBAT
## ==============================================================================

## ⚠️⚠️ LE SIGNALEMENT DE L'AUTEUR : « mes personnages se retrouvent tous avec des dégâts continus
## appliqués avant même le début du combat, il suffit de regarder les captures ». Il avait raison : le
## journal de route annonçait « Guerrier1 : Dégâts continus (5 tours) » pour chaque membre ALORS QUE LA
## BAGARRE N'AVAIT PAS COMMENCÉ — et le tableau des membres portait l'état.
## LA RÈGLE QUI EN EST SORTIE : un événement qui annonce un combat ne pose pas son état sur la route, il le
## REND à l'appelant (clé `statut_du_combat`), et c'est l'ENTRÉE EN COMBAT qui le pose. Un combat qui n'a
## pas lieu ne laisse donc aucun état derrière lui.
## ⚠️ Et la ligne « (5 tours) » annonce une DURÉE, pas un montant : le moteur ne retire pas un seul PV
## avant le premier tour de combat, et il en retire UN PAR TOUR ensuite.
##
## ⭐⭐⭐ LE TEST MONTE SON PROPRE ÉVÉNEMENT, il ne lit pas celui de l'auteur : les états se portent désormais
## par les EFFETS (`EffetCapacite.statuts_infliges`, `niveau_effet`), comme pour un piège. Ses fichiers ont le
## droit de changer : ce qui ne change pas, c'est la RÈGLE DU MOTEUR, et c'est elle qu'on éprouve ici.
func test_l_etat_d_une_embuscade_attend_le_combat() -> void:
	_debut("L'état d'un événement qui annonce un combat attend le combat")
	var rongeant := _etat_qui_ronge()
	_verifier(rongeant != null, "Le catalogue porte un état qui mord à chaque tour")
	if rongeant == null:
		_fin("L'état d'un événement qui annonce un combat attend le combat")
		return

	var embuscade := EvenementVoyage.new()
	embuscade.id = "embuscade_de_test"
	embuscade.nom = "Embuscade"
	embuscade.texte = "Des silhouettes se dressent sur la crête, au bord du chemin."
	var effet_etat := _effet_d_etat(rongeant.id)
	var effets_embuscade: Array[EffetCapacite] = [effet_etat]
	embuscade.effets = effets_embuscade
	embuscade.rencontre = FicheRencontre.new()
	_verifier(embuscade.rencontre != null, "L'événement de test annonce bien un combat")

	# Un sac de frappe : 300 PV, pour que le test ne dépende pas de la brutalité de l'état choisi.
	var perso := _membre("Guerrier1")
	perso.pv_max = 300
	perso.pv_actuels = 300
	var pv_avant := perso.pv_actuels
	var recit := Voyage.appliquer_evenement(embuscade, [perso])
	var annonce := str(recit.get("statut_du_combat", ""))
	print("embuscade de test (« %s ») : PV %d -> %d, état porté sur la route : %s, état annoncé : « %s »" % [
		rongeant.id, pv_avant, perso.pv_actuels, str(perso.a_le_statut(rongeant.id)), annonce
	])
	for ligne in recit["logs"]:
		print("   ", ligne)

	# ⭐⭐⭐ LE CŒUR DE LA RÈGLE : RIEN sur le personnage tant que la bagarre n'a pas commencé.
	_egal(perso.pv_actuels, pv_avant, "L'événement ne retire AUCUN PV avant le combat")
	_verifier(
		not perso.a_le_statut(rongeant.id),
		"…et le groupe ne porte AUCUN « %s » sur la route" % rongeant.nom
	)
	_egal(annonce, rongeant.id, "Le moteur le rend à l'appelant, qui le posera en combat")
	var annonces: Array[String] = recit.get("statuts_du_combat", [] as Array[String])
	_verifier(annonces.has(rongeant.id),
		"…et la liste `statuts_du_combat` le porte aussi (%s)" % str(annonces))

	# Ce que le tableau des membres montrerait : il n'y a rien à montrer.
	var etats := PackedStringArray()
	for etat in perso.etats_actifs:
		etats.append(str(etat))
	print("  états portés sur la route : ", "aucun" if etats.is_empty() else ", ".join(etats))

	# ⭐ SUR LA ROUTE, LE TEMPS QUI PASSE NE RONGE RIEN : quatre heures de marche, et rien.
	var ronges := perso.avancer_le_temps(4.0)
	_egal(perso.pv_actuels, pv_avant, "Quatre heures de marche ne rongent pas le groupe")
	_egal(ronges.size(), 0, "…et elles ne disent rien : il n'y a rien à dire")

	# ⭐⭐⭐ L'ENTRÉE EN COMBAT : c'est ICI que l'état se pose — exactement ce que fait l'écran quand la
	# bagarre part (voir worldmap.gd::_lancer_combat).
	perso.appliquer_statut(annonce)
	_verifier(perso.a_le_statut(annonce), "À l'entrée en combat, l'état est posé sur le groupe")
	_egal(perso.pv_actuels, pv_avant, "…et il ne retire rien à l'instant où il se pose")

	# …puis UN TIC PAR TOUR : c'est là, et seulement là, que les dégâts tombent.
	var suite: Array[int] = []
	for i in 3:
		perso.traiter_debut_tour()
		suite.append(perso.pv_actuels)
	print("trois premiers tours de combat : ", str(suite))
	_verifier(suite[0] < pv_avant, "Le premier tour de combat le mord (%d -> %d)" % [pv_avant, suite[0]])
	_verifier(
		suite[1] < suite[0] and suite[2] < suite[1],
		"…et chaque tour ensuite : %s" % str(suite)
	)
	_verifier(perso.pv_actuels > 0, "La victime tient encore debout (%d PV)" % perso.pv_actuels)

	_fin("L'état d'un événement qui annonce un combat attend le combat")


## ==============================================================================
## 4. UN ÉVÉNEMENT SANS COMBAT POSE LE SIEN TOUT DE SUITE
## ==============================================================================

## ⭐⭐⭐ LE CONTRE-EXEMPLE, ET IL COMPTE AUTANT QUE LA RÈGLE : une pluie battante n'annonce aucun combat —
## elle EST l'événement du voyage. Son état doit donc être posé sur la route, tout de suite ; si on le
## remettait lui aussi à un combat, il ne serait JAMAIS posé. Là encore, l'événement est monté ICI : la
## règle est celle du moteur, pas celle d'un fichier de l'auteur.
func test_un_evenement_sans_combat_pose_son_etat_tout_de_suite() -> void:
	_debut("Un événement sans combat pose son état tout de suite")
	var rongeant := _etat_qui_ronge()
	_verifier(rongeant != null, "Le catalogue porte un état qui mord à chaque tour")
	if rongeant == null:
		_fin("Un événement sans combat pose son état tout de suite")
		return

	var pluie := EvenementVoyage.new()
	pluie.id = "pluie_de_test"
	pluie.nom = "Pluie battante"
	pluie.texte = "Une pluie glaciale s'abat sans prévenir."
	var effet_etat := _effet_d_etat(rongeant.id)
	var effets_pluie: Array[EffetCapacite] = [effet_etat]
	pluie.effets = effets_pluie
	pluie.rencontre = null
	_verifier(pluie.rencontre == null, "L'événement de test n'annonce aucun combat")

	var perso := _membre("Guerrier1")
	var recit := Voyage.appliquer_evenement(pluie, [perso])
	print("pluie de test : « %s » posé tout de suite : %s" % [
		rongeant.nom, str(perso.a_le_statut(rongeant.id))
	])
	for ligne in recit["logs"]:
		print("   ", ligne)

	_verifier(perso.a_le_statut(rongeant.id), "Sans combat, l'état est posé immédiatement")
	_egal(
		str(recit.get("statut_du_combat", "")),
		"",
		"…et rien n'est mis de côté pour un combat qui n'aura pas lieu"
	)
	var annonces: Array[String] = recit.get("statuts_du_combat", [] as Array[String])
	_egal(annonces.size(), 0, "…ni dans la liste des états de combat")

	_fin("Un événement sans combat pose son état tout de suite")


## ⚠️ DEMANDE DE L'AUTEUR : les événements de voyage sont HARMONISÉS comme les pièges — leurs états et leur
## niveau vivent sur leurs EFFETS (`EffetCapacite.statuts_infliges`, `niveau_effet`), plus sur la fiche. Un
## état posé sur la route prend donc le NIVEAU de son effet ; et un effet qui porte à la fois des dégâts et un
## état voit ses dégâts s'appliquer tout de suite, son état attendre le combat.
func test_les_etats_d_un_evenement_passent_par_ses_effets() -> void:
	_debut("Les états d'un événement passent par ses effets (niveau compris)")
	var rongeant := _etat_qui_ronge()
	_verifier(rongeant != null, "Le catalogue porte un état qui mord à chaque tour")
	if rongeant == null:
		_fin("Les états d'un événement passent par ses effets (niveau compris)")
		return

	var niveau := 3
	var effet_etat := _effet_d_etat(rongeant.id)
	effet_etat.niveau_effet = niveau
	var evenement := EvenementVoyage.new()
	evenement.id = "morsure_de_test"
	evenement.nom = "Nuée de guêpes"
	evenement.texte = "Des guêpes sortent des fourrés."
	var effets: Array[EffetCapacite] = [effet_etat]
	evenement.effets = effets
	_verifier(evenement.get_resume().contains(rongeant.nom),
		"Le résumé nomme l'état porté par l'effet : « %s »" % evenement.get_resume())

	var pique := _membre("Guerrier1")
	Voyage.appliquer_evenement(evenement, [pique])
	_verifier(pique.a_le_statut(rongeant.id), "Sans combat, l'état de l'effet se pose tout de suite")
	_verifier(not pique.etats_actifs.is_empty(), "…et il est inscrit sur la fiche")
	if not pique.etats_actifs.is_empty():
		var entree: Dictionary = pique.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), niveau, "…au niveau que l'effet annonce")

	# Un effet qui porte DES DÉGÂTS ET UN ÉTAT, dans un événement qui annonce un combat.
	var mixte := EffetCapacite.new()
	mixte.type = GameConstants.Effect.DAMAGE
	mixte.cible_stat = GameConstants.EffectTarget.HP
	mixte.formule = "50"
	mixte.statuts_infliges = PackedStringArray([rongeant.id])
	var embuscade := EvenementVoyage.new()
	embuscade.id = "embuscade_mixte_de_test"
	embuscade.nom = "Traquenard"
	embuscade.texte = "Des flèches partent des arbres."
	var effets_mixtes: Array[EffetCapacite] = [mixte]
	embuscade.effets = effets_mixtes
	embuscade.rencontre = FicheRencontre.new()
	var victime := _membre("Guerrier1")
	victime.pv_max = 200
	victime.pv_actuels = 200
	var recit := Voyage.appliquer_evenement(embuscade, [victime])
	_verifier(victime.pv_actuels < 200, "Les dégâts de l'effet s'appliquent sur la route")
	_verifier(not victime.a_le_statut(rongeant.id), "Mais l'état du même effet attend le combat")
	var annonces: Array[String] = recit.get("statuts_du_combat", [] as Array[String])
	_verifier(annonces.has(rongeant.id), "L'état est rendu dans statuts_du_combat (%s)" % str(annonces))
	_egal(str(recit.get("statut_du_combat", "")), rongeant.id, "…et statut_du_combat porte le premier")

	_fin("Les états d'un événement passent par ses effets (niveau compris)")


## Un effet qui ne fait que POSER l'état donné, comme le porte un piège ou un événement harmonisé.
func _effet_d_etat(id_etat: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.statuts_infliges = PackedStringArray([id_etat])
	return effet


## Un état du catalogue qui MORD à chaque tour — trouvé par sa PROPRIÉTÉ (un effet de dégâts qui déclenche
## chaque tour), jamais par son identifiant : le catalogue est la donnée de l'auteur, et il change. Le
## moteur en compte cinq au 6 déc. 2026 (poison, maladie, maladie de constitution, dégâts continus,
## régénération — cette dernière SOIGNE, d'où le filtre sur les dégâts).
func _etat_qui_ronge() -> Statut:
	for etat in Statuts.get_tous():
		for effet in etat.effets:
			if effet != null and effet.declencher_chaque_tour \
					and effet.type == GameConstants.Effect.DAMAGE:
				return etat
	return null
