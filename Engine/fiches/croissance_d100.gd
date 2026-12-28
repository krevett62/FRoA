class_name CroissanceD100
extends Croissance

## La montée de niveau du d100 (classeur d'origine, feuille « XP table »).
##
## Là où le d20 lit des tables fixes par niveau (DefinitionClasse), le d100 grandit par POURCENTAGES : à
## chaque niveau et pour chaque caractéristique, une chance de gagner +1, une de gagner +2, et le reste du
## temps rien (85/10 laisse 5 % de ne rien gagner).
##
## Les points de vie et la réserve magique (le « TP » du classeur) se gagnent en lançant un dé plus un bonus
## fixe : « 8d+2 » dans la feuille = 1d8 + 2 par niveau. Ces dés sont ceux de la CLASSE (`de_vie`, `de_mp`) et
## c'est la règle par DÉFAUT : une croissance qui n'écrit rien dans `reserves` la laisse vivre ; celle du
## mode stratégique peut les donner au POURCENTAGE (voir `reserves`).
##
## Le MOTEUR de tirage est ProgressionD100 (courbe A·n² + B·n + C multipliée par le tirage, toutes à 0/0/1,
## donc linéaire). Cette ressource ne porte que les DONNÉES d'une classe.

## Par caractéristique : [chances de +1, chances de +2]. Les clés sont les noms du moteur ("force",
## "constitution", "dexterite", "agilite", "intelligence", "mental").
##
## FORME : `{ String: Array[int] }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution », « intelligence »…).
##    • VALEUR — un `Array[int]` de DEUX nombres : [chance de +1, chance de +2], en POUR CENT. Le reste
##      (100 moins les deux) est la chance de ne rien gagner : 85 et 10 laissent 5 %.
##    • Exemple : `{ "force": [85, 10], "intelligence": [90, 5] }`
@export var stats: Dictionary = {}


## Les réserves que cette croissance donne à chaque niveau.
##
## Même forme que `stats` : `{ "pv": [85, 15], "mp": [70, 10] }` = [chances de +1, chances de +2], en POUR
## CENT, le reste ne donnant rien. Exemple complet : `{ "pv": [85, 15], "mp": [70, 10], "sp": [60, 5] }`.
##
## Les clés sont celles que le moteur lit, et il n'y en a que trois — pas les mots d'une feuille de calcul
## (« hp » écrit dans `stats` est la faute répandue) :
##   • « pv » — les points de vie (`FicheEntite.pv_max`) ;
##   • « mp » — la réserve magique (`mp_max`), affichée « TP » comme dans le classeur : même chose, la clé
##     s'écrit « mp » (voir GameConstants.get_nom_reserve_magie) ;
##   • « sp » — la seconde réserve, « stamina » (`sp_max`).
## Les CARACTÉRISTIQUES ne vont jamais ici : elles appartiennent à `stats`. Une clé inconnue (« hp », « vie »,
## « magie ») est ignorée en silence : aucune erreur, mais aucun effet.
##
## VIDE = la classe décide : les réserves grandissent par les dés de la classe (`de_vie`, `de_mp`), comme sans
## ce champ. C'est la seule entorse assumée à la règle du fichier `Croissance` (« les réserves appartiennent à
## la CLASSE »).
@export var reserves: Dictionary = {}


## Chances de gain d'une RÉSERVE (« pv », « mp ») : [chances de +1, chances de +2]
func get_chances_de_reserve(cle: String) -> Array:
	var chances: Array = reserves.get(cle, [])
	if chances.size() < 2:
		return [0, 0]
	return [int(chances[0]), int(chances[1])]


## Les réserves gagnées à ce niveau, ou {} quand cette croissance ne s'en occupe pas — la CLASSE reprend alors
## la main avec ses dés (voir `Croissance.donne_la_reserve`, à poser AVANT de lire quoi que ce soit ici).
##
## Même moteur que les caractéristiques (`ProgressionD100.gain_caracteristique`) : le pourcentage donne +1, +2,
## ou rien. Un gain de 0 n'est pas écrit : « 0 PV » ne se distingue pas de « pas de gain » dans un
## dictionnaire, c'est `donne_la_reserve` qui tranche.
func tirer_gains_de_reserves(niveau: int, progression: ProgressionD100 = null) -> Dictionary:
	var gains := {}
	if reserves.is_empty():
		return gains
	var pro: ProgressionD100 = progression if progression != null else ProgressionD100.new()
	for cle in reserves:
		var chances := get_chances_de_reserve(str(cle))
		var gain: int = pro.gain_caracteristique(chances[0], chances[1], niveau)
		if gain != 0:
			gains[str(cle)] = gain
	return gains


## Cette croissance donne-t-elle ELLE-MÊME cette réserve (« pv », « mp ») ? Oui dès qu'elle en écrit les
## pourcentages — la montée de niveau laisse alors ses dés de côté, et accepte un gain de ZÉRO.
func donne_la_reserve(cle: String) -> bool:
	return reserves.has(cle)


## Chances de gain d'une caractéristique : [chances de +1, chances de +2]
func get_chances(nom_stat: String) -> Array:
	var chances: Array = stats.get(nom_stat, [])
	if chances.size() < 2:
		return [0, 0]
	return [int(chances[0]), int(chances[1])]


## Tirage d'un niveau entier : les chances de chaque caractéristique, rien d'autre. Le dictionnaire rend les
## gains à appliquer à la BASE du personnage (une montée ne doit jamais écraser ce qu'un objet ou un don a
## donné). Les caractéristiques absentes du tirage ne sont pas renvoyées — et les réserves ne s'y trouvent
## jamais : elles appartiennent aux dés de la CLASSE (voir Croissance).
func tirer_gains(niveau: int, progression: ProgressionD100 = null) -> Dictionary:
	var pro: ProgressionD100 = progression if progression != null else ProgressionD100.new()
	var gains := {}
	for cle in GameConstants.CARACTERISTIQUES:
		if not stats.has(cle):
			continue
		var chances := get_chances(cle)
		var gain: int = pro.gain_caracteristique(chances[0], chances[1], niveau)
		if gain != 0:
			gains[cle] = gain
	return gains


## Résumé lisible, pour la fiche ou un écran de création : "For 85/15 · Con 85/10".
## Les dés de réserves, eux, sont sur la CLASSE : DefinitionClasse.get_resume() les montre.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.CARACTERISTIQUES:
		if not stats.has(cle):
			continue
		var chances := get_chances(cle)
		morceaux.append("%s %d/%d" % [GameConstants.get_abrege_stat(cle), chances[0], chances[1]])
	return " · ".join(morceaux)
