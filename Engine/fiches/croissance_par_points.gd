class_name CroissanceParPoints
extends Croissance

## LA MONTÉE DE NIVEAU PAR POINTS À RÉPARTIR : la troisième façon de grandir, et la seule qui
## laisse le JOUEUR décider — c'est la « caractéristique augmentée » des jeux à paliers.
##
## Là où CroissanceD100 jette les dés (les pourcentages du classeur) et où CroissanceFixe donne
## toujours la même chose, celle-ci n'écrit RIEN à la montée : elle ouvre un CHOIX. Tous les
## `tous_les` niveaux, le personnage reçoit `points` points, qu'il répartit où il veut, un point par
## clic (voir FicheEntite.choisir_caracteristique). La fiche l'annonce comme les dons et les sorts :
## « À répartir : 2 points de caractéristique ».
##
## ⚠️ `tirer_gains()` ne rend rien, et c'est VOULU : un point de caractéristique n'est pas un gain
## de niveau, c'est une DÉCISION du joueur, et elle attend son tour. Le seul endroit qui ouvre le
## choix est FicheEntite._ouvrir_les_choix — celui des dons, des sorts et des points, un seul
## mécanisme.
##
## Le palier tombe sur le NIVEAU ATTEINT : « tous les 4 niveaux » donne quelque chose aux niveaux 4,
## 8, 12… et jamais au niveau 1, puisqu'on ne grandit qu'en MONTANT.
##
## ⚠️ Comme toute croissance, celle-ci ne touche QUE les caractéristiques : les réserves (PV, MP,
## SP) appartiennent à la CLASSE, qui en donne le dé (voir Croissance).

## Combien de points le joueur répartit quand le palier tombe.
## 2 est la valeur du d20 moderne (niveaux 4, 8, 12… deux points à placer).
@export var points: int = 2
## Tous les combien de niveaux le palier tombe : 4 = niveaux 4, 8, 12… 1 = à chaque niveau.
## 0 = jamais, l'équivalent d'une classe sans croissance.
@export var tous_les: int = 4


## Les points que CE niveau ouvre : 0 quand ce n'est pas un palier. C'est la SEULE question que la
## montée pose à une croissance de ce genre (voir DefinitionClasse.get_points_de_caracteristiques).
func points_du_niveau(niveau: int) -> int:
	if points <= 0 or tous_les <= 0 or niveau <= 0:
		return 0
	return points if niveau % tous_les == 0 else 0


## Rien à tirer : les points ne sont pas un gain de niveau, c'est le joueur qui les place.
func tirer_gains(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	return {}


## « 2 points à répartir tous les 4 niveaux », pour la fiche ou la définition de classe.
func get_resume() -> String:
	if points <= 0 or tous_les <= 0:
		return ""
	if tous_les == 1:
		return "%d point%s à répartir à chaque niveau" % [points, "s" if points > 1 else ""]
	return "%d point%s à répartir tous les %d niveaux" % [
		points, "s" if points > 1 else "", tous_les,
	]
