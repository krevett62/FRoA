class_name Artisanat
extends RefCounted

## L'artisanat : les recettes, et la règle qui les joue.
##
## LES RECETTES SONT DES DONNÉES (`FicheArtisanat`) : un dossier de `.tres` déclaré par la partie
## (`ConfigurationPartie.dossier_artisanat`), lu récursivement. Un dossier VIDE désactive l'artisanat —
## aucune recette, aucun fabricant, le camp ne montre pas la section. Un dossier nommé fait le catalogue,
## et lui seul : une recette ajoutée au dossier existe, une recette retirée n'existe plus.
##
## CE QU'UNE RECETTE DIT (voir `FicheArtisanat`) :
##   id            — son identifiant, unique, en minuscules (c'est lui qui la retrouve) ;
##   nom           — ce que le joueur lit (clé de donnée `artisanat/<id>/nom`) ;
##   competence    — « medecine » (potions) ou « connaissances » (parchemins) : c'est CETTE compétence
##                   qui ouvre la recette et qui jette le dé ;
##   niveau_requis — le total de compétence qu'il faut ATTEINDRE pour que la recette apparaisse ;
##   dd            — la difficulté du jet ;
##   heures        — le temps que ça prend, en heures de jeu (l'horloge avance d'autant) ;
##   ressources    — CE QUE ÇA COÛTE : une LISTE dont chaque entrée est SOIT une ressource du camp
##                   ({"ressource": "alchimie", "quantite": 2}), SOIT UN OBJET DU CATALOGUE
##                   ({"objet": "potion_of_healing", "quantite": 1}) — les deux formes se mélangent ;
##   resultat      — l'objet du catalogue qui sort de l'atelier, et sa `quantite_resultat`.
##
## Un craft raté consomme TOUT DE MÊME le matériel : c'est le GESTE qui coûte, pas la réussite.
## L'écran prévient avant, le journal redit après.
##
## Aucun doublon de valeur : les ressources existent dans `Ressources`, les objets dans le
## catalogue — une recette ne fait que les NOMMER. Un test vérifie que chaque nom écrit existe.

## Le catalogue chargé pour le dossier en cours : on ne relit le disque que si le dossier change (ou si
## l'appelant demande explicitement `vider_le_cache()`).
static var _recettes: Array[FicheArtisanat] = []
static var _dossier_charge: String = ""
static var _cache_valide: bool = false


## ==============================================================================
## LE CATALOGUE DES RECETTES
## ==============================================================================

## Le dossier que la partie en cours déclare pour ses recettes. VIDE = artisanat désactivé : c'est le seul
## dossier de configuration qui ne retombe sur rien (demande de l'auteur, 22 déc. 2026).
static func get_dossier() -> String:
	return ConfigurationPartie.get_active().dossier_artisanat.strip_edges()


## Oublie le catalogue lu : un appelant qui vient de modifier le dossier (l'éditeur de données, un essai
## qui pointe un dossier temporaire) le redemande au prochain accès.
static func vider_le_cache() -> void:
	_recettes.clear()
	_dossier_charge = ""
	_cache_valide = false


## Relit les recettes du dossier de la partie, si celui-ci a changé depuis le dernier accès.
static func _charger_les_recettes() -> void:
	var dossier := get_dossier()
	if _cache_valide and _dossier_charge == dossier:
		return
	_cache_valide = true
	_dossier_charge = dossier
	_recettes.clear()
	if dossier.is_empty():
		return
	if not DirAccess.dir_exists_absolute(dossier):
		push_warning("Dossier d'artisanat introuvable : %s" % dossier)
		return
	# On TRIE les chemins : l'ordre des recettes est celui du catalogue, identique d'une machine à l'autre.
	var chemins := GameConstants.fichiers_de(dossier)
	chemins.sort()
	for chemin in chemins:
		var charge := load(chemin)
		if charge is FicheArtisanat:
			_recettes.append(charge as FicheArtisanat)


static func get_toutes() -> Array[FicheArtisanat]:
	_charger_les_recettes()
	var toutes: Array[FicheArtisanat] = []
	for recette in _recettes:
		toutes.append(recette)
	return toutes


## Le NOM d'une recette tel qu'il se lit : c'est le texte de sa fiche, traduit par la clé de donnée
## `artisanat/<id>/nom`. « cette recette » quand on ne nous en donne aucune.
static func get_nom(recette: FicheArtisanat) -> String:
	if recette == null or recette.nom.is_empty():
		return Traduction.texte("ARTISANAT_GET_NOM_TEXT")
	return Traduction.texte_de(recette, "nom", recette.nom)


## Une recette par son identifiant, ou null si elle n'existe pas dans le dossier.
static func get_recette(id: String) -> FicheArtisanat:
	if id.is_empty():
		return null
	_charger_les_recettes()
	for recette in _recettes:
		if recette != null and recette.id == id:
			return recette
	return null


## LE TOTAL DE COMPÉTENCE que la recette demande — c'est le chiffre que l'écran compare.
static func get_niveau_requis(recette: FicheArtisanat) -> int:
	return recette.niveau_requis if recette != null else 0


## La compétence qui ouvre la recette et qui jette le dé (« medecine », « connaissances »…).
static func get_competence(recette: FicheArtisanat) -> String:
	return recette.competence if recette != null else ""


## Vrai si CE personnage a la recette : son total de compétence atteint ce qu'elle demande.
## On lit `get_total_competence`, le même total que la fiche et le jeu : les dons, les états et
## l'équipement comptent.
static func est_debloquee(recette: FicheArtisanat, fiche: FicheEntite) -> bool:
	if recette == null or fiche == null:
		return false
	var competence := get_competence(recette)
	if competence.is_empty():
		return false
	return fiche.get_total_competence(competence) >= get_niveau_requis(recette)


## Les recettes qu'un seul personnage a débloquées, dans l'ordre du catalogue : la réponse à « que sait
## faire celui-là ? », que le camp pose en déroulant sa liste PAR FABRICANT.
##
## C'est la SOURCE UNIQUE des deux questions de l'écran : « qui a quelque chose à faire »
## (`get_fabricants`) et « que peut faire l'équipe » (`get_recettes_possibles`).
static func get_recettes_de(fiche: FicheEntite) -> Array[FicheArtisanat]:
	var siennes: Array[FicheArtisanat] = []
	if fiche == null:
		return siennes
	_charger_les_recettes()
	for recette in _recettes:
		if est_debloquee(recette, fiche):
			siennes.append(recette)
	return siennes


## Ceux qui ont quelque chose à fabriquer, dans l'ordre de l'équipe : les membres qui débloquent au moins
## une recette. Un personnage qui ne sait rien faire n'apparaît pas.
static func get_fabricants(membres: Array) -> Array[FicheEntite]:
	var fabricants: Array[FicheEntite] = []
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null:
			continue
		if not get_recettes_de(perso).is_empty():
			fabricants.append(perso)
	return fabricants


## Les recettes qu'une équipe peut ouvrir : l'UNION, sans doublon, des recettes de ses fabricants — c'est
## ce qui fait apparaître l'option au menu camp.
static func get_recettes_possibles(membres: Array) -> Array[FicheArtisanat]:
	var possibles: Array[FicheArtisanat] = []
	for fabricant in get_fabricants(membres):
		for recette in get_recettes_de(fabricant):
			if not possibles.has(recette):
				possibles.append(recette)
	return possibles


## Celui qui fabrique : le membre de l'équipe qui a le MEILLEUR total dans la compétence de la recette
## (c'est lui qui a le plus de chances, et lui qui lit la formule). null si personne ne l'a débloquée.
static func get_fabricant(recette: FicheArtisanat, membres: Array) -> FicheEntite:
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

## L'identifiant d'un objet de coût, que l'entrée le désigne par son id ou par la ressource elle-même
## (l'inspecteur accepte les deux formes).
static func _id_du_cout_objet(designation: Variant) -> String:
	if designation is FicheItem:
		return str((designation as FicheItem).id)
	return str(designation)


## Le nom d'une ligne de coût, tel que le joueur le lit. Une entrée sans « ressource » ni « objet » dit
## son mal (recette mal écrite) au lieu de disparaître.
static func get_texte_cout(entree: Dictionary) -> String:
	var quantite := int(entree.get("quantite", 1))
	if entree.has("ressource"):
		return "%d %s" % [quantite, Ressources.get_nom(str(entree["ressource"]))]
	if entree.has("objet"):
		var designation: Variant = entree["objet"]
		var modele: FicheItem = null
		if designation is FicheItem:
			modele = designation as FicheItem
		else:
			modele = CatalogueObjets.trouver(str(designation))
		return "%d %s" % [
			quantite,
			modele.nom if modele != null
			else Traduction.texte("ARTISANAT_TEXTE_COUT_TEXT_INTROUVABLE") % _id_du_cout_objet(designation)
		]
	return Traduction.texte("ARTISANAT_TEXTE_COUT_TEXT_ENTREE_RECETTE") % quantite


## Le coût d'une recette, en une ligne : « 2 Matériaux d'alchimie, 1 Trousses de soins ».
static func get_texte_couts(recette: FicheArtisanat) -> String:
	if recette == null:
		return Traduction.texte("ARTISANAT_TEXTE_COUTS_VIDE_TEXT")
	var morceaux: Array[String] = []
	for entree in recette.ressources:
		morceaux.append(get_texte_cout(entree))
	return ", ".join(morceaux) if not morceaux.is_empty() else Traduction.texte("ARTISANAT_TEXTE_COUTS_VIDE_TEXT")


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
static func peut_payer(recette: FicheArtisanat, membres: Array) -> bool:
	if recette == null:
		return false
	for entree in recette.ressources:
		var cout: Dictionary = entree
		var quantite := int(cout.get("quantite", 1))
		if cout.has("ressource"):
			if not GameState.peut_payer_ressource(str(cout["ressource"]), quantite):
				return false
		elif cout.has("objet"):
			if compter_objet(_id_du_cout_objet(cout["objet"]), membres) < quantite:
				return false
		else:
			return false
	return true


## La dépense : les ressources sortent de la réserve du camp. Rend true si TOUT a été payé — c'est
## pourquoi l'appelant demande `peut_payer` AVANT (l'écran le fait, et `tenter` le refait).
static func payer(recette: FicheArtisanat, membres: Array) -> bool:
	if not peut_payer(recette, membres):
		return false
	for entree in recette.ressources:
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
		# On parcourt à l'ENVERS : retirer un objet décale ceux qui suivent.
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
static func creer_le_resultat(recette: FicheArtisanat) -> FicheItem:
	if recette == null or recette.resultat == null:
		return null
	return recette.resultat.creer_copie()


## ==============================================================================
## LE GESTE : JETER LE DÉ, PAYER, ET VOIR
## ==============================================================================

## Fabriquer, pour de vrai. Rend un dictionnaire que l'écran lit tel quel :
##   reussi  — le jet a passé ;
##   jet     — le ResultatCompetence du système (à montrer tel quel, comme partout) ;
##   paye    — ce qui a été consommé (TOUJOURS, réussite ou non : c'est la règle) ;
##   objet   — ce qui est sorti de l'atelier (null si raté) ;
##   heures  — le temps passé (l'horloge a déjà avancé) ;
##   texte   — la phrase du journal ;
##   logs    — ce que la fabrication a à dire en plus (insensible, etc.).
##
## L'ordre est voulu : on paie puis on jette. Un échec ne rend rien, et la phrase le dit.
static func tenter(fiche: FicheEntite, recette: FicheArtisanat, membres: Array = []) -> Dictionary:
	var equipe: Array = membres if not membres.is_empty() else [fiche]
	var fabrication := {
		"reussi": false, "jet": null, "paye": false, "objet": null, "heures": 0.0,
		"texte": "", "logs": [] as Array[String],
	}
	if fiche == null or recette == null:
		fabrication["texte"] = Traduction.texte("ARTISANAT_TENTER_TEXT_AUCUNE_RECETTE")
		return fabrication
	var nom := get_nom(recette)
	if not est_debloquee(recette, fiche):
		fabrication["texte"] = Traduction.texte("ARTISANAT_TENTER_TEXT_DEBLOQUEE") % [fiche.nom, nom]
		return fabrication
	if not peut_payer(recette, equipe):
		fabrication["texte"] = Traduction.texte("ARTISANAT_TENTER_TEXT_MANQUE_QUOI") % [nom, get_texte_couts(recette)]
		return fabrication

	# Le prix d'abord — ressources du camp, puis les objets quittent les sacs.
	determiner_la_depense(recette, equipe)
	fabrication["paye"] = true

	# Le geste : c'est le SYSTÈME qui jette (voir ReglesCombat.resoudre_competence).
	var regles := GameState.get_regles()
	var jet: ResultatCompetence = null
	if regles != null:
		jet = regles.resoudre_competence(
			fiche, get_competence(recette), int(recette.dd), false,
			recette.cible_d100, recette.difficulte_d100
		)
	fabrication["jet"] = jet
	fabrication["reussi"] = jet != null and jet.reussi

	# Le temps passe, réussite ou non.
	var heures := float(recette.heures)
	if heures > 0.0:
		# Fatigue 0 : on fabrique assis, on ne marche pas.
		GameState.avancer_le_temps(heures, 0.0)
	fabrication["heures"] = heures

	if fabrication["reussi"]:
		var objet := creer_le_resultat(recette)
		var quantite := maxi(0, recette.quantite_resultat)
		if objet != null:
			for i in quantite:
				var copie := objet.creer_copie()
				# Un objet EMPILABLE dont la pile est pleine (voir FicheItem.max_pile) ne rentre pas dans le
				# sac : il part à la bourse de la guilde plutôt que d'être perdu.
				if not fiche.recevoir_item(copie):
					GameState.inventaire_guilde.append(copie)
			fabrication["objet"] = objet
			# La quête compte ce que la fabrication a donné, pas l'objet déjà dans le sac.
			Quetes.signaler(int(GameConstants.TypeObjectif.FABRIQUER), objet.id, float(quantite))
		fabrication["texte"] = Traduction.texte("ARTISANAT_TENTER_TEXT_REUSSIT") % [
			fiche.nom, nom, jet.get_texte(GameConstants.get_nom_competence(get_competence(recette)))
		]
	else:
		# Un échec perd le matériel, ne fabrique rien, et le journal le dit.
		fabrication["texte"] = (
			Traduction.texte("ARTISANAT_TENTER_TEXT_RATE_MATERIEL")
			% [
				fiche.nom, nom,
				jet.get_texte(GameConstants.get_nom_competence(get_competence(recette)))
					if jet != null else Traduction.texte("ARTISANAT_TENTER_TEXT_AUCUN_SYSTEME")
			]
		)
	return fabrication


## La dépense, dans l'ordre : les ressources de la réserve (`payer`), puis les objets des sacs un par un
## (`retirer_des_sacs`). `payer` a vérifié que tout était là, donc rien ne manque à mi-chemin.
static func determiner_la_depense(recette: FicheArtisanat, membres: Array) -> void:
	if recette == null:
		return
	payer(recette, membres)
	for entree in recette.ressources:
		var cout: Dictionary = entree
		if cout.has("objet"):
			retirer_des_sacs(_id_du_cout_objet(cout["objet"]), int(cout.get("quantite", 1)), membres)
