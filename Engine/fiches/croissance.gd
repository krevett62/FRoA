class_name Croissance
extends Resource

## La montée de niveau, en commun aux deux systèmes : les CARACTÉRISTIQUES.
##
## Cette base porte le CONTRAT : un tirage de niveau rend un dictionnaire de gains nommés par les clés du
## moteur (« force », « constitution »…), que la fiche applique à la BASE — une montée ne doit JAMAIS
## écraser ce qu'un objet ou un don a donné.
##
## Les RÉSERVES (PV, réserve magique, SP) ne sont pas ici : elles appartiennent à la CLASSE
## (`DefinitionClasse.de_vie`, `de_mp`, `de_sp`, notations complètes comme « 1d8+2 » portant le dé ET son
## bonus), sauf si une sous-classe les donne au pourcentage — `donne_la_reserve` dit laquelle des deux
## règles s'applique (voir CroissanceD100.reserves).
##
## Les sous-classes disent comment bouger les CARACTÉRISTIQUES :
##   • CroissanceD100 — les POURCENTAGES du classeur (85 % de +1, 15 % de +2, sinon rien) ;
##   • CroissanceFixe — une augmentation FIXE par niveau (« +1 en Force à chaque niveau ») ;
##   • CroissanceParPoints — des POINTS que le JOUEUR répartit, tous les N niveaux.
##
## Une classe qui ne veut AUCUNE croissance laisse son champ `croissance` à `null` : ses réserves
## viennent alors de ses dés et de ses TABLES (DefinitionClasse).
##
## Vocabulaire : le classeur d100 dit « TP » pour sa réserve magique, le d20 « MP » — le champ de la fiche
## est `mp_max` et seul le NOM AFFICHÉ change (GameConstants.get_nom_reserve_magie()). La traduction de
## « tp_faces » se fait une fois, à la construction de la classe.


## Le tirage d'un NIVEAU ENTIER : les gains de CARACTÉRISTIQUES que cette croissance donne. La base ne
## donne RIEN — une `Croissance` nue est inerte, aux sous-classes de répondre. L'appel passe toujours par
## ici : la fiche ne connaît ni les sous-classes ni leurs règles.
func tirer_gains(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	return {}


## Les réserves que cette croissance donne elle-même, au pourcentage — {} quand elle n'en parle pas, et
## c'est alors la CLASSE qui décide par ses dés (voir CroissanceD100.reserves).
##
## Un gain de ZÉRO est un vrai résultat : « 85 % de +1, 15 % de +2 » laisse le reste du temps RIEN. Une clé
## ABSENTE ne vaut donc pas 0, et l'appelant demande d'abord à `donne_la_reserve` si la croissance parle de
## cette réserve — sans quoi il ne distinguerait pas « rien cette fois » de « je ne m'en occupe pas ».
func tirer_gains_de_reserves(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	return {}


## Cette croissance parle-t-elle de CETTE réserve (« pv », « mp ») ? Question que la montée de niveau pose
## avant de lire un gain (voir FicheEntite).
func donne_la_reserve(_cle: String) -> bool:
	return false


## Les POINTS À RÉPARTIR que cette croissance ouvre à ce niveau — 0 le plus souvent. Ce n'est pas un gain
## mais un CHOIX : la fiche l'ouvre comme un don (voir CroissanceParPoints).
func points_du_niveau(_niveau: int) -> int:
	return 0


## Ce que cette croissance donne, en une phrase. La base n'a rien à dire : les sous-classes mettent leurs
## gains devant.
func get_resume() -> String:
	return ""
