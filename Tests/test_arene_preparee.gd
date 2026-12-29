extends Node
## LA CHAÎNE DE L'ATELIER DE L'ARÈNE : ce qu'on règle avec « Préparer » finit-il dans le combat ?
##
## Trois maillons, et trois façons de le perdre en route :
##   1. l'ATELIER règle une COPIE de la fiche de l'emplacement (combat_debug._fiche_preparee) ;
##   2. le LANCEMENT en donne une autre copie au combat — celui-ci lit `GameState.equipe_active.membres`
##      et `GameState.rencontre_en_cours` (voir combat.gd, _ready / initialiser_combat) ;
##   3. le bouton « Fiche » doit montrer la MÊME fiche réglée, sinon on ne voit nulle part ce qu'on
##      vient de préparer — et l'arène doit continuer à LIRE dans le système de l'essai, même après
##      le retour du combat.
##
## ⚠️ Le COMBAT lui-même n'est pas instancié ici (sa scène ne se monte pas sans écran) : on vérifie ce
## qu'il LIRA au premier instant, c'est-à-dire les fiches portées par GameState.

const CHEMIN := "res://Scenes/Debug/combat_debug.tscn"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	# ⚠️ Le détail part DANS le message d'erreur : le lanceur de tests ne rend que les erreurs, un
	# simple print() du détail se perdrait.
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## L'arène. `oublier` efface la mémoire de l'outil : c'est ce qu'on fait en entrant, et surtout PAS
## quand on éprouve un RETOUR de combat (c'est elle qui porte les fiches préparées).
func _arene(oublier: bool = true) -> Control:
	if oublier:
		(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	var ecran: Control = (load(CHEMIN) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


## Choisir un système par le sélecteur, comme le widget le fait : `selected` AVANT le signal (c'est
## la valeur de l'option sélectionnée que le lancement relit).
func _choisir_systeme(ecran: Control, voulu: GameConstants.SystemeRegles) -> bool:
	for i in range(ecran._choix_systeme.item_count):
		if int(ecran._choix_systeme.get_item_metadata(i)) == voulu:
			ecran._choix_systeme.selected = i
			ecran._sur_systeme_change(i)
			return true
	return false


## La liste de monstres du premier emplacement, garnie d'un monstre.
func _choisir_un_monstre(ecran: Control) -> bool:
	var liste: OptionButton = ecran._choix_monstre[0] as OptionButton
	liste.selected = 1
	return not str(liste.get_item_metadata(1)).is_empty()


## ==============================================================================
## 1. LA PRÉPARATION ARRIVE JUSQU'AU COMBAT
## ==============================================================================

func test_la_preparation_arrive_au_combat() -> void:
	_debut("Ce que « Préparer » règle arrive jusqu'aux fiches que le combat lit")

	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	GameState.equipe_active = null
	# LA PARTIE est en d20 ; L'ESSAI se fera en d100 — c'est le cas où le retour se trompait de camp.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var ecran := _arene()
	_verifier(_choisir_systeme(ecran, GameConstants.SystemeRegles.D100), "L'essai se règle en d100")

	# --- LE HÉROS : on l'ouvre dans l'atelier et on y met de quoi le reconnaître ---
	var heros: OptionButton = ecran._choix_joueur[0] as OptionButton
	heros.selected = 1
	_verifier(
		not str(heros.get_item_metadata(1)).is_empty(),
		"Le premier emplacement a un héros à choisir"
	)
	ecran._sur_bouton_atelier(heros)
	var atelier: EditeurCombattant = ecran.atelier as EditeurCombattant
	_verifier(atelier.visible, "L'atelier s'ouvre sur sa fiche préparée")
	var preparee: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(preparee != null, "L'emplacement a bien une fiche préparée")
	if preparee == null:
		_fin("Ce que « Préparer » règle arrive jusqu'aux fiches que le combat lit")
		return
	preparee.dissimulation = 40
	var armes: Array[FicheItem] = atelier._objets_du_slot(GameConstants.SlotType.MAIN_D)
	_verifier(not armes.is_empty(), "L'atelier propose des armes (%d)" % armes.size())
	if not armes.is_empty():
		atelier._sur_equipement(1, GameConstants.SlotType.MAIN_D, armes)

	# --- LE MONSTRE : préparé lui aussi ---
	_verifier(_choisir_un_monstre(ecran), "Un monstre est choisi")
	var monstre: OptionButton = ecran._choix_monstre[0] as OptionButton
	var bete: FicheEntite = ecran._fiche_preparee(monstre)
	_verifier(bete != null, "Le monstre a sa fiche préparée")
	if bete != null:
		bete.dissimulation = 25

	# --- LE LANCEMENT : c'est exactement ce que fait _lancer ---
	_verifier(ecran.preparer_l_essai(), "L'essai se prépare")
	_egal(GameState.equipe_active.membres.size(), 1, "L'équipe d'essai porte son héros")
	var engage: FicheEntite = GameState.equipe_active.membres[0]
	_egal(engage.dissimulation, 40, "Le héros ENGAGÉ porte la dissimulation préparée")
	if not armes.is_empty():
		var tenue: FicheItem = engage.get_arme_equipee()
		_verifier(
			tenue != null and tenue.id == armes[0].id,
			"…et l'arme préparée est bien en main (le combat attaque avec elle)"
		)
	_egal(
		GameState.rencontre_en_cours[0]["fiche"].dissimulation, 25,
		"Le monstre ENGAGÉ porte la sienne"
	)

	# --- CE QUE LE BOUTON « FICHE » MONTRE : la fiche préparée, pas la ressource du roster ---
	ecran._sur_bouton_fiche(heros)
	var montree: FicheEntite = ecran.popup_fiche_perso.perso_actuel
	_verifier(montree != null, "Le bouton « Fiche » ouvre une fiche")
	if montree != null:
		_egal(montree.dissimulation, 40, "…et c'est la fiche PRÉPARÉE qu'il montre")

	# On rend ses affaires à la partie (le combat n'a pas eu lieu dans ce test).
	ecran._restituer()
	GameState.equipe_active = equipe_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	remove_child(ecran)
	ecran.free()
	# ⚠️ ET ON EFFACE LA MÉMOIRE : elle est PARTAGÉE et survit aux scènes — c'est tout son intérêt —
	# donc un essai laissé derrière déciderait du système d'une arène créée par un autre fichier de
	# tests (voir EditeurCombattant, et oublier_les_choix).
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin("Ce que « Préparer » règle arrive jusqu'aux fiches que le combat lit")


## ==============================================================================
## 2. LE RETOUR DU COMBAT
## ==============================================================================

func test_le_retour_retrouve_la_preparation() -> void:
	_debut("Revenir d'un essai retrouve la préparation, dans le système de l'essai")

	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	GameState.equipe_active = null
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var ecran := _arene()
	_verifier(_choisir_systeme(ecran, GameConstants.SystemeRegles.D100), "L'essai part en d100")
	var heros: OptionButton = ecran._choix_joueur[0] as OptionButton
	heros.selected = 1
	_verifier(_choisir_un_monstre(ecran), "Un monstre est choisi")
	var preparee: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(preparee != null, "Le héros a sa fiche préparée")
	if preparee != null:
		preparee.dissimulation = 40
	var monstre: OptionButton = ecran._choix_monstre[0] as OptionButton
	var bete: FicheEntite = ecran._fiche_preparee(monstre)
	_verifier(bete != null, "Le monstre a la sienne")
	if bete != null:
		bete.dissimulation = 25

	# LE DÉPART VERS LE COMBAT : l'arène est libérée (son _exit_tree retient les choix).
	_verifier(ecran.preparer_l_essai(), "L'essai est lancé")
	remove_child(ecran)
	ecran.free()

	# ── LE RETOUR : une arène toute neuve, la mémoire intacte, _essai_en_cours à vrai.
	var retour := _arene(false)
	_egal(
		int(retour._choix_systeme.get_item_metadata(retour._choix_systeme.selected)),
		GameConstants.SystemeRegles.D100,
		"Le sélecteur est resté sur le système de l'essai"
	)
	# ⭐ C'est CE système que l'arène doit lire : ses libellés, ses fiches, ses listes. La partie, elle,
	# a bel et bien retrouvé le sien (voir _restituer) — et c'est en SORTANT de l'arène qu'elle le
	# reprend pour de bon (vérifié plus bas).
	_egal(
		GameState.systeme_de_regles, GameConstants.SystemeRegles.D100,
		"…et l'arène relit dans ce système-là (sinon ses fiches s'affichent en d20)"
	)

	var ligne: OptionButton = retour._choix_joueur[0] as OptionButton
	var retrouvee: FicheEntite = retour._fiche_preparee(ligne)
	_verifier(retrouvee != null, "L'emplacement a encore sa fiche préparée")
	if retrouvee != null:
		_egal(retrouvee.dissimulation, 40, "…avec ce qu'on y avait réglé")
	retour._sur_bouton_fiche(ligne)
	var montree: FicheEntite = retour.popup_fiche_perso.perso_actuel
	if montree != null:
		_egal(montree.dissimulation, 40, "Le bouton « Fiche » la montre toujours")

	# …et le MONSTRE préparé est encore dans son emplacement : sa liste est filtrée par SYSTÈME, donc
	# c'est là que la préparation se perdait quand l'arène relisait dans l'autre système.
	var ligne_monstre: OptionButton = retour._choix_monstre[0] as OptionButton
	_verifier(
		not str(ligne_monstre.get_item_metadata(ligne_monstre.selected)).is_empty(),
		"L'emplacement du monstre est toujours garni"
	)
	var bete_retrouvee: FicheEntite = retour._fiche_preparee(ligne_monstre)
	_verifier(bete_retrouvee != null, "…et sa fiche préparée aussi")
	if bete_retrouvee != null:
		_egal(bete_retrouvee.dissimulation, 25, "…avec ce qu'on y avait réglé")

	# ⭐ ET UN DEUXIÈME ESSAI ENGAGE LA MÊME PRÉPARATION : c'est tout ce qu'on vient chercher en
	# revenant d'un combat — rejouer le même essai avec une seule chose changée.
	_verifier(retour.preparer_l_essai(), "On peut relancer l'essai tel quel")
	_egal(
		GameState.equipe_active.membres[0].dissimulation, 40,
		"…avec la préparation du héros intacte"
	)
	_egal(
		GameState.rencontre_en_cours[0]["fiche"].dissimulation, 25,
		"…et celle du monstre"
	)
	retour._restituer()

	# ── ET QUAND ON QUITTE L'ARÈNE POUR DE BON, LA PARTIE REPREND SON SYSTÈME.
	remove_child(retour)
	retour.free()
	_egal(
		GameState.systeme_de_regles, GameConstants.SystemeRegles.D20,
		"En sortant de l'arène, la partie a retrouvé son système"
	)

	GameState.equipe_active = equipe_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	# ⚠️ La mémoire PARTAGÉE est effacée en sortant : ce fichier choisit un essai en d100, et la
	# laisser derrière ferait relire les arènes des autres fichiers dans ce système-là.
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin("Revenir d'un essai retrouve la préparation, dans le système de l'essai")


## ==============================================================================
## 2bis. LES CHOIX DE MONTÉE DANS LA FICHE DE L'ARÈNE
## ==============================================================================

## Le défaut signalé : « activer les boutons permettant de monter de niveau / choisir les nouvelles
## capacités quand on monte de niveau avec le curseur (SpinBox « Niv ») ». La fiche s'ouvrait en
## lecture seule sur une COPIE : aucun bouton de choix n'était actif, et les choix du spinbox
## restaient injouables. Ce test passe par la VRAIE fiche de l'arène et le VRAI dialogue.
##
## ⭐ AUCUNE VALEUR DE CATALOGUE N'EST RECOPIÉE : on cherche dynamiquement un niveau dont les choix
## contiennent une capacité (don ou sort) et un candidat, et on vérifie le MÉCANISME (le choix
## s'écrit sur la fiche préparée, et redescendre annule ce choix).
func test_les_choix_de_montee_sont_actifs_dans_la_fiche_de_l_arene() -> void:
	var titre := "Les choix d'une montée de niveau sont actifs dans la fiche de l'arène"
	_debut(titre)

	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	GameState.equipe_active = null

	var ecran := _arene()
	var heros: OptionButton = ecran._choix_joueur[0] as OptionButton
	var niveau_du_choix := 0
	var fiche_choisie: FicheEntite = null
	# On essaie les fiches de la liste jusqu'à en trouver une dont la montée ouvre un CHOIX DE
	# CAPACITÉ (don ou sort) avec au moins un candidat.
	for index in range(1, heros.item_count):
		if str(heros.get_item_metadata(index)).is_empty():
			continue
		heros.selected = index
		ecran._niveaux_joueur[0].value = 1.0
		for niveau in range(2, GameConstants.MAX_LEVEL + 1):
			ecran._niveaux_joueur[0].value = float(niveau)
			var essai: FicheEntite = ecran._fiche_preparee(heros)
			if essai == null:
				break
			if essai.level < niveau:
				break
			for i in range(essai.choix_en_attente.size()):
				var choix: Dictionary = essai.choix_en_attente[i]
				var type := str(choix.get("type", ""))
				if type != "don" and type != "sort":
					continue
				if not essai.get_candidats_choix(i).is_empty():
					niveau_du_choix = niveau
					fiche_choisie = essai
					break
			if fiche_choisie != null:
				break
		if fiche_choisie != null:
			break
	_verifier(fiche_choisie != null,
		"Une fiche de la liste finit par ouvrir un choix de capacité en montant de niveau")
	if fiche_choisie == null:
		ecran._restituer()
		GameState.equipe_active = equipe_du_projet
		GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
		remove_child(ecran)
		ecran.free()
		(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
		_fin(titre)
		return

	var preparee: FicheEntite = ecran._fiche_preparee(heros)
	_egal(preparee, fiche_choisie, "La fiche préparée est bien celle qui porte les choix")
	var index_du_choix := -1
	var identifiant_du_candidat := ""
	for i in range(preparee.choix_en_attente.size()):
		var choix: Dictionary = preparee.choix_en_attente[i]
		var type := str(choix.get("type", ""))
		if type != "don" and type != "sort":
			continue
		var candidats := preparee.get_candidats_choix(i)
		if not candidats.is_empty():
			index_du_choix = i
			identifiant_du_candidat = candidats[0].get_identifiant()
			break
	_verifier(index_du_choix >= 0 and not identifiant_du_candidat.is_empty(),
		"Le choix à trancher a un candidat")
	if index_du_choix < 0:
		ecran._restituer()
		GameState.equipe_active = equipe_du_projet
		GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
		remove_child(ecran)
		ecran.free()
		(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
		_fin(titre)
		return

	# La fiche de l'arène s'ouvre sur la fiche PRÉPARÉE RÉELLE, en lecture seule SAUF la progression.
	ecran._sur_bouton_fiche(heros)
	var fiche: PopupFichePerso = ecran.popup_fiche_perso
	_verifier(fiche != null and fiche.visible, "Le bouton « Fiche » ouvre la fiche")
	_verifier(fiche.perso_actuel == preparee, "La fiche montre la fiche PRÉPARÉE, pas une copie")
	_verifier(fiche.mode_lecture_seule and fiche.mode_progression_seule,
		"Elle reste en lecture seule, avec la progression autorisée")
	_verifier(not fiche.input_nom_perso.editable, "Le reste de la fiche demeure verrouillé (pas de renommage)")
	_verifier(fiche._bouton_choix != null and fiche._bouton_choix.visible,
		"Le bouton « Choix à faire » est ALLUMÉ dans l'arène")
	if fiche._bouton_choix != null:
		_verifier(fiche._bouton_choix.text.contains(str(preparee.choix_en_attente.size())),
			"…et il annonce le nombre de choix en attente (%s)" % fiche._bouton_choix.text)

	# LE VRAI DIALOGUE et le VRAI clic : le choix s'écrit sur la fiche préparée et se retient.
	fiche._ouvrir_dialogue_choix()
	var avant_apprises := preparee.get_capacites_connues().size()
	fiche._on_candidat_choisi(index_du_choix, identifiant_du_candidat)
	_egal(preparee.get_capacites_connues().size(), avant_apprises + 1,
		"Choisir dans le dialogue apprend la capacité au combattant préparé")
	var choisies: Array = preparee.get_meta(&"capacites_choisies_par_montee", [])
	_verifier(choisies.has(identifiant_du_candidat),
		"Le choix est retenu comme issu d'une montée de niveau")
	_verifier(ecran._fiche_preparee(heros) == preparee,
		"La fiche préparée garde le choix pour l'essai")
	if fiche._dialogue_choix != null:
		fiche._dialogue_choix.hide()
	fiche.hide()

	# REDESCENDRE : on repart du modèle, le choix précédent est ANNULÉ et se refait au niveau neuf.
	ecran._niveaux_joueur[0].value = 1.0
	var redescendue: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(redescendue != null, "Redescendre au niveau 1 rend une fiche")
	if redescendue != null:
		var apprise_restee := false
		for capacite in redescendue.get_capacites_connues():
			if capacite != null and capacite.get_identifiant() == identifiant_du_candidat:
				apprise_restee = true
		_verifier(not apprise_restee,
			"La capacité choisie à la montée est annulée quand le niveau redescend")

	# ET ELLE SE REPROPOSE en remontant : les choix se refont selon le nouveau niveau.
	ecran._niveaux_joueur[0].value = float(niveau_du_choix)
	var remontee: FicheEntite = ecran._fiche_preparee(heros)
	var candidat_repropose := false
	if remontee != null:
		for i in range(remontee.choix_en_attente.size()):
			for candidat in remontee.get_candidats_choix(i):
				if candidat != null and candidat.get_identifiant() == identifiant_du_candidat:
					candidat_repropose = true
	_verifier(candidat_repropose,
		"En remontant au niveau du choix, le même candidat se repropose")

	ecran._restituer()
	GameState.equipe_active = equipe_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	remove_child(ecran)
	ecran.free()
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin(titre)


## ==============================================================================
## 2ter. LA PRÉPARATION DES SORTS ET LE REPOS DE L'ARÈNE
## ==============================================================================

## « Pour l'arène de débug ce serait bien d'avoir l'option de préparer des sorts et de se reposer pour les
## mémoriser (juste pour l'arène) » : deux boutons travaillent sur les fiches PRÉPARÉES de la colonne de
## gauche. Préparer écrit la liste à venir (comme dans le jeu), le repos l'applique (mémoriser), et le
## lancement suivant engage une fiche qui connaît ses sorts préparés. Rien n'est sauvegardé.
func test_l_arene_prepare_les_sorts_et_les_memorise_au_repos() -> void:
	var titre := "L'arène prépare les sorts et les mémorise au repos, sans toucher à la partie"
	_debut(titre)

	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	var slot_du_projet: int = GameState.slot_actuel
	var mission_du_projet: Variant = GameState.mission_en_cours
	GameState.equipe_active = null
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var ecran := _arene()
	_verifier(_choisir_systeme(ecran, GameConstants.SystemeRegles.D100),
		"L'essai se règle dans un système qui propose des fiches")
	var heros: OptionButton = ecran._choix_joueur[0] as OptionButton
	var index_hero := -1
	for i in range(1, heros.item_count):
		if not str(heros.get_item_metadata(i)).is_empty():
			index_hero = i
			break
	_verifier(index_hero > 0, "Un emplacement de gauche a une fiche à préparer")
	if index_hero <= 0:
		ecran.queue_free()
		GameState.equipe_active = equipe_du_projet
		GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
		_fin(titre)
		return
	heros.selected = index_hero
	var preparee: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(preparee != null, "La fiche préparée de l'emplacement existe")
	if preparee == null:
		remove_child(ecran)
		ecran.free()
		GameState.equipe_active = equipe_du_projet
		GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
		_fin(titre)
		return

	# Une fiche d'essai qui mémorise ses sorts, avec un sort à emplacement connu et un emplacement
	# disponible — le test ne recopie aucune donnée du catalogue.
	var sort := FicheCapacite.new()
	sort.id = "sort_d_arene_essai"
	sort.nom = "Sort d'arène d'essai"
	sort.type = GameConstants.TypeCapacite.ACTIF
	sort.cost = GameConstants.AbilityCost.SLOT
	sort.niveau_slot = 1
	sort.range_squares = 5
	sort.cible = GameConstants.Target.ENEMY
	sort.cible_plateau = GameConstants.Target.ENEMY
	preparee.memorisation_requise = true
	while preparee.spell_slots_max.size() < 1:
		preparee.spell_slots_max.append(0)
	preparee.spell_slots_max[0] = maxi(1, preparee.spell_slots_max[0])
	while preparee.spell_slots_actuels.size() < preparee.spell_slots_max.size():
		preparee.spell_slots_actuels.append(0)
	preparee.spell_slots_actuels[0] = 0
	preparee.grimoire_sorts.append(sort)
	preparee.cout_capacites.erase(sort.get_identifiant())
	preparee.usages_max_capacites.erase(sort.get_identifiant())
	preparee.attaque_de_base_capacites.erase(sort.get_identifiant())
	preparee.sorts_memorises.clear()
	preparee.sorts_a_preparer.clear()
	preparee.preparation_en_attente = false
	var id_sort := sort.get_identifiant()
	_verifier(preparee.get_nb_sorts_preparables() >= 1,
		"La fiche d'essai peut préparer au moins un sort")

	# 1. Le bouton « Préparer les sorts » ouvre la VRAIE popup partagée, et le clic prépare sans
	#    mémoriser tout de suite : la liste attend le repos.
	_verifier(ecran.btn_preparer_sorts != null, "L'arène a son bouton « Préparer les sorts »")
	ecran.btn_preparer_sorts.pressed.emit()
	var popup: PopupPreparationSorts = ecran.popup_preparation
	_verifier(popup != null and popup.visible, "Le bouton ouvre la popup de préparation des sorts")
	var bouton_preparer: Button = null
	if popup != null:
		bouton_preparer = popup.find_child("Preparer_%s" % id_sort, true, false) as Button
	_verifier(bouton_preparer != null, "Le sort d'essai est proposé dans la popup")
	if bouton_preparer != null:
		bouton_preparer.pressed.emit()
	_verifier(preparee.est_prevu(sort), "Le clic prépare le sort pour le prochain repos")
	_verifier(not preparee.est_memorise(sort),
		"…sans le rendre lançable tout de suite : il attend le repos")
	if popup != null:
		popup.fermer()

	# 2. Le bouton « Se reposer (mémoriser) » applique la liste préparée et rend les emplacements.
	_verifier(ecran.btn_reposer != null, "L'arène a son bouton de repos")
	ecran.btn_reposer.pressed.emit()
	_verifier(preparee.est_memorise(sort), "Le repos mémorise le sort préparé")
	_verifier(not preparee.a_une_preparation_en_attente(),
		"La préparation en attente est appliquée par le repos")
	_verifier(preparee.spell_slots_actuels[0] >= 1, "Le repos rend les emplacements de sorts")
	_verifier(not ecran._message.text.is_empty(), "L'arène raconte le repos")

	# 3. L'essai engagé reçoit la fiche avec sa préparation mémorisée.
	_verifier(_choisir_un_monstre(ecran), "Un monstre d'en face est choisi")
	_verifier(ecran.preparer_l_essai(), "L'essai se prépare après le repos")
	if GameState.equipe_active != null and not GameState.equipe_active.membres.is_empty():
		# Le combat reçoit une COPIE PROFONDE : ses sorts sont d'autres instances du même sort,
		# on les reconnaît donc par leur IDENTIFIANT (et non par la référence de l'objet d'essai).
		var memorise := false
		for cap in GameState.equipe_active.membres[0].sorts_memorises:
			if cap != null and cap.get_identifiant() == id_sort:
				memorise = true
		_verifier(memorise, "Le combattant engagé a bien le sort mémorisé")

	# La partie n'a rien perdu : on rend ce que l'essai a emprunté.
	ecran._restituer()
	GameState.slot_actuel = slot_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	GameState.equipe_active = equipe_du_projet
	GameState.mission_en_cours = mission_du_projet
	remove_child(ecran)
	ecran.free()
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin(titre)


## ==============================================================================
## 3. LE CHANGEMENT DE NIVEAU (la préparation ne se perd pas)
## ==============================================================================
##
## ⚠️ Le défaut signalé : régler l'équipement et les capacités dans l'atelier, puis changer le NIVEAU,
## et tout revenait par défaut — la fiche préparée repartait du modèle. Deux cas à couvrir :
## MONTER de niveau (la copie préparée monte d'autant) et REDESCENDRE (le moteur ne sait pas défaire
## une montée : on repart du modèle, mais la préparation est reportée — voir _rejouer_la_preparation).

## Une capacité d'essai, posée comme l'atelier le fait : la capacité, puis le coût QUI VAUT POUR CE
## PORTEUR (le catalogue n'est jamais touché).
func _capacite_d_essai() -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = "capacite_d_essai"
	cap.nom = "Capacité d'essai"
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.SLOT
	return cap


func test_le_niveau_ne_perd_pas_la_preparation() -> void:
	_debut("Changer le niveau garde l'équipement, la capacité, l'état et la dissimulation")

	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	GameState.equipe_active = null

	var ecran := _arene()
	# ⭐⭐⭐ LE SYSTÈME SE CHOISIT, IL NE SE DEVINE PLUS (21 déc. 2026) : l'arène ouvre désormais sur la configuration DU
	# JEU (demande de l'auteur), qui peut être d'un autre système — et ce test-ci prépare un héros dont il attend une
	# arme précise, donc une fiche précise. On fixe donc le camp de l'essai, comme le fait le test voisin.
	_verifier(_choisir_systeme(ecran, GameConstants.SystemeRegles.D100), "L'essai se règle en d100")
	var heros: OptionButton = ecran._choix_joueur[0] as OptionButton
	heros.selected = 1
	_verifier(not str(heros.get_item_metadata(1)).is_empty(), "Le premier emplacement a un héros")

	# --- ON PRÉPARE LE HÉROS, par les gestes de l'ATELIER ---
	ecran._sur_bouton_atelier(heros)
	var atelier: EditeurCombattant = ecran.atelier as EditeurCombattant
	var preparee: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(preparee != null, "Le héros a sa fiche préparée")
	if preparee == null:
		_fin("Changer le niveau garde l'équipement, la capacité, l'état et la dissimulation")
		return

	var armes: Array[FicheItem] = atelier._objets_du_slot(GameConstants.SlotType.MAIN_D)
	if not armes.is_empty():
		atelier._sur_equipement(1, GameConstants.SlotType.MAIN_D, armes)
	var capacite := _capacite_d_essai()
	preparee.capacites_innées.append(capacite)
	preparee.cout_capacites[capacite.get_identifiant()] = GameConstants.AbilityCost.ATWILL
	preparee.appliquer_statut("blessing")
	preparee.dissimulation = 35
	preparee.ai_bit = 85
	var poids: Array[Array] = [["Capacité d'essai", 9]]
	preparee.ai_block = poids

	# --- LE NIVEAU MONTE : c'est la MÊME fiche qui monte, et elle garde tout ---
	ecran._niveaux_joueur[0].value = 4
	var montee: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(montee == preparee, "Monter de niveau garde la MÊME fiche préparée")
	_egal(montee.level, 4, "…amenée au niveau demandé")
	_egal(montee.dissimulation, 35, "…avec sa dissimulation")
	_egal(montee.ai_bit, 85, "…et sa chance de lancer un pouvoir")
	_egal(montee.get_poids_ia(capacite), 9, "…avec le poids qu'on a réglé pour ce pouvoir")
	_verifier(montee.capacites_innées.has(capacite), "…sa capacité")
	_egal(
		montee.get_cout_effectif(capacite), GameConstants.AbilityCost.ATWILL,
		"…et SON coût de porteur (le catalogue n'est pas touché)"
	)
	_verifier(montee.a_le_statut("blessing"), "…son état")
	if not armes.is_empty():
		var tenue: FicheItem = montee.get_arme_equipee()
		_verifier(tenue != null and tenue.id == armes[0].id, "…et son arme en main")

	# --- LE NIVEAU REDESCEND : on repart du modèle (on ne défait pas une montée), mais la préparation
	# est REPORTÉE d'une fiche sur l'autre.
	ecran._niveaux_joueur[0].value = 2
	var redescendue: FicheEntite = ecran._fiche_preparee(heros)
	_verifier(
		redescendue != montee,
		"Redescendre repart d'une fiche neuve — le moteur ne sait pas défaire une montée"
	)
	_egal(redescendue.level, 2, "…amenée au niveau demandé")
	_egal(redescendue.dissimulation, 35, "…avec la dissimulation réglée")
	_egal(redescendue.ai_bit, 85, "…et la chance de lancer un pouvoir, elle aussi")
	_egal(redescendue.get_poids_ia(capacite), 9, "…et le poids réglé pour ce pouvoir")
	_verifier(redescendue.capacites_innées.has(capacite), "…la capacité")
	_egal(
		redescendue.get_cout_effectif(capacite), GameConstants.AbilityCost.ATWILL,
		"…et son coût de porteur"
	)
	_verifier(redescendue.a_le_statut("blessing"), "…l'état")
	if not armes.is_empty():
		var tenue_basse: FicheItem = redescendue.get_arme_equipee()
		_verifier(
			tenue_basse != null and tenue_basse.id == armes[0].id,
			"…et l'arme en main, elle aussi"
		)

	# --- ET RIEN DE TOUT CELA N'A SALI LA RESSOURCE DU ROSTER ---
	var ressource: FicheEntite = load(str(heros.get_item_metadata(heros.selected))) as FicheEntite
	_verifier(ressource != null, "La ressource du roster est là")
	if ressource != null:
		_egal(ressource.level, 1, "Le fichier du roster reste au niveau 1")
		_egal(ressource.dissimulation, 0, "…et ignore tout de la préparation")

	# --- Le NIVEAU neuf engage bien la fiche préparée ---
	ecran._sur_bouton_atelier(heros)
	_verifier(atelier.visible, "L'atelier se rouvre sur la fiche du niveau neuf")
	var engagee: FicheEntite = ecran._fiche_preparee(heros)
	_egal(engagee.level, 2, "…qui est bien celle du niveau demandé")
	_egal(engagee.dissimulation, 35, "…avec la préparation")

	ecran._restituer()
	GameState.equipe_active = equipe_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	remove_child(ecran)
	ecran.free()
	# ⚠️ La mémoire est PARTAGÉE : on l'efface en sortant (voir l'avertissement en tête de fichier).
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin("Changer le niveau garde l'équipement, la capacité, l'état et la dissimulation")


## ⭐⭐⭐ UN COMBATTANT PRÉPARÉ ENTRE PLEIN, QUEL QUE SOIT SON NIVEAU (17 déc. 2026 — retour de l'auteur : « les pv
## des personnages d20 dans l'arène ne sont pas au maximum si on change leur niveau ou leur constitution avant de
## commencer un combat »).
##
## ⚠️⚠️ LA CAUSE, MESURÉE : un modèle de roster est un INSTANTANÉ (« PV 9 / 13 »), alors que le maximum d'une fiche
## se LIT (niveau, Constitution, race, objets portés — voir get_pv_max_totale). L'arène recopiait donc ce modèle tel
## quel : quatre points manquants à TOUS les niveaux, et davantage dès que la Constitution montait. En jeu, la
## guilde de départ n'a pas ce défaut parce qu'elle arrive PLEINE (voir FicheEntite.arriver_du_roster et
## arriver_plein, qui portent la règle).
##
## ⚠️ L'ESSAI PASSE PAR LA VRAIE PORTE DE L'ARÈNE (`_fiche_preparee`, celle que l'atelier et le lancement relisent)
## et tourne le VRAI sélecteur de niveau. ⚠️⚠️ AUCUN CHIFFRE DE PV N'EST ÉCRIT ICI : on compare à ce que la fiche
## annonce elle-même comme maximum.
func test_un_combattant_prepare_arrive_plein() -> void:
	_debut("Un combattant préparé par l'arène arrive plein, à tous les niveaux")

	var ecran: Control = _arene()
	_verifier(_choisir_un_monstre(ecran), "L'arène a bien un monstre à préparer")
	var liste: OptionButton = ecran._choix_monstre[0] as OptionButton
	var selecteur: SpinBox = ecran._niveaux_monstre[0] as SpinBox
	_verifier(liste != null and selecteur != null, "La ligne a son sélecteur de niveau")
	if liste == null or selecteur == null:
		remove_child(ecran)
		ecran.free()
		_fin("Un combattant préparé par l'arène arrive plein, à tous les niveaux")
		return

	for niveau in [1, 5, 12]:
		selecteur.value = float(niveau)
		var preparee: FicheEntite = ecran._fiche_preparee(liste)
		_verifier(preparee != null, "L'arène prépare une fiche au niveau %d" % niveau)
		if preparee == null:
			continue
		_egal(
			preparee.pv_actuels, preparee.get_pv_max_totale(),
			"Niveau %d : le combattant entre plein" % niveau
		)

	# ⭐⭐ LA FACE QUI MORD, ET ELLE EST INDISPENSABLE : un modèle de ROSTER peut très bien être PLEIN dans son
	# fichier (mesuré : le monstre d'essai l'est), auquel cas tout ce qui précède passerait sans rien prouver. On
	# blesse donc le combattant NOUS-MÊMES, on le reprend au niveau neuf — et c'est la reconstruction qui doit le
	# remettre plein (c'est `arriver_plein`, et rien d'autre).
	selecteur.value = 5.0
	var blesse: FicheEntite = ecran._fiche_preparee(liste)
	_verifier(blesse != null, "L'essai a une fiche préparée à blesser")
	if blesse != null:
		blesse.pv_actuels = 1
		_verifier(not blesse.est_vivant() or blesse.pv_actuels < blesse.get_pv_max_totale(),
			"Le combattant est bien blessé avant la reconstruction")
		# ⚠️ AU MÊME NIVEAU, ON LE RETROUVE TEL QUEL : rien n'a été reconstruit, donc un blessé volontaire reste
		# blessé (c'est l'autre face de la règle, et c'est ce qui rend la boîte « PV » utilisable).
		var meme_niveau: FicheEntite = ecran._fiche_preparee(liste)
		_egal(meme_niveau.pv_actuels, 1, "Au même niveau, la fiche préparée est rendue telle quelle (blessée)")
		# ⚠️ ET AU NIVEAU SUIVANT, ELLE EST RECONSTRUITE — donc pleine.
		selecteur.value = 6.0
		var reconstruite: FicheEntite = ecran._fiche_preparee(liste)
		_verifier(reconstruite != null, "L'arène reconstruit la fiche au niveau neuf")
		if reconstruite != null:
			_egal(
				reconstruite.pv_actuels, reconstruite.get_pv_max_totale(),
				"Un niveau neuf reconstruit le combattant PLEIN (%d / %d)" % [
					reconstruite.pv_actuels, reconstruite.get_pv_max_totale()
				]
			)

	# ⚠️⚠️ AUCUNE FACE « ET LE NIVEAU FAIT GRANDIR LE MAXIMUM » : c'est vrai d'un HÉROS (le d20 lit les tables de sa
	# classe), mais pas d'un MONSTRE — son maximum vient de son bestiaire et ne bouge pas avec le niveau. L'essai
	# n'affirme donc que ce que l'auteur a demandé : ce qui entre dans l'arène y entre PLEIN.
	remove_child(ecran)
	ecran.free()
	# ⚠️ La mémoire est PARTAGÉE : on l'efface en sortant (voir l'avertissement en tête de fichier).
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin("Un combattant préparé par l'arène arrive plein, à tous les niveaux")
