class_name Fouille

## La fouille : les choses cachées d'une case (pièges, passages secrets, placeables `is_hidden`) et les
## deux façons de les trouver.
##
##   - le CHECK PASSIF, à chaque pas : le MOTEUR le joue tout seul, sans bouton, sur le meilleur perceveur
##     du groupe — en d20 1d20 + compétence contre le `seuil_passif` de la chose (10 par défaut sur une
##     fiche), en d100 1d100 ≤ cible_d100 + BONUS_PASSIF + compétence − difficulté_d100. Il ne donne qu'un
##     INDICE : le groupe sent qu'il y a quelque chose, et rien n'est révélé ;
##   - l'INSPECTION, sur demande : l'INVESTIGATION contre la difficulté de détection — elle RÉVÈLE ce qui
##     est là, sur la case où l'on se tient ET sur celle que l'on regarde.
##
## Données d'une chose cachée, dans `DonjonEtage.evenements_cases` :
##   { "type": "PIEGE", "degats": "1d4", "difficulte": 15, ... }
##   { "type": "PASSAGE_SECRET", "vers": Vector2i(4, 9), "difficulte": 25, ... }
##   "difficulte"   : la difficulté CIBLE (le DD en d20, 0 ou absent = en évidence)
##   "cible_d100"   : (d100) la chance de base en % du test (défaut 60 — voir CaseDonjon.get_cible_d100)
##   "difficulte_d100" : (d100) ce qui la réduit (défaut 0)
##   "seuil_passif" : la difficulté du check passif (absente = celle de la détection)
##   "indice"       : ce que dit le check passif (texte par défaut sinon)
##   "description"  : ce que dit l'inspection réussie (texte par défaut sinon)
##
## Les FICHES (`FichePiege`, `FichePlaceable`) portent les mêmes champs, et le piège se DÉSAMORCE avec
## « crochetage / désamorçage » (voir `Piege.desamorcer`), pas avec l'investigation qui le repère.
##
## Les COMPÉTENCES viennent de la fiche, qui porte des BONUS (voir FicheEntite.get_bonus_competence).
## Le JET n'est pas ici : c'est le SYSTÈME DE RÈGLES qui décide comment un bonus affronte une difficulté
## (voir ReglesCombat.resoudre_competence(), ReglesD20 et ReglesD100).
##
## CONTRAT : comme Voyage et Piege, rien n'est écrit dans GameState — l'écran retient ce qui a été révélé
## (GameState.cases_revelees pour une chose cachée, GameState.pieges_reveles pour un piège repéré).

## Types de case qui peuvent se cacher, et la compétence qui les repère en fouille ACTIVE.
## « PLACEABLE » : un placeable dont `is_hidden` est vrai (une porte dérobée, une trappe sous la
## poussière) — voir `FichePlaceable`.
## L'INVESTIGATION pour tous : un piège se repère en CHERCHANT (le désamorçage, lui, est le geste qui
## suit, voir `Piege.desamorcer`).
const COMPETENCE_PAR_TYPE := {
	"PIEGE": "investigation",
	"PASSAGE_SECRET": "investigation",
	"PLACEABLE": "investigation",
}

## La compétence du CHECK PASSIF, à chaque pas : la PERCEPTION, qui ne donne qu'un INDICE (voir `indice`).
const COMPETENCE_PASSIVE := "perception"

## Le seuil passif par défaut d'une donnée en DICTIONNAIRE qui n'écrit pas `seuil_passif` (les fiches ont leur
## champ, défaut 10). Sans lui, un dictionnaire garde sa difficulté de détection comme seuil passif.
const SEUIL_PASSIF_DEFAUT: int = 10

## La compétence qui trouve un BUTIN CACHÉ (le double fond d'un coffre, la bourse sous l'autel) :
## l'INVESTIGATION, parce qu'il s'agit de CHERCHER dans ce qu'on a sous la main. Voir
## `chercher_butin_cache` et `FichePlaceable.dd_fouille`.
const COMPETENCE_BUTIN_CACHE := "investigation"


## Vrai si cette case cache quelque chose : un type connu et une difficulté non nulle (une difficulté à 0
## veut dire « en évidence »).
static func est_cache(objet) -> bool:
	return get_type(objet) != "" and get_difficulte(objet) > 0


## Le type cachable de la case, ou "" si la case n'est pas de celles qui se cherchent.
##
## Une case peut être un DICTIONNAIRE (l'ancienne forme) ou porter une RESSOURCE (`FichePiege`,
## `FichePlaceable`) : `CaseDonjon` répond pour les deux. Un placeable VISIBLE ne se cherche pas.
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


## La compétence qui repère cette chose en fouille ACTIVE (l'INVESTIGATION), lue à la table du jeu.
static func get_competence(objet) -> String:
	return str(COMPETENCE_PAR_TYPE.get(get_type(objet), COMPETENCE_PASSIVE))


## La difficulté cible de la cache (DD en d20) : elle vient de `CaseDonjon`, qui lit aussi bien une
## ressource (`FichePiege.seuil_detection`) qu'un dictionnaire (`seuil_detection` ou `difficulte`).
static func get_difficulte(objet) -> int:
	return CaseDonjon.get_seuil_detection(objet)


## EN d100 : la chance de base (%) et la difficulté qui la réduit (voir `CaseDonjon.get_cible_d100`).
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95).
static func get_cible_d100(objet) -> int:
	return CaseDonjon.get_cible_d100(objet)


static func get_difficulte_d100(objet) -> int:
	return CaseDonjon.get_difficulte_d100(objet)


## Le DD du CHECK PASSIF de cette chose en d20 : le jet de PERCEPTION (1d20 + compétence passive) doit
## l'atteindre pour que le groupe remarque un indice. Il vient de la fiche (`seuil_passif`, défaut 10) ou du
## dictionnaire (`seuil_passif`, sinon sa difficulté de détection pour ne rien changer aux anciennes cases).
## Le piège en premier : quand un placeable en porte un, c'est le piège que le check passif remarque.
static func get_seuil_passif(objet) -> int:
	if objet is FichePiege:
		return maxi(0, (objet as FichePiege).seuil_passif)
	if objet is FichePlaceable:
		return maxi(0, (objet as FichePlaceable).seuil_passif)
	var fiche := CaseDonjon.get_piege(objet)
	if fiche != null:
		return maxi(0, fiche.seuil_passif)
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null:
		return maxi(0, placeable.seuil_passif)
	if objet is Dictionary and (objet as Dictionary).has("seuil_passif"):
		return maxi(0, int((objet as Dictionary).get("seuil_passif", SEUIL_PASSIF_DEFAUT)))
	return get_difficulte(objet)


## Le membre du groupe qui a le meilleur SCORE sur la compétence utile : c'est lui qui fouille.
## Le score vient du système (score passif, sans dé), donc « le meilleur » est stable.
static func get_meilleur(membres: Array[FicheEntite], objet, regles: ReglesCombat) -> FicheEntite:
	return get_meilleur_pour(membres, get_competence(objet), regles)


## Le spécialiste de la bande dans une compétence donnée (« qui a le meilleur score passif »).
## Sert aussi HORS fouille : Piege et Serrure désignent ainsi celui qui s'y colle.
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


## Le score d'un personnage sur une chose cachée : c'est le SCORE PASSIF STABLE du système qui répond
## (d20 : 10 + modificateur + bonus ; d100 : compétence totale). Les échelles diffèrent : seul l'ORDRE
## compte ici, pour désigner qui fouille.
static func get_score(entite: FicheEntite, objet, regles: ReglesCombat) -> int:
	return get_score_pour(entite, get_competence(objet), regles)


## Idem, avec une compétence explicite : un appelant qui n'a pas d'objet caché (une serrure, par
## exemple) peut demander le score d'un personnage sur ce qu'il veut. Aucun dé n'est lancé : c'est le
## classement qui doit rester stable, pas le test passif (voir `indice`).
static func get_score_pour(entite: FicheEntite, competence: String, regles: ReglesCombat) -> int:
	if entite == null or regles == null:
		return 0
	return regles.get_score_competence(entite, competence)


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
	if est_vide(objet) or membres.is_empty() or regles == null:
		return resultat

	var qui := get_meilleur(membres, objet, regles)
	if qui == null:
		return resultat

	var verdict := regles.resoudre_competence(
		qui, get_competence(objet), get_difficulte(objet), false,
		get_cible_d100(objet), get_difficulte_d100(objet)
	)
	resultat["resultat"] = verdict
	resultat["qui"] = qui
	if not verdict.valide or not verdict.reussi:
		return resultat

	resultat["trouve"] = true
	(resultat["phrases"] as Array[String]).append(get_description(objet))
	return resultat


## L'INSPECTION DE LA CHOSE CACHÉE D'UN PLACEABLE (`is_hidden`), distincte de celle de son piège : le jet
## actif se joue sur le SEUIL DE DÉTECTION DU PLACEABLE (`FichePlaceable.seuil_detection`, `cible_d100` /
## `difficulte_d100`), même quand la case porte aussi un piège — `CaseDonjon.get_type` donne la priorité au
## piège, d'où ce point d'entrée explicite. Même forme de retour que `inspecter()`.
static func inspecter_le_placeable_cache(
	placeable: FichePlaceable, membres: Array[FicheEntite], regles: ReglesCombat
) -> Dictionary:
	var resultat := {
		"trouve": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if placeable == null or not placeable.is_hidden or placeable.seuil_detection <= 0:
		return resultat
	if membres.is_empty() or regles == null:
		return resultat
	var qui := get_meilleur_pour(membres, str(COMPETENCE_PAR_TYPE["PLACEABLE"]), regles)
	if qui == null:
		return resultat
	var verdict := regles.resoudre_competence(
		qui, str(COMPETENCE_PAR_TYPE["PLACEABLE"]), placeable.seuil_detection, false,
		placeable.cible_d100, placeable.difficulte_d100
	)
	resultat["resultat"] = verdict
	resultat["qui"] = qui
	if not verdict.valide or not verdict.reussi:
		return resultat
	resultat["trouve"] = true
	var description := placeable.description_cachee.strip_edges()
	if description.is_empty():
		description = Traduction.texte("FOUILLE_DESCRIPTION_TEXT_DECOUVREZ_QUELQUE")
	(resultat["phrases"] as Array[String]).append(description)
	return resultat


## Le CHECK PASSIF : un indice, ou "". Le MOTEUR le joue tout seul, sans bouton : le meilleur perceveur
## du groupe (score passif stable, `get_meilleur_pour`) lance le test passif du système — 1d20 + compétence
## contre `seuil_passif` en d20 ; 1d100 ≤ cible_d100 + BONUS_PASSIF + compétence − difficulté_d100 en d100
## (voir ReglesCombat.resoudre_competence, `passif = true`). Il ne révèle rien, ne désarme rien — le groupe
## sait seulement qu'il y a quelque chose : l'indice donne envie de fouiller, il ne remplace pas la fouille.
static func indice(objet, membres: Array[FicheEntite], regles: ReglesCombat) -> String:
	if est_vide(objet) or membres.is_empty() or regles == null:
		return ""
	var qui := get_meilleur_pour(membres, COMPETENCE_PASSIVE, regles)
	if qui == null:
		return ""
	var verdict := regles.resoudre_competence(
		qui, COMPETENCE_PASSIVE, get_seuil_passif(objet), true,
		get_cible_d100(objet), get_difficulte_d100(objet)
	)
	if not verdict.valide or not verdict.reussi:
		return ""
	return "%s : %s" % [qui.nom, get_indice_texte(objet)]


## Ce que le groupe remarque sans rien révéler (le texte de la donnée, sinon un défaut par type).
## Le piège en premier : celui d'un placeable (ou la `FichePiege` elle-même) dit son `indice` avant que le
## placeable ne dise le sien.
static func get_indice_texte(objet) -> String:
	if objet is FichePiege:
		var indice_du_piege := (objet as FichePiege).indice
		if not indice_du_piege.strip_edges().is_empty():
			return indice_du_piege
		return Traduction.texte("FOUILLE_INDICE_TEXTE_TEXT")
	if objet is FichePlaceable:
		return _indice_d_un_placeable(objet as FichePlaceable)
	var texte := str(CaseDonjon.get_champ(objet, "indice", ""))
	if not texte.is_empty():
		return texte
	var fiche := CaseDonjon.get_piege(objet)
	if fiche != null:
		if not fiche.indice.strip_edges().is_empty():
			return fiche.indice
		return Traduction.texte("FOUILLE_INDICE_TEXTE_TEXT")
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null:
		return _indice_d_un_placeable(placeable)
	if get_type(objet) == "PASSAGE_SECRET":
		return Traduction.texte("FOUILLE_INDICE_TEXTE_TEXT_SOUFFLE_AIR")
	return Traduction.texte("FOUILLE_INDICE_TEXTE_TEXT_3")


## L'indice d'un PLACEABLE (sa fiche elle-même, jamais le piège qu'il porte).
static func _indice_d_un_placeable(placeable: FichePlaceable) -> String:
	if not placeable.indice.strip_edges().is_empty():
		return placeable.indice
	return Traduction.texte("FOUILLE_INDICE_TEXTE_TEXT_3")


## Ce que l'inspection apprend quand elle réussit (le texte de la donnée, sinon un défaut).
## Pour un piège, la `FichePiege.description` quand elle en a une ; pour un placeable caché, sa
## `description_cachee`.
static func get_description(objet) -> String:
	if objet is FichePiege:
		var description_du_piege := (objet as FichePiege).description
		if not description_du_piege.strip_edges().is_empty():
			return description_du_piege
	var texte := str(CaseDonjon.get_champ(objet, "description", ""))
	if not texte.is_empty():
		return texte
	if not (objet is FichePlaceable):
		var fiche := CaseDonjon.get_piege(objet)
		if fiche != null and not fiche.description.strip_edges().is_empty():
			return fiche.description
	var placeable := CaseDonjon.get_placeable(objet)
	if placeable != null and not placeable.description_cachee.strip_edges().is_empty():
		return placeable.description_cachee
	match get_type(objet):
		"PIEGE":
			return Traduction.texte("FOUILLE_DESCRIPTION_TEXT_DALLE_PIEGEE")
		"PASSAGE_SECRET":
			return Traduction.texte("FOUILLE_DESCRIPTION_TEXT_SOUS_POUSSIERE")
	return Traduction.texte("FOUILLE_DESCRIPTION_TEXT_DECOUVREZ_QUELQUE")


## Une case ou une chose vide : un dictionnaire sans clés, ou rien. Une RESSOURCE (`FichePiege`,
## `FichePlaceable`) n'est jamais vide — et n'a pas d'`is_empty()`.
static func est_vide(objet) -> bool:
	if objet == null:
		return true
	return objet is Dictionary and (objet as Dictionary).is_empty()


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
## C'EST UNE AUTRE RECHERCHE que l'inspection ci-dessus, et les deux ne se confondent pas :
##   • une chose CACHÉE (un piège, une porte dérobée) est un secret de la CASE : on la repère, et elle
##     reste repérée (voir `inspecter`) ;
##   • un BUTIN CACHÉ ne se voit pas : il se CHERCHE dans un objet qu'on a déjà utilisé ou ouvert (le double
##     fond d'un coffre ouvert). Il a son propre seuil actif (`FichePlaceable.dd_fouille`), son propre couple
##     passif (`seuil_passif_cache` / `texte_indice`) et ses propres textes, et l'écran le retient à part.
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
	var verdict := regles.resoudre_competence(
		qui, COMPETENCE_BUTIN_CACHE, placeable.dd_fouille, false,
		placeable.cible_d100, placeable.difficulte_d100
	)
	resultat["resultat"] = verdict
	resultat["qui"] = qui
	if not verdict.valide or not verdict.reussi:
		return resultat

	resultat["trouve"] = true
	(resultat["phrases"] as Array[String]).append(texte_decouvert_du_butin_cache(placeable, qui))
	return resultat


## Le TEXTE DE DÉCOUVERTE du butin caché : son `texte_decouvert` s'il est écrit, sinon la phrase par défaut
## nommant celui qui a trouvé et le placeable (`FOUILLE_BUTIN_CACHE_TEXT`).
static func texte_decouvert_du_butin_cache(placeable: FichePlaceable, qui: FicheEntite) -> String:
	if placeable != null and not placeable.texte_decouvert.strip_edges().is_empty():
		return placeable.texte_decouvert.strip_edges()
	var nom_du_placeable := Traduction.texte("DONJON_PLACEABLE_SANS_NOM_TEXT")
	if placeable != null and not placeable.nom.is_empty():
		nom_du_placeable = placeable.nom
	var nom_du_fouilleur := ""
	if qui != null:
		nom_du_fouilleur = qui.nom
	return Traduction.texte("FOUILLE_BUTIN_CACHE_TEXT") % [nom_du_fouilleur, nom_du_placeable]


## Le CHECK PASSIF DU BUTIN CACHÉ : la PERCEPTION de l'équipe contre `seuil_passif_cache`, avec le texte
## `texte_indice` (ou le défaut `FOUILLE_INDICE_BUTIN_CACHE_TEXT`). Même forme que `indice()`, mais ce
## seuil et ce texte sont ceux du butin caché, jamais ceux de la chose cachée.
static func indice_du_butin_cache(
	placeable: FichePlaceable, membres: Array[FicheEntite], regles: ReglesCombat
) -> String:
	if placeable == null or not placeable.a_un_butin_cache() or placeable.seuil_passif_cache <= 0:
		return ""
	if membres.is_empty() or regles == null:
		return ""
	var qui := get_meilleur_pour(membres, COMPETENCE_PASSIVE, regles)
	if qui == null:
		return ""
	var verdict := regles.resoudre_competence(
		qui, COMPETENCE_PASSIVE, placeable.seuil_passif_cache, true,
		placeable.cible_d100, placeable.difficulte_d100
	)
	if not verdict.valide or not verdict.reussi:
		return ""
	var texte: String = placeable.texte_indice.strip_edges()
	if texte.is_empty():
		texte = Traduction.texte("FOUILLE_INDICE_BUTIN_CACHE_TEXT")
	return "%s : %s" % [qui.nom, texte]
