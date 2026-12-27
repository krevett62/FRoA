extends Node

## LES PARCHEMINS — « on peut soit utiliser, soit recopier » (règle de l'auteur, 9 déc. 2026).
##
## Le test vérifie les DEUX gestes et leurs deux régimes :
##   • LANCER un sort de sa liste, avec l'emplacement du niveau : aucun jet. Niveau trop bas, ou sort d'une
##     autre classe : il faut le jet, et l'échec perd le parchemin ;
##   • RECOPIER : toujours un jet, et il faut que la CLASSE y autorise (`peut_enrichir_son_grimoire`). Le
##     réglage « la recopie des parchemins n'échoue jamais » (Options) court-circuite le jet.
##
## ⚠️ LE TEST MONTE SON PROPRE LANCEUR, SES PROPRES SORTS ET SON PROPRE PARCHEMIN : il ne dépend donc ni du
## catalogue ni de ce que l'auteur règle. Les jets sont IMPOSÉS (`jet_impose`), sauf celui qu'on mesure par
## sa BORNE (un d20, donc entre 1 et 20 plus le bonus) : un test ne dépend jamais du hasard.
##
## ⚠️⚠️ DEUX CHOSES SONT PRÊTÉES ET RENDUES : la CLASSE du catalogue (une copie, remise en place à la fin —
## c'est le motif des suites voisines) et le FICHIER DES OPTIONS, qu'on détourne (règle du projet : jamais
## celui du joueur).

var echecs: Array[String] = []

const CHEMIN_OPTIONS_ESSAI := "user://test_parchemins/options_test.cfg"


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


func _slots(valeurs: Array) -> Array[int]:
	var tableau: Array[int] = []
	for valeur in valeurs:
		tableau.append(int(valeur))
	return tableau


## Un sort à emplacement, rangé dans la LISTE d'une classe (le champ `classe` de la capacité).
func _sort(nom: String, niveau: int, classe: GameConstants.Classes) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.SLOT
	cap.niveau_slot = niveau
	cap.classe = classe
	return cap


## Un parchemin : le drapeau d'usage alternatif, une difficulté, et les sorts qu'il porte.
func _parchemin(sorts: Array[FicheCapacite], difficulte: int) -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = "Parchemin d'essai"
	objet.utilisable_en_parchemin = true
	objet.difficulte_parchemin = difficulte
	for sort in sorts:
		objet.sorts_recopiables.append(sort)
	return objet


## ==============================================================================
## 1. UTILISER, ET LES DEUX RÉGIMES DU JET
## ==============================================================================

func test_utiliser_un_parchemin() -> void:
	_debut("Un parchemin se lance sans jet sur sa liste, et perd son objet quand le jet échoue")

	# ⭐ La classe est EMPRUNTÉE le temps du test (une copie), puis rendue : rien de ce que l'auteur règle
	# n'est touché. C'est aussi elle qui porte les deux règles interrogées ici.
	var ancienne := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	fabriquee.peut_enrichir_son_grimoire = true
	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = fabriquee

	var mage := FicheEntite.new()
	mage.nom = "Mage"
	mage.classe = GameConstants.Classes.MAGE
	mage.intelligence = 16
	mage.spell_slots_max = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0])
	mage.spell_slots_actuels = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0])

	var de_sa_liste := _sort("Projectile magique", 1, GameConstants.Classes.MAGE)
	var autre_classe := _sort("Soin d'un autre", 1, GameConstants.Classes.CLERC)
	var trop_haut := _sort("Boule de feu", 3, GameConstants.Classes.MAGE)

	# LE JET lui-même : un d20 + le modificateur d'incantation de SA classe. On mesure sa BORNE, jamais sa
	# valeur : un test ne dépend pas du hasard.
	var bonus := mage.get_bonus_incantation()
	var jet := Parchemins.jet_de_parchemin(mage)
	_verifier(
		jet >= 1 + bonus and jet <= 20 + bonus,
		"Le jet de parchemin est un d20 + le modificateur d'incantation (%d) : obtenu %d" % [bonus, jet]
	)

	# AUCUN JET : le sort est de sa liste ET il a l'emplacement de ce niveau.
	_verifier(
		Parchemins.lancement_sans_jet(mage, de_sa_liste),
		"Un sort de sa liste, avec l'emplacement du niveau : aucun jet"
	)
	_verifier(
		not Parchemins.lancement_sans_jet(mage, autre_classe),
		"Un sort d'une AUTRE classe demande le jet"
	)
	_verifier(
		not Parchemins.lancement_sans_jet(mage, trop_haut),
		"…et un sort d'un niveau SANS emplacement aussi (c'est le « niveau requis »)"
	)

	# LE LANCER JETÉ : l'échec perd le parchemin (décision de l'auteur).
	var parchemin := _parchemin([autre_classe], 12)
	mage.inventaire.append(parchemin)
	var rate := Parchemins.jet_pour_lancer(mage, parchemin, 5)
	_verifier(not rate["reussi"], "Jet 5 contre DD 12 : le sort ne part pas")
	_verifier(not mage.inventaire.has(parchemin), "…et le parchemin est perdu")

	var second := _parchemin([autre_classe], 12)
	mage.inventaire.append(second)
	var gagne := Parchemins.jet_pour_lancer(mage, second, 12)
	_verifier(gagne["reussi"], "Jet 12 contre DD 12 : le sort part (le seuil est ATTEINT, pas dépassé)")
	_verifier(mage.inventaire.has(second), "…et le parchemin est encore là : seul l'échec le consomme")

	# Un objet sans difficulté (0) ne fait jamais échouer personne.
	var facile := _parchemin([autre_classe], 0)
	mage.inventaire.append(facile)
	_verifier(Parchemins.jet_pour_lancer(mage, facile, 1)["reussi"], "DD 0 = aucune difficulté : même un 1 passe")

	# ⭐⭐⭐ LE POINT D'ENTRÉE DES LANCEMENTS (voir Parchemins.tenter_le_lancement) : c'est ce que
	# LancementsDeCamp.lancer demande AVANT d'appliquer quoi que ce soit.
	var a_lancer := _parchemin([de_sa_liste], 12)
	mage.inventaire.append(a_lancer)
	var sans_histoire := Parchemins.tenter_le_lancement(mage, a_lancer, de_sa_liste)
	_verifier(
		not sans_histoire["jet"], "Un sort de sa liste, avec l'emplacement : le lancement ne jette rien"
	)
	_verifier(mage.inventaire.has(a_lancer), "…et le parchemin est toujours là")

	var force := _parchemin([autre_classe], 12)
	mage.inventaire.append(force)
	var jet_rate := Parchemins.tenter_le_lancement(mage, force, autre_classe, 5)
	_verifier(
		bool(jet_rate["jet"]) and not bool(jet_rate["reussi"]),
		"Un sort d'une autre classe : le jet est exigé, et raté"
	)
	_verifier(not mage.inventaire.has(force), "…et le parchemin est perdu")

	var chanceux := _parchemin([autre_classe], 12)
	mage.inventaire.append(chanceux)
	var passe := Parchemins.tenter_le_lancement(mage, chanceux, autre_classe, 15)
	_verifier(
		bool(passe["jet"]) and bool(passe["reussi"]), "…et le même jet réussi laisse le sort partir"
	)
	_verifier(mage.inventaire.has(chanceux), "…le parchemin ne se perd que sur un échec")

	# ⛔ ET UN OBJET QUI N'EST PAS UN PARCHEMIN PASSE TOUT DROIT : le verrou ne regarde que les parchemins, et
	# seulement leurs propres sorts.
	var potion := FicheItem.new()
	potion.nom = "Potion"
	_verifier(
		not Parchemins.tenter_le_lancement(mage, potion, autre_classe, 1)["jet"],
		"Un objet ordinaire ne demande jamais de jet de parchemin"
	)
	var hors_parchemin := _parchemin([de_sa_liste], 12)
	_verifier(
		not Parchemins.tenter_le_lancement(mage, hors_parchemin, autre_classe, 1)["jet"],
		"…ni un parchemin sur un sort qui n'est PAS le sien"
	)

	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = ancienne
	_fin("Un parchemin se lance sans jet sur sa liste, et perd son objet quand le jet échoue")


## ==============================================================================
## 2. RECOPIER, ET LE RÉGLAGE QUI NE FAIT JAMAIS ÉCHOUER
## ==============================================================================

func test_recopier_un_parchemin() -> void:
	_debut("Recopier demande un jet et le droit de la CLASSE ; le réglage peut le rendre infaillible")

	var ancienne := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	fabriquee.peut_enrichir_son_grimoire = true
	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = fabriquee

	# ⚠️⚠️ LE FICHIER DES OPTIONS EST DÉTOURNÉ, et rendu en sortant : la recopie y lit son réglage, et le
	# test ne doit pas écrire dans les options du joueur.
	var options_du_joueur := Options.chemin
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	Options.set_recopie_des_parchemins_infaillible(false)

	var mage := FicheEntite.new()
	mage.nom = "Mage"
	mage.classe = GameConstants.Classes.MAGE
	mage.intelligence = 16
	mage.level = 3
	var boule := _sort("Boule de feu", 3, GameConstants.Classes.MAGE)

	# L'ÉCHEC : le sort n'entre pas, et le parchemin est dévoré.
	var premier := _parchemin([boule], 15)
	mage.inventaire.append(premier)
	_verifier(Parchemins.peut_recopier(mage, premier), "Une classe autorisée peut recopier ce parchemin")
	var echec := Parchemins.recopier(mage, premier, 10)
	_verifier(not echec["reussi"], "Jet 10 contre DD 15 : la recopie échoue")
	_verifier(not mage.get_capacites_connues().has(boule), "…et le sort n'entre PAS au grimoire")
	_verifier(not mage.inventaire.has(premier), "…et le parchemin est perdu")

	# LA RÉUSSITE : le sort entre au grimoire, et le parchemin est consommé dans tous les cas.
	var deuxieme := _parchemin([boule], 15)
	mage.inventaire.append(deuxieme)
	var reussi := Parchemins.recopier(mage, deuxieme, 20)
	_verifier(reussi["reussi"], "Jet 20 contre DD 15 : la recopie réussit")
	_egal(reussi["sort"], boule.nom, "Le compte rendu nomme le sort recopié")
	_verifier(mage.get_capacites_connues().has(boule), "…et le sort entre au grimoire")
	_verifier(not mage.inventaire.has(deuxieme), "…le parchemin est consommé, même en réussissant")
	_verifier(
		mage.grimoire_sorts.has(boule), "Le sort recopié est bien un SORT du grimoire"
	)
	# ⭐⭐⭐⭐⭐ ET CE SORT-LÀ NE COMPTE PAS DANS CE QUE SA CLASSE DEMANDE (6 janv. 2027, demande de l'auteur :
	# « le mage peut aussi apprendre depuis des parchemins et ces sorts-là ne doivent pas être considérés dans
	# ce total »). Il entre au grimoire, il se lance — mais il reste un EXTRA à côté des sorts que la classe
	# fait apprendre (voir FicheEntite.sorts_de_parchemin et get_nb_sorts_connus).
	_verifier(
		mage.sorts_de_parchemin.has(boule.id), "…et il s'inscrit comme appris par un parchemin"
	)
	_egal(
		mage.get_nb_sorts_connus(), 0,
		"…donc il ne réduit pas le compte de ce que la classe demande"
	)

	# ⭐ LE RÉGLAGE : « la recopie des parchemins n'échoue jamais » — le jet n'est même pas lancé.
	Options.set_recopie_des_parchemins_infaillible(true)
	var troisieme := _parchemin([_sort("Armure de mage", 2, GameConstants.Classes.MAGE)], 20)
	mage.inventaire.append(troisieme)
	var sans_jet := Parchemins.recopier(mage, troisieme, 1)
	_verifier(sans_jet["reussi"], "Le réglage fait réussir même un jet de 1")
	_egal(sans_jet["jet"], 0, "…et aucun jet n'est compté")

	# ⛔ UNE CLASSE QUI N'Y EST PAS AUTORISÉE NE RECOPIE RIEN : le jet parfait n'y change rien, et le
	# parchemin reste au sac — rien n'a été tenté.
	Options.set_recopie_des_parchemins_infaillible(false)
	fabriquee.peut_enrichir_son_grimoire = false
	var quatrieme := _parchemin([_sort("Trait de feu", 1, GameConstants.Classes.MAGE)], 5)
	mage.inventaire.append(quatrieme)
	_verifier(
		not Parchemins.peut_recopier(mage, quatrieme),
		"Une classe sans le drapeau « peut enrichir son grimoire » ne recopie pas"
	)
	_verifier(not Parchemins.recopier(mage, quatrieme, 20)["reussi"], "…même avec un jet parfait")
	_verifier(mage.inventaire.has(quatrieme), "…et le parchemin reste au sac")

	# Un objet qui ne porte pas le drapeau n'est pas un parchemin du tout.
	var ordinaire := FicheItem.new()
	ordinaire.nom = "Épée"
	_verifier(not ordinaire.est_parchemin(), "Un objet ordinaire n'est pas un parchemin")
	_verifier(not Parchemins.peut_recopier(mage, ordinaire), "…et rien ne s'y recopie")

	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = ancienne
	Options.chemin = options_du_joueur
	_fin("Recopier demande un jet et le droit de la CLASSE ; le réglage peut le rendre infaillible")


## ==============================================================================
## 3. L'ÉCHEC QUI ÉPARGNE LE PARCHEMIN, ET LE DÉLAI DE 24 H
## ==============================================================================

## ⭐⭐⭐ LE RÉGLAGE « UN PARCHEMIN RATÉ SURVIT » (demande de l'auteur, 9 déc. 2026). Ce qu'il change, et ce
## qu'il ne change pas :
##   • la RECOPIE ratée laisse l'objet au sac, mais le même SORT attend le délai avant d'être retenté ;
##   • le LANCER raté laisse l'objet aussi, sans délai — en combat, il ne coûte que le tour ;
##   • une recopie RÉUSSIE consomme le parchemin, réglage ou non.
##
## ⚠️⚠️ ON EMPRUNTE L'HORLOGE DE LA PARTIE (`GameState.temps`), ET ON LA REND : le délai se compte sur elle,
## et une horloge laissée au jour 1 derrière soi ferait mesurer les suites suivantes dans SON temps à elles
## (c'est l'avertissement de Tests/test_connaissance.gd, dont ce test reprend le geste).
func test_un_echec_peut_epargner_le_parchemin() -> void:
	_debut("Un échec peut laisser le parchemin, mais la recopie attend alors son délai")

	var ancienne: DefinitionClasse = DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	fabriquee.peut_enrichir_son_grimoire = true
	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = fabriquee

	var options_du_joueur: String = Options.chemin
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	Options.set_recopie_des_parchemins_infaillible(false)
	Options.set_parchemins_survivent_a_l_echec(false)

	var horloge_du_joueur: TempsJeu = GameState.temps
	GameState.temps = TempsJeu.new(1, 8.0)

	var mage := FicheEntite.new()
	mage.nom = "Mage"
	mage.classe = GameConstants.Classes.MAGE
	mage.intelligence = 16
	mage.level = 3
	var boule: FicheCapacite = _sort("Boule de feu", 3, GameConstants.Classes.MAGE)
	var delai: String = FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES)

	# ⛔ SANS LE RÉGLAGE, RIEN NE CHANGE : l'échec dévore le parchemin, et aucune attente ne court (il n'y a
	# plus rien à retenter).
	var premier: FicheItem = _parchemin([boule], 15)
	mage.inventaire.append(premier)
	var perdu: Dictionary = Parchemins.recopier(mage, premier, 10)
	_verifier(not perdu["reussi"], "Sans le réglage, la recopie ratée échoue")
	_verifier(not mage.inventaire.has(premier), "…et le parchemin est perdu, comme avant")
	_egal(
		Parchemins.get_delai_restant(mage, boule), 0.0,
		"…et rien n'attend : il n'y a plus d'objet à retenter"
	)

	# ⭐ AVEC LE RÉGLAGE : l'objet reste, et le SORT attend.
	Options.set_parchemins_survivent_a_l_echec(true)
	var deuxieme: FicheItem = _parchemin([boule], 15)
	mage.inventaire.append(deuxieme)
	var epargne: Dictionary = Parchemins.recopier(mage, deuxieme, 10)
	_verifier(not epargne["reussi"], "Avec le réglage, la recopie échoue toujours")
	_verifier(mage.inventaire.has(deuxieme), "…mais le parchemin est intact")
	_verifier(
		str(epargne["phrase"]).contains("intact"), "…et la règle le dit : « %s »" % str(epargne["phrase"])
	)
	_verifier(
		not mage.get_capacites_connues().has(boule), "…le sort n'entre pas au grimoire pour autant"
	)
	_egal(
		Parchemins.texte_de_l_attente(mage, deuxieme), "réessai dans %s" % delai,
		"La recopie annonce le délai de la CONSTANTE (« %s »)" % delai
	)
	_verifier(
		not Parchemins.peut_recopier(mage, deuxieme),
		"…et l'on ne peut pas retenter le même sort tout de suite"
	)

	# ⏳ LE TEMPS PASSE : le délai écoulé, la recopie se retente — et là, elle est consommée EN RÉUSSISSANT.
	GameState.temps.avancer(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES)
	_egal(
		Parchemins.get_delai_restant(mage, boule), 0.0,
		"Le délai de la CONSTANTE écoulé, plus rien n'attend"
	)
	_verifier(Parchemins.peut_recopier(mage, deuxieme), "…et la recopie se propose de nouveau")
	_egal(Parchemins.texte_de_l_attente(mage, deuxieme), "", "…sans plus annoncer d'attente")

	var reussi: Dictionary = Parchemins.recopier(mage, deuxieme, 20)
	_verifier(reussi["reussi"], "Le jet passe : le sort entre au grimoire")
	_verifier(mage.get_capacites_connues().has(boule), "…c'est bien lui")
	_verifier(
		not mage.inventaire.has(deuxieme),
		"⭐ Le parchemin est consommé en RÉUSSISSANT, même avec le réglage"
	)
	_egal(
		Parchemins.get_delai_restant(mage, boule), 0.0,
		"…et l'attente est effacée : elle n'a plus lieu d'être"
	)

	# ⚔️ LE LANCER, LUI, N'ATTEND RIEN : un échec laisse le parchemin (règle de l'auteur : « pour le lancement
	# en plein combat juste le tour de perdu sans l'objet »), et aucun délai ne court.
	var autre: FicheCapacite = _sort("Soin d'un autre", 1, GameConstants.Classes.CLERC)
	var troisieme: FicheItem = _parchemin([autre], 18)
	mage.inventaire.append(troisieme)
	var lance: Dictionary = Parchemins.tenter_le_lancement(mage, troisieme, autre, 5)
	_verifier(bool(lance["jet"]) and not bool(lance["reussi"]), "Un lancer raté ne part pas")
	_verifier(
		not bool(lance["consomme"]), "…et il ne consomme PAS le parchemin (c'est ce que la règle annonce)"
	)
	_verifier(mage.inventaire.has(troisieme), "…il est donc toujours au sac")
	_egal(
		Parchemins.get_delai_restant(mage, autre), 0.0,
		"…et un lancer raté ne laisse AUCUNE attente, contrairement à la recopie"
	)
	_verifier(
		Parchemins.peut_recopier(mage, troisieme),
		"…la recopie de ce sort reste donc possible tout de suite"
	)

	# ⛔ ET SANS LE RÉGLAGE, LE LANCER RATÉ EMPORTE L'OBJET (le comportement d'avant, intact).
	Options.set_parchemins_survivent_a_l_echec(false)
	var quatrieme: FicheItem = _parchemin([autre], 18)
	mage.inventaire.append(quatrieme)
	var emporte: Dictionary = Parchemins.tenter_le_lancement(mage, quatrieme, autre, 5)
	_verifier(
		bool(emporte["consomme"]), "Sans le réglage, la règle annonce le parchemin consommé"
	)
	_verifier(not mage.inventaire.has(quatrieme), "…et il a bel et bien quitté le sac")

	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = ancienne
	Options.chemin = options_du_joueur
	GameState.temps = horloge_du_joueur
	_fin("Un échec peut laisser le parchemin, mais la recopie attend alors son délai")
