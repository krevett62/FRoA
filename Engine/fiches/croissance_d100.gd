class_name CroissanceD100
extends Croissance

## LA MONTÉE DE NIVEAU DU d100 (classeur d'origine, feuille « XP table »).
##
## Là où le d20 lit des tables fixes par niveau (DefinitionClasse), le d100 grandit par
## POURCENTAGES : à chaque niveau et pour chaque caractéristique, il y a une chance de gagner
## +1, une chance de gagner +2, et le reste du temps rien. Les deux colonnes de la feuille ne
## font d'ailleurs pas toujours 100 (85/10 laisse 5 % de ne rien gagner).
##
## Les points de vie et la réserve magique (le « TP » du classeur) se gagnent en lançant un dé
## plus un bonus fixe : « 8d+2 » dans la feuille = 1d8 + 2 par niveau. Ces dés sont ceux de la
## CLASSE (`de_vie`, `de_mp`), et c'est la règle par DÉFAUT : une croissance qui n'écrit rien dans
## `reserves` la laisse vivre. ⭐ CELLE DU MODE STRATÉGIQUE, elle, peut les donner au POURCENTAGE
## (voir `reserves`, plus bas) — même moteur que les caractéristiques, même forme.
##
## Le MOTEUR de tirage est ProgressionD100 (mêmes formules que le VBA : courbe A·n² + B·n + C
## multipliée par le tirage, toutes les courbes à 0/0/1 pour l'instant, donc linéaire). Cette
## ressource ne porte que les DONNÉES d'une classe.

## Par caractéristique : [chances de +1, chances de +2]. Les clés sont les noms du moteur
## ("force", "constitution", "dexterite", "agilite", "intelligence", "mental").
##
## ⭐ FORME : `{ String: Array[int] }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution », « intelligence »…).
##    • VALEUR — un `Array[int]` de DEUX nombres : [chance de +1, chance de +2], en POUR CENT.
##      Le reste (100 moins les deux) est la chance de ne rien gagner : 85 et 10 laissent 5 %.
##    • Exemple : `{ "force": [85, 10], "intelligence": [90, 5] }`
@export var stats: Dictionary = {}


## ⭐⭐⭐ LES RÉSERVES QUE CETTE CROISSANCE DONNE À CHAQUE NIVEAU (21 déc. 2026, décision de l'auteur : « la
## progression se ferait selon croissanceD100 avec le rajout des HP/MP : pas de croissance par jet de DV, mais
## X % d'avoir +1 HP, Y % d'avoir +2, le reste 0 »).
##
## ⭐ MÊME FORME QUE `stats`, ET C'EST VOULU : `{ "pv": [85, 15], "mp": [70, 10] }` = [chances de +1, chances de
## +2], en POUR CENT, le reste ne donnant RIEN.
##
## ⚠️⚠️ LES CLÉS SONT CELLES QUE LE MOTEUR LIT, ET IL N'Y EN A QUE TROIS — ne pas les confondre avec les mots d'une
## feuille de calcul (l'auteur s'est déjà fait avoir une fois, 21 déc. 2026 : « hp » écrit dans `stats`) :
##   • « pv » — les points de vie (`FicheEntite.pv_max`) ;
##   • « mp » — la RÉSERVE MAGIQUE (`mp_max`). ⚠️ Le d100 l'AFFICHE « TP », comme le classeur : c'est la MÊME
##     chose, et la clé s'écrit « mp » (voir GameConstants.get_nom_reserve_magie) ;
##   • « sp » — la seconde réserve, « stamina » (`sp_max`).
## ⚠️ Les CARACTÉRISTIQUES ne vont JAMAIS ici : elles appartiennent à `stats`, juste au-dessus. Une clé inconnue
## (« hp », « vie », « magie ») est simplement ignorée — aucune erreur, mais aucun effet non plus, et c'est le
## genre de silence qui coûte une soirée.
##
## ⭐ Exemple complet : `{ "pv": [85, 15], "mp": [70, 10], "sp": [60, 5] }`.
##
## ⚠️⚠️ VIDE = LA CLASSE DÉCIDE, COMME AVANT : sans rien dans ce champ, les réserves grandissent par les dés de
## la classe (`de_vie`, `de_mp`), mot pour mot ce qui existe aujourd'hui. Aucune classe actuelle ne change.
## ⚠️ C'est aussi la seule entorse assumée à la règle du fichier `Croissance` (« les réserves appartiennent à la
## CLASSE »), et l'auteur l'a décidée en connaissance de cause : sans elle, un mode où les PV grandissent au
## pourcentage n'aurait aucun endroit où le dire.
@export var reserves: Dictionary = {}


## Chances de gain d'une RÉSERVE (« pv », « mp ») : [chances de +1, chances de +2]
func get_chances_de_reserve(cle: String) -> Array:
	var chances: Array = reserves.get(cle, [])
	if chances.size() < 2:
		return [0, 0]
	return [int(chances[0]), int(chances[1])]


## Les RÉSERVES gagnées à ce niveau, ou {} quand cette croissance ne s'en occupe pas — et la CLASSE reprend
## alors la main avec ses dés (voir Croissance.donne_la_reserve, à poser AVANT de lire quoi que ce soit ici).
##
## ⚠️ Même moteur que les caractéristiques (`ProgressionD100.gain_caracteristique`), donc les mêmes formules : le
## pourcentage donne +1, +2, ou rien. ⚠️ Et rien, justement, n'est pas écrit : « 0 PV » ne se distingue pas de
## « pas de gain » dans un dictionnaire, c'est `donne_la_reserve` qui tranche — et c'est la raison d'être des deux
## fonctions.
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


## Tirage d'un NIVEAU ENTIER : les chances de chaque caractéristique, rien d'autre. Le
## dictionnaire rend les gains à appliquer à la BASE du personnage (c'est la règle du moteur :
## une montée ne doit jamais écraser ce qu'un objet ou un don a donné). Les caractéristiques
## absentes du tirage ne sont pas renvoyées — et les réserves ne s'y trouvent jamais : elles
## appartiennent aux dés de la CLASSE (voir Croissance).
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
