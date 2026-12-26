extends Node

## LES ÉTATS (Statuts) : le catalogue, leur application, leur durée, leurs dégâts par tour,
## et leur affichage sur les cartes de héros.
##
## Rien n'est codé en dur dans les tests : les seuils et les durées viennent du catalogue,
## pour qu'une retouche d'équilibrage ne casse pas la suite.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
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


func _creer_perso(nom_perso: String, pv: int = 30) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.pv_max = pv
	perso.pv_actuels = pv
	perso.force = 10
	perso.classe_armure = 10
	return perso


## ⚠️⚠️ DU VOCABULAIRE, PAS DE L'ÉQUILIBRAGE (demande de l'auteur, 8 déc. 2026 : « les data du projet
## sont amenées à évoluer, si tu me fais remarquer une erreur chaque fois que je modifie un effet on va
## pas avancer beaucoup »). Ce sont les noms que `get_stat_totale` accepte, et rien d'autre : les tests
## s'en servent pour RELEVER ce qui a bougé, sans jamais affirmer ce qu'un état doit donner. Grâce à
## ça, l'auteur peut réécrire les effets d'une Bénédiction (il l'a fait : elle ne touche plus la Force)
## sans qu'un seul test ne s'en aperçoive.
const NOMS_DE_STATS := [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "charisme",
	"classe_armure", "defense", "attaque", "initiative",
	"vigueur", "reflexe", "volonte", "chance",
]


## Le relevé de TOUTES les statistiques connues : deux relevés identiques veulent dire « rien n'a bougé ».
func _releve(perso: FicheEntite) -> Dictionary:
	var stats := {}
	for nom_stat in NOMS_DE_STATS:
		stats[nom_stat] = perso.get_stat_totale(nom_stat)
	return stats


## ⚠️ ON COUPE LA RÉSISTANCE DU TIC LE TEMPS DE MESURER CE QU'ELLE RONGE. Depuis que « résister à un
## tic » existe (voir Statut.resiste_au_tic), un jet s'intercale entre la maladie et ses points : un
## test qui attend un ronge tomberait alors une fois sur trois, et un test qui tombe au hasard ne
## vaut rien. On rend l'état EXACTEMENT comme on l'a trouvé.
func _sans_resistance(statut: Statut) -> bool:
	if statut == null:
		return false
	var avant := statut.resiste_au_tic
	statut.resiste_au_tic = false
	return avant


func _rendre_la_resistance(statut: Statut, avant: bool) -> void:
	if statut != null:
		statut.resiste_au_tic = avant


## Noms des états en cours (c'est ce que voit le joueur sur une pastille)
func _noms_des_etats(perso: FicheEntite) -> PackedStringArray:
	var noms := PackedStringArray()
	for entree in perso.get_effets_actifs():
		noms.append(str(entree.nom))
	return noms


## Un GameState neutre : ces tests sauvegardent, ils ne doivent pas écraser une vraie partie
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test états"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## Sigles des pastilles affichées, dans l'ordre
func _sigles_pastilles(hbox: HBoxContainer) -> PackedStringArray:
	var sigles := PackedStringArray()
	for pastille in hbox.get_children():
		var label := pastille.get_child(0) as Label
		sigles.append(label.text if label != null else "?")
	return sigles


func _couleur_pastille(hbox: HBoxContainer, index: int) -> Color:
	var label := hbox.get_child(index).get_child(0) as Label
	return label.get_theme_color("font_color")


## ==============================================================================
## 1. LE CATALOGUE
## ==============================================================================

func test_catalogue() -> void:
	_debut("Le catalogue des états est cohérent")

	var tous := Statuts.get_tous()
	_verifier(tous.size() >= 12, "Au moins douze états sont définis (%d)" % tous.size())

	var ids := {}
	# ⭐ LES FAMILLES : l'énuméré dit CE DONT IL S'AGIT (le vocabulaire du classeur — il n'y a pas une
	# entrée « maladie à la Constitution », « maladie à la Force »…), et le catalogue peut en porter
	# PLUSIEURS RÉGLAGES. La règle est donc : une entrée par famille au moins, dont l'identifiant est le
	# nom de la famille en minuscules (« disease » pour `DISEASE`), et ses VARIANTES à sa suite — elles
	# déclarent la même famille et se nomment librement (« disease_con »). Sans quoi chaque maladie
	# écrite demanderait de toucher au code des constantes, ce qui n'aurait aucun sens.
	var familles := {}
	for statut in tous:
		_verifier(not statut.id.is_empty() and not statut.nom.is_empty(), "Chaque état est nommé")
		_verifier(
			not statut.sigle.is_empty() and statut.sigle.length() <= 3,
			"Sigle court pour la carte : « %s »" % statut.sigle
		)
		_verifier(statut.duree_tours > 0, "%s a une durée" % statut.nom)
		_verifier(not statut.description.is_empty(), "%s est décrit" % statut.nom)
		# ⭐ UNE SEULE LISTE : chaque entrée déclare sa famille de `GameConstants.States`, et l'entrée
		# CANONIQUE d'une famille porte son nom en minuscules. Ce test est ce qui empêche une variante
		# d'exister avant sa canonique — c'est-à-dire une famille dont personne ne connaîtrait le nom.
		_verifier(statut.etat != GameConstants.States.NONE, "%s déclare son état" % statut.nom)
		var famille: String = str(GameConstants.States.keys()[statut.etat]).to_lower()
		if statut.id == famille:
			familles[famille] = statut.id
		else:
			_verifier(
				familles.has(famille),
				"%s est une variante : elle doit venir APRÈS l'entrée « %s » de sa famille" % [
					statut.id, famille,
				]
			)
		# Un état SANS effet est une RÈGLE (Charmé, Confus, Aveugle, un état de script) : il n'a
		# aucun modificateur à montrer, et son résumé doit le DIRE au lieu d'inventer.
		if statut.effets.is_empty():
			_egal(statut.get_resume(), "aucun effet", "%s est un état-règle, et le dit" % statut.nom)
		_verifier(statut.sigle == statut.sigle.to_upper(), "Le sigle est en capitales")
		_verifier(not ids.has(statut.id), "Identifiant unique : %s" % statut.id)
		ids[statut.id] = true

	_egal(
		Statuts.get_positifs().size() + Statuts.get_negatifs().size(), tous.size(),
		"Favorables et subis couvrent tout le catalogue"
	)
	_verifier(Statuts.get_positifs().size() >= 4, "Plusieurs états favorables")
	_verifier(Statuts.get_negatifs().size() >= 4, "Plusieurs états subis")
	_verifier(Statuts.get_bloquants().size() >= 3, "Trois états empêchent d'agir (%d)" % Statuts.get_bloquants().size())

	# Les états qui se dissipent à la FIN DU COMBAT sont déclarés (le RemoveTemporaryStatus du
	# classeur), et la PERMANENCE est une durée comme les autres.
	_verifier(
		Statuts.get_temporaires().size() >= 4,
		"Les états qui s'effacent en fin de combat sont déclarés (%d)" % Statuts.get_temporaires().size()
	)
	_verifier(Statuts.est_permanent("paralysis"), "La paralysie ne se dissipe pas toute seule")
	_verifier(not Statuts.est_permanent("poison"), "…mais le poison s'arrête au bout de sa durée")
	_egal(
		Statuts.get_par_etat(GameConstants.States.POISON).id, "poison",
		"On retrouve une entrée par son état"
	)
	_egal(
		Statuts.get_par_etat(GameConstants.States.SLOW).id, "slow",
		"…y compris un état que le d100 n'utilise pas"
	)

	_verifier(Statuts.get_statut("poison") != null, "Le poison est au catalogue")
	_egal(Statuts.get_statut("inconnu"), null, "Un identifiant inconnu ne renvoie rien")
	_egal(Statuts.get_nom("inconnu"), "inconnu", "…et on garde l'identifiant brut plutôt qu'« Inconnu »")
	_egal(Statuts.get_sigle("poison"), "POI", "Sigle du poison")
	_egal(Statuts.get_sigle("xxx"), "XXX", "Sigle de secours pour un identifiant hors catalogue")
	_verifier("poison" in Statuts.get_ids(), "L'identifiant est listé")

	# Les résumés parlent la langue du joueur
	_verifier(
		Statuts.get_statut("poison").get_ligne_codex().contains("dégâts par tour"),
		"Le poison se résume par tour : %s" % Statuts.get_statut("poison").get_ligne_codex()
	)
	# ⚠️⭐ LE VOCABULAIRE DE LA DÉFENSE SUIT LE SYSTÈME (demande de l'auteur, 8 déc. 2026 : « en d100
	# Att/Def, en d20 Attaque/CA ») : en d20 la bénédiction dit « CA +1 », en d100 « Déf +1 ». Le test
	# lit donc le nom que le moteur donne à la défense : « défense » n'est le mot d'AUCUN des deux
	# systèmes dans cette table, et l'écrire ici faisait rougir le test pour un simple vocabulaire.
	_verifier(
		Statuts.get_statut("blessing").get_resume().contains(GameConstants.get_nom_defense()),
		"La bénédiction parle de la défense du système (%s) : %s" % [
			GameConstants.get_nom_defense(), Statuts.get_statut("blessing").get_resume()
		]
	)
	_verifier(
		Statuts.get_statut("regeneration").get_resume().contains("PV par tour"),
		"La régénération se résume en PV par tour"
	)
	_egal(Statuts.get_statut("poison").get_polarite_texte(), "subi", "Le poison est subi")
	_egal(Statuts.get_statut("haste").get_polarite_texte(), "favorable", "La hâte est favorable")

	# Le TYPE DE DÉGÂTS « poison » existe, se nomme et se règle comme les autres
	_egal(
		GameConstants.get_nom_type_degats(GameConstants.TypeDegats.POISON), "Poison",
		"Le type de dégâts est nommé"
	)
	_egal(
		Statuts.get_statut("poison").effets[0].type_degats, GameConstants.TypeDegats.POISON,
		"Le poison du catalogue est bien du type Poison (et non Nécrotique)"
	)
	var cobaye := _creer_perso("Cobaye")
	cobaye.resistances[GameConstants.TypeDegats.POISON] = 50
	_egal(cobaye.get_resistance_totale(GameConstants.TypeDegats.POISON), 50, "On peut résister au poison")
	cobaye.resistances[GameConstants.TypeDegats.POISON] = 125
	_egal(cobaye.get_resistance_totale(GameConstants.TypeDegats.POISON), 125, "…ou s'en nourrir au-delà de 100")
	cobaye.resistances[GameConstants.TypeDegats.POISON] = 50 # on revient à une résistance simple
	cobaye.reduction[GameConstants.TypeDegats.POISON] = 2
	_egal(cobaye.get_reduction_totale(GameConstants.TypeDegats.POISON), 2, "…ou le réduire")
	_egal(
		ReglesD20.new().resoudre_defenses(10, GameConstants.TypeDegats.POISON, cobaye).degats, 4,
		"Le poison passe par la même mitigation que les autres types (10 − 2 de réduction = 8, puis 50 % résistés → 4)"
	)

	# ⭐ UN ÉTAT-RÈGLE EXISTE QUAND MÊME : il n'a aucun effet à modifier, mais il est POSÉ, il
	# compte, il s'affiche et il se retire comme les autres — sans quoi « aveuglé » ou « charmé »
	# ne serait qu'un mot dans une description.
	var ebloui := _creer_perso("Ébloui")
	ebloui.appliquer_statut("blind")
	_verifier(ebloui.a_le_statut("blind"), "Un état sans effet est bien posé")
	_egal(ebloui.get_statuts_actifs().size(), 1, "…et il compte parmi les états en cours")
	_egal(ebloui.retirer_statut("blind"), 1, "…et il se retire d'un coup")
	_egal(ebloui.etats_actifs.size(), 0, "Il ne reste rien derrière lui")
	# Et un état PERMANENT ne se dissipe pas au fil des tours (une paralysie demande un soin).
	ebloui.appliquer_statut("paralysis")
	for tour in 5:
		ebloui.traiter_debut_tour()
	_verifier(ebloui.a_le_statut("paralysis"), "Une paralysie tient cinq tours sans bouger")

	_fin("Le catalogue des états est cohérent")


## ==============================================================================
## 2. APPLIQUER, REMPLACER, RETIRER
## ==============================================================================

func test_application() -> void:
	_debut("Appliquer un état, le remplacer, le retirer")

	var perso := _creer_perso("Ragnar")
	_egal(perso.get_effets_actifs().size(), 0, "Aucun état au départ")
	_verifier(not perso.a_le_statut("poison"), "Ni poison")
	_verifier(not perso.est_incapable_d_agir(), "Et le personnage agit normalement")

	var logs := perso.appliquer_statut("poison")
	_verifier(perso.a_le_statut("poison"), "Le poison prend")
	_egal(perso.get_statuts_actifs().size(), 1, "Un seul état en cours")
	_egal(logs.size(), 1, "Une phrase de journal")
	_verifier(logs[0].contains("Poison"), "…qui le nomme : %s" % str(logs))
	_verifier(logs[0].contains("%d tours" % Statuts.get_statut("poison").duree_tours), "…avec sa durée")

	# Le poison n'occupe qu'une entrée, et le rappliquer REMPLACE au lieu d'empiler
	_egal(perso.retirer_statut("poison"), 1, "Un poison = une entrée d'état")
	perso.appliquer_statut("poison")
	_egal(perso.retirer_statut("poison"), 1, "Le rappliquer ne l'empile pas")
	_verifier(not perso.a_le_statut("poison"), "Le poison est bien parti")

	# Un état à plusieurs effets (la Rage) reste UNE entrée à l'écran
	perso.appliquer_statut("rage")
	_egal(perso.get_statuts_actifs().size(), 1, "La Rage est un seul état")
	_egal(perso.get_effets_actifs().size(), 1, "…et une seule pastille")
	_egal(perso.etats_actifs.size(), Statuts.get_statut("rage").effets.size(), "Un état interne par effet")
	_egal(perso.retirer_statut("rage"), 2, "La retirer enlève ses deux effets")

	# Un identifiant inconnu ne casse rien
	var inconnu := perso.appliquer_statut("non_inscrit_au_catalogue")
	_verifier(inconnu.size() == 1 and inconnu[0].contains("inconnu"), "Un état inconnu est signalé")

	_fin("Appliquer un état, le remplacer, le retirer")


## ==============================================================================
## 3. CE QUE L'ÉTAT FAIT VRAIMENT (statistiques, dégâts par tour, durée)
## ==============================================================================

func test_effets_et_duree() -> void:
	_debut("Les états mordent vraiment, et s'épuisent")

	var perso := _creer_perso("Ragnar")

	# Bénédiction : elle change ce que SON CATALOGUE déclare, et le retrait remet tout d'aplomb.
	# ⭐⭐⭐ LE TEST NE JUGE PAS L'ÉQUILIBRAGE (corrigé le 8 déc. 2026 : il affirmait « la bénédiction
	# monte la défense ET les caractéristiques », ce qui est une donnée de l'auteur, pas une règle du
	# moteur — il l'a réécrite, et le test est tombé pour rien). On relève donc TOUTES les statistiques
	# avant, on pose l'état, on vérifie que quelque chose a bougé, et que le retrait rend exactement
	# l'état d'avant : quel que soit le contenu de la Bénédiction, ça passe.
	var avant_benediction := _releve(perso)
	perso.appliquer_statut("blessing")
	_verifier(
		_releve(perso) != avant_benediction,
		"La bénédiction change les statistiques que son catalogue déclare"
	)
	_verifier(not perso.est_incapable_d_agir(), "On agit normalement sous bénédiction")
	perso.retirer_statut("blessing")
	_egal(_releve(perso), avant_benediction, "La retirer rend EXACTEMENT les statistiques d'avant")

	# Poison : des dégâts à chaque tour, et TIRÉS à chaque tour (1d3 dans le catalogue)
	var poison := Statuts.get_statut("poison")
	var pv_avant := perso.pv_actuels
	perso.appliquer_statut("poison")
	perso.traiter_debut_tour()
	var encaisse := pv_avant - perso.pv_actuels
	_verifier(
		encaisse >= 1 and encaisse <= 3,
		"Le poison ronge de 1 à 3 PV par tour (obtenu : %d)" % encaisse
	)

	# …et il finit par s'épuiser (un tour de moins à chaque traiter_debut_tour)
	for i in range(poison.duree_tours + 1):
		perso.traiter_debut_tour()
	_verifier(not perso.a_le_statut("poison"), "Le poison s'épuise au bout de sa durée")

	# Régénération : l'inverse
	var regenerateur := _creer_perso("Blaise")
	regenerateur.pv_actuels = 10
	regenerateur.appliquer_statut("regeneration")
	regenerateur.traiter_debut_tour()
	_verifier(regenerateur.pv_actuels > 10, "La régénération rend des PV à chaque tour")

	# Les états qui empêchent d'agir
	var paralyse := _creer_perso("Bloqué")
	paralyse.appliquer_statut("stun")
	_verifier(paralyse.est_incapable_d_agir(), "Étourdi, on ne peut pas agir")
	_egal(paralyse.retirer_statut("stun"), 1, "Un seul effet à retirer")
	_verifier(not paralyse.est_incapable_d_agir(), "…et on réagit de nouveau")
	paralyse.appliquer_statut("paralysis")
	_verifier(paralyse.est_incapable_d_agir(), "La paralysie aussi immobilise")

	# Une durée imposée remplace celle du catalogue
	var court := _creer_perso("Pressé")
	court.appliquer_statut("poison", 1)
	_egal(court.get_effets_actifs()[0].tours_restants, 1, "La durée demandée est respectée")
	court.traiter_debut_tour()
	_verifier(not court.a_le_statut("poison"), "Un poison d'un tour ne dure qu'un tour")

	_fin("Les états mordent vraiment, et s'épuisent")


## ==============================================================================
## 4. CE QUE LA CARTE DE HÉROS MONTRE
## ==============================================================================

func test_pastilles_de_la_carte() -> void:
	_debut("Les états s'affichent sur la carte de héros")

	var carte := (load("res://Scenes/Hub/herobattlecard.tscn") as PackedScene).instantiate()
	add_child(carte)

	var perso := _creer_perso("Ragnar")
	carte.actualiser(perso, 1)

	var hbox: HBoxContainer = carte.find_child("HBoxEffets", true, false)
	_verifier(hbox != null, "La carte a une rangée de pastilles")
	if hbox == null:
		remove_child(carte)
		carte.free()
		_fin("Les états s'affichent sur la carte de héros")
		return

	_egal(hbox.get_child_count(), 0, "Aucune pastille pour un personnage sans état")
	_verifier(
		carte.tooltip_text.contains("aucun état"), "L'info-bulle le dit aussi : %s" % carte.tooltip_text
	)

	perso.appliquer_statut("poison")
	perso.appliquer_statut("blessing")
	carte.actualiser(perso, 1)
	_egal(hbox.get_child_count(), 2, "Une pastille par état")
	var sigles := _sigles_pastilles(hbox)
	_verifier("POI" in sigles and "BEN" in sigles, "Les sigles du catalogue : %s" % str(sigles))
	_egal(_couleur_pastille(hbox, 0), carte.COULEUR_NEGATIF, "Le poison est rouge")
	_egal(_couleur_pastille(hbox, 1), carte.COULEUR_POSITIF, "La bénédiction est verte")
	_verifier(carte.tooltip_text.contains("Poison"), "L'info-bulle détaille les états : %s" % carte.tooltip_text)
	_verifier(carte.tooltip_text.contains("Bénédiction"), "…tous les états")

	# Au-delà de quatre, on compte au lieu de déborder
	for id in ["haste", "rage", "fear", "ongoing"]:
		perso.appliquer_statut(id)
	carte.actualiser(perso, 1)
	_egal(perso.get_effets_actifs().size(), 6, "Six états en cours")
	_egal(hbox.get_child_count(), carte.NB_EFFETS_MAX + 1, "Quatre pastilles et le compteur")
	_verifier(
		_sigles_pastilles(hbox)[carte.NB_EFFETS_MAX].begins_with("+"),
		"La dernière pastille compte le reste : %s" % str(_sigles_pastilles(hbox))
	)

	# Les autres affichages de la carte n'ont pas bougé
	perso.pv_actuels = 12
	carte.actualiser(perso, 2)
	var valeur: Label = carte.find_child("ValeurPV", true, false)
	_egal(valeur.text, "12/30", "Les PV s'affichent comme avant")
	var position: Label = carte.find_child("LabelPos", true, false)
	_egal(position.text, "#2", "Le rang aussi")

	# Un personnage mort reste grisé, états compris
	perso.pv_actuels = 0
	carte.actualiser(perso, 1)
	_egal(carte.modulate, Color(0.4, 0.4, 0.4), "Un mort est grisé")

	remove_child(carte)
	carte.free()
	_fin("Les états s'affichent sur la carte de héros")


## ==============================================================================
## 5. UNE CAPACITÉ QUI INFLIGE UN ÉTAT (le lien avec le combat)
## ==============================================================================

func test_capacite_qui_inflige_un_etat() -> void:
	_debut("Une capacité peut infliger un état")

	# Le script de l'écran de combat sans sa scène : seule la fonction de pose est appelée,
	# comme le fait test_journal_de_combat pour la mise en forme du journal.
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var cible := _creer_perso("Gobelin")

	var morsure := FicheCapacite.new()
	morsure.nom = "Morsure venimeuse"
	# ⭐⭐⭐⭐⭐ L'ÉTAT DE LA CAPACITÉ SE RANGE DANS UN EFFET (5 janv. 2027) : le champ `statut_inflige` a été
	# RETIRÉ — c'est un effet de type STATUT, rangé dans `effets_hit`, que `FicheCapacite.get_etat_pose` relit.
	var pose_du_venin := EffetCapacite.new()
	pose_du_venin.type = GameConstants.Effect.STATUT
	pose_du_venin.statuts_infliges = PackedStringArray(["poison"])
	morsure.effets_hit.append(pose_du_venin)
	var phrase: String = ecran.appliquer_statut_de_capacite(cible, morsure)
	_verifier(cible.a_le_statut("poison"), "La cible est empoisonnée")
	_verifier(phrase.contains("Poison"), "Le journal l'annonce : %s" % phrase)

	# Sans état à infliger, il ne se passe rien
	var coup := FicheCapacite.new()
	coup.nom = "Coup de griffe"
	_egal(ecran.appliquer_statut_de_capacite(cible, coup), "", "Aucun état, aucun message")
	_egal(ecran.appliquer_statut_de_capacite(null, morsure), "", "Une cible nulle est ignorée")
	_egal(ecran.appliquer_statut_de_capacite(cible, null), "", "Une capacité nulle aussi")

	# Un identifiant absent du catalogue est une erreur de données : on le dit, sans planter
	var douteux := FicheCapacite.new()
	douteux.nom = "Sortilège douteux"
	var pose_douteuse := EffetCapacite.new()
	pose_douteuse.type = GameConstants.Effect.STATUT
	pose_douteuse.statuts_infliges = PackedStringArray(["pas_au_catalogue"])
	douteux.effets_hit.append(pose_douteuse)
	var message: String = ecran.appliquer_statut_de_capacite(cible, douteux)
	_verifier(message.contains("inconnu"), "Un état inconnu est signalé : %s" % message)
	_verifier(not cible.a_le_statut("pas_au_catalogue"), "…et rien n'est posé")

	ecran.free()
	_fin("Une capacité peut infliger un état")


## ==============================================================================
## 6. LES DÉGÂTS D'UN EFFET QUI DURE SONT TIRÉS À CHAQUE TOUR
## ==============================================================================

func test_degats_variables_par_tour() -> void:
	_debut("Les dégâts d'un effet qui dure sont tirés à chaque tour")

	var cobaye := _creer_perso("Cobaye", 5000)
	var hemorragie := EffetCapacite.new()
	hemorragie.type = GameConstants.Effect.DAMAGE
	hemorragie.cible_stat = GameConstants.EffectTarget.HP
	hemorragie.formule = "1d100"
	hemorragie.declencher_chaque_tour = true
	hemorragie.type_degats = GameConstants.TypeDegats.POISON
	cobaye.ajouter_etat("Hémorragie", hemorragie, 0, 40)

	var valeurs := {}
	for i in range(30):
		var avant := cobaye.pv_actuels
		cobaye.traiter_debut_tour()
		valeurs[avant - cobaye.pv_actuels] = true

	_verifier(
		valeurs.size() > 1,
		"Trente tours ne font pas toujours le même nombre de dégâts (%d valeurs différentes)" % valeurs.size()
	)
	_verifier(not valeurs.has(0), "Chaque tour fait au moins 1 dégât (%s)" % str(valeurs.keys()))

	# Une formule FIXE, elle, ne bouge pas : le choix est dans la donnée, pas dans le moteur
	var fixe := _creer_perso("Fixé", 100)
	var brulure := EffetCapacite.new()
	brulure.type = GameConstants.Effect.DAMAGE
	brulure.cible_stat = GameConstants.EffectTarget.HP
	brulure.formule = "5"
	brulure.declencher_chaque_tour = true
	fixe.ajouter_etat("Brûlure constante", brulure, 0, 10)

	var avant := fixe.pv_actuels
	fixe.traiter_debut_tour()
	_egal(avant - fixe.pv_actuels, 5, "Une formule fixe fait toujours la même chose")
	fixe.traiter_debut_tour()
	_egal(avant - fixe.pv_actuels, 10, "…et encore, tour après tour")

	# Ce qui dure se lit avec sa formule, pas avec un chiffre qui serait faux au tour suivant
	_verifier(
		Statuts.get_statut("poison").get_resume().contains("1d3 dégâts par tour"),
		"Le résumé annonce la formule : %s" % Statuts.get_statut("poison").get_resume()
	)

	_fin("Les dégâts d'un effet qui dure sont tirés à chaque tour")


## ==============================================================================
## 7. LES ÉTATS SURVIVENT À UNE SAUVEGARDE
## ==============================================================================

func test_etats_sauvegardes() -> void:
	_debut("Les états en cours partent dans la sauvegarde et en reviennent")

	var perso := _creer_perso("Ragnar")
	perso.appliquer_statut("poison")
	perso.appliquer_statut("blessing")
	# Un buff qui ne vient PAS du catalogue (un sort lancé au camp) doit survivre aussi
	var protection := EffetCapacite.new()
	protection.type = GameConstants.Effect.BOOST
	protection.cible_stat = GameConstants.EffectTarget.AC
	protection.formule = "3"
	perso.ajouter_etat("Protection du camp", protection, 3, 999)
	# La fatigue pose ses malus dans les mêmes états : ils sont DÉRIVÉS, donc jamais sauvés
	perso.fatigue = Fatigue.SEUIL_FATIGUE + 10
	Fatigue.rafraichir(perso)
	_verifier("Fatigue" in _noms_des_etats(perso), "La fatigue a bien posé ses malus")

	_egal(perso.synchroniser_etats(), 3, "Trois états à sauvegarder (la fatigue ne compte pas)")
	for entree in perso.etats_sauvegardes:
		_verifier(str(entree.get("nom", "")) != Fatigue.SOURCE, "La fatigue n'est pas dans le miroir")
	var entree_poison := {}
	for entree in perso.etats_sauvegardes:
		if str(entree.get("statut", "")) == "poison":
			entree_poison = entree
	_egal(
		entree_poison.get("effet"), null,
		"Un état du catalogue ne stocke que son identifiant (une retouche du catalogue vaudra pour les vieilles sauvegardes)"
	)
	_egal(entree_poison.get("tours"), Statuts.get_statut("poison").duree_tours, "…et ses tours restants")

	# On simule le rechargement : la mémoire est vidée, puis reconstruite depuis le miroir
	perso.etats_actifs.clear()
	_egal(perso.restaurer_etats(), 3, "Les trois états sont reposés")
	_verifier(perso.a_le_statut("poison"), "Le poison est de retour")
	_verifier(perso.a_le_statut("blessing"), "…la bénédiction aussi")
	var noms := _noms_des_etats(perso)
	_verifier("Protection du camp" in noms, "Le buff hors catalogue est revenu tel quel : %s" % str(noms))
	_verifier(Fatigue.SOURCE not in noms, "…et la fatigue n'est pas revenue par la sauvegarde")

	# La fatigue, elle, se repose depuis son compteur, une seule fois
	Fatigue.rafraichir(perso)
	var malus_fatigue := 0
	for nom in _noms_des_etats(perso):
		if nom == Fatigue.SOURCE:
			malus_fatigue += 1
	_egal(malus_fatigue, 1, "La fatigue se repose depuis le compteur, sans doublon")

	# Bout en bout : la sauvegarde de partie puis le rechargement, par le disque
	_isoler_sauvegardes()
	var sauve := _creer_perso("Sauvé")
	sauve.appliquer_statut("poison")
	# Un état HORS catalogue part avec son effet : c'est ce qui valide la sérialisation
	# d'une Resource dans le dictionnaire du miroir.
	var talisman := EffetCapacite.new()
	talisman.type = GameConstants.Effect.BOOST
	talisman.cible_stat = GameConstants.EffectTarget.ALL_SAVES
	talisman.formule = "2"
	sauve.ajouter_etat("Talisman", talisman, 2, 999)
	var equipe := GameState.creer_equipe("Les Empoisonnés")
	GameState.ajouter_membre(equipe, sauve)
	GameState.definir_equipe_active(equipe)
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et se recharge")

	var retrouve := 0
	for membre in GameState.equipe_active.membres if GameState.equipe_active != null else []:
		if membre != null and membre.nom == "Sauvé":
			retrouve += 1
			_verifier(membre.a_le_statut("poison"), "Le poison a survécu au voyage par le disque")
			var tours_du_poison := -1
			for entree in membre.get_effets_actifs():
				if str(entree.nom) == "Poison":
					tours_du_poison = int(entree.tours_restants)
			_egal(
				tours_du_poison, Statuts.get_statut("poison").duree_tours,
				"…avec ses tours restants intacts"
			)
			_verifier(
				"Talisman" in _noms_des_etats(membre),
				"L'état hors catalogue aussi, avec son effet : %s" % str(_noms_des_etats(membre))
			)
			_egal(membre.get_stat_totale("volonte"), 2, "…et son bonus est bien actif")
	_egal(retrouve, 1, "Le personnage est bien revenu")
	_rendre_les_sauvegardes()

	_fin("Les états en cours partent dans la sauvegarde et en reviennent")


## ==============================================================================
## 8. LES DÉGÂTS PAR TOUR TRAVERSENT LES DÉFENSES
## ==============================================================================

## Pose une brûlure à formule FIXE : les calculs du test sont alors lisibles.
func _poser_brulure(perso: FicheEntite, formule: String = "4") -> void:
	var brulure := EffetCapacite.new()
	brulure.type = GameConstants.Effect.DAMAGE
	brulure.cible_stat = GameConstants.EffectTarget.HP
	brulure.formule = formule
	brulure.declencher_chaque_tour = true
	brulure.type_degats = GameConstants.TypeDegats.FEU
	perso.ajouter_etat("Brûlure", brulure, int(formule), 5)


func test_mitigation_des_degats_par_tour() -> void:
	_debut("Un effet qui dure subit les résistances, et nourrit la cible au-delà de 100 %")

	var ordinaire := _creer_perso("Ordinaire", 1000)
	var resistant := _creer_perso("Résistant", 1000)
	resistant.resistances[GameConstants.TypeDegats.FEU] = 50
	var immunise := _creer_perso("Immunisé", 1000)
	immunise.resistances[GameConstants.TypeDegats.FEU] = 100
	var buveur := _creer_perso("Buveur", 1000)
	buveur.resistances[GameConstants.TypeDegats.FEU] = 200
	buveur.pv_actuels = 900 # blessé : l'absorption doit se voir

	for cobaye in [ordinaire, resistant, immunise, buveur]:
		_poser_brulure(cobaye)
		cobaye.traiter_debut_tour()

	_egal(ordinaire.pv_actuels, 996, "Sans défense, la brûlure fait ses 4 dégâts")
	_egal(resistant.pv_actuels, 998, "50 % de résistance : 4 devient 2")
	_egal(immunise.pv_actuels, 1000, "100 % de résistance : la brûlure ne fait rien")
	_egal(buveur.pv_actuels, 904, "200 % de résistance : les 4 dégâts deviennent 4 PV rendus")

	# Le journal dit ce qui s'est vraiment passé, pas la formule brute
	var ordinaire_2 := _creer_perso("Ordinaire 2", 1000)
	_poser_brulure(ordinaire_2)
	var logs := ordinaire_2.traiter_debut_tour()
	_verifier(
		not logs.is_empty() and str(logs[0]).contains("Brûlure"),
		"Le journal nomme l'état : %s" % str(logs)
	)
	var immunise_2 := _creer_perso("Immunisé 2", 1000)
	immunise_2.resistances[GameConstants.TypeDegats.FEU] = 100
	_poser_brulure(immunise_2)
	var logs_immunise := immunise_2.traiter_debut_tour()
	_verifier(
		not logs_immunise.is_empty() and str(logs_immunise[0]).contains("aucun dégât"),
		"…et explique une immunité : %s" % str(logs_immunise)
	)

	# Un autre élément n'est pas concerné : la résistance au feu n'arrête pas le poison
	var empoisonne := _creer_perso("Empoisonné", 1000)
	empoisonne.resistances[GameConstants.TypeDegats.FEU] = 100
	empoisonne.appliquer_statut("poison")
	var pv_avant := empoisonne.pv_actuels
	empoisonne.traiter_debut_tour()
	_verifier(empoisonne.pv_actuels < pv_avant, "Le feu ne protège pas du poison")

	_fin("Un effet qui dure subit les résistances, et nourrit au-delà de 100 %")


## ==============================================================================
## 9. UN ÉTAT QUI BLOQUE FAIT PERDRE LE TOUR
## ==============================================================================

func test_blocage_du_tour() -> void:
	_debut("Un état qui bloque fait perdre le tour, sans épargner les dégâts")

	var perso := _creer_perso("Figé", 50)
	_egal(perso.get_raison_blocage(), "", "Au départ, rien ne bloque")
	perso.appliquer_statut("paralysis")
	_egal(perso.get_raison_blocage(), "Paralysie", "La paralysie dit son nom")
	_verifier(perso.est_incapable_d_agir(), "…et empêche d'agir")

	# Le tour est sauté, mais les dégâts par tour continuent : paralysé n'est pas à l'abri
	var morsure := EffetCapacite.new()
	morsure.type = GameConstants.Effect.DAMAGE
	morsure.cible_stat = GameConstants.EffectTarget.HP
	morsure.formule = "3"
	morsure.declencher_chaque_tour = true
	perso.ajouter_etat("Morsure", morsure, 3, 3)
	var pv_avant := perso.pv_actuels
	perso.traiter_debut_tour()
	_egal(pv_avant - perso.pv_actuels, 3, "Les dégâts de la morsure comptent quand même")

	# Le portier du combat (le script seul, sans sa scène) écarte les paralysés
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	_verifier(not ecran._peut_planifier(perso), "L'écran ne demande pas d'ordre à un paralysé")
	_verifier(ecran._peut_planifier(_creer_perso("Valide")), "…mais il le demande aux autres")
	_verifier(not ecran._peut_planifier(null), "Une fiche nulle est ignorée")

	var mort := _creer_perso("Tombé")
	mort.pv_actuels = 0
	_verifier(not ecran._peut_planifier(mort), "Un mort ne planifie rien non plus")

	# Délivré, on repart
	perso.retirer_statut("paralysis")
	_egal(perso.get_raison_blocage(), "", "Délivré, on agit de nouveau")
	_verifier(ecran._peut_planifier(perso), "…et l'écran redemande ses ordres")

	# Un état qui ne bloque pas n'empêche rien
	var beni := _creer_perso("Béni")
	beni.appliquer_statut("blessing")
	_egal(beni.get_raison_blocage(), "", "Une bénédiction ne bloque pas")
	_verifier(ecran._peut_planifier(beni), "…et on planifie normalement")

	ecran.free()
	_fin("Un état qui bloque fait perdre le tour, sans épargner les dégâts")


## ==============================================================================
## 10. L'ARME INFLIGE UN ÉTAT (le venin de l'araignée)
## ==============================================================================

func test_arme_qui_inflige_un_etat() -> void:
	_debut("Une arme peut infliger un état : le venin vient de la donnée")

	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var cible := _creer_perso("Aventurier", 40)

	# Une araignée montée ICI, montre en main : le venin vient de l'ARME (son `statut_inflige`),
	# sans une ligne de code qui reconnaîtrait l'araignée. L'étage de démonstration du donjon
	# monte la même bête de la même façon.
	var crocs := FicheItem.new()
	crocs.id = "crocs_venimeux"
	crocs.nom = "Crocs venimeux"
	crocs.emplacement = GameConstants.SlotType.MAIN_D
	crocs.statut_inflige = "poison"
	var araignee := _creer_perso("Araignée géante", 7)
	_verifier(araignee.equiper_item(crocs)["succes"], "Elle attaque avec une arme")
	var arme := araignee.get_arme_equipee()
	_verifier(arme != null, "…qui est bien tenue")
	if arme != null:
		_egal(arme.statut_inflige, "poison", "…et qui porte du venin")

	# Une bête sans arme peut empoisonner elle aussi : la donnée vit alors sur sa fiche
	var rat := _creer_perso("Rat malade")
	rat.statut_inflige = "weaken"
	var ratte := _creer_perso("Rate")
	var morsure := ResultatAttaque.new()
	morsure.issue = ResultatAttaque.Issue.TOUCHE
	_verifier(
		ecran.appliquer_statut_d_attaque(rat, ratte, morsure).contains(Statuts.get_nom("weaken")),
		"Une attaque naturelle peut aussi porter un état"
	)
	_verifier(ratte.a_le_statut("weaken"), "…et l'état est bien posé")

	# Un coup qui touche empoisonne
	var touche := ResultatAttaque.new()
	touche.issue = ResultatAttaque.Issue.TOUCHE
	var phrase: String = ecran.appliquer_statut_d_attaque(araignee, cible, touche)
	_verifier(cible.a_le_statut("poison"), "La morsure empoisonne : %s" % phrase)
	_verifier(phrase.contains("Poison"), "Le journal l'annonce : %s" % phrase)

	# Un coup raté, non ; un mort non plus
	var rate := ResultatAttaque.new()
	_egal(
		ecran.appliquer_statut_d_attaque(araignee, _creer_perso("Intact"), rate), "",
		"Un coup raté n'empoisonne pas"
	)
	var cadavre := _creer_perso("Tombé")
	cadavre.pv_actuels = 0
	_egal(ecran.appliquer_statut_d_attaque(araignee, cadavre, touche), "", "On n'empoisonne pas un mort")

	# Une arme ordinaire n'inflige rien — montée ici, car le sujet est l'ARME, pas le catalogue.
	var bras := _creer_perso("Bras")
	var epee := FicheItem.new()
	epee.nom = "Épée ordinaire"
	epee.emplacement = GameConstants.SlotType.MAIN_D
	epee.effet_type = GameConstants.TypeDegats.TRANCHANT
	epee.effet_value = "1d6"
	_verifier(bras.equiper_item(epee)["succes"], "Le bras s'arme d'une épée ordinaire")
	_egal(
		ecran.appliquer_statut_d_attaque(bras, _creer_perso("Indemne"), touche), "",
		"Une épée ordinaire n'inflige aucun état"
	)

	# Un identifiant absent du catalogue est une erreur de données : on le signale sans planter
	var douteuse := FicheItem.new()
	douteuse.nom = "Lame douteuse"
	douteuse.emplacement = GameConstants.SlotType.MAIN_D
	douteuse.statut_inflige = "pas_au_catalogue"
	var bras_douteux := _creer_perso("Douteux")
	bras_douteux.equiper_item(douteuse)
	_verifier(bras_douteux.get_arme_equipee() != null, "La lame douteuse est bien en main")
	_verifier(
		ecran.appliquer_statut_d_attaque(bras_douteux, _creer_perso("Curieux"), touche).contains("inconnu"),
		"Un état inconnu est signalé, pas appliqué"
	)

	ecran.free()
	_fin("Une arme peut infliger un état : le venin vient de la donnée")


## ==============================================================================
## 11. L'ÉTAT PREND LES VALEURS DE SA SOURCE (l'élément et la quantité)
## ==============================================================================

func test_l_etat_prend_les_valeurs_de_sa_source() -> void:
	_debut("Un état peut prendre la formule et l'élément de sa source")

	# 1. LE MOTEUR : une source qui annonce un effet QUI DURE décrit les dégâts par tour de l'état.
	# C'est ce qui rend une « morsure glaciale » possible : elle n'est pas le 1d3 du catalogue.
	var morsure := EffetCapacite.new()
	morsure.type = GameConstants.Effect.DAMAGE
	morsure.cible_stat = GameConstants.EffectTarget.HP
	morsure.formule = "1d6"
	morsure.type_degats = GameConstants.TypeDegats.FROID
	morsure.declencher_chaque_tour = true

	var gele := _creer_perso("Gelé", 200)
	gele.appliquer_statut("ongoing", -1, "Morsure glaciale", morsure)
	_verifier(gele.a_le_statut("ongoing"), "L'état est posé")
	_egal(gele.etats_actifs[0].effet.formule, "1d6", "…avec la formule de la source")
	_egal(
		gele.etats_actifs[0].effet.type_degats, GameConstants.TypeDegats.FROID,
		"…et son élément : c'est du FROID, pas du contondant"
	)

	# ⚠️ L'effet du catalogue est PARTAGÉ par tout le jeu : il doit être copié, jamais retouché,
	# sinon la première morsure glaciale changerait l'état pour tout le monde.
	_egal(
		Statuts.get_statut("ongoing").effets[0].formule, "1d3",
		"Le catalogue garde sa formule"
	)
	_egal(
		Statuts.get_statut("ongoing").effets[0].type_degats, GameConstants.TypeDegats.CONTONDANT,
		"…et son élément"
	)

	# L'élément SERT vraiment : la même morsure ne fait rien à qui encaisse le froid à 100 %.
	var avant := gele.pv_actuels
	gele.traiter_debut_tour()
	_verifier(gele.pv_actuels < avant, "Sans résistance, le froid mord")

	var resistant := _creer_perso("Élémentaire de glace", 200)
	resistant.resistances[GameConstants.TypeDegats.FROID] = 100
	resistant.appliquer_statut("ongoing", -1, "Morsure glaciale", morsure)
	var pv_avant := resistant.pv_actuels
	resistant.traiter_debut_tour()
	_egal(
		resistant.pv_actuels, pv_avant,
		"Une cible qui encaisse le froid à 100 %% n'encaisse rien"
	)

	# Une source qui n'annonce PAS d'effet par tour ne dit rien de l'état (un rider de 5e dont les
	# dés sont ceux du COUP) : l'état garde ses valeurs, un « 0 » dégât ne l'annule pas.
	var rider := EffetCapacite.new()
	rider.type = GameConstants.Effect.DAMAGE
	rider.cible_stat = GameConstants.EffectTarget.HP
	rider.formule = "0"
	rider.type_degats = GameConstants.TypeDegats.NECROTIQUE
	var intact := _creer_perso("Intact", 200)
	intact.appliquer_statut("poison", -1, "Morsure venimeuse", rider)
	_egal(intact.etats_actifs[0].effet.formule, "1d3", "Un rider sans effet par tour ne touche pas au poison")

	# 2. LE CHEMIN DES ARMES : une arme qui annonce un effet QUI DURE décrit l'état qu'elle inflige.
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var crocs := FicheItem.new()
	crocs.id = "crocs_de_givre"
	crocs.nom = "Crocs de givre"
	crocs.emplacement = GameConstants.SlotType.MAIN_D
	crocs.statut_inflige = "ongoing"
	crocs.effet_value = "1d6"
	crocs.effet_type = GameConstants.TypeDegats.FROID
	crocs.duration_type = GameConstants.EffectDuration.ROUNDS
	crocs.duration_value = "3"
	var loup := _creer_perso("Loup des neiges")
	_verifier(loup.equiper_item(crocs)["succes"], "Le loup attaque avec ses crocs")

	var touche := ResultatAttaque.new()
	touche.issue = ResultatAttaque.Issue.TOUCHE
	var voyageur := _creer_perso("Voyageur", 200)
	_verifier(
		ecran.appliquer_statut_d_attaque(loup, voyageur, touche).contains("Dégâts continus"),
		"La morsure pose son état"
	)
	_egal(voyageur.etats_actifs[0].effet.formule, "1d6", "L'état porte la formule de l'ARME")
	_egal(
		voyageur.etats_actifs[0].effet.type_degats, GameConstants.TypeDegats.FROID,
		"…et son élément"
	)
	_egal(voyageur.etats_actifs[0].tours_restants, 3, "…et la durée annoncée par l'arme")

	# Et une arme qui n'annonce rien de durable (le défaut, INSTANT) laisse l'état à son catalogue :
	# son `effet_value` est la force de son COUP, pas celle de son venin.
	var dague := FicheItem.new()
	dague.id = "dague_empoisonnee"
	dague.nom = "Dague empoisonnée"
	dague.emplacement = GameConstants.SlotType.MAIN_D
	dague.statut_inflige = "poison"
	dague.effet_value = "1d4"
	var assassin := _creer_perso("Assassin")
	_verifier(assassin.equiper_item(dague)["succes"], "L'assassin tient sa dague")
	var malchanceux := _creer_perso("Malchanceux", 200)
	ecran.appliquer_statut_d_attaque(assassin, malchanceux, touche)
	_egal(
		malchanceux.etats_actifs[0].effet.formule, "1d3",
		"Sans durée annoncée, le poison reste celui du catalogue"
	)

	ecran.free()
	_fin("Un état peut prendre la formule et l'élément de sa source")


## ==============================================================================
## 7. LA MALADIE QUI RONGE (l'effet CURSE qui se déclenche à chaque tour)
## ==============================================================================

func test_la_maladie_ronge() -> void:
	_debut("Une maladie retire des points à chaque tour, et les rend quand on la soigne")

	var perso := _creer_perso("Ragnar")
	perso.force = 16

	# Le CATALOGUE décide ce qu'elle ronge : ici la Force, en malédiction, à chaque tour.
	var statut := Statuts.get_statut("disease")
	_verifier(statut != null, "Le catalogue a une maladie")
	if statut == null:
		_fin("Une maladie retire des points à chaque tour, et les rend quand on la soigne")
		return
	# ⚠️ Le jet du tic rendrait ce test instable : on le coupe, et on le rendra en partant.
	var resistance := _sans_resistance(statut)
	_egal(statut.effets.size(), 1, "…avec un seul effet")
	var effet: EffetCapacite = statut.effets[0]
	_egal(effet.cible_stat, GameConstants.EffectTarget.FOR, "…qui ronge la Force")
	_egal(effet.type, GameConstants.Effect.CURSE, "…en malédiction, pas en dégâts")
	_verifier(effet.declencher_chaque_tour, "…et se déclenche à chaque tour")

	_egal(perso.get_stat_totale("force"), 16, "Force de départ")

	# ⭐ LA MALADIE SE COMPTE EN HEURES, PAS EN ROULEAUX : c'est le CATALOGUE qui dit sa période et
	# sa durée (le test ne fait que les lire), et une journée de donjon ne la soigne pas.
	_verifier(statut.periode_heures > 0.0, "Le catalogue donne une PÉRIODE en heures")
	_verifier(
		statut.duree_heures > statut.periode_heures,
		"…et une durée de plusieurs périodes"
	)

	perso.appliquer_statut("disease")
	_egal(perso.get_stat_totale("force"), 16, "Elle ne ronge PAS à la pose : elle attend sa période")
	_egal(perso.pv_actuels, 30, "Elle ne touche pas les PV — ce n'est pas un poison")

	# Un combat ne l'use pas : trois tours passent, la Force est intacte et la maladie est là.
	for tour in range(3):
		perso.traiter_debut_tour()
	_egal(perso.get_stat_totale("force"), 16, "Trois tours de combat ne la font pas ronger")
	_verifier(perso.a_le_statut("disease"), "…et elle est toujours en place")

	# Juste avant la période : rien. La période écoulée : le premier point tombe.
	perso.avancer_le_temps(statut.periode_heures - 1.0)
	_egal(perso.get_stat_totale("force"), 16, "Une heure avant l'échéance, rien ne bouge")
	perso.avancer_le_temps(1.0)
	var apres_tic := perso.get_stat_totale("force")
	_verifier(apres_tic < 16, "La période écoulée, elle ronge : %d" % apres_tic)
	_verifier(apres_tic >= 13, "…de 1d3 au plus : %d" % apres_tic)

	# ⭐ UNE LONGUE ÉCHÉANCE RONGE PLUSIEURS FOIS : deux périodes d'un coup (une nuit, un voyage).
	perso.avancer_le_temps(statut.periode_heures * 2.0)
	var apres_trois := perso.get_stat_totale("force")
	_verifier(
		apres_trois <= apres_tic - 2,
		"Deux périodes rongent deux fois : %d puis %d" % [apres_tic, apres_trois]
	)
	_verifier(apres_trois >= apres_tic - 6, "…au plus de 2d3 : %d" % apres_trois)
	_egal(perso.pv_actuels, 30, "Toujours aucun PV perdu")

	# ⭐ CE QU'ELLE A RONGÉ APPARTIENT À L'ÉTAT : le soigner rend tout.
	_egal(perso.retirer_statut("disease"), 1, "La maladie se retire d'un coup")
	_egal(perso.get_stat_totale("force"), 16, "Soignée, la Force revient entière")

	_rendre_la_resistance(statut, resistance)
	_fin("Une maladie retire des points à chaque tour, et les rend quand on la soigne")


func test_ce_qui_frappe_une_reserve_ne_pese_sur_aucun_total() -> void:
	_debut("Un état qui frappe une réserve ne pèse sur aucun total")

	# ⚠️ La contrepartie de la maladie : un POISON se déclenche à chaque tour lui aussi, mais il
	# frappe les PV — il n'a donc rien à faire dans un total qu'on lit hors combat.
	var perso := _creer_perso("Ragnar")
	perso.force = 16
	perso.appliquer_statut("poison")
	_egal(perso.get_stat_totale("force"), 16, "Le poison ne touche aucune caractéristique")
	_egal(perso.get_stat_totale("degats"), 0, "…ni le bonus aux dégâts")
	_egal(perso.pv_actuels, 30, "…et il ne frappe pas avant le tour")

	var logs := perso.traiter_debut_tour()
	_verifier(not logs.is_empty(), "…mais il frappe bien au tour suivant")
	_verifier(perso.pv_actuels < 30, "…sur les PV")

	_fin("Un état qui frappe une réserve ne pèse sur aucun total")


## ==============================================================================
## 8. DEUX MALADIES : CE QUI SE CUMULE ET CE QUI NE SE CUMULE PAS
## ==============================================================================

## Un effet qui ronge une caractéristique À CHAQUE TOUR : c'est la forme d'une maladie (voir
## l'entrée « disease » du catalogue et FicheEntite.traiter_debut_tour).
func _effet_par_tour(cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.CURSE
	effet.cible_stat = cible
	effet.formule = formule
	effet.declencher_chaque_tour = true
	effet.duree_tours = 8
	return effet


func test_deux_maladies_sur_deux_statistiques() -> void:
	_debut("Deux maladies rongent chacune la sienne, et se cumulent")

	var perso := _creer_perso("Ragnar")
	perso.force = 16
	perso.intelligence = 14
	_egal(perso.get_stat_totale("force"), 16, "Force de départ")
	_egal(perso.get_stat_totale("intelligence"), 14, "Intelligence de départ")

	# Deux SOURCES distinctes, chacune son état : c'est la forme que prend un pouvoir de monstre.
	perso.ajouter_etat("Fièvre", _effet_par_tour(GameConstants.EffectTarget.FOR, "1d3"), 3, 8, "fievre")
	perso.ajouter_etat("Folie", _effet_par_tour(GameConstants.EffectTarget.INT, "1"), 1, 8, "folie")

	var force_apres := perso.get_stat_totale("force")
	_verifier(force_apres < 16, "La fièvre ronge la Force : %d" % force_apres)
	_egal(perso.get_stat_totale("intelligence"), 13, "La folie ronge l'Intelligence : 14 − 1")

	# ⭐ ELLES SE CUMULENT : chacune ronge SA statistique, aucune ne chasse l'autre — c'est
	# « le plus fort » qui vaut PAR VALEUR, et deux valeurs différentes ne se rencontrent jamais.
	perso.traiter_debut_tour()
	_verifier(perso.get_stat_totale("force") < force_apres, "La fièvre continue de ronger")
	_egal(perso.get_stat_totale("intelligence"), 12, "…et la folie aussi : 14 − 2")

	# ⭐ ET SOIGNER L'UNE NE REND PAS CE QUE L'AUTRE A PRIS : ce qui est rongé appartient à l'état.
	_egal(perso.retirer_statut("fievre"), 1, "On soigne la fièvre")
	_egal(perso.get_stat_totale("force"), 16, "La Force revient entière")
	_egal(perso.get_stat_totale("intelligence"), 12, "…sans toucher à ce que la folie a pris")

	_fin("Deux maladies rongent chacune la sienne, et se cumulent")


func test_une_maladie_a_deux_effets() -> void:
	_debut("Une maladie porte une LISTE d'effets : elle peut en ronger deux")

	# On éprouve ici la forme du catalogue : un état déclare une liste d'effets, et chacun devient
	# sa propre entrée. On prête donc un second effet à la maladie du catalogue, puis on la remet
	# EXACTEMENT comme elle était — on ne laisse jamais une donnée partagée retouchée.
	var statut := Statuts.get_statut("disease")
	_verifier(statut != null, "La maladie est au catalogue")
	if statut == null:
		_fin("Une maladie porte une LISTE d'effets : elle peut en ronger deux")
		return
	var effets_avant := statut.effets
	var effets: Array[EffetCapacite] = []
	effets.append_array(statut.effets)
	effets.append(_effet_par_tour(GameConstants.EffectTarget.INT, "1"))
	statut.effets = effets
	# ⚠️ Le jet du tic rendrait ce test instable : on le coupe, et on le rendra en partant.
	var resistance := _sans_resistance(statut)

	var perso := _creer_perso("Ragnar")
	perso.force = 16
	perso.intelligence = 14
	perso.appliquer_statut("disease")
	_egal(perso.get_stat_totale("force"), 16, "Elle ne ronge PAS à la pose")
	_egal(perso.get_stat_totale("intelligence"), 14, "…ni sur la seconde statistique")
	_egal(perso.pv_actuels, 30, "Elle ne touche pas les PV — ce n'est pas un poison")

	# ⭐ ELLE SE COMPTE EN HEURES : un tour de combat ne la fait pas ronger, sa PÉRIODE si.
	for tour in range(3):
		perso.traiter_debut_tour()
	_egal(perso.get_stat_totale("force"), 16, "Trois tours de combat ne la font pas ronger")
	_egal(perso.get_stat_totale("intelligence"), 14, "…et la folie attend aussi son heure")
	var periode := float(Statuts.get_statut("disease").periode_heures)
	perso.avancer_le_temps(periode)
	_verifier(perso.get_stat_totale("force") < 16, "La période écoulée, elle ronge la Force")
	_egal(perso.get_stat_totale("intelligence"), 13, "…et l'Intelligence, du même tic")

	# ⭐ UNE SEULE MALADIE, UN SEUL SOIN : ses deux entrées portent le même identifiant, donc elles
	# tombent ensemble — c'est ce qui rend le remède possible sans en oublier la moitié.
	_egal(perso.retirer_statut("disease"), 2, "Le soin lève l'état ENTIER (ses deux entrées)")
	_egal(perso.get_stat_totale("force"), 16, "La Force revient")
	_egal(perso.get_stat_totale("intelligence"), 14, "…et l'Intelligence aussi")

	statut.effets = effets_avant
	_rendre_la_resistance(statut, resistance)
	_fin("Une maladie porte une LISTE d'effets : elle peut en ronger deux")


## ==============================================================================
## 9. UNE CARACTÉRISTIQUE À ZÉRO TUE
## ==============================================================================

func test_une_caracteristique_a_zero_tue() -> void:
	_debut("Une caractéristique tombée à zéro emporte la victime")

	# 1. Un malus qui la vide d'un coup — la forme d'une malédiction lancée en combat.
	# ⚠️⚠️ CE QUI SE MESURE, C'EST LA CHUTE, PAS LA VALEUR D'UN CADAVRE (24 déc. 2026, mesuré) : la mort
	# REMPLACE la liste des états par l'entrée « Mort » (`etats_actifs[0]` = { "nom": "Mort", "statut":
	# "dead" }), et `get_stat_totale` rend alors la caractéristique de base — un mort n'a plus de
	# malédiction à porter. L'essai réclamait « 0 » APRÈS la mort et tombait pour cette seule raison : on
	# éprouve donc la morsure sur un survivant, puis la chute elle-même.
	var survivant := _creer_perso("Survivant")
	survivant.force = 10
	var malus := EffetCapacite.new()
	malus.type = GameConstants.Effect.CURSE
	malus.cible_stat = GameConstants.EffectTarget.FOR
	malus.formule = "4"
	malus.duree_tours = 6
	survivant.ajouter_etat("Malédiction", malus, 4, 6)
	_egal(survivant.get_stat_totale("force"), 6, "La malédiction retire bien ses quatre points")
	_verifier(survivant.est_vivant(), "…et elle laisse vivre qui a de la marge")

	var perso := _creer_perso("Ragnar")
	perso.force = 4
	perso.ajouter_etat("Malédiction", malus, 4, 6)
	_verifier(not perso.est_vivant(), "La même malédiction emporte qui n'a que quatre points de Force")
	_egal(perso.pv_actuels, 0, "Ses PV sont à zéro")
	_verifier(perso.a_le_statut("dead"), "L'état « Mort » la NOMME (c'est ce que lit le jeu)")

	# On ne tue pas un mort : la constatation est sans effet sur un corps, et le dit en silence.
	_egal(
		perso.verifier_mort_par_les_caracteristiques({}), "",
		"Un mort ne meurt pas deux fois"
	)

	# 2. Par la MALADIE elle-même, qui ronge par petits bouts : une Force faible n'y survit pas.
	#    ⚠️ Le jet du tic rendrait ce test instable : on le coupe, et on le rendra en partant.
	var resistance := _sans_resistance(Statuts.get_statut("disease"))
	var malade := _creer_perso("Malade")
	malade.force = 3
	malade.appliquer_statut("disease")
	var heures := 0.0
	var periode := float(Statuts.get_statut("disease").periode_heures)
	while malade.est_vivant() and heures < 72.0:
		malade.avancer_le_temps(periode)
		heures += periode
	_verifier(not malade.est_vivant(), "La maladie emporte une Force de 3 (en %.0f h)" % heures)
	_verifier(heures <= 72.0, "…avant la fin de ses trois jours : %.0f h" % heures)
	_rendre_la_resistance(Statuts.get_statut("disease"), resistance)

	# 3. ⭐ C'EST LA CHUTE QUI TUE, PAS LE ZÉRO : une fiche dont une caractéristique vaut zéro depuis
	#    toujours — un monstre qu'on n'a pas encore chiffré, une fiche de test — n'a pas « atteint »
	#    zéro, elle y était. Sans quoi poser n'importe quel état la tuerait sur-le-champ.
	var vierge := FicheEntite.new()
	vierge.nom = "Vierge"
	vierge.pv_max = 10
	vierge.pv_actuels = 10
	vierge.appliquer_statut("paralysis")
	_verifier(vierge.est_vivant(), "Une caractéristique à zéro depuis toujours ne tue pas")
	_verifier(vierge.a_le_statut("paralysis"), "…et l'état se pose normalement")

	# 4. Le d20 n'a pas les six mêmes caractéristiques : la règle lit celles du SYSTÈME, et une
	#    valeur d'un autre jeu laissée à zéro ne tue personne.
	var intact := _creer_perso("Intact")
	intact.force = 10
	intact.stat_9 = 0
	intact.ajouter_etat("Rien", null, 0, 6)
	_verifier(intact.est_vivant(), "Une réserve d'un autre jeu ne tue pas")
	_egal(intact.get_stat_totale("force"), 10, "…et la fiche reste entière")

	_fin("Une caractéristique tombée à zéro emporte la victime")


## ==============================================================================
## 10. LE JET QUI RÉSISTE AU TIC (il ne soigne pas : il laisse respirer la période)
## ==============================================================================

## Un état de FABRIQUE pour ce test : il ne vit que dans le processus de test (aucun fichier n'est
## touché) et il porte ce que l'on veut éprouver — un rythme en heures et un SEUIL de résistance. Il
## passe par les mêmes outils que le catalogue (`_creer`, `_effet`, `_ajouter`), sans quoi il ne
## serait pas un état comme les autres : c'est bien le catalogue que le moteur interroge.
func _etat_de_fabrique(id: String, seuil: int) -> Statut:
	Statuts.get_tous()
	var statut := Statuts._creer(id, "Maladie de fabrique", "FAB", GameConstants.States.DISEASE, false,
		"Un état de test.", 6, [
			Statuts._effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "1d3", true),
		], {
			"periode_heures": 6.0,
			"duree_heures": 72.0,
			"resiste_au_tic": true,
			"jet_seuil": seuil,
		})
	Statuts._ajouter(statut)
	return statut


func test_le_jet_qui_resiste_au_tic() -> void:
	_debut("Un état peut faire jouer un jet à chaque tic — réussir ne le soigne pas")

	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	# Trois seuils pour les trois issues : 1 (toujours réussi en d100, puisque 1d100 ≥ 1), 999 (jamais
	# atteignable) et 0 (« il n'y a rien à jouer »). Le seuil est en POURCENTAGE ici — en d20, c'est un
	# degré de difficulté, le même champ à l'autre échelle.
	var jamais := _etat_de_fabrique("fabrique_resiste", 1)
	var toujours := _etat_de_fabrique("fabrique_ronge", 999)
	var muet := _etat_de_fabrique("fabrique_sans_jet", 0)
	_verifier(jamais.resiste_au_tic, "Le seuil et l'intention viennent du catalogue")

	# 1. RÉUSSIR : le tic ne fait rien — et l'état RESTE. C'est tout le sens de la demande : un bon jet
	#    laisse respirer la période, il ne guérit pas la maladie.
	var chanceux := _creer_perso("Chanceux")
	chanceux.force = 16
	chanceux.appliquer_statut("fabrique_resiste")
	chanceux.avancer_le_temps(jamais.periode_heures)
	_egal(chanceux.get_stat_totale("force"), 16, "Le tic résisté ne retire rien")
	_egal(chanceux.etats_actifs[0].valeur, 0, "…et rien ne s'est accumulé")
	_verifier(chanceux.a_le_statut("fabrique_resiste"), "…l'état est TOUJOURS là : le jet ne soigne pas")

	# 2. …et il ne la LIBÈRE pas non plus : au début d'un tour de combat, la sauvegarde d'un état qui
	#    résiste à ses tics ne le dissipe jamais. Sans cette garde, les plus chanceux seraient guéris
	#    par une simple escarmouche.
	chanceux.tenter_sauvegardes_d_etats(ReglesD100.new())
	_verifier(chanceux.a_le_statut("fabrique_resiste"), "Un tour de combat ne la soigne pas non plus")

	# 3. Elle tient sa DURÉE, et finit donc par passer toute seule — sans avoir rien pris.
	chanceux.avancer_le_temps(jamais.duree_heures)
	_verifier(chanceux.etats_actifs.is_empty(), "L'échéance l'emporte au bout de sa durée")
	_egal(chanceux.get_stat_totale("force"), 16, "…sans avoir rien pris : trois jours de résistance")

	# 4. ÉCHOUER : le tic s'applique comme avant.
	var malchanceux := _creer_perso("Malchanceux")
	malchanceux.force = 16
	malchanceux.appliquer_statut("fabrique_ronge")
	var logs := malchanceux.avancer_le_temps(toujours.periode_heures)
	_verifier(malchanceux.get_stat_totale("force") < 16, "Le tic raté ronge la Force")
	_verifier(not str(logs).contains("résiste"), "…et le journal ne parle pas de résistance")

	# 5. SANS SEUIL, il n'y a rien à jouer : on ne résiste pas à ce qui ne se chiffre pas.
	var sans_jet := _creer_perso("Sans-jet")
	sans_jet.force = 16
	sans_jet.appliquer_statut("fabrique_sans_jet")
	sans_jet.avancer_le_temps(muet.periode_heures)
	_verifier(sans_jet.get_stat_totale("force") < 16, "Un seuil de 0 ne fait jouer aucun jet")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un état peut faire jouer un jet à chaque tic — réussir ne le soigne pas")
