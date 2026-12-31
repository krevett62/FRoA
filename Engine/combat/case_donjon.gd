class_name CaseDonjon
extends RefCounted

## Lire une case de donjon, quelle que soit sa forme.
##
## Deux écritures coexistent dans `DonjonEtage.evenements_cases` :
##
##     # L'ANCIENNE, écrite à la main sur la case (toutes les cartes existantes)
##     Vector2i(1, 26): { "type": "PORTE_VERROUILLEE", "difficulte": 18, "message": "…" }
##     Vector2i(1, 23): { "type": "PIEGE", "degats": "1d4", "difficulte": 15, "cible": 0 }
##
##     # LA NOUVELLE, des ressources réutilisables (voir FichePlaceable, FichePiege)
##     Vector2i(3, 7): { "type": "PLACEABLE", "placeable": preload("res://Resources/…/autel.tres") }
##
## Les règles (Piege, Fouille, Serrure) ne lisent donc que ces fonctions, identiques pour les deux
## formes : une règle de lecture ne change qu'ici.
##
## Si une case porte les DEUX, la ressource prime (`get_placeable`/`get_piege` sont consultés
## d'abord) : une ligne à inverser dans `get_piege`/`get_type` pour l'inverse.
##
## Une règle peut aussi recevoir la ressource elle-même, sans dictionnaire (`Piege.desamorcer`).

## Les clés par lesquelles une case porte une ressource. Les deux sont acceptées : une carte écrite
## avant qu'on tranche sur le vocabulaire continue de marcher.
const CLES_PLACEABLE: Array[String] = ["placeable", "objet"]
const CLES_PIEGE: Array[String] = ["piege", "trap"]


## La `FichePlaceable` que porte cette case, ou null.
static func get_placeable(case_donjon) -> FichePlaceable:
	if case_donjon is FichePlaceable:
		return case_donjon
	return _fiche(case_donjon, CLES_PLACEABLE) as FichePlaceable


## Le placeable de cette case BLOQUE-T-IL le passage ? C'est son champ `bloque_le_passage` :
## fermé, on ne traverse pas sa case ; ouvert, les règles de déplacement laissent passer.
static func bloque_le_passage(case_donjon) -> bool:
	var placeable := get_placeable(case_donjon)
	return placeable != null and placeable.bloque_le_passage


## La `FichePiege` de cette case : la sienne, celle de son placeable, ou null.
static func get_piege(case_donjon) -> FichePiege:
	if case_donjon is FichePiege:
		return case_donjon
	var fiche := _fiche(case_donjon, CLES_PIEGE) as FichePiege
	if fiche != null:
		return fiche
	var placeable := get_placeable(case_donjon)
	return placeable.trap if placeable != null else null


## Le TYPE de la case : « PIEGE », « PASSAGE_SECRET », « PORTE_VERROUILLEE », « PLACEABLE »… ou "".
## C'est le vocabulaire des anciens dictionnaires, prolongé de la forme nouvelle.
static func get_type(case_donjon) -> String:
	# Le piège passe avant le placeable : un coffre piégé se FOUILLE — c'est son piège qui est caché —
	# même si le coffre, lui, se voit de loin.
	if case_donjon is FichePiege:
		return "PIEGE"
	if get_piege(case_donjon) != null:
		return "PIEGE"
	if case_donjon is FichePlaceable:
		return "PLACEABLE"
	if get_placeable(case_donjon) != null:
		return "PLACEABLE"
	return str(_champ(case_donjon, "type", ""))


## ==============================================================================
## CE QU'IL FAIT QUAND ON L'ACTIVE : SON USAGE (voir Usage.utiliser)
## ==============================================================================

## Les effets de l'USAGE d'un placeable — un autel qu'on prie, une statue qu'on touche. Vide si la
## case n'en porte aucun : l'activer ne raconte alors rien.
static func get_effets_utilisation(case_donjon) -> Array[EffetCapacite]:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.effets_utilisation
	return [] as Array[EffetCapacite]


## Qui l'usage prend : toute la troupe, ou un seul membre au hasard.
static func get_cible_utilisation(case_donjon) -> GameConstants.Target:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.cible_utilisation
	return GameConstants.Target.ALL


## L'état que l'usage inflige (vide = aucun).
static func get_statut_utilisation(case_donjon) -> String:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.statut_utilisation
	return ""


## L'usage laisse-t-il une chance de l'éviter ?
static func autorise_sauvegarde_utilisation(case_donjon) -> bool:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.autorise_sauvegarde_utilisation
	return false


## La difficulté du jet de sauvegarde de l'usage.
static func get_dd_sauvegarde_utilisation(case_donjon) -> int:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return maxi(0, placeable.dd_sauvegarde_utilisation)
	return 0


## Le type de sauvegarde du d20 pour l'usage (AUCUNE = l'effet décide).
static func get_type_sauvegarde_d20_utilisation(case_donjon) -> GameConstants.TypeSauvegarde:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.save_type_d20_utilisation
	return GameConstants.TypeSauvegarde.AUCUNE


## La caractéristique de sauvegarde du d100 pour l'usage (NONE = l'effet décide).
static func get_ability_d100_utilisation(case_donjon) -> GameConstants.Abilities:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.save_ability_d100_utilisation
	return GameConstants.Abilities.NONE


## Le niveau d'effet de l'usage (une bénédiction plus forte, un venin plus concentré) : le même état du
## catalogue, posé avec un niveau (voir FichePlaceable.niveau_effet_utilisation). 0 = aucun niveau.
static func get_niveau_effet_utilisation(case_donjon) -> int:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return maxi(0, placeable.niveau_effet_utilisation)
	return 0


## ==============================================================================
## CE QU'IL FAUT POUR LE REPÉRER ET LE DÉSAMORCER
## ==============================================================================

## La difficulté pour REPÉRER ce qui est caché. Une ressource répond elle-même (la `FichePiege`, même portée
## par un placeable : tout le piège est dans sa fiche) ; un dictionnaire garde ses deux noms possibles :
## `seuil_detection`, puis `difficulte`.
static func get_seuil_detection(case_donjon) -> int:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.get_difficulte_detection()
	var placeable := get_placeable(case_donjon)
	if placeable != null and placeable.is_hidden:
		return maxi(0, placeable.seuil_detection)
	return maxi(0, int(_champ(case_donjon, "seuil_detection", _champ(case_donjon, "difficulte", 0))))


## La difficulté pour DÉSAMORCER. Un piège caché se désamorce plus durement qu'il ne se repère
## (`Piege.MALUS_DESAMORCAGE`) — sauf si la donnée dit son seuil, ce qui est le cas d'une fiche.
static func get_seuil_desamorcage(case_donjon) -> int:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.get_difficulte_desamorcage()
	if _a_un_champ(case_donjon, "seuil_desamorcage"):
		return maxi(0, int(_champ(case_donjon, "seuil_desamorcage", 0)))
	return get_seuil_detection(case_donjon) + Piege.MALUS_DESAMORCAGE


## LA CIBLE d100 d'un test de compétence (chance de base en %, défaut 60) et sa DIFFICULTÉ d100 (défaut 0)
## — le piège d'abord (comme la détection), puis le placeable, puis la clé `cible_d100` / `difficulte_d100` du
## dictionnaire. Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95).
static func get_cible_d100(case_donjon) -> int:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.cible_d100
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.cible_d100
	return int(_champ(case_donjon, "cible_d100", ReglesCombat.CIBLE_D100_DEFAUT))


static func get_difficulte_d100(case_donjon) -> int:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.difficulte_d100
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return placeable.difficulte_d100
	return int(_champ(case_donjon, "difficulte_d100", ReglesCombat.DIFFICULTE_D100_DEFAUT))


## Ce qu'on lit en arrivant dessus : le texte du placeable, sinon du piège, sinon de la case.
static func get_message(case_donjon) -> String:
	var placeable := get_placeable(case_donjon)
	if placeable != null and not placeable.text_message.strip_edges().is_empty():
		return placeable.text_message
	var fiche := get_piege(case_donjon)
	if fiche != null and not fiche.text_message.strip_edges().is_empty():
		return fiche.text_message
	return str(_champ(case_donjon, "message", ""))


## ==============================================================================
## CE QU'IL FAIT : SA CIBLE, SES EFFETS, SA CAPACITÉ d100
## ==============================================================================

## Qui le piège prend : toute l'équipe, le premier de l'ordre de marche, ou un membre au hasard pondéré par
## l'ordre de marche. Voir `GameConstants.CiblagePiege` et `Piege.get_cibles`.
static func get_cible(case_donjon) -> GameConstants.CiblagePiege:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.cible
	return int(_champ(case_donjon, "cible", GameConstants.CiblagePiege.EQUIPE)) as GameConstants.CiblagePiege


## Les effets EN d20, quand la case porte une `FichePiege` : des `EffetCapacite`. Une case écrite à
## l'ancienne n'en a pas — ses dégâts sont dans `degats`, que `Piege.declencher` lit directement.
static func get_effets(case_donjon) -> Array[EffetCapacite]:
	var fiche := get_piege(case_donjon)
	if fiche != null:
		return fiche.effets_piege
	return [] as Array[EffetCapacite]


## La CAPACITÉ d100 du piège (un pouvoir du classeur qui porte son attaque et son effet), ou null : le d20
## l'ignore, et en d100 une fiche qui n'en déclare pas retombe sur ses `effets_piege`. Voir
## `FichePiege.capacite_d100`.
static func get_capacite_d100(case_donjon) -> FicheCapacite:
	var fiche := get_piege(case_donjon)
	return fiche.capacite_d100 if fiche != null else null


## Le piège FAIT-IL un jet d'attaque EN d20 (au lieu de faire sauvegarder) ? La fiche du piège le dit — celle
## du placeable quand il en porte un (`FichePiege.jet_attaque`). Ce groupe est d20 seulement : en d100,
## l'attaque vient de `capacite_d100`.
static func jet_attaque_du_piege(case_donjon) -> bool:
	var fiche := get_piege(case_donjon)
	return fiche != null and fiche.jet_attaque


## Le bonus de toucher du piège (0 = aucun bonus). Voir `FichePiege.bonus_attaque`.
static func get_bonus_attaque_du_piege(case_donjon) -> int:
	var fiche := get_piege(case_donjon)
	return fiche.bonus_attaque if fiche != null else 0


## La défense que le piège vise en d20 (« classe_armure » par défaut). Voir `FichePiege.defense_ciblee`.
static func get_defense_ciblee_du_piege(case_donjon) -> String:
	var fiche := get_piege(case_donjon)
	return fiche.defense_ciblee if fiche != null else "classe_armure"


## ==============================================================================
## CE QU'IL FAUT POUR L'OUVRIR : SA SERRURE
## ==============================================================================

## La difficulté de la serrure déclarée par une RESSOURCE (0 = aucune). Un dictionnaire, lui, dit
## sa difficulté sous `difficulte` : c'est `Serrure.get_difficulte` qui la lit, et qui décide de son
## défaut quand la case ne dit rien du tout (une case « PV » sans événement se crochète quand même).
static func get_serrure_difficulte(case_donjon) -> int:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return maxi(0, placeable.serrure_difficulte)
	return 0


## La compétence qui ouvre : celle du placeable, sinon celle écrite sur la case.
static func get_serrure_competence(case_donjon) -> String:
	var placeable := get_placeable(case_donjon)
	if placeable != null and not placeable.serrure_competence.strip_edges().is_empty():
		return placeable.serrure_competence
	return str(_champ(case_donjon, "competence", ""))


## La SOLIDITÉ du placeable (0 = rien à enfoncer) : la difficulté d'un test d'athlétisme pour
## l'ENFONCER quand personne ne sait crocheter (voir `Serrure.forcer`).
##
## Une case écrite à l'ancienne porte aussi sa solidité — sans elle le bouton « enfoncer » restait grisé
## devant une porte verrouillée. Elle lit :
##   • `solidite` (ou `dd_solidite_d20`) si la donnée la déclare — 0 y veut dire « celle-là ne cède pas
##     à l'épaule » ;
##   • sinon la difficulté de sa serrure (`difficulte`) : un seul chiffre à régler dans la carte, et les
##     deux gestes le suivent.
static func get_solidite_d20(case_donjon) -> int:
	var placeable := get_placeable(case_donjon)
	if placeable != null:
		return maxi(0, placeable.dd_solidite_d20)
	if case_donjon is Dictionary:
		var ecrite: Dictionary = case_donjon
		for cle in ["solidite", "dd_solidite_d20"]:
			if ecrite.has(cle):
				return maxi(0, int(ecrite.get(cle, 0)))
		if Serrure.TYPES_SERRURES.has(get_type(case_donjon)):
			return Serrure.get_difficulte(case_donjon)
	return 0


## L'objet qui ouvre (un identifiant de `FicheItem`), ou "" : le placeable le nomme, sinon la case
## le dit sous l'ancien nom `item_requis`.
static func get_cle_requise(case_donjon) -> String:
	var placeable := get_placeable(case_donjon)
	if placeable != null and not placeable.cle_requise.strip_edges().is_empty():
		return placeable.cle_requise
	return str(_champ(case_donjon, "cle_requise", _champ(case_donjon, "item_requis", "")))


## ==============================================================================
## CE QU'IL GARDE : LA RENCONTRE DU GARDIEN
## ==============================================================================

## La RENCONTRE FIXE portée par le placeable de cette case (le gardien, voir
## `FichePlaceable.rencontre_fixe`), ou VIDE. C'est la porte que le donjon interroge ; la forme
## ancienne (`DonjonEtage.rencontres_fixes`, par case) est lue par le donjon lui-même.
static func get_rencontre_fixe(case_donjon) -> Array[Dictionary]:
	var placeable := get_placeable(case_donjon)
	if placeable == null or placeable.rencontre_fixe.is_empty():
		return [] as Array[Dictionary]
	return placeable.rencontre_fixe


## ==============================================================================
## LES DEUX PETITES MAINS
## ==============================================================================

## La ressource portée par cette case sous l'une de ces clés, ou null.
static func _fiche(case_donjon, cles: Array[String]) -> Resource:
	if not (case_donjon is Dictionary):
		return null
	var dictionnaire: Dictionary = case_donjon
	for cle in cles:
		var portee: Variant = dictionnaire.get(cle, null)
		if portee is Resource:
			return portee
	return null


## La valeur d'un champ de l'ANCIENNE forme, lue sans risque : sur une RESSOURCE (qui n'a pas de
## dictionnaire), un champ de dictionnaire rend simplement le défaut. Sert aux lecteurs qui n'ont
## pas encore leur équivalent en fiche (`Piege.declencher` et ses clés « degats »/« statut_inflige »).
static func get_champ(case_donjon, cle: String, defaut: Variant) -> Variant:
	return _champ(case_donjon, cle, defaut)


## La valeur d'un champ, que la case soit un dictionnaire ou une ressource (qui n'a alors pas ce
## champ : ses valeurs ont leurs propres fonctions).
static func _champ(case_donjon, cle: String, defaut: Variant) -> Variant:
	if case_donjon is Dictionary:
		return (case_donjon as Dictionary).get(cle, defaut)
	return defaut


## Ce champ est-il RENSEIGNÉ ? Sert à distinguer « écrit à 0 » de « pas écrit ».
static func _a_un_champ(case_donjon, cle: String) -> bool:
	return case_donjon is Dictionary and (case_donjon as Dictionary).has(cle)
