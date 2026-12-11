class_name Artisanat
extends RefCounted

## L'ARTISANAT : LES RECETTES, ET LA RÈGLE QUI LES JOUE
##
## ⭐⭐⭐ LA TABLE EST ICI, ET ELLE EST FAITE POUR QUE TU L'ÉDITES (demande de l'auteur, 8 déc. 2026) :
## deux recettes par famille pour montrer la structure — les potions (Médecine) et les parchemins
## (Connaissances). Tu ajoutes et retouches les entrées au fur et à mesure : rien d'autre ne bouge.
##
## CE QU'UNE RECETTE DIT :
##   id            — son identifiant, unique, en minuscules (c'est lui qui la retrouve) ;
##   nom           — ce que le joueur lit ;
##   competence    — « medecine » (potions) ou « connaissances » (parchemins) : c'est CETTE compétence
##                   qui ouvre la recette et qui jette le dé ;
##   niveau_requis — le total de compétence qu'il faut ATTEINDRE pour que la recette apparaisse (ton
##                   « plus le niveau est grand plus la liste est étoffée ») ;
##   dd            — la difficulté du jet ;
##   heures        — le temps que ça prend, en heures de jeu (l'horloge avance d'autant) ;
##   ressources    — CE QUE ÇA COÛTE : une LISTE, et chaque entrée est SOIT une ressource du camp
##                   ({"ressource": "alchimie", "quantite": 2}), SOIT UN OBJET DU CATALOGUE
##                   ({"objet": "potion_of_healing", "quantite": 1}) — les deux formes se mélangent
##                   librement dans la même recette ;
##   resultat      — ce qui sort de l'atelier : {"objet": "…", "quantite": n}.
##
## ⚠️⚠️ UN CRAFT RATÉ CONSOMME TOUT DE MÊME LES RESSOURCES (ta règle : « un crafting raté consomme tout
## de même les ressources ») : c'est le GESTE qui coûte, pas la réussite. L'écran prévient avant, le
## journal redit après.
##
## ⚠️ AUCUN DOUBLON DE VALEUR : les ressources existent dans `GameConstants.RESSOURCES`, les objets dans
## le catalogue — une recette ne fait que les NOMMER. Un test vérifie que chaque nom écrit ici existe
## vraiment (et que chaque recette est complète) : une faute de frappe se voit tout de suite.
const RECETTES: Array[Dictionary] = [
	{
		"id": "potion_de_soins",
		"nom": "Potion de soins",
		"competence": "medecine",
		"niveau_requis": 5,
		"dd": 12,
		"heures": 2.0,
		"ressources": [
			{"ressource": "alchimie", "quantite": 2},
			{"ressource": "trousses", "quantite": 1},
		],
		"resultat": {"objet": "potion_of_healing", "quantite": 1},
	},
	{
		"id": "potion_de_soins_superieurs",
		"nom": "Potion de soins supérieurs",
		"competence": "medecine",
		"niveau_requis": 8,
		"dd": 16,
		"heures": 4.0,
		"ressources": [
			{"ressource": "alchimie", "quantite": 4},
			{"objet": "potion_of_healing", "quantite": 1},
		],
		"resultat": {"objet": "potion_of_greater_healing", "quantite": 1},
	},
	{
		"id": "parchemin_de_sort_1",
		"nom": "Parchemin de sort (1er niveau)",
		"competence": "connaissances",
		"niveau_requis": 5,
		"dd": 13,
		"heures": 3.0,
		"ressources": [
			{"ressource": "precieux", "quantite": 1},
			{"ressource": "composantes", "quantite": 1},
		],
		"resultat": {"objet": "spell_scroll_1st_level", "quantite": 1},
	},
	{
		"id": "parchemin_de_sort_2",
		"nom": "Parchemin de sort (2e niveau)",
		"competence": "connaissances",
		"niveau_requis": 13,
		"dd": 17,
		"heures": 6.0,
		"ressources": [
			{"ressource": "precieux", "quantite": 2},
			{"objet": "spell_scroll_1st_level", "quantite": 1},
		],
		"resultat": {"objet": "spell_scroll_2nd_level", "quantite": 1},
	},
]


## ==============================================================================
## LE CATALOGUE DES RECETTES
## ==============================================================================

static func get_toutes() -> Array[Dictionary]:
	var toutes: Array[Dictionary] = []
	for recette in RECETTES:
		toutes.append(recette)
	return toutes


## Une recette par son identifiant, ou {} — jamais null : l'appelant teste `is_empty()`.
static func get_recette(id: String) -> Dictionary:
	for recette in RECETTES:
		if str(recette.get("id", "")) == id:
			return recette
	return {}


## LE TOTAL DE COMPÉTENCE que la recette demande — c'est le chiffre que l'écran compare.
static func get_niveau_requis(recette: Dictionary) -> int:
	return int(recette.get("niveau_requis", 0))


## La compétence qui ouvre la recette et qui jette le dé (« medecine », « connaissances »…).
static func get_competence(recette: Dictionary) -> String:
	return str(recette.get("competence", ""))


## Vrai si CE personnage a la recette : son total de compétence atteint ce qu'elle demande.
## ⚠️ On lit `get_total_competence`, le même total que la fiche et le jeu — donc les dons, les états et
## l'équipement comptent, exactement comme partout.
static func est_debloquee(recette: Dictionary, fiche: FicheEntite) -> bool:
	if recette.is_empty() or fiche == null:
		return false
	var competence := get_competence(recette)
	if competence.is_empty():
		return false
	return fiche.get_total_competence(competence) >= get_niveau_requis(recette)


## ⭐⭐⭐ LES RECETTES QU'UN SEUL PERSONNAGE A DÉBLOQUÉES, dans l'ordre du catalogue. C'est la réponse à la
## question « que sait faire celui-là ? » — celle que le camp pose depuis que sa liste se déroule PAR
## FABRICANT (demande de l'auteur, 9 déc. 2026 : « plutôt que d'avoir tous les objets possibles à fabriquer
## dans la liste des fabrications, ne serait-il pas plutôt possible d'afficher uniquement les boutons des
## personnages en mesure de fabriquer quelque chose et d'ensuite dérouler un menu, un peu comme le ciblage
## des sorts sur la fiche de personnage ? »).
##
## ⚠️ C'EST LA SOURCE UNIQUE des deux questions de l'écran : « qui a quelque chose à faire » (get_fabricants)
## et « que peut faire l'équipe » (get_recettes_possibles) en découlent toutes les deux — deux chemins qui
## répondraient différemment au même sujet seraient un défaut, pas une nuance.
static func get_recettes_de(fiche: FicheEntite) -> Array[Dictionary]:
	var siennes: Array[Dictionary] = []
	if fiche == null:
		return siennes
	for recette in RECETTES:
		if est_debloquee(recette, fiche):
			siennes.append(recette)
	return siennes


## CEUX QUI ONT QUELQUE CHOSE À FABRIQUER, dans l'ordre de l'équipe (c'est celui de l'écran) : les membres
## qui débloquent au moins une recette. Un personnage qui ne sait rien faire n'a rien à y dire, et il
## n'apparaît donc pas.
static func get_fabricants(membres: Array) -> Array[FicheEntite]:
	var fabricants: Array[FicheEntite] = []
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null:
			continue
		if not get_recettes_de(perso).is_empty():
			fabricants.append(perso)
	return fabricants


## LES RECETTES QU'UNE ÉQUIPE PEUT OUVRIR : celles qu'au moins un de ses membres a débloquées. C'est ce
## qui fait APPARAÎTRE l'option (demande de l'auteur, 8 déc. 2026 : « débloquer un crafting doit ouvrir
## une option dans le menu camp ») — et c'est l'UNION des recettes de ses fabricants, sans doublon.
static func get_recettes_possibles(membres: Array) -> Array[Dictionary]:
	var possibles: Array[Dictionary] = []
	for fabricant in get_fabricants(membres):
		for recette in get_recettes_de(fabricant):
			if not possibles.has(recette):
				possibles.append(recette)
	return possibles


## CELUI QUI FABRIQUE : le membre de l'équipe qui a le MEILLEUR total dans la compétence de la recette
## (c'est lui qui a le plus de chances — et c'est lui qui lit la formule, comme une cachette se juge
## contre le meilleur guetteur). null si personne ne l'a débloquée.
static func get_fabricant(recette: Dictionary, membres: Array) -> FicheEntite:
	var competence := get_competence(recette)
	var meilleur: FicheEntite = null
	var meilleur_total := 0
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null or not est_debloquee(recette, perso):
			continue
		var total := perso.get_total_competence(competence)
		if meilleur == null or total > meilleur_total:
			meilleur = perso
			meilleur_total = total
	return meilleur


## ==============================================================================
## CE QU'UNE RECETTE COÛTE — UNE RESSOURCE, OU UN OBJET DU CATALOGUE
## ==============================================================================

## Le NOM d'une ligne de coût, tel que le joueur le lit. Une entrée sans « ressource » ni « objet » dit
## son mal (elle vient d'une recette mal écrite) au lieu de disparaître.
static func get_texte_cout(entree: Dictionary) -> String:
	var quantite := int(entree.get("quantite", 1))
	if entree.has("ressource"):
		return "%d %s" % [quantite, GameConstants.get_nom_ressource(str(entree["ressource"]))]
	if entree.has("objet"):
		var objet := CatalogueObjets.trouver(str(entree["objet"]))
		return "%d %s" % [quantite, objet.nom if objet != null else "« %s » (introuvable)" % str(entree["objet"])]
	return "%d ? (entrée de recette invalide)" % quantite


## Le coût d'une recette, en une ligne : « 2 Matériaux d'alchimie, 1 Trousses de soins ».
static func get_texte_couts(recette: Dictionary) -> String:
	var morceaux: Array[String] = []
	for entree in recette.get("ressources", []) as Array:
		morceaux.append(get_texte_cout(entree))
	return ", ".join(morceaux) if not morceaux.is_empty() else "rien"


## COMBIEN D'EXEMPLAIRES D'UN OBJET l'équipe a dans ses sacs (tous les membres additionnés).
static func compter_objet(id_objet: String, membres: Array) -> int:
	var total := 0
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null:
			continue
		for objet in perso.inventaire:
			var item: FicheItem = objet
			if item != null and str(item.id) == id_objet:
				total += 1
	return total


## L'ÉQUIPE PEUT-ELLE PAYER ? Les ressources se lisent dans la réserve du camp (`GameState`), les objets
## dans les sacs des membres.
static func peut_payer(recette: Dictionary, membres: Array) -> bool:
	for entree in recette.get("ressources", []) as Array:
		var cout: Dictionary = entree
		var quantite := int(cout.get("quantite", 1))
		if cout.has("ressource"):
			if not GameState.peut_payer_ressource(str(cout["ressource"]), quantite):
				return false
		elif cout.has("objet"):
			if compter_objet(str(cout["objet"]), membres) < quantite:
				return false
		else:
			return false
	return true


## LA DÉPENSE : les ressources sortent de la réserve du camp, les objets des sacs (le premier membre qui
## en a les donne). Rend true si TOUT a été payé — et si la bourse manque, elle ne l'est qu'à moitié :
## c'est pourquoi l'appelant demande `peut_payer` AVANT (l'écran le fait, et `tenter` le refait).
static func payer(recette: Dictionary, membres: Array) -> bool:
	if not peut_payer(recette, membres):
		return false
	for entree in recette.get("ressources", []) as Array:
		var cout: Dictionary = entree
		var quantite := int(cout.get("quantite", 1))
		if cout.has("ressource"):
			GameState.ajouter_ressource(str(cout["ressource"]), -quantite)
	return true


## L'OBJET RETIRÉ AUX SACS : on en prend `quantite` exemplaires, chez les membres dans l'ordre, et on
## les SORT vraiment (voir FicheEntite.retirer_item). Rend le nombre réellement retiré.
static func retirer_des_sacs(id_objet: String, quantite: int, membres: Array) -> int:
	var retires := 0
	for membre in membres:
		if retires >= quantite:
			break
		var perso: FicheEntite = membre
		if perso == null:
			continue
		# ⚠️ On parcourt à l'ENVERS : retirer un objet décale ceux qui suivent.
		for i in range(perso.inventaire.size() - 1, -1, -1):
			if retires >= quantite:
				break
			var item: FicheItem = perso.inventaire[i]
			if item != null and str(item.id) == id_objet:
				perso.retirer_item(item)
				retires += 1
	return retires


## L'OBJET FABRIQUÉ, prêt à ranger : une COPIE neuve du catalogue (jamais la ressource elle-même — c'est
## elle que le jeu marque ensuite, voir EquipementDeDepart). Rend null si la recette ne dit rien de bon.
static func creer_le_resultat(recette: Dictionary) -> FicheItem:
	var sortie: Dictionary = recette.get("resultat", {})
	if not sortie.has("objet"):
		return null
	var modele := CatalogueObjets.trouver(str(sortie["objet"]))
	if modele == null:
		return null
	return modele.creer_copie()


## ==============================================================================
## LE GESTE : JETER LE DÉ, PAYER, ET VOIR
## ==============================================================================

## FABRIQUER, pour de vrai. Rend un dictionnaire que l'écran lit tel quel :
##   reussi  — le jet a passé ;
##   jet     — le ResultatCompetence du système (à montrer tel quel, comme partout) ;
##   paye    — ce qui a été consommé (⚠️ TOUJOURS, réussite ou non : c'est la règle) ;
##   objet   — ce qui est sorti de l'atelier (null si raté) ;
##   heures  — le temps passé (l'horloge a déjà avancé) ;
##   texte   — la phrase du journal ;
##   logs    — ce que la fabrication a à dire en plus (insensible, etc.).
##
## ⚠️ ORDRE VOULU : ON PAIE PUIS ON JETTE. Un échec ne rend rien — c'est écrit dans la phrase, le joueur
## ne peut pas croire à un bug de son inventaire.
static func tenter(fiche: FicheEntite, recette: Dictionary, membres: Array = []) -> Dictionary:
	var equipe: Array = membres if not membres.is_empty() else [fiche]
	var fabrication := {
		"reussi": false, "jet": null, "paye": false, "objet": null, "heures": 0.0,
		"texte": "", "logs": [] as Array[String],
	}
	if fiche == null or recette.is_empty():
		fabrication["texte"] = "Aucune recette à fabriquer."
		return fabrication
	var nom := str(recette.get("nom", "cette recette"))
	if not est_debloquee(recette, fiche):
		fabrication["texte"] = "%s ne connaît pas encore %s." % [fiche.nom, nom]
		return fabrication
	if not peut_payer(recette, equipe):
		fabrication["texte"] = "Il manque de quoi fabriquer %s (%s)." % [nom, get_texte_couts(recette)]
		return fabrication

	# LE PRIX D'ABORD — ressources du camp, puis les objets quittent les sacs.
	determiner_la_depense(recette, equipe)
	fabrication["paye"] = true

	# LE GESTE : c'est le SYSTÈME qui jette (voir ReglesCombat.resoudre_competence), comme pour se cacher.
	var regles := GameState.get_regles()
	var jet: ResultatCompetence = null
	if regles != null:
		jet = regles.resoudre_competence(fiche, get_competence(recette), int(recette.get("dd", 0)))
	fabrication["jet"] = jet
	fabrication["reussi"] = jet != null and jet.reussi

	# LE TEMPS : il passe, réussite ou non — on a travaillé.
	var heures := float(recette.get("heures", 0.0))
	if heures > 0.0:
		# ⚠️ Fatigue 0 : on fabrique assis, on ne marche pas.
		GameState.avancer_le_temps(heures, 0.0)
	fabrication["heures"] = heures

	if fabrication["reussi"]:
		var objet := creer_le_resultat(recette)
		var quantite := int((recette.get("resultat", {}) as Dictionary).get("quantite", 1))
		if objet != null:
			for i in quantite:
				fiche.inventaire.append(objet.creer_copie())
			fabrication["objet"] = objet
			# ⭐ LA QUÊTE : c'est la FABRICATION qui compte, et elle compte ce qu'elle a donné (voir la
			# recette) — pas l'objet qu'on avait déjà dans son sac.
			Quetes.signaler(int(GameConstants.TypeObjectif.FABRIQUER), objet.id, float(quantite))
		fabrication["texte"] = "%s réussit %s.\n%s" % [
			fiche.nom, nom, jet.get_texte(GameConstants.get_nom_competence(get_competence(recette)))
		]
	else:
		# ⭐⭐⭐ C'EST ICI QUE SE LIT TA RÈGLE : matériel perdu, rien de fabriqué, et le journal le DIT.
		fabrication["texte"] = (
			"%s rate %s — et le matériel est perdu.\n%s"
			% [
				fiche.nom, nom,
				jet.get_texte(GameConstants.get_nom_competence(get_competence(recette)))
					if jet != null else "Aucun système de règles pour jeter le dé."
			]
		)
	return fabrication


## La dépense, dans l'ordre : les RESSOURCES de la réserve (GameState), puis les OBJETS des sacs.
## ⚠️ Les ressources partent en une fois (`payer`), les objets un par un (`retirer_des_sacs`) — et
## `payer` a vérifié que tout était là, donc rien ne peut manquer à mi-chemin.
static func determiner_la_depense(recette: Dictionary, membres: Array) -> void:
	payer(recette, membres)
	for entree in recette.get("ressources", []) as Array:
		var cout: Dictionary = entree
		if cout.has("objet"):
			retirer_des_sacs(str(cout["objet"]), int(cout.get("quantite", 1)), membres)
