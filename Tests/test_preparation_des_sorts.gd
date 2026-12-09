extends Node

## LA PRÉPARATION DES SORTS — les TROIS réponses (qui prépare, quoi, et combien) vivent dans
## `ListeDePreparation`, et c'est cette liste que montrent le camp, l'auberge et la taverne (demande de
## l'auteur, 9 déc. 2026 : « auberge, taverne (hub) et camp »).
##
## ⭐⭐⭐ LA RÈGLE, DANS SA FORME NEUVE (9 déc. 2026) : « un lanceur connaît une liste de sorts ; il mémorise
## chaque jour un nombre = niveau + modificateur incantation. Il utilise ensuite ses slots librement pour
## les lancer, mais il ne peut choisir que parmi les sorts qu'il a préparé. »
## Le COMPTE est donc GLOBAL (voir FicheEntite.get_nb_sorts_preparables) ; les emplacements bornent
## l'INCANTATION, plus la préparation.
##
## ⚠️ LE TEST MONTE SES PROPRES FICHES ET SES PROPRES SORTS : la règle se vérifie donc sans dépendre d'une
## classe ni d'un catalogue que l'auteur règle entre deux essais.
##
## ⭐⚠️ C'EST LE MÊME TEST QUI MESURE CE QUE LA RÈGLE VAUT : les nombres attendus se LISENT sur la fiche
## (`get_nb_sorts_preparables`, `get_nb_sorts_memorises`) et jamais recopiés — sauf la courbe des
## caractéristiques du d20 (16 ⇒ +3, 8 ⇒ −1), qui est une règle du JEU et non un réglage de l'auteur.

var echecs: Array[String] = []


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


## Un sort qui se paie d'un emplacement de sort (le seul genre qui se prépare).
func _sort(nom: String, niveau: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.SLOT
	cap.niveau_slot = niveau
	return cap


## Un TOUR DE MAGIE : à volonté, donc jamais préparé (voir ListeDePreparation).
func _tour_de_magie(nom: String) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.niveau_slot = 0
	return cap


## Un lanceur monté à la main : `preparation` dit s'il doit préparer ses sorts (c'est la règle de sa
## CLASSE, voir DefinitionClasse.memorisation_requise), `emplacements` sa table d'emplacements.
func _lanceur(nom: String, preparation: bool, emplacements: Array[int],
		sorts: Array[FicheCapacite]) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.memorisation_requise = preparation
	perso.spell_slots_max = emplacements.duplicate()
	perso.spell_slots_actuels = emplacements.duplicate()
	for sort in sorts:
		perso.grimoire_sorts.append(sort)
	return perso


## Une classe d'essai qui ne déclare QUE sa caractéristique d'incantation : c'est ce que lit le compte de
## préparation (voir FicheEntite.get_bonus_incantation). ⚠️ Montée ici, jamais empruntée au catalogue :
## le test ne touche à rien de ce que l'auteur règle.
func _classe_a_incantation(ability: GameConstants.Abilities) -> DefinitionClasse:
	var fabriquee := DefinitionClasse.new()
	fabriquee.nom = "Classe d'essai"
	fabriquee.caracteristique_incantation = ability
	return fabriquee


## ==============================================================================
## 1. QUI PRÉPARE
## ==============================================================================

func test_qui_doit_preparer() -> void:
	_debut("Seuls les personnages dont la CLASSE exige la préparation préparent")
	var mage := _lanceur("Mage", true, [2, 0, 0, 0, 0, 0, 0, 0, 0], [_sort("Projectile", 1)])
	var guerrier := _lanceur("Guerrier", false, [0, 0, 0, 0, 0, 0, 0, 0, 0], [])

	var lanceurs := ListeDePreparation.lanceurs([mage, guerrier, null])
	_egal(lanceurs.size(), 1, "Un seul lanceur : celui qui doit préparer (et un membre nul ne compte pas)")
	_egal(lanceurs[0].nom, "Mage", "…et c'est bien lui")

	_verifier(
		ListeDePreparation.a_preparer_quelqu_un([mage, guerrier]),
		"Avec un mage, il y a quelqu'un à qui proposer la préparation"
	)
	_verifier(
		not ListeDePreparation.a_preparer_quelqu_un([guerrier]),
		"Sans lanceur, l'écran n'a rien à proposer — c'est ce qui cache le bouton de l'auberge"
	)
	_verifier(not ListeDePreparation.a_preparer_quelqu_un([] as Array[FicheEntite]), "Une équipe vide non plus")

	_fin("Seuls les personnages dont la CLASSE exige la préparation préparent")


## ==============================================================================
## 2. QUOI, ET COMBIEN
## ==============================================================================

func test_ce_qui_se_prepare_et_combien() -> void:
	_debut("On prépare les sorts CONNUS qui se paient d'un emplacement, à hauteur du compte")
	var projectile := _sort("Projectile magique", 1)
	var armure := _sort("Armure de mage", 1)
	var boule := _sort("Boule de feu", 3)
	var tour := _tour_de_magie("Trait de feu")
	var mage := _lanceur("Mage", true, [2, 0, 1, 0, 0, 0, 0, 0, 0], [projectile, armure, boule, tour])

	# QUOI : les sorts connus du niveau qui se paient d'un emplacement — le tour de magie reste dehors,
	# et le sort de niveau 3 n'apparaît pas au niveau 1.
	var niveau_1 := ListeDePreparation.sorts_preparables(mage, 1)
	_egal(niveau_1.size(), 2, "Deux sorts de niveau 1 se préparent")
	_verifier(not niveau_1.has(tour), "Un tour de magie (à volonté) n'a rien à préparer")
	_egal(
		ListeDePreparation.sorts_preparables(mage, 2).size(), 0,
		"Un niveau sans emplacement ne propose rien"
	)
	_egal(
		ListeDePreparation.sorts_preparables(mage, 3).size(), 1,
		"Le sort de niveau 3 se prépare au niveau 3"
	)

	# COMBIEN : « niveau de classe + modificateur de la caractéristique d'incantation » — la règle neuve.
	var fabriquee := _classe_a_incantation(GameConstants.Abilities.INTELLIGENCE)
	mage.level = 4
	mage.intelligence = 16
	_egal(
		mage.get_nb_sorts_preparables(fabriquee), 7,
		"Niveau 4 + Intelligence 16 (+3) : sept sorts préparables"
	)
	mage.intelligence = 8
	_egal(
		mage.get_nb_sorts_preparables(fabriquee), 3,
		"…et Intelligence 8 (−1) en donne trois : le compte suit le MODIFICATEUR"
	)
	_egal(
		mage.get_nb_sorts_preparables(), mage.get_niveau_de_classe(),
		"Une classe qui ne déclare pas de caractéristique d'incantation n'ajoute rien (NONE = 0)"
	)

	# ⭐ LE COMPTE EST GLOBAL, ET C'EST LUI QUI BORNE — plus les emplacements d'un niveau. On monte donc
	# au niveau 2 : deux sorts préparables, alors que le niveau 3 a un emplacement et le niveau 1 en a deux.
	mage.level = 2
	mage.intelligence = 16
	_egal(mage.get_nb_sorts_preparables(), 2, "Sans caractéristique déclarée, le compte est le niveau")
	_verifier(mage.memoriser(projectile), "Le premier sort se prépare")
	_verifier(mage.memoriser(armure), "Le second aussi")
	# ⚠️ Redemander un sort DÉJÀ préparé n'est pas un refus : la fiche rend VRAI sans rien ajouter
	# (voir FicheEntite.memoriser) — il n'est donc jamais compté deux fois.
	_verifier(mage.memoriser(projectile), "Redemander le même sort n'est pas un refus")
	_egal(mage.get_nb_sorts_memorises(), 2, "…et il n'est pas compté deux fois")

	# Un troisième sort est refusé — c'est exactement ce que la liste ne propose plus (elle désactive ses
	# boutons quand le compte est atteint).
	var troisieme := _sort("Projectile renforcé", 1)
	mage.grimoire_sorts.append(troisieme)
	_verifier(
		not mage.memoriser(troisieme),
		"Un troisième sort est refusé : le compte (2) est atteint"
	)
	_egal(mage.get_nb_sorts_memorises(), 2, "…et rien n'est entré")
	_verifier(
		ListeDePreparation.texte_preparation(mage).contains("2/2"),
		"La ligne annonce ce qui est préparé : %s" % ListeDePreparation.texte_preparation(mage)
	)

	# Et les NIVEAUX qu'un écran doit montrer : ceux qui ont des emplacements, du plus bas au plus haut.
	var niveaux := ListeDePreparation.niveaux_d_emplacements(mage)
	_egal(niveaux, [1, 3] as Array[int], "Les niveaux montrés sont ceux qui ont des emplacements")

	_fin("On prépare les sorts CONNUS qui se paient d'un emplacement, à hauteur du compte")


## ==============================================================================
## 3. LA LISTE SE CONSTRUIT, ET LA POPUP SE FERME QUAND IL N'Y A PERSONNE
## ==============================================================================

func test_la_liste_se_construit() -> void:
	_debut("La liste se remplit (et se vide), et la popup refuse de s'ouvrir pour personne")
	var projectile := _sort("Projectile magique", 1)
	var mage := _lanceur("Mage", true, [2, 0, 0, 0, 0, 0, 0, 0, 0], [projectile])

	var conteneur := VBoxContainer.new()
	add_child(conteneur)
	_verifier(
		ListeDePreparation.remplir(conteneur, [mage]), "La liste se remplit pour un lanceur"
	)
	_verifier(
		conteneur.get_child_count() > 0,
		"…et elle écrit quelque chose (%d ligne(s))" % conteneur.get_child_count()
	)
	_verifier(
		conteneur.find_child("Preparer_%s" % projectile.get_identifiant(), true, false) != null,
		"…dont un bouton pour préparer le sort connu"
	)

	_verifier(
		not ListeDePreparation.remplir(conteneur, [] as Array[FicheEntite]),
		"Sans lanceur, la liste se vide et le DIT (elle rend faux)"
	)
	_egal(conteneur.get_child_count(), 0, "…et le conteneur est bien vidé")

	# La popup des écrans de ville : elle ne s'ouvre que s'il y a quelqu'un à qui proposer la
	# préparation — c'est ce que les écrans testent avant d'afficher leur bouton.
	var popup: PopupPreparationSorts = preload(
		"res://Scenes/Commun/popup_preparation_sort.tscn"
	).instantiate()
	add_child(popup)
	_verifier(not popup.ouvrir([] as Array[FicheEntite]), "La popup refuse une équipe sans lanceur")
	_verifier(not popup.visible, "…et reste fermée")
	_verifier(popup.ouvrir([mage], "Auberge"), "Elle s'ouvre pour un lanceur")
	_verifier(popup.visible, "…et se montre")
	_verifier(
		popup.find_child("ListePreparation", true, false).get_child_count() > 0,
		"…avec la MÊME liste que le camp (celle de ListeDePreparation)"
	)
	popup.fermer()
	_verifier(not popup.visible, "Elle se referme")

	conteneur.queue_free()
	popup.queue_free()
	_fin("La liste se remplit (et se vide), et la popup refuse de s'ouvrir pour personne")
