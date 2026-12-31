extends Node

## LES PV ACTUELS RESTENT SOUS LEUR MAXIMUM QUAND LA CONSTITUTION BAISSE.
##
## Demande de l'auteur : « quand la constitution diminue, le recalcul des pvmax est bon mais les pv actuels
## peuvent alors dépasser le maximum ». Le maximum se calcule à la demande (Constitution, objets, états,
## dons — voir FicheEntite.get_pv_max_totale), donc la baisse du plafond ne touchait pas `pv_actuels` :
## un héros plein finissait à « 23 / 20 ».
##
## Ce que ce fichier verrouille :
##  • un état (malédiction ou maladie qui ronge) qui baisse la Constitution ramène les PV actuels sous le
##    nouveau maximum ;
##  • retirer ou laisser expirer un état qui relevait la Constitution (ou un objet, ou une base) fait de
##    même, sans soigner pour autant ;
##  • les PV TEMPORAIRES restent un emprunt : eux seuls ont le droit de dépasser le maximum, et le plafond
##    effectif est le maximum PLUS l'emprunt en cours.
##
## ⚠️ Aucune donnée du catalogue n'est recopiée : la classe est empruntée au catalogue du projet et rendue
## à la fin (copie dont on ne règle que `pv_bonus_constitution`), et les états sont FABRIQUÉS pour l'essai.

var echecs: Array[String] = []

const CON_DE_DEPART: int = 16
const PV_MAX_DE_BASE: int = 20


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


## Emprunte une classe du projet et lui accorde la part de Constitution dans les PV (`pv_bonus_constitution`),
## exactement comme test_configuration_partie : l'essai ne dépend pas du réglage de la classe du jour.
## Rend `{ "id": GameConstants.Classes, "ancienne": DefinitionClasse }` ou un dictionnaire vide.
func _preter_une_classe_qui_compte_la_constitution() -> Dictionary:
	var classes := DefinitionsPersonnage.get_classes_du_systeme()
	if classes.is_empty():
		return {}
	var id_classe: GameConstants.Classes = classes[0].id
	var ancienne := DefinitionsPersonnage.get_classe(id_classe)
	if ancienne == null:
		return {}
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.pv_bonus_constitution = true
	DefinitionsPersonnage._classes[id_classe] = fabriquee
	return { "id": id_classe, "ancienne": ancienne }


func _rendre_la_classe(pret: Dictionary) -> void:
	if pret.is_empty():
		return
	DefinitionsPersonnage._classes[pret["id"]] = pret["ancienne"]


func _fiche(id_classe: GameConstants.Classes) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Cobaye"
	fiche.classe = id_classe
	fiche.level = 1
	fiche.constitution = CON_DE_DEPART
	fiche.pv_max = PV_MAX_DE_BASE
	fiche.arriver_plein()
	return fiche


func _curse_de_constitution(valeur: int, chaque_tour: bool = false) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.CURSE
	effet.cible_stat = GameConstants.EffectTarget.CON
	effet.formule = str(valeur)
	effet.declencher_chaque_tour = chaque_tour
	return effet


func _boost_de_constitution(valeur: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.CON
	effet.formule = str(valeur)
	return effet


## ==============================================================================
## 1. UNE MALÉDICTION QUI BAISSE LA CONSTITUTION RAMÈNE LES PV ACTUELS SOUS LE MAXIMUM
## ==============================================================================

func test_une_baisse_de_constitution_ramene_les_pv_sous_le_maximum() -> void:
	_debut("Une baisse de Constitution ramène les PV actuels sous le nouveau maximum")
	var pret := _preter_une_classe_qui_compte_la_constitution()
	_verifier(not pret.is_empty(), "Le catalogue du projet fournit une classe pour l'essai")
	if pret.is_empty():
		_fin("Une baisse de Constitution ramène les PV actuels sous le nouveau maximum")
		return
	var fiche := _fiche(pret["id"])
	var max_avant := fiche.get_pv_max_totale()
	_verifier(max_avant > fiche.pv_max, "La Constitution compte dans le maximum (%d pour une base de %d)" % [max_avant, fiche.pv_max])
	_egal(fiche.pv_actuels, max_avant, "La fiche d'essai part pleine")

	# 1. Une malédiction qui retire 6 de Constitution fait tomber le modificateur de +3 à 0.
	fiche.ajouter_etat("Malédiction d'essai", _curse_de_constitution(6), 6, 10)
	var max_apres := fiche.get_pv_max_totale()
	_verifier(max_apres < max_avant, "La malédiction fait bien baisser le maximum (%d → %d)" % [max_avant, max_apres])
	_egal(fiche.pv_actuels, max_apres, "Les PV actuels sont ramenés au nouveau maximum")

	# 2. La levée rend le maximum, sans rendre les PV perdus (on ne se soigne pas en dissipant).
	fiche.dissiper_les_etats()
	_egal(fiche.get_pv_max_totale(), max_avant, "La levée rend le maximum d'avant")
	_verifier(fiche.pv_actuels <= fiche.get_pv_max_totale(), "Les PV actuels ne dépassent jamais le maximum rendu")
	_egal(fiche.pv_actuels, max_apres, "La levée ne soigne pas les PV perdus")

	# 3. Un RENFORT de Constitution qui expire fait aussi baisser le plafond : plein sous le renfort, on
	#    doit retomber sur l'ancien maximum, pas rester au-dessus.
	fiche.arriver_plein()
	fiche.ajouter_etat("Bénédiction d'essai", _boost_de_constitution(4), 4, 10)
	var max_renforce := fiche.get_pv_max_totale()
	_verifier(max_renforce > max_avant, "Le renfort fait monter le maximum (%d → %d)" % [max_avant, max_renforce])
	fiche.arriver_plein()
	_egal(fiche.pv_actuels, max_renforce, "Plein sous le renfort")
	fiche.dissiper_les_etats()
	_egal(fiche.get_pv_max_totale(), max_avant, "La fin du renfort rend le maximum d'avant")
	_egal(fiche.pv_actuels, max_avant, "…et ramène les PV actuels à ce maximum")

	# 4. Une maladie qui ronge la Constitution à chaque tour : le tic baisse le maximum ET borne les PV.
	fiche.arriver_plein()
	var max_avant_tic := fiche.get_pv_max_totale()
	fiche.ajouter_etat("Maladie d'essai", _curse_de_constitution(2, true), 0, 10)
	fiche.traiter_debut_tour()
	var max_apres_tic := fiche.get_pv_max_totale()
	_verifier(max_apres_tic < max_avant_tic, "Le tic qui ronge fait baisser le maximum (%d → %d)" % [max_avant_tic, max_apres_tic])
	_egal(fiche.pv_actuels, max_apres_tic, "Après le tic, les PV actuels sont au nouveau maximum")

	_rendre_la_classe(pret)
	_fin("Une baisse de Constitution ramène les PV actuels sous le nouveau maximum")


## ==============================================================================
## 2. OBJET RETIRÉ, CARACTÉRISTIQUE DE BASE BAISSÉE : MÊME RÈGLE
## ==============================================================================

func test_objet_et_caracteristique_de_base() -> void:
	_debut("Retirer un objet ou baisser une caractéristique de base borne aussi les PV actuels")
	var pret := _preter_une_classe_qui_compte_la_constitution()
	_verifier(not pret.is_empty(), "Le catalogue du projet fournit une classe pour l'essai")
	if pret.is_empty():
		_fin("Retirer un objet ou baisser une caractéristique de base borne aussi les PV actuels")
		return

	# 1. Un objet porté qui donne +2 de Constitution : équipé puis retiré.
	var fiche := _fiche(pret["id"])
	var max_sans_objet := fiche.get_pv_max_totale()
	var objet := FicheItem.new()
	objet.nom = "Objet d'essai"
	objet.emplacement = GameConstants.SlotType.TORSE
	objet.bonus_constitution = 2
	fiche.inventaire.append(objet)
	var equipe := fiche.equiper_item(objet)
	_verifier(bool(equipe.get("succes", false)), "L'objet d'essai s'équipe (%s)" % str(equipe.get("message", "")))
	var max_avec_objet := fiche.get_pv_max_totale()
	_verifier(max_avec_objet > max_sans_objet, "L'objet fait monter le maximum (%d → %d)" % [max_sans_objet, max_avec_objet])
	fiche.arriver_plein()
	_egal(fiche.pv_actuels, max_avec_objet, "Plein avec l'objet")
	fiche.desequiper_slot(GameConstants.SlotType.TORSE, true)
	_egal(fiche.get_pv_max_totale(), max_sans_objet, "Le retrait de l'objet rend le maximum d'avant")
	_egal(fiche.pv_actuels, max_sans_objet, "…et ramène les PV actuels à ce maximum")

	# 2. Une caractéristique de base baissée (le « − » de l'atelier de combattant passe par là).
	fiche.arriver_plein()
	var max_avant := fiche.get_pv_max_totale()
	fiche._ajouter_stat_base("constitution", -6)
	var max_apres := fiche.get_pv_max_totale()
	_verifier(max_apres < max_avant, "Baisser la Constitution de base fait baisser le maximum (%d → %d)" % [max_avant, max_apres])
	_egal(fiche.pv_actuels, max_apres, "Les PV actuels suivent sous le nouveau maximum")

	_rendre_la_classe(pret)
	_fin("Retirer un objet ou baisser une caractéristique de base borne aussi les PV actuels")


## ==============================================================================
## 3. LES PV TEMPORAIRES RESTENT UN EMPRUNT QUI DÉPASSE LE MAXIMUM
## ==============================================================================

func test_les_pv_temporaires_ne_sont_pas_avalés_par_la_borne() -> void:
	_debut("La borne laisse l'emprunt de PV temporaires au-dessus du maximum")
	var pret := _preter_une_classe_qui_compte_la_constitution()
	_verifier(not pret.is_empty(), "Le catalogue du projet fournit une classe pour l'essai")
	if pret.is_empty():
		_fin("La borne laisse l'emprunt de PV temporaires au-dessus du maximum")
		return
	var fiche := _fiche(pret["id"])
	var max_avant := fiche.get_pv_max_totale()
	var emprunt := 5
	fiche.ajouter_pv_temporaires(emprunt, "Emprunt d'essai", 3)
	_egal(fiche.get_pv_temporaires(), emprunt, "L'emprunt est inscrit")

	fiche.ajouter_etat("Malédiction d'essai", _curse_de_constitution(6), 6, 10)
	var max_apres := fiche.get_pv_max_totale()
	_verifier(max_apres < max_avant, "La malédiction fait bien baisser le maximum (%d → %d)" % [max_avant, max_apres])
	_egal(
		fiche.pv_actuels,
		max_apres + emprunt,
		"Les PV temporaires restent dus : maximum réduit + emprunt"
	)
	_verifier(
		fiche.pv_actuels > fiche.get_pv_max_totale(),
		"…et eux seuls ont le droit de dépasser le maximum"
	)
	_egal(fiche.get_pv_temporaires(), emprunt, "L'emprunt n'a pas été avalé par la borne")

	_rendre_la_classe(pret)
	_fin("La borne laisse l'emprunt de PV temporaires au-dessus du maximum")
