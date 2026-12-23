class_name PatronsDeCapacite
extends RefCounted

## ⭐⭐⭐ LES CAPACITÉS CODÉES EN DUR : LE CARREFOUR (18 déc. 2026). — carrefour unique des patrons, une seule porte
## pour les deux écrans (voir plus bas : `executer`, `type_d_ordre`).
##
## L'auteur, mot pour mot : « Et si on veut créer un sort vraiment spécifique qui n'est pas codable avec les fonctions
## génériques d'effet qu'on a actuellement ? Impossible de passer par un système de patron ? Même principe pour tous
## les systèmes au final, le patron retourne vrai/faux : "vrai" on a terminé l'exécution du sort/capacité/aptitude/IA
## spécifique et on arrête là ; "faux" le spécifique s'est exécuté et en plus on exécute le générique s'il y en a
## (IA classique, effets génériques, etc.) ».
##
## ⚠️⚠️ CE CONTRAT N'EST PAS INVENTÉ ICI : IL EST CELUI DU CLASSEUR, ET LE MOTEUR L'APPLIQUE DÉJÀ POUR LES MONSTRES.
## Voir `Engine/patrons/ia_specifiques.gd`, qui cite la ligne d'ArenaCombat.frm :
##
##     If Len(script) <> 0 Then If Application.Run(script, actor, Target, wksheet) Then GoTo NextActor
##     pow = GetDefaultAI(actor)
##
## …et qui en tire exactement la phrase de l'auteur : « vrai = j'ai joué, le tour est consommé ; faux = je n'ai rien
## fait — ou j'ai fait quelque chose DE PLUS — et l'IA par défaut joue ensuite ». Pour une capacité, le « générique »
## qui suit est ce que la FICHE déclare : son coût, ses résistances, ses jets de touche, ses effets, son état.
##
## ⭐⭐⭐ DEUX QUESTIONS, DEUX PORTES, UN SEUL CARREFOUR :
##   • `executer(...)` — la capacité se LANCE : le patron joue, et dit s'il faut s'arrêter là. C'est la porte des DEUX
##     écrans, puisqu'ils exécutent par la même couche (`ActionsDeCombat.lancer_une_capacite`) ;
##   • `type_d_ordre(...)` — la capacité s'ORDONNE : le couloir ne résout pas les ordres du joueur tout de suite, il
##     les enregistre et les joue en fin de manche. Une capacité qui doit passer par là (se cacher) annonce donc le
##     TYPE D'ORDRE qu'elle produit, et l'écran appelle son propre gestionnaire pour ce type-là.
##
## ⚠️ POURQUOI PAS UN `match` DANS CHAQUE ÉCRAN : une capacité doit se comporter PAREIL des deux côtés. Un `match`
## écrit deux fois finirait par diverger au premier correctif — la leçon de tout ce projet (voir
## IconesDesActionsDeCombat, FondsDeCombat, ActionsDeCombat : trois fichiers nés de la même raison).
##
## ⚠️⚠️ UN PATRON QUE LE MOTEUR N'ÉCRIT PAS NE FAIT RIEN EN SILENCE : les deux portes rendent faux (ou une chaîne
## vide), et c'est le GÉNÉRIQUE qui joue — le cas de tout ce que l'auteur n'a pas encore scripté. Là où un écran
## propose explicitement un patron (le menu des aptitudes), il le DIT au joueur : un clic qui ne produit rien se lit
## comme un jeu cassé (la leçon du 13 déc. 2026).
##
## ⭐ POUR AJOUTER UN PATRON : une constante ci-dessous, une branche dans `executer` (et, si l'action doit être
## ORDONNÉE par le couloir, une branche dans `type_d_ordre`), puis les données écrivent le nom. Rien d'autre — et
## c'est aussi ce qui permet à un OBJET d'être « scripté » : il porte une capacité à patron, comme n'importe quel sort.

## SE CACHER : l'aptitude que le Voleur reçoit au niveau 1. Le comportement, lui, vit dans `ActionsDeCombat`
## (`tenter_de_se_cacher`) : la cachette n'a que faire d'un second jet, et les deux écrans lui donnent leurs
## adversaires — le couloir, les monstres vivants ; le plateau, les créatures posées.
const PATRON_CACHETTE: String = "se_cacher"


## ==============================================================================
## 1. LE PATRON JOUE LA CAPACITÉ (le contrat vrai/faux)
## ==============================================================================

## ⭐⭐⭐ LE PATRON DE LA CAPACITÉ PASSE EN PREMIER. VRAI = il a TOUT fait : la couche partagée s'arrête là et rend ce
## qu'il a écrit. FAUX = il a fait sa part — ou rien —, et le générique continue EN PLUS.
##
## ⚠️ LE PATRON ÉCRIT DANS `rapport`, EXACTEMENT COMME LE GÉNÉRIQUE : c'est le dictionnaire que `lancer_une_capacite`
## rend à l'écran (`valide`, `raison`, `niveau_slot`, `par_cible`, `phrases`). Il n'a donc aucun second vocabulaire à
## apprendre, et l'écran raconte les deux cas de la même façon.
##
## ⚠️ PAS DE PATRON, PAS DE QUESTION : une capacité sans `patron` — tout le catalogue aujourd'hui — ne fait que
## traverser cette porte, et le générique s'exécute exactement comme avant.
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


## SE CACHER, par la règle partagée : le jet se fait contre les créatures qu'on lui donne — les CIBLES de la
## capacité, que l'écran a choisies. La fiche n'a donc rien à déclarer de plus, et le plateau comme le couloir
## appellent la même règle.
##
## ⭐ IL REND VRAI, ET C'EST TOUT L'INTÉRÊT DE SON CONTRAT : une cachette n'a aucun effet générique à ajouter (la
## fiche de l'aptitude ne déclare ni dégât, ni état, ni jet de touche), et laisser le générique repasser ferait
## JOUER UN SECOND JET à un personnage déjà caché.
##
## ⚠️ LA PHRASE EST FACTUELLE, ET ELLE EST ICI PARCE QUE LE GÉNÉRIQUE ÉCRIT AUSSI LES SIENNES (voir le module des
## effets, qui remplit `phrases`) : sans elle, un patron qui rend vrai ne dirait RIEN au joueur — exactement le
## silence que ce projet refuse depuis le 13 déc. 2026.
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
		"%s se glisse dans l'ombre." % lanceur.nom if reussi else "%s reste à découvert." % lanceur.nom
	)
	return true


## ==============================================================================
## 2. LE PATRON DIT COMMENT LA CAPACITÉ S'ORDONNE (le couloir)
## ==============================================================================

## ⭐⭐⭐ QUEL TYPE D'ORDRE CE PATRON PRODUIT-IL ? Chaîne vide = patron inconnu, ou pas une aptitude.
##
## ⚠️⚠️ C'EST LE PATRON QUI DÉCIDE, PAS LE NOM DE LA CAPACITÉ : une aptitude nommée « Se cacher » sans patron reste
## un simple mot dans le menu, et une aptitude nommée autrement AVEC `PATRON_CACHETTE` se cache. C'est ce qui permet
## à l'auteur de renommer ses fiches sans casser le moteur.
##
## ⚠️⚠️ LA PORTE VÉRIFIE AUSSI LA CATÉGORIE (question de l'auteur, 18 déc. 2026 : « est-ce que script_aptitude
## s'exécute aussi pour les autres définitions, notamment sort ? »). ⭐ La règle « une aptitude est une capacité de
## catégorie Aptitude » a UNE implémentation — `FicheCapacite.est_une_aptitude` —, et on la repasse ici pour qu'un
## appelant distrait ne puisse pas faire jouer un patron sur un SORT. Les menus, eux, ne listent déjà que des
## aptitudes (voir ActionsDeCombat.aptitudes_possibles) : ceci est la SECONDE serrure, pas la première.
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
