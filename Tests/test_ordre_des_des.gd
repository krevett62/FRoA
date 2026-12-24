extends Node

## ⭐⭐⭐ L'ORDRE DES DÉS DANS UN COMBAT d100 (14 déc. 2026).
##
## POURQUOI CE TEST EXISTE : la bascule doit descendre dans la couche le choix de la BRANCHE d'un pouvoir —
## coup hostile, effet du classeur, ou sort à jet de touche. Or ce remaniement touche l'endroit exact où les dés
## tombent. Un pouvoir du classeur a DEUX jets (la touche, puis l'effet secondaire), et si l'ordre change, toute
## la suite du combat se décale : les mêmes dés ne vont plus aux mêmes créatures, et une partie ne se rejoue
## plus jamais pareil. Ce test est donc le FILET DU REMANIEMENT : il est écrit AVANT, et il doit rester vert
## après.
##
## ⚠️⚠️ IL N'ÉPROUVE AUCUNE RÈGLE DE JEU. Il n'affirme aucune valeur de jet — le hasard est le jeu, et un test
## ne dépend jamais du hasard. Il regarde QUI est appelé, et QUAND : il ESPIONNE les règles du combat.
##
## ⚠️ LE COMBAT EST VRAIMENT MONTÉ, comme dans test_parchemin_au_combat : la branche écrit au journal, et le
## journal attend qu'un joueur valide chaque ligne. Un test n'a pas de joueur, on valide à sa place.
##
## ⚠️⚠️ CE QUI EST PRÊTÉ EST RENDU : les trois chemins d'écriture (aucune suite ne touche la partie de
## l'auteur) et le système de règles de la partie, qui est ici mis en d100 pour l'essai.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"

const DOSSIER_SAUVEGARDES_ESSAI := "user://test_ordre_des_des/sauvegardes"
const CHEMIN_OPTIONS_ESSAI := "user://test_ordre_des_des/options_test.cfg"
const DOSSIER_REGIONS_ESSAI := "user://test_ordre_des_des/regions"

var echecs: Array[String] = []
var _valider: bool = false


## ==============================================================================
## L'ESPIONNE : LES MÊMES RÈGLES QUE LE JEU, QUI NOTENT LEUR NOM
## ==============================================================================
##
## ⚠️ ELLE NE CHANGE RIEN : chaque appel part ensuite à `super()`, donc les règles répondent exactement comme
## `ReglesD100`. La seule différence est une ligne écrite dans `appels`, dans l'ordre où les choses arrivent.
## ⚠️ ELLE N'ENREGISTRE QUE LES TROIS APPELS QUI NOUS INTÉRESSENT — la RM, la SR et les sauvegardes d'effet ne
## sont pas espionnées : leurs appels viendraient brouiller la liste sans rien apprendre sur l'ORDRE des jets.
class ReglesEspionnes extends ReglesD100:
	var appels: Array[String] = []

	func resoudre_capacite(
		attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null,
		defense_active: bool = false
	) -> ResultatAttaque:
		appels.append("resoudre_capacite")
		return super(attaquant, cible, capacite, defense_active)

	## ⚠️⚠️ C'EST `details_effet_secondaire` QU'IL FAUT ESPIONNER DEPUIS LE 20 DÉCEMBRE 2026 : la règle rend
	## maintenant TOUT ce que son jet a mesuré (le dé, les valeurs, le seuil, le verdict) — demande de l'auteur : « il
	## te suffit de modifier ce que rend resoudre_effet_secondaire en supplément d'un true/false » —, et le oui/non
	## n'en est plus qu'un champ. ⚠️ La couche appelle donc CE nom-là : garder l'espion sur l'ancien ne verrait plus
	## aucun appel, et l'essai d'ordre passerait en croyant que le second jet n'existe pas.
	## ⭐ Le nom enregistré ne change pas (`resoudre_effet_secondaire`) : c'est le jet dont parlent les assertions.
	func details_effet_secondaire(
		attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null
	) -> Dictionary:
		appels.append("resoudre_effet_secondaire")
		return super(attaquant, cible, capacite)

	## ⚠️⚠️ LA SIGNATURE DOIT SUIVRE CELLE DE LA RÈGLE (24 déc. 2026) : `element_effectif` a gagné un troisième
	## paramètre — `sans_lancer` — avec la règle du 24 déc. (« l'élément, lui, ne se demande pas en tirant un dé »,
	## voir ReglesD100.valeurs_degats). Un espion qui garderait l'ancienne signature ne compile plus, et ce fichier
	## entier disparaissait de la suite : c'est ce qui est arrivé.
	func element_effectif(
		attaquant: FicheEntite, capacite: FicheCapacite = null, sans_lancer: bool = false
	) -> GameConstants.TypeDegats:
		appels.append("element_effectif")
		return super(attaquant, capacite, sans_lancer)

	func le_jet_de_valeur() -> int:
		return appels.count("resoudre_capacite")

	func le_jet_secondaire() -> int:
		return appels.count("resoudre_effet_secondaire")


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Le joueur absent est remplacé : une ligne du journal ne se déroule que si quelqu'un la valide.
func _valider_les_journaux(combat: Node) -> void:
	_valider = true
	while _valider and is_instance_valid(combat):
		combat.validation_log_recue.emit()
		await get_tree().process_frame


func _creature(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## UN POUVOIR DU CLASSEUR MONTÉ POUR L'ESSAI : ses paramètres partent de `ParametresD100.normaux()`, la
## fabrique du jeu, et je ne change que ce qui compte ici. Aucune valeur du catalogue de l'auteur n'est citée.
## ⚠️ `element_de_l_arme` reste faux : aucun équipement n'est nécessaire, et rien ne dépend d'une arme.
func _pouvoir_du_classeur(nom: String, a_une_valeur: bool, a_un_second_jet: bool) -> FicheCapacite:
	var params := ParametresD100.normaux()
	params.porte_une_valeur = a_une_valeur
	params.secondaire = a_un_second_jet
	params.type_effet = GameConstants.Effect.HEAL
	params.cible_effet = GameConstants.EffectTarget.HP
	params.element_de_l_arme = false
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	# ⚠️ UNE CIBLE BIENVEILLANTE : c'est ce qui fait prendre à ce pouvoir le chemin de l'EFFET du classeur —
	# celui qui lance le jet de valeur — et non celui d'un coup hostile. C'est ce chemin-là qu'on espionne.
	cap.cible = GameConstants.Target.ALLY
	cap.parametres_d100 = params
	return cap


## ==============================================================================
## 1. L'ORDRE DES DEUX JETS DU CLASSEUR
## ==============================================================================

## ⭐⭐⭐ L'INVARIANT QUE LA BASCULE NE DOIT PAS CASSER : le SECOND jet (l'effet secondaire) tombe AVANT le jet
## de valeur, et le jet de valeur n'est lancé qu'UNE fois par cible.
##
## Pourquoi dans cet ordre, et pas dans l'autre : les deux jets sont deux tirages sur la même source de hasard.
## Les intervertir donnerait à la cible un autre jet secondaire, et au pouvoir une autre valeur — tout le combat
## qui suit serait décalé. C'est exactement ce que le remaniement pourrait casser sans qu'on le voie.
func test_un_pouvoir_a_deux_jets_les_lance_dans_cet_ordre() -> void:
	_debut("Un pouvoir à deux jets les lance dans cet ordre, et un seul jet de valeur")

	var combat: Node = await _monter_un_combat(
		"Pouvoir à deux jets", _pouvoir_du_classeur("Malédiction du classeur", true, true)
	)
	if combat == null:
		_fin("Un pouvoir à deux jets les lance dans cet ordre, et un seul jet de valeur")
		return

	var espionnes: ReglesEspionnes = combat.regles
	_egal(espionnes.le_jet_secondaire(), 1, "Le second jet a bien été lancé, une fois")
	_egal(espionnes.le_jet_de_valeur(), 1, "Le jet de valeur a été lancé, et UNE SEULE fois")

	var position_secondaire: int = espionnes.appels.find("resoudre_effet_secondaire")
	var position_valeur: int = espionnes.appels.find("resoudre_capacite")
	_verifier(
		position_secondaire >= 0 and position_valeur >= 0,
		"Les deux jets sont passés par les règles"
	)
	_verifier(
		position_secondaire < position_valeur,
		"⚠️ LE SECOND JET TOMBE AVANT LE JET DE VALEUR (ordre observé : %s)" % str(espionnes.appels)
	)

	await _rendre_tout(combat)
	_fin("Un pouvoir à deux jets les lance dans cet ordre, et un seul jet de valeur")


## ⭐⭐ ET UN POUVOIR SANS VALEUR NE LANCE AUCUN JET DE VALEUR : c'est ce que dit `porte_une_valeur` — un état
## infligé, une mort subite ou une délivrance n'ont pas de colonne de dégâts, donc rien à calculer. S'il en
## lançait un, il consommerait un tirage que le classeur n'a jamais demandé.
func test_un_pouvoir_sans_valeur_ne_lance_aucun_jet_de_valeur() -> void:
	_debut("Un pouvoir sans valeur ne lance aucun jet de valeur")

	var combat: Node = await _monter_un_combat(
		"Pouvoir sans valeur", _pouvoir_du_classeur("Délivrance du classeur", false, false)
	)
	if combat == null:
		_fin("Un pouvoir sans valeur ne lance aucun jet de valeur")
		return

	var espionnes: ReglesEspionnes = combat.regles
	_egal(espionnes.le_jet_de_valeur(), 0, "Aucun jet de valeur n'a été lancé pour un pouvoir sans valeur")
	_egal(
		espionnes.appels.count("element_effectif"), 0,
		"…et aucun élément n'a été cherché : il n'y a pas d'effet à habiller"
	)

	await _rendre_tout(combat)
	_fin("Un pouvoir sans valeur ne lance aucun jet de valeur")


## ==============================================================================
## MONTER ET RENDRE LE COMBAT
## ==============================================================================

## Monte le vrai écran de combat, avec un pouvoir du classeur armé et prêt à partir, et les règles ESPIONNÉES
## en place. Rend `null` si le combat refuse de se monter (l'essai le dira alors franchement plutôt que de
## faire semblant).
func _monter_un_combat(nom_equipe: String, pouvoir: FicheCapacite) -> Node:
	# ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT DÉTOURNÉS AVANT TOUT LE RESTE : ce combat ne doit toucher ni la
	# partie de l'auteur, ni son fichier d'options, ni ses régions.
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES_ESSAI
	GameState.slot_actuel = 8
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS_ESSAI

	var heros := _creature("Lanceur d'essai", 30)
	var bete := _creature("Bête d'essai", 40)

	var equipe := GameState.creer_equipe(nom_equipe)
	GameState.ajouter_membre(equipe, heros)
	GameState.definir_equipe_active(equipe)
	var rencontre: Array[Dictionary] = [{"fiche": bete, "quantite": 1, "distance": 1}]
	GameState.rencontre_en_cours = rencontre
	# ⚠️ SANS EMBUSCADE : sinon le combat joue son premier tour tout seul.
	var surprise_du_joueur := GameState.attaque_surprise_enabled
	GameState.attaque_surprise_enabled = false

	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	_valider_les_journaux(combat)
	add_child(combat)
	await get_tree().process_frame

	GameState.attaque_surprise_enabled = surprise_du_joueur

	# ⭐ L'ESPIonne PREND LA PLACE DES RÈGLES : elle EST ReglesD100, donc le combat ne s'aperçoit de rien.
	var espionnes := ReglesEspionnes.new()
	combat.regles = espionnes

	var creature: FicheEntite = combat.groupes_ennemis[0].get_premier_vivant()
	if creature == null:
		push_error("Le combat d'essai n'a pas de créature : le montage a échoué")
		return null

	var cibles: Array[FicheEntite] = [creature]
	heros.capacites_innées.append(pouvoir)
	combat.ordres_joueurs[heros] = {
		"type": "CAPACITE",
		"capacite": pouvoir,
		"objet": null,
		"cibles": cibles,
		"groupe_cible": combat.groupes_ennemis[0],
		"niveau_slot": 0,
	}
	await combat._resoudre_action_joueur(heros)
	_valider = false
	return combat


## ⚠️ CE QUI EST PRÊTÉ EST RENDU — et le combat libéré, pour qu'un second essai puisse monter le sien.
func _rendre_tout(combat: Node) -> void:
	if is_instance_valid(combat):
		combat.queue_free()
	GameState.dossier_sauvegardes = _sauvegardes_du_joueur
	GameState.slot_actuel = _slot_du_joueur
	GameState.equipe_active = _equipe_du_joueur
	GameState.rencontre_en_cours = _rencontre_du_joueur
	Options.chemin = _options_du_joueur
	DefinitionsRegions.dossier_regions = _regions_du_joueur
	await get_tree().process_frame


var _sauvegardes_du_joueur: String = ""
var _slot_du_joueur: int = 0
var _equipe_du_joueur: PartyData = null
var _rencontre_du_joueur: Array[Dictionary] = []
var _options_du_joueur: String = ""
var _regions_du_joueur: String = ""


## ⚠️ L'ÉTAT DU JOUEUR EST PRIS ICI, AVANT QUE QUOI QUE CE SOIT NE LE MODIFIE — et rendu en fin d'essai.
func _ready() -> void:
	_sauvegardes_du_joueur = GameState.dossier_sauvegardes
	_slot_du_joueur = GameState.slot_actuel
	_equipe_du_joueur = GameState.equipe_active
	_rencontre_du_joueur = GameState.rencontre_en_cours
	_options_du_joueur = Options.chemin
	_regions_du_joueur = DefinitionsRegions.dossier_regions
