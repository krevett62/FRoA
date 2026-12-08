extends Node

## LA CHARGE : ce qu'un personnage porte, et ce que ça lui coûte.
##
## ⭐⭐ CHAQUE SYSTÈME COMPTE À SA FAÇON : le POIDS en kilos en d20 (5 livres par point de Force, la
## règle des règles), le NOMBRE D'OBJETS DU SAC en d100 (le classeur n'a aucun poids). Derrière les
## deux, la même mécanique : des PALIERS déclarés en données (`Charge` / `PalierCharge`), dont les
## malus sont des états actifs (CURSE) — donc lus par `get_stat_totale()`, comme ceux de la fatigue.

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


## ⚠️ La charge se lit PAR SYSTÈME : chaque test dit lequel il éprouve, et le remet ensuite.
func _dans_le_systeme(systeme: GameConstants.SystemeRegles) -> GameConstants.SystemeRegles:
	var avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = systeme
	return avant


func _retablir_systeme(systeme: GameConstants.SystemeRegles) -> void:
	GameState.systeme_de_regles = systeme


## Un objet de laboratoire, au poids voulu.
func _objet(nom: String, poids: float) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.valeur_or = 10
	item.poids = poids
	return item


## Un personnage de laboratoire : Force 16, comme le Guerrier de l'auteur, et Constitution 15 — la
## référence du rythme de fatigue (voir GameConstants.FATIGUE_CONSTITUTION_REFERENCE), pour que les
## tests de fatigue accélérée par la charge gardent leurs chiffres.
func _porteur(nom: String, force: int = 16) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.force = force
	perso.constitution = GameConstants.FATIGUE_CONSTITUTION_REFERENCE
	perso.dexterite = 14
	perso.bonus_attaque = 3
	perso.classe_armure = 12
	return perso


## Le remplit (ou le vide) d'objets de ce poids, total voulu, puis rafraîchit sa charge.
## ⚠️ On VIDE AUSSI L'ÉQUIPEMENT : sinon ce qu'il porte s'ajoute au poids voulu (une cotte de 25 kg
## oubliée sur le dos faisait passer un personnage « à 40 kg » à 65).
func _charger_a(perso: FicheEntite, kilos: float) -> void:
	perso.equipement.clear()
	perso.inventaire.clear()
	if kilos > 0.0:
		perso.inventaire.append(_objet("Charge", kilos))
	perso.rafraichir_charge()


## ==============================================================================
## 1. LES PALIERS
## ==============================================================================

func test_les_paliers_de_charge() -> void:
	_debut("Les paliers de charge sont des données, et suivent le système")

	var avant := _dans_le_systeme(GameConstants.SystemeRegles.D20)
	var paliers := Charge.get_paliers()
	_egal(paliers.size(), 3, "Trois paliers")
	# ⚠️ LE NOM DU PALIER EST UNE DONNÉE (l'auteur l'a renommé « Légère » le 8 déc. 2026) : le test
	# vérifie qu'il y en a un, jamais lequel. Ce qui compte ici, c'est que ce palier ne coûte RIEN —
	# c'est la ligne suivante qui le dit, et c'est le MÉCANISME.
	_verifier(not paliers[0].nom.is_empty(), "Le premier palier porte un nom")
	_egal(paliers[0].effets.size(), 0, "Le premier ne coûte rien")
	_verifier(not paliers[0].a_un_malus(), "…et il le dit lui-même")
	# ⚠️⚠️ ON NE DIT PAS COMMENT ILS S'APPELLENT (l'auteur a déjà renommé le premier « Légère » le
	# 8 déc. 2026, et il a le droit de rebaptiser les autres) : on vérifie qu'ils sont DISTINCTS — sinon
	# deux paliers se confondraient à l'écran.
	_verifier(paliers[0].nom != paliers[1].nom
		and paliers[1].nom != paliers[2].nom
		and paliers[0].nom != paliers[2].nom,
		"Les trois paliers ont trois noms différents (%s / %s / %s)" % [paliers[0].nom, paliers[1].nom, paliers[2].nom])
	_verifier(paliers[2].bloque_le_pas, "…le pas, précisément")
	_verifier(not paliers[1].bloque_le_pas, "Être encombré ne bloque pas : ça coûte, c'est tout")
	_verifier(paliers[1].multiplicateur_fatigue > 1.0, "…et la marche use plus vite (%s)" % paliers[1].multiplicateur_fatigue)

	# Les ratios montent, et le dernier sort des DEUX seuils de GameConstants.
	var precedent := -1.0
	for palier in paliers:
		_verifier(palier.ratio > precedent, "Les ratios montent (%s)" % palier.ratio)
		precedent = palier.ratio
		_verifier(not palier.nom.is_empty(), "Chaque palier a un nom")
		_verifier(not palier.description.is_empty(), "…et une phrase à montrer")
	# ⭐⭐⭐ LE TEST NE RECOPIE AUCUN RÉGLAGE (demande de l'auteur, 9 déc. 2026 : « tu peux corriger ton
	# test pour lire la constante au lieu de la supposer ») : il LIT GameConstants, et il vérifie que la
	# RÈGLE s'en sert vraiment. C'est le mécanisme qui est protégé, pas le réglage du jour — l'auteur
	# règle ses constantes entre deux essais, et un test qui les récite tombe pour rien.
	var reference := _porteur("Référence")
	_egal(Charge.get_seuil(reference), reference.get_stat_totale("force") * GameConstants.CHARGE_D20_ENCOMBRE,
		"En d20, le seuil est la Force fois CHARGE_D20_ENCOMBRE")
	_egal(Charge.get_seuil_surcharge(reference), reference.get_stat_totale("force") * GameConstants.CHARGE_D20_SURCHARGE,
		"…et la surcharge, le second réglage")
	_egal(paliers[2].ratio, GameConstants.CHARGE_D20_SURCHARGE / GameConstants.CHARGE_D20_ENCOMBRE,
		"Le dernier palier, vu du premier, vaut le quotient des deux seuils")
	_egal(Charge.get_ratio_surcharge(), GameConstants.CHARGE_D20_SURCHARGE / GameConstants.CHARGE_D20_ENCOMBRE,
		"…et la règle sait le dire")

	# ⭐⭐⭐ LE MALUS SUIT LE SYSTÈME, ET C'EST LE RÉGLAGE QUI LE DONNE — c'est la correction demandée :
	# l'auteur avait ramené le malus d'encombrement de 2 à 1 en d20 et de 10 à 5 en d100, et ce test
	# réclamait les anciens chiffres. Un effet s'écrit en formule (« n »), donc on compare au RÉGLAGE mis
	# en texte — jamais à un nombre écrit ici.
	_egal(paliers[1].effets[0].formule, str(GameConstants.CHARGE_D20_EFFET_ENCOMBRE),
		"En d20, le malus est celui du réglage d20")
	var avant_d100 := _dans_le_systeme(GameConstants.SystemeRegles.D100)
	_egal(Charge.get_paliers()[1].effets[0].formule, str(GameConstants.CHARGE_D100_EFFET_ENCOMBRE),
		"En d100, il prend celui du d100")
	# …et les seuils du d100, eux aussi, se lisent : huit objets et quinze sont les réglages du jour.
	_egal(Charge.get_seuil(reference), float(GameConstants.CHARGE_D100_ENCOMBRE),
		"En d100, le seuil est le nombre d'objets du réglage")
	_egal(Charge.get_seuil_surcharge(reference), float(GameConstants.CHARGE_D100_SURCHARGE),
		"…et la surcharge, le second")
	# ⭐ LA DÉFENSE VISÉE EST CELLE DU SYSTÈME : la « Déf » du classeur en d100, la CA en d20 (elle se
	# calcule sous `classe_armure`, voir FicheEntite.get_stat_totale). Sans ce branchement, un
	# personnage encombré du d20 gardait toute sa défense.
	var cibles_d100: Array[int] = []
	for effet in Charge.get_paliers()[1].effets:
		cibles_d100.append(int(effet.cible_stat))
	_verifier(cibles_d100.has(int(GameConstants.EffectTarget.DEFENSE)),
		"En d100, le palier vise la Déf du classeur")
	_verifier(not cibles_d100.has(int(GameConstants.EffectTarget.AC)),
		"…et pas la CA, qui est une notion du d20")
	_retablir_systeme(avant_d100)

	# ⭐ CE QUE LE PALIER TOUCHE, ET CE QU'IL NE TOUCHE PAS. C'est la règle à protéger : le malus
	# vise l'ATTAQUE et la DÉFENSE DU SYSTÈME, JAMAIS une caractéristique — un malus sur la Force
	# abaisserait le seuil qui calcule le malus, et le personnage s'enfoncerait tout seul.
	var encombre := Charge.get_paliers()[1]
	var cibles: Array[int] = []
	for effet in encombre.effets:
		cibles.append(int(effet.cible_stat))
	_verifier(cibles.has(int(GameConstants.EffectTarget.ATTAQUE)),
		"Le palier touche l'attaque (%s)" % encombre.get_resume())
	_verifier(cibles.has(int(GameConstants.EffectTarget.AC)),
		"…et la CA, qui EST la défense du d20 (%s)" % encombre.get_resume())
	_verifier(not cibles.has(int(GameConstants.EffectTarget.ALL_STATS)),
		"⚠️ JAMAIS toutes les caractéristiques : la Force calcule le seuil, le malus le referait baisser")
	_verifier(encombre.get_resume().length() > 0, "Le palier se raconte en une ligne : « %s »" % encombre.get_resume())

	_retablir_systeme(avant_d100)
	_retablir_systeme(avant)
	_fin("Les paliers de charge sont des données, et suivent le système")


## ==============================================================================
## 2. EN d20 : LE POIDS
## ==============================================================================

func test_la_charge_en_d20() -> void:
	_debut("En d20, on compte les kilos portés")

	var avant := _dans_le_systeme(GameConstants.SystemeRegles.D20)
	var perso := _porteur("Guerrier")

	# ⚠️⭐ LE SEUIL SE LIT SUR LA FORCE, ET LE RAPPORT SUR LE RÉGLAGE : « 2,5 fois » et « 5 fois » ne sont
	# pas écrits ici, ils viennent de GameConstants.
	_egal(Charge.get_seuil(perso), perso.get_stat_totale("force") * GameConstants.CHARGE_D20_ENCOMBRE,
		"Le seuil se lit sur la Force, fois le réglage")
	_egal(Charge.get_seuil_surcharge(perso), perso.get_stat_totale("force") * GameConstants.CHARGE_D20_SURCHARGE,
		"…et la surcharge, fois le second")
	_egal(perso.get_stat_totale("force"), 16, "La Force est bien celle posée")

	# ⭐ ET LE SEUIL LIT LA FORCE **TOTALE** (décision de l'auteur) : un renfort de Force — un objet,
	# une bénédiction — fait porter plus lourd. C'est sans danger, et c'est même la raison pour
	# laquelle le malus d'encombrement ne doit jamais toucher une caractéristique : il ferait baisser
	# le seuil qui le déclenche, et le personnage s'enfoncerait tout seul.
	var seuil_sans_renfort := Charge.get_seuil(perso)
	var renfort := EffetCapacite.new()
	renfort.type = GameConstants.Effect.BOOST
	renfort.cible_stat = GameConstants.EffectTarget.FOR
	renfort.formule = "4"
	perso.appliquer_effet_hors_combat(renfort, "Essai")
	_egal(Charge.get_seuil(perso), perso.get_stat_totale("force") * GameConstants.CHARGE_D20_ENCOMBRE,
		"Le renfort fait porter plus lourd : le seuil suit la Force TOTALE")
	_verifier(Charge.get_seuil(perso) > seuil_sans_renfort, "…et il a bel et bien monté")
	perso.retirer_etats_de_source("Essai")
	_egal(Charge.get_seuil(perso), seuil_sans_renfort, "…et il retombe avec elle")

	# ⭐ ON CHARGE « JUSTE SOUS LE SEUIL », pas « 23 kg » : 23 était ce que porte vraiment son Guerrier1,
	# mais un seuil réglé plus bas aurait fait tomber le test pour rien.
	_charger_a(perso, Charge.get_seuil(perso) - 1.0)
	_egal(Charge.get_nom(perso), Charge.get_paliers()[0].nom, "Sous le seuil, le palier est celui qui ne coûte rien")
	_verifier(perso.etats_actifs.is_empty(), "…et aucun état posé")
	_egal(Charge.get_multiplicateur_fatigue(perso), 1.0, "La marche coûte le tarif normal")

	# AUCUN OBJET ÉQUIPÉ NE COMPTE À PART : le poids total les inclut (contrairement au d100).
	_charger_a(perso, 0.0)
	var cotte := _objet("Cotte", 25.0)
	cotte.emplacement = GameConstants.SlotType.TORSE
	perso.inventaire.append(cotte)
	_egal(Charge.get_charge(perso), 25.0, "Un objet équipé pèse sur le dos aussi")
	_verifier(perso.equiper_item(cotte)["succes"], "La cotte s'équipe")
	_egal(perso.inventaire.size(), 0, "…et sort du sac")
	_egal(Charge.get_charge(perso), 25.0, "…sans disparaître de la charge (elle est portée)")

	# Un kilo au-dessus du seuil : encombré — le malus mord VRAIMENT sur les statistiques.
	_charger_a(perso, Charge.get_seuil(perso) + 1.0)
	_egal(Charge.get_nom(perso), Charge.get_paliers()[1].nom, "Un kilo au-dessus du seuil, il est encombré")
	var attaque_avec := perso.get_bonus_attaque_arme()
	_charger_a(perso, Charge.get_seuil(perso) + 1.0)
	_egal(perso.get_bonus_attaque_arme(), attaque_avec, "Rafraîchir deux fois ne cumule pas les malus")
	_charger_a(perso, 0.0)
	_verifier(perso.get_bonus_attaque_arme() > attaque_avec,
		"Le malus d'encombrement coûte à l'attaque (%d contre %d)" % [attaque_avec, perso.get_bonus_attaque_arme()])
	_egal(Charge.get_multiplicateur_fatigue(perso), 1.0, "…et allégé, la marche recoque le tarif normal")

	# Au-delà du second seuil : surchargé, plus un pas.
	_charger_a(perso, Charge.get_seuil_surcharge(perso) + 1.0)
	_egal(Charge.get_nom(perso), Charge.get_paliers()[2].nom, "Au-delà du second seuil, plus un pas")
	_verifier(not Charge.peut_se_deplacer(perso), "…il ne peut pas avancer")
	_verifier(Charge.get_message_blocage(perso).contains("jeter"), "…et la phrase dit quoi faire : %s" % Charge.get_message_blocage(perso))
	_egal(Charge.get_multiplicateur_fatigue(perso), GameConstants.FATIGUE_ENCOMBRE, "La marche use plus vite")

	# ⚠️ La limite EXACTE reste libre : on porte sans peine JUSQU'À 2,5 fois sa Force.
	_charger_a(perso, Charge.get_seuil(perso))
	_egal(Charge.get_nom(perso), Charge.get_paliers()[0].nom, "Être pile à sa limite n'est pas un péché")

	# Et un personnage FORT porte plus qu'un faible — le seuil suit la caractéristique.
	var mage := _porteur("Mage", 8)
	_verifier(Charge.get_seuil(mage) < Charge.get_seuil(perso), "Un FOR 8 porte moins qu'un FOR 16 (%0.1f contre %0.1f)" % [Charge.get_seuil(mage), Charge.get_seuil(perso)])

	_retablir_systeme(avant)
	_fin("En d20, on compte les kilos portés")


## ==============================================================================
## 3. EN d100 : LE NOMBRE D'OBJETS
## ==============================================================================

func test_la_charge_en_d100() -> void:
	_debut("En d100, on compte les objets du sac — pas les kilos")

	var avant := _dans_le_systeme(GameConstants.SystemeRegles.D100)
	var perso := _porteur("Aventurier")

	# ⚠️ LES SEUILS DU d100 SONT DES NOMBRES D'OBJETS, et ils se LISENT : huit et quinze étaient les
	# réglages du jour où ce test a été écrit, et l'auteur a le droit de les bouger.
	_egal(Charge.get_seuil(perso), float(GameConstants.CHARGE_D100_ENCOMBRE), "Le premier seuil est le réglage du d100")
	_egal(Charge.get_seuil_surcharge(perso), float(GameConstants.CHARGE_D100_SURCHARGE), "…et le second, le second réglage")
	_egal(Charge.get_ratio_surcharge(), GameConstants.CHARGE_D100_SURCHARGE / float(GameConstants.CHARGE_D100_ENCOMBRE),
		"Le rapport des deux, tel quel")
	_egal(perso.get_stat_totale("force"), 16, "…quelle que soit sa Force : en d100 on ne pèse pas")

	# Les premiers objets sont gratuits — c'est la LIMITE, pas le premier cran.
	var limite := GameConstants.CHARGE_D100_ENCOMBRE
	for index in range(limite):
		perso.inventaire.append(_objet("Objet %d" % index, 5.0))
	perso.rafraichir_charge()
	_egal(Charge.get_charge(perso), float(limite), "Les objets du premier seuil, en sac")
	_egal(Charge.get_nom(perso), Charge.get_paliers()[0].nom, "Pile à la limite, c'est le maximum permis — pas un péché")

	# Un objet de plus encombre, le second seuil surcharge. ⚠️ Le MALUS est le même aux deux paliers :
	# ce qui change, c'est qu'on ne peut plus avancer (et que la marche use plus vite).
	var attaque_libre := perso.get_stat_totale("attaque")
	perso.inventaire.append(_objet("Un de trop", 5.0))
	perso.rafraichir_charge()
	_egal(Charge.get_nom(perso), Charge.get_paliers()[1].nom, "Un objet de plus encombre")
	_verifier(perso.get_stat_totale("attaque") < attaque_libre,
		"…et le malus mord à l'attaque (%d contre %d)" % [perso.get_stat_totale("attaque"), attaque_libre])
	_verifier(Charge.peut_se_deplacer(perso), "…mais on marche encore")

	# Le second seuil est encore la LIMITE — symétrie avec le premier…
	for index in range(GameConstants.CHARGE_D100_SURCHARGE - perso.inventaire.size()):
		perso.inventaire.append(_objet("Objet de trop %d" % index, 5.0))
	perso.rafraichir_charge()
	_egal(Charge.get_charge(perso), float(GameConstants.CHARGE_D100_SURCHARGE), "Le second seuil atteint, en sac")
	_egal(Charge.get_nom(perso), Charge.get_paliers()[1].nom, "Pile au second seuil : encombré, mais debout")
	_verifier(Charge.peut_se_deplacer(perso), "…il marche encore")

	# …et un objet de plus franchit le second seuil : plus un pas.
	perso.inventaire.append(_objet("Encore un", 5.0))
	perso.rafraichir_charge()
	_egal(Charge.get_charge(perso), float(GameConstants.CHARGE_D100_SURCHARGE) + 1.0, "Un objet de plus que le second seuil")
	_egal(Charge.get_nom(perso), Charge.get_paliers()[2].nom, "Un objet de plus, et plus un pas")
	_verifier(not Charge.peut_se_deplacer(perso), "…il est bloqué")
	# ⚠️⭐ CHAQUE PALIER A SA VALEUR (demande de l'auteur, 8 déc. 2026) : le surchargé lit donc la
	# SIENNE, réglable séparément de l'encombré — et lue dans la table de réglage, jamais en clair.
	_egal(perso.get_stat_totale("attaque"), attaque_libre - GameConstants.get_malus_surcharge(),
		"…avec le malus de LA SURCHARGE, lu dans le réglage")
	# ⭐⭐ LE SECOND CHIFFRE EST CELUI DE LA SURCHARGE (demande de l'auteur, 7 déc. 2026) : la limite où
	# l'on ne fait plus un pas. ⚠️ On la LIT dans la table de réglage, jamais en clair — l'auteur règle
	# ses constantes entre deux essais.
	_verifier(
		Charge.get_texte(perso).contains("16 / %d objets" % GameConstants.CHARGE_D100_SURCHARGE),
		"Le texte se lit : %s" % Charge.get_texte(perso)
	)
	# …et l'info-bulle détaille les trois paliers, seuils compris, sans rien recopier des données.
	var detail := Charge.get_detail_des_paliers(perso)
	# ⚠️ LES NOMS SE LISENT DANS LES DONNÉES, ils ne s'écrivent pas ici : l'auteur a renommé le premier
	# palier « Légère » le 8 déc. 2026, et une liste figée aurait fait tomber le test pour rien.
	for palier in Charge.get_paliers():
		_verifier(
			detail.contains(palier.nom),
			"L'info-bulle détaille « %s » : %s" % [palier.nom, detail]
		)
	# ⭐⭐⭐ LA PARENTHÈSE SUIT LE MALUS (demande de l'auteur : « "Aucune" apparaît entre parenthèses,
	# pourquoi ? ») : le palier de repos, qui ne coûte rien, s'écrit SANS parenthèses ; ceux qui coûtent
	# quelque chose les gardent. C'est `PalierCharge.a_un_malus` qui tranche, et le test le vérifie au
	# lieu de figer une phrase.
	var premiere_ligne: String = detail.split("\n")[0]
	_verifier(
		premiere_ligne.contains("(") == Charge.get_paliers()[0].a_un_malus(),
		"La parenthèse dit un malus, et rien d'autre : %s" % premiere_ligne
	)
	_verifier(
		not premiere_ligne.contains("("),
		"…et le palier de repos n'en a donc aucune : %s" % premiere_ligne
	)
	_verifier(
		detail.contains("%d objets" % GameConstants.CHARGE_D100_SURCHARGE),
		"…avec le seuil de surcharge de la table de réglage"
	)

	# ⭐ L'ÉQUIPEMENT NE COMPTE PAS : équiper un objet le SORT du sac, donc la charge BAISSE.
	var arme := _objet("Épée", 2.0)
	arme.emplacement = GameConstants.SlotType.MAIN_D
	perso.inventaire.append(arme)
	perso.rafraichir_charge()
	_egal(Charge.get_charge(perso), float(GameConstants.CHARGE_D100_SURCHARGE) + 2.0, "Le dépassement plus l'épée, en sac")
	_verifier(perso.equiper_item(arme)["succes"], "L'épée s'équipe")
	_egal(Charge.get_charge(perso), float(GameConstants.CHARGE_D100_SURCHARGE) + 1.0, "…et le sac retombe : l'équipement ne compte pas")
	_egal(Charge.get_nom(perso), Charge.get_paliers()[2].nom, "…ce qui ne suffit pas encore à repartir")
	perso.inventaire.pop_back()
	perso.rafraichir_charge()
	_egal(Charge.get_charge(perso), float(GameConstants.CHARGE_D100_SURCHARGE), "…jusqu'au second seuil")
	_egal(Charge.get_nom(perso), Charge.get_paliers()[1].nom, "…et l'on repasse encombré : on marche, mais chargé")

	# Se délester, oui : jeter ce qui encombre rend la marche.
	perso.inventaire.clear()
	perso.rafraichir_charge()
	# ⚠️ Le NOM se lit dans les données (voir test_les_paliers_de_charge) : c'est le palier de repos
	# qu'on attend, pas une étiquette figée.
	_egal(Charge.get_nom(perso), Charge.get_paliers()[0].nom, "Sac vidé, il repart d'un bon pas")
	_verifier(Charge.peut_se_deplacer(perso), "…et peut de nouveau avancer")

	_retablir_systeme(avant)
	_fin("En d100, on compte les objets du sac — pas les kilos")


## ==============================================================================
## 4. LA CHARGE SE POSE, SE RETIRE, ET SURVIT AU CHARGEMENT
## ==============================================================================

func test_la_charge_survit_au_chargement() -> void:
	_debut("La charge se recalcule au chargement, et ne se stocke pas")

	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test charge"
	var avant := _dans_le_systeme(GameConstants.SystemeRegles.D20)

	# Un personnage de la GUILDE, encombré, enregistré tel quel.
	var perso := _porteur("Portefaix")
	_charger_a(perso, Charge.get_seuil(perso) + 1.0)
	_egal(Charge.get_nom(perso), Charge.get_paliers()[1].nom, "Il part encombré")
	GameState.guilde_personnages = [perso] as Array[FicheEntite]
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")

	# On relit : ce qui est gardé, c'est la CHARGE (les objets) — pas son malus, qui se recalcule.
	var sauve := GameState.guilde_personnages[0]
	_verifier(sauve != null, "Le personnage revient")
	sauve.retirer_etats_de_source(Charge.SOURCE)
	_verifier(sauve.etats_actifs.is_empty() or _sans_charge(sauve), "Le malus n'est pas dans la sauvegarde")
	_verifier(GameState.charger_partie(), "La partie se recharge")
	var relu: FicheEntite = GameState.guilde_personnages[0]
	_egal(Charge.get_nom(relu), Charge.get_paliers()[1].nom, "…et le chargement repose son palier")
	_verifier(_a_un_malus_de_charge(relu), "…avec l'état de charge : %s" % Charge.get_texte(relu))

	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()
	_retablir_systeme(avant)
	_fin("La charge se recalcule au chargement, et ne se stocke pas")


## Les états d'un personnage, en ne comptant que ceux de la charge.
func _a_un_malus_de_charge(perso: FicheEntite) -> bool:
	for etat in perso.etats_actifs:
		if str(etat.get("nom", "")) == Charge.SOURCE:
			return true
	return false


func _sans_charge(perso: FicheEntite) -> bool:
	return not _a_un_malus_de_charge(perso)


## ==============================================================================
## 5. LA CHARGE USE PLUS VITE
## ==============================================================================

## ⭐⭐ UN PERSONNAGE CHARGÉ SE FATIGUE PLUS VITE que ses camarades : le rythme de marche est multiplié
## par son palier (voir GameState.ajouter_fatigue_equipe). C'est la deuxième moitié de ce que l'auteur
## a demandé — le malus au combat, et la fatigue accrue.
func test_la_charge_use_plus_vite() -> void:
	_debut("Un personnage chargé se fatigue plus vite que ses camarades")

	var avant := _dans_le_systeme(GameConstants.SystemeRegles.D20)
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test charge fatigue"

	var leger := _porteur("Léger")
	_charger_a(leger, 5.0)
	var charge := _porteur("Chargé")
	# ⚠️ JUSTE AU-DESSUS DU SEUIL, pas « 45 kg » : être chargé suit le réglage de l'auteur.
	_charger_a(charge, Charge.get_seuil(charge) + 1.0)
	_egal(Charge.get_multiplicateur_fatigue(leger), 1.0, "Le léger marche au tarif normal")
	_egal(Charge.get_multiplicateur_fatigue(charge), GameConstants.FATIGUE_ENCOMBRE, "Le chargé paie plus cher")

	# Même marche, même fatigue demandée : les deux ne repartent pas avec le même compteur.
	var equipe := PartyData.new()
	equipe.membres = [leger, charge] as Array[FicheEntite]
	GameState.equipe_active = equipe
	GameState.ajouter_fatigue_equipe(10)
	_egal(leger.fatigue, 10, "Le léger prend la fatigue demandée")
	_egal(charge.fatigue, roundi(10.0 * GameConstants.FATIGUE_ENCOMBRE),
		"…et le chargé un tiers de plus (%d contre %d)" % [charge.fatigue, leger.fatigue])

	GameState.equipe_active = null
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()
	_retablir_systeme(avant)
	_fin("Un personnage chargé se fatigue plus vite que ses camarades")
