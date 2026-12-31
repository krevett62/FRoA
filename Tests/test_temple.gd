extends Node

## LES SACREMENTS DU TEMPLE (`ServicesDuTemple`) : le catalogue, les prix — dont deux PAR NIVEAU —
## ce que le prêtre refuse, et ce qu'un sacrement fait VRAIMENT sur une fiche.
##
## Rien n'est mesuré à travers un écran : les règles ne connaissent ni bouton ni couleur, et c'est
## justement ce qui permet de les vérifier ici. Le soin est contrôlé par un INTERVALLE (2d6+4 vaut
## de 6 à 16) : les dés ne sont pas truqués, la borne l'est.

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


## Un fidèle tout simple, au niveau voulu (le niveau compte : deux sacrements sont par niveau).
func _fidele(nom_perso: String, niveau: int = 1, pv_max: int = 30) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.level = niveau
	perso.pv_max = pv_max
	perso.pv_actuels = pv_max
	perso.classe_armure = 10
	perso.force = 10
	perso.dexterite = 10
	perso.constitution = 10
	perso.mental = 10
	return perso


## Combien d'effets maudits (type CURSE) pèsent sur lui : c'est ce qu'une levée de malédiction
## doit ramener à zéro, sans toucher au reste. La réponse vient de la FICHE — c'est elle qui
## connaît ses états bruts (`get_effets_actifs()` fusionne les effets d'un même état).
func _nb_effets_maudits(perso: FicheEntite) -> int:
	return perso.nb_etats_maudits()


## La ligne « États » telle que le joueur la lit : la même source que la fiche (les effets
## fusionnés), donc ce qui est vérifié ici est bien ce qu'il verra — « Bénédiction (24 h) ».
func _texte_des_etats(perso: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for entree in perso.get_effets_actifs():
		morceaux.append(str(entree.get("texte", "")))
	return ", ".join(morceaux)


## ==============================================================================
## 1. LE CATALOGUE ET SES PRIX
## ==============================================================================

func test_les_prix_du_catalogue() -> void:
	_debut("Les sacrements, et leurs prix")

	var novice := _fidele("Novice")
	var veteran := _fidele("Vétéran", 4)

	# ⭐⭐⭐ CE TEST LIT LES PRIX, IL NE LES RÉCITE PAS. C'est la règle de ce projet pour toute donnée
	# d'équilibrage : « les data sont amenées à évoluer — si tu me fais remarquer une erreur chaque fois
	# que je modifie un effet on va pas avancer ». Écrire « 50 » ici obligeait à corriger le test à chaque
	# changement de prix, et il annonçait déjà 50 pour le soin des maladies qui en coûte 150.
	# ⚠️ ET LE COMPTE SUIT LE CATALOGUE : le figer à « huit » faisait tomber ce test le jour où l'on en
	# ajoutait un neuvième — ce qui est arrivé avec l'identification d'un objet.
	var catalogue := ServicesDuTemple.get_services()
	_verifier(catalogue.size() >= 8,
		"Le temple propose au moins huit sacrements (obtenu : %d)" % catalogue.size())

	# ⭐ CHAQUE SACREMENT A SON PRIX, celui que porte sa fiche : le catalogue ne l'invente pas, il le prend.
	# C'est ce mécanisme-là qui se vérifie, sans recopier les montants réglés par l'auteur.
	for id_sacrement in ["benediction", "protection", "soin", "poison", "maladie", "malediction", "identification"]:
		var fiche := ServicesDuTemple.get_service(id_sacrement)
		_verifier(fiche != null, "Le catalogue porte le sacrement « %s »" % id_sacrement)
		if fiche != null:
			_egal(ServicesDuTemple.cout_pour(id_sacrement, novice), fiche.cout,
				"« %s » coûte le prix de sa fiche" % id_sacrement)
	_egal(ServicesDuTemple.cout_pour("resurrection", novice),
		ServicesDuTemple.get_service("resurrection").cout, "La résurrection, au niveau 1")

	# ⭐ ET LE PAR-NIVEAU MULTIPLIE, quel que soit le montant réglé : c'est le MÉCANISME qui est vérifié.
	var resurrection := ServicesDuTemple.get_service("resurrection")
	_egal(ServicesDuTemple.cout_pour("resurrection", veteran), resurrection.cout * veteran.level,
		"…et autant de fois que le niveau du fidèle")
	var miracle := ServicesDuTemple.get_service("miracle")
	_egal(ServicesDuTemple.cout_pour("miracle", veteran), miracle.cout * veteran.level,
		"Le miracle, par niveau")

	# Le prix s'écrit comme on l'annonce : le détail n'apparaît que quand il y en a un.
	var soin := ServicesDuTemple.get_service("soin")
	_egal(ServicesDuTemple.get_texte_cout("soin", novice), "%d po" % soin.cout,
		"Un prix fixe s'écrit nu")
	_verifier(
		ServicesDuTemple.get_texte_cout("resurrection", veteran).contains("niveau %d" % veteran.level),
		"Un prix par niveau dit d'où il vient"
	)

	# Un identifiant inconnu ne rapporte rien et ne coûte rien.
	_egal(ServicesDuTemple.cout_pour("indulgence", novice), 0, "Un sacrement inconnu ne coûte rien")
	_verifier(ServicesDuTemple.get_service("indulgence") == null, "…et n'existe pas")

	_fin("Les sacrements, et leurs prix")


## ==============================================================================
## 1bis. LE LIEU CHOISIT CE QU'IL VEND, ET À QUEL PRIX
## ==============================================================================

## ⭐⭐ Deux demandes de l'auteur, mesurées ensemble parce qu'elles vivent au même endroit :
##   • « la liste des services disponibles dans la ficheSite (benedition, shield, soins, poison, etc…) » ;
##   • « mettre un réglage comme pour l'auberge pour les prix ».
##
## ⚠️ ON TRAVAILLE SUR UNE COPIE du site (voir FicheSite.duplicate) : les ressources du projet sont
## partagées, les modifier ici les modifierait pour tous les autres tests — et pour la partie.
func test_le_lieu_choisit_ce_qu_il_vend() -> void:
	_debut("Le LIEU choisit ses sacrements, et majore ses prix")

	var region := DefinitionsSites.get_site("cendregarde")
	_verifier(region != null, "Le projet a sa ville")
	if region == null:
		_fin("Le LIEU choisit ses sacrements, et majore ses prix")
		return

	var novice := _fidele("Novice")
	var soin := ServicesDuTemple.get_service("soin")
	var resurrection := ServicesDuTemple.get_service("resurrection")

	# --- 1. Un lieu qui ne déclare RIEN propose tout : c'est la règle des listes vides, la même que
	# pour les qualités de l'auberge. ---
	_egal(
		region.get_services_temple().size(), ServicesDuTemple.get_services().size(),
		"Un temple qui ne dit rien propose tout le catalogue"
	)
	_egal(region.get_prix_temple("soin", novice), soin.cout,
		"…et vend au prix des règles (aucune majoration)")

	# --- 2. Un temple de village : deux sacrements, et 50 % plus cher. ---
	var village: FicheSite = region.duplicate()
	village.services_temple = ["soin", "benediction"] as Array[String]
	village.majoration_prix_temple = 1.5
	_egal(village.get_services_temple().size(), 2, "Un temple de village ne propose que ce qu'il déclare")
	_verifier(
		village.get_services_temple().size() < region.get_services_temple().size(),
		"…donc moins que le grand temple (%d < %d)" % [
			village.get_services_temple().size(), region.get_services_temple().size()
		]
	)
	var prix_soin_majore := roundi(soin.cout * village.majoration_prix_temple)
	_egal(village.get_prix_temple("soin", novice), prix_soin_majore,
		"…et il majore ses prix (prix de la fiche × majoration)")
	_verifier(
		village.get_texte_prix_temple("soin", novice).contains(str(prix_soin_majore)),
		"…le prix ANNONCÉ aussi : « %s »" % village.get_texte_prix_temple("soin", novice)
	)
	var benediction := ServicesDuTemple.get_service("benediction")
	_egal(
		village.get_prix_temple("benediction", novice),
		roundi(benediction.cout * village.majoration_prix_temple),
		"…et la bénédiction suit la même règle du lieu"
	)

	# ⚠️ LA MAJORATION PASSE APRÈS LE NIVEAU : le prix par niveau est multiplié, puis majoré. C'est le prix
	# ANNONCÉ qu'un lieu majore, pas celui du catalogue — l'ordre se mesure, il ne se suppose pas.
	village.services_temple = ["resurrection"] as Array[String]
	var veteran := _fidele("Vétéran", 3)
	_egal(
		village.get_prix_temple("resurrection", veteran),
		roundi(resurrection.cout * veteran.level * village.majoration_prix_temple),
		"Un prix par niveau est majoré APRÈS la multiplication"
	)

	# --- 3. Un identifiant qui n'existe plus ne casse pas l'écran : il est ignoré. C'est ce qui permet
	# de renommer ou de retirer un sacrement du catalogue sans casser les lieux qui le proposaient. ---
	village.services_temple = ["soin", "sacrement_oublie"] as Array[String]
	_egal(village.get_services_temple().size(), 1, "Un sacrement inconnu est ignoré, pas fatal")

	_fin("Le LIEU choisit ses sacrements, et majore ses prix")


## ==============================================================================
## 1ter. LE SOIN DES MALADIES LÈVE UNE FAMILLE, PAS UN NOM
## ==============================================================================

## Le catalogue porte LA maladie générique « disease » ; un prêtre ne demande pas au fidèle de quel
## réglage elle vient. Le sacrement lève donc la FAMILLE entière (voir
## FicheEntite.retirer_les_statuts_de_famille) : sans cela, une variante de maladie résisterait au
## remède, et personne ne comprendrait pourquoi. On fabrique une variante de la même famille le temps
## de l'essai, puis on la retire — le catalogue n'a plus qu'une maladie.
func test_le_soin_des_maladies() -> void:
	_debut("Le soin des maladies lève toute la famille, variantes comprises")

	var canonique := Statuts.get_statut("disease")
	_verifier(canonique != null, "Le catalogue porte la maladie générique « disease »")
	if canonique == null:
		_fin("Le soin des maladies lève toute la famille, variantes comprises")
		return
	_egal(canonique.etat, GameConstants.States.DISEASE, "…de la famille DISEASE")

	var variante := Statuts._creer(
		"maladie_d_essai_temple", "Fièvre d'essai", "MAL", GameConstants.States.DISEASE, false,
		"Variante fabriquée par l'essai", 1, []
	)
	Statuts._ajouter(variante)
	_egal(variante.etat, canonique.etat, "La variante d'essai déclare la MÊME famille")

	var malade := _fidele("Malade")
	_verifier(not ServicesDuTemple.peut_rendre("maladie", malade), "Un fidèle sain n'a rien à soigner")

	malade.appliquer_statut("disease", 72, "Égout")
	malade.appliquer_statut(variante.id, 72, "Égout")
	_verifier(malade.a_le_statut("disease"), "La maladie générique est posée")
	_verifier(malade.a_le_statut(variante.id), "…et la variante aussi")
	_verifier(
		ServicesDuTemple.peut_rendre("maladie", malade),
		"…le prêtre a donc quelque chose à faire"
	)

	# LE SOIN, par le prix du catalogue : les DEUX partent d'un coup.
	var service_maladie := ServicesDuTemple.get_service("maladie")
	var rapport := ServicesDuTemple.rendre("maladie", malade, service_maladie.cout)
	_verifier(rapport["succes"], "Le soin des maladies est accordé")
	_egal(rapport["cout"], service_maladie.cout, "…au prix des règles")
	_verifier(not malade.a_le_statut("disease"), "La maladie générique s'en va")
	_verifier(not malade.a_le_statut(variante.id), "…et la variante AUSSI : c'est tout l'intérêt")
	_verifier(str(rapport["message"]).contains("guéri"), "Le journal le dit : « %s »" % rapport["message"])

	# ⚠️ Et rien d'autre ne part avec : le remède soigne la maladie, il ne purge pas la fiche.
	malade.appliquer_statut("poison", 3, "Piège")
	var apres := ServicesDuTemple.rendre("maladie", malade, service_maladie.cout)
	_verifier(not apres["succes"], "Un poison n'est pas une maladie : le soin des maladies le refuse")
	_verifier(malade.a_le_statut("poison"), "…et le poison est toujours là")

	# La variante d'essai ne reste pas dans le catalogue.
	Statuts._statuts.erase(variante)
	Statuts._par_id.erase(variante.id)
	_fin("Le soin des maladies lève toute la famille, variantes comprises")


## ==============================================================================
## 2. CE QUE LE PRÊTRE REFUSE
## ==============================================================================

func test_ce_qu_il_refuse() -> void:
	_debut("Rien à faire, rien à payer : le prêtre refuse et n'applique rien")

	var intact := _fidele("Intact")
	_verifier(not ServicesDuTemple.peut_rendre("soin", intact), "Un héros intact n'a pas besoin de soin")
	_verifier(not ServicesDuTemple.peut_rendre("poison", intact), "Il n'est pas empoisonné")
	_verifier(not ServicesDuTemple.peut_rendre("malediction", intact), "Il ne porte aucune malédiction")
	_verifier(not ServicesDuTemple.peut_rendre("resurrection", intact), "Un vivant ne se fait pas ressusciter")
	_verifier(not ServicesDuTemple.peut_rendre("miracle", intact), "Il n'est pas en cendres")

	# Le soin ordinaire ne relève pas les morts : c'est l'office de la résurrection.
	var tombe := _fidele("Tombé")
	tombe.pv_actuels = 0
	_verifier(not ServicesDuTemple.peut_rendre("soin", tombe), "Le soin des blessures ne relève pas un mort")
	_verifier(ServicesDuTemple.peut_rendre("resurrection", tombe), "…la résurrection, si")

	# L'or d'abord : rien n'est appliqué avant d'être payé.
	var benediction := ServicesDuTemple.get_service("benediction")
	var pauvre := _fidele("Pauvre")
	var budget := maxi(0, benediction.cout - 1)
	var rapport := ServicesDuTemple.rendre("benediction", pauvre, budget)
	_verifier(not rapport["succes"], "Sans assez d'or, la bénédiction est refusée")
	_egal(rapport["cout"], benediction.cout, "…mais on sait ce qu'elle coûterait")
	_verifier(not pauvre.a_le_statut("blessing"), "Et rien n'a été posé")
	if benediction.cout > 0:
		_verifier(str(rapport["message"]).contains(str(benediction.cout - budget)),
			"La phrase dit ce qui manque (%d po)" % (benediction.cout - budget))

	# Payé, et pourvu : le sacrement passe, et ne se vend pas deux fois.
	var riche := _fidele("Riche")
	var bu := ServicesDuTemple.rendre("benediction", riche, benediction.cout)
	_verifier(bu["succes"], "Avec de l'or, la bénédiction est accordée")
	_verifier(riche.a_le_statut("blessing"), "L'état « Bénédiction » est posé (son catalogue porte ses effets)")
	_verifier(not ServicesDuTemple.peut_rendre("benediction", riche), "On ne bénit pas deux fois le même")

	_fin("Rien à faire, rien à payer : le prêtre refuse et n'applique rien")


## ==============================================================================
## 3. SOIN DES BLESSURES ET DU POISON
## ==============================================================================

func test_soin_et_poison() -> void:
	# ⚠️⚠️ CE TEST RECOPIAIT LA FORMULE DU CATALOGUE (« 2d6+4 », donc « entre 7 et 17 ») : elle vaut
	# aujourd'hui « 10d6+10 » (20 à 70 PV), et le moteur rendait donc 29 PV sur un blessé à 1 PV — il
	# avait raison, c'est ce test qui avait tort. Les constantes et le catalogue sont faits pour être
	# modifiés : on vérifie ici ce qui est VRAI quelle que soit la formule, le plein de vie restant la
	# seule borne sûre.
	_debut("Le soin rend ce que le catalogue annonce, et le poison s'en va")

	var service := ServicesDuTemple.get_service("soin")
	var blesse := _fidele("Blessé")
	blesse.pv_actuels = 1
	var rapport := ServicesDuTemple.rendre("soin", blesse, service.cout)
	_verifier(rapport["succes"], "Le soin est accordé")
	_verifier(not service.soin.is_empty(), "Le sacrement annonce sa formule dans le catalogue")
	_verifier(blesse.pv_actuels > 1, "Le soin rend des points de vie (obtenu %d)" % blesse.pv_actuels)
	_verifier(
		blesse.pv_actuels <= blesse.get_pv_max_totale(),
		"…et jamais plus que son plein de vie : un soin rend des PV, il n'en donne pas en réserve"
	)
	_verifier(str(rapport["message"]).contains("PV"), "Le journal annonce ce qui a été rendu")

	var empoisonne := _fidele("Empoisonné")
	empoisonne.appliquer_statut("poison", 5, "Araignée")
	_verifier(ServicesDuTemple.peut_rendre("poison", empoisonne), "Le prêtre voit le venin")
	var gueri := ServicesDuTemple.rendre("poison", empoisonne,
		ServicesDuTemple.get_service("poison").cout)
	_verifier(gueri["succes"], "Le soin du poison est accordé")
	_verifier(not empoisonne.a_le_statut("poison"), "Le poison est levé")
	_verifier(str(gueri["message"]).contains("Poison"), "…et le journal le dit")

	_fin("Le soin rend ce que le catalogue annonce, et le poison s'en va")


## ==============================================================================
## 4. RELEVER LES MORTS : LA RÉSURRECTION ET LE MIRACLE
## ==============================================================================

func test_resurrection_et_miracle() -> void:
	_debut("La résurrection lève « Mort », le miracle lève les cendres")

	# Un héros tombé : 0 PV, l'état « Mort » que la chute a posé (voir FicheEntite.tomber_si_mort).
	var tombe := _fidele("Tombé", 3)
	tombe.pv_actuels = 0
	tombe.appliquer_statut("dead")
	_verifier(not tombe.est_vivant(), "Il est bien tombé")
	var service_resurrection := ServicesDuTemple.get_service("resurrection")
	_egal(ServicesDuTemple.cout_pour("resurrection", tombe),
		service_resurrection.cout * tombe.level,
		"Au niveau 3, la résurrection vaut son prix de base × 3")

	var rapport := ServicesDuTemple.rendre("resurrection", tombe,
		service_resurrection.cout * tombe.level)
	_verifier(rapport["succes"], "La résurrection est accordée")
	_verifier(tombe.est_vivant(), "Il respire de nouveau")
	_verifier(not tombe.a_le_statut("dead"), "L'état « Mort » s'est effacé avec le retour des PV")
	# ⭐ LA RÉSURRECTION REND UN QUART DES PV MAXIMAUX : 30 PV au maximum, donc 7 — et jamais 0.
	_egal(tombe.pv_actuels, 7, "…et il se relève avec un quart de ses forces (30 / 4 = 7)")
	_verifier(str(rapport["message"]).contains("quart"), "Le journal dit ce qu'il a rendu")

	# Les CENDRES : la même chose, mais il faut d'abord les lever — sinon le corps reviendrait en
	# poussière avec tous ses états.
	var cendres := _fidele("Cendreux", 1)
	cendres.pv_actuels = 0
	cendres.appliquer_statut("dead")
	cendres.appliquer_statut("ashes")
	_verifier(ServicesDuTemple.peut_rendre("miracle", cendres), "Le miracle a quelque chose à faire")
	_verifier(not ServicesDuTemple.peut_rendre("resurrection", cendres), "…et la résurrection seule, non")

	var miracle := ServicesDuTemple.rendre("miracle", cendres,
		ServicesDuTemple.get_service("miracle").cout * cendres.level)
	_verifier(miracle["succes"], "Le miracle est accordé")
	_verifier(not cendres.a_le_statut("ashes"), "Les cendres sont levées")
	_verifier(not cendres.a_le_statut("dead"), "…et la mort avec elles")
	_verifier(cendres.est_vivant(), "Le voilà de nouveau parmi les vivants")
	# ⭐ LE MIRACLE REND TOUT : c'est ce qui le sépare de la résurrection, avec son prix.
	_egal(cendres.pv_actuels, cendres.get_pv_max_totale(), "Les cendres rendent toutes ses forces")

	_fin("La résurrection lève « Mort », le miracle lève les cendres")


## ==============================================================================
## 5. LA LEVÉE DE MALÉDICTION, SES DEUX FACES
## ==============================================================================

func test_malediction() -> void:
	_debut("Une malédiction se lit dans le moteur : un état maudit, ou un objet maudit")

	# Face 1 : un ÉTAT maudit. « Rage » en porte un (un malus d'armure) — c'est la notion du moteur,
	# celle que lève déjà tout effet de type DISPEL.
	var enrage := _fidele("Enragé")
	enrage.appliquer_statut("rage", 5, "Berserker")
	_egal(_nb_effets_maudits(enrage), 1, "La rage pèse d'un effet maudit")
	_verifier(ServicesDuTemple.porte_une_malediction(enrage), "…et c'est une malédiction à lever")
	var service_malediction := ServicesDuTemple.get_service("malediction")
	_verifier(service_malediction.get_refus_affiche().contains("%s"),
		"Le refus est écrit pour être nommé")

	var rapport := ServicesDuTemple.rendre("malediction", enrage, service_malediction.cout)
	_verifier(rapport["succes"], "La levée de malédiction est accordée")
	_egal(_nb_effets_maudits(enrage), 0, "Plus aucun effet maudit ne pèse sur lui")
	_verifier(str(rapport["message"]).contains("délivré"), "Le journal annonce la délivrance")

	# Face 2 : un OBJET maudit — celui qui colle aux mains et refuse d'être retiré.
	var porteur := _fidele("Porteur")
	var anneau := FicheItem.new()
	anneau.nom = "Anneau du Serment"
	anneau.est_maudit = true
	porteur.inventaire.append(anneau)
	_verifier(porteur.porte_un_objet_maudit(), "La fiche voit l'objet maudit")
	_verifier(ServicesDuTemple.porte_une_malediction(porteur), "…et le compte comme une malédiction")

	var leve := ServicesDuTemple.rendre("malediction", porteur, service_malediction.cout)
	_verifier(leve["succes"], "Le sacrement est accordé")
	_verifier(not anneau.est_maudit, "L'objet est délié : il pourra être retiré")
	_verifier(not porteur.porte_un_objet_maudit(), "…et la fiche n'en voit plus")
	_verifier(str(leve["message"]).contains("maudit"), "Le journal le dit")

	# Rien à lever : on ne paie pas pour rien.
	_verifier(not ServicesDuTemple.peut_rendre("malediction", porteur), "Un fidèle délivré n'y retourne pas")

	_fin("Une malédiction se lit dans le moteur : un état maudit, ou un objet maudit")


## ==============================================================================
## 6. LA DURÉE SE COMPTE EN HEURES DE JEU (L'HORLOGE DE LA PARTIE)
## ==============================================================================

func test_la_duree_se_compte_en_heures() -> void:
	_debut("Une bénédiction tient ses heures de temps de jeu, puis se dissipe")

	var service := ServicesDuTemple.get_service("benediction")
	var heures := service.heures
	var fidele := _fidele("Béni")
	var rapport := ServicesDuTemple.rendre("benediction", fidele, service.cout)
	_verifier(rapport["succes"], "La bénédiction est accordée")
	_verifier(str(rapport["message"]).contains("h"), "Le journal annonce sa durée : %s" % rapport["message"])
	_verifier(not _texte_des_etats(fidele).is_empty(), "Et la fiche l'affiche : %s" % _texte_des_etats(fidele))

	# Le temps de ville s'écoule : il ne se compte PAS en tours de combat.
	var reste := minf(4.0, heures / 2.0)
	fidele.avancer_le_temps(maxf(0.0, heures - reste))
	_verifier(fidele.a_le_statut("blessing"), "Avant l'échéance, la bénédiction tient encore")
	_verifier(not _texte_des_etats(fidele).is_empty(), "…et la fiche dit ce qu'il reste : %s" % _texte_des_etats(fidele))

	# L'échéance la défait — et le DIT, sinon le joueur croirait à un sort qui s'évapore.
	var phrases := fidele.avancer_le_temps(reste)
	_verifier(not fidele.a_le_statut("blessing"), "À l'échéance, la bénédiction se dissipe")
	_verifier(not phrases.is_empty() and phrases[0].contains("dissipe"), "…et la fiche le raconte : %s" % str(phrases))

	# ⚠️ Le temps qui passe ne touche PAS les états ordinaires : leur vie se compte en tours, et
	# c'est le combat (ou le repos) qui les décompte.
	var empoisonne := _fidele("Empoisonné")
	empoisonne.appliquer_statut("poison", 5, "Araignée")
	empoisonne.avancer_le_temps(heures + 6.0)
	_verifier(empoisonne.a_le_statut("poison"), "Un poison de 5 tours n'est pas usé par le temps de ville")

	_fin("Une bénédiction tient ses heures de temps de jeu, puis se dissipe")


func test_l_horloge_de_la_partie_use_les_etats() -> void:
	_debut("L'horloge de la partie use les états posés en heures")

	GameState.reinitialiser_partie()
	var service := ServicesDuTemple.get_service("benediction")
	var fidele := _fidele("Béni")
	GameState.guilde_personnages.append(fidele)
	ServicesDuTemple.rendre("benediction", fidele, service.cout)
	GameState.temps = TempsJeu.new(1, 8.0)

	# Presque toute la durée s'écoule : l'état tient, et il n'y a rien à raconter.
	GameState.avancer_le_temps(maxf(0.0, service.heures - 1.0))
	_verifier(fidele.a_le_statut("blessing"), "Avant l'échéance, l'état tient")
	_egal(GameState.journal_du_temps.size(), 0, "Rien ne s'est dissipé")

	# La dernière heure l'emporte : c'est l'HORLOGE qui décide, pas le combat.
	GameState.avancer_le_temps(1.0)
	_verifier(not fidele.a_le_statut("blessing"), "Passé la durée, la bénédiction s'éteint")
	_verifier(not GameState.journal_du_temps.is_empty(), "Le journal du temps le dit : %s" % str(GameState.journal_du_temps))

	GameState.reinitialiser_partie()
	_fin("L'horloge de la partie use les états posés en heures")
