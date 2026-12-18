extends Node
## LE POIDS D'UN POUVOIR POUR L'IA (`FicheCapacite.poids_ia`, la colonne « RandomVal » du classeur
## d'origine) : quand une créature connaît plusieurs pouvoirs, c'est ce nombre qui départage les
## tirages. 1 est neutre.
##
## ⚠️ Ce que ces tests protègent : le champ EXISTAIT, il était DOCUMENTÉ (« c'est ce nombre qui
## départage les tirages ») et importé, mais aucun code ne le lisait — l'IA tirait à égalité au
## hasard. L'auteur réglait 5 sur le souffle d'un dragon noir et le souffle sortait exactement aussi
## souvent que les pouvoirs voisins, d'où le rapport « il n'utilise jamais son souffle ».
##
## Tout se mesure sur des TOURS D'IA, sans écran : `calculer_action_ia` est une fonction de calcul,
## elle n'a besoin d'aucune scène montée (même idiome que Tests/test_recharge.gd). Les capacités ne
## sont jamais payées ici : on mesure le TIRAGE, pas l'usure.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
## ⚠️ LE DRAGON EST CHERCHÉ PAR SON IDENTIFIANT, JAMAIS PAR UN CHEMIN FIGÉ : l'auteur DÉPLACE ses
## fiches de `d20_custom` vers `d20_edited` dès qu'il les retouche (son sprite, ici), et un chemin
## écrit en dur casserait ce test le jour même du déménagement.
const DRAGON_ADULTE := "adult_black_dragon"
const DOSSIERS_DES_MONSTRES: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]

## Assez de tours pour que la marge soit large : un pouvoir attendu à 40 % des tours a un écart-type
## d'environ 1,7 point sur 800 tours, donc les seuils de ces tests sont à plusieurs écarts-types.
const TOURS := 800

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


## ==============================================================================
## LE MATÉRIEL D'ESSAI
## ==============================================================================

## Un pouvoir offensif de laboratoire : des dégâts (donc « offensif » pour les règles), un poids, et
## le coût le plus libre qui soit.
func _pouvoir(nom: String, poids: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.usages_max = 1
	cap.cible = GameConstants.Target.ENEMY
	cap.poids_ia = poids
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "5"
	cap.effets.append(effet)
	return cap


func _heros() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Héros"
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


func _monstre(pouvoirs: Array[FicheCapacite]) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Bête"
	fiche.pv_max = 50
	fiche.pv_actuels = 50
	for pouvoir in pouvoirs:
		fiche.capacites_innées.append(pouvoir)
	return fiche


## Ce que l'IA choisit sur TOURS tours, compté par action. Une instance de combat sans écran, comme
## dans Tests/test_recharge.gd.
func _mesurer(monstre: FicheEntite) -> Dictionary:
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.equipe_joueurs = [_heros()] as Array[FicheEntite]
	var compte := {}
	for i in range(TOURS):
		var action: Dictionary = combat.calculer_action_ia(monstre, GameConstants.Distance.CLOSE)
		var cle := str(action.get("type", "?"))
		if cle == "CAPACITE" and action.get("capacite") != null:
			cle = "capacite:" + str(action["capacite"].nom)
		compte[cle] = int(compte.get(cle, 0)) + 1
	combat.free()
	return compte


## La part d'un choix, en pourcentage des tours.
func _part(compte: Dictionary, cle: String) -> float:
	return float(int(compte.get(cle, 0))) / float(TOURS) * 100.0


## ==============================================================================
## 1. LE POIDS DÉPARTAGE VRAIMENT
## ==============================================================================

func test_le_poids_departage_les_tirages() -> void:
	_debut("Un pouvoir de poids 9 triomphe de deux pouvoirs de poids 1")

	var fort := _pouvoir("Souffle", 9)
	var faible_a := _pouvoir("Coup A", 1)
	var faible_b := _pouvoir("Coup B", 1)
	var compte := _mesurer(_monstre([faible_a, fort, faible_b]))

	var part_fort := _part(compte, "capacite:Souffle")
	var part_a := _part(compte, "capacite:Coup A")
	var part_b := _part(compte, "capacite:Coup B")
	print("  poids 9 / 1 / 1 sur %d tours : %.1f %% — %.1f %% — %.1f %%" % [
		TOURS, part_fort, part_a, part_b
	])

	# Attendu : le jet de pouvoir passe un tour sur deux, puis 9 chances sur 11 → ≈ 41 % des tours.
	_verifier(
		part_fort >= 30.0,
		"Le pouvoir le plus lourd sort au moins 3 tours sur 10 (mesuré %.1f %%)" % part_fort
	)
	_verifier(
		part_a <= 15.0 and part_b <= 15.0,
		"…et les poids 1 se partagent les miettes (%.1f %% et %.1f %%)" % [part_a, part_b]
	)
	_fin("Un pouvoir de poids 9 triomphe de deux pouvoirs de poids 1")


## ==============================================================================
## 2. UN POIDS MUET NE FAUSSE RIEN
## ==============================================================================

func test_un_poids_muet_reste_equitable() -> void:
	_debut("Poids 0, poids 1 et poids négatif se tirent à égalité")

	# ⚠️ Une donnée muette (0, absente, négative) vaut 1 : ni elle n'écrase le tirage, ni elle ne le
	# fausse. Un catalogue importé contient toujours des poids qu'on n'a pas remplis.
	var zero := _pouvoir("Poids zéro", 0)
	var neutre := _pouvoir("Poids neutre", 1)
	var negatif := _pouvoir("Poids négatif", -3)
	var compte := _mesurer(_monstre([zero, neutre, negatif]))

	var parts := {
		"Poids zéro": _part(compte, "capacite:Poids zéro"),
		"Poids neutre": _part(compte, "capacite:Poids neutre"),
		"Poids négatif": _part(compte, "capacite:Poids négatif"),
	}
	print("  poids 0 / 1 / -3 sur %d tours : %.1f %% — %.1f %% — %.1f %%" % [
		TOURS, parts["Poids zéro"], parts["Poids neutre"], parts["Poids négatif"]
	])

	# Attendu : 1/6 des tours chacun ≈ 16,7 %.
	for nom in parts.keys():
		_verifier(
			float(parts[nom]) >= 9.0,
			"« %s » sort quand même, à égalité (mesuré %.1f %%)" % [nom, parts[nom]]
		)
	_verifier(
		int(compte.get("ATTAQUE", 0)) > 0,
		"…et l'autre moitié des tours reste une attaque : le poids ne rend pas bavard"
	)
	_fin("Poids 0, poids 1 et poids négatif se tirent à égalité")


## Une fiche par son IDENTIFIANT, dans les deux dossiers du catalogue (voir DOSSIERS_DES_MONSTRES).
func _fiche_de(identifiant: String) -> FicheEntite:
	for dossier in DOSSIERS_DES_MONSTRES:
		var chemin := "%s/%s.tres" % [dossier, identifiant]
		if FileAccess.file_exists(chemin):
			var fiche: FicheEntite = load(chemin)
			return fiche
	_verifier(false, "Fiche absente : %s dans %s" % [identifiant, str(DOSSIERS_DES_MONSTRES)])
	return null


## ==============================================================================
## 3. LE CAS DE L'AUTEUR : LE SOUFFLE DU DRAGON NOIR
## ==============================================================================

func test_le_souffle_du_dragon_noir_sort_plus_souvent() -> void:
	_debut("Le souffle du dragon noir adulte (poids 5) sort plus que tous ses autres pouvoirs")

	var dragon: FicheEntite = _fiche_de(DRAGON_ADULTE)
	_verifier(dragon != null, "Le fichier du dragon noir adulte est là")
	if dragon == null:
		_fin("Le souffle du dragon noir adulte (poids 5) sort plus que tous ses autres pouvoirs")
		return

	# La donnée réelle : le souffle pèse 5, les deux autres pouvoirs offensifs pèsent 1.
	var souffle: FicheCapacite = null
	for cap in dragon.get_capacites_connues():
		if cap != null and cap.nom.begins_with("Acid Breath") \
				and cap.cost == GameConstants.AbilityCost.RECHARGE:
			souffle = cap
	_verifier(souffle != null, "…son souffle à RECHARGE y est")
	if souffle == null:
		_fin("Le souffle du dragon noir adulte (poids 5) sort plus que tous ses autres pouvoirs")
		return

	_egal(souffle.poids_ia, 5, "Le souffle porte le poids réglé par l'auteur")
	var compte := _mesurer(dragon)
	var part := _part(compte, "capacite:Acid Breath")
	var autres := _part(compte, "capacite:Frightful Presence") \
		+ _part(compte, "capacite:Wing Attack (Costs 2 Actions)")
	print("  sur %d tours : souffle %.1f %% — tous les autres pouvoirs réunis %.1f %%" % [
		TOURS, part, autres
	])

	# Attendu : le jet de pouvoir passe un tour sur deux, puis 5 chances sur 7 → ≈ 36 % des tours.
	_verifier(
		part >= 25.0,
		"Le souffle sort au moins un tour sur quatre (mesuré %.1f %%)" % part
	)
	_verifier(
		part > autres,
		"…et plus souvent que tous les autres pouvoirs réunis (%.1f %% contre %.1f %%)" % [part, autres]
	)
	_fin("Le souffle du dragon noir adulte (poids 5) sort plus que tous ses autres pouvoirs")


## ==============================================================================
## 4. LE PORTEUR A LE DERNIER MOT (`FicheEntite.ai_block`)
## ==============================================================================
##
## ⭐ La table du monstre surcharge le poids de ses propres pouvoirs — et c'est son INTÉRÊT, parce que
## `poids_ia` vit sur la CAPACITÉ : la régler règle tous ceux qui la connaissent.
##
## ⚠️ CONTRAT DU RÉGLAGE : une table VIDE (le défaut `[["",0]]` de la fiche) ne change RIEN. Un poids
## de 0, lui, ÉCARTE le pouvoir du tirage : la créature le connaît, l'IA ne le choisit pas.

## Deux pouvoirs offensifs de même poids (1) : sans table, ils se partagent les tirages.
func _deux_pouvoirs() -> FicheEntite:
	return _monstre([_pouvoir("Coup A", 1), _pouvoir("Coup B", 1)])


func _capacite(bete: FicheEntite, nom: String) -> FicheCapacite:
	for cap in bete.capacites_innées:
		if cap.nom == nom:
			return cap
	return null


func test_la_table_du_porteur_surcharge_le_poids() -> void:
	_debut("Une table qui règle « Coup A » à 9 fait triompher ce pouvoir")

	var bete := _deux_pouvoirs()
	var table: Array[Array] = [["Coup A", 9]]
	bete.ai_block = table
	var compte := _mesurer(bete)
	var a := _part(compte, "capacite:Coup A")
	var b := _part(compte, "capacite:Coup B")
	print("  poids imposés 9 / 1 sur %d tours : %.1f %% — %.1f %%" % [TOURS, a, b])

	_verifier(a >= 30.0, "Le pouvoir réglé sort plus d'un tour sur trois (mesuré %.1f %%)" % a)
	_verifier(b <= 15.0, "…et l'autre se contente du reste (%.1f %%)" % b)
	_verifier(a > b * 3.0, "Le rapport penche nettement (%.1f %% contre %.1f %%)" % [a, b])
	_fin("Une table qui règle « Coup A » à 9 fait triompher ce pouvoir")


func test_une_table_vide_ne_change_rien() -> void:
	_debut("La table par défaut ne change RIEN : c'est le contrat de ce réglage")

	# ⚠️ Le défaut du champ est [["",0]] — un emplacement à remplir. Il ne doit attraper AUCUNE
	# capacité (aucune n'a de nom vide) : le tirage reste celui de la capacité, et le taux de pouvoirs
	# reste celui de la chance de la créature.
	var bete := _deux_pouvoirs()
	_egal(bete.ai_block.size(), 1, "Une fiche neuve porte l'entrée vide du défaut")
	var compte := _mesurer(bete)
	var a := _part(compte, "capacite:Coup A")
	var b := _part(compte, "capacite:Coup B")
	var total := a + b
	print("  table vide sur %d tours : %.1f %% — %.1f %% (%.1f %% de pouvoirs)" % [TOURS, a, b, total])

	_verifier(a >= 15.0 and a <= 35.0, "Les deux pouvoirs se partagent les tirages (%.1f %%)" % a)
	_verifier(b >= 15.0 and b <= 35.0, "…à égalité (%.1f %%)" % b)
	_verifier(total >= 35.0 and total <= 65.0, "…et le taux de pouvoirs est inchangé (%.1f %%)" % total)
	_fin("La table par défaut ne change RIEN : c'est le contrat de ce réglage")


func test_un_poids_nul_ecarte_le_pouvoir() -> void:
	_debut("Un poids de 0 écarte le pouvoir : la créature le connaît sans s'en servir")

	var bete := _deux_pouvoirs()
	var table: Array[Array] = [["Coup B", 0]]
	bete.ai_block = table
	var compte := _mesurer(bete)
	var a := _part(compte, "capacite:Coup A")
	print("  « Coup B » à 0 sur %d tours : %.1f %% pour Coup A, %d fois Coup B" % [
		TOURS, a, int(compte.get("capacite:Coup B", 0))
	])

	_egal(int(compte.get("capacite:Coup B", 0)), 0, "Le pouvoir écarté n'est JAMAIS tiré")
	_verifier(a >= 35.0, "…et l'autre prend tous les tours de pouvoir (%.1f %%)" % a)
	_fin("Un poids de 0 écarte le pouvoir : la créature le connaît sans s'en servir")


func test_le_reglage_par_le_nom_ou_l_identifiant() -> void:
	_debut("La table reconnaît un pouvoir par son nom comme par son identifiant")

	var bete := _deux_pouvoirs()
	var coup_a := _capacite(bete, "Coup A")
	_verifier(coup_a != null, "Le pouvoir est bien dans la fiche")
	if coup_a == null:
		_fin("La table reconnaît un pouvoir par son nom comme par son identifiant")
		return

	_egal(bete.get_poids_ia(coup_a), 1, "Sans table, le poids est celui de la capacité")
	_egal(str(bete.ai_block[0][0]), "", "…et la table garde l'entrée vide du défaut")

	bete.regler_le_poids_ia(coup_a, 9)
	_egal(bete.get_poids_ia(coup_a), 9, "Régler ici surcharge le poids")
	_egal(bete.ai_block.size(), 1, "…l'entrée de décor a disparu")
	_egal(str(bete.ai_block[0][0]), "Coup A", "…au profit du nom du pouvoir")

	bete.regler_le_poids_ia(coup_a, 0)
	_egal(bete.get_poids_ia(coup_a), 0, "Un poids de 0 se lit tel quel : le pouvoir est écarté")

	bete.oublier_le_poids_ia(coup_a)
	_egal(bete.get_poids_ia(coup_a), 1, "Oublier la surcharge rend le poids de la capacité")
	_egal(bete.ai_block.size(), 1, "…et la table retrouve sa forme")
	_egal(str(bete.ai_block[0][0]), "", "…vide, comme une fiche qu'on n'a jamais réglée")

	# La reconnaissance : casse, espaces et identifiant n'y font rien.
	var par_nom: Array[Array] = [["  COUP a ", 7]]
	bete.ai_block = par_nom
	_egal(bete.get_poids_ia(coup_a), 7, "Le nom se reconnaît sans la casse ni les espaces")
	var par_identifiant: Array[Array] = [["coup_a", 3]]
	bete.ai_block = par_identifiant
	_egal(bete.get_poids_ia(coup_a), 3, "L'identifiant aussi")
	var inconnu: Array[Array] = [["Pouvoir inconnu", 9]]
	bete.ai_block = inconnu
	_egal(bete.get_poids_ia(coup_a), 1, "Une entrée qui ne nomme aucun de ses pouvoirs est inerte")
	_egal(bete.get_poids_ia(null), 0, "Une capacité nulle ne pèse rien")
	_fin("La table reconnaît un pouvoir par son nom comme par son identifiant")
