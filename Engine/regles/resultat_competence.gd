class_name ResultatCompetence
extends RefCounted

## Résultat NEUTRE d'un test de COMPÉTENCE (perception, désamorçage, crochetage...) : le système de règles
## décide, la présentation s'en sert sans connaître aucune formule — comme ResultatAttaque pour les coups et
## ResultatDefenses pour la mitigation.
##
## Deux usages, une seule structure :
##   - le JET ACTIF (fouille sur demande) : un dé, des modificateurs, une difficulté cible ;
##   - le CHECK PASSIF (en marchant) : `actif = false` — le MOTEUR lance le test tout seul, du meilleur
##     score du groupe, sans bouton ni action du joueur. Un dé est donc lancé, comme pour l'actif.
##
## Le `detail` est la phrase écrite par le SYSTÈME (« d20 14 + SAG +1 +2 = 17 contre 15 »), parce que ses
## libellés lui appartiennent : un d100 y mettra un seuil de pourcentage.

## Vrai si le test est réussi. C'est le SEUL champ dont l'appelant a besoin.
var reussi: bool = false
## Faux si le test n'a pas pu avoir lieu (personne, compétence inconnue) : rien n'a été joué.
var valide: bool = true
## Dé brut (d20 ou d100) ; 0 quand le test n'a pas été joué.
var jet: int = 0
## Apport de la caractéristique liée à la compétence : son modificateur en d20, sa valeur BRUTE en d100
## (ce système n'a pas de modificateur de caractéristique).
var modificateur: int = 0
## Bonus de compétence de la fiche (voir FicheEntite.get_bonus_competence).
var bonus: int = 0
## Ce qui est comparé à la difficulté : le TOTAL du jet en d20, le SEUIL de pourcentage en d100. Dans les
## deux cas, c'est le nombre qui doit « passer ».
var total: int = 0
## La difficulté visée, en points — l'échelle est celle du système (un DD 15 en d20, une difficulté 15 en
## d100). Le d100 n'y range PAS son seuil : `total` porte le seuil, et ce champ garde la barre neutre des
## 50 % (ReglesD100.SEUIL_PASSIF_NEUTRE). Un affichage doit donc lire `detail` (écrit par le système)
## plutôt que ce nombre nu.
var difficulte: int = 0
## La compétence jouée ("perception"...).
var competence: String = ""
## Faux pour un check passif.
var actif: bool = true
## Phrase écrite par le système de règles, prête à montrer au joueur.
var detail: String = ""
## Vrai quand `ecart` a été calculé par le système (le d100 : `seuil − jet`).
var ecart_connu: bool = false
## Écart signé du jet : positif quand le test passe, négatif sinon — sa valeur absolue est le nombre de
## points qui manquent (ou qui dépassent). Le d20 laisse `get_marge()` le déduire de `total − difficulté`.
var ecart: int = 0


## Marge de réussite signée : positive quand le test passe, négative quand il échoue ; sa valeur absolue
## est l'ÉCART (points manquants). En d20 c'est l'écart au DD (`total − difficulté`) ; en d100 l'écart du
## jet au seuil (`total − jet`, porté par `ecart`). C'est elle que lit `ReglesCombat.a_echoue_de_loin`.
func get_marge() -> int:
	if ecart_connu:
		return ecart
	return total - difficulte


func get_verdict() -> String:
	return Traduction.texte("COMMON_REUSSI_TEXT") if reussi else Traduction.texte("RESULTAT_VERDICT_TEXT_MANQUE")


## « Perception réussie (17 contre 15) », ou le détail seul si on n'a pas de nom à donner.
func get_texte(nom_competence: String = "") -> String:
	var tete := nom_competence if not nom_competence.is_empty() else competence
	if tete.is_empty():
		return detail
	return "%s %s (%s)" % [tete, get_verdict(), detail]
