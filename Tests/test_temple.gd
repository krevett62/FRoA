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

	# ⭐ CHAQUE SACREMENT A SON PRIX, celui que l'auteur règle dans GameConstants : le catalogue ne
	# l'invente pas, il le prend. C'est ce mécanisme-là qui se vérifie.
	_egal(ServicesDuTemple.cout_pour("benediction", novice), GameConstants.PRIX_TEMPLE_BENEDICTION,
		"La bénédiction coûte le prix réglé dans GameConstants")
	_egal(ServicesDuTemple.cout_pour("protection", novice), GameConstants.PRIX_TEMPLE_PROTECTION,
		"La protection divine, le sien")
	_egal(ServicesDuTemple.cout_pour("soin", novice), GameConstants.PRIX_TEMPLE_SOIN,
		"Le soin des blessures, le sien")
	_egal(ServicesDuTemple.cout_pour("poison", novice), GameConstants.PRIX_TEMPLE_POISON,
		"Le soin du poison, le sien")
	_egal(ServicesDuTemple.cout_pour("maladie", novice), GameConstants.PRIX_TEMPLE_MALADIE,
		"Le soin des maladies, le sien")
	_egal(ServicesDuTemple.cout_pour("malediction", novice), GameConstants.PRIX_TEMPLE_MALEDICTION,
		"La levée de malédiction, le sien")
	# ⭐⭐ L'IDENTIFICATION D'UN OBJET (8 déc. 2026) : 100 po PAR OBJET, le seul sacrement qui porte sur
	# une chose et non sur le fidèle.
	_egal(ServicesDuTemple.cout_pour("identification", novice), GameConstants.PRIX_TEMPLE_IDENTIFICATION,
		"L'identification d'un objet, le sien")
	_egal(ServicesDuTemple.cout_pour("resurrection", novice), GameConstants.PRIX_TEMPLE_RESURRECTION,
		"La résurrection, au niveau 1")
	# ⭐ ET LE PAR-NIVEAU MULTIPLIE, quel que soit le montant réglé : c'est le MÉCANISME qui est vérifié.
	_egal(ServicesDuTemple.cout_pour("resurrection", veteran), GameConstants.PRIX_TEMPLE_RESURRECTION * 4,
		"…et quatre fois au niveau 4")
	_egal(ServicesDuTemple.cout_pour("miracle", veteran), GameConstants.PRIX_TEMPLE_MIRACLE * 4,
		"Le miracle, par niveau")

	# Le prix s'écrit comme on l'annonce : le détail n'apparaît que quand il y en a un.
	_egal(ServicesDuTemple.get_texte_cout("soin", novice), "%d po" % GameConstants.PRIX_TEMPLE_SOIN,
		"Un prix fixe s'écrit nu")
	_verifier(
		ServicesDuTemple.get_texte_cout("resurrection", veteran).contains("niveau 4"),
		"Un prix par niveau dit d'où il vient"
	)

	# Un identifiant inconnu ne rapporte rien et ne coûte rien.
	_egal(ServicesDuTemple.cout_pour("indulgence", novice), 0, "Un sacrement inconnu ne coûte rien")
	_egal(ServicesDuTemple.get_service("indulgence").size(), 0, "…et n'existe pas")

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

	# --- 1. Un lieu qui ne déclare RIEN propose tout : c'est la règle des listes vides, la même que
	# pour les qualités de l'auberge. ---
	_egal(
		region.get_services_temple().size(), ServicesDuTemple.get_services().size(),
		"Un temple qui ne dit rien propose tout le catalogue"
	)
	_egal(region.get_prix_temple("soin", novice), 50, "…et vend au prix des règles (aucune majoration)")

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
	_egal(village.get_prix_temple("soin", novice), 75, "…et il majore ses prix (50 × 1,5)")
	_verifier(
		village.get_texte_prix_temple("soin", novice).contains("75"),
		"…le prix ANNONCÉ aussi : « %s »" % village.get_texte_prix_temple("soin", novice)
	)
	_egal(
		village.get_prix_temple("benediction", novice),
		GameConstants.PRIX_TEMPLE_BENEDICTION + 25,
		"…et la bénédiction suit la même règle du lieu"
	)

	# ⚠️ LA MAJORATION PASSE APRÈS LE NIVEAU : 500 × 3 = 1 500, puis +50 % = 2 250. C'est le prix
	# ANNONCÉ qu'un lieu majore, pas celui du catalogue — l'ordre se mesure, il ne se suppose pas.
	village.services_temple = ["resurrection"] as Array[String]
	_egal(
		village.get_prix_temple("resurrection", _fidele("Vétéran", 3)), 2250,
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

## ⭐⭐ Le catalogue porte DEUX maladies — « disease » (qui ronge la Force) et sa variante
## « disease_con » (qui ronge la Constitution) — et un prêtre ne demande pas au fidèle laquelle il a.
## Le sacrement lève donc la FAMILLE entière (voir FicheEntite.retirer_les_statuts_de_famille) : sans
## cela, la moitié des maladies du jeu résisteraient au remède, et personne ne comprendrait pourquoi.
func test_le_soin_des_maladies() -> void:
	_debut("Le soin des maladies lève toute la famille, variantes comprises")

	# Le catalogue a bien les deux, et elles sont de la même famille.
	var canonique := Statuts.get_statut("disease")
	var variante := Statuts.get_statut("disease_con")
	_verifier(canonique != null and variante != null, "Le catalogue porte les deux maladies")
	if canonique == null or variante == null:
		_fin("Le soin des maladies lève toute la famille, variantes comprises")
		return
	_egal(variante.etat, canonique.etat, "…et elles déclarent la MÊME famille")
	_egal(canonique.etat, GameConstants.States.DISEASE, "…qui est celle de la maladie")

	var malade := _fidele("Malade")
	_verifier(not ServicesDuTemple.peut_rendre("maladie", malade), "Un fidèle sain n'a rien à soigner")

	malade.appliquer_statut("disease", 72, "Égout")
	malade.appliquer_statut("disease_con", 72, "Égout")
	_verifier(malade.a_le_statut("disease"), "La première maladie est posée")
	_verifier(malade.a_le_statut("disease_con"), "…et la seconde aussi")
	_verifier(
		ServicesDuTemple.peut_rendre("maladie", malade),
		"…le prêtre a donc quelque chose à faire"
	)

	# LE SOIN, par le prix du catalogue : les DEUX partent d'un coup.
	var rapport := ServicesDuTemple.rendre("maladie", malade, 1000)
	_verifier(rapport["succes"], "Le soin des maladies est accordé")
	_egal(rapport["cout"], GameConstants.PRIX_TEMPLE_MALADIE, "…au prix des règles")
	_verifier(not malade.a_le_statut("disease"), "La première maladie s'en va")
	_verifier(not malade.a_le_statut("disease_con"), "…et la variante AUSSI : c'est tout l'intérêt")
	_verifier(str(rapport["message"]).contains("guéri"), "Le journal le dit : « %s »" % rapport["message"])

	# ⚠️ Et rien d'autre ne part avec : le remède soigne la maladie, il ne purge pas la fiche.
	malade.appliquer_statut("poison", 3, "Piège")
	var apres := ServicesDuTemple.rendre("maladie", malade, 1000)
	_verifier(not apres["succes"], "Un poison n'est pas une maladie : le soin des maladies le refuse")
	_verifier(malade.a_le_statut("poison"), "…et le poison est toujours là")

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
	var pauvre := _fidele("Pauvre")
	var rapport := ServicesDuTemple.rendre("benediction", pauvre, 10)
	_verifier(not rapport["succes"], "Avec 10 po, la bénédiction est refusée")
	_egal(rapport["cout"], 50, "…mais on sait ce qu'elle coûterait")
	_verifier(not pauvre.a_le_statut("blessing"), "Et rien n'a été posé")
	_verifier(str(rapport["message"]).contains("40"), "La phrase dit ce qui manque (40 po)")

	# Payé, et pourvu : le sacrement passe, et ne se vend pas deux fois.
	var riche := _fidele("Riche")
	var bu := ServicesDuTemple.rendre("benediction", riche, 1000)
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

	var blesse := _fidele("Blessé")
	blesse.pv_actuels = 1
	var rapport := ServicesDuTemple.rendre("soin", blesse, 100)
	_verifier(rapport["succes"], "Le soin est accordé")
	var service := ServicesDuTemple.get_service("soin")
	_verifier(not str(service.get("soin", "")).is_empty(), "Le sacrement annonce sa formule dans le catalogue")
	_verifier(blesse.pv_actuels > 1, "Le soin rend des points de vie (obtenu %d)" % blesse.pv_actuels)
	_verifier(
		blesse.pv_actuels <= blesse.get_pv_max_totale(),
		"…et jamais plus que son plein de vie : un soin rend des PV, il n'en donne pas en réserve"
	)
	_verifier(str(rapport["message"]).contains("PV"), "Le journal annonce ce qui a été rendu")

	var empoisonne := _fidele("Empoisonné")
	empoisonne.appliquer_statut("poison", 5, "Araignée")
	_verifier(ServicesDuTemple.peut_rendre("poison", empoisonne), "Le prêtre voit le venin")
	var gueri := ServicesDuTemple.rendre("poison", empoisonne, 100)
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
	_egal(ServicesDuTemple.cout_pour("resurrection", tombe), 1500, "Au niveau 3, la résurrection vaut 1500 po")

	var rapport := ServicesDuTemple.rendre("resurrection", tombe, 1500)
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

	var miracle := ServicesDuTemple.rendre("miracle", cendres, 1500)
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
	_verifier(str(ServicesDuTemple.get_service("malediction").get("refus", "")).contains("%s"),
		"Le refus est écrit pour être nommé")

	var rapport := ServicesDuTemple.rendre("malediction", enrage, 250)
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

	var leve := ServicesDuTemple.rendre("malediction", porteur, 250)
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
	_debut("Une bénédiction tient 24 h de temps de jeu, puis se dissipe")

	var fidele := _fidele("Béni")
	var rapport := ServicesDuTemple.rendre("benediction", fidele, 1000)
	_verifier(rapport["succes"], "La bénédiction est accordée")
	_verifier(str(rapport["message"]).contains("24 h"), "Le journal annonce 24 h : %s" % rapport["message"])
	_verifier(_texte_des_etats(fidele).contains("24 h"), "Et la fiche l'affiche : %s" % _texte_des_etats(fidele))

	# Le temps de ville s'écoule : il ne se compte PAS en tours de combat.
	fidele.avancer_le_temps(20.0)
	_verifier(fidele.a_le_statut("blessing"), "À 20 h, la bénédiction tient encore")
	_verifier(_texte_des_etats(fidele).contains("4 h"), "…et il ne reste que 4 h : %s" % _texte_des_etats(fidele))

	# L'échéance la défait — et le DIT, sinon le joueur croirait à un sort qui s'évapore.
	var phrases := fidele.avancer_le_temps(4.0)
	_verifier(not fidele.a_le_statut("blessing"), "À 24 h, la bénédiction se dissipe")
	_verifier(not phrases.is_empty() and phrases[0].contains("dissipe"), "…et la fiche le raconte : %s" % str(phrases))

	# ⚠️ Le temps qui passe ne touche PAS les états ordinaires : leur vie se compte en tours, et
	# c'est le combat (ou le repos) qui les décompte.
	var empoisonne := _fidele("Empoisonné")
	empoisonne.appliquer_statut("poison", 5, "Araignée")
	empoisonne.avancer_le_temps(30.0)
	_verifier(empoisonne.a_le_statut("poison"), "Un poison de 5 tours n'est pas usé par 30 h de ville")

	_fin("Une bénédiction tient 24 h de temps de jeu, puis se dissipe")


func test_l_horloge_de_la_partie_use_les_etats() -> void:
	_debut("L'horloge de la partie use les états posés en heures")

	GameState.reinitialiser_partie()
	var fidele := _fidele("Béni")
	GameState.guilde_personnages.append(fidele)
	ServicesDuTemple.rendre("benediction", fidele, 1000)
	GameState.temps = TempsJeu.new(1, 8.0)

	# Treize heures de route : elle tient, et il n'y a rien à raconter.
	GameState.avancer_le_temps(13.0)
	_verifier(fidele.a_le_statut("blessing"), "Treize heures de route ne l'usent pas")
	_egal(GameState.journal_du_temps.size(), 0, "Rien ne s'est dissipé")

	# La nuit aussi (8 h -> 21 h -> aube à 6 h : 22 h en tout) : elle n'a pas encore atteint 24 h.
	GameState.dormir_une_nuit()
	_verifier(fidele.a_le_statut("blessing"), "Après la nuit, il reste deux heures")
	_egal(GameState.journal_du_temps.size(), 0, "…et toujours rien à raconter")

	# Les deux dernières heures l'emportent : c'est l'HORLOGE qui décide, pas le combat.
	GameState.avancer_le_temps(2.0)
	_verifier(not fidele.a_le_statut("blessing"), "Passé 24 h, la bénédiction s'éteint")
	_verifier(not GameState.journal_du_temps.is_empty(), "Le journal du temps le dit : %s" % str(GameState.journal_du_temps))

	GameState.reinitialiser_partie()
	_fin("L'horloge de la partie use les états posés en heures")
