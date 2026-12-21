class_name Croissance
extends Resource

## LA MONTÉE DE NIVEAU, en commun aux deux systèmes : LES CARACTÉRISTIQUES.
##
## Ce que cette base porte, c'est le CONTRAT : un tirage de niveau rend un dictionnaire de gains
## nommés par les clés du moteur (« force », « constitution »…), que la fiche applique à la BASE
## du personnage — une montée ne doit JAMAIS écraser ce qu'un objet ou un don a donné.
##
## ⚠️ LES RÉSERVES (points de vie, réserve magique, SP) NE SONT PAS ICI — dans la BASE, s'entend : une
## `Croissance` nue n'en donne aucune, et c'est délibéré, elles appartiennent à la CLASSE, qui en donne le
## dé — `DefinitionClasse.de_vie`, `de_mp` et `de_sp`, des notations complètes (« 1d8+2 ») qui portent le dé
## ET son bonus. C'est exactement ce que la feuille du classeur écrit dans ses colonnes « HP dice » /
## « HP bonus » : un seul endroit, donc — et une croissance qui redirait les mêmes dés ferait deux maisons
## pour la même chose (voir DefinitionClasse.get_gain_mp, qui lit le dé de la classe).
##
## ⭐⭐⭐ UNE SOUS-CLASSE PEUT CEPENDANT LES DONNER ELLE-MÊME, AU POURCENTAGE (21 déc. 2026, décision de
## l'auteur : « la progression se ferait selon croissanceD100 avec le rajout des HP/MP : pas de croissance
## par jet de DV, mais X % d'avoir +1 HP, Y % d'avoir +2, le reste 0 »). Le contrat ne change pas pour
## autant : une croissance qui n'en parle pas laisse la CLASSE décider, et c'est `donne_la_reserve` qui dit
## laquelle des deux règles s'applique. Voir CroissanceD100.reserves.
##
## Ce que les systèmes ne font pas pareil, c'est bouger les CARACTÉRISTIQUES, et ce sont les
## SOUS-CLASSES qui le disent :
##
##   • CroissanceD100 — les POURCENTAGES du classeur (85 % de +1, 15 % de +2, sinon rien) ;
##   • CroissanceFixe — une augmentation FIXE par niveau (« +1 en Force à chaque niveau ») ;
##   • CroissanceParPoints — des POINTS que le JOUEUR répartit, tous les N niveaux (le d20 moderne).
##
## ⚠️ Une classe qui ne veut AUCUNE croissance laisse son champ `croissance` à `null` : elle ne
## lance alors rien du tout, ses réserves viennent de ses dés et de ses TABLES (DefinitionClasse).
## C'est le d20 « à tables », et c'est ce que faisaient toutes les classes d'avant cette base.
##
## ⚠️ Vocabulaire : le classeur d100 appelle « TP » sa réserve magique, le d20 l'appelle « MP ».
## C'est la MÊME chose, et le champ de la fiche est `mp_max` : seul le NOM AFFICHÉ change, et c'est
## GameConstants.get_nom_reserve_magie() qui le donne. La traduction du classeur (« tp_faces »)
## se fait une seule fois, à la construction de la classe.


## Le tirage d'un NIVEAU ENTIER : les gains de CARACTÉRISTIQUES que cette croissance donne.
##
## La base ne donne RIEN — une `Croissance` nue est inerte, et c'est aux sous-classes de répondre.
## L'appel passe TOUJOURS par ici : la fiche ne connaît ni les sous-classes ni leurs règles.
func tirer_gains(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	return {}


## LES RÉSERVES QUE CETTE CROISSANCE DONNE ELLE-MÊME, au pourcentage — {} quand elle n'en parle pas, et c'est
## alors la CLASSE qui décide, par ses dés (« 1d8+2 »), exactement comme avant (voir CroissanceD100.reserves).
##
## ⚠️⚠️ UN GAIN DE ZÉRO EST UN VRAI RÉSULTAT : « 85 % de +1, 15 % de +2 » laisse le reste du temps RIEN, donc
## « 0 PV ce niveau » est une réponse légitime. C'est pour ça qu'une clé ABSENTE ne vaut pas 0, et que
## l'appelant demande d'abord à `donne_la_reserve` si la croissance parle de cette réserve : sans cette
## question, il ne saurait pas distinguer « rien cette fois » de « je ne m'en occupe pas ».
func tirer_gains_de_reserves(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	return {}


## Cette croissance parle-t-elle de CETTE réserve (« pv », « mp ») ? C'est la question que la montée de niveau
## pose AVANT de lire un gain (voir FicheEntite : les PV et la réserve magique de la montée).
func donne_la_reserve(_cle: String) -> bool:
	return false


## Les POINTS À RÉPARTIR que cette croissance ouvre à ce niveau — 0 le plus souvent, car tout le
## région ne grandit pas de cette façon. Ce n'est pas un gain, c'est un CHOIX : la fiche l'ouvre
## comme un don (voir CroissanceParPoints).
func points_du_niveau(_niveau: int) -> int:
	return 0


## Ce que cette croissance donne, en une phrase. La base n'a rien à dire : les sous-classes
## mettent leurs gains devant.
func get_resume() -> String:
	return ""
