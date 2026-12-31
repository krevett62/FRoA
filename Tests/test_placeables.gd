extends Node

## FICHEPIEGE & FICHEPLACEABLE — les deux fiches du donjon qui viennent d'arriver.
##
## Ce qui est vérifié ici : qu'un piège sait se repérer, se désamorcer et se sauvegarder ; qu'un
## placeable sait se cacher, se crocheter, porter un piège et contenir un butin ; et que le piège d'un
## placeable est TOUT ENTIER dans sa FichePiege — rien n'est recopié sur le placeable.

func _init() -> void:
	print("--- FichePiege & FichePlaceable ---")
	test_le_piege_par_defaut()
	test_les_effets_du_piege()
	test_le_placeable_cache()
	test_le_piege_porte_vient_de_sa_fiche()
	test_le_butin_du_placeable()

func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
	else:
		push_error("  ✗ " + message)


## Un piège sans seuil est en évidence ; avec un seuil, il se repère puis se désamorce plus durement.
func test_le_piege_par_defaut() -> void:
	var evident := FichePiege.new()
	_verifier(not evident.est_cache(), "Un piège à seuil 0 est EN ÉVIDENCE : rien à fouiller")
	_verifier(evident.get_difficulte_desamorcage() == Piege.MALUS_DESAMORCAGE,
		"Son désamorçage vaut le seul malus habituel (%d)" % Piege.MALUS_DESAMORCAGE)

	var cache := FichePiege.new()
	cache.seuil_detection = 15
	_verifier(cache.est_cache(), "Un piège à seuil 15 est CACHÉ")
	_verifier(cache.get_difficulte_desamorcage() == 15 + Piege.MALUS_DESAMORCAGE,
		"Désamorçage = détection + malus = %d" % (15 + Piege.MALUS_DESAMORCAGE))
	cache.seuil_desamorcage = 25
	_verifier(cache.get_difficulte_desamorcage() == 25, "Un seuil de désamorçage écrit l'emporte (25)")
	_verifier(cache.seuil_passif == 10,
		"Le seuil du check passif est 10 par défaut (la perception passive d'un personnage sans bonus)")
	_verifier(cache.cible == GameConstants.CiblagePiege.EQUIPE,
		"Par défaut, le piège prend toute l'ÉQUIPE")
	_verifier(cache.get("competence") == null,
		"La compétence n'est plus un champ du piège : repérer et désamorcer ont leurs règles")
	# ⚠️ NI sauvegarde NI état au niveau du piège : chaque EffetCapacite porte les siens, et le piège oppose la
	# difficulté de sa DÉTECTION à la sauvegarde de ses effets (voir test_piege_jet_d_attaque).
	for champ_retire in ["autorise_sauvegarde", "dd_sauvegarde", "save_type_d20", "save_ability_d100",
			"statut_inflige", "niveau_effet"]:
		_verifier(cache.get(champ_retire) == null,
			"La fiche de piège n'a plus de champ « %s »" % champ_retire)
	_verifier(not cache.has_method("get_dd_sauvegarde"),
		"…ni de get_dd_sauvegarde : sauvegarde et DD de sauvegarde se lisent sur l'effet (dd_fixe) — la détection ne les règle pas")
	_verifier(cache.capacite_d100 == null,
		"Une fiche neuve ne porte aucune capacité d100 (le d100 retombe alors sur ses effets)")
	_verifier(not cache.jet_attaque, "…ni de jet d'attaque (d20 seulement)")


## Les effets sont ceux des pouvoirs : des EffetCapacite, avec leur formule et leur sauvegarde.
func test_les_effets_du_piege() -> void:
	var piege := FichePiege.new()
	_verifier(piege.est_vide(), "Une fiche de piège sans effet ne fait rien")

	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	degats.formule = "2d6"
	degats.type_degats = GameConstants.TypeDegats.PERFORANT
	degats.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	degats.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	piege.effets_piege.append(degats)

	_verifier(not piege.est_vide(), "Elle porte maintenant un effet")
	_verifier(piege.effets_piege.size() == 1, "Un seul effet")
	_verifier(piege.effets_piege[0].formule_effective(1, 0) == "2d6",
		"L'effet est un vrai EffetCapacite : sa formule est lisible (« %s »)"
		% piege.effets_piege[0].formule_effective(1, 0))
	_verifier(piege.effets_piege[0].si_reussite == GameConstants.EffetSauvegarde.DEMI_DEGATS,
		"C'est l'EFFET qui dit ce qu'une sauvegarde réussie laisse passer (demi-dégâts)")
	_verifier(piege.cible == GameConstants.CiblagePiege.EQUIPE, "Par défaut, le piège prend toute la troupe")


## Une porte dérobée : cachée, elle ne se voit pas ; révélée, elle se traverse — et se crochète.
func test_le_placeable_cache() -> void:
	var porte := FichePlaceable.new()
	_verifier(not porte.is_hidden, "Un placeable est VISIBLE par défaut")
	_verifier(porte.seuil_detection == 0, "…et sans seuil de détection")
	_verifier(porte.seuil_passif == 10, "…et le seuil de son check passif est 10 par défaut")
	porte.is_hidden = true
	porte.seuil_detection = 20
	porte.code = "PDR"
	porte.est_face = true
	porte.bloque_le_passage = true
	porte.serrure_difficulte = 18
	_verifier(porte.is_hidden and porte.seuil_detection == 20, "Une porte dérobée : cachée, seuil 20")
	_verifier(porte.code == "PDR", "Son code de case est « PDR » — un mot, comme la carte les lit")
	_verifier(porte.est_face and porte.bloque_le_passage,
		"Elle occupe une FACE (on la voit) et bloque le passage (on ne la traverse pas)")
	_verifier(porte.cle_requise == "", "Sans clé nommée, seul le crochetage ouvre")
	_verifier(porte.serrure_competence == "",
		"…et la compétence reste celle des règles (« crochetage »)")


## ⭐ LE CŒUR : le piège d'un placeable est TOUT ENTIER dans sa fiche — aucune copie, aucun dépassement.
func test_le_piege_porte_vient_de_sa_fiche() -> void:
	var dards := FichePiege.new()
	dards.seuil_detection = 20
	dards.seuil_desamorcage = 22
	dards.seuil_passif = 14
	dards.indice = "Un déclic à peine audible."
	dards.cible = GameConstants.CiblagePiege.PREMIER
	# La sauvegarde ET l'état sont ceux des EFFETS du piège (`EffetCapacite`), pas de la fiche du piège.
	var effet_des_dards := EffetCapacite.new()
	effet_des_dards.type = GameConstants.Effect.DAMAGE
	effet_des_dards.formule = "1d4"
	effet_des_dards.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet_des_dards.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	dards.effets_piege.append(effet_des_dards)

	var coffre := FichePlaceable.new()
	_verifier(not coffre.a_un_piege(), "Un placeable sans piège n'en a pas")
	coffre.trap = dards
	_verifier(coffre.a_un_piege(), "Il porte maintenant le piège à dards")
	# ⚠️ Les anciens champs `trap_*` n'existent plus : le placeable ne recopie rien du piège.
	for ancien in [
		"trap_detection", "trap_desamorcage", "trap_sauvegarde",
		"trap_dd_sauvegarde", "trap_save_type_d20", "trap_save_ability_d100",
	]:
		_verifier(coffre.get(ancien) == null, "Le placeable n'a plus de champ « %s »" % ancien)

	var case_du_coffre := { "placeable": coffre }
	_verifier(CaseDonjon.get_seuil_detection(case_du_coffre) == 20, "La détection vient de la FICHE (20)")
	_verifier(CaseDonjon.get_seuil_desamorcage(case_du_coffre) == 22, "Le désamorçage aussi (22)")
	_verifier(CaseDonjon.get_effets(case_du_coffre).size() == 1,
		"Les effets viennent de la fiche du piège (un seul)")
	_verifier(CaseDonjon.get_effets(case_du_coffre)[0].sauvegarde == GameConstants.TypeSauvegarde.REFLEXE,
		"…et c'est l'EFFET qui déclare sa sauvegarde (RÉFLEXE)")
	_verifier(CaseDonjon.get_effets(case_du_coffre)[0].si_reussite == GameConstants.EffetSauvegarde.DEMI_DEGATS,
		"…et ce qu'un jet réussi change (demi-dégâts)")
	_verifier(CaseDonjon.get_capacite_d100(case_du_coffre) == null,
		"Aucune capacité d100 déclarée : le d100 retomberait sur les mêmes effets")
	_verifier(CaseDonjon.get_cible(case_du_coffre) == GameConstants.CiblagePiege.PREMIER,
		"La cible du piège vient aussi de la fiche")
	_verifier(Fouille.get_seuil_passif(case_du_coffre) == 14, "Le seuil passif vient de la fiche")
	_verifier(Fouille.get_indice_texte(case_du_coffre) == "Un déclic à peine audible.",
		"…et son indice aussi")

	# Modifier la fiche change ce que lit la case : une seule source, rien à synchroniser.
	dards.seuil_detection = 25
	_verifier(CaseDonjon.get_seuil_detection(case_du_coffre) == 25,
		"Changer la fiche change la case : une seule source")


## Le butin d'un placeable suit EXACTEMENT la règle d'une créature : le spécifique prime sur le
## général, l'or se lit par champ, et une table dont tous les poids sont à 0 n'en est pas une.
func test_le_butin_du_placeable() -> void:
	var partagee := FicheTresor.new()
	partagee.or_tresor = "2d6"
	partagee.chance = 100
	partagee.tirages = "1d1"
	# ⭐⭐⭐ L'OBJET DU BUTIN EST MONTÉ ICI, PAS PRIS AU CATALOGUE (convention du projet, voir test_menu_camp) : une
	# table de butin ne se soucie pas de CE QU'EST l'objet, seulement de le porter. Le charger par son chemin
	# casserait le jour où le fichier déménage — ce qui est arrivé aux trésors, partis dans d20_edited.
	var objet_du_butin := FicheItem.new()
	objet_du_butin.id = "objet_de_butin_du_test"
	objet_du_butin.nom = "Objet de butin du test"
	objet_du_butin.type = GameConstants.TypeItem.TRESOR
	objet_du_butin.valeur_or = 10
	partagee.entrees = [{ "item": objet_du_butin, "poids": 50, "qte": "1" }]

	var coffre := FichePlaceable.new()
	coffre.fiche_tresor = partagee
	_verifier(not coffre.a_une_table_propre(), "Sans table propre, c'est la fiche partagée qui parle")
	_verifier(coffre.get_chance_effective() == 100, "Sa chance : 100")
	_verifier(coffre.get_tirages_effectifs() == "1d1", "Ses tirages : 1d1")
	_verifier(coffre.get_or_effectif() == "2d6", "Son or : 2d6")
	_verifier(coffre.get_entrees_tirables().size() == 1, "Une entrée tirable dans la table partagée")

	# Un coffre vide : le butin peut être nul, et c'est une réponse honnête.
	var vide := FichePlaceable.new()
	_verifier(vide.get_or_effectif() == "", "Un placeable sans rien ne donne aucun or")
	_verifier(vide.get_entrees_tirables().is_empty(), "…ni aucun objet")
	_verifier(vide.tirer_butin().gold == 0, "Son tirage rend 0 pièce")
	_verifier((vide.tirer_butin().items as Array).is_empty(), "…et rien à ramasser")

	# Une table écrite POUR LUI, dont une seule entrée est à poids 0 : ce n'est pas une table.
	coffre.table_de_tresor = [{ "item": objet_du_butin, "poids": 0, "qte": "1" }]
	_verifier(not coffre.a_une_table_propre(),
		"Une table dont le seul poids est à 0 n'est pas une table propre : la fiche reprend la main")
	_verifier(coffre.get_or_effectif() == "2d6", "…et l'or reste celui de la fiche (par champ)")

	# Maintenant une vraie table propre : elle commande, avec SA chance et SES tirages.
	coffre.table_de_tresor = [{ "item": objet_du_butin, "poids": 50, "qte": "1d2" }]
	coffre.chance_de_tresor = 100
	coffre.goldvalue = "7"
	_verifier(coffre.a_une_table_propre(), "Avec une entrée tirable, la table propre commande")
	_verifier(coffre.get_or_effectif() == "7", "Son or est le sien : 7")
	var butin := coffre.tirer_butin()
	_verifier(butin.gold == 7, "Le tirage donne bien 7 pièces")
	_verifier((butin.items as Array).size() >= 1, "…et au moins un objet (1d2 tirages)")
