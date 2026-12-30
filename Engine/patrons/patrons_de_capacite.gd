class_name PatronsDeCapacite
extends RefCounted

## Les capacités codées en dur : le carrefour unique des patrons, une seule porte pour les deux écrans
## (`executer`, `type_d_ordre`).
##
## Contrat du patron, celui du classeur (voir `Engine/patrons/ia_specifiques.gd`) : le patron retourne
## vrai/faux. VRAI = l'exécution spécifique a tout fait et on s'arrête là ; FAUX = le spécifique s'est
## exécuté (ou rien) et le générique s'exécute EN PLUS — pour une capacité, ce que la FICHE déclare : son
## coût, ses résistances, ses jets de touche, ses effets, son état.
##
## Deux portes : `executer(...)` (la capacité se LANCE, le patron joue et dit s'il faut s'arrêter là, porte
## des deux écrans via `ActionsDeCombat.lancer_une_capacite`) et `type_d_ordre(...)` (la capacité s'ORDONNE :
## le couloir enregistre les ordres du joueur et les joue en fin de manche ; une capacité qui doit passer
## par là, comme se cacher, annonce le TYPE D'ORDRE qu'elle produit).
##
## Un patron que le moteur n'écrit pas ne fait rien en silence : les deux portes rendent faux (ou une chaîne
## vide) et c'est le GÉNÉRIQUE qui joue. Là où un écran propose explicitement un patron, il le DIT au
## joueur : un clic qui ne produit rien se lit comme un jeu cassé.
##
## Pour ajouter un patron : une constante ci-dessous, une branche dans `executer` (et dans `type_d_ordre` si
## l'action doit être ORDONNÉE par le couloir), puis les données écrivent le nom. Un OBJET peut donc être
## « scripté » : il porte une capacité à patron, comme n'importe quel sort.

## Se cacher : l'aptitude que le Voleur reçoit au niveau 1. Le comportement vit dans `ActionsDeCombat`
## (`tenter_de_se_cacher`) : les deux écrans lui donnent leurs adversaires — le couloir, les monstres
## vivants ; le plateau, les créatures posées.
const PATRON_CACHETTE: String = "se_cacher"


## ==============================================================================
## 1. LE PATRON JOUE LA CAPACITÉ (le contrat vrai/faux)
## ==============================================================================

## Le patron de la capacité passe en premier. VRAI = il a TOUT fait : la couche partagée s'arrête là et rend
## ce qu'il a écrit. FAUX = il a fait sa part — ou rien —, et le générique continue EN PLUS.
##
## Le patron écrit dans `rapport`, exactement comme le générique : c'est le dictionnaire que
## `lancer_une_capacite` rend à l'écran (`valide`, `raison`, `niveau_slot`, `par_cible`, `phrases`).
##
## Une capacité sans `patron` ne fait que traverser cette porte, et le générique s'exécute comme avant.
static func executer(
	capacite: FicheCapacite,
	lanceur: FicheEntite,
	cibles: Array,
	regles: ReglesCombat,
	rapport: Dictionary
) -> bool:
	if capacite == null or rapport == null:
		return false
	match capacite.patron:
		PATRON_CACHETTE:
			return _se_cacher(lanceur, cibles, regles, rapport)
		_:
			return false


## Se cacher, par la règle partagée : le jet se fait contre les créatures qu'on lui donne — les CIBLES de la
## capacité, que l'écran a choisies. Le plateau comme le couloir appellent la même règle.
##
## Il rend vrai, et c'est tout l'intérêt de son contrat : une cachette n'a aucun effet générique à ajouter (la
## fiche ne déclare ni dégât, ni état, ni jet de touche), et laisser le générique repasser ferait JOUER UN
## SECOND JET à un personnage déjà caché.
##
## La phrase est ici parce que le générique écrit aussi les siennes (voir le module des effets, qui remplit
## `phrases`) : sans elle, un patron qui rend vrai ne dirait rien au joueur.
static func _se_cacher(
	lanceur: FicheEntite, cibles: Array, regles: ReglesCombat, rapport: Dictionary
) -> bool:
	if lanceur == null or regles == null:
		return false
	var adversaires: Array = []
	for cible in cibles:
		if cible != null and cible != lanceur:
			adversaires.append(cible)
	var tentative := ActionsDeCombat.tenter_de_se_cacher(lanceur, adversaires, regles)
	var reussi := ActionsDeCombat.la_cachette_a_reussi(tentative)
	rapport["valide"] = true
	rapport["cachette_reussie"] = reussi
	rapport["phrases"].append(
		Traduction.texte("PATRON_CAPACITE_SE_CACHER_TEXT_GLISSE_OMBRE") % lanceur.nom if reussi else Traduction.texte("PATRON_CAPACITE_SE_CACHER_TEXT_RESTE_DECOUVERT") % lanceur.nom
	)
	return true


## ==============================================================================
## 2. LE PATRON DIT COMMENT LA CAPACITÉ S'ORDONNE (le couloir)
## ==============================================================================

## Quel type d'ordre ce patron produit-il ? Chaîne vide = patron inconnu, ou pas une aptitude.
##
## C'est le PATRON qui décide, pas le nom de la capacité : une aptitude nommée « Se cacher » sans patron reste
## un simple mot dans le menu, et une aptitude nommée autrement AVEC `PATRON_CACHETTE` se cache — les fiches
## peuvent donc être renommées sans casser le moteur.
##
## La porte vérifie aussi la catégorie : la règle « une aptitude est une capacité de catégorie Aptitude »
## (`FicheCapacite.est_une_aptitude`) est repassée ici pour qu'un appelant distrait ne fasse pas jouer un
## patron sur un SORT. Les menus ne listent déjà que des aptitudes (voir ActionsDeCombat.aptitudes_possibles) :
## ceci est la SECONDE serrure, pas la première.
static func type_d_ordre(aptitude: FicheCapacite) -> String:
	if aptitude == null:
		return ""
	if not aptitude.est_une_aptitude():
		return ""
	match aptitude.patron:
		PATRON_CACHETTE:
			return ActionsDeCombat.CACHETTE
		_:
			return ""


## Ce patron-là est-il écrit par le moteur ? (L'écran s'en sert pour refuser franchement, jamais en silence.)
static func est_reconnue(aptitude: FicheCapacite) -> bool:
	return not type_d_ordre(aptitude).is_empty()
