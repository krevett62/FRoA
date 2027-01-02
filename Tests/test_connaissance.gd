extends Node

## ⭐⭐⭐ LA CONNAISSANCE : le jet, les seuils, la mémoire de la partie, et ce qui s'affiche.
## Voir `Identification` (la règle), `DescriptionAdversaire` (le texte) et `FicheItem.dd_identification`.
##
## ⚠️ AUCUNE VALEUR DE L'AUTEUR N'EST RECOPIÉE ICI : le test monte SES PROPRES créatures (le catalogue se
## rééquilibre entre deux essais), il lit les tables `GameConstants.IDENTIFICATION_SEUILS` (d20) et
## `IDENTIFICATION_SEUILS_D100` / `IDENTIFICATION_DIFFICULTE_D100` (d100) ainsi que la TABLE des sections, et
## il éprouve le MÉCANISME — jamais un chiffre que l'auteur voudra changer.

var echecs: Array[String] = []

## ⚠️ LA MÉMOIRE DE LA PARTIE EST PRÊTÉE PAR LE TEST, PUIS RENDUE : `Identification` écrit dans
## `GameState.bestiaire`, qui est une donnée de la partie réelle. On la met de côté au début, on la remet
## à la fin — aucun test ne laisse sa trace dans la partie de l'auteur.
var _bestiaire_en_cours: Dictionary = {}
## ⚠️ ET LE SYSTÈME DE RÈGLES AUSSI : un test qui bascule en d100 doit rendre la partie dans le système
## qu'elle avait, sans quoi le test suivant éprouverait l'autre jeu sans le savoir.
var _systeme_en_cours: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_bestiaire_en_cours = GameState.bestiaire.duplicate(true)
	_systeme_en_cours = GameState.systeme_de_regles
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	GameState.bestiaire = _bestiaire_en_cours.duplicate(true)
	GameState.systeme_de_regles = _systeme_en_cours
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


## UNE CRÉATURE MONTÉE PAR LE TEST : douze points de vie (neuf restants), une résistance, une réduction, et
## rien d'autre. Elle n'appartient à aucun catalogue — c'est ce qui la rend insensible aux rééquilibrages.
func _creer_adversaire(niveau: int = 3) -> FicheEntite:
	var monstre := FicheEntite.new()
	# ⚠️ PAS D'`id` ICI : `FicheEntite` n'en a pas (mesuré — « Invalid assignment of property or key 'id' »).
	# C'est le NOM qui distingue une créature montée en code, faute de fichier.
	monstre.nom = "Gnoll témoin"
	# ⚠️ LE CHAMP DU NIVEAU S'APPELLE `level` (mesuré : `niveau` n'existe pas sur une FicheEntite).
	monstre.level = niveau
	monstre.pv_max = 12
	monstre.pv_actuels = 9
	monstre.resistances[GameConstants.TypeDegats.TRANCHANT] = 25
	monstre.reduction[GameConstants.TypeDegats.PERFORANT] = 3
	return monstre


func _section(id: String) -> Dictionary:
	for section in DescriptionAdversaire.SECTIONS:
		if str(section["id"]) == id:
			return section
	return {}


## ==============================================================================
## 1. LES SEUILS : DES FORMULES QUI SUIVENT LE NIVEAU DU MONSTRE
## ==============================================================================

func test_les_seuils_suivent_le_niveau_du_monstre() -> void:
	_debut("Les quatre DD montent avec le niveau de la créature")

	_egal(Identification.get_nombre_de_seuils(), GameConstants.IDENTIFICATION_SEUILS.size(),
		"Le nombre de seuils est celui du réglage")
	# ⭐ Un monstre plus haut est plus dur à connaître : c'est TOUT ce qu'on demande à la formule.
	for numero in range(1, Identification.get_nombre_de_seuils() + 1):
		var petit := Identification.get_dd(numero, 1)
		var grand := Identification.get_dd(numero, 10)
		_verifier(grand >= petit, "Le seuil %d ne baisse pas quand la créature monte" % numero)
		_verifier(petit > 0, "Le seuil %d est un vrai chiffre au niveau 1 (%d)" % [numero, petit])
	# ⭐ Et l'ordre des seuils : le suivant est au moins aussi dur que le précédent, sinon un même jet
	# ouvrirait une section APRÈS en avoir manqué une avant.
	var dds := Identification.get_dds(5)
	for index in range(1, dds.size()):
		_verifier(dds[index] >= dds[index - 1],
			"Les seuils ne se croisent pas (%s)" % str(dds))
	_fin("Les quatre DD montent avec le niveau de la créature")


## ==============================================================================
## 2. LE RANG : LE PLUS HAUT SEUIL FRANCHI
## ==============================================================================

func test_le_rang_est_le_plus_haut_seuil_franchi() -> void:
	_debut("Un seul jet, et le rang est le plus haut seuil franchi")

	var dds := Identification.get_dds(1)
	var premier: int = dds[0]
	# ⚠️ AUCUN DÉ ICI : on donne le jet, c'est la COMPARAISON qu'on éprouve (est_reussi est public pour ça).
	_egal(Identification.get_rang_depuis_jet(premier - 5, 5, dds), 1,
		"Un jet juste au premier seuil ouvre la première section")
	_egal(Identification.get_rang_depuis_jet(0, 0, dds), 0,
		"Sans compétence et avec un dé nul, on ne sait rien")
	_egal(Identification.get_rang_depuis_jet(999, 999, dds), dds.size(),
		"Un jet écrasant ouvre TOUT ce que la table compte de sections")

	# ⚠️ ET LE RANG S'ARRÊTE AU SEUIL MANQUÉ : un jet qui passe le premier mais pas le deuxième vaut 1,
	# jamais 2 — c'est ce qui rend les sections crédibles. ⚠️ L'ARITHMÉTIQUE EST CALCULÉE, PAS SUPPOSÉE :
	# la compétence vaut 5, donc il faut que `jet + 5` atteigne le premier seuil sans atteindre le second.
	var deuxieme: int = dds[1] if dds.size() > 1 else dds[0]
	var jet_entre: int = deuxieme - 5 - 1
	_verifier(jet_entre + 5 >= premier,
		"Le jet d'essai atteint bien le premier seuil (%d + 5 contre %d)" % [jet_entre, premier])
	_egal(Identification.get_rang_depuis_jet(jet_entre, 5, dds), 1,
		"Un jet qui manque le deuxième seuil n'ouvre que la première section")
	_fin("Un seul jet, et le rang est le plus haut seuil franchi")


## ==============================================================================
## 3. LA MÉMOIRE DE LA PARTIE
## ==============================================================================

func test_la_memoire_de_la_partie_ne_redescend_jamais() -> void:
	_debut("Ce que la partie sait d'une créature ne se reperd pas")

	var monstre := _creer_adversaire()
	GameState.bestiaire.clear()
	_egal(Identification.get_rang_connu(monstre), 0, "Au départ, on ne sait rien d'elle")

	_egal(Identification.noter_la_connaissance(monstre, 2), 2, "Un jet à 2 se retient")
	_egal(Identification.get_rang_connu(monstre), 2, "…et se relit")
	_egal(Identification.noter_la_connaissance(monstre, 1), 2,
		"⚠️ Un jet PLUS FAIBLE ne fait pas oublier : la connaissance ne se perd pas")
	_egal(Identification.noter_la_connaissance(monstre, 4), 4, "Un meilleur jet, lui, la fait monter")
	_egal(Identification.get_rang_connu(monstre), 4, "…et c'est ce qu'on relit")

	# ⭐ Elle est bien rangée SOUS LA CLÉ de la créature (son fichier, ou son nom faute de fichier) : deux
	# individus du même modèle partagent donc ce qu'on sait d'eux — une connaissance de l'ESPÈCE.
	var frere := _creer_adversaire()
	_egal(Identification.get_rang_connu(frere), 4, "Son frère du même nom hérite du savoir")
	frere.nom = "Un autre modèle"
	_egal(Identification.get_rang_connu(frere), 0, "…mais pas une autre créature")
	_fin("Ce que la partie sait d'une créature ne se reperd pas")


## ⭐⭐⭐ UNE PARTIE NEUVE N'HÉRITE DE RIEN (demande de l'auteur, 10 déc. 2026) : ni des créatures que la
## partie précédente avait identifiées, ni des tentatives d'identification en cours. C'était l'oubli de
## `GameState.reinitialiser_partie` — tout le reste était remis à zéro, ces deux mémoires restaient.
## ⚠️ Le test PRÊTE les deux dictionnaires et les REND : ce sont des données de la partie, et `_fin` remet
## le bestiaire de côté (voir l'entête du fichier).
func test_une_partie_neuve_oublie_ce_qu_elle_savait() -> void:
	_debut("Une partie neuve repart de zéro, mémoire des créatures comprise")

	var tentatives_en_cours: Dictionary = GameState.tentatives_identification.duplicate(true)

	var monstre := _creer_adversaire()
	GameState.bestiaire.clear()
	GameState.tentatives_identification.clear()
	_egal(Identification.noter_la_connaissance(monstre, 4), 4, "La partie en cours apprend une créature")
	_verifier(not GameState.bestiaire.is_empty(), "…et le retient")
	GameState.tentatives_identification["une clé d'essai"] = 120.0
	_verifier(
		not GameState.tentatives_identification.is_empty(),
		"…et elle se souvient aussi d'une tentative d'identification"
	)

	GameState.reinitialiser_partie()

	_egal(
		Identification.get_rang_connu(monstre), 0,
		"Une partie neuve ne sait plus rien de cette créature"
	)
	_verifier(GameState.bestiaire.is_empty(), "…sa mémoire des créatures est vide")
	_verifier(
		GameState.tentatives_identification.is_empty(),
		"…et les tentatives de l'ancienne ne la suivent pas (sinon on ne pourrait rien identifier tout de suite)"
	)

	GameState.tentatives_identification = tentatives_en_cours
	_fin("Une partie neuve repart de zéro, mémoire des créatures comprise")


## ==============================================================================
## 4. LES « ??? » — LES SECTIONS SONT CELLES DES SEUILS
## ==============================================================================

func test_chaque_section_s_ouvre_a_son_rang() -> void:
	_debut("Chaque section cesse de dire « ??? » au rang qu'elle déclare")

	var monstre := _creer_adversaire()
	var rien := DescriptionAdversaire.get_texte(monstre, 0)
	_verifier(rien.contains(DescriptionAdversaire.INCONNU), "Au rang 0, on ne montre rien")
	_verifier(not monstre.nom in rien, "…pas même son nom, avant de l'avoir identifié")
	_egal(rien.count(DescriptionAdversaire.INCONNU), DescriptionAdversaire.SECTIONS.size() + 1,
		"Le titre et les %d sections se taisent" % DescriptionAdversaire.SECTIONS.size())

	for section in DescriptionAdversaire.SECTIONS:
		var id := str(section["id"])
		var rang := int(section["rang"])
		_verifier(not DescriptionAdversaire.est_ouverte(section, rang - 1),
			"« %s » est fermée au rang %d" % [id, rang - 1])
		_verifier(DescriptionAdversaire.est_ouverte(section, rang), "…et ouverte au rang %d" % rang)
		# ⚠️⚠️ ON MESURE QUE LE TEXTE CHANGE, PAS QUE LES « ??? » DIMINUENT — et c'est une leçon de la
		# découpe de l'auteur : pour « hp », le deuxième seuil découvre le MAXIMUM, pas ce qu'il lui reste
		# (« X/Y ou ??? / Y si une seule partie découverte »). Le compte de points d'interrogation ne baisse
		# donc PAS quand cette section s'ouvre, alors que toutes les autres en retirent.
		var avant := DescriptionAdversaire.get_corps(monstre, rang - 1)
		var apres := DescriptionAdversaire.get_corps(monstre, rang)
		_verifier(avant != apres, "Le texte change quand « %s » s'ouvre (rang %d)" % [id, rang])
		if id != "hp":
			_verifier(avant.count(DescriptionAdversaire.INCONNU) > apres.count(DescriptionAdversaire.INCONNU),
				"…et « %s » retire ses « ??? » (rang %d)" % [id, rang])

	var tout := DescriptionAdversaire.get_texte(monstre, DescriptionAdversaire.get_rang_maximal())
	_verifier(tout.contains(monstre.nom), "Au rang maximal, on sait enfin SON NOM : %s" % tout)
	_verifier(tout.contains("12"), "…ses points de vie maximaux")
	_verifier(tout.contains("9"), "…ce qu'il lui reste")
	_verifier(tout.contains("9 / 12"), "…sous la forme « reste / maximum » : %s" % tout)

	# ⭐⭐⭐ « hp: X/Y ou ??? / Y (si une seule partie découverte) » — la demande de l'auteur, éprouvée :
	# le maximum seul se découvre AVANT le reste, et la première place dit alors qu'on l'ignore.
	var deuxieme := _section("hp")
	var texte_hp := DescriptionAdversaire.get_corps(monstre, int(deuxieme["rang"]))
	_verifier(texte_hp.contains("%s / 12" % DescriptionAdversaire.INCONNU),
		"Au seuil des points de vie, seul le maximum est connu (« ??? / 12 ») : %s" % texte_hp)
	_verifier(not texte_hp.contains("9 /"), "…et ce qu'il lui reste se tait encore")
	_verifier(tout.contains("25"), "…et ce qu'il encaisse")
	_egal(tout.count(DescriptionAdversaire.INCONNU), 0, "Plus rien n'est caché au rang maximal")
	_fin("Chaque section cesse de dire « ??? » au rang qu'elle déclare")


func test_une_section_ouverte_mais_vide() -> void:
	_debut("Une créature sans résistance le dit en toutes lettres, sans zéro")

	var nu := FicheEntite.new()
	nu.nom = "Créature nue"
	var tout := DescriptionAdversaire.get_texte(nu, DescriptionAdversaire.get_rang_maximal())

	_verifier(tout.contains(DescriptionAdversaire.INCONNU) == false, "Aucune section n'est fermée")
	# ⚠️ RIEN est une CLÉ de traduction : ce que le joueur lit est son texte traduit (la clef nue ne
	# s'affiche que si la traduction manque).
	var rien_affiche := Traduction.texte(DescriptionAdversaire.RIEN)
	_verifier(tout.count(rien_affiche) >= 1,
		"Les sections vides s'écrivent « %s » : %s" % [rien_affiche, tout])
	_verifier(not tout.contains(" 0"), "…et jamais un zéro (règle de l'auteur)")
	_fin("Une créature sans résistance le dit en toutes lettres, sans zéro")


## ==============================================================================
## 5. LA PHRASE DU JOURNAL
## ==============================================================================

func test_la_phrase_du_journal_change_avec_le_rang() -> void:
	_debut("Le journal dit ce que le jet a appris — et rien quand il n'a rien appris")

	var observateur := FicheEntite.new()
	observateur.nom = "Sylvia"
	var monstre := _creer_adversaire()

	var identifie := Identification.get_texte_de_log(observateur, monstre, 1)
	_verifier("Sylvia" in identifie and monstre.nom in identifie,
		"La phrase nomme les deux : « %s »" % identifie)
	_verifier("identifie" in identifie, "…et dit bien qu'elle l'identifie : « %s »" % identifie)

	var rate := Identification.get_texte_de_log(observateur, monstre, 0)
	_verifier(not "identifie" in rate, "Un échec ne dit pas qu'on a identifié : « %s »" % rate)

	# ⭐ Chaque rang a SA phrase : un joueur doit pouvoir lire ce que le jet a découvert.
	var deja_vues: Array[String] = []
	for rang in range(1, DescriptionAdversaire.get_rang_maximal() + 1):
		var phrase := Identification.get_texte_de_log(observateur, monstre, rang)
		_verifier(not deja_vues.has(phrase), "Le rang %d a sa propre phrase" % rang)
		deja_vues.append(phrase)
	_fin("Le journal dit ce que le jet a appris — et rien quand il n'a rien appris")


## ==============================================================================
## 6. LE DD D'IDENTIFICATION D'UN OBJET
## ==============================================================================

func test_le_dd_d_identification_d_un_objet() -> void:
	_debut("Un objet peut demander à être reconnu, et 0 veut dire « rien à cacher »")

	var objet := FicheItem.new()
	_egal(objet.dd_identification, 0, "Un objet neuf ne demande aucun jet")
	_verifier(not objet.doit_etre_identifie(), "…et il n'y a donc rien à identifier")

	objet.dd_identification = 18
	# ⚠️⚠️ UN DD NE SUFFIT PAS À LUI SEUL, ET C'EST VOULU : `est_identifie` vaut VRAI par défaut — c'est
	# l'état de CET exemplaire, et tout le catalogue déjà écrit le suppose. Un objet ne « demande à être
	# reconnu » que si on l'a POSÉ comme non reconnu : c'est ce que feront le butin ou l'artisanat.
	_egal(objet.dd_identification, 18, "Le DD s'écrit sur le MODÈLE")
	_verifier(not objet.doit_etre_identifie(), "…mais l'exemplaire est réputé connu par défaut")
	objet.est_identifie = false
	_verifier(objet.doit_etre_identifie(), "Posé comme inconnu, il demande alors le jet")

	objet.nom = "Épée de braise"
	objet.nom_non_identifie = "Épée étrange"
	var lu := objet.get_nom_affiche()
	_verifier(not lu.contains("braise"), "Son vrai nom ne se lit pas encore : « %s »" % lu)
	_verifier(lu.contains("Épée étrange"), "…c'est le nom d'attente qui s'affiche : « %s »" % lu)

	objet.est_identifie = true
	_egal(objet.get_nom_affiche(), "Épée de braise", "Une fois reconnu, il dit son vrai nom")
	_verifier(not objet.doit_etre_identifie(), "…et il ne demande plus rien")
	_fin("Un objet peut demander à être reconnu, et 0 veut dire « rien à cacher »")


## ==============================================================================
## 9. IDENTIFIER UN OBJET : LE JET, ET LE DÉLAI DE 24 H
## ==============================================================================

func test_on_ne_tente_qu_une_fois_par_24h() -> void:
	_debut("Un objet ne se tente qu'une fois par 24 h de jeu")

	# ⚠️ Une horloge à nous : la règle ne lit QUE `GameState.temps`, et on la rendra à la fin.
	# ⚠️⚠️ ON EMPRUNTE L'HORLOGE ET LE REGISTRE DES ESSAIS, DONC ON LES RENDRA (règle du projet : un test
	# qui prête un état global le rend). Sans ça, ce test laissait une horloge au jour 1 derrière lui, et
	# les suites suivantes — le repos, la charge, les DDs — mesuraient dans SON temps à lui.
	var temps_du_joueur := GameState.temps
	var essais_du_joueur := GameState.tentatives_identification.duplicate()
	GameState.temps = TempsJeu.new(1, 8.0)
	GameState.tentatives_identification.clear()

	var observateur := FicheEntite.new()
	observateur.nom = "Sylvia"
	var objet := FicheItem.new()
	objet.nom = "Épée de braise"
	objet.nom_non_identifie = "Épée étrange"
	objet.dd_identification = 15
	# ⚠️⚠️ ET IL FAUT QUE LE PREMIER ESSAI ÉCHOUE À COUP SÛR. Ce test éprouve le DÉLAI, pas le jet : si le jet
	# RÉUSSIT, l'objet est reconnu — et un objet reconnu ne se retente jamais, donc le refus arrive SANS
	# message (voir tenter_d_identifier) et l'échéance ne rend plus rien à retenter. C'était un test qui
	# tombait une fois sur trois au hasard du dé (constaté le 10 déc. 2026). On monte donc le DD au-dessus de
	# ce que le dé le plus haut des deux systèmes peut donner, plus ce que le personnage apporte.
	objet.dd_identification = 100 + observateur.get_total_competence(Identification.COMPETENCE) + 1
	objet.est_identifie = false

	# ⭐ AU DÉPART, ON PEUT : rien n'a encore été tenté sur cet objet.
	_verifier(Identification.peut_tenter(objet), "Rien n'a encore été tenté : on peut essayer")
	_egal(Identification.get_delai_restant(objet), 0.0, "…et aucun délai ne court")

	var premier := Identification.tenter_d_identifier(observateur, objet)
	_verifier(bool(premier["possible"]), "La première tentative a lieu")
	_verifier(str(premier["message"]).contains("Sylvia"), "…et elle est racontée : « %s »" % premier["message"])

	# ⭐⭐ ET TOUT DE SUITE APRÈS, C'EST NON — même si le jet a échoué (c'est tout l'intérêt du délai).
	_verifier(not Identification.peut_tenter(objet), "On ne peut plus retenter dans la foulée")
	var deuxieme := Identification.tenter_d_identifier(observateur, objet)
	_verifier(not bool(deuxieme["possible"]), "La seconde tentative est REFUSÉE")
	_verifier(not str(deuxieme["message"]).is_empty(), "…et le refus s'explique : « %s »" % deuxieme["message"])
	_verifier(Identification.get_delai_restant(objet) <= GameConstants.DELAI_IDENTIFICATION_HEURES,
		"Le délai restant ne dépasse pas le réglage")

	# ⭐⭐ ET LES 24 HEURES SE COMPTENT SUR L'HORLOGE DU JEU, pas sur une montre : une heure avant, c'est
	# encore refusé ; une heure après, c'est permis.
	GameState.temps.avancer(GameConstants.DELAI_IDENTIFICATION_HEURES - 1.0)
	_verifier(not Identification.peut_tenter(objet), "Une heure avant l'échéance, on attend encore")
	GameState.temps.avancer(2.0)
	_verifier(Identification.peut_tenter(objet), "L'échéance passée, on peut retenter")

	# ⚠️ Un objet DÉJÀ RECONNU ne demande plus rien : plus de jet, donc plus de délai.
	objet.est_identifie = true
	_verifier(not Identification.peut_tenter(objet), "Un objet reconnu ne se retente pas")

	# ⚠️⚠️ ET ON REND TOUT : le registre des essais, et l'horloge de la partie.
	GameState.tentatives_identification = essais_du_joueur
	GameState.temps = temps_du_joueur

	_fin("Un objet ne se tente qu'une fois par 24 h de jeu")


## ==============================================================================
## 7. LE NOM QU'ON DONNE À CE QU'ON N'A PAS IDENTIFIÉ
## ==============================================================================

func test_le_nom_inconnu_remplace_le_vrai_nom() -> void:
	_debut("Tant que la créature n'est pas identifiée, on ne lit pas son vrai nom")

	var monstre := _creer_adversaire()
	monstre.nom = "Gnoll de la fosse"
	monstre.nom_inconnu = "Forme voûtée, à quatre pattes"

	# ⭐ AU RANG 0, C'EST LE NOM D'ATTENTE QUI S'AFFICHE — jamais le vrai (demande de l'auteur).
	var inconnu := DescriptionAdversaire.get_titre(monstre, 0)
	_egal(inconnu, monstre.nom_inconnu, "Au rang 0, on lit le nom d'attente")
	_verifier(not monstre.nom in inconnu, "…et jamais le vrai nom : « %s »" % inconnu)

	# ⭐ ET LE RANG 1 LE REMPLACE : c'est le seuil qui décide, pas l'écran.
	var premiere := _section("caracteristiques")
	_egal(DescriptionAdversaire.get_titre(monstre, int(premiere["rang"])), monstre.nom,
		"Au premier seuil, le VRAI nom apparaît")

	# ⭐⭐ ET LE NOM D'ORIGINE PASSE PAR-DESSUS CELUI DE L'INSTANCE (demande de l'auteur : « juste indique le
	# nom d'origine de la créature "Acolyte", le A/B/C… on peut l'enlever dans la fiche ») : un groupe
	# renomme ses frères « Acolyte A », « Acolyte B », mais la fiche parle de l'ESPÈCE.
	monstre.nom = "Gnoll de la fosse A"
	_egal(DescriptionAdversaire.get_titre(monstre, 1, "Gnoll de la fosse"), "Gnoll de la fosse",
		"Le nom d'origine efface la lettre du groupe")
	_egal(DescriptionAdversaire.get_titre(monstre, 1), "Gnoll de la fosse A",
		"Sans nom d'origine, c'est celui de l'instance qui parle")

	# ⚠️ SANS NOM D'ATTENTE, on retombe sur « ??? » (la règle du zéro) : un monstre du catalogue qui n'en
	# déclare pas ne doit pas afficher une ligne vide.
	monstre.nom_inconnu = ""
	_egal(DescriptionAdversaire.get_titre(monstre, 0), DescriptionAdversaire.INCONNU,
		"Sans nom d'attente, c'est « ??? » qui parle")
	_fin("Tant que la créature n'est pas identifiée, on ne lit pas son vrai nom")


## ==============================================================================
## 8. LE d100 — LA CONNAISSANCE SE JOUE (seuils et difficulté d100)
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR : la connaissance d'un monstre s'active en d100, avec les tables
## `IDENTIFICATION_SEUILS_D100` (seuil de base par rang) et `IDENTIFICATION_DIFFICULTE_D100` (difficulté par
## niveau du monstre). On réussit avec 1d100 ≤ clamp(seuil de base + Connaissance totale − difficulté, 5, 95),
## le plancher et le plafond étant ceux de tout test de compétence d100 (`ReglesD100`).
## ⚠️ L'ESSAI LIT LES TABLES, ne recopie aucun chiffre : il vérifie la FORMULE de `get_dd` / `est_reussi`, les
## bornes, et qu'un jet de combat en d100 produit bien une phrase et une connaissance mémorisée.
func test_en_d100_la_connaissance_se_joue() -> void:
	_debut("En d100, la connaissance se joue à 1d100 sous un seuil par rang")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_verifier(not Identification.est_automatique(), "En d100, la connaissance n'est plus acquise d'office")
	_egal(Identification.get_nombre_de_seuils(),
		mini(GameConstants.IDENTIFICATION_SEUILS_D100.size(), GameConstants.IDENTIFICATION_DIFFICULTE_D100.size()),
		"Le nombre de seuils d100 est celui de ses deux tables")
	var total := 20
	for niveau in [1, 5, 10]:
		var dds := Identification.get_dds(niveau)
		_egal(dds.size(), Identification.get_nombre_de_seuils(),
			"Un seuil par section (niveau %d)" % niveau)
		for index in dds.size():
			var cible := Formules.valeur(str(GameConstants.IDENTIFICATION_SEUILS_D100[index]), niveau, false)
			var difficulte := Formules.valeur(str(GameConstants.IDENTIFICATION_DIFFICULTE_D100[index]), niveau, false)
			_egal(int(dds[index]), cible - difficulte,
				"Rang %d, niveau %d : le seuil de base est la cible moins la difficulté" % [index + 1, niveau])
			var seuil := Identification.seuil_d_identification(total, int(dds[index]))
			_egal(seuil, clampi(cible - difficulte + total,
				ReglesD100.SEUIL_COMPETENCE_MIN, ReglesD100.SEUIL_COMPETENCE_MAX),
				"Rang %d : le seuil effectif ajoute la compétence, borné 5..95" % (index + 1))
			_verifier(Identification.est_reussi(seuil, total, int(dds[index])),
				"Rang %d : un jet égal au seuil (%d) réussit" % [index + 1, seuil])
			_verifier(not Identification.est_reussi(seuil + 1, total, int(dds[index])),
				"Rang %d : un jet au-dessus du seuil (%d) échoue" % [index + 1, seuil + 1])
			_egal(Identification.seuil_d_identification(-1000, int(dds[index])),
				ReglesD100.SEUIL_COMPETENCE_MIN, "Le seuil ne descend jamais sous le plancher d100")
			_egal(Identification.seuil_d_identification(1000, int(dds[index])),
				ReglesD100.SEUIL_COMPETENCE_MAX, "Le seuil ne monte jamais au-dessus du plafond d100")
	var dds_du_lieu := Identification.get_dds(1)
	_egal(Identification.get_rang_depuis_jet(0, 0, dds_du_lieu), dds_du_lieu.size(),
		"Un jet minimal franchit tous les seuils (plancher >= 5)")
	_egal(Identification.get_rang_depuis_jet(100, 0, dds_du_lieu), 0,
		"Un jet de 100 manque tous les seuils (plafond <= 95)")

	# Le jet de combat en d100 : une phrase au journal (ce n'est plus le silence du SRPG) et un savoir retenu.
	GameState.bestiaire.clear()
	var modele := _creer_adversaire()
	modele.nom = "Gnoll témoin d100"
	var groupe := GroupeEnnemis.new(0, modele, 1, GameConstants.Distance.CLOSE)
	var observateur := _creer_adversaire()
	observateur.nom = "Mage1"
	observateur.intelligence = 10
	var membres: Array[FicheEntite] = [observateur]
	var resultats := Identification.identifier_pour_le_combat(groupe.membres, membres)
	_egal(resultats.size(), 1, "L'espèce est passée en revue en d100")
	for cle in resultats:
		_verifier(not str(resultats[cle]["texte"]).is_empty(),
			"En d100, le journal raconte la tentative : « %s »" % str(resultats[cle]["texte"]))
		_egal(Identification.get_rang_connu(groupe.membres[0]), int(resultats[cle]["rang"]),
			"Le rang obtenu en d100 est mémorisé dans le bestiaire")

	_fin("En d100, la connaissance se joue à 1d100 sous un seuil par rang")


## ==============================================================================
## 8 bis. LE SRPG — UN SYSTÈME À PART, TOUJOURS AUTOMATIQUE
## ==============================================================================

## ⭐⭐⭐⭐ « dans le système SRPG il faudrait que ce soit comme le d100 stp (pour le moment je n'ai que des ???
## quand je regarde la fiche d'un ennemi) ». Le SRPG est un système À PART : socle d100 mais purement combat
## stratégique, SANS compétences — on y affiche donc TOUJOURS les stats des adversaires par défaut, sans jet.
## Même quand la connaissance se joue désormais en d100, le SRPG garde son traitement automatique : toute la
## fiche s'ouvre au premier regard, et la phrase du journal reste VIDE.
##
## ⚠️⚠️ L'ESSAI ÉPROUVE LE MÉCANISME, JAMAIS LES DONNÉES : il dit que le verdict ne dépend pas du dé, que le
## rang va jusqu'au bout de ce que la table compte (`get_nombre_de_seuils`, jamais un « 4 » écrit à la main),
## et que la fiche est lisible même avant d'avoir combattu.
func test_en_srpg_la_connaissance_est_acquise_d_office() -> void:
	_debut("En SRPG, la connaissance est acquise d'office et le journal se tait")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	_verifier(Identification.est_automatique(), "Le SRPG identifie d'office")
	var dds := Identification.get_dds(3)
	_verifier(Identification.est_reussi(0, 0, 999), "Aucun jet ne fait échouer personne")
	_egal(Identification.get_rang_depuis_jet(0, 0, dds), dds.size(),
		"Même un jet nul ouvre toutes les sections de la table")

	var modele := _creer_adversaire()
	modele.nom = "Squelette"
	modele.nom_inconnu = "Silhouette osseuse"
	var groupe := GroupeEnnemis.new(0, modele, 1, GameConstants.Distance.CLOSE)
	# ⭐ MÊME SANS COMBAT, la fiche affiche tout : `get_rang_connu` est maximal d'office en SRPG.
	_egal(Identification.get_rang_connu(groupe.membres[0]), Identification.get_nombre_de_seuils(),
		"En SRPG, les stats de l'adversaire sont affichées par défaut, sans même l'avoir combattu")
	_verifier(DescriptionAdversaire.get_texte(modele, Identification.get_rang_connu(modele)).contains("Squelette"),
		"…le vrai nom et les stats sont donc lisibles d'emblée")

	# La phrase du journal est vide parce qu'aucune tentative n'a eu lieu. Le meilleur membre est indispensable :
	# sans lui, `identifier_pour_le_combat` ne rend rien du tout.
	var observateur := _creer_adversaire()
	observateur.nom = "Mage1"
	var membres: Array[FicheEntite] = [observateur]
	var resultats := Identification.identifier_pour_le_combat(groupe.membres, membres)
	_egal(resultats.size(), 1, "L'espèce est passée en revue")
	for cle in resultats:
		_egal(str(resultats[cle]["texte"]), "", "…sans une seule phrase pour le journal")
	_egal(Identification.get_rang_connu(groupe.membres[0]), Identification.get_nombre_de_seuils(),
		"…et la fiche est ouverte jusqu'au bout de la table")

	# ⚠️ ON REND LE SYSTÈME DE LA PARTIE : les suites s'exécutent dans le même processus, et un SRPG laissé
	# derrière cet essai ferait tomber tous ceux qui suivent (le journal, lui, doit reparler en d20).
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_verifier(not Identification.est_automatique(), "En d20, le jet décide de nouveau")
	_fin("En SRPG, la connaissance est acquise d'office et le journal se tait")


## ==============================================================================
## 9. LA LIGNE DU COMBAT NE NOMME PAS CE QU'ON N'A PAS RECONNU
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT SIGNALÉ PAR L'AUTEUR (10 déc. 2026) : la phrase d'identification qu'il avait sous les
## yeux annonçait « Skeleton A » au moment même où elle avouait ne pas le reconnaître. La fiche de
## l'adversaire savait déjà se taire (voir DescriptionAdversaire.get_titre) ; le JOURNAL, lui, lisait le
## vrai nom. Le test tient les deux rangs, parce que c'est le même seuil qui doit décider — et il tient
## aussi la description d'espèce, qui en dirait plus long que le nom.
func test_la_ligne_du_combat_tait_le_nom_non_identifie() -> void:
	_debut("La ligne d'identification ne nomme pas ce qu'on n'a pas reconnu")

	var observateur := _creer_adversaire()
	observateur.nom = "Mage1"
	var monstre := _creer_adversaire()
	monstre.nom = "Skeleton A"
	monstre.nom_inconnu = "Silhouette osseuse"

	var rate := Identification.get_texte_de_log(observateur, monstre, 0)
	_verifier(rate.contains("Silhouette osseuse"), "Au rang 0, on lit le nom d'attente : « %s »" % rate)
	_verifier(not rate.contains("Skeleton"), "…et JAMAIS le vrai nom")

	# ⭐ ET LE RANG 1 LE REMPLACE : c'est le seuil qui décide, pas l'écran.
	var reconnu := Identification.get_texte_de_log(observateur, monstre, 1)
	_verifier(reconnu.contains("Skeleton A"), "Une fois identifié, on lit son vrai nom : « %s »" % reconnu)
	_verifier(not reconnu.contains("Silhouette"), "…et le nom d'attente disparaît")

	# ⚠️ Une créature sans nom d'attente se rabat sur « ??? » — la règle est celle de la fiche.
	monstre.nom_inconnu = ""
	_verifier(
		Identification.get_texte_de_log(observateur, monstre, 0).contains(DescriptionAdversaire.INCONNU),
		"Sans nom d'attente, c'est « ??? » qui parle"
	)

	# ⭐⭐ LA DESCRIPTION DE LA CRÉATURE SE TAIT AUSSI AVANT L'IDENTITÉ (voir FicheEntite.description).
	monstre.description = "Un amas d'os qui cliquette en marchant."
	_verifier(not DescriptionAdversaire.get_corps(monstre, 0).contains("cliquette"),
		"Au rang 0, ce qu'elle est ne se montre pas")
	_verifier(DescriptionAdversaire.get_corps(monstre, 1).contains("cliquette"),
		"…et elle apparaît une fois l'identité ouverte")

	# ⭐⭐⭐ ET L'ÉTIQUETTE DU COMBAT PARLE DE MÊME : c'est elle qu'on a sous les yeux pendant toute la
	# bataille, posée sur la créature (voir GroupeEnnemis.get_texte_affichage). Le nom de l'ESPÈCE y suffit
	# — la lettre qui range les membres d'un groupe (« Squelette A ») n'est pas à montrer.
	monstre.nom = "Squelette"
	monstre.nom_inconnu = "Silhouette osseuse"
	var groupe := GroupeEnnemis.new(0, monstre, 2, GameConstants.Distance.CLOSE)
	_verifier(groupe.get_texte_affichage().contains("Silhouette osseuse"),
		"Un groupe inconnu s'annonce « %s »" % groupe.get_texte_affichage())
	_verifier(not groupe.get_texte_affichage().contains("Squelette"), "…sans dire son nom")
	Identification.noter_la_connaissance(groupe.membres[0], 1)
	_egal(groupe.get_texte_affichage(), "Squelette (2)",
		"Une fois identifiés, l'étiquette dit l'espèce et leur nombre")

	_fin("La ligne d'identification ne nomme pas ce qu'on n'a pas reconnu")


## ⭐⭐⭐ LA FICHE D'UN ADVERSAIRE, DEUX LECTURES (demande de l'auteur, 18 déc. 2026) :
##   • en combat CLASSIQUE, l'identification décide : au rang 0, la fiche reste voilée (nom d'attente, sections
##     « ??? ») ;
##   • dans les modes à PLATEAU (tactique et stratégique), il n'y a PAS d'identification : la fiche s'ouvre
##     ENTIÈRE. C'est l'écran du plateau qui passe le rang maximal (voir `combat_tactical.gd`) ; ici on éprouve la
##     fiche elle-même, qui obéit au rang qu'on lui donne.
func test_la_fiche_d_un_adversaire_suit_la_regle_d_identification() -> void:
	_debut("La fiche d'un adversaire : voilée sans identification en classique, entière sur les plateaux")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	GameState.bestiaire.clear()
	var monstre := _creer_adversaire()
	monstre.nom = "Gnoll de la fosse A"
	monstre.nom_inconnu = "Forme voûtée, à quatre pattes"
	var panneau := PopupFicheAdversaire.new()
	add_child(panneau)

	# 1. LE CAS PAR DÉFAUT — celui du combat classique, qui ne passe aucun rang et laisse lire le bestiaire.
	panneau.ouvrir(monstre)
	_egal(panneau.get_rang_affiche(), 0, "Sans identification, la fiche classique reste au rang 0")
	_egal(panneau._label_titre.text, monstre.nom_inconnu, "…elle montre le nom d'attente")
	_verifier(not panneau._label_titre.text.contains("Gnoll"), "…jamais le vrai nom")
	_verifier(panneau._label_corps.text.contains(DescriptionAdversaire.INCONNU),
		"…et ses sections sont couvertes de « ??? »")

	# 2. LE RANG MAXIMAL — celui que le plateau tactique / stratégique passe : tout est ouvert, sans jet.
	var rang_max := DescriptionAdversaire.get_rang_maximal()
	panneau.ouvrir(monstre, rang_max)
	_egal(panneau.get_rang_affiche(), rang_max, "Avec le rang maximal, la fiche est ouverte jusqu'au bout")
	_egal(panneau._label_titre.text, monstre.nom, "…le vrai nom est lisible")
	_egal(panneau._label_corps.text, DescriptionAdversaire.get_corps(monstre, rang_max),
		"…et toutes les sections sont dépliées")
	_verifier(not panneau._label_corps.text.contains(DescriptionAdversaire.INCONNU),
		"…sans une seule section « ??? »")

	# 3. UNE FOIS IDENTIFIÉE (premier seuil franchi), le cas par défaut s'ouvre tout seul : c'est le seuil qui
	# décide, pas l'écran — et le nom de l'ESPÈCE, pas la lettre du groupe.
	var seuil_du_nom := int(_section("caracteristiques")["rang"])
	_verifier(DescriptionAdversaire.le_nom_est_connu(seuil_du_nom), "Au seuil du nom, le nom est connu")
	_verifier(not DescriptionAdversaire.le_nom_est_connu(0), "Au rang 0, il ne l'est pas")
	Identification.noter_la_connaissance(monstre, seuil_du_nom)
	panneau.ouvrir(monstre, -1, "Gnoll de la fosse")
	_egal(panneau._label_titre.text, "Gnoll de la fosse", "Identifiée, la fiche montre le nom de l'espèce")

	remove_child(panneau)
	panneau.free()
	_fin("La fiche d'un adversaire : voilée sans identification en classique, entière sur les plateaux")


## ==============================================================================
## 10. UNE SEULE TENTATIVE PAR ESPÈCE
## ==============================================================================

## ⭐⭐⭐ DÉFAUT SIGNALÉ PAR L'AUTEUR (10 déc. 2026) : « il semble dans le log qu'il y a eu 2 tentatives
## d'identification du squelette ». Deux squelettes, c'est UNE créature à connaître.
##
## ⚠️⚠️ LA CAUSE ÉTAIT LA CLÉ DE LA MÉMOIRE : `Resource.duplicate()` ne recopie pas `resource_path` (mesuré),
## donc les instances d'un groupe n'avaient plus de chemin et se mémorisaient par leur NOM — « Squelette A »
## et « Squelette B », deux créatures distinctes, deux jets, et le savoir du premier qui n'apprenait rien au
## second. L'espèce voyage maintenant avec l'instance (voir FicheEntite.modele_source).
func test_une_seule_tentative_par_espece() -> void:
	_debut("Deux créatures du même modèle ne se tentent qu'une fois")

	var modele := _creer_adversaire()
	modele.nom = "Squelette"
	var groupe := GroupeEnnemis.new(0, modele, 2, GameConstants.Distance.CLOSE)
	_egal(groupe.membres.size(), 2, "Deux squelettes entrent en scène")
	_verifier(groupe.membres[0].nom != groupe.membres[1].nom,
		"…et ce sont bien deux exemplaires distincts")
	_egal(Identification.get_cle(groupe.membres[0]), Identification.get_cle(groupe.membres[1]),
		"Les deux exemplaires partagent la clé de leur ESPÈCE")

	# Le meilleur membre de l'équipe : le test lui donne la compétence, sans quoi personne ne tente rien.
	var observateur := _creer_adversaire()
	observateur.nom = "Mage1"
	observateur.rangs_competences["connaissances"] = 2
	observateur.degres_competences["connaissances"] = 1.0
	var membres: Array[FicheEntite] = [observateur]

	var resultats := Identification.identifier_pour_le_combat(groupe.membres, membres)
	_egal(resultats.size(), 1, "Une seule tentative pour les deux squelettes")
	for cle in resultats:
		_egal(cle, Identification.get_cle(groupe.membres[0]), "…rangée sous la clé de l'ESPÈCE")
		# ⚠️ La phrase elle-même suit le rang (elle tait le nom tant qu'on ne reconnaît pas) : on ne vérifie
		# donc ici que ce qui ne dépend pas du dé — c'est bien l'observateur qui parle.
		_verifier(str(resultats[cle]["texte"]).contains(observateur.nom),
			"…et c'est l'observateur qui parle : « %s »" % resultats[cle]["texte"])
	# ⭐⭐ LE SAVOIR EST CELUI DE L'ESPÈCE : le second squelette sait exactement ce qu'on vient d'apprendre du
	# premier, que le jet ait réussi ou non. C'est ce qui rend la seconde tentative inutile.
	_egal(Identification.get_rang_connu(groupe.membres[1]), Identification.get_rang_connu(groupe.membres[0]),
		"Le second squelette hérite du savoir du premier")

	_fin("Deux créatures du même modèle ne se tentent qu'une fois")


## ==============================================================================
## 11. LA RÉSISTANCE AUX ÉTATS SE LIT AVEC LES AUTRES DÉFENSES
## ==============================================================================

## ⭐⭐⭐ LE SECOND CHIFFRE « MagicResist% » DE WIZARDRY, DANS LA QUATRIÈME SECTION (17 déc. 2026). C'est la
## SEULE des défenses qu'un joueur ne peut pas deviner à l'œuvre : un état qu'elle refuse ne s'affiche
## nulle part, et sans cette ligne le bestiaire d'un monstre ne dirait jamais pourquoi un sommeil ou une
## mort subite n'a pas pris. Elle se lit donc là où se lisent la RM et la DIS, et dans l'ORDRE DES CHAMPS
## de la fiche : la RM (les sorts qui frappent), la RM des états, puis la dissimulation.
##
## ⚠️ LE TÉMOIN COMPTE AUTANT QUE L'ASSERTION : à zéro, elle ne s'écrit PAS — c'est la règle de cette
## section, qui ne dit rien de ce qui ne vaut rien (voir DescriptionAdversaire._resistances).
func test_la_resistance_aux_etats_se_lit_avec_les_autres() -> void:
	_debut("La quatrième section annonce la résistance aux états, entre la RM et la DIS")

	var rang := DescriptionAdversaire.get_rang_maximal()
	var muette := _creer_adversaire()
	_verifier(not DescriptionAdversaire.get_corps(muette, rang).contains("RM états"),
		"À zéro, la section n'en dit rien : %s" % DescriptionAdversaire.get_corps(muette, rang))

	var monstre := _creer_adversaire()
	monstre.mr = 30
	monstre.statuts_resistance = 45
	monstre.dissimulation = 20
	var texte := DescriptionAdversaire.get_corps(monstre, rang)
	var rang_rm := texte.find("RM 30%")
	var rang_etats := texte.find("RM états 45%")
	var rang_dis := texte.find("DIS 20%")
	_verifier(rang_rm >= 0 and rang_etats >= 0 and rang_dis >= 0,
		"Les trois s'écrivent dans la section des résistances : %s" % texte)
	_verifier(rang_rm < rang_etats and rang_etats < rang_dis,
		"…dans l'ordre des champs de la fiche : la RM, la RM des états, la dissimulation")

	_fin("La quatrième section annonce la résistance aux états, entre la RM et la DIS")
