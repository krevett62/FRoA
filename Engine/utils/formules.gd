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

## Le mot du niveau, et celui de sa moitié. Ce sont les SEULS mots que ces formules reconnaissent.
const MOT_NIVEAU: String = "niveau"
const MOT_DEMI_NIVEAU: String = "demi_niveau"


## La formule avec ses mots REMPLACÉS, prête pour `DiceUtils.get_value`. « 1d6+(niveau-1)/2 » au
## niveau 3 devient « 1d6+(3-1)/2 ». Une formule vide reste vide (elle ne vaut rien : voir `valeur`).
static func avec_niveau(formule: String, niveau: int) -> String:
	if formule == null or formule.is_empty():
		return ""
	# ⚠️ « demi_niveau » D'ABORD : sinon « niveau » le mangerait et il ne resterait qu'un « demi3 ».
	@warning_ignore("integer_division")
	var moitie := niveau / 2
	return formule.to_lower().replace(MOT_DEMI_NIVEAU, str(moitie)).replace(MOT_NIVEAU, str(niveau))


## CE QUE VAUT UNE FORMULE POUR CE NIVEAU — le point d'entrée de tout ce qui porte une formule de
## progression. Vide, elle vaut 0 (c'est le cas de toutes les fiches qui n'en déclarent pas).
## `maximize` lit la valeur maximale au lieu de lancer les dés (c'est ce que font les aperçus).
static func valeur(formule: String, niveau: int = 0, maximize: bool = false) -> int:
	if formule == null or formule.strip_edges().is_empty():
		return 0
	return DiceUtils.get_value(avec_niveau(formule, niveau), maximize)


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
static func valeur_de_progression(progression: Variant, niveau: int) -> int:
	if progression is String:
		return valeur(str(progression), niveau)
	if progression is Array:
		var table: Array = progression
		if table.is_empty():
			return 0
		return int(table[clampi(niveau - 1, 0, table.size() - 1)])
	if progression is int or progression is float:
		return int(progression)
	return 0
