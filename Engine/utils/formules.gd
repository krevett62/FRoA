class_name Formules
extends RefCounted

## Les formules du jeu, et le niveau dedans.
##
## `DiceUtils.get_value` comprend les parenthèses, la multiplication et la division ENTIÈRE (la convention
## du projet, qui reproduit le Fix() du classeur VBA) : une formule comme « 1d6+(niveau-1)/2 » s'écrit telle
## quelle. Une formule de progression qui cite `niveau` se lit par `Formules.valeur(formule, niveau)`.
##
## Trois mots, et rien d'autre (ils remplacent du texte AVANT la lecture des dés) :
##   • `niveau`      — le niveau du personnage qui lit la formule ;
##   • `demi_niveau` — ce même niveau divisé par deux (division entière : 7 → 3).
##
## `niveau` est une affaire de contexte : une formule ne le connaît que si l'appelant le donne, sinon le mot
## reste dans la chaîne et se lit comme un jeton illisible (0). Le remplacement se fait sur une copie en
## MINUSCULES, donc une formule écrite « Niveau » marche aussi.

## Le mot du niveau, et celui de sa moitié.
const MOT_NIVEAU: String = "niveau"
const MOT_DEMI_NIVEAU: String = "demi_niveau"
## Le préfixe du MODIFICATEUR d'une caractéristique : « MOD_CHA » (voir `mots_du_contexte`).
const MOT_MODIFICATEUR: String = "mod_"

## Les deux mots d'une formule qui parle d'emplacements de sorts. Ils ne viennent pas d'une caractéristique du
## personnage mais du CALCUL EN COURS, donc c'est L'APPELANT qui les donne (voir `mots_du_slot`, et
## `valeur`/`avec_niveau`, qui les reçoivent dans leur dictionnaire `mots`) :
##   • `niveau_slot`     — le NIVEAU DU SORT dont on compte les emplacements (1 à 9) ;
##   • `mod_incantation` — le MODIFICATEUR de la caractéristique d'incantation du lanceur.
##
## `niveau` garde son sens d'habitude (le niveau du PERSONNAGE, voir MOT_NIVEAU), ce qui permet d'écrire :
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
const MOT_NIVEAU_DU_SLOT: String = "niveau_slot"
const MOT_MODIFICATEUR_INCANTATION: String = "mod_incantation"


## ==============================================================================
## LE VOCABULAIRE DES CARACTÉRISTIQUES
## ==============================================================================
## Deux mots par caractéristique :
##   • « CHA »     — la VALEUR TOTALE de la caractéristique (« chance »), objets, états et dons compris,
##     comme celle que lit `stat_source` ;
##   • « MOD_CHA » — son MODIFICATEUR, par `modificateur()` ci-dessous, exactement celui de
##     `FicheEntite.get_modificateur` (c'est la même fonction qui le calcule).
##
## « (CHA-10)/2 » ne convient pas : la division d'une formule est TRONQUÉE VERS ZÉRO (Fix() du classeur VBA)
## alors que le modificateur est un PLANCHER — sous 10 la formule se trompe de 1 sur les valeurs impaires, et
## aucun `min`/`max` ne le rattrape.
##
## Les mots se remplacent sur des MOTS ENTIERS (`\b`), jamais comme des sous-chaînes : « cha » ne mord pas
## dans « mod_cha » (« _ » est une lettre pour l'expression régulière). Seules les chaînes de FORMULE passent
## par ici, aucun texte n'est touché. Sans caractéristiques (une progression de CLASSE lue à la création), le
## mot reste dans la formule et le moteur de dés rend 0 plutôt que de deviner une valeur.
##
## Le dictionnaire attendu est celui des caractéristiques du personnage : { "chance": 18, … }, les valeurs
## TOTALES telles que `FicheEntite.get_caracteristiques_pour_formule()` les donne.
static func mots_du_contexte(stats: Dictionary, niveau: int) -> Dictionary:
	var mots: Dictionary = {}
	@warning_ignore("integer_division")
	var moitie := niveau / 2
	mots[MOT_DEMI_NIVEAU] = str(moitie)
	mots[MOT_NIVEAU] = str(niveau)
	for nom in GameConstants.ABREVIATIONS_STATS.keys():
		if not stats.has(nom):
			continue
		var abrege := str(GameConstants.ABREVIATIONS_STATS[nom]).to_lower()
		var value := int(stats[nom])
		mots[abrege] = str(value)
		mots[MOT_MODIFICATEUR + abrege] = str(modificateur(value))
	return mots


## Le modificateur d'une VALEUR de caractéristique : « (valeur − 10)/2, ARRONDI VERS LE BAS ». C'est le point
## unique de cette règle (`FicheEntite.get_modificateur` et le mot « MOD_CHA » l'appellent), donc la fiche
## affichée et une formule ne peuvent pas diverger.
## `floori` et non la division entière de GDScript, qui TRONQUE vers zéro : 9 donne −1, 7 donne −2.
static func modificateur(value: int) -> int:
	return floori((float(value) - 10.0) / 2.0)


## Les mots d'une formule d'emplacements, prêts à passer à `valeur(..., mots)` : le pendant de
## `mots_du_contexte` pour les deux mots ci-dessus. `niveau_du_slot` est le niveau du SORT, jamais celui du
## personnage — c'est le numéro de la LIGNE d'emplacements qu'on compte.
static func mots_du_slot(niveau_du_slot: int, modificateur_incantation: int) -> Dictionary:
	return {
		MOT_NIVEAU_DU_SLOT: str(niveau_du_slot),
		MOT_MODIFICATEUR_INCANTATION: str(modificateur_incantation),
	}


## Les mots du vocabulaire, du PLUS LONG au plus court — l'ordre sert à l'expression régulière, qui doit
## essayer « mod_cha » avant « cha » et « demi_niveau » avant « niveau ».
static func _mots_connus() -> PackedStringArray:
	var mots := PackedStringArray([MOT_DEMI_NIVEAU, MOT_NIVEAU])
	for nom in GameConstants.ABREVIATIONS_STATS.keys():
		var abrege := str(GameConstants.ABREVIATIONS_STATS[nom]).to_lower()
		mots.append(MOT_MODIFICATEUR + abrege)
		mots.append(abrege)
	var tries: Array[String] = []
	for mot in mots:
		tries.append(mot)
	tries.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	return PackedStringArray(tries)


static var _motif: RegEx = null
static var _motif_des_stats: RegEx = null


## L'expression régulière du vocabulaire, composée UNE FOIS (elle est relue à chaque valeur de fiche).
static func _le_motif(celui_des_stats: bool = false) -> RegEx:
	if celui_des_stats and _motif_des_stats != null:
		return _motif_des_stats
	if not celui_des_stats and _motif != null:
		return _motif
	var mots := _mots_connus()
	if celui_des_stats:
		var seulement: Array[String] = []
		for mot in mots:
			if mot != MOT_NIVEAU and mot != MOT_DEMI_NIVEAU:
				seulement.append(mot)
		mots = PackedStringArray(seulement)
	var motif := RegEx.new()
	motif.compile("\\b(" + "|".join(mots) + ")\\b")
	if celui_des_stats:
		_motif_des_stats = motif
	else:
		_motif = motif
	return motif


## Vrai si la formule parle d'une caractéristique : c'est ce qui évite de les lire toutes (les dix, avec leurs
## objets et leurs états) pour une formule qui n'en parle pas, le cas courant étant une formule sans aucun mot.
static func a_un_mot_de_stat(formule: String) -> bool:
	if formule == null or formule.is_empty():
		return false
	return _le_motif(true).search(formule.to_lower()) != null


## Après substitution, reste-t-il un mot que personne ne connaît ? Le moteur de dés rendrait 0 en silence :
## c'est ici qu'une faute de frappe (« FORC » au lieu de « FOR ») se dit.
## « min » et « max » sont des mots LÉGITIMES du moteur de dés : on les retire avant de regarder.
static func contient_des_mots_inconnus(texte: String) -> bool:
	if texte == null:
		return false
	var reste := texte.to_lower().replace("min", "").replace("max", "")
	for i in reste.length():
		if "abcdefghijklmnopqrstuvwxyz".contains(reste[i]):
			return true
	return false


## Vrai si le texte contient un TIRAGE — un dé (« 1d6 », « d20 », « 4d6h3 », « 1d10e ») ou une plage
## (« 2@5 ») : les deux se tirent, donc aucun n'a sa place dans une capacité passive, relue à chaque total
## (voir FicheEntite._valeur_de_don).
##
## On cherche une NOTATION, pas la lettre « d » : « MOD_CHA » contient un « d » (dans « mod »), d'où le motif
## « \d*d\d+ » — un « d » suivi de FACES.
static var _motif_des_tirages: RegEx = null


static func contient_un_tirage(texte: String) -> bool:
	if texte == null or texte.is_empty():
		return false
	if texte.contains("@"):
		return true
	if _motif_des_tirages == null:
		_motif_des_tirages = RegEx.new()
		_motif_des_tirages.compile("\\d*d\\d+")
	return _motif_des_tirages.search(texte) != null


## La formule avec ses mots REMPLACÉS, prête pour `DiceUtils.get_value`. « 1d6+(niveau-1)/2 » au niveau 3
## devient « 1d6+(3-1)/2 ». Une formule vide reste vide (elle ne vaut rien : voir `valeur`).
## `stats` est facultatif : sans lui, seuls `niveau` et `demi_niveau` partent (voir `mots_du_contexte`).
##
## `mots` porte ce qu'un appelant AJOUTE au vocabulaire ({ "niveau_slot": "3" } ou ce que rend `mots_du_slot`) :
## un mot n'existe que si l'appelant le donne. Ils se remplacent APRÈS les mots du contexte, en MOTS ENTIERS
## (« \b »), du plus long au plus court : `niveau_slot` n'est donc jamais mordu par `niveau`.
static func avec_niveau(formule: String, niveau: int, stats: Dictionary = {},
		mots: Dictionary = {}) -> String:
	if formule == null or formule.is_empty():
		return ""
	var resultat := _remplacer(formule.to_lower(), mots_du_contexte(stats, niveau))
	if not mots.is_empty():
		var ajoutes: Dictionary = {}
		for mot in mots.keys():
			ajoutes[str(mot).to_lower()] = str(mots[mot])
		resultat = _remplacer(resultat, ajoutes)
	return resultat


## Les motifs des mots qu'un appelant ajoute, gardés par jeu de mots (la clé est la liste triée) : la lecture
## d'une formule d'emplacements arrive à chaque niveau de sort de chaque personnage affiché, et recompiler
## l'expression régulière à chaque fois coûterait pour rien.
static var _motifs_ajoutes: Dictionary = {}


## Le remplacement des mots d'un dictionnaire, EN MOTS ENTIERS et DE LA FIN VERS LE DÉBUT — l'ordre compte : un
## remplacement de gauche à droite décalerait les positions de toutes les occurrences suivantes.
static func _remplacer(texte: String, mots: Dictionary) -> String:
	if mots.is_empty() or texte.is_empty():
		return texte
	var motif := _le_motif_de(mots)
	var trouves := motif.search_all(texte)
	if trouves.is_empty():
		return texte
	var resultat := texte
	for i in range(trouves.size() - 1, -1, -1):
		var trouve := trouves[i]
		var mot := trouve.get_string(1)
		if not mots.has(mot):
			continue
		resultat = resultat.substr(0, trouve.get_start()) + str(mots[mot]) + resultat.substr(trouve.get_end())
	return resultat


## L'expression régulière d'un jeu de mots donné (les mots les plus longs d'abord), composée une fois par jeu.
static func _le_motif_de(mots: Dictionary) -> RegEx:
	var cles: Array[String] = []
	for mot in mots.keys():
		cles.append(str(mot))
	cles.sort()
	var signature := "|".join(cles)
	if _motifs_ajoutes.has(signature):
		return _motifs_ajoutes[signature] as RegEx
	cles.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var motif := RegEx.new()
	motif.compile("\\b(" + "|".join(cles) + ")\\b")
	_motifs_ajoutes[signature] = motif
	return motif


## Ce que vaut une formule pour ce niveau — le point d'entrée de tout ce qui porte une formule de
## progression. Vide, elle vaut 0 (le cas des fiches qui n'en déclarent pas).
## `maximize` lit la valeur maximale au lieu de lancer les dés (les aperçus).
## `stats` suit la même règle que ci-dessus : sans lui, les mots de caractéristiques ne partent pas.
## `mots` suit la règle d'`avec_niveau` : les mots que l'appelant ajoute.
static func valeur(formule: String, niveau: int = 0, maximize: bool = false,
		stats: Dictionary = {}, mots: Dictionary = {}) -> int:
	if formule == null or formule.strip_edges().is_empty():
		return 0
	return DiceUtils.get_value(avec_niveau(formule, niveau, stats, mots), maximize)


## La valeur d'une progression, qu'elle soit une table ou une formule : c'est le POINT UNIQUE — une classe, un
## objet ou un monstre écrit sa progression d'une façon ou de l'autre, et tout le moteur la lit ici.
##
##   • une TABLE (`Array`) — l'index 0 est le NIVEAU 1, la convention du projet ; le niveau est borné à la
##     table (avant le début comme après la fin, on lit la borne) ;
##   • une FORMULE (`String`) — « 2+niveau/4 », « niveau*2 », lue par `valeur` ci-dessus ;
##   • un NOMBRE — la même valeur à tous les niveaux (un objet, un monstre qui ne progresse pas).
##
## Ce qui n'est ni l'un ni l'autre rend 0 : une donnée abîmée ne doit pas faire planter un écran.
static func valeur_de_progression(progression: Variant, niveau: int, stats: Dictionary = {}) -> int:
	if progression is String:
		return valeur(str(progression), niveau, false, stats)
	if progression is Array:
		var table: Array = progression
		if table.is_empty():
			return 0
		return int(table[clampi(niveau - 1, 0, table.size() - 1)])
	if progression is int or progression is float:
		return int(progression)
	return 0
