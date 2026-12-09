extends Node

## ⭐⭐⭐ LES OBJETS À CAPACITÉ ACTIVE : L'OBJET PAIE, LE PERSONNAGE NON
## (voir FicheItem.charges_max / power_charges / peut_servir_pouvoir / payer_la_capacite, et
## FicheEntite.payer_cout.)
##
## Demande de l'auteur (10 déc. 2026) : « actuellement un objet dont la capacité n'est pas sur
## "at-will" n'apparaît pas comme utilisable au combat, pour un parchemin ou une baguette contenant un
## sort cela oblige à dupliquer la ressource de capacité (une pour l'objet, une pour le sort réel),
## ne peut-on pas faire différemment ? »
##
## Ce que cette suite défend, en trois morceaux :
##
##   1. LE PARCHEMIN SERT LE SORT RÉEL — un seul exemplaire de la capacité, avec SON coût
##      d'emplacement, et c'est le parchemin qui s'en acquitte : le mage ne dépense aucun emplacement
##      et n'a rien à dupliquer ;
##   2. LES TROIS RÉGIMES d'un pouvoir octroyé — « -1 » à volonté, « 0 » la réserve de l'objet (que
##      plusieurs pouvoirs peuvent partager : c'est le bâton), « >0 » N usages par jour ;
##   3. LA RECHARGE JOURNALIÈRE — « -1 » recharge tout, « 0 » ne rend rien, « X » en rend X.
##
## ⚠️⚠️ CE QUI EST PRÊTÉ EST RENDU, comme dans toutes les suites du projet : les trois chemins
## d'écriture (sauvegardes, options, régions) sont détournés vers un dossier d'essai avant de toucher
## à une fiche — `payer_cout` lit et écrit l'état de la PARTIE (les composantes de sort).
##
## ⚠️ LE HASARD N'Y A AUCUNE PART, sauf là où on le veut : les casse et destruction à 100 % sont
## certaines, celles à 0 % impossibles, et aucune valeur aléatoire n'est devinée (la recharge « 2 » est
## écrite en clair).

const DOSSIER_SAUVEGARDES_ESSAI := "user://test_objets_charges/sauvegardes"
const CHEMIN_OPTIONS_ESSAI := "user://test_objets_charges/options_test.cfg"
const DOSSIER_REGIONS_ESSAI := "user://test_objets_charges/regions"

var echecs: Array[String] = []
var _prete: Dictionary = {}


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


## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT DÉTOURNÉS AVANT TOUT LE RESTE.
func _prete_les_globals() -> void:
	_prete = {
		"sauvegardes": GameState.dossier_sauvegardes,
		"slot": GameState.slot_actuel,
		"options": Options.chemin,
		"regions": DefinitionsRegions.dossier_regions,
	}
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES_ESSAI
	GameState.slot_actuel = 8
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS_ESSAI


func _rendre_les_globals() -> void:
	if _prete.is_empty():
		return
	GameState.dossier_sauvegardes = _prete["sauvegardes"]
	GameState.slot_actuel = _prete["slot"]
	Options.chemin = _prete["options"]
	DefinitionsRegions.dossier_regions = _prete["regions"]
	_prete = {}


func _heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.classe = GameConstants.Classes.MAGE
	fiche.mp_max = 20
	fiche.mp_actuels = 20
	return fiche


## ⭐ LE SORT RÉEL : celui du catalogue, avec SON coût — c'est tout l'intérêt, on ne le recopie pas.
func _sort_a_emplacement(nom: String, niveau: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.SLOT
	cap.niveau_slot = niveau
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "20"
	cap.effets.append(effet)
	return cap


## ⭐⭐⭐ 1. LE PARCHEMIN SERT LE SORT RÉEL, SANS DOUBLON
func test_un_parchemin_sert_le_sort_reel() -> void:
	_debut("Un parchemin sert le sort RÉEL : aucun doublon, et le mage ne paie rien")
	_prete_les_globals()

	var mage := _heros("Mage")
	var sort := _sort_a_emplacement("Boule de feu", 3)
	var parchemin := FicheItem.new()
	parchemin.nom = "Parchemin de Boule de feu"
	parchemin.type = GameConstants.TypeItem.CONSOMMABLE
	parchemin.charges_max = "1"
	parchemin.detruire_si_vide = 100
	# ⚠️ LA MÊME RESSOURCE DES DEUX CÔTÉS : c'est exactement ce que le doublon évitait.
	parchemin.capacite_utilisation.append(sort)
	parchemin.sorts_recopiables.append(sort)
	parchemin.utilisable_en_parchemin = true
	parchemin.rouler_les_charges()
	mage.inventaire.append(parchemin)

	_egal(sort.cost, GameConstants.AbilityCost.SLOT, "Le sort garde SON coût : un emplacement")
	_egal(parchemin.capacite_utilisation[0], parchemin.sorts_recopiables[0],
		"C'est la MÊME capacité des deux côtés (servir, et recopier)")
	_verifier(parchemin.est_parchemin(), "Et il est reconnu comme parchemin")

	# ⭐ LA QUESTION DE L'AUTEUR : l'objet apparaît-il comme utilisable, alors que sa capacité coûte
	# un emplacement ? Avant, il fallait la dupliquer en « à volonté » pour qu'elle passe.
	_verifier(mage.peut_utiliser_objet(parchemin, sort),
		"Le parchemin comptant un sort à emplacement s'utilise quand même")
	var utilisations := mage.get_utilisations_disponibles()
	_egal(utilisations.size(), 1, "…et il est proposé dans la liste du sac")

	# ⭐⭐⭐ ET C'EST LE PARCHEMIN QUI PAIE : le mage n'a AUCUN emplacement de niveau 3, et le sort part
	# quand même. C'est tout ce que le doublon servait à obtenir — et sans lui, le sort butait sur le
	# verrou du coût (FicheEntite.peut_lancer), pas seulement sur sa dépense.
	mage.spell_slots_max = []
	_egal(mage.get_slots_max(3), 0, "Le mage n'a aucun emplacement de niveau 3")
	_verifier(mage.peut_lancer(sort, 3, parchemin), "…et le parchemin passe quand même (c'est lui qui paie)")
	_verifier(mage.payer_cout(sort, 3, parchemin), "Le paiement passe")
	_egal(mage.get_slots_max(3), 0, "Le mage n'a pas gagné ni dépensé un seul emplacement")
	_egal(mage.mp_actuels, 20, "…ni un seul point de magie")
	_egal(parchemin.charges_actuelles, 1, "Un consommable ne paie pas sur sa réserve (il disparaît)")
	_verifier(mage.vider_messages().is_empty(), "Et il n'y a rien à annoncer : l'objet ne s'est pas brisé")

	# ⚠️ SANS l'objet, le même sort ne passe pas : c'est bien le parchemin qui l'ouvre, et le coût du
	# sort n'a pas bougé d'un pouce.
	_verifier(not mage.peut_lancer(sort, 3), "Sans parchemin, un mage sans emplacement ne peut rien")

	# L'objet disparaît en servant : c'est sa façon de payer, et elle est déjà celle du combat.
	_verifier(mage.epuiser_objet(parchemin), "Le parchemin quitte le sac en servant")
	_verifier(mage.get_utilisations_disponibles().is_empty(), "…et la liste du sac n'en dit plus rien")

	_rendre_les_globals()
	_fin("Un parchemin sert le sort RÉEL : aucun doublon, et le mage ne paie rien")


## ⭐⭐⭐ 2. LES TROIS RÉGIMES D'UN POUVOIR OCTROYÉ
func test_les_trois_regimes() -> void:
	_debut("Les trois régimes : à volonté, la réserve de l'objet (partagée), N par jour")
	_prete_les_globals()

	# « -1 » : l'objet ne paie rien, autant de fois qu'on veut.
	var epee := FicheItem.new()
	epee.nom = "Épée bavarde"
	var cri := FicheCapacite.new()
	cri.nom = "Cri"
	cri.cost = GameConstants.AbilityCost.ATWILL
	epee.capacites_octroyees.append(cri)
	epee.power_use.append("-1")
	epee.rouler_les_charges()
	_egal(epee.get_regime_de_pouvoir(0), GameConstants.REGIME_A_VOLONTE, "« -1 » : à volonté")
	_egal(epee.get_usages_restants(0), -1, "…donc jamais épuisé")
	_verifier(epee.peut_servir_pouvoir(0), "…et toujours servable")

	# « 0 » : les pouvoirs tirent sur LA RÉSERVE, et plusieurs pouvoirs la partagent — c'est le bâton.
	var baton := FicheItem.new()
	baton.nom = "Bâton à deux pouvoirs"
	baton.emplacement = GameConstants.SlotType.DEUX_MAINS
	baton.charges_max = "2"
	var foudre := FicheCapacite.new()
	foudre.nom = "Foudre"
	foudre.cost = GameConstants.AbilityCost.ATWILL
	var gel := FicheCapacite.new()
	gel.nom = "Gel"
	gel.cost = GameConstants.AbilityCost.ATWILL
	baton.capacites_octroyees.append(foudre)
	baton.capacites_octroyees.append(gel)
	baton.power_use.append("0")
	baton.power_use.append("0")
	baton.rouler_les_charges()
	_egal(baton.charges_actuelles, 2, "La réserve est pleine (« 2 »)")
	var heros := _heros("Mage")
	heros.equiper_item(baton)
	_verifier(heros.payer_cout(foudre), "Le premier pouvoir prend une charge")
	_egal(baton.charges_actuelles, 1, "…la réserve descend")
	_verifier(heros.payer_cout(gel), "Le SECOND pouvoir prend sur la MÊME réserve")
	_egal(baton.charges_actuelles, 0, "…elle est à sec")
	_verifier(not heros.peut_lancer(foudre), "Le premier pouvoir n'est plus lançable")
	_verifier(not heros.peut_lancer(gel), "…et le second non plus : c'est UNE réserve")

	# « >0 » : chaque pouvoir a son propre compteur, remis à neuf par sa recharge.
	var anneau := FicheItem.new()
	anneau.nom = "Anneau journalier"
	anneau.emplacement = GameConstants.SlotType.ANNEAU_D
	var don := FicheCapacite.new()
	don.nom = "Don du jour"
	don.cost = GameConstants.AbilityCost.ATWILL
	anneau.capacites_octroyees.append(don)
	anneau.power_use.append("2")
	anneau.power_daily_recharge.append("-1")
	anneau.rouler_les_charges()
	var porteur := _heros("Porteur")
	porteur.equiper_item(anneau)
	_egal(anneau.usages_restants[0], 2, "Deux usages par jour")
	_verifier(porteur.payer_cout(don), "Premier usage")
	_verifier(porteur.payer_cout(don), "Second usage")
	_egal(anneau.usages_restants[0], 0, "…et c'est tout pour aujourd'hui")
	_verifier(not porteur.peut_lancer(don), "Le pouvoir est à sec")
	_verifier(porteur.recharger_pouvoirs_octroyes().size() > 0, "Le jour passe et le dit")
	_egal(anneau.usages_restants[0], 2, "« -1 » recharge TOUS les usages journaliers")

	_rendre_les_globals()
	_fin("Les trois régimes : à volonté, la réserve de l'objet (partagée), N par jour")


## ⭐⭐⭐ 3. LA RECHARGE JOURNALIÈRE, SES TROIS RÉGIMES, ET LA DESTRUCTION
func test_la_recharge_et_la_destruction() -> void:
	_debut("La recharge journalière : -1 tout, 0 rien, X de plus — et l'objet qui se détruit")
	_prete_les_globals()

	var anneau := FicheItem.new()
	anneau.nom = "Anneau de recharge"
	anneau.emplacement = GameConstants.SlotType.ANNEAU_D
	var don := FicheCapacite.new()
	don.nom = "Don"
	don.cost = GameConstants.AbilityCost.ATWILL
	anneau.capacites_octroyees.append(don)
	anneau.power_use.append("3")
	anneau.power_daily_recharge.append("0")
	anneau.rouler_les_charges()
	var heros := _heros("Porteur")
	heros.equiper_item(anneau)

	heros.payer_cout(don)
	_egal(anneau.usages_restants[0], 2, "Un usage dépensé")
	_verifier(heros.recharger_pouvoirs_octroyes().is_empty(), "« 0 » : le jour ne rend RIEN")
	_egal(anneau.usages_restants[0], 2, "…un usage limité, un point c'est tout")

	anneau.power_daily_recharge[0] = "2"
	_verifier(heros.recharger_pouvoirs_octroyes().size() > 0, "« 2 » : le jour rend deux usages")
	_egal(anneau.usages_restants[0], 3, "…plafonnés au N du pouvoir (3)")

	# ⭐⭐⭐ LA DESTRUCTION : un objet DONT LA RÉSERVE SE VIDE quitte le personnage quand son
	# pourcentage le veut — « 100 pour une potion/parchemin par exemple » (auteur).
	var baguette := FicheItem.new()
	baguette.nom = "Baguette qui se consume"
	baguette.emplacement = GameConstants.SlotType.MAIN_D
	baguette.charges_max = "1"
	baguette.detruire_si_vide = 100
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Éclair"
	pouvoir.cost = GameConstants.AbilityCost.ATWILL
	baguette.capacites_octroyees.append(pouvoir)
	baguette.power_use.append("0")
	baguette.rouler_les_charges()
	var porteur := _heros("Porteur")
	porteur.equiper_item(baguette)
	_egal(porteur.get_arme_equipee(), baguette, "La baguette est en main")
	_verifier(porteur.payer_cout(pouvoir), "Son pouvoir part une fois")
	_egal(baguette.charges_actuelles, 0, "…et la réserve est vide")
	_egal(porteur.get_arme_equipee(), null, "100 % : l'objet a quitté l'emplacement")
	_verifier(not porteur.inventaire.has(baguette), "…et il n'est pas retombé dans le sac")
	_verifier(not porteur.vider_messages().is_empty(), "Le journal a de quoi le dire")

	# ⚠️ Le même objet à 0 % : la réserve se vide et l'objet RESTE (c'est le cas de la baguette
	# ordinaire, qui se recharge et ne meurt pas).
	var solide := FicheItem.new()
	solide.nom = "Baguette solide"
	solide.emplacement = GameConstants.SlotType.MAIN_D
	solide.charges_max = "1"
	solide.detruire_si_vide = 0
	var pouvoir2 := FicheCapacite.new()
	pouvoir2.nom = "Éclair"
	pouvoir2.cost = GameConstants.AbilityCost.ATWILL
	solide.capacites_octroyees.append(pouvoir2)
	solide.power_use.append("0")
	solide.rouler_les_charges()
	var autre := _heros("Autre")
	autre.equiper_item(solide)
	autre.payer_cout(pouvoir2)
	_egal(solide.charges_actuelles, 0, "La réserve se vide aussi")
	_egal(autre.get_arme_equipee(), solide, "…mais à 0 % l'objet reste en main")

	_rendre_les_globals()
	_fin("La recharge journalière : -1 tout, 0 rien, X de plus — et l'objet qui se détruit")


## ==============================================================================
## 4. LA RÉSERVE SE LIT À L'ÉCRAN
## ==============================================================================

## ⭐⭐⭐ CE QUE LA REFONTE VAUT SI ELLE SE VOIT : une baguette qui a une réserve doit l'ANNONCER sur sa
## ligne de la fiche — sans quoi le nombre de charges est une règle invisible, et l'auteur croirait à un
## objet cassé. Le test lit ce que l'ÉTIQUETTE affiche (doctrine du projet : on vérifie l'écran, pas
## l'intention), après avoir VRAIMENT dépensé une charge.
func test_la_reserve_se_lit_sur_la_fiche() -> void:
	_debut("La fiche annonce la réserve de l'objet")
	_prete_les_globals()

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _heros("Porteur")
	var baguette := FicheItem.new()
	baguette.nom = "Baguette d'éclairs"
	baguette.charges_max = "5"
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Éclair"
	pouvoir.cost = GameConstants.AbilityCost.ATWILL
	baguette.capacites_octroyees.append(pouvoir)
	baguette.power_use.append("0")
	baguette.rouler_les_charges()
	perso.inventaire.append(baguette)

	# ⚠️ LE CONTRE-EXEMPLE, ET IL COMPTE AUTANT : un objet SANS réserve ne dit rien de plus. Si toutes
	# les lignes portaient un compte, un « 0 / 0 » ne dirait plus rien à personne.
	var dague := FicheItem.new()
	dague.nom = "Dague"
	perso.inventaire.append(dague)

	fiche.ouvrir(perso)
	var sac: VBoxContainer = fiche.find_child("ListeInventaire", true, false)
	_egal(baguette.charges_plafond, 5, "La réserve est de cinq, tirée à la possession")
	_egal(sac.get_child(0).get_child(0).text, "Baguette d'éclairs (5 / 5 charges)",
		"La ligne DIT la réserve, pleine au départ")
	_egal(sac.get_child(1).get_child(0).text, "Dague",
		"…et un objet sans réserve ne dit rien de plus")

	# ⭐ UNE CHARGE DÉPENSÉE : la ligne suit — c'est ce qui rend le compte lisible en jouant.
	_verifier(perso.payer_cout(pouvoir, 0, baguette), "Le pouvoir se paie sur la réserve de l'objet")
	_egal(baguette.charges_actuelles, 4, "…il en reste quatre")
	_egal(baguette.get_charges_texte(), "4 / 5 charges", "…et l'objet sait le dire")
	fiche._rafraichir_inventaire()
	_egal(sac.get_child(0).get_child(0).text, "Baguette d'éclairs (4 / 5 charges)",
		"…et la fiche l'affiche à jour")

	fiche.queue_free()
	_rendre_les_globals()
	_fin("La fiche annonce la réserve de l'objet")


## ==============================================================================
## 5. UN POUVOIR QUI COÛTE PLUS D'UNE CHARGE
## ==============================================================================

## ⭐⭐⭐ LE BÂTON DE L'AUTEUR (10 déc. 2026 : « une capacité à volonté (firebolt), une capacité
## utilisable 3x/jour (projectile magique) et une capacité consommant 2 charges (fireball) »). Le
## régime « réserve » disait seulement QU'UN pouvoir prend des charges, jamais COMBIEN : c'est
## `power_charge_cost` qui le dit, en formule — et « 1 » reste le défaut, donc aucun objet d'avant ne
## change de comportement.
func test_un_pouvoir_a_deux_charges() -> void:
	_debut("Un pouvoir peut prendre DEUX charges, et se taire quand il n'en reste qu'une")
	_prete_les_globals()

	var porteur := _heros("Porteur")
	var baton := _baton_de_debug()
	porteur.equiper_item(baton)
	_egal(baton.charges_plafond, 10, "Le bâton part avec dix charges")
	_egal(baton.charges_actuelles, 10, "…et sa réserve est pleine")

	var a_volonte: FicheCapacite = baton.capacites_octroyees[0]
	var journalier: FicheCapacite = baton.capacites_octroyees[1]
	var deux_charges: FicheCapacite = baton.capacites_octroyees[2]

	# 1. À VOLONTÉ : la réserve ne bouge pas d'une charge.
	_verifier(porteur.payer_cout(a_volonte, 0, baton), "Le trait de feu part")
	_egal(baton.charges_actuelles, 10, "…sans prendre une seule charge : il est à volonté")

	# 2. TROIS FOIS PAR JOUR : c'est SA réserve d'usages qui paie, jamais celle du bâton.
	_egal(baton.get_usages_restants(1), 3, "Le projectile a trois usages par jour")
	_verifier(porteur.payer_cout(journalier, 0, baton), "Il part une fois")
	_egal(baton.get_usages_restants(1), 2, "…il en reste deux")
	_egal(baton.charges_actuelles, 10, "…et les charges du bâton n'ont pas bougé")

	# 3. DEUX CHARGES : le cœur de la demande.
	_egal(baton.get_cout_en_charges(2), 2, "La boule de feu demande DEUX charges")
	_verifier(baton.peut_servir_pouvoir(2), "Avec dix charges, elle est servable")
	_verifier(porteur.payer_cout(deux_charges, 0, baton), "Elle part")
	_egal(baton.charges_actuelles, 8, "…et la réserve en perd DEUX d'un coup")

	# ⭐ ELLE SE TAIT QUAND IL N'Y EN A PAS ASSEZ : c'est ce que l'écran doit dire AVANT de laisser
	# cliquer — un pouvoir proposé puis refusé serait un mensonge de la liste.
	baton.charges_actuelles = 1
	_verifier(not baton.peut_servir_pouvoir(2), "Une seule charge : la boule de feu n'est plus servable")
	_verifier(not porteur.peut_lancer(deux_charges, 0, baton), "…et le verrou de la fiche le dit aussi")
	_verifier(porteur.payer_cout(a_volonte, 0, baton), "Le trait de feu, lui, part toujours")
	_verifier(not porteur.payer_cout(deux_charges, 0, baton), "…mais jamais la boule de feu")

	# ⚠️ UN INDEX SANS COÛT DÉCLARÉ VAUT « 1 » : c'est ce qui laisse tous les objets d'avant intacts.
	var sans_cout := FicheItem.new()
	sans_cout.charges_max = "5"
	sans_cout.rouler_les_charges()
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Éclair"
	sans_cout.capacites_octroyees.append(pouvoir)
	sans_cout.power_use.append("0")
	_egal(sans_cout.get_cout_en_charges(0), 1, "Un pouvoir sans coût déclaré prend UNE charge")

	_rendre_les_globals()
	_fin("Un pouvoir peut prendre DEUX charges, et se taire quand il n'en reste qu'une")


## LE BÂTON DE DEBUG, monté comme le gabarit : trois régimes, dix charges, aucune destruction — c'est
## exactement l'objet que l'auteur reçoit dans `Resources/Items/d20_edited/staff_of_debug.tres`.
func _baton_de_debug() -> FicheItem:
	var baton := FicheItem.new()
	baton.id = "staff_of_debug"
	baton.nom = "Staff of Debug"
	baton.emplacement = GameConstants.SlotType.MAIN_D
	baton.charges_max = "10"
	baton.daily_recharge = "0"
	baton.detruire_si_vide = 0
	baton.capacites_octroyees.append(_capacite_d_essai("Fire Bolt", GameConstants.AbilityCost.ATWILL))
	baton.capacites_octroyees.append(_capacite_d_essai("Magic Missile", GameConstants.AbilityCost.SLOT))
	baton.capacites_octroyees.append(_capacite_d_essai("Fireball", GameConstants.AbilityCost.SLOT))
	baton.power_use.append("-1")
	baton.power_use.append("3")
	baton.power_use.append("0")
	baton.power_charge_cost.append("1")
	baton.power_charge_cost.append("1")
	baton.power_charge_cost.append("2")
	baton.power_daily_recharge.append("")
	baton.power_daily_recharge.append("-1")
	baton.power_daily_recharge.append("")
	baton.power_break_chance_on_use.append(0)
	baton.power_break_chance_on_use.append(0)
	baton.power_break_chance_on_use.append(0)
	baton.rouler_les_charges()
	return baton


func _capacite_d_essai(nom: String, cout: GameConstants.AbilityCost) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = cout
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	return cap
