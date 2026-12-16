extends Node
## L'INTRIGUE — le « STATE_PLOT » du classeur (voir GameConstants.States.PLOT, Resources/Statuts/plot.tres
## et FicheEntite.tomber_si_mort).
##
## LA RÈGLE, dans les mots de l'auteur (16 déc. 2026) : « STATE_PLOT est un bool qui quand il est true
## empêche de descendre sous les 1pv (donc de mourir avec des attaques standard, les boss étant immunisés
## aux attaques de mort instantanées type Bio/Destruction, etc...) pour les deux premières formes (pour leur
## assurer de se transformer en la forme suivante si jamais un coup surpuissant devait les tuer à la
## première ou deuxième phase !) ».
##
## ⚠️ CE QU'ON ÉPROUVE ICI, ET POURQUOI SI PEU DE CHOSES : la règle tient en une ligne, posée dans
## `tomber_si_mort` — le SEUL endroit où la mort s'inscrit dans une fiche. Ces tests surveillent donc moins
## le code que la RÈGLE elle-même : qu'aucun chemin de mort ne passe à côté, que la MORT SUBITE soit
## couverte comme la mort ordinaire (c'est le point de l'auteur : « Bio », « Destruction »), et que l'état
## ne devienne pas une immortalité qu'on oublie de retirer.
##
## ⚠️ AUCUN CHIFFRE DE RÈGLE N'EST RECOPIÉ : les seuils de PV viennent des fiches de laboratoire montées
## ici, et l'état est cherché au catalogue par son identifiant. Le jour où l'auteur change une valeur, ces
## tests ne bougent pas.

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


## ⚠️ LES QUATRE CHEMINS D'ÉCRITURE, REDIRIGÉS : le mode de sauvegarde vit dans le fichier des options, et
## les régions fabriquées par un test n'ont rien à faire dans celles du joueur. Aucun test de ce fichier
## n'écrit quoi que ce soit — c'est la règle du projet, on ne joue pas avec la partie de l'auteur.
func _isoler() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


## Une créature de laboratoire, à PV pleins et sans rien d'autre.
func _bete(nom: String, pv_entier: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	# ⚠️ TOUTES les caractéristiques du système de la partie sont montées au-dessus de zéro : sans cela,
	# une fiche neuve en porte déjà à zéro, et le test de la mort par les caractéristiques serait joué
	# d'avance (voir verifier_mort_par_les_caracteristiques, qui distingue une CHUTE d'une valeur déjà nulle).
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		fiche.set(cle, 10)
	fiche.pv_max = pv_entier
	fiche.pv_actuels = pv_entier
	return fiche


## Un héros de laboratoire protégé par l'Intrigue, telle qu'une fiche la porte en entrant en combat.
func _bete_protegee() -> FicheEntite:
	var fiche := _bete("Profound Darkness d'essai", 500)
	fiche.statuts_au_depart = PackedStringArray([ID_INTRIGUE])
	fiche.appliquer_les_statuts_au_depart()
	return fiche


## L'identifiant de l'état d'intrigue au catalogue. ⚠️ Il est écrit UNE fois, ici : le reste des tests le
## lit, et si le catalogue ne le porte plus, le premier test le dit.
const ID_INTRIGUE := "plot"


## ==============================================================================
## 1. L'ÉTAT
## ==============================================================================

func test_l_intrigue_existe_au_catalogue() -> void:
	_debut("L'Intrigue est un état du catalogue, et il porte bien la famille du classeur")
	_isoler()

	var intrigue := Statuts.get_statut(ID_INTRIGUE)
	_verifier(intrigue != null, "le catalogue des états porte « %s »" % ID_INTRIGUE)
	if intrigue == null:
		_fin("L'Intrigue est un état du catalogue, et il porte bien la famille du classeur")
		return

	# ⭐ C'est par cette famille que la règle le reconnaît (voir FicheEntite.tomber_si_mort) : le nom du
	# fichier du catalogue n'entre pas en jeu, seul `etat` compte.
	_egal(intrigue.etat, GameConstants.States.PLOT,
		"son état est bien celui que le moteur protège (States.PLOT)")

	_fin("L'Intrigue est un état du catalogue, et il porte bien la famille du classeur")


func test_les_etats_au_depart_se_posent_et_ne_doublent_pas() -> void:
	_debut("Les états d'entrée en combat se posent, sans doublon et sans ligne vide")
	_isoler()

	var bete := _bete("Bête", 100)
	_egal(bete.statuts_au_depart.size(), 0, "une fiche ordinaire n'en porte aucun")
	bete.appliquer_les_statuts_au_depart()
	_egal(bete.a_le_statut(ID_INTRIGUE), false, "…et rien ne se pose quand la liste est vide")

	bete.statuts_au_depart = PackedStringArray([ID_INTRIGUE, "  ", ID_INTRIGUE])
	bete.appliquer_les_statuts_au_depart()
	_egal(bete.a_le_statut(ID_INTRIGUE), true,
		"l'état se pose (l'identifiant en trop et la ligne blanche sont ignorés)")

	_fin("Les états d'entrée en combat se posent, sans doublon et sans ligne vide")


# ==============================================================================
# 2. LA RÈGLE : ON NE MEURT PAS
# ==============================================================================

func test_les_degats_ne_font_pas_descendre_sous_un_pv() -> void:
	_debut("Sous l'Intrigue, les dégâts s'encaissent et la bête reste debout à 1 PV")
	_isoler()

	var bete := _bete_protegee()
	_egal(bete.a_le_statut(ID_INTRIGUE), true, "la bête porte bien l'état en entrant en combat")

	# ⚠️ Un montant très au-dessus de ses PV : c'est le « coup surpuissant » que l'auteur veut voir encaissé.
	bete.subir_degats(bete.pv_max * 10)
	_egal(bete.est_vivant(), true, "elle est toujours vivante après un coup qui la dépassait dix fois")
	_egal(bete.pv_actuels, 1, "…et il ne lui reste qu'un point de vie, pas plus")
	_egal(bete.a_le_statut("dead"), false, "…et la mort n'a pas été posée sur elle")

	_fin("Sous l'Intrigue, les dégâts s'encaissent et la bête reste debout à 1 PV")


func test_la_mort_subite_est_couverte_comme_les_degats() -> void:
	_debut("La mort subite (Effect.EXECUTION) ne l'emporte pas non plus")
	_isoler()

	var bete := _bete_protegee()
	# ⚠️ MOT POUR MOT ce que fait application_effets.gd pour GameConstants.Effect.EXECUTION :
	# `membre.subir_degats(membre.pv_actuels)`. C'est le point de l'auteur : « les boss étant immunisés aux
	# attaques de mort instantanées type Bio/Destruction ». Un test qui appellerait `subir_degats(9999)`
	# éprouverait un coup, pas une exécution — et laisserait passer le cas que le patron protège.
	bete.subir_degats(bete.pv_actuels)
	_egal(bete.est_vivant(), true, "elle survit à l'exécution")
	_egal(bete.pv_actuels, 1, "…à 1 PV")

	_fin("La mort subite (Effect.EXECUTION) ne l'emporte pas non plus")


func test_une_caracteristique_tombee_a_zero_est_couverte() -> void:
	_debut("Une caractéristique tombée à zéro ne la tue pas non plus")
	_isoler()

	var bete := _bete_protegee()
	var portrait := bete._portrait_des_caracteristiques()
	bete.set(GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles())[0], 0)
	var phrase := bete.verifier_mort_par_les_caracteristiques(portrait)
	_egal(phrase, "", "personne ne succombe")
	_egal(bete.est_vivant(), true, "elle est vivante")
	_egal(bete.pv_actuels, 1, "…à 1 PV")

	_fin("Une caractéristique tombée à zéro ne la tue pas non plus")


# ==============================================================================
## 3. CE N'EST PAS UNE IMMORTALITÉ
# ==============================================================================

func test_sans_l_etat_on_meurt_normalement() -> void:
	_debut("Sans l'Intrigue, la mort reste la mort (le témoin, et l'état retiré)")
	_isoler()

	# Le témoin : exactement la même bête, sans l'état.
	var nue := _bete("Sans intrigue", 500)
	nue.subir_degats(nue.pv_max * 10)
	_egal(nue.est_vivant(), false, "sans l'Intrigue, le même coup la tue")
	_egal(nue.pv_actuels, 0, "…et elle tombe bien à zéro")
	_egal(nue.a_le_statut("dead"), true, "…et la mort est nommée sur sa fiche")

	# Et l'état RETIRÉ : la protection tombe avec lui. C'est ce qui la distingue d'une immunité de combat —
	# le jour où quelque chose dissipe l'Intrigue, la bête redevient mortelle.
	var gardee := _bete_protegee()
	gardee.retirer_statut(ID_INTRIGUE)
	gardee.pv_actuels = gardee.pv_max
	gardee.subir_degats(gardee.pv_max * 10)
	_egal(gardee.est_vivant(), false, "l'Intrigue retirée, la bête meurt comme les autres")

	_fin("Sans l'Intrigue, la mort reste la mort (le témoin, et l'état retiré)")
