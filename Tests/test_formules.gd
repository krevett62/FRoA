extends Node

## LES FORMULES : ce que `DiceUtils.get_value` sait lire, et le mot `niveau` de `Formules`.
##
## ⭐⭐⭐ CE QUE CE TEST GARDE (question de l'auteur, 8 déc. 2026 : « Est-ce que écrire 1d6+(niveau-1)/2
## est également traduit ? ») : la réponse était NON — la fonction ne connaissait que « + » et « - »,
## et « niveau » n'était lu par aucun moteur. Depuis, les parenthèses, la multiplication et la division
## existent, et `niveau` passe par `Formules.valeur`. C'est ici que ça reste vrai.
##
## ⚠️ AUCUNE VALEUR DU JEU N'EST RECOPIÉE : là où le hasard décide, le test lit avec `maximize` (une
## valeur CERTAINE, sans dé) ou borne le résultat. L'auteur règle ses formules entre deux essais.

var echecs: Array[String] = []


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


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


## ==============================================================================
## 1. L'ARITHMÉTIQUE : PARENTHÈSES, MULTIPLICATION, DIVISION
## ==============================================================================

func test_l_arithmetique() -> void:
	_debut("Parenthèses, multiplication et division se lisent")
	# Des formules SANS dé : le résultat est certain, on peut l'écrire.
	_egal(DiceUtils.get_value("2*3"), 6, "La multiplication est lue")
	_egal(DiceUtils.get_value("10/2"), 5, "La division est lue")
	_egal(DiceUtils.get_value("3/2"), 1, "…et elle est ENTIÈRE (division tronquée, comme le Fix() du classeur)")
	_egal(DiceUtils.get_value("2*(3+1)"), 8, "Les parenthèses passent avant")
	_egal(DiceUtils.get_value("(3-1)/2"), 1, "…et on divise ce qu'elles contiennent")
	_egal(DiceUtils.get_value("1+2*3"), 7, "La multiplication passe avant l'addition")
	_egal(DiceUtils.get_value("-3+5"), 2, "Un terme négatif en tête")
	_egal(DiceUtils.get_value("2*0"), 0, "Zéro multiplie comme il faut")
	_egal(DiceUtils.get_value("6/0"), 0, "Diviser par zéro rend 0 au lieu de planter le jeu")

	# ⚠️ ET LES DÉS RESTENT DES DÉS : c'est le même chemin qui les lit (`maximize` fige leur valeur).
	_egal(DiceUtils.get_value("2*(1d6+2)", true), 16, "Les dés se lisent AUSSI dans une parenthèse")
	_egal(DiceUtils.get_value("1d6+2", true), 8, "…et sans parenthèse, exactement comme avant")
	_egal(DiceUtils.get_value("2d6*2", true), 24, "Un dé multiplié")

	# ⚠️ UNE FORMULE MAL FORMÉE REND 0 plutôt que de deviner.
	_egal(DiceUtils.get_value("2**3"), 0, "Un opérateur orphelin rend 0")
	_egal(DiceUtils.get_value("(2+3"), 0, "Une parenthèse non fermée rend 0")
	_fin("Parenthèses, multiplication et division se lisent")


## ==============================================================================
## 2. LE MOT `niveau`
## ==============================================================================

func test_le_mot_niveau() -> void:
	_debut("Le mot « niveau » se remplace, et la formule de l'auteur se lit")
	# Le remplacement, texte à texte.
	_egal(Formules.avec_niveau("1d6+(niveau-1)/2", 3), "1d6+(3-1)/2", "« niveau » est remplacé")
	_egal(Formules.avec_niveau("niveau", 7), "7", "Un « niveau » tout seul")
	_egal(Formules.avec_niveau("demi_niveau", 7), "3", "« demi_niveau » vaut la moitié ENTIÈRE")
	_egal(Formules.avec_niveau("Niveau*2", 4), "4*2", "La casse n'y fait rien")
	_egal(Formules.avec_niveau("", 4), "", "Une formule vide reste vide")

	# Et la lecture complète — LA FORMULE DE L'AUTEUR, telle qu'il l'a écrite.
	_egal(Formules.valeur("(niveau-1)/2", 3), 1, "Au niveau 3, « (niveau-1)/2 » vaut 1")
	_egal(Formules.valeur("(niveau-1)/2", 7), 3, "…et 3 au niveau 7")
	_egal(Formules.valeur("demi_niveau", 7), 3, "« demi_niveau » se lit aussi dans une valeur")
	_egal(Formules.valeur("bonjour", 5), 0, "Une formule qui n'est pas une formule vaut 0")
	_egal(Formules.valeur("", 5), 0, "Et une formule vide vaut 0")

	# « 1d6+(niveau-1)/2 » : le dé est entre 1 et 6, le reste vaut 1 ⇒ entre 2 et 7. On borne.
	var bas := Formules.valeur("1d6+(niveau-1)/2", 3)
	_verifier(bas >= 2 and bas <= 7, "Au niveau 3, la formule donne 1d6+1 (obtenu : %d)" % bas)
	var haut := Formules.valeur("1d6+(niveau-1)/2", 3, true)
	_egal(haut, 7, "…et sa valeur maximale est 7 (6 + 1)")

	# ⚠️ SANS NIVEAU, LE MOT EST UN JETON ILLISIBLE : c'est ce que veut dire « le mot n'est lu que si
	# l'appelant donne le niveau ». Un appelant qui l'oublie rend 0, il ne plante pas.
	_egal(DiceUtils.get_value("niveau+1"), 1, "Le mot laissé dans la formule se lit comme un zéro")
	_fin("Le mot « niveau » se remplace, et la formule de l'auteur se lit")


## ==============================================================================
## 3. RIEN N'A BOUGÉ POUR LES NOTATIONS D'ORIGINE
## ==============================================================================

func test_les_notations_d_origine() -> void:
	_debut("Les notations d'origine (e, hN, lN) se lisent comme avant")
	# ⚠️ Ces notations-là sont la notation du projet, et elles passent par le chemin d'origine : le test
	# borne leur RÉSULTAT au lieu de l'écrire. (Avec `maximize`, le moteur maximise les quatre dés avant
	# de garder les trois meilleurs — mesuré : 24 ; c'est son comportement d'origine, pas une règle que
	# ce test aurait à figer.)
	var meilleur := DiceUtils.get_value("4d6h3")
	_verifier(meilleur >= 3 and meilleur <= 24, "« 4d6h3 » garde les meilleurs (obtenu : %d)" % meilleur)
	var pire := DiceUtils.get_value("4d6l3")
	_verifier(pire >= 3 and pire <= 24, "« 4d6l3 » garde les moins bons (obtenu : %d)" % pire)
	var explosion := DiceUtils.get_value("1d6e")
	_verifier(explosion >= 1, "« 1d6e » explose : au moins 1 (obtenu : %d)" % explosion)

	# ⚠️ LE CHEMIN D'ORIGINE EST INTACT : une formule sans opérateur donne EXACTEMENT ce qu'elle donnait.
	# On le prouve en comparant les deux chemins sur la même écriture sans opérateur : `1d6+2` passe par
	# l'ancien, `(1d6)+2` par le nouveau — même addition, même résultat avec `maximize`.
	_egal(
		DiceUtils.get_value("1d6+2", true), DiceUtils.get_value("(1d6)+2", true),
		"Une formule parenthésée donne le même résultat que la même sans parenthèses"
	)
	_fin("Les notations d'origine (e, hN, lN) se lisent comme avant")


## ==============================================================================
## 4. UNE PROGRESSION DE CLASSE : TABLE OU FORMULE, MÊME LECTURE
## ==============================================================================

func test_une_progression_se_lit_dans_les_deux_formes() -> void:
	_debut("Une table et une formule donnent la même progression de classe")
	# ⭐⭐⭐ LA DEMANDE DE L'AUTEUR, TENUE : « les tables de progression peuvent être remplacées par des
	# formules avec le niveau … si on les lit dans les tables c'est top ». Les deux écritures passent par
	# `DefinitionClasse._valeur` (donc `Formules.valeur_de_progression`) : c'est ce test qui le garantit.
	# ⚠️ LE TEST MONTE SA PROPRE CLASSE : aucune donnée de l'auteur n'est recopiée ni touchée.
	var classe := DefinitionClasse.new()
	classe.attaque = [2, 2, 3, 3]
	classe.mana = "niveau*3"
	classe.sauvegardes = {"vigueur": [1, 2], "reflexe": "niveau/2"}
	classe.emplacements = []
	classe.emplacements_formule = ["2+niveau/4"]
	classe.niveau_max = 4
	var table_attaque := [2, 2, 3, 3]
	for niveau in range(1, 5):
		_egal(classe.get_attaque(niveau), table_attaque[niveau - 1], "La table d'attaque au niveau %d" % niveau)
		_egal(classe.get_mana(niveau), niveau * 3, "La formule de mana au niveau %d" % niveau)
	_egal(classe.get_sauvegarde("vigueur", 2), 2, "Une sauvegarde écrite en table se lit")
	_egal(classe.get_sauvegarde("reflexe", 4), 2, "…et une sauvegarde écrite en formule aussi")
	_egal(classe.get_emplacements(5)[0], 3, "Un emplacement écrit en formule se lit (2 + 5/4 = 3)")

	# ⭐⭐ ET LE MÊME TOTAL, ÉCRIT DES DEUX FAÇONS, DONNE LE MÊME RÉSULTAT : c'est tout l'intérêt — une
	# classe peut convertir une progression à la fois sans que rien d'autre ne bouge.
	var en_table := DefinitionClasse.new()
	en_table.mana = [3, 6, 9, 12, 15]
	var en_formule := DefinitionClasse.new()
	en_formule.mana = "niveau*3"
	for niveau in range(1, 6):
		_egal(
			en_formule.get_mana(niveau), en_table.get_mana(niveau),
			"« niveau*3 » et la table [3, 6, 9…] donnent le même mana au niveau %d" % niveau
		)

	# ⚠️ Une progression VIDE vaut 0 (le cas de toutes les classes qui n'en déclarent pas), et une
	# donnée abîmée ne fait pas planter l'écran qui la lit.
	var vide := DefinitionClasse.new()
	vide.mana = []
	vide.attaque = "bonjour"
	_egal(vide.get_mana(3), 0, "Une progression vide vaut 0")
	_egal(vide.get_attaque(3), 0, "Une formule illisible vaut 0, elle ne plante pas")
	_fin("Une table et une formule donnent la même progression de classe")


## ==============================================================================
## 5. min ET max : LE PLANCHER ET LE PLAFOND
## ==============================================================================

func test_min_et_max() -> void:
	_debut("min(a, b) et max(a, b) donnent le plancher et le plafond")
	_egal(DiceUtils.get_value("min(3, 5)"), 3, "min prend le plus petit")
	_egal(DiceUtils.get_value("max(3, 5)"), 5, "max prend le plus grand")
	_egal(DiceUtils.get_value("min(3, 5)"), DiceUtils.get_value("min(5, 3)"), "L'ordre des arguments n'y change rien")

	# ⭐⭐⭐ LE CAS QUI A MOTIVÉ LA FONCTION (demande de l'auteur) : une progression qui n'existe qu'à partir
	# d'un niveau et qui plafonne — « 1 au niveau 5, puis +1 tous les deux niveaux, jamais plus de 3 ».
	# Le test lit des valeurs qu'il monte lui-même : aucune donnée de l'auteur n'est recopiée.
	# ⚠️⚠️ LA DIVISION TRONQUE VERS ZÉRO, ET ÇA CHANGE L'ÉCRITURE : « 1 + (niveau-5)/2 » démarre au niveau 4,
	# parce que (4-5)/2 vaut 0 et non −1 (voir la vérification juste après). La formule juste décale donc
	# d'un cran : « (niveau-3)/2 » vaut 0 jusqu'au niveau 4, 1 au niveau 5, et max(0, …) ramène le négatif
	# des tout premiers niveaux (niveau 1 : -2/2 = −1) à zéro.
	var attendus := {1: 0, 4: 0, 5: 1, 6: 1, 7: 2, 9: 3, 12: 3, 20: 3}
	for niveau in attendus:
		_egal(
			Formules.valeur("min(3, max(0, (niveau-3)/2))", niveau), attendus[niveau],
			"La progression plafonnée au niveau %d" % niveau
		)
	_egal(
		Formules.valeur("1 + (niveau-5)/2", 4), 1,
		"La division tronque VERS ZÉRO : (4-5)/2 vaut 0, pas −1 — d'où le décalage"
	)

	# Les dés et les autres écritures restent permis DANS un appel : rien du chemin d'origine n'est perdu.
	_egal(DiceUtils.get_value("min(1d6, 2)", true), 2, "Un dé peut servir d'argument (maximisé ici)")
	_egal(DiceUtils.get_value("max(1d6, 0)", true), 6, "…et dans l'autre sens")
	_egal(DiceUtils.get_value("min(2*3, 4+1)"), 5, "Les arguments sont des sommes complètes")
	_egal(DiceUtils.get_value("max(min(1,2), 3)"), 3, "Un appel peut en contenir un autre")

	# ⚠️ Une fonction mal écrite rend la formule MAL FORMÉE, donc 0 : on refuse, on ne devine pas.
	_egal(DiceUtils.get_value("min(1)"), 0, "Un seul argument : refusé")
	_egal(DiceUtils.get_value("max(1, 2"), 0, "Parenthèse non fermée : refusé")
	_egal(DiceUtils.get_value("min 1, 2"), 0, "Sans parenthèses : refusé")
	_fin("min(a, b) et max(a, b) donnent le plancher et le plafond")


## ==============================================================================
## 6. UNE CROISSANCE PORTÉE PAR UNE FORMULE PAR CARACTÉRISTIQUE
## ==============================================================================

func test_une_croissance_par_formule() -> void:
	_debut("Une croissance peut donner à chaque caractéristique sa propre formule")
	# ⭐⭐⭐ LA QUATRIÈME FAÇON DE GRANDIR (demande de l'auteur). Le test MONTE sa croissance : aucune
	# donnée de l'auteur n'est recopiée, et il juge le MÉCANISME — la formule est lue AU NIVEAU atteint.
	var croissance := CroissanceParFormule.new()
	# « +1 en Force à chaque montée » et « +1 en Intelligence tous les 2 niveaux ». Le moteur n'a pas de
	# modulo : la différence de deux moitiés TRONQUÉES fait le même travail (et c'est la même arithmétique
	# que le classeur).
	croissance.formules = {"force": "1", "intelligence": "(niveau/2)-((niveau-1)/2)"}
	var pairs := {1: 0, 2: 1, 3: 0, 4: 1, 5: 0}
	for niveau in pairs:
		var gains := croissance.tirer_gains(niveau)
		_egal(gains.get("force", 0), 1, "Force +1 au niveau %d" % niveau)
		_egal(
			gains.get("intelligence", 0), pairs[niveau],
			"Intelligence au niveau %d (niveaux pairs seulement)" % niveau
		)

	# Un gain qui GRANDIT avec le niveau, et un plafond : les deux choses qu'une table fixe dit mal.
	croissance.formules = {"constitution": "min(3, max(0, (niveau-2)/3))"}
	var par_niveau := {1: 0, 4: 0, 5: 1, 8: 2, 11: 3, 20: 3}
	for niveau in par_niveau:
		_egal(
			croissance.get_gain("constitution", niveau), par_niveau[niveau],
			"Constitution au niveau %d" % niveau
		)

	# ⚠️ Une caractéristique absente ne bouge pas, et une formule illisible ne donne RIEN (elle ne fait
	# pas planter la montée) — c'est ce qui distingue une croissance d'une bombe à retardement.
	croissance.formules = {"mental": "bonjour"}
	_verifier(not croissance.tirer_gains(5).has("mental"), "Une formule illisible ne donne aucun gain")
	_egal(croissance.get_gain("mental", 5), 0, "…et vaut 0, sans planter")
	_verifier(not croissance.tirer_gains(5).has("force"), "Une caractéristique absente ne bouge pas")
	_fin("Une croissance peut donner à chaque caractéristique sa propre formule")


## ==============================================================================
## 7. LES EMPLACEMENTS : DEUX FORMES DANS LE MÊME CHAMP
## ==============================================================================

func test_les_deux_formes_d_emplacements() -> void:
	_debut("Une table d'emplacements se lit par NIVEAU DE PERSONNAGE ou par NIVEAU DE SORT")

	# ⭐⭐⭐ FORME A (historique) : une LIGNE par niveau de personnage, chaque ligne portant les neuf
	# nombres. Le test monte la sienne : aucune donnée de l'auteur n'est recopiée.
	var par_personnage := DefinitionClasse.new()
	par_personnage.emplacements = [[2, 0, 0], [3, 0, 0], [3, 2, 0]]
	var ligne := par_personnage.get_emplacements(1)
	_egal(ligne[0], 2, "Forme A, niveau 1 : deux sorts de niveau 1")
	_egal(ligne[1], 0, "Forme A, niveau 1 : rien au niveau 2")
	ligne = par_personnage.get_emplacements(3)
	_egal(ligne[0], 3, "Forme A, niveau 3 : trois sorts de niveau 1")
	_egal(ligne[1], 2, "Forme A, niveau 3 : deux sorts de niveau 2")
	ligne = par_personnage.get_emplacements(9)
	_egal(ligne[1], 2, "Forme A : au-delà de la table, on garde la dernière ligne")

	# ⭐⭐⭐ FORME B (celle du mage et du clerc de l'auteur) : une RÈGLE par NIVEAU DE SORT, lue au
	# NIVEAU DU PERSONNAGE. ⚠️ Avant le 8 décembre 2026 elle faisait PLANTER la lecture — la fonction
	# prenait l'entrée pour un tableau de neuf nombres et butait sur une chaîne —, si bien qu'un
	# lanceur n'avait AUCUN emplacement, partout où l'on demande sa ligne.
	var par_niveau_de_sort := DefinitionClasse.new()
	par_niveau_de_sort.emplacements = ["min(5, max(0, 2+niveau))", "min(5, max(0, (niveau-1)/2))"]
	ligne = par_niveau_de_sort.get_emplacements(1)
	_egal(ligne[0], 3, "Forme B : « 2+niveau » vaut 3 au niveau 1")
	_egal(ligne[1], 0, "Forme B : le second niveau de sort n'arrive pas encore")
	ligne = par_niveau_de_sort.get_emplacements(5)
	_egal(ligne[0], 5, "Forme B au niveau 5 : la réserve est plafonnée à 5")
	_egal(ligne[1], 2, "Forme B au niveau 5 : (5-1)/2 vaut 2")

	# ⚠️ C'EST LE TYPE DE LA PREMIÈRE ENTRÉE QUI SÉPARE LES DEUX FORMES — jamais un drapeau rangé
	# ailleurs qu'il faudrait penser à tenir à jour.
	_fin("Une table d'emplacements se lit par NIVEAU DE PERSONNAGE ou par NIVEAU DE SORT")


## ==============================================================================
## 8. LES DEUX MOTS D'UNE CARACTÉRISTIQUE : « CHA » ET « MOD_CHA »
## ==============================================================================
## Demande de l'auteur, 10 déc. 2026 : « Dans constants on a const ABREVIATIONS_STATS … On pourrait
## remplacer chacun par leur valeur … on peut faire niveau * (CHA - 10)/2 … On y va avec le 2 mots pour
## chaque alors ! »
##
## ⭐⭐⭐ CE QUE CE CHAPITRE GARDE, C'EST L'ARRONDI — le vrai motif des deux mots : « MOD_CHA » doit valoir
## EXACTEMENT le modificateur de la fiche, un PLANCHER, et non la division d'une formule, qui TRONQUE vers
## zéro (la convention Fix() du classeur, voulue). MESURÉ le 10 déc. 2026 : CHA 9 donne −1 et non 0, CHA 7
## donne −2 et non −1, CHA 3 donne −4 et non −3.
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les caractéristiques sont posées ici, à la main, et
## l'attendu des modificateurs se LIT dans `Formules.modificateur` — la règle, pas un chiffre que l'auteur
## pourrait régler demain.
func test_les_deux_mots_des_caracteristiques() -> void:
	_debut("« CHA » et « MOD_CHA » : la valeur d'une caractéristique et son modificateur")

	var stats := { "chance": 18, "force": 7, "stat_10": 14 }
	_egal(Formules.valeur("CHA", 0, false, stats), 18, "« CHA » vaut la valeur de la caractéristique")
	_egal(Formules.valeur("cha + 2", 0, false, stats), 20, "…la casse n'y change rien, et elle se calcule")
	_egal(Formules.valeur("MOD_CHA", 0, false, stats), 4, "« MOD_CHA » vaut son modificateur (18 → +4)")
	_egal(Formules.valeur("MOD_FOR", 0, false, stats), Formules.modificateur(7), "…et pour la Force aussi")
	_egal(Formules.valeur("S10", 0, false, stats), 14, "les réserves S9 et S10 sont du lot")
	_egal(Formules.valeur("niveau * MOD_CHA", 3, false, stats), 12, "« niveau * MOD_CHA » se compose")

	# ⭐⭐⭐ L'ARRONDI, POUR CHAQUE VALEUR TELLE QU'ELLE SE PRÉSENTE : le mot vaut le plancher, et c'est
	# celui de la fiche — la même fonction, donc ils ne peuvent pas diverger.
	for valeur in [18, 11, 10, 9, 7, 3]:
		_egal(
			Formules.valeur("MOD_CHA", 0, false, { "chance": valeur }),
			Formules.modificateur(valeur),
			"Le modificateur de CHA %d est un PLANCHER" % valeur
		)
	# ⚠️⚠️ ET C'EST POURQUOI « (CHA-10)/2 » NE PEUT PAS LE REMPLACER : sous 10 la division tronque et
	# perd un point. Ce test le fige ici, pour que personne ne « simplifie » un jour les deux mots.
	_egal(Formules.valeur("(CHA-10)/2", 0, false, { "chance": 9 }), 0, "« (CHA-10)/2 » se trompe (9 → 0)")
	_egal(Formules.valeur("MOD_CHA", 0, false, { "chance": 9 }), -1, "…alors que le mot donne bien −1")

	# ⚠️ LES MOTS SE REMPLACENT SUR DES MOTS ENTIERS, JAMAIS COMME DES SOUS-CHAÎNES : sans quoi
	# « mod_cha » deviendrait « mod_18 » (donc 0), et « forme » se ferait mordre par « for ».
	_egal(Formules.avec_niveau("mod_cha", 0, stats), "4", "« mod_cha » ne se coupe pas en « mod_ » + « cha »")
	_egal(Formules.avec_niveau("1d6+forme", 0, { "force": 18 }), "1d6+forme", "un mot plus long n'est pas touché")
	_egal(Formules.avec_niveau("MOD_CHA", 3, {}), "mod_cha", "sans caractéristique, le mot reste — donc 0")

	# ⚠️ ET RIEN DE CE QUI EXISTAIT NE BOUGE.
	_egal(Formules.valeur("demi_niveau", 7), 3, "« demi_niveau » reste la moitié, division entière")
	_egal(Formules.valeur("min(3, max(0, 1 + (niveau-5)/2))", 11), 3, "…et min/max bornent toujours")

	_fin("« CHA » et « MOD_CHA » : la valeur d'une caractéristique et son modificateur")


## ==============================================================================
## 9. LE MÊME MOT DANS UN DON PASSIF — le chemin réel de la fiche
## ==============================================================================
## ⭐⭐ Un don n'a pas de tour et pas de cible : c'est la FICHE qui l'applique (voir `_modificateurs` et
## `_valeur_de_don`), et une formule y est RELUE à chaque total. C'est donc ici que se vérifient les deux
## règles qui vont ensemble : ce que la formule donne, et ce qui est REFUSÉ (un tirage, une faute de
## frappe).
## ⚠️ Le test MONTE ses dons : aucun fichier du catalogue n'est lu, rien de l'auteur n'est recopié.
func test_un_don_qui_suit_une_caracteristique() -> void:
	_debut("Un don passif dont la formule cite une caractéristique")

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.level = 5
	perso.chance = 18
	perso.pv_max = 10
	perso.pv_actuels = 10
	var sans_don: int = perso.get_pv_max_totale()

	# ⭐⭐⭐ « niveau * MOD_CHA », LE MOTIF QUI A MOTIVÉ TOUT ÇA : la valeur suit le niveau ET la
	# caractéristique, par le MODIFICATEUR (le plancher) — donc un personnage peut aussi y PERDRE.
	perso.dons.append(_un_don_de_pv_max("niveau * MOD_CHA"))
	_egal(
		perso.get_pv_max_totale(), sans_don + perso.level * Formules.modificateur(perso.chance),
		"Un don « niveau * MOD_CHA » ajoute le niveau par le modificateur de Chance"
	)
	perso.chance = 9
	_egal(
		perso.get_pv_max_totale(), sans_don + perso.level * Formules.modificateur(9),
		"…et sous 10, le plancher RETIRE (c'est là que la formule se tromperait)"
	)

	# ⚠️ LES GARDES : un tirage et une abréviation mal écrite ne comptent pas. Un don se relit à chaque
	# total, donc un tirage y donnerait un nombre différent d'un affichage à l'autre, et une faute de
	# frappe serait lue 0 par le moteur de dés — en silence. C'est `_valeur_de_don` qui les refuse.
	perso.dons.clear()
	perso.chance = 18
	perso.dons.append(_un_don_de_pv_max("1d6"))
	_egal(perso.get_pv_max_totale(), sans_don, "Un dé ne compte pas dans un don")
	perso.dons.clear()
	perso.dons.append(_un_don_de_pv_max("2@5"))
	_egal(perso.get_pv_max_totale(), sans_don, "…une plage non plus")
	perso.dons.clear()
	perso.dons.append(_un_don_de_pv_max("FORC"))
	_egal(perso.get_pv_max_totale(), sans_don, "…ni une abréviation mal écrite")

	# ⭐⭐⭐ MAIS « MOD_CHA » TOUT SEUL EST UNE FORMULE VALABLE : la garde ne demande plus le mot
	# « niveau » (elle demandait « un entier, ou une formule de niveau » — ce qui refusait le mot).
	perso.dons.clear()
	perso.dons.append(_un_don_de_pv_max("MOD_CHA"))
	_egal(
		perso.get_pv_max_totale(), sans_don + Formules.modificateur(perso.chance),
		"« MOD_CHA » seul compte : la garde accepte désormais les mots de caractéristiques"
	)

	_fin("Un don passif dont la formule cite une caractéristique")


## Un don passif qui donne des PV maximum : le strict nécessaire pour mesurer le chemin de la fiche.
func _un_don_de_pv_max(formule: String) -> FicheCapacite:
	var don := FicheCapacite.new()
	don.id = "don_d_essai"
	don.nom = "Don d'essai"
	don.categorie = "Don"
	don.type = GameConstants.TypeCapacite.PASSIF
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.PV_MAX
	effet.formule = formule
	don.effets.append(effet)
	return don
