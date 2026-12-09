extends Node
## `Docs/VBA/items_vers_tres.gd` lit la feuille « Item data » et écrit un `FicheItem` par objet
## dans `res://Resources/Items/d100_ps4/`. Ce fichier ne juge pas l'équilibrage : il vérifie que
## la feuille et les ressources disent la MÊME CHOSE.

const CHEMIN_TSV := "res://Docs/VBA/item_data.tsv"
const DOSSIER := "res://Resources/Items/d100_ps4"
const OUTIL := preload("res://Docs/VBA/items_vers_tres.gd")

var echecs: Array[String] = []


## ==============================================================================
## 1. LE CATALOGUE SE CHARGE
## ==============================================================================

func test_le_catalogue_se_charge() -> void:
	_debut("Tout le catalogue des objets se charge")
	var fichiers := _fichiers(DOSSIER)
	_verifier(fichiers.size() >= 100, "Le dossier porte le catalogue (%d objets)" % fichiers.size())

	var noms := {}
	var avec_resistance := 0
	var avec_pouvoir := 0
	var avec_touche := 0
	var avec_prix := 0
	var consommables := 0
	for chemin in fichiers:
		var item: FicheItem = load(chemin)
		_verifier(item != null, "%s se charge" % chemin)
		if item == null:
			continue
		_verifier(not item.nom.is_empty(), "%s a un nom" % chemin)
		_verifier(not noms.has(item.nom.to_lower()), "Le nom « %s » est unique" % item.nom)
		noms[item.nom.to_lower()] = true
		# Le classeur laisse des prix à 0 — Elsydeon, une bague de scénario, un objet « Blank » — :
		# ce n'est pas une erreur, et la boutique les ignore d'elle-même (elle ne vend que
		# `valeur_or > 0`). On compte donc les objets vendables au lieu d'exiger un prix.
		if item.valeur_or > 0:
			avec_prix += 1
		if not item.bonus_resistances.is_empty():
			avec_resistance += 1
		if not item.capacite_utilisation.is_empty():
			avec_pouvoir += 1
		if not item.capacites_sur_touche.is_empty():
			avec_touche += 1
		if item.type == GameConstants.TypeItem.CONSOMMABLE:
			consommables += 1

	print("  %d objet(s) chargé(s), %d consommable(s)" % [noms.size(), consommables])
	_verifier(avec_prix > 100, "La plupart des objets sont vendables (%d)" % avec_prix)
	_verifier(avec_resistance > 0, "Des objets portent des résistances")
	_verifier(avec_pouvoir > 0, "Des objets portent un pouvoir d'usage (OnUse)")
	_verifier(
		avec_touche > 0,
		"Des armes portent un pouvoir de touche (OnHit : « ShadowBlade (hit) » et ses frères)"
	)
	_verifier(consommables > 0, "Les consommables sont rangés dans AUCUN et typés CONSOMMABLE")
	_fin("Tout le catalogue des objets se charge")


## ==============================================================================
## 2. LES VALEURS SUIVENT LE CLASSEUR
## ==============================================================================

func test_les_valeurs_suivent_le_classeur() -> void:
	_debut("Prix, bonus, emplacement et niveau sont ceux de la feuille")
	var verifies := 0
	for ligne in _lignes():
		var item := _depuis_ligne(ligne)
		if item == null:
			continue
		verifies += 1
		var nom: String = item.nom
		_egal(item.valeur_or, _entier(ligne["Price"]), "%s : prix" % nom)
		_egal(item.bonus_force, _entier(ligne["For"]), "%s : For" % nom)
		_egal(item.bonus_constitution, _entier(ligne["Con"]), "%s : Con" % nom)
		_egal(item.bonus_dexterite, _entier(ligne["Dex"]), "%s : Dex" % nom)
		_egal(item.bonus_agilite, _entier(ligne["Agi"]), "%s : Agi" % nom)
		_egal(item.bonus_intelligence, _entier(ligne["Int"]), "%s : Int" % nom)
		_egal(item.bonus_mental, _entier(ligne["Men"]), "%s : Men" % nom)
		_egal(item.bonus_attaque, _entier(ligne["Att"]), "%s : Att" % nom)
		_egal(item.bonus_magie, _entier(ligne["Mag"]), "%s : Mag" % nom)
		_egal(item.bonus_classe_armure, _entier(ligne["Def"]), "%s : Def" % nom)
		_egal(item.bonus_mdf, _entier(ligne["Mdf"]), "%s : Mdf" % nom)
		_egal(
			item.stats_requirements[6], _entier(ligne["Niv"]),
			"%s : niveau minimum d'usage" % nom
		)

		# L'emplacement passe par la TABLE du classeur (son ordre n'est pas celui du moteur), et une
		# arme à deux mains se range dans DEUX_MAINS — le seul emplacement que la feuille ne dit pas.
		var slot := _entier(ligne["Slot"])
		var attendu: GameConstants.SlotType = OUTIL.SLOTS_DU_CLASSEUR.get(
			slot, GameConstants.SlotType.AUCUN
		)
		if slot == OUTIL.SLOT_ARME and (_entier(ligne["BitField"]) & OUTIL.BIT_DEUX_MAINS) != 0:
			attendu = GameConstants.SlotType.DEUX_MAINS
		_egal(item.emplacement, attendu, "%s : emplacement" % nom)
		_egal(
			item.type, OUTIL.TYPE_PAR_SLOT.get(slot, GameConstants.TypeItem.MISC),
			"%s : type d'objet" % nom
		)
	print("  %d objet(s) comparé(s) au classeur" % verifies)
	_verifier(verifies > 100, "Le classeur et le catalogue se recouvrent (%d)" % verifies)
	_fin("Prix, bonus, emplacement et niveau sont ceux de la feuille")


## ==============================================================================
## 3. CONTRÔLE CROISÉ
## ==============================================================================

## ==============================================================================
## 2bis. LES POUVOIRS DE TOUCHE, ET LES CHARGES DES POUVOIRS OCTROYÉS
## ==============================================================================

func test_les_pouvoirs_de_touche() -> void:
	_debut("Les six armes du classeur déclenchent leur pouvoir quand elles touchent")

	# La colonne « OnHit » de la feuille donne le pouvoir qui PART au coup qui porte — le classeur le
	# lance par ApplyPower(..., True, weapon). Ces pouvoirs ne se LANÇENT donc pas : ils vivent à
	# part de capacites_octroyees, et ne figurent jamais dans la liste de ce qu'on choisit.
	var attendus := {
		"stun_shotgun_2h": "StunShotgun (hit)",
		"genocyde_claw": "GenocyClaw (hit)",
		"defeat_axe_2h": "DefeatAxe (hit)",
		"dream_rod_2h": "DreamRod (hit)",
		"shadow_blade_2h": "ShadowBlade (hit)",
		"elsydeon_2h": "Elsydeon (hit)",
	}
	for fichier: String in attendus:
		var arme: FicheItem = load("%s/%s.tres" % [DOSSIER, fichier])
		_verifier(arme != null, "%s existe" % fichier)
		if arme == null:
			continue
		_egal(arme.capacites_sur_touche.size(), 1, "%s porte UN pouvoir de touche" % arme.nom)
		if arme.capacites_sur_touche.size() == 1:
			_egal(arme.capacites_sur_touche[0].nom, attendus[fichier], "…et c'est bien le sien")
		# ⭐ Et il n'est JAMAIS parmi ceux qu'on lance : deux choses différentes. (Le Dream rod est
		# le SEUL objet du classeur à porter les deux — sa colonne OnUse lui octroie DreamRod, et sa
		# colonne OnHit la déclenche au coup qui touche.)
		for octroyee in arme.capacites_octroyees:
			_verifier(octroyee == null or octroyee.nom != attendus[fichier],
				"…et il n'est PAS parmi les pouvoirs qu'on lance")

	_fin("Les six armes du classeur déclenchent leur pouvoir quand elles touchent")


func test_les_charges_des_pouvoirs_octroyes() -> void:
	_debut("Charges, recharge et casse des pouvoirs octroyés")
	# ⭐ AUCUN objet du catalogue ne les utilise encore : la feuille n'a qu'UNE colonne « Charges »,
	# et ses six pouvoirs de touche ne consomment rien. Le régime se pose donc à la main, sur un
	# .tres — et il doit tenir : trois tableaux PARALLÈLES à capacites_octroyees, plus les valeurs
	# par défaut du moteur (à volonté, pas de recharge, pas de casse).
	var baguette := FicheItem.new()
	baguette.nom = "Baguette d'épreuve"
	baguette.charges_max = "3"
	_egal(baguette.charges_plafond, 0, "Un MODÈLE n'a pas encore tiré sa réserve")
	_egal(baguette.power_use, [] as Array[String], "Sans pouvoir octroyé, aucun régime")
	_egal(baguette.power_daily_recharge.size(), 0, "…ni recharge")
	_egal(baguette.power_break_chance_on_use.size(), 0, "…ni casse")

	var sort := FicheCapacite.new()
	sort.nom = "Épreuve"
	baguette.capacites_octroyees.append(sort)
	baguette.power_use.append("3")            # trois usages par jour
	baguette.power_daily_recharge.append("1d3")   # il s'en regagne une à trois par jour
	baguette.power_break_chance_on_use.append(20) # et une chance sur cinq de casser l'objet
	_egal(baguette.get_regime_de_pouvoir(0), 3, "Trois usages par jour : c'est le régime « >0 »")
	_egal(baguette.get_regime_de_pouvoir(9), -1, "Un index absent vaut À VOLONTÉ (la convention)")
	baguette.rouler_les_charges()
	_egal(baguette.charges_plafond, 3, "La réserve se tire de sa formule (« 3 »)")
	_egal(baguette.charges_actuelles, 3, "…et part pleine")
	_egal(baguette.plafond_des_pouvoirs, [3] as Array[int], "Le N du pouvoir est figé une fois")
	_egal(baguette.usages_restants, [3] as Array[int], "…et son compteur part plein")

	# La COPIE possédée emporte l'état : sinon deux personnages partageraient l'exemplaire du modèle,
	# et l'un viderait les charges de l'autre.
	var copie: FicheItem = baguette.creer_copie()
	_egal(copie.power_use, baguette.power_use, "La copie garde les régimes")
	_egal(copie.usages_restants.size(), 1, "L'exemplaire emporte le compteur du pouvoir")
	_egal(copie.usages_restants[0], 3, "…et c'est bien le N déclaré")
	_egal(copie.capacites_sur_touche.size(), 0, "…et ses propres pouvoirs de touche")

	# ⭐ ET ELLES VIVENT : un pouvoir d'objet dépense un usage, cesse d'être lançable à sec, et
	# l'objet peut casser à l'usage.
	var heros := FicheEntite.new()
	heros.nom = "Hahn"
	var epee := FicheItem.new()
	epee.nom = "Lame d'épreuve"
	epee.emplacement = GameConstants.SlotType.MAIN_D
	epee.type = GameConstants.TypeItem.ARME
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Éclair"
	pouvoir.cost = GameConstants.AbilityCost.ATWILL
	epee.capacites_octroyees.append(pouvoir)
	epee.power_use.append("2")
	epee.rouler_les_charges()
	heros.equiper_item(epee)
	_egal(heros.get_objet_octroyant(pouvoir), epee, "La fiche retrouve l'objet qui octroie le pouvoir")
	_egal(heros.get_index_octroye(epee, pouvoir), 0, "…et l'index qui relie les usages")
	_verifier(heros.peut_lancer(pouvoir), "Deux usages : le pouvoir est lançable")
	_verifier(heros.payer_cout(pouvoir), "Le premier usage passe")
	_egal(epee.usages_restants[0], 1, "Un usage est dépensé")
	_verifier(heros.payer_cout(pouvoir), "Le second usage passe")
	_egal(epee.usages_restants[0], 0, "Le pouvoir est à sec")
	_verifier(not heros.peut_lancer(pouvoir), "Un pouvoir épuisé n'est plus lançable")
	_verifier(not heros.payer_cout(pouvoir), "…et l'essayer ne fait rien")

	# La recharge journalière d'une valeur ALÉATOIRE, puis la casse.
	epee.power_daily_recharge.append("2")
	heros.recharger_pouvoirs_octroyes()
	_egal(epee.usages_restants[0], 2, "Le repos rend ses usages (plafonnés au N tiré)")
	_verifier(heros.peut_lancer(pouvoir), "…et le pouvoir repart")

	# ⭐ LA CASSE RETIRE LE POUVOIR, PAS L'OBJET : l'exemplaire porté est une COPIE (creer_copie),
	# donc l'arme reste équipée et utilisable — elle perd seulement ce pouvoir-là, définitivement —
	# et la fiche laisse une phrase à annoncer, pour que le joueur ne croie pas à un bug.
	epee.power_break_chance_on_use.append(100)
	heros.payer_cout(pouvoir)
	_egal(epee.capacites_octroyees.size(), 0, "100 % de casse : le POUVOIR se brise")
	_egal(epee.power_use.size(), 0, "…et les tableaux suivent le même index")
	_egal(epee.power_daily_recharge.size(), 0, "…jusqu'au bout")
	_egal(epee.power_break_chance_on_use.size(), 0, "…et aucun ne reste décalé")
	_egal(epee.usages_restants.size(), 0, "…y compris les compteurs d'état")
	_egal(heros.get_arme_equipee(), epee, "L'objet, lui, reste équipé et utilisable")
	_egal(heros.get_objet_octroyant(pouvoir), null, "…mais il n'octroie plus ce pouvoir")
	_verifier(not heros.vider_messages().is_empty(),
		"Et la fiche a une phrase à annoncer (le joueur ne doit pas croire à un bug)")
	_verifier(heros.vider_messages().is_empty(), "…que le journal ne lit qu'une fois")

	_fin("Charges, recharge et casse des pouvoirs octroyés")


## ==============================================================================
## LA DESCRIPTION D'ATTENTE D'UN OBJET
## ==============================================================================

## ⭐⭐ Demande de l'auteur (10 déc. 2026) : « les items ont besoin d'un second champ de description (non
## identifié) ». La règle est le pendant de celle du nom : tant que l'objet n'est pas reconnu, c'est sa
## description d'ATTENTE qui se lit — dans la fiche COMME chez le marchand, puisque les deux passent par
## DescriptionObjet.get_texte (un seul endroit, une seule règle).
func test_la_description_d_attente_d_un_objet() -> void:
	_debut("Un objet non identifié montre sa description d'attente")

	var objet := FicheItem.new()
	objet.nom = "Amulette gravée"
	objet.nom_non_identifie = "Amulette"
	objet.description = "Amulette de protection +2 contre le mal."
	objet.description_non_identifiee = "Un disque de métal terni, gravé de signes que vous ne savez pas lire."
	objet.est_identifie = false

	_egal(objet.get_description_affichee(), objet.description_non_identifiee,
		"Non identifié : c'est la description d'attente")
	_verifier(DescriptionObjet.get_texte(objet).contains(objet.description_non_identifiee),
		"…et la fiche de l'objet la montre")
	_verifier(not DescriptionObjet.get_texte(objet).contains("protection +2"),
		"…sans jamais dire ce que l'objet fait vraiment")

	objet.est_identifie = true
	_egal(objet.get_description_affichee(), objet.description, "Identifié : la vraie description")
	_verifier(DescriptionObjet.get_texte(objet).contains("protection +2"), "…et la fiche la montre")
	_verifier(not DescriptionObjet.get_texte(objet).contains("disque de métal terni"),
		"…en abandonnant l'attente")

	# ⚠️ SANS TEXTE D'ATTENTE, on ne cache rien : une donnée muette ne change rien (la règle du zéro,
	# comme pour nom_non_identifie, et comme le nom d'attente d'une créature).
	objet.est_identifie = false
	objet.description_non_identifiee = ""
	_egal(objet.get_description_affichee(), objet.description,
		"Sans texte d'attente, la description complète reste affichée")

	_fin("Un objet non identifié montre sa description d'attente")


func test_les_pouvoirs_octroyes_par_onuse() -> void:
	_debut("La colonne OnUse : usage pour une potion, pouvoir octroyé pour une arme")

	# ⭐ Le classeur range dans la MÊME colonne le pouvoir d'une potion et celui d'une arme, mais leur
	# destin diffère : un consommable s'épuise en l'utilisant (capacite_utilisation), tandis qu'une
	# arme ou une armure OCTROIE le sien à volonté (capacites_octroyees, -1) sans jamais s'user.
	# Mesuré dans la feuille : ses 22 OnUse sont TOUS à « Charges » = 0.
	var attendus := {
		"tornado_dagger": "TornadoDagger",
		"flame_sword_2h": "FlameSword",
		"psycho_wand_2h": "PsychoWand",
	}
	for fichier: String in attendus:
		var arme: FicheItem = load("%s/%s.tres" % [DOSSIER, fichier])
		_verifier(arme != null, "%s existe" % fichier)
		if arme == null:
			continue
		_egal(arme.capacite_utilisation.size(), 0, "%s : une arme ne s'« utilise » pas" % arme.nom)
		_egal(arme.capacites_octroyees.size(), 1, "%s octroie son pouvoir" % arme.nom)
		if arme.capacites_octroyees.size() == 1:
			_egal(arme.capacites_octroyees[0].nom, attendus[fichier], "…et c'est le bon")
		_egal(arme.get_regime_de_pouvoir(0), GameConstants.REGIME_A_VOLONTE,
			"…À VOLONTÉ : le régime se LIT, il ne se recopie pas")
		_egal(arme.power_daily_recharge.size(), 1, "Les tableaux de charges restent alignés")
		_egal(arme.power_break_chance_on_use.size(), 1, "…pour chaque pouvoir octroyé")

	# Et la potion garde son pouvoir d'USAGE, sans rien octroyer.
	var potion: FicheItem = load("%s/monomate.tres" % DOSSIER)
	_egal(potion.capacite_utilisation.size(), 1, "Le Monomate garde son pouvoir d'usage")
	_egal(potion.capacites_octroyees.size(), 0, "…et n'octroie rien")
	_fin("La colonne OnUse : usage pour une potion, pouvoir octroyé pour une arme")


func test_controle_croise() -> void:
	_debut("Deux objets connus, et le type de dégâts des armes")
	var dague: FicheItem = load("%s/dagger.tres" % DOSSIER)
	_verifier(dague != null, "La dague du classeur existe")
	if dague != null:
		_egal(dague.nom, "Dagger", "Son nom")
		_egal(dague.emplacement, GameConstants.SlotType.MAIN_D, "Elle va en main droite")
		_egal(dague.type, GameConstants.TypeItem.ARME, "C'est une arme")
		_egal(dague.bonus_attaque, 3, "Elle donne +3 en Attaque (le classeur)")
		_egal(dague.effet_value, "0", "Aucun dé de dégâts : le d100 calcule par Att contre Def")
		_egal(Formules.valeur(dague.charges_max, 0), 0, "Sans charges, donc aucune réserve")

	# Un consommable, qui vient du seizième emplacement du classeur.
	var soin: FicheItem = load("%s/monomate.tres" % DOSSIER)
	_verifier(soin != null, "Le Monomate existe")
	if soin != null:
		_egal(soin.type, GameConstants.TypeItem.CONSOMMABLE, "Le Monomate est un consommable")
		_egal(soin.emplacement, GameConstants.SlotType.AUCUN, "…rangé dans AUCUN, comme le moteur l'entend")

	# Et une arme dont le type de dégâts est déclaré.
	var laser: FicheItem = load("%s/laser_knife.tres" % DOSSIER)
	if laser != null:
		var attendu: GameConstants.TypeDegats = OUTIL.OUTIL_POUVOIRS.ELEMENTS.get("Energy", -1)
		_egal(laser.effet_type, attendu, "Le couteau laser frappe en Énergie (colonne Element)")
	else:
		_verifier(false, "Le Laser knife du classeur existe")

	_fin("Deux objets connus, et le type de dégâts des armes")


## ==============================================================================
## 4. LES RESTRICTIONS
## ==============================================================================

func test_les_restrictions() -> void:
	_debut("Restriction : un objet unique, ou des classes autorisées")
	var uniques := PackedStringArray()
	var wren := PackedStringArray()
	var demie := PackedStringArray()
	for nom_fichier in _fichiers(DOSSIER):
		var item: FicheItem = load(nom_fichier)
		if item == null:
			continue
		if not item.sellable or not item.droppable:
			uniques.append(item.nom)
		if item.classes_autorisees.has(GameConstants.Classes.WREN):
			wren.append(item.nom)
		if item.classes_autorisees.has(GameConstants.Classes.DEMI):
			demie.append(item.nom)

	print("  %d objet(s) ni vendable(s) ni jetable(s), %d pour Wren, %d pour Demi" % [
		uniques.size(), wren.size(), demie.size()
	])
	# Elsydeon vaut 1025 = le bit de l'objet unique + celui de Chaz : c'est l'épée de Chaz.
	var elsydeon: FicheItem = load("%s/elsydeon_2h.tres" % DOSSIER)
	if elsydeon != null:
		_egal(elsydeon.sellable, false, "Elsydeon ne se vend pas")
		_egal(elsydeon.droppable, false, "Elsydeon ne se jette pas")
		_egal(
			elsydeon.classes_autorisees, [GameConstants.Classes.CHAZ] as Array[GameConstants.Classes],
			"Elsydeon est réservée à Chaz"
		)
	else:
		_verifier(false, "Elsydeon existe au catalogue")

	# Les DEUX androïdes portent la même gamme d'armures : c'est la preuve que les bits de classe
	# sont lus dans le bon ordre (Wren et Demi sont interchangeables dans Phantasy Star IV). Une
	# lecture fautive de l'ordre donnerait deux listes sans rapport, pas deux voisines.
	_verifier(wren.size() > 0, "Wren a des objets réservés")
	var partages := 0
	var ecart := PackedStringArray()
	for nom_wren in wren:
		if demie.has(nom_wren):
			partages += 1
		else:
			ecart.append(nom_wren)
	print("  Wren %d, Demi %d, en commun %d%s" % [
		wren.size(), demie.size(), partages,
		"" if ecart.is_empty() else " (Wren seul : %s)" % ", ".join(ecart)
	])
	_verifier(
		partages >= 29,
		"Wren et Demi partagent la même gamme (%d objet(s) en commun)" % partages
	)
	_verifier(uniques.size() >= 5, "Les objets de scénario sont repérés (%d)" % uniques.size())
	_fin("Restriction : un objet unique, ou des classes autorisées")


## ==============================================================================
## 5. LA DESCRIPTION
## ==============================================================================

func test_aucune_description_en_double() -> void:
	_debut("La description d'un objet ne dit qu'une fois chaque chose")
	# ⚠️ La feuille recopie le même texte dans « Notes » ET dans « Tooltip » (« A thrown weapon »
	# dans les deux colonnes du Boomerang, la peau de ver des sables dans celles du Leather suit) :
	# l'import ne garde donc le second que s'il dit AUTRE CHOSE. Sans cette règle, chaque objet du
	# catalogue affichait sa description deux fois dans le détail de la fiche.
	var doubles := PackedStringArray()
	var lus := 0
	for chemin in _fichiers(DOSSIER):
		var item: FicheItem = load(chemin)
		if item == null:
			continue
		lus += 1
		var vues := {}
		for ligne in item.description.split("\n"):
			var propre := ligne.strip_edges()
			if propre.is_empty():
				continue
			if vues.has(propre):
				doubles.append(item.nom)
				break
			vues[propre] = true
	print("  %d objet(s) lu(s), %d description(s) en double" % [lus, doubles.size()])
	_verifier(lus > 100, "Le catalogue est bien lu (%d objets)" % lus)
	_egal(doubles.size(), 0, "Aucune description ne répète une ligne (%s)" % ", ".join(doubles))
	_fin("La description d'un objet ne dit qu'une fois chaque chose")


## ==============================================================================

func _fichiers(dossier: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dossier):
		return trouves
	for fichier in DirAccess.get_files_at(dossier):
		if fichier.ends_with(".tres"):
			trouves.append("%s/%s" % [dossier, fichier])
	return trouves


## L'objet du classeur correspondant à une ligne, ou null si son fichier n'existe pas (un tri à la
## main peut en avoir supprimé : l'outil ne le recrée pas de force).
func _depuis_ligne(ligne: Dictionary) -> FicheItem:
	var identifiant: String = OUTIL.OUTIL_POUVOIRS._slug(ligne["Item"])
	var chemin := "%s/%s.tres" % [DOSSIER, identifiant]
	if not FileAccess.file_exists(chemin):
		return null
	var item: FicheItem = load(chemin)
	if item == null or item.nom != ligne["Item"]:
		return null
	return item


func _lignes() -> Array:
	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var resultat := []
	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if not ligne["Item"].is_empty() and ligne["Item"] != OUTIL.LIGNE_VIDE:
			resultat.append(ligne)
	return resultat


func _entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


## ==============================================================================
## LES ARMES QUI FRAPPENT UN GROUPE (le bit 2 de « BitField »)
## ==============================================================================

## ⭐ LE BIT 2 N'EST PAS « ARME À DISTANCE » : c'est le W_MULTITARGET du classeur
## (SpecificFunctions.bas:52), celui dont son ArenaCombat se sert pour proposer « Multi attack » au
## lieu d'« Attack » (ArenaCombat.frm:349). Ces armes tombent sur tout un GROUPE — le boomerang et
## les sept « slashers », les trois « pulse » — et la feuille le dit, objet par objet.
func test_les_armes_qui_frappent_un_groupe() -> void:
	_debut("Le bit 2 de « BitField » : une arme qui frappe tout un groupe")

	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var i_nom := entete.find("Item")
	var i_bit := entete.find("BitField")
	var vues := 0
	var de_groupe := 0
	var a_deux_mains := 0
	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() <= i_bit or colonnes[i_nom].strip_edges().is_empty():
			continue
		var item := _item_par_nom(colonnes[i_nom].strip_edges())
		if item == null:
			continue
		vues += 1
		var bits := _entier(colonnes[i_bit])
		var groupe := (bits & OUTIL.BIT_MULTITARGET) != 0
		if groupe:
			de_groupe += 1
		if (bits & OUTIL.BIT_DEUX_MAINS) != 0:
			a_deux_mains += 1
		_egal(item.attaque_le_groupe, groupe, "%s : attaque_le_groupe" % item.nom)
		# ⚠️ LES DEUX BITS SONT INDÉPENDANTS : une arme à deux mains ne frappe qu'une cible
		# (l'épée de feu, la hache de combat), et c'est la marque du groupe qui fait le reste.
		if (bits & OUTIL.BIT_DEUX_MAINS) != 0 and not groupe:
			_verifier(not item.attaque_le_groupe, "%s est à deux mains, mais ne frappe qu'une cible" % item.nom)

	print("  %d objet(s) comparé(s), %d arme(s) de groupe, %d à deux mains" % [vues, de_groupe, a_deux_mains])
	_egal(de_groupe, 11, "Le classeur compte onze armes multitarget (8 au bit 2, 3 au bit 3)")
	_verifier(a_deux_mains > 30, "…et bien plus d'armes à deux mains (%d)" % a_deux_mains)

	# Les deux cas nommés par l'auteur du moteur : le boomerang et le laser de poing.
	for nom in ["Boomerang", "Pulse laser (2H)"]:
		var item := _item_par_nom(nom)
		_verifier(item != null, "« %s » est au catalogue" % nom)
		if item != null:
			_verifier(item.attaque_le_groupe, "« %s » frappe tout le groupe" % nom)
			_egal(item.portee, 3, "…et se lance de la troisième ligne")

	# ⭐ LA PORTÉE EST UNE DÉCISION DU MOTEUR (voir PORTEE_DISTANCE) : une arme à FEU ne frappe qu'un
	# ennemi et porte quand même loin — c'est le « nom de fusil » de l'auteur du classeur.
	for nom in ["Shotgun (2H)", "Heavy rifle (2H)", "Photon eraser (2H)", "Crossbow (2H)"]:
		var arme := _item_par_nom(nom)
		_verifier(arme != null, "« %s » est au catalogue" % nom)
		if arme != null:
			_verifier(not arme.attaque_le_groupe, "« %s » ne frappe qu'une cible" % nom)
			_egal(arme.portee, 3, "…mais se lance de la troisième ligne")

	# ⚠️ LES ARMES DE CONTACT RESTENT DE CONTACT : la marque du groupe et la portée sont deux choses,
	# et une épée à deux mains n'est ni l'une ni l'autre.
	for nom in ["Titanium sword (2H)", "Steel axe (2H)", "Dagger", "Psycho wand (2H)"]:
		var contact := _item_par_nom(nom)
		_verifier(contact != null, "« %s » est au catalogue" % nom)
		if contact != null:
			_egal(contact.portee, 1, "« %s » est une arme de contact" % nom)

	# ⚠️ LE TÉMOIN EST UNE ARME À DEUX MAINS, PAS UNE ARME DE GROUPE : les deux bits sont
	# indépendants, et c'est ce qui interdit de confondre « 2H » avec « frappe un groupe ».
	var temoin := _item_par_nom("Titanium sword (2H)")
	_verifier(temoin != null, "« Titanium sword (2H) » est au catalogue")
	if temoin != null:
		_egal(temoin.emplacement, GameConstants.SlotType.DEUX_MAINS, "…et se tient à deux mains")
		_verifier(not temoin.attaque_le_groupe, "…mais ne frappe qu'une cible")

	_fin("Le bit 2 de « BitField » : une arme qui frappe tout un groupe")


## L'objet du catalogue qui porte ce nom, ou null (le classeur en a plusieurs orthographes).
func _item_par_nom(nom: String) -> FicheItem:
	for chemin in _fichiers(DOSSIER):
		var item: FicheItem = load(chemin)
		if item != null and item.nom == nom:
			return item
	return null


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
