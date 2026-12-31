extends Node

## LE BUTIN FIXE, LE BUTIN CACHÉ, ET L'ÉCHEC DE JUSTESSE.
##
## Trois règles neuves, vérifiées ici :
##  • une entrée « toujours » tombe à CHAQUE fois — c'est la RÉCOMPENSE écrite d'avance, et le MIX
##    (« deux objets annoncés + un tirage pour le reste ») ;
##  • un placeable peut cacher un butin SUPPLÉMENTAIRE derrière un `dd_fouille` (le double fond) ;
##  • un désamorçage raté de cinq points ou moins ne déclenche RIEN (d20 ; 25 % en d100).

func _init() -> void:
	print("--- Butin fixe, butin caché, échec de justesse ---")
	test_une_recompense_fixe_tombe_toujours()
	test_le_mix_fixe_et_tirage()
	test_les_entrees_ecartees()
	test_la_cache_d_un_placeable()
	test_l_echec_de_justesse()


func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
	else:
		push_error("  ✗ " + message)


func _egal(attendu: Variant, obtenu: Variant, message: String) -> void:
	if attendu == obtenu:
		print("  ✓ ", message)
	else:
		push_error("  ✗ %s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## 1. LA RÉCOMPENSE FIXE — une entrée « toujours »
## ==============================================================================

func test_une_recompense_fixe_tombe_toujours() -> void:
	var epee := _un_item("Épée de famille")
	var table: Array[Dictionary] = [
		{ "item": epee, "toujours": true, "poids": 10, "qte": "1" },
	]
	_verifier(Butin.a_une_table_propre(table), "Une table de récompense fixe EST une table propre")
	_egal(FicheRencontre.get_entrees_fixes(table).size(), 1, "…elle a une entrée fixe")
	_egal(FicheRencontre.get_entrees_tirables(table).size(), 0, "…qui n'est PAS tirable au hasard")

	var toujours_la := true
	for _i in range(20):
		var butin := Butin.tirer_butin("250", table, null, 100, "1d1")
		if butin.gold != 250 or butin.items.size() != 1 or butin.items[0] != epee:
			toujours_la = false
	_verifier(toujours_la, "20 ouvertures : toujours 250 po et l'épée, sans un seul dé")

	# La même chose par une FICHE DE TRÉSOR partagée (le chemin de `FicheTresor.tirer_butin`).
	var fiche := FicheTresor.new()
	fiche.nom = "Récompense du seigneur"
	fiche.or_tresor = "100"
	fiche.entrees.append({ "item": epee, "toujours": true, "poids": 10 })
	_verifier(not fiche.est_vide(), "Une fiche faite d'une récompense fixe n'est pas vide")
	var par_fiche := fiche.tirer_butin()
	_egal(par_fiche.gold, 100, "…elle donne son or")
	_egal(par_fiche.items.size(), 1, "…et son objet, toujours le même")
	_egal(par_fiche.items[0], epee, "…le bon")


## ⭐ LE MIX, qui est le vrai besoin : deux objets ANNONCÉS, et un tirage pour le reste.
func test_le_mix_fixe_et_tirage() -> void:
	var cle := _un_item("Clé de bronze")
	var anneau := _un_item("Anneau gravé")
	var perle := _un_item("Perle")
	var table: Array[Dictionary] = [
		{ "item": cle, "toujours": true, "poids": 10 },
		{ "item": anneau, "toujours": true, "poids": 10 },
		{ "item": perle, "poids": 50 },
	]
	_egal(FicheRencontre.get_entrees_fixes(table).size(), 2, "Deux entrées fixes")
	_egal(FicheRencontre.get_entrees_tirables(table).size(), 1, "…et une seule à tirer au hasard")

	var bon := true
	for _i in range(20):
		var butin := Butin.tirer_butin("", table, null, 100, "1d1")
		if not (cle in butin.items) or not (anneau in butin.items):
			bon = false
		if butin.items.size() < 2 or butin.items.size() > 3:
			bon = false
	_verifier(bon, "20 ouvertures : les deux objets annoncés TOUJOURS là, plus zéro ou une perle")

	# Et sans chance du tout, la récompense fixe tombe quand même : elle ne dépend pas du hasard.
	var sans_chance := Butin.tirer_butin("", table, null, 0, "1d1")
	_verifier((cle in sans_chance.items) and (anneau in sans_chance.items),
		"À 0 % de chance, les objets annoncés tombent quand même (le tirage, non)")
	_egal(sans_chance.items.size(), 2, "…et rien de plus")


func test_les_entrees_ecartees() -> void:
	var jamais := _un_item("Objet jamais")
	var maudit := _un_item("Objet non droppable", false)
	var table: Array[Dictionary] = [
		{ "item": jamais, "toujours": true, "poids": 0 },
		{ "item": maudit, "toujours": true, "poids": 10 },
	]
	_egal(FicheRencontre.get_entrees_fixes(table).size(), 1, "Un poids de 0 écarte une entrée fixe aussi")
	var butin := Butin.tirer_butin("", table, null, 100, "1d1")
	_egal(butin.items.size(), 0, "…et un objet non droppable ne tombe pas, même annoncé")
	_egal(butin.gold, 0, "…et l'or absent reste à zéro")


## ==============================================================================
## 2. LE BUTIN CACHÉ D'UN PLACEABLE (le double fond)
## ==============================================================================

func test_la_cache_d_un_placeable() -> void:
	var lingot := _un_item("Lingot d'argent")
	var coffre := FichePlaceable.new()
	coffre.nom = "Coffre de pierre"
	_verifier(not coffre.a_un_butin_cache(), "Sans dd_fouille, un placeable ne cache rien")
	coffre.dd_fouille = 12
	_verifier(not coffre.a_un_butin_cache(), "Un seuil sans rien à cacher ne cache rien")

	coffre.goldvalue_cache = "40"
	coffre.table_de_tresor_cache.append({ "item": lingot, "toujours": true, "poids": 10 })
	_verifier(coffre.a_un_butin_cache(), "Avec un seuil ET un bloc, il cache quelque chose")
	_egal(coffre.seuil_passif_cache, 10, "Le seuil passif du butin caché est 10 par défaut")
	_egal(coffre.get_or_effectif_cache(), "40", "L'or caché se lit")
	var cache := coffre.tirer_butin_cache()
	_egal(cache.gold, 40, "…il tombe quand on le tire")
	_egal(cache.items.size(), 1, "…avec l'objet annoncé")
	_egal(cache.items[0], lingot, "…le bon")

	# L'INDICE PASSIF DU BUTIN CACHÉ a SON seuil et SON texte (jamais ceux de la chose cachée).
	coffre.seuil_passif = 99
	coffre.indice = "Indice de la chose cachée"
	coffre.seuil_passif_cache = 1
	coffre.texte_indice = "Le fond du coffre sonne creux."
	_verifier(Fouille.indice_du_butin_cache(coffre, _deux_enqueteurs(), GameState.get_regles())
		.contains("Le fond du coffre sonne creux."),
		"Avec son seuil passif bas, le butin caché donne SON texte d'indice")
	coffre.seuil_passif_cache = 100
	_egal(Fouille.indice_du_butin_cache(coffre, _deux_enqueteurs(), GameState.get_regles()), "",
		"Avec un seuil passif haut, le butin caché ne dit rien")
	coffre.seuil_passif_cache = 10

	# LA RECHERCHE : la compétence est l'INVESTIGATION, le seuil est `dd_fouille`.
	var equipe := _deux_enqueteurs()
	var case_du_coffre := { "type": "PLACEABLE", "placeable": coffre }
	_egal(Fouille.get_type(case_du_coffre), "",
		"Un placeable VISIBLE n'est pas une « chose cachée » : la cache est une AUTRE recherche")

	coffre.dd_fouille = 100
	var trop_dur := Fouille.chercher_butin_cache(case_du_coffre, equipe, GameState.get_regles())
	_verifier(not bool(trop_dur["trouve"]), "Contre 100, on ne trouve pas la cache")

	coffre.dd_fouille = 1
	coffre.texte_decouvert = "Un double fond dissimulé s'ouvre sous la paille."
	var trouve := Fouille.chercher_butin_cache(case_du_coffre, equipe, GameState.get_regles())
	_verifier(bool(trouve["trouve"]), "Contre 1, on la trouve toujours")
	_verifier((trouve["phrases"] as Array).size() == 1, "…et on le raconte")
	_egal(str((trouve["phrases"] as Array)[0]), coffre.texte_decouvert,
		"…avec le `texte_decouvert` du butin caché")
	_verifier((trouve["qui"] as FicheEntite) != null, "…en nommant celui qui a cherché")
	_egal(Fouille.COMPETENCE_BUTIN_CACHE, "investigation", "C'est l'investigation qui cherche")

	# LE CAS RÉUNI : un placeable caché sans `dd_fouille` qui livre son butin sur le jet de la chose cachée.
	var unite := FichePlaceable.new()
	unite.nom = "Dalle au trésor"
	unite.is_hidden = true
	unite.seuil_detection = 15
	unite.decouvre_le_butin_cache_aussi = true
	unite.goldvalue_cache = "12"
	_verifier(unite.a_un_butin_cache(),
		"`is_hidden` + `decouvre_le_butin_cache_aussi` + un contenu : la cache existe même sans `dd_fouille`")
	unite.goldvalue_cache = ""
	_verifier(not unite.a_un_butin_cache(), "…mais un contenu vide ne fait toujours rien")

	# Sans cache du tout, la recherche ne dit rien et ne joue rien.
	var nue := { "type": "PLACEABLE", "placeable": FichePlaceable.new() }
	var rien := Fouille.chercher_butin_cache(nue, equipe, GameState.get_regles())
	_verifier(not bool(rien["trouve"]) and rien["resultat"] == null, "Sans cache, rien n'est joué")


## ==============================================================================
## 3. L'ÉCHEC DE JUSTESSE (le désamorçage)
## ==============================================================================

func test_l_echec_de_justesse() -> void:
	var regles := GameState.get_regles()
	if regles == null:
		push_error("  ✗ Aucun système de règles disponible (GameState.get_regles)")
		return

	var r := ResultatCompetence.new()
	r.reussi = false
	r.difficulte = 15
	r.total = 10
	_verifier(not regles.a_echoue_de_loin(r), "Raté de 5 points EXACTEMENT : rien ne se déclenche")
	r.total = 9
	_verifier(regles.a_echoue_de_loin(r), "Raté de 6 points : c'est un échec cuisant")
	r.reussi = true
	_verifier(not regles.a_echoue_de_loin(r), "Réussi : pas d'échec du tout")
	r.valide = false
	_verifier(not regles.a_echoue_de_loin(r),
		"Test invalide : rien n'a été joué, donc rien ne se déclenche")

	# Et par le GESTE : un désamorçage impossible est un échec cuisant, et le module le dit.
	var piege := { "type": "PIEGE", "seuil_detection": 15, "seuil_desamorcage": 1000 }
	var tentative := Piege.desamorcer(piege, _deux_enqueteurs(), regles)
	_verifier(tentative.has("echoue_de_loin"), "Piege.desamorcer ANNONCE si l'échec est cuisant")
	_verifier(bool(tentative["echoue_de_loin"]), "Contre 1000, l'échec est cuisant")
	_verifier(not bool(tentative["reussi"]), "…et le piège n'est pas désamorcé")


## ==============================================================================
## LA TROUPE ET LES PETITES MAINS DU TEST
## ==============================================================================

func _un_item(nom: String, droppable: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.nom = nom
	item.droppable = droppable
	return item


## Deux enquêteurs : Intelligence 20, soit +5 à l'investigation en d20 — de quoi réussir à coup sûr
## un seuil de 1, et ne jamais approcher un seuil de 100.
func _deux_enqueteurs() -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	for nom in ["Ragnar", "Mélisande"]:
		var membre := FicheEntite.new()
		membre.nom = nom
		membre.pv_max = 30
		membre.pv_actuels = 30
		membre.intelligence = 20
		membre.sagesse = 12
		membre.force = 12
		membre.dexterite = 12
		membre.constitution = 12
		membre.chance = 12
		membre.classe_armure = 10
		equipe.append(membre)
	return equipe
