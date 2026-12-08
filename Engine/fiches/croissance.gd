class_name Croissance
extends Resource

## LA MONTÉE DE NIVEAU, en commun aux deux systèmes : LES CARACTÉRISTIQUES.
##
## Ce que cette base porte, c'est le CONTRAT : un tirage de niveau rend un dictionnaire de gains
## nommés par les clés du moteur (« force », « constitution »…), que la fiche applique à la BASE
## du personnage — une montée ne doit JAMAIS écraser ce qu'un objet ou un don a donné.
##
## ⚠️ LES RÉSERVES (points de vie, réserve magique, SP) NE SONT PAS ICI, et c'est délibéré :
## elles appartiennent à la CLASSE, qui en donne le dé — `DefinitionClasse.de_vie`, `de_mp` et
## `de_sp`, des notations complètes (« 1d8+2 ») qui portent le dé ET son bonus. C'est exactement
## ce que la feuille du classeur écrit dans ses colonnes « HP dice » / « HP bonus » : un seul
## endroit, donc — et une croissance qui redirait les mêmes dés ferait deux maisons pour la même
## chose (voir DefinitionClasse.get_gain_mp, qui lit le dé de la classe).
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


## Les POINTS À RÉPARTIR que cette croissance ouvre à ce niveau — 0 le plus souvent, car tout le
## région ne grandit pas de cette façon. Ce n'est pas un gain, c'est un CHOIX : la fiche l'ouvre
## comme un don (voir CroissanceParPoints).
func points_du_niveau(_niveau: int) -> int:
	return 0


## Ce que cette croissance donne, en une phrase. La base n'a rien à dire : les sous-classes
## mettent leurs gains devant.
func get_resume() -> String:
	return ""
