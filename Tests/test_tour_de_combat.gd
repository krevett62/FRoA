extends Node

## ⭐⭐⭐ UNE MANCHE DE COMBAT NE S'OUVRE QU'UNE FOIS, ET TOUT LE MONDE Y AGIT
## (voir Combat.planification_ouverte, Combat.demarrer_phase_planification et Combat.executer_tour_complet.)
##
## Ce que l'auteur a vu, et qui a motivé cette suite : « il y a des moments où les personnages ne
## réalisent pas d'action, parfois seulement 1 ou 2 agit et le tour se termine ». Le journal montrait la
## planification complète — chaque héros avait bien reçu son ordre — puis une manche où quelques-uns
## seulement se manifestaient, et le round était annoncé deux fois.
##
## LA CAUSE, et c'est ce que le premier test épingle : un combat NEUF a déjà `etat_actuel = PLANIFICATION`
## (c'est la valeur 0 de l'énuméré) et son menu est construit d'avance. Pendant que le journal d'entrée
## défile — l'identification des créatures, qu'on attend ligne à ligne — le joueur pouvait donc DÉJÀ
## poser ses ordres. Si le dernier tombait avant la fin de ce journal, la manche partait toute seule, et
## `demarrer_phase_planification()`, arrivant juste après, EFFAÇAIT les ordres en pleine boucle : les
## combattants pas encore passés ne faisaient plus rien de la manche.
##
## ⚠️⚠️ LE JOURNAL D'ENTRÉE EST DONC GELÉ DANS LE PREMIER TEST, et c'est ce qui rend la vérification
## certaine : on ne valide AUCUNE ligne (le joueur absent ne clique pas), le combat s'arrête sur la
## première — état PLANIFICATION, menu affiché si rien ne le cache — et on essaie d'y poser un ordre. Un
## test ne dépend jamais d'une course de trames.
##
## ⚠️ ON PASSE PAR LES VRAIS GESTIONNAIRES D'INTERFACE, un par un et dans l'ordre de l'équipe : Combat.
## _on_btn_attaquer_pressed, _on_btn_magie_pressed + _on_sort_selectionne, _on_btn_objet_pressed +
## _on_objet_selectionne, puis le clic sur le groupe ennemi (_on_slot_monstre_input) — EXACTEMENT le
## chemin d'un joueur. Un ordre posé directement dans `ordres_joueurs` ne prouverait rien : c'est la
## planification qui est en cause (son ouverture, et l'état reporté d'un héros au suivant).
##
## L'ARBITRE EST LE JOURNAL, et il compte : un héros qui agit écrit son nom dans une ligne d'action (voir
## executer_et_annoncer_salve et Combat._ligne_de_capacite), un héros qui ne fait rien n'écrit rien. On
## compte donc les mentions de chaque nom AVANT la manche (la planification en écrit déjà) et APRÈS.
##
## ⚠️ LE HASARD N'Y A AUCUNE PART : aucune attaque surprise, et le témoin a assez de points de vie pour
## que personne ne meure — un mort serait sauté, et le test prendrait une manche ratée pour une réussite.
##
## ⚠️ CE QUI EST PRÊTÉ EST RENDU : les trois chemins d'écriture, l'équipe active, la rencontre et le
## réglage de l'embuscade. L'horloge de partie (GameState.temps) n'est pas touchée : aucune règle d'ici
## ne la lit.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"

const DOSSIER_SAUVEGARDES_ESSAI := "user://test_tour_combat/sauvegardes"
const CHEMIN_OPTIONS_ESSAI := "user://test_tour_combat/options_test.cfg"
const DOSSIER_REGIONS_ESSAI := "user://test_tour_combat/regions"

## Assez de points de vie pour que personne ne meure pendant l'essai.
const PV_DU_TEMOIN := 400

var echecs: Array[String] = []
var _valider: bool = false

## Ce que la partie a prêté à l'essai (voir _prete_les_globals / _rendre_les_globals).
var _prete: Dictionary = {}
## Le monde monté par _monter_le_combat.
var _monde: Dictionary = {}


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


## Le joueur absent est remplacé : chaque ligne du journal se déroule toute seule.
func _valider_les_journaux(combat: Node) -> void:
	_valider = true
	while _valider and is_instance_valid(combat):
		combat.validation_log_recue.emit()
		await get_tree().process_frame


func _lire_le_journal(combat: Node) -> String:
	if combat.rich_log == null:
		return ""
	return combat.rich_log.get_parsed_text()


## ⚠️ Des COMPTES, jamais des rangs : le journal peut être tronqué par le haut quand il se remplit, et
## une position deviendrait fausse sans prévenir.
func _mentions(texte: String, motif: String) -> int:
	return texte.count(motif)


## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT DÉTOURNÉS AVANT TOUT LE RESTE, comme dans toutes les suites du
## projet : cet essai ne doit toucher ni la partie de l'auteur, ni son fichier d'options, ni ses régions.
func _prete_les_globals() -> void:
	_prete = {
		"sauvegardes": GameState.dossier_sauvegardes,
		"slot": GameState.slot_actuel,
		"options": Options.chemin,
		"regions": DefinitionsRegions.dossier_regions,
		"equipe": GameState.equipe_active,
		"rencontre": GameState.rencontre_en_cours,
		"surprise": GameState.attaque_surprise_enabled,
	}
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES_ESSAI
	GameState.slot_actuel = 8
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS_ESSAI
	# ⚠️ SANS EMBUSCADE : sinon le combat joue sa première manche tout seul.
	GameState.attaque_surprise_enabled = false


func _rendre_les_globals() -> void:
	if _prete.is_empty():
		return
	GameState.equipe_active = _prete["equipe"]
	GameState.rencontre_en_cours = _prete["rencontre"]
	GameState.attaque_surprise_enabled = _prete["surprise"]
	GameState.dossier_sauvegardes = _prete["sauvegardes"]
	GameState.slot_actuel = _prete["slot"]
	Options.chemin = _prete["options"]
	DefinitionsRegions.dossier_regions = _prete["regions"]
	_prete = {}


func _creature(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Un pouvoir de combat nu : sans emplacement à payer, un héros de laboratoire peut le lancer tel quel.
func _sort_offensif(nom: String) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	cap.portee = GameConstants.Distance.CLOSE
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "7"
	cap.effets.append(effet)
	return cap


## Un consommable qui porte un pouvoir, comme une fiole : il ne s'équipe pas, il reste au sac (voir
## FicheEntite.get_utilisations_disponibles).
func _consommable(nom: String, sort: FicheCapacite) -> FicheItem:
	var objet := FicheItem.new()
	objet.id = nom.to_snake_case()
	objet.nom = nom
	objet.type = GameConstants.TypeItem.CONSOMMABLE
	objet.capacite_utilisation.append(sort)
	return objet


## Un clic gauche sur un groupe ennemi, tel que le Combat le reçoit.
func _clic_de_souris() -> InputEventMouseButton:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	return clic


## Le premier emplacement occupé par un groupe ennemi vivant.
func _slot_du_groupe(combat: Node) -> int:
	for i in range(combat.slot_vers_groupe.size()):
		var groupe: GroupeEnnemis = combat.slot_vers_groupe[i]
		if groupe != null and not groupe.est_elimine():
			return i
	return -1


## Monte trois héros — un attaquant, un lanceur, un porteur d'objet, dans cet ordre — contre un seul
## groupe ennemi. La manche N'EST PAS ouverte par cette fonction : c'est le test qui décide quand, et
## c'est justement ce qu'il éprouve.
##
## ⚠️ Le journal d'entrée n'est PAS validé ici : rien n'appelle _valider_les_journaux. Le combat s'arrête
## donc sur sa première ligne, et l'écran reste dans l'état exact où le joueur arrive : celui d'avant la
## manche.
func _monter_le_combat() -> void:
	var guerrier := _creature("Guerrier", 40)
	var mage := _creature("Mage", 30)
	mage.classe = GameConstants.Classes.MAGE
	var sort := _sort_offensif("Projectile magique")
	mage.capacites_innées.append(sort)
	var alchimiste := _creature("Alchimiste", 30)
	var fiole := _consommable("Fiole incendiaire", _sort_offensif("Feu grégeois"))
	alchimiste.inventaire.append(fiole)

	var temoin := _creature("Témoin", PV_DU_TEMOIN)
	var rencontre: Array[Dictionary] = [{"fiche": temoin, "quantite": 1, "distance": 1}]
	var equipe := GameState.creer_equipe("Essai de la manche")
	GameState.ajouter_membre(equipe, guerrier)
	GameState.ajouter_membre(equipe, mage)
	GameState.ajouter_membre(equipe, alchimiste)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = rencontre

	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	_monde = {
		"combat": combat,
		"guerrier": guerrier,
		"mage": mage,
		"sort": sort,
		"alchimiste": alchimiste,
		"fiole": fiole,
		"temoin": temoin,
		"equipe": equipe,
	}


## Les ordres des trois héros, par les VRAIS gestionnaires de l'interface, dans l'ordre de l'équipe.
## Rend le nombre d'ordres effectivement enregistrés : c'est le juge du test qui appelle.
func _donner_les_ordres_par_l_interface() -> int:
	var combat: Node = _monde["combat"]
	var slot := _slot_du_groupe(combat)
	if slot < 0:
		echecs.append("Aucun groupe ennemi à cibler : le combat ne s'est pas monté")
		return 0
	# 1. Le guerrier frappe : une seule cible à portée, elle est choisie pour lui.
	combat._on_btn_attaquer_pressed()
	# 2. Le mage choisit un sort, puis le groupe ennemi.
	combat._on_btn_magie_pressed()
	combat._on_sort_selectionne(_monde["sort"])
	combat._on_slot_monstre_input(_clic_de_souris(), slot)
	# 3. L'alchimiste sert sa fiole — le MÊME chemin que la liste d'objets — puis le groupe ennemi.
	combat._on_btn_objet_pressed()
	combat._on_objet_selectionne(_monde["fiole"], _monde["fiole"].capacite_utilisation[0])
	combat._on_slot_monstre_input(_clic_de_souris(), slot)
	return combat.ordres_joueurs.size()


## ==============================================================================
## 1. AUCUN ORDRE AVANT QUE LA MANCHE NE SOIT OUVERTE
## ==============================================================================

## ⚠️⚠️ LE JOURNAL D'ENTRÉE EST GELÉ : aucune ligne n'est validée, le combat s'arrête donc sur la
## première — l'identification de la créature — et c'est LÀ qu'on essaie de jouer, comme un joueur qui
## clique vite. Avant le branchement, cet ordre était bel et bien accepté : c'est ce qui a produit le
## tour joué à moitié.
func test_le_combat_n_accepte_pas_d_ordre_avant_de_commencer() -> void:
	_debut("Un ordre posé pendant le journal d'entrée est refusé (et le menu est caché)")

	_prete_les_globals()
	_monter_le_combat()
	var combat: Node = _monde["combat"]

	# ⚠️ On entre en scène SANS valider : le combat reste sur sa première ligne de journal.
	add_child(combat)
	await get_tree().process_frame

	# L'écran tel que le joueur le trouve : rien n'a commencé.
	_egal(combat.compteur_round, 0, "Aucune manche n'a encore été ouverte")
	var menu: Control = combat.get("menu_commandes")
	_verifier(menu != null, "Le menu des commandes existe (sinon le test ne dit rien)")
	if menu != null:
		_verifier(not menu.visible, "Le menu des commandes est caché pendant le journal d'entrée")

	# ⭐⭐ LA QUESTION : le combat accepte-t-il un ordre AVANT d'avoir commencé ?
	var ordres_acceptes := _donner_les_ordres_par_l_interface()
	_egal(ordres_acceptes, 0, "Aucun des trois ordres n'est accepté avant l'ouverture de la manche")

	# Le journal d'entrée se vide enfin : la manche s'ouvre pour de bon.
	_valider_les_journaux(combat)
	for _i in range(600):
		if _lire_le_journal(combat).contains("Choisir l'action de %s" % _monde["guerrier"].nom):
			break
		await get_tree().process_frame

	_verifier(
		_lire_le_journal(combat).contains("Choisir l'action de %s" % _monde["guerrier"].nom),
		"Une fois le journal d'entrée lu, la manche s'ouvre et le premier héros est interrogé"
	)

	_valider = false
	combat.queue_free()
	_rendre_les_globals()

	_fin("Un ordre posé pendant le journal d'entrée est refusé (et le menu est caché)")


## ⭐⭐ UN CLIC SUR UN PORTRAIT DE HÉROS N'A QU'UN SEUL CHEMIN (défaut corrigé le 10 déc. 2026) : la scène
## branchait `pressed` — le portrait EST un `Button` — **puis** `gui_input` HORS du `if` (le `#else:` de
## la ligne suivante était commenté). Les deux appelaient le même geste, et seule la garde de mode
## empêchait le doublon : un ordre posé deux fois de suite dans la même manche.
## On ne garde donc que `gui_input`, et c'est le bon choix pour une raison de fond : il est le SEUL à
## porter AUSSI le clic droit (la fiche du héros, voir `_on_hero_portrait_input`).
func test_un_clic_sur_un_portrait_n_a_qu_un_chemin() -> void:
	_debut("Un portrait de héros ne reçoit le clic qu'une fois")

	_prete_les_globals()
	_monter_le_combat()
	var combat: Node = _monde["combat"]
	add_child(combat)
	await get_tree().process_frame

	var portraits := 0
	for i in range(6):
		var portrait: Control = combat.get_node_or_null("ZoneEquipe/Hero%d" % i)
		if portrait == null:
			continue
		portraits += 1
		var chemins := portrait.gui_input.get_connections().size()
		if portrait is BaseButton:
			chemins += (portrait as BaseButton).pressed.get_connections().size()
		_egal(chemins, 1, "%s : un seul chemin de clic" % portrait.name)
		_egal(
			portrait.gui_input.get_connections().size(), 1,
			"%s : c'est `gui_input` (lui seul porte aussi le clic droit)" % portrait.name
		)
	_verifier(portraits > 0, "La scène a bien des portraits de héros (sinon ce test ne dit rien)")

	combat.queue_free()
	_rendre_les_globals()
	_fin("Un portrait de héros ne reçoit le clic qu'une fois")


## ==============================================================================
## 2. LA MANCHE FAIT AGIR TOUT LE MONDE
## ==============================================================================

## Trois héros, trois façons de donner un ordre, un seul témoin : chacun des trois doit se manifester
## dans la manche qui suit.
##
## ⚠️ Les ordres sont d'abord donnés TROP TÔT — c'est la faute de l'auteur, reproduite ici — puis
## redonnés quand le combat interroge vraiment. Avant le branchement, les premiers étaient acceptés : la
## manche partait toute seule, et la planification qui suivait effaçait les ordres en pleine boucle, si
## bien que le mage et l'alchimiste n'agissaient jamais.
func test_chaque_heros_agit_a_son_tour() -> void:
	_debut("Un tour de combat fait agir les trois héros, quel que soit l'ordre choisi")

	_prete_les_globals()
	_monter_le_combat()
	var combat: Node = _monde["combat"]
	var guerrier: FicheEntite = _monde["guerrier"]
	var mage: FicheEntite = _monde["mage"]
	var alchimiste: FicheEntite = _monde["alchimiste"]

	add_child(combat)
	await get_tree().process_frame

	# --- D'ABORD TROP TÔT : ces ordres n'ont pas lieu d'être ---
	_donner_les_ordres_par_l_interface()
	_egal(combat.ordres_joueurs.size(), 0, "Les ordres trop tôt sont refusés")

	# --- PUIS QUAND LE COMBAT LE DEMANDE VRAIMENT ---
	_valider_les_journaux(combat)
	for _i in range(600):
		if _lire_le_journal(combat).contains("Choisir l'action de %s" % guerrier.nom):
			break
		await get_tree().process_frame

	_egal(
		_donner_les_ordres_par_l_interface(), 3,
		"Les trois ordres sont enregistrés quand la manche est ouverte"
	)
	# Ce que chaque ordre dit : le test ne vaut rien si les trois se ressemblent.
	_egal(combat.ordres_joueurs.get(guerrier, {}).get("type", ""), "ATTAQUE",
		"…le premier est une attaque")
	_egal(combat.ordres_joueurs.get(mage, {}).get("type", ""), "CAPACITE",
		"…le deuxième est un sort")
	_egal(combat.ordres_joueurs.get(alchimiste, {}).get("type", ""), "CAPACITE",
		"…le troisième est un objet")
	_egal(
		combat.ordres_joueurs.get(alchimiste, {}).get("objet", null), _monde["fiole"],
		"…et l'objet qui paiera est bien la fiole, et non ce qui traînait d'un héros précédent"
	)

	# --- CE QUE LE JOURNAL DISAIT AVANT LA MANCHE ---
	var avant := _lire_le_journal(combat)
	var mentions_avant := {
		guerrier.nom: _mentions(avant, guerrier.nom),
		mage.nom: _mentions(avant, mage.nom),
		alchimiste.nom: _mentions(avant, alchimiste.nom),
	}
	var rounds_avant := _mentions(avant, "Round")

	# --- LA MANCHE SE DÉROULE TOUTE SEULE (le joueur absent valide chaque ligne) ---
	for _i in range(600):
		if combat.etat_actuel == combat.EtatCombat.PLANIFICATION and combat.compteur_round > 1:
			break
		await get_tree().process_frame

	_valider = false
	var apres := _lire_le_journal(combat)

	# --- CE QUE LA MANCHE A CHANGÉ ---
	for heros in [guerrier, mage, alchimiste]:
		var avant_nombre: int = int(mentions_avant[heros.nom])
		var apres_nombre := _mentions(apres, heros.nom)
		_verifier(
			apres_nombre > avant_nombre,
			"%s agit pendant la manche (mentions avant : %d, après : %d)" % [
				heros.nom, avant_nombre, apres_nombre
			]
		)
	_egal(_mentions(apres, "Round"), rounds_avant + 1,
		"Une seule manche a été jouée : la suivante est annoncée une fois, et une seule")

	combat.queue_free()
	_rendre_les_globals()

	_fin("Un tour de combat fait agir les trois héros, quel que soit l'ordre choisi")


## ==============================================================================
## 3. UNE LIGNE DE JOURNAL ATTEND SON CLIC, QUEL QUE SOIT L'ÉTAT
## ==============================================================================

## ⭐⭐⭐ LE BLOCAGE SIGNALÉ PAR L'AUTEUR (10 déc. 2026) : « le combat bloque au démarrage juste après la
## tentative d'identification d'un monstre ». La phrase d'identification est la PREMIÈRE ligne de journal
## qui attend son clic, et elle part AVANT la première manche : l'état est donc encore PLANIFICATION.
## Or le clic n'était pris en compte qu'en EXECUTION (voir Combat._input) — cette attente ne se fermait
## donc jamais, et le combat restait figé sur la phrase, le panneau « clic pour continuer » affiché.
##
## ⚠️ LE CLIC EST VRAI : on construit l'InputEventMouseButton et on le donne à `_input`, comme Godot le
## fait. Lire `en_attente_validation` sans cliquer ne prouverait pas que le joueur peut continuer.
##
## ⚠️ ET LE COMBAT DOIT REPARTIR : ce n'est pas l'attente seule qui compte, c'est la suite du déroulé —
## le test attend que le journal change, ou que la manche s'ouvre enfin.
func test_le_clic_ferme_une_ligne_attendue_avant_la_manche() -> void:
	_debut("Le clic ferme la ligne de journal même si la manche n'est pas ouverte")

	_prete_les_globals()
	_monter_le_combat()
	var combat: Node = _monde["combat"]

	# ⚠️ On entre en scène SANS valider : le combat s'arrête sur sa première ligne, comme chez l'auteur.
	add_child(combat)
	await get_tree().process_frame

	_egal(combat.etat_actuel, combat.EtatCombat.PLANIFICATION,
		"La manche n'est pas encore ouverte : l'état est PLANIFICATION")
	_verifier(combat.en_attente_validation,
		"Une ligne de journal attend son clic (sinon ce test ne dit rien)")
	var journal_avant := _lire_le_journal(combat)

	# LE GESTE DU JOUEUR.
	combat._input(_clic_de_souris())

	_verifier(not combat.en_attente_validation, "Le clic ferme l'attente, même hors de la manche")
	var suite := false
	for _i in range(120):
		await get_tree().process_frame
		if _lire_le_journal(combat) != journal_avant:
			suite = true
			break
	_verifier(suite, "…et le déroulé repart : le combat n'est plus figé sur la première phrase")

	_valider = false
	combat.queue_free()
	_rendre_les_globals()

	_fin("Le clic ferme la ligne de journal même si la manche n'est pas ouverte")

## ==============================================================================
## 4. LE JOURNAL CLASSIQUE NE NOMME PAS CE QU'ON N'A PAS IDENTIFIÉ
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (18 déc. 2026) : « quand elle est ratée, on ne connaît pas le nom réel du monstre,
## mais c'est son nom réel qui s'affiche dans le journal ».
##
## Ce qu'on éprouve : au rang 0 du bestiaire (l'identification a raté), AUCUNE ligne du journal du combat
## classique ne laisse passer le vrai nom — qu'il arrive nu (phrase d'un effet, préfixe d'un bilan, avancée de
## ligne de front) ou déjà coloré par la couche des effets — et le nom d'attente de la créature le remplace.
## Dès que le premier seuil est acquis, le vrai nom revient tout seul. `_nom_colore` (lignes d'attaque, de
## capacité, d'IA) suit la même règle, et un mot qui CONTIENT le nom n'est pas abîmé.
func test_le_journal_ne_nomme_pas_un_adversaire_non_identifie() -> void:
	_debut("Le journal classique tait le vrai nom d'un adversaire non identifié")

	_prete_les_globals()
	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	var bestiaire_avant: Dictionary = GameState.bestiaire.duplicate(true)
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_monter_le_combat()
	var temoin: FicheEntite = _monde["temoin"]
	temoin.nom_inconnu = "Silhouette voilée"
	var combat: Node = _monde["combat"]
	add_child(combat)
	await get_tree().process_frame

	var instance: FicheEntite = combat.groupes_ennemis[0].membres[0]
	var groupe: GroupeEnnemis = combat.groupes_ennemis[0]
	var cle := Identification.get_cle(instance)
	GameState.bestiaire[cle] = 0
	_egal(Identification.get_rang_connu(instance), 0, "L'adversaire n'est pas identifié (rang 0)")

	# Le journal d'entrée est suspendu ; on efface ce qu'il a déjà écrit pour ne lire que les lignes de l'essai.
	combat.rich_log.text = ""
	combat._log("%s subit 12 dégâts" % instance.nom)
	combat._log("%s avance — la ligne de front se reforme." % groupe.nom_groupe)
	combat._log("%s subit 7 dégâts" % GameConstants.colorer_un_nom(instance.nom, false))
	var voile := _lire_le_journal(combat)
	_verifier(not voile.contains(temoin.nom), "Au rang 0, le vrai nom n'entre pas au journal : « %s »" % voile)
	_verifier(voile.contains(temoin.nom_inconnu),
		"…c'est le nom d'attente qui parle : « %s »" % voile)

	# Un mot qui CONTIENT le nom n'est pas touché : un monstre nommé « Rat » ne doit pas abîmer « Raté ».
	_verifier(combat._sans_noms_inconnus("Un Témoinage reste intact.").contains("Témoinage"),
		"Un mot qui contient le nom reste intact (bornes de mot)")

	# Le nom coloré des lignes d'attaque, de capacité et d'IA suit la même règle.
	_verifier(not combat._nom_colore(instance).contains(temoin.nom),
		"Le nom coloré d'une ligne d'attaque est voilé lui aussi")
	_verifier(combat._nom_colore(instance).contains(temoin.nom_inconnu), "…avec le nom d'attente")

	# PREMIER SEUIL ACQUIS : le vrai nom revient, sans rien changer d'autre.
	GameState.bestiaire[cle] = 1
	combat.rich_log.text = ""
	combat._log("%s subit 12 dégâts" % instance.nom)
	_verifier(_lire_le_journal(combat).contains(temoin.nom),
		"Une fois identifié, le journal nomme de nouveau la créature")
	_verifier(combat._nom_colore(instance).contains(temoin.nom),
		"…et le nom coloré aussi")

	GameState.bestiaire = bestiaire_avant
	GameState.systeme_de_regles = systeme_avant
	combat.queue_free()
	_rendre_les_globals()
	_fin("Le journal classique tait le vrai nom d'un adversaire non identifié")
