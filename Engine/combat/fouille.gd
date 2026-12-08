class_name Fouille

## LA FOUILLE : les choses cachées d'une case (pièges, passages secrets) et les deux façons
## de les trouver.
##
##   - le CHECK PASSIF, à chaque pas : il ne donne qu'un INDICE — le groupe sent qu'il y a
##     quelque chose, sans savoir quoi, et rien n'est révélé ;
##   - l'INSPECTION, sur demande (bouton du donjon) : elle RÉVÈLE ce qui est là, sur la case
##     où l'on se tient ET sur celle que l'on regarde (on fouille le mur devant soi, comme il
##     se doit dans un jeu de donjon).
##
## Donnée d'une chose cachée, dans `DonjonEtage.evenements_cases` (un dictionnaire) :
##
##   { "type": "PIEGE", "degats": "1d4", "difficulte": 15, ... }
##   { "type": "PASSAGE_SECRET", "vers": Vector2i(4, 9), "difficulte": 25, ... }
##
##   "difficulte"   : la difficulté CIBLE (le DD en d20, 0 ou absent = en évidence)
##   "indice"       : ce que dit le check passif (texte par défaut sinon)
##   "description"  : ce que dit l'inspection réussie (texte par défaut sinon)
##
## LES COMPÉTENCES viennent de la fiche, qui porte des BONUS (voir
## FicheEntite.get_bonus_competence) : `desamorcage` pour les pièges, `perception` pour les
## passages secrets — c'est ce que déclarent leurs commentaires.
##
## LE JET N'EST PAS ICI : c'est le SYSTÈME DE RÈGLES qui décide comment un bonus affronte une
## difficulté (d20 + modificateur contre un DD, ou un seuil de pourcentage en d100). Voir
## ReglesCombat.resoudre_competence(), ReglesD20 et ReglesD100. Ce module ne connaît donc aucun
## pourcentage ni aucune formule : il sait ce qui se cache, et ce qu'on en raconte.
##
## CONTRAT : comme Voyage et Piege, rien n'est écrit dans GameState — l'écran retient ce qui a
## été révélé (GameState.cases_revelees).

## Types de case qui peuvent se cacher, et la compétence qui les repère.
## « PLACEABLE » est la forme nouvelle d'une chose cachée : un placeable dont `is_hidden` est vrai
## (une porte dérobée, une trappe sous la poussière) — voir `FichePlaceable`.
const COMPETENCE_PAR_TYPE := {
	"PIEGE": "desamorcage",
	"PASSAGE_SECRET": "investigation",
	"PLACEABLE": "investigation",
}

## ⭐ LA COMPÉTENCE QUI TROUVE UN BUTIN CACHÉ (le double fond d'un coffre, la bourse sous l'autel) :
## l'INVESTIGATION, parce que ce n'est pas voir quelque chose de dissimulé — c'est CHERCHER dans ce
## qu'on a sous la main. Voir `chercher_butin_cache` et `FichePlaceable.dd_fouille`.
const COMPETENCE_BUTIN_CACHE := "investigation"


## Vrai si cette case cache quelque chose : un type connu, et une difficulté non nulle.
## Une difficulté à 0 veut dire « en évidence » : on n'a pas besoin de fouiller.
static func est_cache(objet) -> bool:
	return get_type(objet) != "" and get_difficulte(objet) > 0


## Le type cachable de la case, ou "" si la case n'est pas de celles qui se cherchent.
##
## ⚠️ Une case peut être un DICTIONNAIRE (l'ancienne forme) ou porter une RESSOURCE (`FichePiege`,
## `FichePlaceable`) : c'est `CaseDonjon` qui répond pour les deux, et ce module ne fait plus la
## différence. Un placeable VISIBLE ne se cherche pas : seuls ceux qui se cachent se fouillent.
static func get_type(objet) -> String:
	var type := CaseDonjon.get_type(objet)
	if type == "PLACEABLE":
		var placeable := CaseDonjon.get_placeable(objet)
		if placeable == null or not placeable.is_hidden:
			return ""
	return type if COMPETENCE_PAR_TYPE.has(type) else ""


## Vrai si cette case est un passage secret (un mur que la fouille peut ouvrir).
static func est_passage(objet) -> bool:
	return get_type(objet) == "PASSAGE_SECRET"


## La compétence qui repère cette chose.
static func get_competence(objet) -> String:
	var fiche := CaseDonjon.get_piege(objet)
	if fiche != null:
		return fiche.get_competence()
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null and placeable.is_hidden:
		return "perception"
	return str(COMPETENCE_PAR_TYPE.get(get_type(objet), "perception"))


## La difficulté cible de la cache (DD en d20) : elle vient de `CaseDonjon`, qui lit aussi bien une
## ressource (`FichePiege.seuil_detection`) qu'un dictionnaire (`seuil_detection` ou `difficulte`).
static func get_difficulte(objet) -> int:
	return CaseDonjon.get_seuil_detection(objet)


## Le membre du groupe qui a le meilleur SCORE sur la compétence utile : c'est lui qui fouille.
## Le score vient du système (score passif, sans dé), donc « le meilleur » est stable.
static func get_meilleur(membres: Array[FicheEntite], objet, regles: ReglesCombat) -> FicheEntite:
	return get_meilleur_pour(membres, get_competence(objet), regles)


## Le spécialiste de la bande dans une compétence donnée (« qui a le meilleur score passif »).
## Sert aussi HORS fouille : c'est ainsi que Piege et Serrure désignent celui qui s'y colle.
static func get_meilleur_pour(membres: Array[FicheEntite], competence: String, regles: ReglesCombat) -> FicheEntite:
	var meilleur: FicheEntite = null
	var meilleur_score := 0
	for membre in membres:
		if membre == null or not membre.est_vivant():
			continue
		var score := get_score_pour(membre, competence, regles)
		if meilleur == null or score > meilleur_score:
			meilleur = membre
			meilleur_score = score
	return meilleur


## Le SCORE d'un personnage sur une chose cachée : c'est le système de règles qui répond (un
## score passif en d20, un seuil de pourcentage en d100). Les échelles diffèrent d'un système à
## l'autre : seul l'ORDRE compte ici, pour désigner qui fouille.
static func get_score(entite: FicheEntite, objet, regles: ReglesCombat) -> int:
	return get_score_pour(entite, get_competence(objet), regles, get_difficulte(objet))


## Idem, avec une compétence et une difficulté explicites : un appelant qui n'a pas d'objet
## caché (une serrure, par exemple) peut demander le score d'un personnage sur ce qu'il veut.
static func get_score_pour(entite: FicheEntite, competence: String, regles: ReglesCombat, difficulte: int = 0) -> int:
	if entite == null or regles == null:
		return 0
	var verdict := regles.resoudre_competence(entite, competence, difficulte, true)
	return verdict.total if verdict.valide else 0


## L'INSPECTION : le test actif, celui du bouton. Renvoie un dictionnaire :
##   trouve   : bool                 — vrai si la chose est repérée
##   resultat : ResultatCompetence   — le jet joué (détail compris), null si rien n'a été joué
##   qui      : FicheEntite          — qui a fouillé
##   phrases  : Array[String]        — ce qu'on raconte au joueur
static func inspecter(objet, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var resultat := {
		"trouve": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if objet.is_empty() or membres.is_empty() or regles == null:
		return resultat

	var qui := get_meilleur(membres, objet, regles)
	if qui == null:
		return resultat

	var verdict := regles.resoudre_competence(qui, get_competence(objet), get_difficulte(objet))
	resultat["resultat"] = verdict
	resultat["qui"] = qui
	if not verdict.valide or not verdict.reussi:
		return resultat

	resultat["trouve"] = true
	(resultat["phrases"] as Array[String]).append(get_description(objet))
	return resultat


## Le CHECK PASSIF : un indice, ou "". Rien n'est révélé, rien n'est désarmé — le groupe sait
## seulement qu'il y a quelque chose. C'est voulu : l'indice donne envie de fouiller, il ne
## remplace pas la fouille.
static func indice(objet, membres: Array[FicheEntite], regles: ReglesCombat) -> String:
	if objet.is_empty() or membres.is_empty() or regles == null:
		return ""
	var qui := get_meilleur(membres, objet, regles)
	if qui == null:
		return ""
	var verdict := regles.resoudre_competence(qui, get_competence(objet), get_difficulte(objet), true)
	if not verdict.valide or not verdict.reussi:
		return ""
	return "%s : %s" % [qui.nom, get_indice_texte(objet)]


## Ce que le groupe remarque sans rien révéler (le texte de la donnée, sinon un défaut par type).
static func get_indice_texte(objet) -> String:
	var texte := str(CaseDonjon.get_champ(objet, "indice", ""))
	if not texte.is_empty():
		return texte
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null and not placeable.indice.strip_edges().is_empty():
		return placeable.indice
	match get_type(objet):
		"PIEGE":
			return "quelque chose cloche ici : les dalles ne sonnent pas toutes pareil..."
		"PASSAGE_SECRET":
			return "un souffle d'air vient de la pierre, comme si elle n'était pas si pleine..."
	return "quelque chose échappe au regard par ici..."


## Ce que l'inspection apprend quand elle réussit (le texte de la donnée, sinon un défaut).
static func get_description(objet) -> String:
	var texte := str(CaseDonjon.get_champ(objet, "description", ""))
	if not texte.is_empty():
		return texte
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null and not placeable.description_cachee.strip_edges().is_empty():
		return placeable.description_cachee
	match get_type(objet):
		"PIEGE":
			return "Une dalle piégée ! Des rigoles sombres courent dans la pierre : mieux vaut ne pas marcher dessus."
		"PASSAGE_SECRET":
			return "Sous la poussière, une fissure court le long de la pierre : c'est un passage secret."
	return "Vous découvrez quelque chose de caché."


## Ce que la carte doit montrer pour une case révélée : une couleur par type, ou null si la
## case ne dit rien de particulier. Sert à la mini-carte du donjon.
static func get_couleur_carte(objet) -> Variant:
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null and placeable.couleur_carte.a > 0.0:
		return placeable.couleur_carte
	match get_type(objet):
		"PIEGE":
			return Color.ORANGE_RED
		"PASSAGE_SECRET":
			return Color.SPRING_GREEN
	return null


## ==============================================================================
## LE BUTIN CACHÉ D'UN PLACEABLE (le double fond qu'une FOUILLE peut encore trouver)
## ==============================================================================
## ⚠️ C'EST UNE AUTRE RECHERCHE que l'inspection ci-dessus, et les deux ne se confondent pas :
##   • une chose CACHÉE (un piège, une porte dérobée) est un secret de la CASE : on la repère, et
##     elle reste repérée (voir `inspecter`) ;
##   • un BUTIN CACHÉ ne se voit pas, il se CHERCHE dans un objet qu'on a déjà sous la main : le
##     double fond d'un coffre ouvert. Il a son propre seuil (`FichePlaceable.dd_fouille`) et sa
##     propre compétence (l'investigation), et l'écran le retient à part.
##
## CONTRAT : comme le reste du module, rien n'est écrit ici — l'écran note ce qu'il a trouvé.

## Cherche le butin caché d'un placeable. Renvoie la même forme que `inspecter()` :
##   trouve   : bool                 — vrai si la cache a été trouvée
##   resultat : ResultatCompetence   — le jet joué, null si rien n'a été joué
##   qui      : FicheEntite          — qui a cherché
##   phrases  : Array[String]        — ce qu'on raconte au joueur
static func chercher_butin_cache(objet, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var resultat := {
		"trouve": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable == null or not placeable.a_un_butin_cache():
		return resultat
	if membres.is_empty() or regles == null:
		return resultat

	var qui := get_meilleur_pour(membres, COMPETENCE_BUTIN_CACHE, regles)
	if qui == null:
		return resultat
	var verdict := regles.resoudre_competence(qui, COMPETENCE_BUTIN_CACHE, placeable.dd_fouille)
	resultat["resultat"] = verdict
	resultat["qui"] = qui
	if not verdict.valide or not verdict.reussi:
		return resultat

	resultat["trouve"] = true
	(resultat["phrases"] as Array[String]).append(
		"%s découvre une cache dans %s !" % [qui.nom, placeable.nom if not placeable.nom.is_empty() else "l'objet"])
	return resultat
