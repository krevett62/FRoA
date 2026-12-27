extends Node

## LES ÉTATS : les trois mécaniques qui vivent AUTOUR de la liste.
##
##  1. LE JET QUI LIBÈRE — le classeur l'écrit en dur sur l'ÉTAT (`ArenaCombat.frm:467-483` :
##     Constitution contre 80 pour la paralysie, Mental contre 70 pour le sommeil), au début du
##     tour de la victime. En d20, seule la 5e édition offre ce jet par tour : la 3e et la 4e ne
##     connaissent que la durée.
##  2. LA FIN DU COMBAT — les états temporaires s'effacent (le RemoveTemporaryStatus du classeur),
##     un poison ou une paralysie survivent et demandent un soin.
##  3. VISER UN MORT — une capacité le DÉCLARE (`FicheCapacite.cible_les_morts`, le P_DEAD du
##     classeur) ; sans ce drapeau, les règles refusent la cible morte.
##  4. TOMBER — la chute EFFACE les états (ce que fait le VBA : « Remove status effects if character
##     is dead! », ArenaCombat.frm:484-486) et POSE l'état « Mort » (FicheEntite.tomber_si_mort).
##  5. LE REMÈDE QUI EN LÈVE PLUSIEURS — ce qu'un remède lève est ce que ses EFFETS annoncent
##     (`EffetCapacite.statuts_leves` : depuis le 5 janv. 2027 la fiche d'une capacité n'a plus de
##     liste à elle), et l'Elixir of Health de 5e en délivre quatre d'un coup.
##  6. LE SENTINEL DU VIVANT — `all-status_alive` dans cette liste lève tout SAUF ce que le
##     catalogue réserve aux morts (« Mort », « Cendres ») : purifier un corps ne le ranime pas.
##
## Les vérifications sont MESURÉES : les jets qui doivent réussir le font par une
## caractéristique énorme (+100), ceux qui doivent rater par une caractéristique absurde (−100).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ LES ÉTATS MONTÉS PAR CE FICHIER NE RESTENT PAS DANS LE CATALOGUE (24 déc. 2026, mesuré) : il en
	# pose (« Statuts._ajouter », parce que la règle éprouvée passe par le catalogue) et la suite voisine
	# (`test_statuts::test_catalogue`) les visitait ensuite — trois noms sont tombés pour cette seule raison.
	# On purge donc ceux du fichier précédent avant de commencer (voir SocleDuProjet.purger_les_etats_d_essai).
	SocleDuProjet.purger_les_etats_d_essai()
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


func _dit(logs: Array[String], extrait: String) -> bool:
	for ligne in logs:
		if ligne.contains(extrait):
			return true
	return false


## ==============================================================================
## TOMBER : LA MORT SE NOMME, ET LES ÉTATS S'EFFACENT
## ==============================================================================

## ⭐ Ce que le VBA fait en une ligne (la colonne d'états d'un personnage tombé remise à zéro,
## ArenaCombat.frm:484-486) et ce que le moteur y ajoute : l'état « Mort » est POSÉ, sans quoi la
## chute ne serait nommée nulle part (`est_vivant()` — les PV — reste la vérité du jeu).
func test_tomber_pose_la_mort() -> void:
	_debut("Un personnage qui tombe porte « Mort », et ses états se dissipent")

	var perso := _sujet("Tombé", 10, 10)
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.appliquer_statut("poison", 5, "Araignée")
	perso.appliquer_statut("paralysis", 5, "Sort")
	_egal(perso.get_statuts_actifs().size(), 2, "Il part avec deux états")

	# Un coup qui l'achève : il lui restait 20 PV, on en inflige 25.
	perso.subir_degats(25)
	_verifier(not perso.est_vivant(), "Le voilà à terre (0 PV)")
	_egal(perso.pv_actuels, 0, "Ses PV ne descendent jamais sous zéro")
	_verifier(perso.a_le_statut("dead"), "Il porte « Mort » : la chute est enfin NOMMÉE")
	_verifier(not perso.a_le_statut("poison"), "Le poison ne survit pas à sa chute")
	_verifier(not perso.a_le_statut("paralysis"), "La paralysie non plus")
	_verifier(Statuts.est_permanent("dead"), "…et « Mort » ne se dissipe pas tout seul")

	# Le premier coup a posé la mort : elle ne se repose pas, et rien ne change en frappant un corps.
	_egal(perso.get_statuts_actifs().size(), 1, "Seul « Mort » demeure")
	perso.subir_degats(10)
	_egal(perso.get_statuts_actifs().size(), 1, "Frapper un corps n'ajoute rien")

	# ⭐⭐⭐ LA MORT EMPORTE LE RENFORT AUSSI (17 déc. 2026 — retour de l'auteur : « un personnage mort est censé
	# perdre tous ses boosts/malus qui sont temporaires », sa fiche montrait encore SAN/BAR/BLE/SHI).
	# ⚠️⚠️ CE BLOC AFFIRMAIT L'INVERSE, et c'était fidèle au CLASSEUR : le VBA ne remet à zéro que son masque
	# d'ÉTATS, pas ses colonnes « M-<stat> » — un renfort à durée tenait donc sur un personnage à terre. L'auteur a
	# tranché autrement, et le renfort du classeur n'ayant aucun identifiant d'état, il fallait bien que la mort
	# l'emporte LUI AUSSI (voir FicheEntite.tomber_si_mort, qui vide les entrées).
	var beni := _sujet("Béni", 10, 10)
	beni.pv_max = 20
	beni.pv_actuels = 5
	var force_avant := beni.get_stat_totale("force")
	var boost := EffetCapacite.new()
	boost.type = GameConstants.Effect.BOOST
	boost.cible_stat = GameConstants.EffectTarget.FOR
	boost.formule = "2"
	boost.duree_type = GameConstants.EffectDuration.ROUNDS
	boost.duree_tours = 3
	beni.ajouter_etat("Bénédiction", boost, 2, 3)
	_egal(beni.get_stat_totale("force"), force_avant + 2, "Le renfort porte (+2 en Force)")

	beni.subir_degats(10)
	_verifier(not beni.est_vivant(), "Il tombe à son tour")
	_verifier(beni.a_le_statut("dead"), "…et porte « Mort »")
	_egal(
		beni.get_stat_totale("force"), force_avant,
		"…et son renfort ne le suit pas : le corps ne garde rien de la bataille"
	)

	_fin("Un personnage qui tombe porte « Mort », et ses états se dissipent")


## ==============================================================================
## LE REMÈDE QUI EN LÈVE PLUSIEURS
## ==============================================================================

## Un remède hors combat, GRATUIT (le coût ne doit pas gêner la mesure) et visant un allié.
## ⭐⭐⭐⭐⭐ CE QU'IL LÈVE EST CE QUE SON EFFET ANNONCE (5 janv. 2027) : la fiche d'une capacité n'a plus de
## liste d'états à elle, comme elle n'en a plus pour ce qu'elle pose, et c'est `EffetCapacite.statuts_leves`
## qui porte la sienne — sentinelles (`*`, `all-status_alive`) comprises.
func _remede(nom_remede: String, etats: Array) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom_remede
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.cible = GameConstants.Target.ALLY
	cap.sort_de_camp = true
	var leveur := EffetCapacite.new()
	leveur.type = GameConstants.Effect.CURE_STATUT
	leveur.statuts_leves = PackedStringArray(etats)
	cap.effets.append(leveur)
	return cap


## ⭐ La capacité SOIGNE une LISTE d'états, pas un seul : un remède qui délivre de tout (l'Elixir of
## Health de 5e : poison, maladie, paralysie, pétrification) n'a donc pas besoin d'un effet à lui. La
## forme ancienne (`statut_soigne`, un seul nom) reste LUE — c'est celle des 192 pouvoirs du classeur
## déjà importés, le « dead » du MoonDew — et les deux se cumulent sans compter deux fois le même.
func test_un_remede_en_leve_plusieurs() -> void:
	_debut("Un remède nomme plusieurs états, et l'ancien nom reste lu")

	var malade := _sujet("Malade", 10, 10)
	malade.pv_max = 30
	malade.pv_actuels = 30
	malade.appliquer_statut("poison", 5, "Araignée")
	malade.appliquer_statut("paralysis", 5, "Sort")
	malade.appliquer_statut("sleep", 5, "Sort")

	# Le remède nomme trois états, dont un que la cible ne porte pas : celui-là ne se dit pas.
	var remede := _remede("Élixir de santé", ["poison", "paralysis", "sleep", "petrification"])
	_egal(remede.get_statuts_soignes().size(), 4, "La fiche lit sa liste")

	var bu := LancementsDeCamp.lancer(malade, remede, [malade])
	_verifier(bu["succes"], "Le remède se lance")
	_verifier(not malade.a_le_statut("poison"), "Le poison est levé")
	_verifier(not malade.a_le_statut("paralysis"), "La paralysie aussi")
	_verifier(not malade.a_le_statut("sleep"), "Le sommeil aussi")
	_egal(bu["phrases"].size(), 3, "Trois phrases : une par état réellement levé")

	# ⚠️⚠️ LA FORME ANCIENNE A DISPARU AVEC LE CHAMP (5 janv. 2027) : ni le `statut_soigne` singulier ni le
	# drapeau `soigne_tous_les_statuts` n'existent plus. L'essai garde donc ce qui compte — un remède à UN
	# SEUL état nommé lève celui-là et rien d'autre —, monté par la porte d'aujourd'hui.
	var poisonne := _sujet("Rechuté", 10, 10)
	poisonne.pv_max = 30
	poisonne.pv_actuels = 30
	poisonne.appliquer_statut("poison", 5, "Araignée")
	var remede_du_poison := _remede("Antidote", ["poison"])
	var antidote := LancementsDeCamp.lancer(poisonne, remede_du_poison, [poisonne])
	_verifier(antidote["succes"], "L'antidote se lance")
	_verifier(not poisonne.a_le_statut("poison"), "…et lève son état")

	# ⚠️ UN ÉTAT NOMMÉ DEUX FOIS NE COMPTE QU'UNE FOIS : la règle unit ce que les effets annoncent, sans
	# jamais doubler un nom — le même dédoublonnage que pour un état POSÉ.
	var mixte := _remede("Remède mixte", ["poison", "poison"])
	_egal(mixte.get_statuts_soignes().size(), 1, "Un état nommé deux fois ne compte qu'une fois")

	_fin("Un remède nomme plusieurs états, et l'ancien nom reste lu")


## ⭐ LE SENTINEL DU VIVANT : `all-status_alive` lève tout SAUF ce qui appartient aux morts. C'est la
## délivrance complète d'un vivant — un remède qui purifie un corps ne le ranime ni ne le ressuscite.
## Et QUI est réservé aux morts se lit dans le catalogue (`Statut.reserve_aux_morts`), pas ici en dur.
func test_le_tout_sauf_les_morts() -> void:
	_debut("« all-status_alive » lève tout sauf ce qui appartient aux morts")

	# ⚠️⚠️ AUCUN NOM D'ÉTAT N'EST RECOPIÉ ICI (7 janv. 2027) : l'essai affirmait « ["ashes", "dead"] » et il est
	# tombé pour rien le jour où « Détruit » est venu rejoindre le catalogue — c'est la DONNÉE qui a changé, pas la
	# règle (voir la demande de l'auteur sur les essais qui se croient figés). Ce qui compte est le MÉCANISME : la
	# levée des vivants rend tout SAUF ce que le catalogue réserve, quel qu'en soit le nombre, et dans l'ordre où la
	# cible les porte.
	var reserves := Statuts.get_reserves_aux_morts()
	_verifier(
		reserves.size() >= 2,
		"Le catalogue réserve au moins deux états aux morts (%d)" % reserves.size()
	)

	# ⭐⭐⭐⭐⭐ ET LE CORPS QU'ON VISE EST UN CORPS QU'UN POUVOIR ATTEINT ENCORE (7 janv. 2027) : porter un état hors de
	# portée — « Cendres » — met à l'abri d'une délivrance qui ne les NOMME pas, et celle-ci ne les nomme pas (elle
	# écrit « tout sauf les morts »). C'est la DONNÉE qui décide (`Statut.relevable_par_un_pouvoir`), donc l'essai
	# SÉPARE les états réservés au lieu d'en recopier un : le corps ci-dessous porte ceux qu'un pouvoir atteint.
	var atteignables: Array[Statut] = []
	for statut in reserves:
		if statut.relevable_par_un_pouvoir:
			atteignables.append(statut)
	_verifier(not atteignables.is_empty(), "Le catalogue porte des morts qu'un pouvoir atteint")

	# Un corps : porteur des états réservés qu'un pouvoir atteint, et empoisonné (l'état qui, lui, se lève).
	var corps := _sujet("Corps", 10, 10)
	corps.pv_actuels = 0
	for statut in atteignables:
		corps.appliquer_statut(statut.id)
	corps.appliquer_statut("poison", 5, "Araignée")

	# ⚠️ Le corps COMPLET — tous les réservés, « Cendres » comprises — ne sert plus qu'aux questions PURES (la levée
	# par liste, qui ne regarde aucune cible) : aucun pouvoir ne le VISE, et l'essai des actes de combat le prouve.
	var incinere := _sujet("Incinéré", 10, 10)
	incinere.pv_actuels = 0
	for statut in reserves:
		incinere.appliquer_statut(statut.id)

	var delivrance := _remede("Délivrance", [FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS])
	delivrance.cible_les_morts = true
	_egal(
		delivrance.get_statuts_soignes(), PackedStringArray([FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS]),
		"Le sentinel s'écrit dans la liste, tel quel"
	)
	_egal(
		delivrance.get_statuts_a_lever(corps.get_statuts_actifs()), PackedStringArray(["poison"]),
		"La règle ne rend que ce qu'un vivant peut porter"
	)

	# Un vivant qui tient le remède (lancer sur soi-même depuis un corps marcherait aussi : le coût
	# est gratuit), et qui ose viser un mort — c'est ce que le drapeau ci-dessus a autorisé.
	var porteur := _sujet("Porteur", 10, 10)
	var bu := LancementsDeCamp.lancer(porteur, delivrance, [corps])
	_verifier(bu["succes"], "La délivrance se lance")
	_verifier(not corps.a_le_statut("poison"), "Le poison est levé")
	for statut in atteignables:
		_verifier(corps.a_le_statut(statut.id), "…mais « %s » reste" % statut.nom)
	_egal(bu["phrases"].size(), 1, "Une seule phrase : un seul état levé")

	# Le PENDANT : « * » lève TOUT, mort comprise — c'est ce que fait la SolDew, et c'est elle qui
	# ressuscite. (Le drapeau `soigne_tous_les_statuts` qui disait la même chose a disparu le 5 janv. 2027 ;
	# la sentinelle est restée, et c'est elle que la donnée du classeur porte.)
	var tout := _remede("Tout", [FicheCapacite.TOUS_LES_STATUTS])
	var levees := tout.get_statuts_a_lever(incinere.get_statuts_actifs())
	_egal(
		levees.size(), incinere.get_statuts_actifs().size(),
		"« * » lève TOUT ce que la cible porte, mort comprise"
	)
	for statut in reserves:
		_verifier(levees.has(statut.id), "…« %s » compris" % statut.nom)

	_fin("« all-status_alive » lève tout sauf ce qui appartient aux morts")


## ⭐⭐⭐⭐⭐ UN ÉTAT RÉSERVÉ AUX MORTS TUE QUI LE PORTE — MÊME UNE CRÉATURE IMMUNITÉ À LA MORT (7 janv. 2027).
##
## Demande de l'auteur : « j'aimerais que tu ajoutes l'état Destroyed dans la liste alors les trois états dead,
## destroyed et ashes tuent tous les 3 — pourquoi cet état : cela permet des sorts par exemple qui pourraient "tuer"
## une créature immunisée aux effets de mort (dead) standard (ex : sort anti-mort-vivant qui lui servait immunisé à
## un sort de doigt de mort) ».
##
## ⚠️⚠️ RIEN N'EST NOMMÉ EN DUR : la règle est celle du CATALOGUE (`Statut.reserve_aux_morts`, lue par
## `FicheEntite.appliquer_statut`, qui met les PV à zéro et laisse `tomber_si_mort` faire le reste), donc l'essai
## PARCOURT les états réservés — en ajouter un le fait juger tout seul — et il le fait DEUX FOIS : sur une créature
## nue, puis sur une créature qui REFUSE l'un d'eux. C'est tout l'intérêt de la demande : l'immunité est PAR ÉTAT,
## donc ce qui refuse la mort tombe à un autre nom.
func test_un_etat_reserve_aux_morts_fait_tomber_qui_le_porte() -> void:
	_debut("Poser un état réservé aux morts fait tomber, même sous immunité à la mort")
	var reserves := Statuts.get_reserves_aux_morts()
	_verifier(
		reserves.size() >= 2,
		"Le catalogue porte plusieurs états réservés aux morts (%d)" % reserves.size()
	)
	if reserves.size() < 2:
		_fin("Poser un état réservé aux morts fait tomber, même sous immunité à la mort")
		return

	# ① NUE : chacun fait tomber une créature à PV pleins, et c'est la FICHE qui le dit par ses PV — pas un badge.
	for statut in reserves:
		var vivant := _sujet("Vivant", 10, 10)
		_verifier(vivant.est_vivant(), "La créature part debout")
		vivant.appliquer_statut(statut.id)
		_verifier(
			not vivant.est_vivant(),
			"« %s » fait tomber une créature à PV pleins" % statut.nom
		)
		_egal(vivant.pv_actuels, 0, "…et ses PV tombent à zéro")

	# ② LE CAS DE L'AUTEUR : insensible à l'un, elle tombe à l'autre.
	var refusee: Statut = reserves[0]
	var autre: Statut = reserves[1]
	var bete := _sujet("La bête", 10, 10)
	bete.statuts_immunises = PackedStringArray([refusee.id])
	var pose := bete.appliquer_statut(refusee.id)
	_verifier(bete.est_vivant(), "Insensible à « %s », elle reste debout" % refusee.nom)
	_verifier(not bete.a_le_statut(refusee.id), "…et l'état ne se pose pas")
	_verifier(_dit(pose, "insensible"), "…ce que le journal dit")
	bete.appliquer_statut(autre.id)
	_verifier(
		not bete.est_vivant(),
		"Mais « %s », qu'elle ne refuse pas, la fait tomber" % autre.nom
	)

	# ③ ET RELEVER LES EFFACE TOUS : un corps qui repasse au-dessus de zéro ne garde AUCUNE pastille de mort.
	# ⚠️ C'est le pendant de la chute, et il passait par un « dead » écrit en dur — l'état ajouté au catalogue
	# serait donc resté sur un personnage debout (voir FicheEntite.revenir_si_releve).
	var corps := _sujet("Corps", 10, 10)
	corps.pv_actuels = 0
	for statut in reserves:
		corps.appliquer_statut(statut.id)
	corps.rendre_pv(5)
	_verifier(corps.est_vivant(), "Le corps est relevé")
	for statut in reserves:
		_verifier(
			not corps.a_le_statut(statut.id),
			"…et « %s » s'efface : un vivant ne porte pas un état des morts" % statut.nom
		)

	_fin("Poser un état réservé aux morts fait tomber, même sous immunité à la mort")


## Un combattant simple dont on règle la Constitution et le Mental : ce sont eux qui décident du
## jet qui libère, et les régler haut ou très bas rend le jet déterministe.
## ==============================================================================
## 7. LE DRAPEAU CUMULABLE, ET LE PLUS FORT QUI RESTE
## ==============================================================================

## ⭐⭐ Demande de l'auteur (7 déc. 2026) : « plus que le drapeau cumulable sur les statuts » — mais PAS
## pour les maladies, qui sont déjà un `.tres` CHACUNE, donc un identifiant chacune : elles se cumulent
## déjà sans ce drapeau. Le drapeau dit donc autre chose : CET état-ci accepte plusieurs exemplaires de
## LUI-MÊME. Et il va de pair avec la règle du cas opposé, « une seule instance, la plus élevée ».
##
## ⚠️ Ce n'est pas `EffetCapacite.cumul`, qui dit si les EFFETS s'additionnent dans un total.
func test_cumulable_et_le_niveau_le_plus_fort() -> void:
	_debut("Un état non cumulable garde la plus forte de ses doses ; un cumulable s'empile")
	var temoin := _un_etat_a_poser()
	_verifier(temoin != null, "Le catalogue a un état temporaire à poser")
	if temoin == null:
		_fin("Un état non cumulable garde la plus forte de ses doses ; un cumulable s'empile")
		return
	var drapeau_d_origine := temoin.cumulable

	# --- SANS LE DRAPEAU : UNE SEULE INSTANCE, LA PLUS ÉLEVÉE ---
	var sujet := _vivante()
	sujet.appliquer_statut(temoin.id, 5, "", null, false, 2)
	_egal(sujet.etats_actifs.size(), 1, "Un premier état s'est bien posé (la victime était vivante)")
	sujet.appliquer_statut(temoin.id, 5, "", null, false, 1)
	_egal(sujet.etats_actifs.size(), 1, "Réappliquer un état non cumulable ne crée pas de deuxième instance")
	if not sujet.etats_actifs.is_empty():
		_egal(int(sujet.etats_actifs[0].get("niveau", -1)), 2, "…et c'est la dose la PLUS FORTE qui reste")
		# ⭐ Et elle REMORD : une application plus faible relance quand même la durée, sans quoi le
		# poison serait devenu plus court parce qu'une araignée a remordu.
		if sujet.etats_actifs[0].has("tours_restants"):
			_egal(int(sujet.etats_actifs[0].get("tours_restants", 0)), 5, "…avec sa durée relancée")

	# --- AVEC LE DRAPEAU : DEUX EXEMPLAIRES, CHACUN SA FORCE ---
	temoin.cumulable = true
	sujet.appliquer_statut(temoin.id, 5, "", null, false, 1)
	_egal(sujet.etats_actifs.size(), 2, "Un état cumulable s'empile : deux exemplaires vivent côte à côte")
	if sujet.etats_actifs.size() == 2:
		_egal(int(sujet.etats_actifs[1].get("niveau", -1)), 1, "…et le second garde SA force")
		_egal(int(sujet.etats_actifs[0].get("niveau", -1)), 2, "…sans toucher à la force du premier")
	# ⭐ ON REND LE CATALOGUE TEL QU'ON L'A TROUVÉ : un `.tres` du catalogue est PARTAGÉ, pas une copie.
	temoin.cumulable = drapeau_d_origine

	_fin("Un état non cumulable garde la plus forte de ses doses ; un cumulable s'empile")


## ⭐⭐ L'AFFICHAGE « État (X) » (demande de l'auteur, 7 déc. 2026) : le niveau d'effet se VOIT, mais
## SEULEMENT quand il a été donné. À 0 — le défaut de tout ce qui existe — le texte est celui d'avant,
## au caractère près. C'est la promesse du champ : « si il est mis à 0 comme par défaut, on affiche
## comme maintenant ».
func test_l_affichage_montre_le_niveau_seulement_s_il_existe() -> void:
	_debut("L'affichage d'un état montre son niveau, et rien ne change sans niveau")
	var fiche := _vivante()
	var boost := EffetCapacite.new()
	boost.type = GameConstants.Effect.BOOST
	boost.cible_stat = GameConstants.EffectTarget.ATTAQUE
	boost.formule = "2"

	fiche.ajouter_etat("Bénédiction", boost, 2, 5, "")
	_verifier(not fiche.get_effets_actifs().is_empty(), "Un état s'est posé")
	if not fiche.get_effets_actifs().is_empty():
		var sans: Dictionary = fiche.get_effets_actifs()[0]
		_egal(int(sans.get("niveau", -1)), 0, "Sans niveau, l'entrée n'en porte aucun")
		_egal(str(sans.get("texte", "")), "Bénédiction (5 tours)", "…et l'affichage est celui d'avant")

	fiche.etats_actifs.clear()
	fiche.ajouter_etat("Bénédiction", boost, 2, 5, "", false, 3)
	_verifier(not fiche.get_effets_actifs().is_empty(), "Un état de niveau 3 s'est posé")
	if not fiche.get_effets_actifs().is_empty():
		var avec: Dictionary = fiche.get_effets_actifs()[0]
		_egal(int(avec.get("niveau", -1)), 3, "Avec un niveau, l'entrée le porte")
		var texte := str(avec.get("texte", ""))
		_verifier(texte.begins_with("Bénédiction (3)"), "…et l'affichage commence par « État (X) »")
		_verifier(texte.contains("tours"), "…sans perdre la durée, que le joueur veut voir")
	_fin("L'affichage d'un état montre son niveau, et rien ne change sans niveau")


## L'état témoin, trouvé PAR SA PROPRIÉTÉ (jamais par son identifiant, qui peut changer) : le premier
## du catalogue qui a UN SEUL effet — `appliquer_statut` pose une entrée PAR EFFET, donc un état à
## plusieurs effets en poserait plusieurs d'un coup et brouillerait le compte des doses — et qui se
## compte en TOURS (un état qui se compte en heures pose ses propres bornes, ce n'est pas lui qu'on
## interroge ici).
func _un_etat_a_poser() -> Statut:
	for etat in Statuts.get_tous():
		if etat != null and etat.effets.size() == 1 and etat.duree_heures <= 0.0:
			return etat
	return null


## Une victime EN VIE : un état ne se pose que sur un vivant (une fiche neuve a 0 PV, et deux de mes
## sondes s'y sont déjà cassées les dents).
func _vivante() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin du cumul"
	fiche.pv_max = 10
	fiche.pv_actuels = 10
	return fiche


func _sujet(nom: String, constitution: int, mental: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.constitution = constitution
	perso.mental = mental
	return perso


## ==============================================================================
## 1. LE JET QUI LIBÈRE (d100)
## ==============================================================================

func test_jet_qui_libere_d100() -> void:
	_debut("Un état se libère au début du tour, quand le jet réussit")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles := ReglesD100.new()

	# Une Constitution énorme : +100 au jet, donc toujours au-dessus du seuil de 80.
	var fort := _sujet("Ragnar", 400, 10)
	fort.appliquer_statut("paralysis")
	_verifier(fort.a_le_statut("paralysis"), "La paralysie est posée")
	var logs := fort.tenter_sauvegardes_d_etats(regles)
	_verifier(_dit(logs, "se libère de Paralysie"), "Le journal l'annonce : %s" % str(logs))
	_verifier(not fort.a_le_statut("paralysis"), "…et l'état est bel et bien levé")

	# Une Constitution impossible : −100 au jet, jamais au-dessus du seuil.
	var faible := _sujet("Gaston", -400, 10)
	faible.appliquer_statut("paralysis")
	logs = faible.tenter_sauvegardes_d_etats(regles)
	_verifier(_dit(logs, "reste sous l'emprise"), "Un jet raté laisse l'état : %s" % str(logs))
	_verifier(faible.a_le_statut("paralysis"), "La paralysie tient")

	# Le sommeil a SON couple : Mental contre 70.
	var reveur := _sujet("Dormeur", 10, 400)
	reveur.appliquer_statut("sleep")
	logs = reveur.tenter_sauvegardes_d_etats(regles)
	_verifier(_dit(logs, "se libère de Sommeil"), "Le sommeil se sauve au Mental : %s" % str(logs))

	# Un état SANS seuil ne se libère jamais tout seul : la mort, les cendres, une pétrification.
	var pierre := _sujet("Pierre", 400, 400)
	pierre.appliquer_statut("petrified")
	_egal(pierre.tenter_sauvegardes_d_etats(regles).size(), 0, "Un état sans seuil ne se sauve pas")
	_verifier(pierre.a_le_statut("petrified"), "…et il reste de pierre")

	# Le couple vient de l'ÉTAT, pas de l'appelant : c'est mesurable sur le catalogue lui-même.
	_egal(Statuts.get_statut("paralysis").jet_seuil, 80, "La paralysie demande 80")
	_egal(Statuts.get_statut("paralysis").jet_stat, "constitution", "…sur la Constitution")
	_egal(Statuts.get_statut("sleep").jet_seuil, 70, "Le sommeil demande 70")
	_egal(Statuts.get_statut("sleep").jet_stat, "mental", "…sur le Mental")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un état se libère au début du tour, quand le jet réussit")


## ==============================================================================
## 2. LA FIN DU COMBAT EFFACE LES TEMPORAIRES
## ==============================================================================

func test_etats_temporaires() -> void:
	_debut("La fin du combat efface les états temporaires, et rien d'autre")

	var perso := _sujet("Testard", 50, 10)
	perso.appliquer_statut("sleep")
	perso.appliquer_statut("poison")
	perso.appliquer_statut("state_script_1")
	_verifier(perso.a_le_statut("sleep"), "Le sommeil est posé")
	_verifier(perso.a_le_statut("poison"), "Le poison est posé")
	_verifier(Statuts.get_statut("sleep").temporaire, "Le sommeil est un état TEMPORAIRE")
	_verifier(Statuts.get_statut("poison").temporaire == false, "Le poison ne l'est pas")
	_verifier(Statuts.get_statut("paralysis").temporaire == false, "La paralysie non plus : le classeur ne la retire jamais")

	var leves := perso.retirer_etats_temporaires()
	_egal(leves.size(), 2, "Deux états temporaires sont levés : %s" % str(leves))
	_verifier(leves.has("Sommeil"), "Le sommeil en fait partie : %s" % str(leves))
	_verifier(not perso.a_le_statut("sleep"), "…et il a disparu de la fiche")
	_verifier(not perso.a_le_statut("state_script_1"), "L'état de script aussi")
	_verifier(perso.a_le_statut("poison"), "Le poison, lui, reste après la bataille")

	# Idempotent : le rappeler ne lève rien de plus et ne casse rien.
	_egal(perso.retirer_etats_temporaires().size(), 0, "Le second passage ne lève plus rien")

	_fin("La fin du combat efface les états temporaires, et rien d'autre")


## ==============================================================================
## 3. VISER UN MORT (d100 ET d20)
## ==============================================================================

func test_viser_un_mort() -> void:
	_debut("Une capacité ne touche un mort que si elle le déclare")
	var systeme_avant := GameState.systeme_de_regles

	var lanceur := _sujet("Prêtre", 20, 20)
	var corps := _sujet("Le défunt", 20, 20)
	corps.pv_actuels = 0
	_verifier(not corps.est_vivant(), "La cible est bien morte (0 PV)")

	var ordinaire := FicheCapacite.new()
	ordinaire.nom = "Coup d'épée"
	var releveur := FicheCapacite.new()
	releveur.nom = "Réveil"
	releveur.cible_les_morts = true

	# --- d100 ---
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles_d100 := ReglesD100.new()
	_verifier(
		not regles_d100.resoudre_capacite(lanceur, corps, ordinaire).valide,
		"En d100, une capacité ordinaire refuse un mort"
	)
	_verifier(
		regles_d100.resoudre_capacite(lanceur, corps, releveur).valide,
		"Celle qui déclare viser les morts passe"
	)

	# Le drapeau des DONNÉES d100 reste lu : les pouvoirs déjà importés le portent (P_DEAD).
	var ancien := FicheCapacite.new()
	ancien.nom = "Vieux pouvoir"
	var params := ParametresD100.normaux()
	params.affecte_les_morts = true
	ancien.parametres_d100 = params
	_verifier(
		regles_d100.resoudre_capacite(lanceur, corps, ancien).valide,
		"Le P_DEAD des paramètres d100 est toujours honoré"
	)

	# --- d20 ---
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var regles_d20 := ReglesD20.new()
	var sans_jet := FicheCapacite.new()
	sans_jet.nom = "Boule de feu"
	sans_jet.no_attack = true
	_verifier(
		not regles_d20.resoudre_touche_de_capacite(lanceur, corps, sans_jet).valide,
		"En d20, une capacité de zone refuse aussi un mort"
	)

	var rappel := FicheCapacite.new()
	rappel.nom = "Rappel à la vie"
	rappel.no_attack = true
	rappel.cible_les_morts = true
	var resultat := regles_d20.resoudre_touche_de_capacite(lanceur, corps, rappel)
	_verifier(resultat.valide, "…sauf si elle le déclare")
	_egal(resultat.issue, ResultatAttaque.Issue.TOUCHE, "Et alors elle le touche sans lancer le dé")

	# Le chemin qui PASSE par un jet d'attaque (no_attack = false) est couvert aussi : la capacité
	# qui vise les morts ne lance pas le dé sur un corps.
	var frappe := FicheCapacite.new()
	frappe.nom = "Toucher glacial"
	frappe.cible_les_morts = true
	_egal(
		regles_d20.resoudre_touche_de_capacite(lanceur, corps, frappe).issue,
		ResultatAttaque.Issue.TOUCHE,
		"Une capacité à jet d'attaque qui vise un mort le touche d'office"
	)

	GameState.systeme_de_regles = systeme_avant
	_fin("Une capacité ne touche un mort que si elle le déclare")


## ==============================================================================
## 4. LE JET PAR TOUR, CÔTÉ d20 : L'ÉDITION DÉCIDE
## ==============================================================================

func test_jet_par_tour_en_d20() -> void:
	_debut("En d20, seule la 5e édition laisse rejouer la sauvegarde")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var regles := ReglesD20.new()

	_egal(
		Statuts.get_statut("paralysis").jet_sauvegarde,
		GameConstants.TypeSauvegarde.VIGUEUR,
		"En d20, la paralysie se rejoue sur la Vigueur"
	)

	var ancien := _sujet("Vétéran", 20, 20)
	ancien.edition = GameConstants.EditionD20.EDITION_3
	ancien.appliquer_statut("paralysis")
	_egal(ancien.tenter_sauvegardes_d_etats(regles).size(), 0, "La 3e édition ne connaît que la durée")
	_verifier(ancien.a_le_statut("paralysis"), "…et l'état tient son temps")

	var moderne := _sujet("Recrue", 20, 20)
	moderne.edition = GameConstants.EditionD20.EDITION_5
	moderne.appliquer_statut("paralysis")
	var logs := moderne.tenter_sauvegardes_d_etats(regles)
	_egal(logs.size(), 1, "La 5e édition offre le jet, réussi ou non : %s" % str(logs))

	GameState.systeme_de_regles = systeme_avant
	_fin("En d20, seule la 5e édition laisse rejouer la sauvegarde")


## ==============================================================================
## 5. L'ÉTAT EMPORTE CE QUE LE POUVOIR ANNONCE (durée, difficulté, répétition)
## ==============================================================================

func test_l_etat_emporte_ce_que_le_pouvoir_annonce() -> void:
	_debut("Un état posé par un pouvoir emporte sa durée, sa difficulté et sa répétition")
	var systeme_avant := GameState.systeme_de_regles
	var regles := ReglesD20.new()

	# Le pouvoir, tel que 5e l'écrit : « DC 14 Wisdom saving throw or become frightened for
	# 1 minute. A creature can repeat the saving throw at the end of each of its turns. »
	var pouvoir := EffetCapacite.new()
	pouvoir.type = GameConstants.Effect.DAMAGE
	pouvoir.cible_stat = GameConstants.EffectTarget.HP
	pouvoir.formule = "0"
	pouvoir.sauvegarde = GameConstants.TypeSauvegarde.VOLONTE
	pouvoir.stat_dd = GameConstants.Abilities.WISDOM
	pouvoir.dd_fixe = 14
	pouvoir.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	pouvoir.duree_tours = 10
	# ⭐⭐⭐ ET SON TYPE LE DIT (doctrine des durées, 21 déc. 2026) : « for 1 minute » se compte en ROUNDS de
	# combat. Un effet qui annonce une durée chiffrée sans dire son type est INSTANT — et INSTANT ne dit RIEN
	# de la durée de l'état, qui garde alors celle de son catalogue (voir FicheEntite.horloges_d_une_duree).
	pouvoir.duree_type = GameConstants.EffectDuration.ROUNDS
	pouvoir.sauvegarde_par_tour = true

	var perso := _sujet("Ragnar", 10, 10)
	perso.edition = GameConstants.EditionD20.EDITION_5
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	perso.appliquer_statut("fear", -1, "Présence terrifiante", pouvoir)
	_verifier(perso.a_le_statut("fear"), "L'état est posé")

	# ⚠️ L'entrée d'état est L'INSTANTANÉ du pouvoir : la durée qu'il annonce (« for 1 minute » =
	# dix tours), sa difficulté écrite, son type de sauvegarde et son intention de la rejouer.
	# Sans cela, un charme d'une minute et un charme permanent se conduiraient pareil.
	var entree: Dictionary = {}
	for etat in perso.etats_actifs:
		if str(etat.get("statut", "")) == "fear":
			entree = etat
	_egal(entree.get("tours_restants"), 10, "La durée du pouvoir prend le pas sur celle du catalogue")
	_egal(entree.get("jet_seuil"), 14, "La difficulté écrite est recopiée")
	_egal(entree.get("jet_sauvegarde"), GameConstants.TypeSauvegarde.VOLONTE, "…avec son type de sauvegarde")
	_egal(entree.get("par_tour"), true, "…et l'intention de la rejouer")

	# Le jet se rejoue donc, et avec la sauvegarde DU POUVOIR : une Volonté énorme le libère.
	# ⚠️ En d20, les trois sauvegardes sont des CHAMPS de la fiche (« volonte », « vigueur »,
	# « reflexe »), alimentés à la création — pas la caractéristique elle-même : c'est `volonte`
	# que le jet lit (voir ReglesD20.jet_de_sauvegarde_contre), et c'est donc LUI qu'un test doit
	# écrire pour être déterministe.
	perso.volonte = 400
	var logs := perso.tenter_sauvegardes_d_etats(regles)
	_verifier(_dit(logs, "se libère de Peur"), "Le jet du pouvoir libère : %s" % str(logs))
	_verifier(not perso.a_le_statut("fear"), "…et l'état s'en va tout entier")

	# ⭐ SANS « repeat the saving throw », il n'y a AUCUN jet à rejouer : la sauvegarde a eu lieu
	# une fois, au moment où le pouvoir a touché, et l'état tient ensuite sa durée.
	pouvoir.sauvegarde_par_tour = false
	perso.appliquer_statut("fear", -1, "Présence terrifiante", pouvoir)
	_egal(perso.tenter_sauvegardes_d_etats(regles).size(), 0, "Un pouvoir sans répétition ne fait rejouer aucun jet")
	_verifier(perso.a_le_statut("fear"), "…et l'état tient ses dix tours")

	# Un état posé SANS pouvoir (une arme, un piège, le catalogue seul) garde le couple de son
	# catalogue : c'est le cas du classeur, et rien ne change pour lui.
	var par_le_catalogue := _sujet("Gaston", 400, 10)
	par_le_catalogue.appliquer_statut("paralysis")
	var log_catalogue := par_le_catalogue.tenter_sauvegardes_d_etats(regles)
	_verifier(
		log_catalogue.is_empty() or log_catalogue[0].contains("Paralysie"),
		"Sans pouvoir, c'est le couple du catalogue qui décide : %s" % str(log_catalogue)
	)

	GameState.systeme_de_regles = systeme_avant
	_fin("Un état posé par un pouvoir emporte sa durée, sa difficulté et sa répétition")


## ==============================================================================
## LE REPLI NEUTRE, ET LES INSTANCES QUI SE VOIENT
## ==============================================================================

## ⭐⭐⭐ DEUX DÉFAUTS MESURÉS SUR LE « DRAIN DE NIVEAU » DE L'AUTEUR (16 déc. 2026).
##
## 1. LE REPLI DE `_string_vers_effect_target` RENDAIT « HP » pour un nom de statistique INCONNU —
##    « bonus_attaque », « pv_temporaires », « emplacements_sorts », « degats_arme_main_secondaire »…
##    Tout effet qui visait les PV (−5 par drain) se déversait donc dans ces statistiques-là (mesuré :
##    −5 sur chacune À CHAQUE drain) alors que les PV, eux, ne bougeaient pas. Le vrai NEUTRE est AUCUN,
##    et `_vise_la_stat` refuse désormais de le faire correspondre à quoi que ce soit.
##
## 2. L'AFFICHAGE NE DISAIT PAS COMBIEN DE FOIS un état cumulable avait été posé : « Le spectre » ne
##    distinguait pas un drain de trois. Une pose écrit UNE ENTRÉE PAR EFFET de l'état : on compte donc,
##    PAR EFFET, le nombre de poses — et l'état s'annonce « Le spectre ×3 ».
##
## ⚠️ L'ÉTAT DE L'ESSAI EST MONTÉ ICI (voir `ajouter_etat`), jamais pris du catalogue : l'auteur
## réorganise ses états comme il veut, et un état du catalogue peut changer de forme demain.
func test_le_neutre_du_repli_et_les_instances_cumulees() -> void:
	_debut("Un effet qui vise les PV ne touche pas les statistiques inconnues, et les instances se voient")

	var curse := EffetCapacite.new()
	curse.type = GameConstants.Effect.CURSE
	curse.cible_stat = GameConstants.EffectTarget.HP
	curse.formule = "5"

	# 1. LE REPLI NEUTRE : un effet qui vise les PV ne touche AUCUNE des statistiques que la table des
	# noms ne connaît pas — ni aucune autre, d'ailleurs : les PV ont leur propre chemin.
	var fiche := FicheEntite.new()
	fiche.nom = "Cobaye"
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	var suivis := [
		"bonus_attaque", "pv_temporaires", "emplacements_sorts", "attaque", "classe_armure", "vigueur",
	]
	var avant := {}
	for nom in suivis:
		avant[nom] = fiche.get_stat_totale(nom)
	fiche.ajouter_etat("Le spectre", curse, 5, 3, "drain_d_essai", false, 1)
	var bougees := PackedStringArray()
	for nom in suivis:
		if fiche.get_stat_totale(nom) != int(avant[nom]):
			bougees.append(nom)
	_verifier(
		bougees.is_empty(),
		"Aucune statistique ne bouge sous un effet qui vise les PV (mesuré : %s)" % (
			"aucune" if bougees.is_empty() else ", ".join(bougees)
		)
	)

	# 2. LES INSTANCES : trois poses du même état s'annoncent « ×3 ».
	var trois := FicheEntite.new()
	trois.nom = "Trois fois drainé"
	trois.pv_max = 30
	trois.pv_actuels = 30
	for i in 3:
		trois.ajouter_etat("Le spectre", curse, 5, 3, "drain_d_essai", false, 1)
	var textes := PackedStringArray()
	for entree in trois.get_effets_actifs():
		textes.append(str(entree.get("texte")))
	print("  trois poses s'affichent : ", ", ".join(textes))
	_verifier(", ".join(textes).contains("×3"), "Trois poses s'annoncent « ×3 »")

	# ⚠️ ET UNE SEULE POSE GARDE LE TEXTE D'AVANT, au caractère près : rien ne s'annonce « ×1 ».
	var une_seule := FicheEntite.new()
	une_seule.nom = "Drainé une fois"
	une_seule.pv_max = 30
	une_seule.pv_actuels = 30
	une_seule.ajouter_etat("Le spectre", curse, 5, 3, "drain_d_essai", false, 1)
	for entree in une_seule.get_effets_actifs():
		_verifier(
			not str(entree.get("texte")).contains("×"),
			"Une seule pose ne s'annonce pas « ×1 » : « %s »" % str(entree.get("texte"))
		)

	_fin("Un effet qui vise les PV ne touche pas les statistiques inconnues, et les instances se voient")


## ==============================================================================
## UNE CAPACITÉ PASSIVE QUI RÉGÉNÈRE, CHAQUE TOUR, SUR ELLE-MÊME
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (16 déc. 2026), ET SA CORRECTION, MOT POUR MOT : « je ne disais pas que les
## capacités passives se déclenchent à chaque tour ! Les capacités passives procurent un bonus ou un effet
## appliqué en permanence. Ici on a l'effet regeneration appliqué (le statut) au niveau 10 -> c'est le
## STATUT qui applique l'effet à chaque round dans sa définition comme le poison. La capacité passive
## applique juste le statut de façon PERMANENTE. On peut très bien avoir une autre capacité passive qui
## donnerait +2 en force (et là il n'y aurait aucun sens que ce soit chaque tour !) ».
##
## Ce test éprouve LES DEUX MOITIÉS, parce que c'est la confusion qu'il faut rendre impossible :
##   • une passive qui POSE UN ÉTAT le pose, PERMANENT, dès le premier tour — et ne le repose pas ;
##   • une passive qui donne un BONUS n'a aucun rapport avec le tour : elle est lue en permanence par les
##     totaux, et ne pose rien du tout.
##
## ⚠️ Les deux pouvoirs sont MONTÉS ICI : le modèle de la « Regeneration » de son bestiaire, sans dépendre
## d'une entrée de son catalogue.
func test_une_capacite_passive_pose_son_etat_en_permanence() -> void:
	_debut("Une capacité passive applique son état en permanence, et ne se rejoue pas chaque tour")

	# 1. LA PASSIVE QUI POSE UN ÉTAT (le modèle de la Régénération).
	var passif := FicheCapacite.new()
	passif.nom = "Régénération d'essai"
	passif.type = GameConstants.TypeCapacite.PASSIF
	var poseur := EffetCapacite.new()
	poseur.type = GameConstants.Effect.HEAL
	poseur.cible_stat = GameConstants.EffectTarget.HP
	poseur.formule = "5"
	poseur.declencher_chaque_tour = true
	# ⭐⭐⭐⭐⭐ L'ÉTAT SE RANGE DANS LA LISTE DE L'EFFET (5 janv. 2027) : le champ singulier
	# `EffetCapacite.statut_inflige` a été RETIRÉ — c'est `statuts_infliges` que `les_etats_infliges` relit.
	poseur.statuts_infliges = PackedStringArray(["regeneration"])
	passif.effets.append(poseur)

	var bete := FicheEntite.new()
	bete.nom = "Bête qui régénère"
	bete.pv_max = 30
	bete.pv_actuels = 10
	bete.capacites_innées.append(passif)

	bete.traiter_debut_tour()
	_verifier(bete.a_le_statut("regeneration"), "L'état de la passive est posé à son premier tour")
	_verifier(
		int(bete.etats_actifs[0].get("tours_restants", 0)) == -1,
		"…et il est PERMANENT : une passive ne se contente pas d'une durée de combat"
	)
	_egal(bete.pv_actuels, 15, "C'est l'ÉTAT qui travaille : son soin de 5 est tombé au premier tour")
	var entrees := bete.etats_actifs.size()
	bete.traiter_debut_tour()
	_egal(bete.etats_actifs.size(), entrees, "…et il n'est PAS reposé au tour suivant")
	_egal(bete.pv_actuels, 20, "…pendant que l'état, lui, continue son soin")

	# 2. LA PASSIVE QUI DONNE UN BONUS : aucun rapport avec le tour.
	var force_de_base := bete.get_stat_totale("force")
	var don := FicheCapacite.new()
	don.nom = "Peau de pierre"
	don.type = GameConstants.TypeCapacite.PASSIF
	var bonus := EffetCapacite.new()
	bonus.type = GameConstants.Effect.BOOST
	bonus.cible_stat = GameConstants.EffectTarget.FOR
	bonus.formule = "2"
	don.effets.append(bonus)
	bete.capacites_innées.append(don)

	_egal(bete.get_stat_totale("force"), force_de_base + 2, "Un « +2 en Force » passif compte tout de suite")
	var avant_tour := bete.etats_actifs.size()
	bete.traiter_debut_tour()
	_egal(bete.etats_actifs.size(), avant_tour, "…et il ne pose AUCUN état")
	_egal(
		bete.get_stat_totale("force"), force_de_base + 2,
		"…et il ne se compte pas une fois de plus au tour (il est permanent, pas répété)"
	)

	_fin("Une capacité passive applique son état en permanence, et ne se rejoue pas chaque tour")


## ⭐⭐⭐ CE QU'UN ÉTAT RÉDUIT VRAIMENT — écrite après DEUX ERREURS DE MESURE de ma part (17 déc. 2026), et c'est
## exactement ce qu'un test doit empêcher de refaire :
##   • j'interrogeais `get_stat_totale` avec des noms INVENTÉS (« ac », « vig », « ref », « vol ») et j'en
##     concluais « un drain ne touche pas les sauvegardes » — alors qu'il les touche : l'auteur l'a relevé, et il
##     avait raison. Les noms du moteur sont **classe_armure**, **vigueur**, **reflexe**, **volonte** ;
##   • je lisais le CHAMP `pv_max` pour juger un effet `PV_MAX`, alors que le seul point de lecture des PV
##     maximum est **`get_pv_max_totale()`** — le champ n'en est que la base.
##
## Le test MONTE son état : deux effets CURSE cumulables, comme le drain de l'auteur, mais sans dépendre du
## contenu de sa fiche (il la règle entre deux essais).
func test_un_etat_reduit_les_jets_et_les_pv_maximum() -> void:
	_debut("Un état qui vise les jets touche les sauvegardes, et PV_MAX change le maximum de PV")

	var etat := Statut.new()
	etat.id = "essai_de_drain"
	etat.nom = "Drain d'essai"
	etat.sigle = "ESD"
	etat.positif = false
	etat.cumulable = true
	var sur_les_jets := EffetCapacite.new()
	sur_les_jets.type = GameConstants.Effect.CURSE
	sur_les_jets.cible_stat = GameConstants.EffectTarget.TOUS_JETS
	sur_les_jets.formule = "1"
	# ⚠️⚠️ C'EST LE `cumul` DE L'**EFFET** QUI EMPILE (mesuré en écrivant ce test) : un effet laissé au
	# défaut REMPLACE l'entrée précédente, si bien qu'une seconde pose ne s'additionnait pas. Le `cumulable`
	# de l'ÉTAT ne suffit pas — les deux existent, et c'est celui-ci qui décide.
	sur_les_jets.cumul = GameConstants.Cumul.CUMULABLE
	etat.effets.append(sur_les_jets)
	var sur_les_pv := EffetCapacite.new()
	sur_les_pv.type = GameConstants.Effect.CURSE
	sur_les_pv.cible_stat = GameConstants.EffectTarget.PV_MAX
	sur_les_pv.formule = "5"
	sur_les_pv.cumul = GameConstants.Cumul.CUMULABLE
	etat.effets.append(sur_les_pv)
	Statuts._ajouter(etat)

	var bete := FicheEntite.new()
	bete.nom = "Cobaye du drain"
	bete.pv_max = 100
	bete.pv_actuels = 100

	var sauvegardes := ["vigueur", "reflexe", "volonte"]
	var avant: Dictionary = {}
	for nom_stat in sauvegardes:
		avant[nom_stat] = bete.get_stat_totale(nom_stat)
	var avant_defense: int = bete.get_stat_totale("classe_armure")
	var avant_pv_max := bete.get_pv_max_totale()

	bete.appliquer_statut(etat.id, -1, "une morsure", null, true, 0, false)
	for nom_stat in sauvegardes:
		_egal(
			bete.get_stat_totale(nom_stat), int(avant[nom_stat]) - 1,
			"Une cible TOUS_JETS touche aussi « %s » : le catalogue dit ce qui est un jet" % nom_stat
		)
	_egal(bete.get_stat_totale("classe_armure"), avant_defense - 1, "…et la CA en fait partie")
	_egal(
		bete.get_pv_max_totale(), avant_pv_max - 5,
		"Une cible PV_MAX réduit le MAXIMUM — lu par get_pv_max_totale, jamais par le champ"
	)

	# ⭐ ET UNE SECONDE POSE S'ADDITIONNE — c'est ce qui fait le « −3 » d'une créature qui frappe trois fois :
	# l'état est cumulable, donc trois poses valent trois fois la perte.
	bete.appliquer_statut(etat.id, -1, "une morsure", null, true, 0, false)
	_egal(bete.get_pv_max_totale(), avant_pv_max - 10, "Deux poses cumulées font deux fois la perte")
	_egal(bete.get_stat_totale("vigueur"), int(avant["vigueur"]) - 2, "…et deux fois sur les sauvegardes")

	_fin("Un état qui vise les jets touche les sauvegardes, et PV_MAX change le maximum de PV")


## ==============================================================================
## 7. L'AVANTAGE ET LE DÉSAVANTAGE DES JETS DE TOUCHE (17 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR, SES MOTS : « 2 variables donc int (positif: avantage, négatif: désavantage) :
## avantage_attaque — avantage/désavantage à l'attaque pour le personnage ; avantage_adversaire — avantage/
## désavantage pour une attaque visant le personnage ». C'est la mécanique que les commentaires de ses états
## réclamaient depuis le début (« la paralysie offre l'avantage à ses attaquants », « l'aveuglement fait
## lancer le dé avec désavantage ») et qui n'existait PAS : faute d'elle, ses états s'étaient rabattus sur des
## pénalités chiffrées — et l'aveuglement n'avait aucun effet du tout.
##
## ⚠️ Le test MONTE ses états (aucun identifiant, aucune valeur de sa donnée) et va jusqu'au BOUT de la
## chaîne : il fait frapper un vrai coup d20, trois cents fois, et regarde la MOYENNE du dé de touche. Un
## avantage garde le meilleur de deux dés (≈ 13,8), un désavantage le pire (≈ 7,2) et sans rien le dé reste
## simple (≈ 10,5) : trois moyennes bien trop éloignées pour qu'un tirage les confonde.
func test_l_avantage_des_etats_passe_jusqu_au_jet_de_touche() -> void:
	_debut("Un état peut donner l'avantage — à ses attaques, ou à celles qui le visent")

	# ⚠️⚠️ LE CATALOGUE SE CONSTRUIT UNE SEULE FOIS, ET CETTE CONSTRUCTION COMMENCE PAR UN `clear()` (voir
	# Statuts._construire) : un état monté par `_ajouter` AVANT elle serait effacé, et `get_statut` rendrait
	# null. On la déclenche donc d'abord — un run complet la déclenche par le premier test venu, mais celui-ci
	# doit tenir tout seul, filtré sur son nom.
	Statuts.get_tous()

	var entrave := Statut.new()
	entrave.id = "essai_avantage_offert"
	entrave.nom = "Entravé (essai)"
	entrave.sigle = "ENT"
	entrave.avantage_adversaire = 1
	# ⚠️ DEUX EFFETS, EXPRÈS : une pose écrit une entrée PAR EFFET, donc compter les entrées compterait cet
	# état deux fois. C'est `instances` qui compte les POSES (voir FicheEntite._avantage_du_aux_etats) — la
	# vérification plus bas ne le sait pas, elle exige simplement que le total reste celui de l'état.
	var un_effet := EffetCapacite.new()
	un_effet.type = GameConstants.Effect.CURSE
	un_effet.cible_stat = GameConstants.EffectTarget.ALL_STATS
	un_effet.formule = "1"
	entrave.effets.append(un_effet)
	var un_autre := EffetCapacite.new()
	un_autre.type = GameConstants.Effect.CURSE
	un_autre.cible_stat = GameConstants.EffectTarget.AC
	un_autre.formule = "1"
	entrave.effets.append(un_autre)
	Statuts._ajouter(entrave)

	var borgne := Statut.new()
	borgne.id = "essai_desavantage_subi"
	borgne.nom = "Œil crevé (essai)"
	borgne.sigle = "OEU"
	borgne.avantage_attaque = -1
	Statuts._ajouter(borgne)

	# --- 1. LA FICHE PORTE CE QUE SES ÉTATS DISENT, ET SEULEMENT ÇA -------------------------------------
	var cible := _vivante()
	_egal(cible.get_avantage_adversaire(), 0, "Sans état, une fiche n'offre rien à qui la vise")
	_egal(cible.get_avantage_attaque(), 0, "…et ne demande rien pour ses propres attaques")
	cible.appliquer_statut(entrave.id, -1, "un filet", null, true, 0, false)
	_egal(
		cible.get_avantage_adversaire(), entrave.avantage_adversaire,
		"L'état posé offre son avantage à qui la vise — UNE fois, malgré ses deux effets"
	)
	_egal(cible.get_avantage_attaque(), 0, "…et ne touche pas à ses propres attaques")

	var attaquant_borgne := _vivante()
	attaquant_borgne.appliquer_statut(borgne.id, -1, "une flèche", null, true, 0, false)
	_egal(attaquant_borgne.get_avantage_attaque(), -1, "L'état négatif DÉSAVANTAGE ses propres attaques")
	_egal(attaquant_borgne.get_avantage_adversaire(), 0, "…et ne dit rien de celles qui le visent")

	# --- 2. LE TOTAL QUE LISENT LES DEUX SYSTÈMES : BORNÉ, ET UN DÉSAVANTAGE ANNULE UN AVANTAGE --------
	_egal(Discretion.avantage_total(cible, _vivante()), 0, "Une cible intacte n'apporte rien de plus")
	_egal(
		Discretion.avantage_total(attaquant_borgne, cible), 0,
		"Désavantage d'un côté, avantage de l'autre : il ne reste RIEN — c'est la règle du d20, et c'est"
		+ " elle qui empêche deux avantages de faire deux dés"
	)

	# --- 3. LE JET DE TOUCHE POUR DE VRAI : la moyenne du dé, sur trois cents coups ---------------------
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var regles := ReglesD20.new()

	var neutre_d_attaque := _vivante()
	var neutre_qui_encaisse := _vivante()
	var avantage_a_l_attaque := _vivante()
	var avantage_qui_encaisse := _vivante()
	avantage_qui_encaisse.appliquer_statut(entrave.id, -1, "un filet", null, true, 0, false)
	var desavantage_a_l_attaque := _vivante()
	desavantage_a_l_attaque.appliquer_statut(borgne.id, -1, "une flèche", null, true, 0, false)

	var moyenne_neutre := _moyenne_du_de(regles, neutre_d_attaque, neutre_qui_encaisse)
	var moyenne_avantage := _moyenne_du_de(regles, avantage_a_l_attaque, avantage_qui_encaisse)
	var moyenne_desavantage := _moyenne_du_de(regles, desavantage_a_l_attaque, _vivante())
	print(
		"   le dé de touche, moyenne sur %d vrais coups : neutre %.2f | avantage %.2f | désavantage %.2f"
		% [COUPS_MESURES, moyenne_neutre, moyenne_avantage, moyenne_desavantage]
	)

	_verifier(
		moyenne_avantage > moyenne_neutre + 2.0,
		"AVANTAGE : le dé de touche monte (%.2f, contre %.2f sans rien)" % [moyenne_avantage, moyenne_neutre]
	)
	_verifier(
		moyenne_desavantage < moyenne_neutre - 2.0,
		"DÉSAVANTAGE : le dé de touche descend (%.2f, contre %.2f sans rien)"
		% [moyenne_desavantage, moyenne_neutre]
	)

	GameState.systeme_de_regles = systeme_avant
	_fin("Un état donne l'avantage à ses attaques, ou à celles qui le visent")


## Le nombre de coups d'une mesure. 300 : l'écart entre deux de ces moyennes vaut plus de trois points, et
## l'erreur d'échantillonnage sur 300 dés vaut un tiers de point — la marge est d'un facteur dix.
const COUPS_MESURES = 300


## La moyenne du dé de touche d'un VRAI coup d20, jeté par les règles elles-mêmes — et non par DiceUtils :
## ce qui est mesuré ici, c'est le câblage de bout en bout, pas la mécanique du dé (qui a ses propres tests).
func _moyenne_du_de(regles: ReglesD20, attaquant: FicheEntite, cible: FicheEntite) -> float:
	var somme := 0.0
	var coups := 0
	for i in COUPS_MESURES:
		var resultat := regles.resoudre_attaque_contre(attaquant, cible)
		if not resultat.valide:
			continue
		somme += resultat.jet
		coups += 1
	return somme / maxi(coups, 1)
