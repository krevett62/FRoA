extends Node

## FICHEPIEGE & FICHEPLACEABLE — les deux fiches du donjon qui viennent d'arriver.
##
## Ce qui est vérifié ici : qu'un piège sait se repérer, se désamorcer et se sauvegarder ; qu'un
## placeable sait se cacher, se crocheter, porter un piège et contenir un butin ; et que les
## DÉPASSEMENTS du placeable priment CHAMP PAR CHAMP sur la fiche du piège (le spécifique prime sur
## le général, comme pour le trésor).

func _init() -> void:
	print("--- FichePiege & FichePlaceable ---")
	test_le_piege_par_defaut()
	test_les_effets_du_piege()
	test_le_placeable_cache()
	test_les_depassements_du_piege()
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
	_verifier(cache.get_dd_sauvegarde() == 15, "Le DD de sauvegarde retombe sur la détection (15)")
	cache.seuil_desamorcage = 25
	_verifier(cache.get_difficulte_desamorcage() == 25, "Un seuil de désamorçage écrit l'emporte (25)")
	cache.dd_sauvegarde = 18
	_verifier(cache.get_dd_sauvegarde() == 18, "Un DD de sauvegarde écrit l'emporte (18)")
	_verifier(cache.get_competence() == "desamorcage",
		"Sans compétence nommée, c'est celle des règles : « desamorcage »")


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
	_verifier(piege.cible == GameConstants.Target.ALL, "Par défaut, le piège prend toute la troupe")


## Une porte dérobée : cachée, elle ne se voit pas ; révélée, elle se traverse — et se crochète.
func test_le_placeable_cache() -> void:
	var porte := FichePlaceable.new()
	_verifier(not porte.is_hidden, "Un placeable est VISIBLE par défaut")
	_verifier(porte.seuil_detection == 0, "…et sans seuil de détection")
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


## ⭐ LE CŒUR : un placeable réutilise une fiche de piège, et peut la durcir sur SA case.
func test_les_depassements_du_piege() -> void:
	var dards := FichePiege.new()
	dards.seuil_detection = 20
	dards.seuil_desamorcage = 22
	dards.autorise_sauvegarde = true
	dards.dd_sauvegarde = 16
	dards.save_type_d20 = GameConstants.TypeSauvegarde.REFLEXE
	dards.save_ability_d100 = GameConstants.Abilities.DEXTERITY

	var coffre := FichePlaceable.new()
	_verifier(not coffre.a_un_piege(), "Un placeable sans piège n'en a pas")
	coffre.trap = dards
	_verifier(coffre.a_un_piege(), "Il porte maintenant le piège à dards")
	_verifier(coffre.get_trap_detection() == 20, "Sans dépassement, c'est la FICHE qui répond (20)")
	_verifier(coffre.get_trap_desamorcage() == 22, "…pour le désamorçage aussi (22)")
	_verifier(coffre.autorise_sauvegarde_du_piege(), "…et pour la sauvegarde (la fiche l'autorise)")
	_verifier(coffre.get_trap_dd_sauvegarde() == 16, "DD 16, celui de la fiche")
	_verifier(coffre.get_trap_save_type_d20() == GameConstants.TypeSauvegarde.REFLEXE,
		"Type de sauvegarde d20 : RÉFLEXE, celui de la fiche")

	# Le même piège, mais plus dur ICI : la détection monte, le reste suit la fiche.
	coffre.trap_detection = 25
	_verifier(coffre.get_trap_detection() == 25, "Un dépassement écrit l'emporte : détection 25")
	_verifier(coffre.get_trap_desamorcage() == 22, "…et les autres champs restent à la fiche (22)")
	coffre.trap_dd_sauvegarde = 19
	coffre.trap_save_type_d20 = GameConstants.TypeSauvegarde.VIGUEUR
	_verifier(coffre.get_trap_dd_sauvegarde() == 19, "DD 19 ici précisément")
	_verifier(coffre.get_trap_save_type_d20() == GameConstants.TypeSauvegarde.VIGUEUR,
		"Vigueur ici précisément — le piège partagé n'a pas bougé")
	_verifier(dards.save_type_d20 == GameConstants.TypeSauvegarde.REFLEXE,
		"…et la FICHE partagée est intacte : rien n'a été écrit dedans")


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
