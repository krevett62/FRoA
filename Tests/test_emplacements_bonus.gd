extends Node

## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE D'INCANTATION (6 puis 7 janv. 2027) — la règle demandée par
## l'auteur :
##
##   « j'aimerai pouvoir avoir une option dans la classe qui influencerait le nombre de slots en fonction du modificateur
##   de stat (style 3ème édition) -> le nombre de slots bonus de niveau N étant égal à Mod/X (X vaut 4 en 3ème mais on
##   peut en faire un paramètre variable) … »
##
## ⭐⭐⭐⭐⭐ ET LE 7 JANVIER, IL A CORRIGÉ LA RÈGLE ET LA FORME : « il faut changer le type de variable (tu as mis un bool)
## car j'aimerais pouvoir personnaliser la formule (et d'ailleurs je me suis trompé pour la formule, normalement c'est
## pour la 3ème N = max(0, (4 + modif carac incantation - niveau slot) / 4) ».
##
## LA FORMULE VIT DONC DANS LA CLASSE, EN CLAIR (`DefinitionClasse.formule_des_emplacements_bonus`), et cette suite la
## LIT telle quelle : c'est son MÉCANISME qu'elle éprouve — la formule vide qui éteint la règle, les deux mots que la
## fiche fournit (`mod_incantation`, `niveau_slot`), le garde-fou du premier emplacement, le plancher à zéro, et le fait
## que le bonus se lit EN DIRECT (jamais rangé dans la table).
##
## ⚠️⚠️ ET LES TROIS VALEURS QUE L'AUTEUR A DONNÉES SONT, ELLES, AFFIRMÉES EN CLAIR (face 2) : « mod +1 : +1 slot de
## niveau 1 c'est tout » ; « mod +9 : +1 slot de niveau 6-9, +2 slots de niveaux 2-5, +3 slots de niveau 1 » ; et le +5
## de sa demande d'origine (« +2 slots de N1, et +1 slot de N2 à N5 »). Ce sont ses exemples, pas une donnée devinée.
##
## ⚠️⚠️ LA SUITE EMPRUNTE UNE CLASSE DU CATALOGUE ET LUI REND TOUT À LA FIN : elle écrit elle-même la table
## d'emplacements qu'elle mesure (une ligne de 3 partout, par exemple) et la formule qu'elle éprouve.

var echecs: Array[String] = []

var _classe: DefinitionClasse = null
var _sauvegarde: Dictionary = {}


## ==============================================================================
## OUTILS DE TEST (mêmes conventions que Tests/test_sorts_de_la_classe.gd)
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	_rendre()
	if echecs.is_empty():
		print("OK : ", titre)
		return
	for message in echecs:
		print("  ✗ ", message)
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Emprunte une classe du catalogue, la MET À NU (système d20, ni croissance, ni capacités, ni dons, ni liste de sorts)
## et retient tout ce que la suite touche — dont la table d'emplacements et la formule, que chaque face réécrit pour ce
## qu'elle veut mesurer.
func _emprunter(id_classe: GameConstants.Classes) -> DefinitionClasse:
	_classe = DefinitionsPersonnage.get_classe(id_classe)
	_sauvegarde = {
		"systeme": _classe.systeme,
		"edition": _classe.edition,
		"croissance": _classe.croissance,
		"capacites": _classe.capacites.duplicate(true),
		"choix_dons": _classe.choix_dons.duplicate(true),
		"choix_sorts": _classe.choix_sorts.duplicate(true),
		"connait_toute_sa_liste": _classe.connait_toute_sa_liste,
		"emplacements": (_classe.emplacements as Array).duplicate(true),
		"formule_des_emplacements_bonus": _classe.formule_des_emplacements_bonus,
		"caracteristique_incantation": _classe.caracteristique_incantation,
		"sous_classes": (_classe.sous_classes as Array).duplicate(),
	}
	_classe.systeme = GameConstants.SystemeRegles.D20
	_classe.croissance = null
	_classe.capacites = {}
	_classe.choix_dons = {}
	_classe.choix_sorts = {}
	_classe.connait_toute_sa_liste = false
	# ⚠️ AUCUNE VOIE, pour la même raison que dans la suite des sorts : une sous-classe peut ouvrir ses propres
	# emplacements, sa propre caractéristique et sa propre formule, et cette suite ne parle que de la règle de la classe.
	_classe.sous_classes = []
	return _classe


func _rendre() -> void:
	if _classe == null:
		return
	_classe.systeme = _sauvegarde["systeme"]
	_classe.edition = _sauvegarde["edition"]
	_classe.croissance = _sauvegarde["croissance"]
	_classe.capacites = _sauvegarde["capacites"]
	_classe.choix_dons = _sauvegarde["choix_dons"]
	_classe.choix_sorts = _sauvegarde["choix_sorts"]
	_classe.connait_toute_sa_liste = _sauvegarde["connait_toute_sa_liste"]
	_classe.emplacements.assign(_sauvegarde["emplacements"])
	_classe.formule_des_emplacements_bonus = _sauvegarde["formule_des_emplacements_bonus"]
	_classe.caracteristique_incantation = _sauvegarde["caracteristique_incantation"]
	_classe.sous_classes.assign(_sauvegarde["sous_classes"])
	_classe = null


## Un personnage de cette classe, avec la caractéristique d'incantation demandée — et c'est la CLASSE qui la déclare,
## comme dans le jeu.
func _perso(caracteristique: GameConstants.Abilities, valeur: int) -> FicheEntite:
	_classe.caracteristique_incantation = caracteristique
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = _classe.id
	perso.race = GameConstants.Races.HUMAIN
	perso.appliquer_race()
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	perso.set(nom_stat, valeur)
	perso.appliquer_definition_classe()
	return perso


## La valeur de caractéristique qui donne un modificateur demandé — cherchée AVEC LE LECTEUR DE LA FICHE, jamais recopiée :
## les éditions n'ont pas la même table de modificateurs, et c'est la fiche qui décide laquelle parle.
func _valeur_pour(modificateur_voulu: int) -> int:
	var sonde := FicheEntite.new()
	sonde.race = GameConstants.Races.HUMAIN
	sonde.appliquer_race()
	for valeur in range(3, 81):
		sonde.set("intelligence", valeur)
		if sonde.get_modificateur("intelligence") >= modificateur_voulu:
			return valeur
	return _classe.caracteristique_incantation as int


## LE MIROIR DE LA FORMULE DE L'AUTEUR, ÉCRIT ICI POUR ÊTRE COMPARÉ :
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
## Ce que les faces mesurent, c'est donc la LECTURE de la formule — ses deux mots, ses parenthèses, son `max` — et non une
## arithmétique que l'essai déciderait : les VALEURS que l'auteur a données sont, elles, affirmées en clair.
## ⚠️ La division est celle du moteur : ENTIÈRE et TRONQUÉE VERS ZÉRO (la convention `Fix()` du classeur, reproduite par
## `DiceUtils`) — c'est exactement ce que fait la division de deux entiers en GDScript, d'où ce miroir si court.
func _attendu(modificateur: int, niveau_du_sort: int) -> int:
	return maxi(0, (4 + modificateur - niveau_du_sort) / 4)


## ==============================================================================
## 1. LA FORMULE VIDE EST LA RÈGLE ÉTEINTE
## ==============================================================================

func test_la_formule_vide_ne_change_rien() -> void:
	var titre := "Sans formule, les emplacements sont EXACTEMENT ceux de la table de la classe"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	_egal(
		def_classe.formule_des_emplacements_bonus, "",
		"⚠️ Le défaut du champ est la CHAÎNE VIDE : c'est ce qui fait de cette règle une option, éteinte tant qu'on ne "
		+ "l'écrit pas (elle s'allume classe par classe, ou par voie)"
	)
	def_classe.emplacements = [3, 3, 3, 3, 3, 3, 3, 3, 3]
	def_classe.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE

	var perso := _perso(GameConstants.Abilities.INTELLIGENCE, 20)
	_egal(perso.get_modificateur("intelligence"), 5, "Le cobaye a bien +5 en Intelligence (le cas de l'auteur)")
	for niveau in range(1, 10):
		_egal(
			perso.get_bonus_d_emplacements(niveau), 0,
			"Règle éteinte : aucun bonus au niveau de sort %d" % niveau
		)
		_egal(
			perso.get_slots_max(niveau), 3,
			"…et le maximum est celui de la table (niveau de sort %d)" % niveau
		)

	_fin(titre)


## ==============================================================================
## 2. ⭐ SA FORMULE, ET SES TROIS EXEMPLES
## ==============================================================================

## SA formule, telle qu'il l'a écrite : `max(0, (4 + mod_incantation - niveau_slot) / 4)`. La table d'emplacements vaut 3
## partout pour que le garde-fou « déjà au moins un » ne puisse pas se mêler à la mesure de la formule.
func test_sa_formule_et_ses_exemples() -> void:
	var titre := "Sa formule : +1 donne 1 emplacement de N1, +5 en donne 2 de N1 et 1 de N2 à N5, +9 en donne 3/2/1"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.emplacements = [3, 3, 3, 3, 3, 3, 3, 3, 3]
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"

	# ⭐⭐⭐⭐⭐ LES TROIS EXEMPLES DE L'AUTEUR, EN CLAIR — ce sont les valeurs qu'il a données, et c'est la seule affirmation
	# de cette suite qui le cite plutôt que de mesurer un mécanisme.
	var exemples := [
		{ "mod": 1, "n1": 1, "n2_5": 0, "n6_9": 0 },
		{ "mod": 5, "n1": 2, "n2_5": 1, "n6_9": 0 },
		{ "mod": 9, "n1": 3, "n2_5": 2, "n6_9": 1 },
	]
	for exemple in exemples:
		var attendu: Dictionary = exemple
		var cobaye := _perso(GameConstants.Abilities.INTELLIGENCE, _valeur_pour(int(attendu["mod"])))
		var mod := cobaye.get_modificateur("intelligence")
		_egal(mod, int(attendu["mod"]), "Le cobaye a bien +%d" % int(attendu["mod"]))
		_egal(
			cobaye.get_bonus_d_emplacements(1), int(attendu["n1"]),
			"Mod +%d, niveau de sort 1 : %d emplacement(s) bonus (son exemple)" % [mod, int(attendu["n1"])]
		)
		for niveau in [2, 3, 4, 5]:
			_egal(
				cobaye.get_bonus_d_emplacements(niveau), int(attendu["n2_5"]),
				"Mod +%d, niveau de sort %d : %d (son exemple)" % [mod, niveau, int(attendu["n2_5"])]
			)
		for niveau in [6, 7, 8, 9]:
			_egal(
				cobaye.get_bonus_d_emplacements(niveau), int(attendu["n6_9"]),
				"Mod +%d, niveau de sort %d : %d (son exemple)" % [mod, niveau, int(attendu["n6_9"])]
			)
		# ⭐ ET LA MÊME CHOSE VUE DU MAXIMUM, qui est ce que le joueur lit et ce qui se dépense : la table PLUS le bonus.
		_egal(
			cobaye.get_slots_max(1), 3 + int(attendu["n1"]),
			"Le maximum du niveau 1 vaut la table (3) plus son bonus"
		)

	# ⭐⭐ ET LA FORMULE SUIT LE MODIFICATEUR, pas seulement ces trois-là : on la compare à son miroir pour toute une
	# plage, un modificateur par un. C'est là que la LECTURE de la formule se vérifie encore — ses parenthèses, son `max`,
	# la division tronquée vers zéro — sans qu'une seule valeur du catalogue n'entre dans l'essai.
	for valeur in [12, 14, 16, 18, 20, 22, 24, 26, 30, 36]:
		var cobaye := _perso(GameConstants.Abilities.INTELLIGENCE, valeur)
		var mod := cobaye.get_modificateur("intelligence")
		for niveau in range(1, 10):
			_egal(
				cobaye.get_bonus_d_emplacements(niveau), _attendu(mod, niveau),
				"Mod +%d, niveau de sort %d : la formule est respectée" % [mod, niveau]
			)

	_fin(titre)


## ==============================================================================
## 3. LE GARDE-FOU DU PREMIER EMPLACEMENT
## ==============================================================================

## « ces slots bonus requièrent que le personnage en ai déjà acquis au moins 1 du niveau équivalent » — la
## caractéristique ne donne jamais le PREMIER emplacement, elle en ajoute à ceux qu'on a.
func test_il_faut_deja_un_emplacement_de_ce_niveau() -> void:
	var titre := "Un niveau de sort qui n'a aucun emplacement n'en reçoit aucun en bonus, quel que soit le modificateur"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	# Une table TROUÉE : des emplacements en N1 et N3, rien en N2, et rien du tout après.
	def_classe.emplacements = [3, 0, 3, 0, 0, 0, 0, 0, 0]
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"

	var perso := _perso(GameConstants.Abilities.INTELLIGENCE, 30)
	var mod := perso.get_modificateur("intelligence")
	_verifier(mod > 5, "Le cobaye a un modificateur très haut (+%d)" % mod)
	_egal(perso.get_slots_max(1), 3 + _attendu(mod, 1), "Le niveau 1, qui a des emplacements, reçoit son bonus")
	_egal(perso.get_bonus_d_emplacements(2), 0, "Le niveau 2, qui n'en a AUCUN, ne reçoit rien")
	_egal(perso.get_slots_max(2), 0, "…et son maximum reste à zéro")
	_egal(perso.get_slots_max(3), 3 + _attendu(mod, 3), "Le niveau 3 en reçoit, lui")
	for niveau in [4, 5, 6, 7, 8, 9]:
		_egal(perso.get_slots_max(niveau), 0, "Le niveau %d, vide, reste vide" % niveau)

	_fin(titre)


## ==============================================================================
## 4. UN MODIFICATEUR NUL OU NÉGATIF N'EN DONNE AUCUN
## ==============================================================================

## « Mod négatif: pas d'éffet (en théorie on ne peut pas lancer de sorts en dessous...) »
func test_un_modificateur_nul_ou_negatif_ne_donne_rien() -> void:
	var titre := "Un modificateur nul ou négatif ne donne aucun emplacement bonus"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.emplacements = [3, 3, 3, 3, 3, 3, 3, 3, 3]
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"

	# ⚠️ LES VALEURS SONT CHERCHÉES, PAS RECOPIÉES : c'est la FICHE qui dit quel modificateur elles donnent, et la face
	# refuse de continuer si l'une d'elles n'est pas nulle ou négative (sans quoi elle ne prouverait rien).
	for valeur in [_valeur_pour(0), _valeur_pour(-1), _valeur_pour(-3)]:
		var perso := _perso(GameConstants.Abilities.INTELLIGENCE, valeur)
		var mod := perso.get_modificateur("intelligence")
		_verifier(mod <= 0, "Ce cobaye a bien un modificateur nul ou négatif (+%d, intelligence %d)" % [mod, valeur])
		for niveau in range(1, 10):
			_egal(
				perso.get_bonus_d_emplacements(niveau), 0,
				"Mod +%d au niveau de sort %d : aucun bonus" % [mod, niveau]
			)
			_egal(perso.get_slots_max(niveau), 3, "…et le maximum reste celui de la table")

	# ⭐⭐⭐ ET LE PLANCHER EST CELUI DE LA FICHE, PAS SEULEMENT CELUI DE LA FORMULE : une formule écrite SANS `max(0, …)`
	# qui rendrait un nombre négatif ne doit rien donner non plus — c'est le garde-fou de l'auteur (« Mod négatif : pas
	# d'effet »), et il protège donc aussi une formule personnalisée qui l'aurait oublié.
	def_classe.formule_des_emplacements_bonus = "mod_incantation - 4"
	var sans_plancher := _perso(GameConstants.Abilities.INTELLIGENCE, _valeur_pour(-2))
	_verifier(sans_plancher.get_modificateur("intelligence") < 0, "Le cobaye de cette mesure a un modificateur négatif")
	_egal(
		sans_plancher.get_bonus_d_emplacements(1), 0,
		"Une formule sans plancher qui rendrait un nombre négatif ne donne AUCUN emplacement (la fiche plafonne à zéro)"
	)
	# ⚠️ ET SANS CARACTÉRISTIQUE D'INCANTATION, la règle se tait : il n'y a aucun modificateur à lire. On la retire sur
	# la MÊME classe empruntée (une seconde emprunte prendrait la classe déjà modifiée pour un état d'origine).
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"
	var perso_temoin := _perso(GameConstants.Abilities.INTELLIGENCE, 20)
	_egal(perso_temoin.get_bonus_d_emplacements(1), 2, "Témoin : avec une caractéristique écrite, le bonus est là")
	def_classe.caracteristique_incantation = GameConstants.Abilities.NONE
	_egal(perso_temoin.get_bonus_d_emplacements(1), 0, "Sans caractéristique d'incantation, la règle se tait")

	_fin(titre)


## ==============================================================================
## 5. LA FORMULE EST PERSONNALISABLE (et ses trois mots ne se confondent pas)
## ==============================================================================

## ⭐⭐⭐⭐⭐ CE QUE L'AUTEUR A DEMANDÉ EN CHANGEANT LE BOOLÉEN EN FORMULE : « j'aimerais pouvoir personnaliser la formule ».
## Une autre arithmétique est donc écrite, et c'est ELLE qui doit sortir — pas une règle que le moteur aurait en dur.
func test_la_formule_est_personnalisable() -> void:
	var titre := "Une autre formule est lue telle quelle — et `niveau` reste le niveau du PERSONNAGE"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.emplacements = [3, 3, 3, 3, 3, 3, 3, 3, 3]

	var perso := _perso(GameConstants.Abilities.INTELLIGENCE, 20)
	var mod := perso.get_modificateur("intelligence")
	_egal(mod, 5, "Le cobaye a +5 (le cas de l'auteur)")

	# 1. LE DIVISEUR EST DANS LA FORMULE : « 2 » au lieu de « 4 » en double le rendement (6/2 = 3 au niveau 1).
	def_classe.formule_des_emplacements_bonus = "max(0, (2 + mod_incantation - niveau_slot) / 2)"
	_egal(perso.get_bonus_d_emplacements(1), 3, "Avec un diviseur de 2, +5 donne 3 emplacements au niveau 1")
	_egal(perso.get_bonus_d_emplacements(2), 2, "…et 2 au niveau 2")
	_egal(perso.get_bonus_d_emplacements(6), 0, "…et rien au niveau 6 (2 + 5 − 6 = 1, soit 0 après division)")

	# 2. UNE AUTRE LOI, QUI NE PARLE QUE DU MODIFICATEUR : « mod_incantation - niveau_slot ».
	def_classe.formule_des_emplacements_bonus = "max(0, mod_incantation - niveau_slot)"
	_egal(perso.get_bonus_d_emplacements(1), 4, "Sans diviseur, +5 donne 4 emplacements au niveau 1")
	_egal(perso.get_bonus_d_emplacements(5), 0, "…et rien au niveau 5")

	# 3. ⚠️⚠️ `niveau` RESTE LE NIVEAU DU PERSONNAGE, et c'est ce qui le distingue de `niveau_slot` : une formule écrite
	# « niveau » donne l'âge du héros, pas le numéro de la ligne d'emplacements. Les deux mots cohabitent donc sans se
	# mordre (c'est la règle des mots entiers de `Formules` : « _ » y est une lettre).
	def_classe.formule_des_emplacements_bonus = "niveau"
	_egal(perso.get_bonus_d_emplacements(1), 1, "Écrit `niveau` : au niveau 1 du personnage, le bonus vaut 1")
	while perso.level < 4:
		perso.augmenter_niveau()
	_egal(perso.level, 4, "Le personnage est monté au niveau 4 (les autres choix de sa classe n'y changent rien)")
	_egal(perso.get_bonus_d_emplacements(1), 4, "…et le même mot vaut maintenant 4, quel que soit le niveau de sort")

	_fin(titre)


## ==============================================================================
## 6. LE BONUS SUIT LA CARACTÉRISTIQUE, EN DIRECT
## ==============================================================================

## « ça fonctionne un peu comme le bonus de constitution à ajouter en temps réel si le modificateur bouge » : le bonus
## n'est JAMAIS rangé dans la table, il se lit sur la caractéristique du moment — donc un point gagné le fait bouger
## tout seul, et un objet qui la baisse le reprend.
func test_le_bonus_suit_la_caracteristique_en_direct() -> void:
	var titre := "Le bonus suit la caractéristique : il bouge sans qu'aucune montée de niveau ait lieu"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.emplacements = [3, 3, 3, 3, 3, 3, 3, 3, 3]
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"

	var perso := _perso(GameConstants.Abilities.INTELLIGENCE, 20)
	_egal(perso.get_slots_max(1), 5, "À +5 : la table (3) plus deux emplacements bonus")
	# ⚠️ ON ÉCRIT LA CARACTÉRISTIQUE DE BASE, comme le ferait un point de montée — la table, elle, n'est pas touchée.
	var table_avant := perso.spell_slots_max.duplicate()
	perso.intelligence = 14
	_egal(perso.get_slots_max(1), 3 + _attendu(perso.get_modificateur("intelligence"), 1), "La caractéristique baisse : le maximum suit")
	perso.intelligence = 22
	_egal(perso.get_slots_max(1), 3 + _attendu(perso.get_modificateur("intelligence"), 1), "Elle monte : le maximum suit encore")
	_egal(perso.spell_slots_max, table_avant, "…et la TABLE, elle, n'a pas bougé d'un pouce")
	_egal(perso.spell_slots_max[0], 3, "Elle vaut toujours ce que la classe a écrit")

	_fin(titre)


## ==============================================================================
## 7. ⭐ LES EMPLACEMENTS BONUS ARRIVENT PLEINS
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA MÊME RÈGLE QUE CELLE DES EMPLACEMENTS DE LA TABLE : « les nouveaux arrivent pleins ». Un personnage qui
## reçoit ses emplacements bonus à la naissance — ou dont un palier ouvre le PREMIER emplacement d'un niveau de sort —
## doit pouvoir s'en servir TOUT DE SUITE, sans attendre un repos : c'est le geste de `_rattraper_les_emplacements_bonus`.
func test_les_emplacements_bonus_arrivent_pleins() -> void:
	var titre := "Les emplacements bonus arrivent pleins, à la naissance comme à la montée qui les ouvre"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	# ⚠️ LE NIVEAU 3 DE SORTS N'ARRIVE QU'AU NIVEAU 3 DU PERSONNAGE : c'est ce palier qui ouvre son PREMIER
	# emplacement, donc son bonus. La table est écrite pour que ce soit le seul mouvement de la face.
	def_classe.emplacements = ["3", "0", "max(0, niveau-2)", "0", "0", "0", "0", "0", "0"]
	def_classe.formule_des_emplacements_bonus = "max(0, (4 + mod_incantation - niveau_slot) / 4)"

	var perso := _perso(GameConstants.Abilities.INTELLIGENCE, 20)
	var bonus_n1: int = perso.get_bonus_d_emplacements(1)
	_verifier(bonus_n1 > 0, "Le niveau 1 de sorts a un bonus (%d) : la face le mesure" % bonus_n1)
	# À LA NAISSANCE, les emplacements bonus sont DÉJÀ là, et remplis : `get_slots_libres` ne rend jamais plus que le
	# maximum, mais il doit l'atteindre.
	_egal(
		perso.get_slots_libres(1), perso.get_slots_max(1),
		"À la naissance, ses emplacements bonus sont PLEINS (libres %d sur %d)" % [
			perso.get_slots_libres(1), perso.get_slots_max(1)
		]
	)

	# ⭐ ET LE PALIER QUI OUVRE LE PREMIER EMPLACEMENT D'UN NIVEAU OUVRE AUSSI SON BONUS, REMPLI.
	_egal(perso.get_bonus_d_emplacements(3), 0, "Le niveau 3 de sorts n'a encore rien : la table est vide")
	_egal(perso.get_slots_libres(3), 0, "…et il n'a aucun emplacement à dépenser")
	while perso.level < 3:
		perso.augmenter_niveau()
	_egal(perso.level, 3, "Le personnage monte au niveau du palier")
	var bonus_n3: int = perso.get_bonus_d_emplacements(3)
	_verifier(bonus_n3 > 0, "Ce palier ouvre son PREMIER emplacement de niveau 3, donc son bonus (%d)" % bonus_n3)
	_egal(
		perso.get_slots_libres(3), perso.get_slots_max(3),
		"…et il est PLEIN tout de suite, sans repos (libres %d sur %d)" % [
			perso.get_slots_libres(3), perso.get_slots_max(3)
		]
	)
	_egal(
		perso.spell_slots_max[2], 1,
		"⚠️ La TABLE, elle, ne porte que l'emplacement de la classe : le bonus n'y est jamais rangé"
	)

	_fin(titre)
