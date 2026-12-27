class_name Formules
extends RefCounted

## LES FORMULES DU JEU, ET LE NIVEAU DEDANS
##
## ⭐⭐⭐ POURQUOI CE FICHIER EXISTE (question de l'auteur, 8 déc. 2026 : « Est-ce que écrire
## 1d6+(niveau-1)/2 est également traduit ? Est-ce que cette formule est utilisable ailleurs dans
## d'autres progressions ? Je ne savais pas que taper "niveau" était lu par le moteur quelque part ») :
##
##  • `niveau` N'ÉTAIT LU PAR AUCUN MOTEUR. Le seul endroit qui le comprenait était un helper privé de
##    trois lignes (`Discretion._valeur_de_formule`), pour le seul champ `attaque_sournoise` — un
##    document nulle part, une capacité nulle part. Aujourd'hui c'est ici, et c'est PARTAGÉ : une
##    formule de progression qui cite `niveau` se lit avec `Formules.valeur(formule, niveau)`.
##
##  • `DiceUtils.get_value` NE CONNAISSAIT QUE « + » ET « - » : elle coupe la chaîne sur `+` puis sur
##    `-`, et tout le reste était avalé comme un nombre. Mesuré : « 1d6+niveau/2 » rendait 103, et
##    « 1d6+(niveau-1)/2 » rendait −4. Depuis le 8 déc. 2026, `get_value` comprend AUSSI les parenthèses,
##    la multiplication et la division (division ENTIÈRE, la convention du projet — elle reproduit le
##    Fix() du classeur VBA) : la formule de l'auteur s'écrit donc telle quelle, sans rien réapprendre.
##
## TROIS MOTS, ET RIEN D'AUTRE (ils remplacent du texte AVANT la lecture des dés) :
##   • `niveau`      — le niveau du personnage qui lit la formule ;
##   • `demi_niveau` — ce même niveau divisé par deux (division entière : 7 → 3).
##
## ⚠️ `niveau` EST UNE AFFAIRE DE CONTEXTE : une formule ne le connaît que si l'appelant le donne. Toute
## fonction qui lit une formule « de niveau » doit donc passer par ici et recevoir le niveau — sinon le
## mot reste dans la chaîne et se lit comme un jeton illisible (0).
## ⚠️ Le remplacement se fait sur une copie en MINUSCULES (le moteur lit déjà tout en minuscules) : une
## formule écrite « Niveau » marche donc aussi.

## Le mot du niveau, et celui de sa moitié.
const MOT_NIVEAU: String = "niveau"
const MOT_DEMI_NIVEAU: String = "demi_niveau"
## Le préfixe du MODIFICATEUR d'une caractéristique : « MOD_CHA » (voir `mots_du_contexte`).
const MOT_MODIFICATEUR: String = "mod_"

## ⭐⭐⭐⭐⭐ LES DEUX MOTS D'UNE FORMULE QUI PARLE D'EMPLACEMENTS DE SORTS (7 janv. 2027, demande de l'auteur : « il faut
## changer le type de variable … car j'aimerais pouvoir personnaliser la formule »).
##
## Ils ne viennent pas d'une caractéristique du personnage mais du CALCUL EN COURS, donc c'est L'APPELANT qui les donne
## (voir `mots_du_slot`, et `valeur`/`avec_niveau`, qui les reçoivent dans leur dictionnaire `mots`) :
##   • `niveau_slot`       — le NIVEAU DU SORT dont on compte les emplacements (1 à 9) ;
##   • `mod_incantation`   — le MODIFICATEUR de la caractéristique d'incantation du lanceur.
##
## ⚠️ `niveau` GARDE SON SENS D'HABITUDE (le niveau du PERSONNAGE, voir MOT_NIVEAU) : la formule de l'auteur cite donc
## trois mots différents, et chacun dit lequel est lequel. C'est ce qui permet d'écrire sa règle telle quelle :
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
const MOT_NIVEAU_DU_SLOT: String = "niveau_slot"
const MOT_MODIFICATEUR_INCANTATION: String = "mod_incantation"


## ==============================================================================
## LE VOCABULAIRE DES CARACTÉRISTIQUES (demande de l'auteur, 10 déc. 2026)
## ==============================================================================
## L'auteur : « Dans constants on a const ABREVIATIONS_STATS … On pourrait remplacer chacun par leur
## valeur … on peut faire niveau * (CHA - 10)/2 … On y va avec le 2 mots pour chaque alors ! »
##
## DEUX MOTS PAR CARACTÉRISTIQUE, ET C'EST L'ARRONDI QUI L'EXIGE :
##   • « CHA »     — la VALEUR TOTALE de la caractéristique (« chance ») : celle que la fiche affiche,
##     objets, états et dons compris. C'est la même que lit `stat_source`, et c'est voulu : le même mot
##     ne peut pas dire deux nombres différents d'un écran à l'autre ;
##   • « MOD_CHA » — son MODIFICATEUR, par `modificateur()` ci-dessous : EXACTEMENT celui de
##     `FicheEntite.get_modificateur`, parce que c'est la même fonction qui le calcule.
##
## ⚠️⚠️ POURQUOI PAS SEULEMENT « (CHA-10)/2 » : la division d'une formule est TRONQUÉE VERS ZÉRO (la
## convention Fix() du classeur VBA, voulue et reproduite exprès) alors que le modificateur est un
## PLANCHER. MESURÉ (10 déc. 2026), la formule contre le vrai modificateur :
##      CHA 18 → 4 contre 4 ✓        CHA  9 → 0 contre −1 ✗
##      CHA 11 → 0 contre 0 ✓        CHA  7 → −1 contre −2 ✗
##      CHA 10 → 0 contre 0 ✓        CHA  3 → −3 contre −4 ✗
## Au-dessus de 10 les deux tombent d'accord ; en dessous, la formule se trompe de 1 sur les valeurs
## impaires — et aucun `min`/`max` ne rattrape ça. « MOD_CHA » n'a pas ce défaut : il vaut le plancher.
##
## ⚠️ LES MOTS SE REMPLACENT SUR DES MOTS ENTIERS (`\b`), JAMAIS COMME DES SOUS-CHAÎNES : « for » ne
## mord donc pas dans « forme », ni « cha » dans « mod_cha » (pour une expression régulière, « _ » est
## une lettre : « cha » n'y commence pas un mot). Les deux mots d'une même caractéristique cohabitent
## ainsi sans ordre d'appel — comme `demi_niveau` et `niveau`, que le même passage règle enfin.
## ⚠️ RIEN N'EST TOUCHÉ DANS LES TEXTES : seules les chaînes de FORMULE passent par ici. Mesuré sur les
## 3035 `.tres` du projet : les descriptions disent « a body armor made for androids » et « DC 12 Con
## saving throw » sans que rien ne s'y substitue, et AUCUNE formule n'y portait une de ces abréviations
## comme mot entier — il n'y avait donc rien à renommer.
## ⚠️⚠️ SANS CARACTÉRISTIQUES — un appelant qui n'a pas de personnage, comme une progression de CLASSE
## lue à la création — LE MOT RESTE dans la formule : le moteur de dés, qui ne connaît que « d », « e »,
## « h », « l », « @ » et « min »/« max », rend alors 0 au lieu de deviner une valeur qui n'existe pas.
##
## Le dictionnaire attendu est celui des caractéristiques du personnage : { "chance": 18, … } — les
## valeurs TOTALES, telles que `FicheEntite.get_caracteristiques_pour_formule()` les donne.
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


## Le modificateur d'une VALEUR de caractéristique — « (valeur − 10)/2, ARRONDI VERS LE BAS ». C'est LE
## point unique de cette règle : `FicheEntite.get_modificateur` l'appelle, et le mot « MOD_CHA » l'appelle
## aussi, donc ce que la fiche affiche et ce qu'une formule calcule ne peuvent pas diverger.
## ⚠️ `floori` et non la division entière de GDScript, qui TRONQUE vers zéro : 9 donne −1 (et non 0), 7
## donne −2 (et non −1). C'est toute la raison d'être de `MOT_MODIFICATEUR`.
static func modificateur(value: int) -> int:
	return floori((float(value) - 10.0) / 2.0)


## ⭐⭐⭐ LES MOTS D'UNE FORMULE D'EMPLACEMENTS, prêts à passer à `valeur(..., mots)` : le pendant exact de
## `mots_du_contexte` pour les deux mots ci-dessus. ⚠️ `niveau_du_slot` est le niveau du SORT, jamais celui du
## personnage — c'est le NUMÉRO DE LA LIGNE d'emplacements qu'on compte.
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


## ⭐ VRAI SI LA FORMULE PARLE D'UNE CARACTÉRISTIQUE — c'est ce qui évite de les lire toutes (les dix,
## avec leurs objets et leurs états) pour une formule qui n'en parle pas : le cas courant est une formule
## sans aucun mot, et il ne doit rien coûter.
static func a_un_mot_de_stat(formule: String) -> bool:
	if formule == null or formule.is_empty():
		return false
	return _le_motif(true).search(formule.to_lower()) != null


## ⭐ APRÈS SUBSTITUTION, RESTE-T-IL UN MOT QUE PERSONNE NE CONNAÎT ? Le moteur de dés ne sait lire ni
## une lettre ni un mot : il rendrait 0 en silence. C'est donc ici qu'une faute de frappe se dit
## (« FORC » au lieu de « FOR ») au lieu de se transformer en bonus nul sans explication.
## ⚠️ « min » et « max » sont des mots LÉGITIMES du moteur de dés : on les retire avant de regarder.
static func contient_des_mots_inconnus(texte: String) -> bool:
	if texte == null:
		return false
	var reste := texte.to_lower().replace("min", "").replace("max", "")
	for i in reste.length():
		if "abcdefghijklmnopqrstuvwxyz".contains(reste[i]):
			return true
	return false


## ⭐ VRAI SI LE TEXTE CONTIENT UN TIRAGE — un dé (« 1d6 », « d20 », « 4d6h3 », « 1d10e ») ou une plage
## (« 2@5 ») : les deux se TIRENT, et une capacité passive se relit à chaque total, donc aucun des deux n'y
## a sa place (voir FicheEntite._valeur_de_don, qui refuse l'un comme l'autre).
##
## ⚠️⚠️ ON CHERCHE UNE NOTATION, PAS LA LETTRE « d » — et ce n'est pas une coquetterie : MESURÉ le
## 10 déc. 2026, « MOD_CHA » contient un « d » (dans « mod ») et l'ancien contrôle `"d" in texte` le
## refusait comme un dé, avec un avertissement à chaque lecture d'une caractéristique. Une notation de dés
## est toujours un « d » suivi de FACES (« 1d6 », « d20 », « 4d6h3 ») : c'est cela qu'on regarde.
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


## La formule avec ses mots REMPLACÉS, prête pour `DiceUtils.get_value`. « 1d6+(niveau-1)/2 » au
## niveau 3 devient « 1d6+(3-1)/2 ». Une formule vide reste vide (elle ne vaut rien : voir `valeur`).
## `stats` est facultatif : sans lui, seuls `niveau` et `demi_niveau` partent (voir `mots_du_contexte`).
##
## ⭐⭐⭐⭐⭐ ET `mots` PORTE CE QU'UN APPELANT AJOUTE AU VOCABULAIRE (7 janv. 2027) : { "niveau_slot": "3" } ou ce que
## rend `mots_du_slot`. C'est ce qui permet à une formule d'emplacements de parler du niveau du SORT et du modificateur
## d'incantation sans que ces deux mots aient un sens pour le reste du jeu — un mot n'existe que si l'appelant le donne.
## ⚠️ ILS SE REMPLACENT APRÈS les mots du contexte, en MOTS ENTIERS (« \b »), du plus long au plus court : `niveau_slot`
## n'est donc jamais mordu par `niveau` (dans une expression régulière, « _ » est une lettre).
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


## ⭐⭐⭐ LES MOTIFS DES MOTS QU'UN APPELANT AJOUTE, gardés par jeu de mots : la lecture d'une formule d'emplacements
## arrive à chaque niveau de sort de chaque personnage affiché, et recompiler l'expression régulière à chaque fois
## coûterait pour rien. La clé est la liste des mots, triée.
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


## CE QUE VAUT UNE FORMULE POUR CE NIVEAU — le point d'entrée de tout ce qui porte une formule de
## progression. Vide, elle vaut 0 (c'est le cas de toutes les fiches qui n'en déclarent pas).
## `maximize` lit la valeur maximale au lieu de lancer les dés (c'est ce que font les aperçus).
## `stats` suit la même règle que ci-dessus : sans lui, les mots de caractéristiques ne partent pas.
## `mots` suit la règle d'`avec_niveau` : les mots que l'appelant ajoute.
static func valeur(formule: String, niveau: int = 0, maximize: bool = false,
		stats: Dictionary = {}, mots: Dictionary = {}) -> int:
	if formule == null or formule.strip_edges().is_empty():
		return 0
	return DiceUtils.get_value(avec_niveau(formule, niveau, stats, mots), maximize)


## ⭐⭐⭐ LA VALEUR D'UNE PROGRESSION — QU'ELLE SOIT UNE TABLE OU UNE FORMULE (demande de l'auteur,
## 8 déc. 2026 : « la plupart sont des array[int] … à remplacer du coup par des String et valeur(f,niveau)
## en lecture de table »). C'EST LE POINT UNIQUE : une classe, un objet ou un monstre écrit sa
## progression d'une façon ou de l'autre, et tout le moteur la lit ici.
##
##   • une TABLE (`Array`) — l'index 0 est le NIVEAU 1, la convention de tout le projet ; le niveau est
##     borné à la table (avant le début comme après la fin, on lit la borne) ;
##   • une FORMULE (`String`) — « 2+niveau/4 », « niveau*2 », lue par `valeur` ci-dessus, où `niveau`
##     est remplacé par le niveau demandé ;
##   • un NOMBRE — la même valeur à tous les niveaux (un objet, un monstre qui ne progresse pas).
##
## ⚠️ CE QUI N'EST NI L'UN NI L'AUTRE rend 0 : une donnée abîmée ne doit pas faire planter un écran.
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
