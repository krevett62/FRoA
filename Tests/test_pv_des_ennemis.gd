extends Node

## ⭐⭐⭐ LES PV TIRÉS DE CEUX QUI ENTRENT EN SCÈNE (demande de l'auteur, 25 déc. 2026 : « je voudrais
## implémenter les pv tirés au lancement de chaque rencontre ... uniquement sur une option activée ou non. Et
## si aucune valeur de hd, repli sur la valeur de pv écrite », puis « les créatures invoquées alliées comme
## ennemis devraient avoir le même traitement à partir du moment où l'option est activée »).
##
## ⚠️⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI, ET AUCUN PV N'EST ATTENDU EN CHIFFRES : les créatures sont cherchées
## dans le bestiaire PAR LEUR PROPRIÉTÉ — une fiche QUI ÉCRIT des dés de vie, une fiche QUI N'EN ÉCRIT AUCUN —,
## et ce qu'on éprouve est le MÉCANISME :
##   • le réglage ÉTEINT laisse les bandes telles quelles ;
##   • le réglage ALLUMÉ fait tomber les PV DANS la plage des dés, et deux bandes ne se ressemblent plus ;
##   • une fiche SANS dés de vie garde ses PV écrits — le repli, celui qui rend la règle valable pour le d100 ;
##   • et la règle vaut pour TOUT CE QUI ENTRE EN SCÈNE : une bande, un RENFORT, un ALLIÉ INVOQUÉ (la porte
##     `instance_de`, celle des invocations des deux camps) et la nouvelle forme d'une métamorphose ;
##   • sans jamais toucher la fiche du catalogue.

## Les deux bestiaires de l'essai : l'un écrit ses dés de vie (le d20), l'autre jamais (le d100, dont le repli
## est justement la raison d'être). ⚠️ Aucun fichier n'y est nommé : on cherche une fiche par sa PROPRIÉTÉ.
const BESTIAIRE_AVEC_DES := "res://Resources/Monsters/d20_edited"
const BESTIAIRE_SANS_DES := "res://Resources/Monsters/d100_ps4"

const FICHIER_DES_OPTIONS := "user://sauvegardes_test/options_test.cfg"

var echecs: Array[String] = []
var _options_du_joueur: String = ""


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


## ⚠️⚠️ LE RÉGLAGE S'ÉCRIT DANS LE FICHIER DU TEST, JAMAIS DANS CELUI DU JOUEUR — et il y arrive par le
## SETTER du jeu, comme l'écran d'options le fait : ce qu'on éprouve est le chemin réel, pas un raccourci.
func _isoler_les_options() -> void:
	_options_du_joueur = Options.chemin
	Options.chemin = FICHIER_DES_OPTIONS
	# On part d'un fichier ABSENT : chaque essai mesure ainsi le DÉFAUT du jeu, jamais le réglage qu'un essai
	# précédent a laissé derrière lui.
	DirAccess.remove_absolute(Options.chemin)


func _rendre_les_options() -> void:
	DirAccess.remove_absolute(Options.chemin)
	Options.chemin = _options_du_joueur


## Une fiche du bestiaire trouvée PAR SA PROPRIÉTÉ : elle écrit des dés de vie, ou elle n'en écrit aucun.
## ⚠️ `avec_des` demande en plus que ces dés puissent donner PLUS D'UN total (une fiche à « 3d1 » n'aurait
## qu'une seule valeur possible, et ne pourrait donc rien prouver d'un tirage).
func _une_fiche(avec_des: bool, dossier: String) -> FicheEntite:
	var ouvreur := DirAccess.open(dossier)
	if ouvreur == null:
		return null
	var noms := ouvreur.get_files()
	noms.sort()
	for nom in noms:
		if not nom.ends_with(".tres"):
			continue
		var fiche := load("%s/%s" % [dossier, nom]) as FicheEntite
		if fiche == null:
			continue
		var des := DiceUtils.get_nombre_de_des(fiche.hd)
		if avec_des and des > 0 and DiceUtils.get_value(fiche.hd, true) > des:
			return fiche
		if not avec_des and des == 0:
			return fiche
	return null


## Une bande de N membres d'un même modèle : c'est la porte du jeu (voir GroupeEnnemis._init), celle que les
## trois façons de monter une rencontre empruntent.
func _une_bande(modele: FicheEntite, quantite: int) -> GroupeEnnemis:
	return GroupeEnnemis.new(0, modele, quantite, GameConstants.Distance.CLOSE)


## ==============================================================================
## LE RÉGLAGE DÉCIDE
## ==============================================================================

func test_le_reglage_eteint_laisse_les_bandes_telles_quelles() -> void:
	_debut("Réglage éteint : une bande garde les PV de sa fiche")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(false)

	var modele := _une_fiche(true, BESTIAIRE_AVEC_DES)
	_verifier(modele != null, "Le bestiaire du d20 a une créature qui écrit ses dés de vie")
	if modele != null:
		var bande := _une_bande(modele, 4)
		_egal(bande.membres.size(), 4, "La bande a quatre membres")
		for membre in bande.membres:
			_egal(membre.pv_max, modele.pv_max, "Un membre garde les PV de sa fiche")
			_egal(membre.pv_actuels, membre.pv_max, "…et il entre au plein")

	_rendre_les_options()
	_fin("Réglage éteint : une bande garde les PV de sa fiche")


func test_aucun_fichier_d_options_vaut_le_defaut_du_jeu() -> void:
	_debut("Sans fichier d'options, c'est la constante du jeu qui répond")
	_isoler_les_options()

	_egal(Options.get_pv_des_ennemis_tires(), GameConstants.PV_DES_ENNEMIS_TIRES,
		"Le réglage suit la constante tant que le joueur n'a rien choisi")

	_rendre_les_options()
	_fin("Sans fichier d'options, c'est la constante du jeu qui répond")


## ==============================================================================
## LE TIRAGE — DANS LA PLAGE DES DÉS, ET PAS TOUJOURS LE MÊME
## ==============================================================================

func test_allume_les_pv_tombent_dans_la_plage_des_des_de_vie() -> void:
	_debut("Réglage allumé : les PV tombent dans la plage des dés de vie")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(true)

	var modele := _une_fiche(true, BESTIAIRE_AVEC_DES)
	_verifier(modele != null, "Le bestiaire du d20 a une créature qui écrit ses dés de vie")
	if modele != null:
		var pv_de_la_fiche: int = modele.pv_max
		# Le PLUS GRAND total possible de ces dés, sans en lancer un seul : c'est le plafond du tirage.
		var plafond := DiceUtils.get_value(modele.hd, true)
		var bande := _une_bande(modele, 12)
		for membre in bande.membres:
			_verifier(membre.pv_max >= 1 and membre.pv_max <= plafond,
				"Les PV tirés tiennent dans les dés de vie de la fiche (%d, entre 1 et %d)" % [membre.pv_max, plafond])
			_egal(membre.pv_actuels, membre.pv_max, "…et l'ennemi entre au plein de ce qu'il a tiré")
		_egal(modele.pv_max, pv_de_la_fiche,
			"⚠️ La fiche du CATALOGUE n'a pas bougé : seule l'instance d'une rencontre tire ses PV")

	_rendre_les_options()
	_fin("Réglage allumé : les PV tombent dans la plage des dés de vie")


## ⚠️⚠️ C'EST L'ESSAI QUI PROUVE LE TIRAGE, et il ne parie sur aucun chiffre : il demande seulement que
## quarante membres d'une même bande ne soient pas TOUS identiques — ce qu'une moyenne figée donnerait, et ce
## qu'un jet ne donne pratiquement jamais (mesure de mécanisme, pas de valeur).
func test_deux_bandes_ne_se_ressemblent_pas() -> void:
	_debut("Deux bandes de la même créature ne se ressemblent pas")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(true)

	var modele := _une_fiche(true, BESTIAIRE_AVEC_DES)
	_verifier(modele != null, "Le bestiaire du d20 a une créature qui écrit ses dés de vie")
	if modele != null:
		var vus := {}
		for membre in _une_bande(modele, 40).membres:
			vus[membre.pv_max] = true
		_verifier(vus.size() > 1, "Les PV des quarante membres ne sont pas tous les mêmes (%d valeurs)" % vus.size())

	_rendre_les_options()
	_fin("Deux bandes de la même créature ne se ressemblent pas")


## ==============================================================================
## LE REPLI, LES ENNEMIS SEULEMENT, ET LE DÉBUT DE LA RENCONTRE
## ==============================================================================

func test_une_fiche_sans_des_de_vie_garde_ses_pv() -> void:
	_debut("Sans dés de vie écrits, la fiche fait foi (le repli du d100)")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(true)

	var modele := _une_fiche(false, BESTIAIRE_SANS_DES)
	_verifier(modele != null, "Le bestiaire du d100 a une créature SANS dés de vie écrits")
	if modele != null:
		_egal(DiceUtils.get_nombre_de_des(modele.hd), 0, "…et c'est bien ce que porte sa fiche")
		for membre in _une_bande(modele, 4).membres:
			_egal(membre.pv_max, modele.pv_max, "Un membre garde les PV écrits de sa fiche")
			_egal(membre.pv_actuels, membre.pv_max, "…et il entre au plein")

	_rendre_les_options()
	_fin("Sans dés de vie écrits, la fiche fait foi (le repli du d100)")


## ⭐⭐ UN RENFORT ET UNE MÉTAMORPHOSE ENTRENT PAR LA MÊME PORTE QU'UNE BANDE (`GroupeEnnemis.accueillir` et
## `remplacer`, qui passent tous deux par `instance_de`) : ils tirent donc leurs PV, eux aussi (demande de
## l'auteur). ⚠️ On ne PARIE pas qu'un tirage tombe ailleurs que sur la fiche — on demande la VARIÉTÉ, comme
## pour une bande : c'est elle qui prouve le jet.
func test_un_renfort_et_une_metamorphose_tirent_aussi() -> void:
	_debut("Un renfort et une métamorphose tirent leurs PV, eux aussi")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(true)

	var modele := _une_fiche(true, BESTIAIRE_AVEC_DES)
	_verifier(modele != null, "Le bestiaire du d20 a une créature qui écrit ses dés de vie")
	if modele != null:
		var plafond := DiceUtils.get_value(modele.hd, true)
		var bande := _une_bande(modele, 2)

		var vus := {}
		for i in range(30):
			var renfort := bande.accueillir(modele)
			if renfort == null:
				continue
			_verifier(renfort.pv_max >= 1 and renfort.pv_max <= plafond,
				"Un renfort tire dans la plage de ses dés (%d, entre 1 et %d)" % [renfort.pv_max, plafond])
			_egal(renfort.pv_actuels, renfort.pv_max, "…et il entre au plein de ce qu'il a tiré")
			vus[renfort.pv_max] = true
		_verifier(vus.size() > 1, "Les trente renforts n'ont pas tous les mêmes PV (%d valeurs)" % vus.size())

		# LA MÉTAMORPHOSE : la nouvelle forme prend la place de l'ancienne, et entre par la même porte.
		var nouvelle_forme := bande.remplacer(0, modele)
		_verifier(nouvelle_forme != null, "La bande remplace un membre par une nouvelle forme")
		if nouvelle_forme != null:
			_verifier(nouvelle_forme.pv_max >= 1 and nouvelle_forme.pv_max <= plafond,
				"La nouvelle forme tire ses PV dans la plage de ses dés (%d)" % nouvelle_forme.pv_max)
			_egal(nouvelle_forme.pv_actuels, nouvelle_forme.pv_max, "…et elle entre au plein")

		# L'emplacement d'ALLIÉ de la troupe naît vide et sans modèle : il ne fabrique personne.
		var allies := GroupeEnnemis.new(-1, null, 0, GameConstants.Distance.CLOSE)
		_verifier(allies.membres.is_empty(), "L'emplacement d'allié, qui naît vide, ne fabrique personne")

	_rendre_les_options()
	_fin("Un renfort et une métamorphose tirent leurs PV, eux aussi")


## ⭐⭐ L'ALLIÉ INVOQUÉ PAR LA TROUPE PASSE PAR `GroupeEnnemis.instance_de` — la porte statique, celle qui ne
## connaît aucune bande (voir `CombatTactical._faire_naitre_d_une_invocation`, qui l'appelle pour un allié comme
## `accueillir` le fait pour un monstre). L'auteur a demandé le même traitement des DEUX côtés : on l'éprouve
## donc ici sur cette porte-là.
func test_un_allie_invoque_tire_aussi() -> void:
	_debut("Un allié invoqué hors bande tire ses PV, lui aussi")
	_isoler_les_options()
	Options.set_pv_des_ennemis_tires(true)

	var modele := _une_fiche(true, BESTIAIRE_AVEC_DES)
	_verifier(modele != null, "Le bestiaire du d20 a une créature qui écrit ses dés de vie")
	if modele != null:
		var pv_de_la_fiche: int = modele.pv_max
		var plafond := DiceUtils.get_value(modele.hd, true)
		var vus := {}
		for i in range(30):
			var allie := GroupeEnnemis.instance_de(modele)
			if allie == null:
				continue
			_verifier(allie.pv_max >= 1 and allie.pv_max <= plafond,
				"Un allié invoqué tire dans la plage de ses dés (%d, entre 1 et %d)" % [allie.pv_max, plafond])
			_egal(allie.pv_actuels, allie.pv_max, "…et il entre au plein de ce qu'il a tiré")
			vus[allie.pv_max] = true
		_verifier(vus.size() > 1, "Les trente alliés n'ont pas tous les mêmes PV (%d valeurs)" % vus.size())
		_egal(modele.pv_max, pv_de_la_fiche,
			"⚠️ La fiche du CATALOGUE n'a pas bougé : seule l'instance invoquée tire ses PV")

	_rendre_les_options()
	_fin("Un allié invoqué hors bande tire ses PV, lui aussi")
