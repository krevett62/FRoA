extends Node

## LES CASES DU DONJON : deux formes, une seule lecture.
##
## Ce qui est vérifié ici :
##  • l'ANCIENNE forme (un dictionnaire écrit à la main sur la case) ne bouge pas d'un poil ;
##  • la NOUVELLE (une `FichePiege` ou une `FichePlaceable`) se lit avec les MÊMES fonctions ;
##  • la ressource prime quand une case porte les deux — c'est le sens de « la forme nouvelle
##    remplace l'ancienne, case par case », et c'est une ligne à inverser si l'auteur veut l'inverse.

func _init() -> void:
	print("--- Cases de donjon : dictionnaires et fiches ---")
	test_la_forme_ancienne_ne_bouge_pas()
	test_une_fiche_de_piege_se_lit_comme_une_case()
	test_un_placeable_cache()
	test_un_placeable_serrure()
	test_le_piege_d_un_placeable_vient_de_sa_fiche()
	test_la_ressource_prime_sur_l_ancienne_forme()
	test_les_effets_d_un_piege_en_ressource()
	test_le_dd_de_sauvegarde_vient_de_l_effet_pas_de_la_detection()

func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
	else:
		push_error("  ✗ " + message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	_verifier(valeur == attendu, "%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ⚠️ LE TEST LE PLUS IMPORTANT : tout ce qui existe déjà doit rendre exactement la même chose.
func test_la_forme_ancienne_ne_bouge_pas() -> void:
	var piege := {
		"type": "PIEGE",
		"degats": "1d4",
		"statut_inflige": "ongoing",
		"cible": GameConstants.CiblagePiege.PREMIER,
		"difficulte": 15,
		"message": "Une volée de fléchettes jaillit des murs !",
	}
	_verifier(Fouille.get_type(piege) == "PIEGE", "Un dictionnaire PIEGE reste un PIEGE")
	_verifier(Fouille.est_cache(piege), "…et reste une chose à fouiller")
	_verifier(Fouille.get_difficulte(piege) == 15, "Sa difficulté est toujours 15")
	_verifier(Fouille.get_competence(piege) == str(Fouille.COMPETENCE_PAR_TYPE["PIEGE"]),
		"Sa compétence active est celle de la table (« %s »)" % Fouille.get_competence(piege))
	_verifier(Fouille.get_seuil_passif(piege) == 15,
		"Sans `seuil_passif` écrit, un dictionnaire garde sa difficulté pour le check passif")
	_verifier(CaseDonjon.get_seuil_desamorcage(piege) == 15 + Piege.MALUS_DESAMORCAGE,
		"Son désamorçage vaut détection + malus (%d), comme avant" % (15 + Piege.MALUS_DESAMORCAGE))
	_verifier(CaseDonjon.get_message(piege) == "Une volée de fléchettes jaillit des murs !",
		"Son message est lu sous « message »")
	_verifier(CaseDonjon.get_cible(piege) == GameConstants.CiblagePiege.PREMIER, "Sa cible est respectée")
	_verifier(Piege.get_cibles(piege, _deux_membres()).size() == 1,
		"Et le ciblage PREMIER ne vise qu'un membre")

	var porte := { "type": "PORTE_VERROUILLEE", "difficulte": 18, "message": "Massive." }
	_verifier(Serrure.est_serrure(porte), "Un dictionnaire PORTE_VERROUILLEE reste une serrure")
	_verifier(Serrure.get_difficulte(porte) == 18, "Sa difficulté reste 18")
	_verifier(Serrure.get_competence(porte) == "crochetage", "Sa compétence reste le crochetage")
	# ⚠️ Une case VIDE n'est PAS une serrure déclarée : une case « PV » sans événement se crochète
	# parce que c'est le CODE de la case qui le dit (voir dungeon.gd), pas parce qu'elle est vide.
	_verifier(not Serrure.est_serrure({}), "Une case vide n'est pas une serrure déclarée")
	_verifier(Serrure.get_difficulte({}) == Serrure.DIFFICULTE_DEFAUT,
		"…mais sa difficulté retombe sur le défaut (%d)" % Serrure.DIFFICULTE_DEFAUT)


## Une FichePiege se lit avec les mêmes fonctions, qu'on la donne seule ou dans une case.
func test_une_fiche_de_piege_se_lit_comme_une_case() -> void:
	var fiche := FichePiege.new()
	fiche.id = "dards"
	fiche.nom = "Dards empoisonnés"
	fiche.seuil_detection = 15
	fiche.seuil_desamorcage = 25
	fiche.seuil_passif = 12
	fiche.indice = "Un mince rayon de lumière accroche du métal."
	fiche.cible = GameConstants.CiblagePiege.PREMIER
	fiche.text_message = "Un cliquetis, puis les dards partent !"

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "1d6"
	fiche.effets_piege.append(effet)

	# 1) la fiche SEULE (une règle peut la recevoir directement)
	_verifier(Fouille.get_type(fiche) == "PIEGE", "Une FichePiege seule est un PIEGE")
	_verifier(Fouille.est_cache(fiche), "Elle est cachée (seuil 15)")
	_verifier(Fouille.get_difficulte(fiche) == 15, "Sa détection est lue sur la fiche (15)")
	_verifier(Fouille.get_competence(fiche) == "investigation",
		"Sa fouille active est l'investigation, comme toute chose cachée")
	_verifier(Fouille.get_seuil_passif(fiche) == 12, "Son seuil de check passif est celui qu'elle déclare")
	_verifier(Fouille.get_indice_texte(fiche) == "Un mince rayon de lumière accroche du métal.",
		"Son indice est le sien (celui de la fiche, pas celui par défaut)")
	_verifier(CaseDonjon.get_seuil_desamorcage(fiche) == 25,
		"Son seuil de désamorçage est celui qu'elle déclare (25), pas 15 + malus")
	# ⚠️ La sauvegarde et l'état n'habitent PLUS la fiche du piège : chaque EffetCapacite porte les siens
	# (voir test_placeables), et le piège oppose la difficulté de sa DÉTECTION à la sauvegarde de ses effets.
	for champ_retire in ["autorise_sauvegarde", "dd_sauvegarde", "save_type_d20", "save_ability_d100",
			"statut_inflige", "niveau_effet"]:
		_verifier(fiche.get(champ_retire) == null,
			"La fiche de piège n'a plus de champ « %s »" % champ_retire)
	_verifier(CaseDonjon.get_capacite_d100(fiche) == null,
		"Sans capacité d100 déclarée, la case n'en lit aucune (le d20 l'ignore de toute façon)")
	_verifier(CaseDonjon.get_cible(fiche) == GameConstants.CiblagePiege.PREMIER,
		"…et son ciblage est celui qu'elle déclare (PREMIER)")
	_verifier(CaseDonjon.get_effets(fiche).size() == 1, "Elle porte un effet (le vocabulaire des pouvoirs)")
	_verifier(CaseDonjon.get_message(fiche) == "Un cliquetis, puis les dards partent !",
		"Son texte est lu sous `text_message`")

	# 2) LA MÊME FICHE dans une case : le chemin que prendra le donjon
	var case_piegee := { "type": "PIEGE", "piege": fiche }
	_verifier(Fouille.get_type(case_piegee) == "PIEGE", "Dans une case, c'est toujours un PIEGE")
	_verifier(Fouille.get_difficulte(case_piegee) == 15, "…à 15 de détection")
	_verifier(CaseDonjon.get_effets(case_piegee).size() == 1, "…avec son effet")

	# 3) ET LE GESTE, pour de vrai : `Piege.desamorcer` lit une fiche aussi bien qu'un dictionnaire.
	var regles := GameState.get_regles()
	if regles != null:
		fiche.seuil_desamorcage = 1
		var tentative := Piege.desamorcer(fiche, _deux_membres(), regles)
		_verifier(tentative.get("resultat") != null,
			"Un jet est bien joué contre une fiche (le seuil vient d'elle)")
		_verifier(tentative.get("reussi") == true, "…et un seuil de 1 se désamorce")
	else:
		push_error("  ✗ Aucun système de règles disponible (GameState.get_regles)")


## Une chose cachée : un placeable invisible tant qu'on ne l'a pas trouvé.
func test_un_placeable_cache() -> void:
	var trappe := FichePlaceable.new()
	trappe.id = "trappe_caveau"
	trappe.nom = "Trappe du caveau"
	trappe.code = "TRP"
	trappe.is_hidden = true
	trappe.seuil_detection = 20
	trappe.indice = "la poussière semble remuée par ici..."
	trappe.description_cachee = "Une trappe de bois, sous la poussière."
	trappe.couleur_carte = Color.SPRING_GREEN

	var case_cachee := { "type": "PLACEABLE", "placeable": trappe }
	_verifier(Fouille.get_type(trappe) == "PLACEABLE", "Un placeable caché est un PLACEABLE")
	_verifier(Fouille.get_type(case_cachee) == "PLACEABLE", "…et le reste dans une case")
	_verifier(Fouille.est_cache(trappe), "Il est caché (seuil 20)")
	_verifier(Fouille.get_competence(trappe) == "investigation",
		"Sa fouille ACTIVE est l'investigation (le check passif, lui, est la perception)")
	_verifier(Fouille.get_indice_texte(trappe) == "la poussière semble remuée par ici...",
		"Son indice est le sien")
	_verifier(Fouille.get_description(trappe) == "Une trappe de bois, sous la poussière.",
		"Sa description est la sienne")
	_verifier(Fouille.get_couleur_carte(trappe) == Color.SPRING_GREEN,
		"Sa couleur de mini-carte est la sienne")

	# Le même placeable, mais VISIBLE : il n'y a plus rien à fouiller.
	trappe.is_hidden = false
	_verifier(Fouille.get_type(trappe) == "", "Un placeable VISIBLE ne se fouille pas")
	_verifier(not Fouille.est_cache(trappe), "…il est en évidence")
	_verifier(Fouille.get_couleur_carte(trappe) == Color.SPRING_GREEN,
		"…mais il garde sa couleur sur la carte : la donnée ne dépend pas de la visibilité")


## Une porte de placeable : sa serrure, sa clé, sa compétence.
func test_un_placeable_serrure() -> void:
	var porte := FichePlaceable.new()
	porte.id = "porte_crypte"
	porte.code = "PDR"
	porte.est_face = true
	porte.bloque_le_passage = true
	porte.serrure_difficulte = 18
	porte.serrure_competence = "perception"
	porte.cle_requise = "cle_rouillee"
	var case_porte := { "placeable": porte }

	_verifier(Serrure.est_serrure(porte), "Un placeable qui déclare sa serrure est une serrure")
	_verifier(Serrure.est_serrure(case_porte), "…y compris porté par une case")
	_verifier(Serrure.get_difficulte(porte) == 18, "Sa difficulté est 18")
	_verifier(Serrure.get_competence(porte) == "perception", "Sa compétence est la sienne")
	_verifier(CaseDonjon.get_cle_requise(porte) == "cle_rouillee", "Sa clé est un identifiant")

	var sans_serrure := FichePlaceable.new()
	sans_serrure.code = "AUTEL"
	_verifier(not Serrure.est_serrure(sans_serrure), "Un autel sans serrure n'en est pas une")
	_verifier(not Serrure.est_serrure({ "placeable": sans_serrure }),
		"…ni une fois porté par une case")
	_verifier(CaseDonjon.get_serrure_difficulte(sans_serrure) == 0, "Sa difficulté de serrure est 0")

	# L'ancienne forme continue de marcher à côté de la nouvelle.
	_verifier(CaseDonjon.get_cle_requise({ "item_requis": "cle_de_fer" }) == "cle_de_fer",
		"L'ancienne clé s'écrivait « item_requis » : elle est toujours lue")


## Le piège d'un placeable : TOUT est dans sa FichePiege, et le placeable ne recopie rien.
func test_le_piege_d_un_placeable_vient_de_sa_fiche() -> void:
	var dards := FichePiege.new()
	dards.seuil_detection = 20

	var coffre := FichePlaceable.new()
	coffre.id = "coffre_piege"
	coffre.text_message = "Le couvercle cède : un ressort claque !"
	coffre.trap = dards
	var case_coffre := { "placeable": coffre }

	_verifier(CaseDonjon.get_piege(coffre) == dards, "Le piège du placeable est bien trouvé")
	_verifier(Fouille.get_type(case_coffre) == "PIEGE",
		"Une case qui porte un placeable piégé est un PIEGE (il se fouille)")
	_verifier(CaseDonjon.get_seuil_detection(case_coffre) == 20,
		"La détection est celle de la FICHE du piège (20)")
	_verifier(CaseDonjon.get_seuil_desamorcage(case_coffre) == 20 + Piege.MALUS_DESAMORCAGE,
		"…et le désamorçage suit ce seuil-là")
	_verifier(CaseDonjon.get_capacite_d100(case_coffre) == null,
		"Le coffre piégé n'a pas de capacité d100 déclarée (le d20 l'ignorerait de toute façon)")
	_verifier(CaseDonjon.get_message(case_coffre) == "Le couvercle cède : un ressort claque !",
		"Le texte du placeable l'emporte sur celui du piège")
	# La fiche du piège est la SEULE source : la changer change la case, sans rien recopier ailleurs.
	dards.seuil_detection = 25
	_verifier(CaseDonjon.get_seuil_detection(case_coffre) == 25,
		"Changer la fiche du piège change la case (25)")


## ⭐ Une case qui porte les deux formes : la ressource l'emporte.
func test_la_ressource_prime_sur_l_ancienne_forme() -> void:
	var fiche := FichePiege.new()
	fiche.seuil_detection = 25
	fiche.text_message = "Le mécanisme cède dans un nuage de poussière."

	var les_deux := {
		"type": "PIEGE",
		"difficulte": 10,
		"message": "ancien message",
		"piege": fiche,
	}
	_verifier(Fouille.get_difficulte(les_deux) == 25,
		"La ressource prime : 25 (et non les 10 de l'ancienne écriture)")
	_verifier(CaseDonjon.get_message(les_deux) == "Le mécanisme cède dans un nuage de poussière.",
		"…et son texte aussi")


## ⭐ Un piège en RESSOURCE blesse vraiment : ses `effets_piege` sont appliqués comme ceux d'un sort.
func test_les_effets_d_un_piege_en_ressource() -> void:
	var regles := GameState.get_regles()
	if regles == null:
		push_error("  ✗ Aucun système de règles disponible (GameState.get_regles)")
		return

	# Un identifiant d'état PRIS AU CATALOGUE (jamais écrit en dur : la donnée peut changer).
	var ids := Statuts.get_ids_des_fichiers()
	if ids.is_empty():
		push_error("  ✗ Aucun état du catalogue pour éprouver le piège")
		return
	var statut := str(ids[0])

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "2d6"
	effet.type_degats = GameConstants.TypeDegats.PERFORANT
	# ⚠️ L'ÉTAT VIT SUR L'EFFET (`statuts_infliges`), plus sur la fiche du piège.
	effet.statuts_infliges = PackedStringArray([statut])

	var dards := FichePiege.new()
	dards.nom = "Dards empoisonnés"
	dards.seuil_detection = 15
	dards.effets_piege.append(effet)

	var equipe := _deux_membres()
	var avant := 0
	for m in equipe:
		avant += m.pv_actuels
	var recit := Piege.declencher(dards, equipe, regles)
	var apres := 0
	for m in equipe:
		apres += m.pv_actuels
	_verifier(apres < avant, "Un piège en ressource BLESSE vraiment (%d → %d PV au total)" % [avant, apres])
	_verifier(recit.size() >= 3, "…et il le raconte (%d phrases)" % recit.size())
	for m in equipe:
		_verifier(m.a_le_statut(statut), "%s reçoit l'état porté par l'effet" % m.nom)

	# LA SAUVEGARDE RÉUSSIE : un DD de 1 sur l'EFFET, donc impossible à rater — et `si_reussite` décide de tout.
	var evitable := FichePiege.new()
	evitable.nom = "Dalle à retardement"
	var souffle := EffetCapacite.new()
	souffle.type = GameConstants.Effect.DAMAGE
	souffle.formule = "2d6"
	# ⚠️ Sans `sauvegarde` déclarée sur l'effet, AUCUN jet n'est joué : c'est la règle du d20.
	souffle.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	souffle.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	# Le DD de sauvegarde est celui de l'EFFET (`dd_fixe`), pas la détection du piège.
	souffle.dd_fixe = 1
	evitable.effets_piege.append(souffle)
	var saufs := _deux_membres()
	Piege.declencher(evitable, saufs, regles)
	_verifier(saufs[0].pv_actuels == 60 and saufs[1].pv_actuels == 60,
		"Une sauvegarde réussie ANNULE tout (%d et %d PV sur 60)" % [saufs[0].pv_actuels, saufs[1].pv_actuels])

	# LA DEMI-MESURE : les dégâts passent, mais réduits de moitié.
	var amorti := FichePiege.new()
	amorti.nom = "Souffle amorti"
	var partiel := EffetCapacite.new()
	partiel.type = GameConstants.Effect.DAMAGE
	partiel.formule = "4"
	partiel.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	partiel.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	partiel.dd_fixe = 1
	amorti.effets_piege.append(partiel)
	var amortis := _deux_membres()
	Piege.declencher(amorti, amortis, regles)
	_verifier(amortis[0].pv_actuels == 58,
		"Demi-dégâts : 4 devient 2 (60 → %d PV)" % amortis[0].pv_actuels)

	# ET L'ANCIENNE FORME n'est pas passée par là : un dictionnaire se déclenche comme avant.
	var ancien := { "type": "PIEGE", "degats": "4", "message": "Une dalle claque." }
	var vieux := _deux_membres()
	var recit_ancien := Piege.declencher(ancien, vieux, regles)
	_verifier(vieux[0].pv_actuels == 56, "Un dictionnaire garde son ancien chemin (60 → %d PV)" % vieux[0].pv_actuels)
	# 1 message + 1 phrase de dégâts PAR MEMBRE (le piège prend toute la troupe) : 3.
	_verifier(recit_ancien.size() == 3, "…et ses phrases d'avant (%d : le message et les deux victimes)" % recit_ancien.size())


## ⭐⭐⭐ LA DÉTECTION ET LE DD DE SAUVEGARDE SONT DEUX CHOSES : repérer un piège (Investigation contre
## `seuil_detection`) ne dit RIEN de la difficulté pour résister à ses effets. Le DD de sauvegarde est celui
## de l'EFFET (`EffetCapacite.dd_fixe`) ; à défaut, celui par défaut d'un effet sans lanceur. Jamais la
## détection.
func test_le_dd_de_sauvegarde_vient_de_l_effet_pas_de_la_detection() -> void:
	var regles := GameState.get_regles()
	if regles == null:
		push_error("  ✗ Aucun système de règles disponible (GameState.get_regles)")
		return

	# 1) Un piège FACILE À REPÉRER (seuil 1) dont l'effet écrit un DD impossible à atteindre (1000) : la
	#    sauvegarde RATE, les dégâts passent — la détection de 1 n'a pas servi de DD.
	var piege_facile := FichePiege.new()
	piege_facile.nom = "Dalle facile à voir"
	piege_facile.seuil_detection = 1
	var effet_fort := EffetCapacite.new()
	effet_fort.type = GameConstants.Effect.DAMAGE
	effet_fort.formule = "4"
	effet_fort.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet_fort.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	effet_fort.dd_fixe = 1000
	piege_facile.effets_piege.append(effet_fort)
	var rates := _deux_membres()
	Piege.declencher(piege_facile, rates, regles)
	for membre in rates:
		_egal(60 - membre.pv_actuels, 4,
			"%s encaisse tout : la sauvegarde se joue contre les 1000 de l'EFFET, pas contre la détection (1)"
			% membre.nom)

	# 2) Un piège DIFFICILE À REPÉRER (seuil 99) dont l'effet écrit un DD de 1 : la sauvegarde RÉUSSIT et
	#    l'effet est annulé — la détection de 99 n'a pas rendu la sauvegarde plus dure.
	var piege_coree := FichePiege.new()
	piege_coree.nom = "Dalle bien cachée"
	piege_coree.seuil_detection = 99
	var effet_doux := EffetCapacite.new()
	effet_doux.type = GameConstants.Effect.DAMAGE
	effet_doux.formule = "4"
	effet_doux.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet_doux.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	effet_doux.dd_fixe = 1
	piege_coree.effets_piege.append(effet_doux)
	var sauves := _deux_membres()
	Piege.declencher(piege_coree, sauves, regles)
	for membre in sauves:
		_egal(membre.pv_actuels, 60,
			"%s réussit sa sauvegarde contre le DD de 1 de l'effet, malgré une détection de 99" % membre.nom)

	# 3) Sans `dd_fixe`, le DD est celui des règles pour un effet SANS lanceur (jamais la détection).
	var attendu := GameConstants.DD_BASE
	if regles is ReglesD100:
		attendu = ReglesD100.SEUIL_SAUVEGARDE_DEFAUT
	_egal(EffetCapacite.dd_par_defaut_sans_lanceur(), attendu,
		"Sans dd_fixe, un effet sans lanceur se joue au DD par défaut du système")
	var nu := EffetCapacite.new()
	_egal(nu.get_dd(null), attendu, "…et c'est ce que get_dd(null) annonce")


## Deux membres vivants, pour que la troupe visée soit crédible.
func _deux_membres() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for nom in ["Ragnar", "Vesper"]:
		var membre := FicheEntite.new()
		membre.nom = nom
		membre.pv_max = 60
		membre.pv_actuels = 60
		membre.force = 12
		membre.dexterite = 12
		membre.constitution = 12
		membre.intelligence = 12
		membre.sagesse = 12
		membre.chance = 12
		liste.append(membre)
	return liste
