extends Node
## L'ATELIER DE L'ARÈNE (Scenes/Debug/editeur_combattant.gd) : régler un combattant pour un essai
## sans écrire un fichier — équipement par emplacement, sac, capacités avec leur coût, dissimulation.
##
## ⚠️ On appelle les MÉTHODES de l'atelier (pas des clics) : ce qui est vérifié ici, c'est ce que
## l'atelier ÉCRIT sur la fiche, et que le modèle préparé survit à un essai. La mise en page, elle,
## se juge à l'œil (c'est un écran).
##
## ⚠️ Le modèle préparé est une COPIE (voir combat_debug._fiche_preparee) : rien de ce qui suit ne
## touche une ressource du projet.

const CHEMIN := "res://Scenes/Debug/combat_debug.tscn"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## L'arène, avec une fiche choisie au PREMIER emplacement : c'est la seule situation où l'atelier a
## quelque chose à régler (une ligne vide le dit et n'ouvre rien).
func _arene() -> Control:
	var arene: GDScript = load("res://Scenes/Debug/combat_debug.gd")
	arene.oublier_les_choix()
	var ecran: Control = (load(CHEMIN) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


## L'emplacement 1 garni, son atelier ouvert, et les trois objets par lesquels tout passe :
## l'écran, l'atelier et la FICHE préparée de cette ligne — c'est elle que l'atelier règle.
func _ouverte(ecran: Control) -> Array:
	var liste: OptionButton = ecran._choix_joueur[0] as OptionButton
	liste.selected = 1
	ecran._sur_bouton_atelier(liste)
	var atelier: EditeurCombattant = ecran.atelier as EditeurCombattant
	var fiche: FicheEntite = ecran._fiche_preparee(liste)
	return [liste, atelier, fiche]


## Une liste déroulante fabriquée pour l'occasion : les méthodes de l'atelier lisent une liste —
## l'entrée choisie et le CHEMIN rangé dans ses métadonnées — c'est tout ce qu'elles demandent, et
## c'est ainsi qu'on les interroge sans cliquer.
func _liste_avec(chemin: String, libelle: String = "") -> OptionButton:
	var liste := OptionButton.new()
	liste.add_item(libelle if not libelle.is_empty() else chemin)
	liste.set_item_metadata(0, chemin)
	liste.selected = 0
	return liste


## Une liste de coûts, avec l'un d'eux choisi.
func _liste_de_couts(voulu: GameConstants.AbilityCost) -> OptionButton:
	var liste := OptionButton.new()
	for valeur in GameConstants.AbilityCost.values():
		liste.add_item(GameConstants.get_nom_cout(valeur))
		liste.set_item_metadata(liste.item_count - 1, valeur)
		if valeur == voulu:
			liste.selected = liste.item_count - 1
	return liste


## Une liste d'ÉTATS, avec celui qu'on veut poser : ses MÉTADONNÉES portent l'IDENTIFIANT du
## catalogue — et non un chemin de fichier, comme les listes d'objets et de capacités.
func _liste_d_etat(id: String) -> OptionButton:
	var liste := OptionButton.new()
	liste.add_item(Statuts.get_nom(id))
	liste.set_item_metadata(0, id)
	liste.selected = 0
	return liste


## ==============================================================================
## 1. L'ATELIER S'OUVRE SUR LA FICHE DE L'EMPLACEMENT
## ==============================================================================

func test_l_atelier_s_ouvre() -> void:
	_debut("L'atelier s'ouvre sur la fiche préparée de l'emplacement")

	var ecran := _arene()
	var ouverte := _ouverte(ecran)
	var atelier: EditeurCombattant = ouverte[1]
	var fiche: FicheEntite = ouverte[2]

	_verifier(fiche != null, "L'emplacement a une fiche préparée")
	_verifier(atelier.visible, "L'atelier s'ouvre")
	_verifier(atelier._corps.get_child_count() > 0, "Ses sections sont construites")
	_verifier(not atelier._objets.is_empty(),
		"Le catalogue d'objets du système de la fiche est chargé (%d)" % atelier._objets.size())
	_verifier(not atelier._capacites.is_empty(),
		"Le catalogue de capacités est chargé (%d)" % atelier._capacites.size())

	# ⚠️ Un emplacement VIDE n'ouvre rien : l'atelier dit quoi faire et ne se montre pas.
	var vide: Control = (load(CHEMIN) as PackedScene).instantiate()
	add_child(vide)
	var garnie: OptionButton = vide._choix_joueur[1] as OptionButton
	garnie.selected = 1
	var vide_ligne: OptionButton = vide._choix_joueur[0] as OptionButton
	vide_ligne.selected = 0
	vide._sur_bouton_atelier(vide_ligne)
	var atelier_vide: EditeurCombattant = vide.atelier as EditeurCombattant
	_verifier(not atelier_vide.visible, "Une ligne sans fiche n'ouvre pas l'atelier")
	_verifier(
		(vide._message as Label).text.contains("Choisissez"),
		"…et l'arène le dit"
	)

	ecran.queue_free()
	vide.queue_free()
	_fin("L'atelier s'ouvre sur la fiche préparée de l'emplacement")


## ==============================================================================
## 2. CE QUE L'ATELIER ÉCRIT SUR LA FICHE
## ==============================================================================

func test_equipement_par_emplacement() -> void:
	_debut("L'équipement se pose par emplacement, avec les objets de CE type")

	var ecran := _arene()
	var ouverte := _ouverte(ecran)
	var atelier: EditeurCombattant = ouverte[1]
	var fiche: FicheEntite = ouverte[2]

	var proposes := atelier._objets_du_slot(GameConstants.SlotType.MAIN_D)
	_verifier(not proposes.is_empty(),
		"Des armes sont proposées pour la main droite (%d)" % proposes.size())
	if not proposes.is_empty():
		# ⚠️ Le premier objet de la liste est en position 1 : la position 0 est « — vide — ».
		atelier._sur_equipement(1, GameConstants.SlotType.MAIN_D, proposes)
		_egal(fiche.equipement.get(GameConstants.SlotType.MAIN_D), proposes[0],
			"L'objet est équipé sur l'emplacement demandé")

		# …et le déséquiper repasse par la règle de la fiche.
		atelier._sur_equipement(0, GameConstants.SlotType.MAIN_D, proposes)
		_egal(fiche.equipement.get(GameConstants.SlotType.MAIN_D), null, "« — vide — » déséquipe")

	# ⭐ La MAIN DROITE accepte aussi les armes à DEUX MAINS : sans ça, elles seraient introuvables.
	var doubles: Array[FicheItem] = []
	for objet in atelier._objets:
		if objet.emplacement == GameConstants.SlotType.DEUX_MAINS:
			doubles.append(objet)
	if not doubles.is_empty():
		_verifier(proposes.has(doubles[0]),
			"Une arme à deux mains est proposée pour la main droite")

	# ⭐ LA MAIN GAUCHE ACCUEILLE AUSSI UNE ARME À UNE MAIN — deux armes à une main se portent
	# ensemble (Chaz, Gryz, Rika du roster). La règle est portée par l'objet (FicheItem.peut_aller_dans),
	# donc la gauche ne propose plus seulement des boucliers… mais, au d20, uniquement des armes
	# LÉGÈRES : c'est ce que ce test vérifie, objet par objet.
	var gauches := atelier._objets_du_slot(GameConstants.SlotType.MAIN_G)
	var non_legere := 0
	var deux_mains_a_gauche := 0
	for objet in gauches:
		if objet.type != GameConstants.TypeItem.ARME:
			continue
		if objet.emplacement == GameConstants.SlotType.DEUX_MAINS:
			deux_mains_a_gauche += 1
		elif GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20 \
				and not objet.possede_propriete(GameConstants.ProprieteArme.LEGERE):
			non_legere += 1
	_egal(deux_mains_a_gauche, 0, "Jamais une arme à deux mains à gauche : elle occupe les deux prises")
	_egal(non_legere, 0, "Au d20, jamais une arme NON légère à gauche : la main secondaire frappe en plus")

	# Et ce qui est proposé y va vraiment : l'emplacement demandé est respecté par la fiche.
	var a_gauche: FicheItem = null
	for objet in gauches:
		if objet.type == GameConstants.TypeItem.ARME:
			a_gauche = objet
			break
	if a_gauche != null:
		var index := gauches.find(a_gauche) + 1 # +1 : la position 0 est « — vide — »
		atelier._sur_equipement(index, GameConstants.SlotType.MAIN_G, gauches)
		_egal(fiche.equipement.get(GameConstants.SlotType.MAIN_G), a_gauche,
			"L'arme choisie pour la GAUCHE y est bien posée")

	ecran.queue_free()
	_fin("L'équipement se pose par emplacement, avec les objets de CE type")


func test_sac_et_capacites() -> void:
	_debut("L'atelier remplit le sac et pose une capacité avec son coût de porteur")

	var ecran := _arene()
	var ouverte := _ouverte(ecran)
	var atelier: EditeurCombattant = ouverte[1]
	var fiche: FicheEntite = ouverte[2]

	# --- LE SAC : un objet qu'on ne peut pas équiper (une potion) ---
	var divers: Array[FicheItem] = []
	for objet in atelier._objets:
		if objet.emplacement == GameConstants.SlotType.AUCUN:
			divers.append(objet)
	_verifier(not divers.is_empty(), "Le catalogue a des objets divers (%d)" % divers.size())
	var avant: int = fiche.inventaire.size()
	if not divers.is_empty():
		atelier._sur_ajout_au_sac(_liste_avec(divers[0].resource_path))
		_egal(fiche.inventaire.size(), avant + 1, "L'objet entre dans le sac")
		_verifier(fiche.inventaire.has(divers[0]), "…et c'est bien lui")

		# Le retrait se fait par la liste du sac, dans l'ordre d'affichage.
		var sac := OptionButton.new()
		for objet in fiche.inventaire:
			sac.add_item(objet.get_nom_affiche())
		sac.selected = fiche.inventaire.find(divers[0])
		atelier._sur_retrait_du_sac(sac)
		_egal(fiche.inventaire.size(), avant, "…et il en sort")

	# --- LES CAPACITÉS : le catalogue, puis le COÛT DU PORTEUR ---
	_verifier(not atelier._capacites.is_empty(), "Le catalogue de capacités est là")
	if not atelier._capacites.is_empty():
		var capacite: FicheCapacite = atelier._capacites[0]
		var liste := _liste_avec(capacite.resource_path)
		# ⚠️ On impose un coût que la capacité ne porte PAS : c'est la surcharge du PORTEUR qu'on
		# mesure, celle que le moteur lit avant celle du catalogue.
		var impose := GameConstants.AbilityCost.ATWILL \
			if capacite.cost != GameConstants.AbilityCost.ATWILL else GameConstants.AbilityCost.ENCOUNTER
		var usages := SpinBox.new()
		usages.value = 4
		atelier._sur_ajout_de_capacite(liste, _liste_de_couts(impose), usages)

		_verifier(fiche.capacites_innées.has(capacite), "La capacité est posée sur la fiche")
		_egal(fiche.get_cout_effectif(capacite), impose,
			"C'est le coût du PORTEUR qui compte, pas celui du catalogue")
		if impose == GameConstants.AbilityCost.ENCOUNTER:
			_egal(int(fiche.usages_max_capacites.get(capacite.get_identifiant(), 0)), 4,
				"Les usages s'écrivent sur la fiche pour une réserve limitée")
		# ⚠️ Le CATALOGUE n'est pas touché : la capacité partagée reste intacte pour les autres.
		_verifier(capacite.resource_path != "" and capacite.cost != impose,
			"La ressource du catalogue n'a pas bougé")

		# Le retrait efface AUSSI les surcharges, sinon un coût fantôme reviendrait à la pose suivante.
		var connues := OptionButton.new()
		var liste_des_connues := fiche.get_capacites_connues()
		for connue in liste_des_connues:
			connues.add_item(connue.nom)
		connues.selected = liste_des_connues.find(capacite)
		atelier._sur_retrait_de_capacite(connues, liste_des_connues)
		_verifier(not fiche.capacites_innées.has(capacite), "La capacité sort de la fiche")
		_verifier(not fiche.cout_capacites.has(capacite.get_identifiant()),
			"…et sa surcharge de coût part avec elle")

	ecran.queue_free()
	_fin("L'atelier remplit le sac et pose une capacité avec son coût de porteur")


## ==============================================================================
## 3. LE MODÈLE PRÉPARÉ SURVIT À L'ESSAI
## ==============================================================================

func test_le_modele_survit_a_l_essai() -> void:
	_debut("Le combat reçoit une COPIE : la préparation de l'emplacement reste intacte")

	var ecran := _arene()
	var ouverte := _ouverte(ecran)
	var liste: OptionButton = ouverte[0]
	var atelier: EditeurCombattant = ouverte[1]
	var modele: FicheEntite = ouverte[2]

	# On prépare de quoi reconnaître la fiche : une dissimulation ET un objet dans le sac.
	modele.dissimulation = 40
	var divers: Array[FicheItem] = []
	for objet in atelier._objets:
		if objet.emplacement == GameConstants.SlotType.AUCUN:
			divers.append(objet)
			break
	if not divers.is_empty():
		modele.inventaire.append(divers[0])

	# Ce que l'essai engage : des fiches DISTINCTES (le combat peut les blesser, les tuer, les vider).
	var engagees: Array = ecran._joueurs_choisis()
	_egal(engagees.size(), 1, "Un combattant est engagé")
	_verifier(engagees[0] != modele, "L'engagement est une COPIE, pas le modèle")
	_egal(engagees[0].dissimulation, 40, "…qui porte la préparation")
	_egal(engagees[0].inventaire.size(), modele.inventaire.size(), "…sac compris")

	# Le combat salit sa copie ; le modèle de l'emplacement, lui, ne bouge pas.
	engagees[0].dissimulation = 0
	engagees[0].inventaire.clear()
	_egal(modele.dissimulation, 40, "Le modèle garde sa dissimulation")
	_egal(modele.inventaire.size(), divers.size(), "…et son sac")

	# ⚠️ Changer la FICHE d'une ligne rebâtit son modèle : un emplacement ne doit pas engager
	# quelqu'un d'autre que ce qu'on y lit, et l'atelier ne réglerait plus la même personne.
	liste.selected = 2
	var neuve: FicheEntite = ecran._fiche_preparee(liste)
	_verifier(neuve != modele, "Une autre fiche sur la ligne donne un autre modèle")
	_egal(neuve.dissimulation, 0, "…qui ne porte pas la préparation de la précédente")

	ecran.queue_free()
	_fin("Le combat reçoit une COPIE : la préparation de l'emplacement reste intacte")


## ==============================================================================
## 4. LES ÉTATS, PAR LE CHEMIN D'UNE VRAIE PARTIE
## ==============================================================================

func test_les_etats_se_posent() -> void:
	_debut("L'atelier pose un état du catalogue, et le total de dissimulation suit")

	var ecran := _arene()
	var ouverte := _ouverte(ecran)
	var atelier: EditeurCombattant = ouverte[1]
	var fiche: FicheEntite = ouverte[2]

	var avant := fiche.get_stat_totale("dissimulation")
	_verifier(fiche.get_statuts_actifs().is_empty(), "La fiche préparée part sans aucun état")

	# « Flou » : le premier des deux degrés qui donnent de la dissimulation.
	atelier._sur_pose_d_etat(_liste_d_etat("blur"))
	_verifier(fiche.a_le_statut("blur"), "L'état est posé sur la fiche préparée")
	_egal(fiche.get_stat_totale("dissimulation"), avant + 20, "…et ses 20 % comptent")

	# ⭐ « Dissimulation » (50 %) ne S'AJOUTE PAS au Flou : les deux visent la même valeur, c'est le
	# meilleur qui compte (voir FicheEntite._gagnant_des_non_cumulables) — total +50, et non +70.
	atelier._sur_pose_d_etat(_liste_d_etat("concealed"))
	_egal(fiche.get_stat_totale("dissimulation"), avant + 50, "Le meilleur des deux l'emporte")
	_verifier(atelier._texte_dissimulation().contains("50"),
		"…et l'écran annonce le total qui se jette : %s" % atelier._texte_dissimulation())

	# Le retrait se fait par la liste des états en cours, dans leur ordre d'application.
	var actifs := fiche.get_statuts_actifs()
	var liste := OptionButton.new()
	for id in actifs:
		liste.add_item(Statuts.get_nom(id))
	liste.selected = actifs.find("concealed")
	atelier._sur_retrait_d_etat(liste, actifs)
	_verifier(not fiche.a_le_statut("concealed"), "L'état sort de la fiche")
	_egal(fiche.get_stat_totale("dissimulation"), avant + 20,
		"…et c'est de nouveau le Flou qui compte")

	ecran.queue_free()
	_fin("L'atelier pose un état du catalogue, et le total de dissimulation suit")


## ==============================================================================
## LE NIVEAU, RÉGLÉ DEPUIS L'ATELIER
## ==============================================================================

## Une fiche d'essai à régler, avec la PREMIÈRE classe du catalogue qui a une définition : aucun identifiant
## de classe n'est écrit ici (l'auteur réorganise son catalogue), et `passer_au_niveau` a besoin de sa table.
func _fiche_a_regler() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Essai"
	for valeur in GameConstants.Classes.values():
		if DefinitionsPersonnage.get_classe(int(valeur)) != null:
			perso.classe = int(valeur)
			break
	return perso


## L'ATELIER, ouvert directement sur la fiche qu'on lui donne : c'est le geste du menu debug en jeu (F10,
## voir menu_debug.gd) — la fiche de ce test n'appartient à personne. ⚠️ `add_child` AVANT `ouvrir` : le cadre
## (l'en-tête, le corps, l'état) se bâtit au `_ready`, et c'est ce cadre que `ouvrir` remplit.
func _atelier_sur(fiche: FicheEntite) -> EditeurCombattant:
	var atelier: EditeurCombattant = (
		load("res://Scenes/Debug/editeur_combattant.tscn") as PackedScene
	).instantiate()
	add_child(atelier)
	atelier.ouvrir(fiche)
	return atelier


## ⭐⭐ Demande de l'auteur, 7 déc. 2026 : « la possibilité de régler le niveau d'un personnage dans
## l'atelier — ça ne sert pas dans l'arène vu qu'on peut déjà le faire nativement, mais en jeu quand on debug
## on ne peut pas le faire ».
##
## On tourne le VRAI contrôle (« Niveau », comme « PvMax » et « Pv ») : c'est la règle de la partie qui
## travaille, donc c'est la table de la CLASSE qui dit ce qu'on attend, jamais un chiffre écrit ici.
func test_regler_le_niveau_depuis_l_atelier() -> void:
	_debut("L'atelier amène la fiche au niveau demandé, et ne la fait jamais redescendre")

	var fiche := _fiche_a_regler()
	var classe := fiche.get_definition_classe()
	_verifier(classe != null, "La fiche d'essai a une classe au catalogue")
	if classe == null:
		_fin("L'atelier amène la fiche au niveau demandé, et ne la fait jamais redescendre")
		return

	var atelier := _atelier_sur(fiche)
	var boite := atelier.find_child("Niveau", true, false) as SpinBox
	_verifier(boite != null, "L'atelier a un compteur « Niveau »")
	if boite == null:
		atelier.queue_free()
		_fin("L'atelier amène la fiche au niveau demandé, et ne la fait jamais redescendre")
		return

	_egal(fiche.level, 1, "La fiche d'essai part au niveau 1")
	_egal(boite.value, float(fiche.level), "Le compteur part du niveau de la fiche")

	# ⭐ LA MONTÉE : la valeur attendue vient de la TABLE DE LA CLASSE, pas d'un nombre écrit ici.
	boite.value = 5
	_egal(fiche.level, 5, "La fiche est amenée au niveau demandé")
	_egal(fiche.bonus_attaque, classe.get_attaque(5), "…et les tables de la classe ont suivi, comme en jeu")
	# ⚠️ ON RELIT LE COMPTEUR DE L'ÉCRAN : l'atelier se REBÂTIT EN ENTIER à chaque geste (« voir
	# _rafraichir »), donc le widget d'avant n'est plus celui qu'on regarde — c'est celui-là qui compte.
	boite = atelier.find_child("Niveau", true, false) as SpinBox
	_verifier(boite != null, "L'écran rebâti a de nouveau son compteur « Niveau »")
	if boite == null:
		atelier.queue_free()
		_fin("L'atelier amène la fiche au niveau demandé, et ne la fait jamais redescendre")
		return
	_egal(boite.value, 5.0, "…et le compteur de l'écran l'affiche")
	_verifier(
		atelier._texte_du_niveau().contains(str(fiche.level)),
		"…et l'écran dit où l'on est : %s" % atelier._texte_du_niveau()
	)

	# ⚠️ ON NE REDESCEND JAMAIS : le moteur ne défait pas une montée, et l'écran rebâti redit le niveau où
	# l'on est — c'est ce que le joueur a sous les yeux.
	boite.value = 2
	_egal(fiche.level, 5, "Redescendre ne la déshabille pas")
	boite = atelier.find_child("Niveau", true, false) as SpinBox
	_verifier(boite != null, "L'écran rebâti a encore son compteur")
	if boite != null:
		_egal(boite.value, 5.0, "…et le compteur de l'écran redit le niveau où l'on est")

	atelier.queue_free()
	_fin("L'atelier amène la fiche au niveau demandé, et ne la fait jamais redescendre")


## ⭐⭐⭐ UNE CARACTÉRISTIQUE QUI MONTE AGRANDIT LE MAXIMUM DES PV — ET L'ATELIER NE DOIT NI LAISSER UN PLEIN
## DERRIÈRE, NI SOIGNER UN BLESSÉ (17 déc. 2026 — retour de l'auteur : « les pv des personnages d20 dans l'arène ne
## sont pas au maximum si on change […] leur constitution avant de commencer un combat »).
##
## ⚠️⚠️ LES DEUX FACES COMPTENT AUTANT L'UNE QUE L'AUTRE : la boîte « PV » existe pour régler un blessé (éprouver un
## soin, par exemple). Un atelier qui remonterait les PV à chaque cran rendrait ce réglage impossible — c'est
## pourquoi la règle est « ce qui ÉTAIT plein le reste », et rien de plus.
##
## ⚠️ LA CARACTÉRISTIQUE EST CHOISIE PAR SON NOM DE BASE (« constitution »), et le maximum est LU sur la fiche :
## aucun chiffre de PV n'est écrit ici.
func test_une_constitution_qui_monte_garde_le_combattant_plein() -> void:
	_debut("La Constitution qui monte garde un combattant plein, et ne soigne pas un blessé")

	# 1. UN COMBATTANT PLEIN LE RESTE, et son maximum a bien grandi.
	var atelier := _atelier_sur(_fiche_a_regler())
	var fiche: FicheEntite = atelier._fiche
	fiche.pv_max = 10
	fiche.arriver_plein()
	var maximum_avant := fiche.get_pv_max_totale()
	_egal(fiche.pv_actuels, maximum_avant, "Le combattant part plein")
	# ⚠️ +4, ET NON +1 : le modificateur change tous les DEUX points, donc c'est le pas qui garantit que le maximum
	# bouge — quel que soit le système de règles de la partie.
	atelier._regler_caracteristique("constitution", 4)
	if fiche.get_pv_max_totale() > maximum_avant:
		_egal(
			fiche.pv_actuels, fiche.get_pv_max_totale(),
			"…et il l'est resté : le maximum a grandi (%d → %d)" % [maximum_avant, fiche.get_pv_max_totale()]
		)
	else:
		# ⚠️ UNE CLASSE QUI NE COMPTE PAS LA CONSTITUTION (les classes du d100, voir pv_bonus_constitution) : le
		# maximum ne bouge donc pas, et la règle n'a rien à rattraper. L'essai le DIT au lieu de rougir pour rien.
		_egal(fiche.pv_actuels, maximum_avant, "Sans part de Constitution, le maximum ne bouge pas — ni les PV")

	# 2. UN BLESSÉ VOLONTAIRE N'EST PAS SOIGNÉ PAR LE MÊME GESTE — le même cadre, la même fiche : c'est la face qui
	# compte autant que la première, parce que la boîte « PV » existe précisément pour régler un blessé.
	fiche.pv_actuels = maxi(1, fiche.get_pv_max_totale() / 2)
	var ses_pv := fiche.pv_actuels
	atelier._regler_caracteristique("constitution", 4)
	_egal(fiche.pv_actuels, ses_pv, "Un blessé volontaire n'est pas soigné par un cran de caractéristique")
	_verifier(
		fiche.pv_actuels < fiche.get_pv_max_totale(),
		"…et il reste sous son maximum : la boîte « PV » garde le dernier mot"
	)

	# ⚠️⚠️ ON LAISSE PASSER LES TRAMES QUE `_rafraichir` A DEMANDÉES, et ce n'est pas une politesse : chaque geste
	# libère tous les widgets du cadre avec `queue_free`, et une suite qui se termine sur cet empilement fait compter
	# au moteur « 15 resources still in use at exit » — elle est alors comptée en ÉCHEC alors que toutes ses
	# vérifications passent (mesuré : c'est ce qui est arrivé au premier jet de cet essai, avec deux cadres ouverts).
	await get_tree().process_frame
	await get_tree().process_frame
	remove_child(atelier)
	atelier.free()
	_fin("La Constitution qui monte garde un combattant plein, et ne soigne pas un blessé")
