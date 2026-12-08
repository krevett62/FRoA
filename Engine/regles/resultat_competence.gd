class_name ResultatCompetence
extends RefCounted

## Résultat NEUTRE d'un test de COMPÉTENCE (perception, désamorçage, crochetage...) : le
## système de règles décide, la présentation s'en sert sans connaître aucune formule — comme
## ResultatAttaque pour les coups et ResultatDefenses pour la mitigation.
##
## Deux usages, une seule structure :
##   - le JET ACTIF (fouille sur demande) : un dé, des modificateurs, une difficulté cible ;
##   - le CHECK PASSIF (en marchant) : `actif = false`, `jet = 0` — pas de dé, c'est le SCORE
##     passif du personnage qui affronte la même difficulté. Un système est libre de le jouer
##     autrement : seul `reussi` compte pour l'appelant.
##
## Le `detail` est la phrase écrite par le SYSTÈME (« d20 14 + SAG +1 +2 = 17 contre 15 »),
## parce que ses libellés lui appartiennent : un d100 y mettra un seuil de pourcentage.

## Vrai si le test est réussi. C'est le SEUL champ dont l'appelant a besoin.
var reussi: bool = false
## Faux si le test n'a pas pu avoir lieu (personne, compétence inconnue) : rien n'a été joué.
var valide: bool = true
## Dé brut (0 pour un check passif : on ne lance rien).
var jet: int = 0
## Apport de la caractéristique liée à la compétence.
var modificateur: int = 0
## Bonus de compétence de la fiche (voir FicheEntite.get_bonus_competence).
var bonus: int = 0
## Ce qui est comparé à la difficulté : le TOTAL du jet en d20, le SEUIL de pourcentage en
## d100. Dans les deux cas, c'est le nombre qui doit « passer ».
var total: int = 0
## La difficulté visée, en points — l'échelle est celle du système (un DD 15 en d20, une
## difficulté 15 en d100).
## ⚠️ Le d100 n'y range PAS son seuil : `total` porte le seuil, et ce champ garde la barre des
## 50 % (ReglesD100.SEUIL_PASSIF_NEUTRE), pour que get_marge() dise « au-dessus ou en dessous de
## l'égalité » — la seule chose qui compte pour un check passif sans dé. Un affichage doit donc
## lire `detail` (écrit par le système) plutôt que ce nombre nu.
var difficulte: int = 0
## La compétence jouée ("perception"...).
var competence: String = ""
## Faux pour un check passif.
var actif: bool = true
## Phrase écrite par le système de règles, prête à montrer au joueur.
var detail: String = ""


## Marge de réussite : positive quand le test passe. En d20, c'est l'écart au DD ; en d100,
## c'est l'écart du seuil à la barre des 50 % (« au-dessus ou en dessous de l'égalité »). Pour
## un système dont la cible est un seuil à ne pas dépasser, c'est `reussi` qui fait foi.
func get_marge() -> int:
	return total - difficulte


func get_verdict() -> String:
	return "réussi" if reussi else "manqué"


## « Perception réussie (17 contre 15) », ou le détail seul si on n'a pas de nom à donner.
func get_texte(nom_competence: String = "") -> String:
	var tete := nom_competence if not nom_competence.is_empty() else competence
	if tete.is_empty():
		return detail
	return "%s %s (%s)" % [tete, get_verdict(), detail]
