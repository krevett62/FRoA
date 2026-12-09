extends Node

## LES POINTS D'INTÉRÊT — le troisième type de lieu d'une région (valeur d'énuméré `SITE`).
##
## Demande de l'auteur, 7 déc. 2026 : « j'aimerais bien sur les cartes de région ajouter un nouveau type de
## site […] on le représenterait juste par une icône sur la map et je cherche tes idées pour les fonctions
## qu'on peut leur attribuer ». Nom retenu pour l'affichage : POINT D'INTÉRÊT.
##
## ⚠️ CE QU'ON VÉRIFIE ICI, et rien de plus : que le TYPE existe et se nomme, que l'ICÔNE suit le type, que
## la CARTE propose le verbe du lieu et ferme celui qui est épuisé, qu'une QUESTION précède le geste, que
## l'USAGE vit dans la PARTIE et non dans la fiche, que le GESTE passe bien par les effets des placeables, et
## qu'un lieu qui RÉCOLTE verse vraiment ce qu'il donne.
## ⭐⭐ ET LA RÈGLE DE CONSOMMATION, celle que l'auteur a tranchée : « consommer à la résolution (une tombe
## qu'on ne fouille pas de suite par peur du combat, puis sur laquelle on revient) ».
## La mécanique des effets elle-même est déjà gardée par `test_cases_donjon` : on ne la refait pas ici.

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


## Un GameState neutre : ces tests touchent à l'état de partie, ils n'ont rien à écrire chez le joueur.
## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE, comme partout dans ce dossier : les sauvegardes, le fichier d'OPTIONS
## (le mode manuel s'y lit) et le dossier des RÉGIONS.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test points d'intérêt"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## Un lieu d'essai : ces tests ne dépendent d'AUCUNE fiche du projet, seulement du TYPE et des ses champs.
func _site(id: String, type: int) -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = id
	site.type = type
	return site


## Une équipe jouable : une carte ne propose rien sans personne à jouer.
func _equipe() -> PartyData:
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	return equipe


## La carte, ajoutée à l'arbre : c'est un écran, on l'interroge par ses nœuds et ses fonctions.
func _carte() -> Node:
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	return carte


func _bouton_entrer(carte: Node) -> Button:
	return carte.find_child("BtnEntrer", true, false) as Button


## ==============================================================================
## 1. LE TYPE, ET SON NOM
## ==============================================================================

func test_le_point_d_interet_est_le_troisieme_type() -> void:
	_debut("Le type SITE s'appelle « Point d'intérêt »")
	_isoler_sauvegardes()

	var lieu := _site("un_lieu_d_essai", GameConstants.TYPE_SITE.SITE)
	_verifier(lieu.est_un_point_d_interet(), "Le type SITE est bien un point d'intérêt")
	_verifier(not lieu.est_une_ville(), "…et ce n'est pas une ville")
	_verifier(not lieu.est_un_donjon(), "…ni un donjon")
	_egal(lieu.get_type_texte(), "Point d'intérêt", "Le mot affiché est celui demandé par l'auteur")

	# ⚠️ LA PRÉMISSE : les deux autres types disent toujours ce qu'ils disaient. Sans cela, ce test
	# passerait même si `get_type_texte` s'était mis à répondre la même chose à tout le monde.
	_egal(_site("v", GameConstants.TYPE_SITE.TOWN).get_type_texte(), "Ville", "Une ville reste une ville")
	_egal(_site("d", GameConstants.TYPE_SITE.DONJON).get_type_texte(), "Donjon", "Un donjon reste un donjon")

	_rendre_les_sauvegardes()
	_fin("Le type SITE s'appelle « Point d'intérêt »")


## ==============================================================================
## 2. L'ICÔNE DE LA CARTE
## ==============================================================================

func test_l_icone_vient_du_type() -> void:
	_debut("Chaque type a son icône, et une fiche peut imposer la sienne")
	_isoler_sauvegardes()

	# ⚠️ LA PRÉMISSE : les trois images existent VRAIMENT (c'est tout l'intérêt du repli par type).
	for valeur in ["town", "donjon", "site"]:
		var chemin := "%s%s.png" % [GameConstants.DOSSIER_ICONES_CARTE, valeur]
		_verifier(
			ResourceLoader.exists(chemin),
			"L'icône du type existe : %s" % chemin
		)

	var ville := _site("v", GameConstants.TYPE_SITE.TOWN)
	var donjon := _site("d", GameConstants.TYPE_SITE.DONJON)
	var lieu := _site("s", GameConstants.TYPE_SITE.SITE)
	_verifier(ville.get_icone_carte() != null, "Une ville a son icône sans rien assigner")
	_verifier(donjon.get_icone_carte() != null, "Un donjon aussi")
	_verifier(lieu.get_icone_carte() != null, "Un point d'intérêt aussi")
	_verifier(
		ville.get_icone_carte() != lieu.get_icone_carte(),
		"…et ce ne sont pas les mêmes : les trois types se distinguent sur la carte"
	)

	# Et une fiche qui déclare la SIENNE l'emporte — c'est le cas d'un lieu remarquable.
	var icone_a_moi: Texture2D = load("%stown.png" % GameConstants.DOSSIER_ICONES_CARTE)
	lieu.icone = icone_a_moi
	_egal(lieu.get_icone_carte(), icone_a_moi, "L'icône déclarée par la fiche passe avant celle du type")

	_rendre_les_sauvegardes()
	_fin("Chaque type a son icône, et une fiche peut imposer la sienne")


## ==============================================================================
## 3. L'USAGE UNIQUE ET LE DÉLAI
## ==============================================================================

func test_un_lieu_unique_ne_sert_qu_une_fois() -> void:
	_debut("Un point d'intérêt à usage unique ne sert qu'une fois")
	_isoler_sauvegardes()

	var idole := _site("idole_unique", GameConstants.TYPE_SITE.SITE)
	idole.usage_unique = true
	_verifier(PointInteret.est_disponible(idole), "Jamais touché : on peut y aller")
	_egal(PointInteret.get_texte_indisponible(idole), "", "…et il n'y a rien à dire au survol")

	PointInteret.marquer_usage(idole)
	_verifier(not PointInteret.est_disponible(idole), "Une fois touché, c'est fini pour de bon")
	_verifier(
		PointInteret.get_texte_indisponible(idole).contains("déjà"),
		"…et le survol le dit : « %s »" % PointInteret.get_texte_indisponible(idole)
	)
	_egal(
		PointInteret.get_texte_attente(idole), "",
		"Un usage unique n'a AUCUN délai à annoncer : c'est terminé, pas « à attendre »"
	)

	# ⚠️⚠️ ET C'EST UN ÉTAT DE PARTIE, PAS DE FICHE : la fiche est une donnée, elle ne retient rien —
	# l'heure vit dans `GameState.usages_sites`, et c'est elle qui part avec la sauvegarde.
	_verifier(GameState.usages_sites.has("idole_unique"), "L'usage est inscrit dans la PARTIE")
	_verifier(idole.usage_unique, "…et la fiche, elle, n'a pas été touchée")

	# Une partie NEUVE ne se souvient donc de rien : c'est ce que garantit le vidage au départ.
	GameState.reinitialiser_partie()
	_verifier(not GameState.usages_sites.has("idole_unique"), "Une partie neuve ne se souvient de rien")

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à usage unique ne sert qu'une fois")


func test_les_delais_se_comptent_en_minutes_de_jeu() -> void:
	_debut("Un point d'intérêt à délai repousse, en minutes de jeu")
	_isoler_sauvegardes()

	# Une horloge RÉELLE : sans elle, toutes les heures valent 0 et le test ne mesurerait rien.
	GameState.temps = TempsJeu.new(1, 12.0)

	var herbes := _site("herbes_rares", GameConstants.TYPE_SITE.SITE)
	herbes.usage_delai_minutes = 180.0
	PointInteret.marquer_usage(herbes)
	_verifier(not PointInteret.est_disponible(herbes), "On vient de le cueillir : il n'y a plus rien")
	_egal(PointInteret.get_texte_attente(herbes), "3 h 00", "…et il faut attendre trois heures")

	# ⭐ LA MÊME HORLOGUE QUE LES AUTELS : l'heure du dernier usage, en minutes de jeu. On remonte donc le
	# temps en écrivant cette heure — c'est exactement ce que fait la partie quand on joue plus longtemps.
	var midi := GameState.get_minutes_de_jeu()
	GameState.usages_sites[herbes.id] = midi - 100.0
	_verifier(not PointInteret.est_disponible(herbes), "Il faut le délai ENTIER, pas presque")
	_egal(PointInteret.get_texte_attente(herbes), "1 h 20", "…et le survol dit ce qu'il reste vraiment")

	GameState.usages_sites[herbes.id] = midi - 200.0
	_verifier(PointInteret.est_disponible(herbes), "Passé le délai, on peut y revenir")
	_egal(PointInteret.get_texte_attente(herbes), "", "…et il n'y a plus rien à annoncer")

	# Le temps, écrit comme on le dirait (les jours d'abord, puis les heures, puis les minutes).
	_egal(PointInteret.get_texte_de_minutes(0.0), "", "Aucune attente ne se dit pas")
	_egal(PointInteret.get_texte_de_minutes(25.0), "25 min", "Vingt-cinq minutes")
	_egal(PointInteret.get_texte_de_minutes(200.0), "3 h 20", "Trois heures vingt")
	_egal(PointInteret.get_texte_de_minutes(2.0 * 24 * 60), "2 j", "Deux jours")
	_egal(PointInteret.get_texte_de_minutes(2.0 * 24 * 60 + 4 * 60), "2 j 4 h", "Deux jours et quatre heures")

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à délai repousse, en minutes de jeu")


## ==============================================================================
## 4. L'ÉCRAN D'UN POINT D'INTÉRÊT
## ==============================================================================

func test_un_point_d_interet_a_ecran_renvoie_son_ecran() -> void:
	_debut("Un point d'intérêt qui déclare un écran l'ouvre, sans installer l'équipe dedans")
	_isoler_sauvegardes()

	var equipe := _equipe()
	var relais := _site("relais_d_essai", GameConstants.TYPE_SITE.SITE)
	relais.ecran = GameConstants.INN_HUB

	_egal(
		GameState.teleporter_equipe(equipe, relais), GameConstants.INN_HUB,
		"Un point d'intérêt à écran rend son écran"
	)
	_egal(equipe.site_id, "relais_d_essai", "L'équipe est notée au relais où elle s'est arrêtée")
	_verifier(equipe.sur_la_carte, "…mais elle n'est pas DEDANS : elle reste SUR LA CARTE")
	_egal(
		GameState.scene_pour_equipe(equipe), GameConstants.WORLDMAP,
		"…donc elle se reprend sur la carte, et non dans l'écran qu'elle a visité"
	)

	# ⚠️ LA CONTRE-ÉPREUVE : un point d'intérêt SANS écran rend la carte — il n'y a rien à ouvrir.
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	_egal(
		GameState.teleporter_equipe(equipe, source), GameConstants.WORLDMAP,
		"Un point d'intérêt sans écran laisse sur la carte"
	)

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt qui déclare un écran l'ouvre, sans installer l'équipe dedans")


## ==============================================================================
## 5. LA CARTE : LE VERBE, LA QUESTION, L'ÉPUISEMENT
## ==============================================================================

func test_la_carte_propose_le_verbe_et_ferme_le_lieu_epuise() -> void:
	_debut("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")
	_isoler_sauvegardes()

	_equipe()
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	# ⚠️⚠️ L'ORDRE COMPTE : la carte, en s'ouvrant, reçoit d'où vient l'équipe et retombe sinon sur le LIEU DE
	# DÉPART de la région (c'est ainsi qu'on se retrouve devant Cendregarde sans l'avoir demandé). On pose
	# donc l'état APRÈS l'ouverture, puis on rafraîchit — exactement ce que fait une arrivée.
	var carte := _carte()
	GameState.site_actuel = source
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	# ⚠️ LA PRÉMISSE : sans bouton, il n'y a rien à mesurer.
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")
		return

	_egal(bouton.text, "Explorer", "Sans verbe, le bouton dit « Explorer » — et non « Entrer dans … »")
	_verifier(not bouton.disabled, "Un lieu jamais visité reste ouvert")

	source.verbe = "Puiser"
	carte.call("_rafraichir_les_commandes")
	_egal(bouton.text, "Puiser", "Le verbe de la fiche devient le libellé du bouton")

	# ⭐⭐ ET UNE FOIS ÉPUISÉ : le bouton se FERME, mais reste LÀ — le lieu n'est pas effacé, il est terminé,
	# et c'est la carte qui porte l'information (le survol dit pourquoi).
	source.usage_unique = true
	PointInteret.marquer_usage(source)
	carte.call("_rafraichir_les_commandes")
	_verifier(bouton.disabled, "Un lieu unique déjà consommé ferme son bouton")
	_verifier(
		bouton.tooltip_text.contains("déjà"),
		"…et le survol dit pourquoi : « %s »" % bouton.tooltip_text
	)

	# ⚠️ LA CONTRE-ÉPREUVE : un lieu qui REPOUSSE n'est pas fermé éternellement (il l'est sur le moment).
	var herbes := _site("herbes", GameConstants.TYPE_SITE.SITE)
	herbes.usage_delai_minutes = 60.0
	GameState.site_actuel = herbes
	carte.call("_rafraichir_les_commandes")
	_verifier(not bouton.disabled, "Un lieu qui repousse reste ouvert tant qu'on n'y a pas touché")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")


func test_la_carte_pose_la_question_avant_de_consommer() -> void:
	_debut("La question d'un point d'intérêt précède le geste : on peut renoncer")
	_isoler_sauvegardes()

	_equipe()
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	source.verbe = "Puiser"
	source.texte_action = "L'eau est glacée. Y puiser ?"
	# ⚠️ L'état APRÈS l'ouverture de la carte (voir le test précédent) : sinon la carte replace l'équipe au
	# lieu de départ de la région, et le bouton n'est plus celui de notre lieu.
	var carte := _carte()
	GameState.site_actuel = source
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("La question d'un point d'intérêt précède le geste : on peut renoncer")
		return

	bouton.pressed.emit()

	var dialogue: ConfirmationDialog = carte.get_node_or_null("DialoguePointInteret")
	_verifier(dialogue != null, "La question est posée dans un dialogue")
	if dialogue != null:
		_egal(dialogue.dialog_text, source.texte_action, "…avec le texte de la fiche")
		_egal(
			carte.get("_point_en_question"), source,
			"…et la carte retient sur QUOI elle a posé la question"
		)
	# ⭐⭐ RIEN N'EST ENCORE CONSOMMÉ : tant que le joueur n'a pas répondu, le lieu est intact — c'est ce qui
	# donne son sens à « on peut renoncer ».
	_verifier(not GameState.usages_sites.has("source_d_essai"), "Rien n'est consommé avant la réponse")

	# Renoncer ne consomme rien (le dialogue se contente de se fermer).
	if dialogue != null:
		dialogue.canceled.emit()
	_verifier(not GameState.usages_sites.has("source_d_essai"), "Renoncer ne consomme RIEN")

	# Et répondre oui fait le geste et inscrit l'usage.
	if dialogue != null:
		dialogue.confirmed.emit()
	_verifier(GameState.usages_sites.has("source_d_essai"), "Répondre oui inscrit l'usage dans la partie")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("La question d'un point d'intérêt précède le geste : on peut renoncer")


## ==============================================================================
## 6. LA CARTE : L'ICÔNE DU MARQUEUR ET LE NUMÉRO
## ==============================================================================

func test_l_icone_du_marqueur_et_son_numero() -> void:
	_debut("Chaque marqueur porte l'icône de son type, et son numéro dit la vérité")
	_isoler_sauvegardes()

	# ⚠️⚠️ CE TEST-CI LIT LES RÉGIONS DU PROJET (celles de l'auteur), alors que l'isolation du début les a
	# mises de côté pour qu'aucun test n'écrive chez lui. On les remet donc en LECTURE : ce test ne fabrique
	# aucune région et n'en écrit aucune.
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	# La région du NORD, celle de l'auteur : elle ne déclare QU'UN lieu (Le Haut-Col).
	var nord := DefinitionsRegions.get_region("hautes_terres")
	_verifier(nord != null, "La région du nord existe")
	if nord == null:
		_rendre_les_sauvegardes()
		_fin("Chaque marqueur porte l'icône de son type, et son numéro dit la vérité")
		return
	GameState.region = nord
	_equipe()
	var carte := _carte()

	# ⚠️ LA PRÉMISSE, et c'est elle qui rend ce test utile : le PREMIER lieu du CATALOGUE ne doit pas être
	# celui de cette carte — sinon « 1 » tomberait sur le bon lieu même en lisant la mauvaise liste.
	var tous := DefinitionsSites.get_tous()
	_verifier(tous.size() > 1, "Le catalogue porte plusieurs lieux (sinon le test ne mesure rien)")
	_verifier(
		tous[0].id != "le_haut_col",
		"…et le premier du catalogue n'est PAS Le Haut-Col (il est : %s)" % tous[0].id
	)

	var marqueur: Button = carte.find_child("Marqueur_le_haut_col", true, false)
	_verifier(marqueur != null, "Le marqueur du Haut-Col est dessiné")
	if marqueur != null:
		_verifier(marqueur.icon != null, "…et il porte une icône")
		_verifier(
			marqueur.icon == nord.get_sites()[0].get_icone_carte(),
			"…qui est celle de SON TYPE (ou de sa fiche, s'il en déclare une)"
		)

	# Le numéro sélectionne le lieu qu'il annonce : les marqueurs viennent de la RÉGION, le raccourci aussi.
	carte.call("selectionner_par_numero", 1)
	_egal(
		carte.get("site_selectionne").id, "le_haut_col",
		"« 1 » sélectionne le premier marqueur DE LA CARTE"
	)

	# ⭐⭐ ET CHAQUE LIEU DÉCLARÉ A LE SIEN : on cherche par PROPRIÉTÉ (un marqueur existe pour tout lieu de la
	# région, et il porte l'icône de son type), jamais par identifiant — les lieux de l'auteur changent, et
	# c'est la règle qu'on veut tenir, pas une liste.
	for lieu in nord.get_sites():
		var son_marqueur: Button = carte.find_child("Marqueur_%s" % lieu.id, true, false)
		_verifier(son_marqueur != null, "Le lieu « %s » a son marqueur sur la carte" % lieu.id)
		if son_marqueur != null:
			_verifier(
				son_marqueur.icon == lieu.get_icone_carte(),
				"…et l'icône de « %s » est celle de son type" % lieu.id
			)

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Chaque marqueur porte l'icône de son type, et son numéro dit la vérité")


## ==============================================================================
## 7. LE GESTE PASSE PAR LES EFFETS
## ==============================================================================

func test_le_geste_du_lieu_passe_par_les_effets() -> void:
	_debut("Le geste d'un point d'intérêt est appliqué comme celui d'un placeable")
	_isoler_sauvegardes()

	var idole := _site("idole_d_essai", GameConstants.TYPE_SITE.SITE)
	idole.geste = FichePlaceable.new()
	idole.geste.nom = "L'idole"
	# Une idole qui MORD : un effet sans DÉ (une formule fixe), pour un test qui ne dépend pas du hasard.
	# ⚠️ La mécanique des effets est déjà gardée par test_cases_donjon — ce qu'on vérifie ICI, c'est qu'un
	# point d'intérêt l'ATTEINT vraiment (c'est tout le pari du « geste du lieu »).
	var morsure := EffetCapacite.new()
	morsure.type = GameConstants.Effect.DAMAGE
	morsure.cible_stat = GameConstants.EffectTarget.HP
	morsure.formule = "2"
	var effets: Array[EffetCapacite] = [morsure]
	idole.geste.effets_utilisation = effets

	var temoin := FicheEntite.new()
	temoin.nom = "Témoin"
	temoin.pv_max = 30
	temoin.pv_actuels = 30
	var membres: Array[FicheEntite] = [temoin]
	var avant := temoin.pv_actuels

	# ⭐ `agir` rend le MÊME dictionnaire de retour qu'un événement de route (`logs`, `ressources`, `or`,
	# `objets`) : c'est ce qui permet à un lieu de récolter, et à l'écran de tout appliquer d'un coup.
	var retour := PointInteret.agir(idole, membres, GameState.get_regles())
	var logs: Array[String] = retour["logs"]
	_verifier(not logs.is_empty(), "Le geste est raconté : %s" % str(logs))
	_verifier(
		temoin.pv_actuels < avant,
		"…et il a vraiment mordu : %d → %d" % [avant, temoin.pv_actuels]
	)

	# Et l'attente de la fiche : `est_utile` dit si la carte a quelque chose à proposer.
	_verifier(PointInteret.est_utile(idole), "Un lieu qui a un geste est utile")
	_verifier(not PointInteret.est_utile(_site("vide", GameConstants.TYPE_SITE.SITE)), "Un lieu vide ne l'est pas")

	_rendre_les_sauvegardes()
	_fin("Le geste d'un point d'intérêt est appliqué comme celui d'un placeable")


## ==============================================================================
## 8. LA CONSOMMATION : À LA RÉSOLUTION, PAS AU GESTE
## ==============================================================================

func test_consommer_a_la_resolution_du_combat() -> void:
	_debut("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")
	_isoler_sauvegardes()

	_equipe()

	# ⭐⭐⭐ LA RÈGLE, éprouvée là où elle vit (`PointInteret`) : c'est elle que la carte suit.
	var avec_geste := _site("avec_geste", GameConstants.TYPE_SITE.SITE)
	avec_geste.geste = FichePlaceable.new()
	var recolte := _site("avec_recolte", GameConstants.TYPE_SITE.SITE)
	var un_gain: Array[Dictionary] = [{"ressource": GameConstants.RESSOURCE_CAMP, "formule": "1"}]
	recolte.gain = un_gain
	var tombe := _site("tombe_du_col", GameConstants.TYPE_SITE.SITE)
	tombe.rencontre = TableDonjon.new()
	var stele := _site("stele_muette", GameConstants.TYPE_SITE.SITE)

	_verifier(PointInteret.est_consomme_au_geste(avec_geste), "Un lieu qui a un geste est consommé au geste")
	_verifier(PointInteret.est_consomme_au_geste(recolte), "Un lieu qui récolte aussi : il a donné ce qu'il avait")
	_verifier(
		not PointInteret.est_consomme_au_geste(tombe),
		"⚠️⚠️ UN LIEU DONT LE COMBAT EST TOUT NE SE CONSOMME PAS AU GESTE (décision de l'auteur)"
	)
	_verifier(PointInteret.est_consomme_au_geste(stele), "Un lieu qui ne fait que parler est fini quand on l'a lu")

	# ⭐⭐ ET LA CARTE LE SUIT VRAIMENT : on touche la tombe, le combat est proposé, on renonce — et le lieu
	# doit rester INTACT, ouvert, là où l'on revient.
	var carte := _carte()
	GameState.site_actuel = tombe
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")
		return

	bouton.pressed.emit()
	_verifier(carte.get("_combat_en_attente") != null, "Le combat est proposé, jamais imposé")
	_egal(
		GameState.butin_en_attente, "tombe_du_col",
		"…et la PARTIE retient quel lieu attend son combat (la carte, elle, sera détruite)"
	)
	_verifier(
		not GameState.usages_sites.has("tombe_du_col"),
		"⚠️⚠️ ON PEUT RENONCER : rien n'est consommé tant que le combat n'est pas parti"
	)
	_verifier(PointInteret.est_disponible(tombe), "…et le lieu reste donc ouvert, où l'on revient")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")


## ==============================================================================
## 9. UN LIEU QUI RÉCOLTE
## ==============================================================================

func test_un_lieu_qui_recolte_donne_ses_ressources() -> void:
	_debut("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")
	_isoler_sauvegardes()

	_equipe()
	# ⚠️ Une formule FIXE : ce test ne dépend pas du hasard, et il ne recopie aucune constante de réglage.
	var cle := GameConstants.RESSOURCE_BRICOLAGE
	var filon := _site("filon_d_essai", GameConstants.TYPE_SITE.SITE)
	filon.verbe = "Extraire"
	var ses_gains: Array[Dictionary] = [{"ressource": cle, "formule": "3"}]
	filon.gain = ses_gains
	var avant := GameState.get_ressource(cle)

	var carte := _carte()
	GameState.site_actuel = filon
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")
		return

	_egal(bouton.text, "Extraire", "Le bouton prend le verbe du lieu")
	bouton.pressed.emit()

	_egal(GameState.get_ressource(cle), avant + 3, "Le gain du lieu est vraiment versé à la réserve")
	# ⭐ LA PRÉMISSE DE LISIBILITÉ : le journal le dit aussi, avec le NOM de la ressource — sans quoi le joueur
	# ne saurait pas ce qu'il vient de ramasser.
	_verifier(
		str(carte.get("journal_voyage")).contains(GameConstants.get_nom_ressource(cle)),
		"…et le journal le raconte : %s" % str(carte.get("journal_voyage"))
	)
	# Un lieu de récolte sans borne reste ouvert : c'est sa fiche qui décide s'il repousse, jamais le code.
	_verifier(PointInteret.est_disponible(filon), "Une récolte sans borne reste ouverte")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")


## ==============================================================================
## 10. LE RETOUR : LA PORTE UNIQUE DES GAINS
## ==============================================================================

func test_un_retour_verse_vraiment_ce_qu_il_promet() -> void:
	_debut("Un retour verse ses ressources et son or (la porte que partagent la route et les lieux)")
	_isoler_sauvegardes()

	_equipe()
	var carte := _carte()
	var cle := GameConstants.RESSOURCE_CAMP
	var avant := GameState.get_ressource(cle)
	# ⚠️ LA PRÉMISSE, et c'est elle qui donne son sens à ce test : sans ce garde, la route ANNONÇAIT les
	# ressources d'un événement dans son journal sans jamais les verser — le compte du retour n'était pas lu.
	var retour := {
		"logs": [] as Array[String],
		"ressources": {cle: 4},
		"or": 7,
		"objets": [] as Array[FicheItem],
	}
	var logs: Array[String] = retour["logs"]
	var or_gagne: int = carte.call("_appliquer_un_retour", retour, [] as Array[FicheEntite], logs)
	_egal(GameState.get_ressource(cle), avant + 4, "La ressource annoncée par un retour est VRAIMENT versée")
	_egal(or_gagne, 7, "…et l'or gagné est rendu à l'appelant, qui décide de sa bourse")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un retour verse ses ressources et son or (la porte que partagent la route et les lieux)")


## ==============================================================================
## 11. PLUSIEURS GAINS D'UN SEUL COUP
## ==============================================================================

func test_un_lieu_peut_donner_plusieurs_choses_d_un_coup() -> void:
	_debut("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")
	_isoler_sauvegardes()

	_equipe()
	var camp := GameConstants.RESSOURCE_CAMP
	var bricolage := GameConstants.RESSOURCE_BRICOLAGE
	var camp_avant := GameState.get_ressource(camp)
	var bricolage_avant := GameState.get_ressource(bricolage)
	var or_avant := GameState.gold

	# ⚠️ DES RESSOURCES ET DE L'OR, jamais un identifiant d'objet : ce test ne dépend d'AUCUNE entrée du
	# catalogue (l'auteur en ajoute et en retire tous les jours), et ses formules sont FIXES — aucun hasard.
	var butin := _site("butin_d_essai", GameConstants.TYPE_SITE.SITE)
	var ses_gains: Array[Dictionary] = [
		{"ressource": camp, "formule": "3"},
		{"ressource": bricolage, "formule": "2"},
		{"ressource": camp, "formule": "2"},
		{"or": "4"},
	]
	butin.gain = ses_gains

	var carte := _carte()
	GameState.site_actuel = butin
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")
		return

	bouton.pressed.emit()

	_egal(
		GameState.get_ressource(camp), camp_avant + 5,
		"Deux entrées pour la MÊME ressource s'additionnent (3 + 2)"
	)
	_egal(
		GameState.get_ressource(bricolage), bricolage_avant + 2,
		"…et une entrée d'une autre ressource donne bien la sienne"
	)
	_egal(GameState.gold, or_avant + 4, "…et l'or d'une entrée d'or arrive aussi")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")


## ==============================================================================
## 12. LE COMBAT AVANT LE BUTIN
## ==============================================================================

func test_le_butin_attend_la_victoire() -> void:
	_debut("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")
	_isoler_sauvegardes()

	_equipe()
	var cle := GameConstants.RESSOURCE_BRICOLAGE
	var tombe := _site("tombe_d_essai", GameConstants.TYPE_SITE.SITE)
	var son_butin: Array[Dictionary] = [{"ressource": cle, "formule": "3"}]
	tombe.gain = son_butin
	tombe.rencontre = TableDonjon.new()
	# ⚠️ LA PRÉMISSE : un lieu à combat n'est jamais consommé au geste — c'est la règle elle-même, et c'est
	# elle qui donne son sens à tout ce test.
	_verifier(
		not PointInteret.est_consomme_au_geste(tombe),
		"Un lieu qui a un combat attend sa résolution, même s'il a un butin"
	)
	var avant := GameState.get_ressource(cle)

	# On descelle : rien n'est donné, rien n'est consommé, et c'est la PARTIE qui sait qui attend.
	var carte := _carte()
	GameState.site_actuel = tombe
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")
		return

	bouton.pressed.emit()
	_egal(GameState.get_ressource(cle), avant, "Le butin n'est PAS donné avant le combat")
	_egal(GameState.butin_en_attente, "tombe_d_essai", "…mais la PARTIE retient le lieu qui l'attend")
	_verifier(not GameState.usages_sites.has("tombe_d_essai"), "…et rien n'est consommé")
	carte.queue_free()

	# ⭐ ON FUIT (ou l'on perd) : on revient sur la carte, et le lieu est INTACT — on pourra le refaire.
	# ⚠️ ET L'ON PASSE DÉJÀ PAR UN VRAI LIEU DU CATALOGUE : choisi PAR SA PROPRIÉTÉ (le premier que le
	# catalogue connaisse), jamais par son identifiant — un lieu de test n'existe que dans sa mémoire, et
	# ceux de l'auteur changent. C'est seulement ainsi que « la carte REFUSE de consommer » veut dire
	# quelque chose : si la fiche était introuvable, elle ne ferait rien pour une mauvaise raison.
	var tous := DefinitionsSites.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue porte au moins un lieu (sinon ce test ne mesure rien)")
	var temoin: FicheSite = tous[0] if not tous.is_empty() else null
	if temoin != null:
		GameState.butin_en_attente = temoin.id
		GameState.dernier_combat_gagne = false
		var carte_fuite := _carte()
		_verifier(
			not GameState.usages_sites.has(temoin.id),
			"Une fuite ne consomme RIEN : « %s » reste à faire" % temoin.id
		)
		_verifier(
			GameState.butin_en_attente.is_empty(),
			"…et l'attente est vidée : ce butin ne resurgira pas au milieu d'un autre voyage"
		)
		carte_fuite.queue_free()

	# ⭐⭐ ON GAGNE : au retour sur la carte, le lieu est CONSOMMÉ — son épreuve est faite.
	# ⚠️ Le VERSEMENT du butin lui-même est gardé par les deux tests de la récolte, qui passent par la même
	# porte (`PointInteret.donner_le_gain` puis `worldmap._appliquer_un_retour`).
	if temoin != null:
		GameState.butin_en_attente = temoin.id
		GameState.dernier_combat_gagne = true
		var carte_gagnee := _carte()
		_verifier(
			GameState.usages_sites.has(temoin.id),
			"La victoire CONSOMME le lieu : « %s » a vécu son épreuve" % temoin.id
		)
		_verifier(GameState.butin_en_attente.is_empty(), "…et il n'attend plus rien")
		_verifier(not GameState.dernier_combat_gagne, "…et le résultat du combat est remis à zéro")
		carte_gagnee.queue_free()

	_rendre_les_sauvegardes()
	_fin("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")


## ==============================================================================
## 13. LE BUTIN D'UN VRAI LIEU, JUSQU'AU JOURNAL
## ==============================================================================

func test_le_butin_d_un_lieu_du_catalogue_arrive_au_journal() -> void:
	_debut("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")
	_isoler_sauvegardes()

	_equipe()
	# ⚠️⚠️ LE LIEU EST CHERCHÉ PAR SA PROPRIÉTÉ — un lieu qui a un combat ET un butin — jamais par son
	# identifiant : le catalogue est celui de l'auteur, et il change. C'est ce lieu-là qui éprouve la CHAÎNE
	# ENTIÈRE : sa fiche est RÉELLE (la carte doit la retrouver par son identifiant), et son gain est réel.
	var temoin: FicheSite = null
	for site in DefinitionsSites.get_tous():
		if site.rencontre != null and not site.gain.is_empty():
			temoin = site
			break
	_verifier(
		temoin != null,
		"Il existe un lieu du catalogue qui a un combat ET un butin (sinon ce test ne mesure rien)"
	)
	if temoin == null:
		_rendre_les_sauvegardes()
		_fin("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")
		return

	# On vient de GAGNER son combat : au retour sur la carte, son butin se ramasse, et le journal doit le dire.
	GameState.butin_en_attente = temoin.id
	GameState.dernier_combat_gagne = true
	var carte := _carte()
	var lignes: Array = carte.get("journal_voyage")
	_verifier(
		not lignes.is_empty(),
		"Le journal RACONTE ce qu'on a ramassé (il est vide : rien n'a été versé ni dit)"
	)
	for ligne in lignes:
		print("    journal du butin : %s" % ligne)
	_verifier(
		GameState.usages_sites.has(temoin.id),
		"…et le lieu est consommé : « %s » a vécu son épreuve" % temoin.id
	)
	_verifier(GameState.butin_en_attente.is_empty(), "…et il n'attend plus rien")
	carte.queue_free()

	_rendre_les_sauvegardes()
	_fin("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")


## ==============================================================================
## 14. LA LISTE ALÉATOIRE D'UN LIEU
## ==============================================================================

## ⭐⭐ Demande de l'auteur, 10 déc. 2026 : « pour les sites (de type site): on peut régler une liste de gains
## fixe, est-ce qu'on pourrait aussi y régler une liste aléatoire comme sur les entités? »
##
## ⚠️ CE QUI EST MESURÉ ICI, et rien d'autre : que la liste aléatoire soit VRAIMENT tirée (un nombre de tirages
## exact, une chance exacte), que la ligne à POIDS NUL ne sorte jamais, et que la liste FIXE tombe en même temps.
## Les formules sont FIXES (aucun dé) : le seul hasard est le CHOIX de la ligne, et il n'y en a qu'une tirable.
func test_un_lieu_tire_aussi_dans_sa_liste_aleatoire() -> void:
	_debut("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")
	_isoler_sauvegardes()

	_equipe()
	var camp := GameConstants.RESSOURCE_CAMP
	var bricolage := GameConstants.RESSOURCE_BRICOLAGE
	var filet := _site("filet_d_essai", GameConstants.TYPE_SITE.SITE)
	filet.verbe = "Relever"
	# Un gain FIXE (donné toujours) ET une liste aléatoire de deux entrées : les deux se cumulent.
	var fixe: Array[Dictionary] = [{"ressource": camp, "formule": "1"}]
	filet.gain = fixe
	var sa_table: Array[Dictionary] = [
		{"poids": 0, "ressource": bricolage, "formule": "99"},  # en réserve : ne sort JAMAIS
		{"poids": 10, "ressource": bricolage, "formule": "3"},
	]
	filet.table_de_gain = sa_table
	filet.tirages_de_gain = "2"
	var camp_avant := GameState.get_ressource(camp)
	var bricolage_avant := GameState.get_ressource(bricolage)

	# ⚠️ LA PRÉMISSE : un lieu qui n'a QUE cette liste est utile — sans quoi la carte ne lui ouvrirait même
	# pas son bouton, et le reste du test ne mesurerait rien.
	_verifier(PointInteret.est_utile(filet), "Un lieu qui n'a qu'une liste aléatoire est utile")
	_egal(filet.get_gains_tirables().size(), 1, "La ligne à poids nul n'est pas tirable")

	var carte := _carte()
	GameState.site_actuel = filet
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")
		return

	bouton.pressed.emit()
	_egal(GameState.get_ressource(camp), camp_avant + 1, "Le gain FIXE tombe toujours (il ne dépend pas du tirage)")
	_egal(
		GameState.get_ressource(bricolage), bricolage_avant + 6,
		"…et la liste aléatoire donne deux fois 3 : « 2 » tirages"
	)

	# ⚠️⚠️ LA CHANCE : à 0, la liste ne sort plus — le FIXE, lui, tombe encore. C'est ce qui prouve que la
	# chance et le gain fixe sont deux choses distinctes.
	filet.chance_de_gain = 0
	var bricolage_apres := GameState.get_ressource(bricolage)
	bouton.pressed.emit()
	_egal(GameState.get_ressource(bricolage), bricolage_apres, "À chance 0, la liste aléatoire ne sort plus")
	_egal(GameState.get_ressource(camp), camp_avant + 2, "…mais le gain fixe tombe à chaque fois")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")
