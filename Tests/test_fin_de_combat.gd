extends Node

## ⭐⭐⭐ LA FIN D'UN COMBAT, SANS AUCUN ÉCRAN (14 déc. 2026).
##
## Cette pièce est née d'un constat : l'écran de combat standard savait terminer un combat — expérience,
## montées de niveau, butin du lieu, dépouilles de chaque créature, or, et le drapeau qui ouvre le butin d'un
## point d'intérêt — mais ce savoir vivait DANS l'écran, et l'écran tactique n'en avait rien. Le recopier
## aurait créé deux règles de butin. Ces essais éprouvent la règle unique.
##
## ⚠️ LE BUTIN EST ALÉATOIRE (FicheEntite.tirer_butin et la table du donjon lancent des dés) : ces essais ne
## disent donc JAMAIS ce qui doit tomber. Ils vérifient des RELATIONS — que l'or annoncé est bien celui qui
## arrive dans la bourse, et que ce qui a été annoncé est bien ce qui a été donné. Une valeur en dur ici
## deviendrait fausse au premier réglage de l'auteur, sans rien prouver de plus.
##
## ⚠️ AUCUN FICHIER DU CATALOGUE N'EST OUVERT : les fiches sont montées ici. Rien n'est sauvé.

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


## Un adversaire monté sur place, avec l'expérience qu'il vaudra une fois vaincu.
func _un_ennemi(nom: String, xp: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.xp_donnee = xp
	return fiche


## Un héros monté sur place. Il est VIVANT par défaut, ce qui est la seule chose que la fin demande.
func _un_heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 20
	fiche.pv_actuels = 20
	return fiche


## ==============================================================================
## 1. L'EXPÉRIENCE
## ==============================================================================

func test_une_victoire_partage_l_experience_entre_les_survivants() -> void:
	_debut("L'expérience des vaincus se partage entre ceux qui sont debout")

	var ennemis: Array[FicheEntite] = [_un_ennemi("Gobelin", 10), _un_ennemi("Troll", 40)]
	var survivants: Array[FicheEntite] = [_un_heros("Alys"), _un_heros("Bran")]

	# ⚠️ L'ATTENDU EST DÉDUIT DES OBJETS, jamais écrit en dur : c'est le total de ce que valent CES ennemis,
	# divisé entre CES survivants. Le jour où l'auteur change la formule, l'essai suit ou rougit.
	var total := 0
	for ennemi in ennemis:
		total += ennemi.xp_donnee
	var attendu := maxi(1, floori(float(total) / survivants.size()))

	var bourse_avant: int = GameState.gold
	var xp_avant: int = survivants[0].xp_actuelle
	var rapport := FinDeCombat.terminer(ennemis, survivants, true)

	_egal(rapport.xp_par_survivant, attendu, "Chacun reçoit sa part")
	_verifier(rapport.lignes.size() >= 1, "Le rapport dit au moins l'expérience gagnée")
	_verifier(rapport.lignes[0].contains(str(attendu)), "Et il l'annonce avec le bon chiffre")
	# ⚠️ LE RAPPORT NE SUFFIT PAS : il peut annoncer juste sans rien donner. On mesure donc l'effet RÉEL sur
	# le héros — c'est la moitié qui empêcherait une méthode qui se contenterait de composer des phrases.
	_egal(
		survivants[0].xp_actuelle - xp_avant, attendu,
		"Et chacun l'a RÉELLEMENT reçue"
	)
	_fin("L'expérience des vaincus se partage entre ceux qui sont debout")


## ==============================================================================
## 2. L'OR ARRIVE VRAIMENT DANS LA BOURSE
## ==============================================================================

func test_la_victoire_met_dans_la_bourse_tout_ce_qu_elle_annonce() -> void:
	_debut("Tout l'or annoncé par le rapport est celui qui entre dans la bourse")

	# ⚠️ La table du lieu est écartée : une partie d'essai n'a pas de donjon actif, et ce n'est pas elle qu'on
	# éprouve ici. On la remet comme on l'a trouvée.
	var table_d_avant: Resource = GameState.table_donjon_active
	GameState.table_donjon_active = null

	var ennemis: Array[FicheEntite] = [_un_ennemi("Gobelin", 10), _un_ennemi("Gobelin", 10)]
	var survivants: Array[FicheEntite] = [_un_heros("Alys")]

	var bourse_avant: int = GameState.gold
	var rapport := FinDeCombat.terminer(ennemis, survivants, true)
	var bourse_apres: int = GameState.gold

	_egal(bourse_apres - bourse_avant, rapport.or_total, "L'or entré est exactement celui du rapport")
	_egal(rapport.or_du_lieu, 0, "Sans table de donjon, le lieu ne donne rien")
	_verifier(
		rapport.or_des_depouilles == rapport.or_total,
		"sans table du lieu, tout l'or vient des dépouilles"
	)
	# ⚠️ L'INVERSE COMPTE AUSSI, et c'est le vrai piège : un rapport qui n'annonce rien ne doit rien avoir
	# donné. Sans cette moitié, une méthode qui donnerait de l'or en silence passerait.
	if rapport.or_des_depouilles == 0:
		_verifier(
			not rapport.lignes.any(func(l: String): return l.contains("pièces d'or")),
			"un rapport sans or n'annonce aucune pièce"
		)

	GameState.table_donjon_active = table_d_avant
	_fin("Tout l'or annoncé par le rapport est celui qui entre dans la bourse")


## ==============================================================================
## 3. UNE DÉFAITE NE DONNE RIEN
## ==============================================================================

func test_une_defaite_ne_touche_a_rien() -> void:
	_debut("Une défaite ne donne ni or, ni objets, ni expérience, et n'ouvre aucun butin")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null
	GameState.dernier_combat_gagne = false

	var ennemis: Array[FicheEntite] = [_un_ennemi("Troll", 40)]
	var survivants: Array[FicheEntite] = [_un_heros("Alys")]

	var bourse_avant: int = GameState.gold
	var xp_avant: int = survivants[0].xp_actuelle
	var rapport := FinDeCombat.terminer(ennemis, survivants, false)

	_egal(GameState.gold, bourse_avant, "La bourse n'a pas bougé")
	_egal(survivants[0].xp_actuelle, xp_avant, "Le héros n'a rien appris")
	_egal(rapport.or_total, 0, "Aucun or")
	_egal(rapport.montees.size(), 0, "Aucune montée de niveau")
	_egal(rapport.lignes.size(), 0, "Et rien à raconter")
	_verifier(not rapport.a_quelque_chose_a_dire(), "Un rapport vide le dit")
	# ⭐⭐⭐ LA DÉCISION DE L'AUTEUR (7 déc. 2026) : fuir ou perdre LAISSE LE BUTIN DU LIEU INTACT, pour qu'on
	# puisse revenir. Le drapeau ne doit donc PAS s'ouvrir sur une défaite.
	_verifier(not GameState.dernier_combat_gagne, "Le butin du lieu reste fermé après une défaite")

	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("Une défaite ne donne ni or, ni objets, ni expérience, et n'ouvre aucun butin")


func test_la_victoire_ouvre_le_butin_du_lieu() -> void:
	_debut("La victoire, elle, ouvre le butin du lieu")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null
	GameState.dernier_combat_gagne = false

	var rapport := FinDeCombat.terminer(
		[_un_ennemi("Gobelin", 10)], [_un_heros("Alys")], true
	)

	_verifier(GameState.dernier_combat_gagne, "Le drapeau est levé par la victoire")
	_verifier(rapport.victoire, "Et le rapport le dit")
	_verifier(rapport.a_quelque_chose_a_dire(), "Une victoire a toujours quelque chose à dire")

	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("La victoire, elle, ouvre le butin du lieu")


## ==============================================================================
## 4. OÙ RENVOIE UNE DÉFAITE
## ==============================================================================

func test_ou_renvoie_une_defaite() -> void:
	_debut("Une défaite renvoie d'où l'on vient quand c'est un essai de l'arène, en ville autrement")

	var retour_d_avant: String = GameState.scene_retour_combat

	# Un ESSAI DE L'ARÈNE se termine dans l'arène : on y relance une manche tout de suite.
	GameState.scene_retour_combat = GameConstants.DEBUG_COMBAT
	_egal(
		FinDeCombat.scene_de_retour_apres_defaite(), GameConstants.DEBUG_COMBAT,
		"Un combat d'arène renvoie à l'arène"
	)

	# Partout ailleurs — un donjon, ou une scène lancée directement, dont le champ part vide — c'est la ville.
	GameState.scene_retour_combat = ""
	_egal(
		FinDeCombat.scene_de_retour_apres_defaite(), GameConstants.TOWN_HUB,
		"Sans lieu de retour connu, on rentre en ville"
	)

	GameState.scene_retour_combat = retour_d_avant
	_fin("Une défaite renvoie d'où l'on vient quand c'est un essai de l'arène, en ville autrement")
