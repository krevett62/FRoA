class_name Fatigue

## LA FATIGUE : marcher use. Compteur fin par personnage (`FicheEntite.fatigue`, 0 = reposé,
## FATIGUE_MAX = à bout) et paliers déclarés en données (PalierFatigue) qui disent ce qu'il coûte :
## rien n'est codé en dur sur le malus.
##
## Elle n'existe qu'en d20 : le d100 et le SRPG l'ignorent (`est_geree()`) — rien ne s'accumule,
## aucun palier ne s'applique (`rafraichir` nettoie les anciens) et rien ne s'affiche.
##
## Elle ne s'arrondit jamais : un pas de donjon vaut 0,17 point (2 minutes à 5/heure), trente pas
## valent exactement une heure ; seule l'écriture pour le joueur arrondit (`get_texte`). Chacun
## l'accumule à son rythme selon sa Constitution (`get_ratio_constitution`). Elle monte avec les
## heures marchées (`GameState.avancer_le_temps(heures, fatigue_par_heure)` : PAR_HEURE_DONJON au
## donjon, PAR_HEURE_ROUTE sur la route) et redescend au repos comme les PV, le mana et les SP
## (`QualiteRepos.ratio_fatigue`) : écurie, dortoir, chambre, suite, camp.
##
## Les malus d'un palier sont des EffetCapacite de type CURSE, donc des états actifs comptés dans
## `get_stat_totale()` : ils agissent sur le jet d'attaque, les dégâts et la défense sans une ligne
## dans le moteur de combat.

## Les chiffres vivent dans GameConstants (le maximum, les deux rythmes, les trois seuils, les
## minutes des gestes, les ratios de repos) : les constantes ci-dessous ne portent aucune valeur,
## elles les NOMMENT dans le vocabulaire de la fatigue.
##
## Les rythmes : à 5/h sous terre, dix heures de marche amènent au premier palier, quinze à
## l'épuisement et vingt au bout du rouleau ; sur la route, à 3/h, la traversée de Cendregarde aux
## cryptes (16 h) coûte 48.
const FATIGUE_MAX: int = GameConstants.FATIGUE_MAX
const PAR_HEURE_DONJON: float = GameConstants.FATIGUE_PAR_HEURE_DONJON
const PAR_HEURE_ROUTE: float = GameConstants.FATIGUE_PAR_HEURE_ROUTE

## LES TROIS SEUILS : 50 = fatigué, 75 = épuisé, 100 = rompu (= FATIGUE_MAX).
const SEUIL_FATIGUE: int = GameConstants.FATIGUE_SEUIL_FATIGUE
const SEUIL_EPUISE: int = GameConstants.FATIGUE_SEUIL_EPUISE
const SEUIL_ROMPU: int = GameConstants.FATIGUE_SEUIL_ROMPU

## Source des états posés par la fatigue : c'est par elle qu'on les retire quand le palier change
## (il ne faut jamais deux paliers à la fois).
const SOURCE: String = "Fatigue"

static var _paliers: Array[PalierFatigue] = []


## ==============================================================================
## LES PALIERS (données)
## ==============================================================================
static func get_paliers() -> Array[PalierFatigue]:
	if _paliers.is_empty():
		_paliers = [
			_creer(0, "Frais", Traduction.texte("Rien à signaler : l'équipe marche d'un bon pas.")),
			_creer(SEUIL_FATIGUE, Traduction.texte("Fatigué"), Traduction.texte("La marche commence à peser."),
				[_malus(GameConstants.EffectTarget.TOUS_JETS, GameConstants.FATIGUE_EFFET_SEUIL_1)]),
			_creer(SEUIL_EPUISE, Traduction.texte("Épuisé"), Traduction.texte("Les jambes sont lourdes et le geste moins sûr."),
				[_malus(GameConstants.EffectTarget.TOUS_JETS, GameConstants.FATIGUE_EFFET_SEUIL_2)]),
			# Le dernier palier ajoute la vulnérabilité (« double dégâts ») : une résistance de −100
			# double les dégâts, le facteur valant 1 − résistance / 100 (voir ReglesCombat.mitiger).
			_creer(SEUIL_ROMPU, "Rompu", Traduction.texte("L'équipe tient debout par habitude. Il est temps de se reposer."),
				[
					_malus(GameConstants.EffectTarget.TOUS_JETS, GameConstants.FATIGUE_EFFET_SEUIL_3),
					_malus(GameConstants.EffectTarget.ALL_RESISTANCES, 100),
				]),
		]
	return _paliers


static func _creer(seuil: int, nom: String, description: String, effets: Array[EffetCapacite] = []) -> PalierFatigue:
	var palier := PalierFatigue.new()
	palier.seuil = seuil
	palier.nom = nom
	palier.description = description
	palier.effets = effets
	return palier


static func _malus(cible: GameConstants.EffectTarget, valeur: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.CURSE
	effet.cible_stat = cible
	effet.formule = str(valeur)
	# Un palier est une condition, pas un sort : sans cette ligne, la durée par défaut de l'effet (0)
	# le faisait poser pour un seul tour (voir FicheEntite.appliquer_effet_hors_combat). Son seul
	# écrivain est `rafraichir`, qui remplace l'ancien quand la fatigue change.
	effet.duree_type = GameConstants.EffectDuration.PERMANENT
	# Et il ne se dissipe pas : le malus d'un palier échappe même à une levée UNIVERSELLE, seul
	# `rafraichir` l'enlève quand la fatigue redescend.
	effet.dispellable = false
	return effet


## ==============================================================================
## LE SYSTÈME DE LA PARTIE
## ==============================================================================

## La fatigue est-elle gérée par le système en cours ? Seul le d20 la gère : le d100 et le SRPG
## l'ignorent. Écrit ainsi plutôt que « différent du d100 », pour qu'un système ajouté demain ne
## l'hérite pas par inadvertance. Tout ce qui accumule, affiche ou applique un palier passe par
## cette question (voir `rafraichir` et la fiche).
static func est_geree() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20


## Rythme propre à ce personnage : `15 / Constitution`, la VALEUR de la caractéristique — pas son
## modificateur (voir GameConstants.FATIGUE_CONSTITUTION_REFERENCE). Constitution 15 = rythme
## nominal, 10 = une fois et demie plus vite, 20 = 0,75 fois.
##
## On lit le TOTAL (`get_stat_totale`) : un bonus de Constitution ralentit donc vraiment l'usure.
## Sans danger parce que la fatigue ne touche jamais les caractéristiques — son malus vise
## `EffectTarget.TOUS_JETS` ; si elle visait ALL_STATS, le rythme s'emballerait sur lui-même.
static func get_ratio_constitution(perso: FicheEntite) -> float:
	if perso == null:
		return 1.0
	var constitution := maxi(1, perso.get_stat_totale("constitution"))
	return float(GameConstants.FATIGUE_CONSTITUTION_REFERENCE) / float(constitution)


## ==============================================================================
## LIRE LA FATIGUE
## ==============================================================================

## Le palier atteint pour cette fatigue : le plus haut dont le seuil est franchi
static func get_palier(fatigue: float) -> PalierFatigue:
	var paliers := get_paliers()
	var trouve: PalierFatigue = paliers[0]
	for palier in paliers:
		if fatigue >= float(palier.seuil):
			trouve = palier
	return trouve


static func get_nom(fatigue: float) -> String:
	return get_palier(fatigue).nom


## Le nombre seul, tel qu'il s'écrit : « 42/100 », pour une colonne de tableau (voir
## TableauPersonnages). C'est ici, et nulle part ailleurs, que la valeur fine est tronquée : la fiche
## n'annonce jamais plus de fatigue qu'il n'y en a, donc ne contredit pas le palier affiché à côté.
static func get_texte_valeur(fatigue: float) -> String:
	return "%d/%d" % [floori(clampf(fatigue, 0.0, float(FATIGUE_MAX))), FATIGUE_MAX]


## « 42/100 — Fatigué ». Le palier se calcule toujours sur la valeur exacte, jamais sur le nombre
## affiché.
static func get_texte(fatigue: float) -> String:
	return "%s — %s" % [get_texte_valeur(fatigue), get_nom(fatigue)]


## Le palier du membre le plus atteint : c'est lui qui donne le ton du groupe
static func get_palier_le_plus_haut(membres: Array[FicheEntite]) -> PalierFatigue:
	var pire := get_palier(0)
	for membre in membres:
		if membre == null:
			continue
		var palier := get_palier(membre.fatigue)
		if palier.seuil > pire.seuil:
			pire = palier
	return pire


static func get_nom_le_plus_haut(membres: Array[FicheEntite]) -> String:
	return get_palier_le_plus_haut(membres).nom


## ==============================================================================
## APPLIQUER (les règles n'écrivent QUE sur les fiches)
## ==============================================================================

## Pose le palier courant du personnage comme état actif, en retirant d'abord le précédent.
## Idempotent : jamais deux paliers cumulés. Hors d20, elle nettoie au lieu de poser : un palier
## hérité d'une autre partie est retiré.
static func rafraichir(perso: FicheEntite) -> void:
	if perso == null:
		return
	perso.retirer_etats_de_source(SOURCE)
	if not est_geree():
		return
	var palier := get_palier(perso.fatigue)
	for effet in palier.effets:
		if effet != null:
			perso.appliquer_effet_hors_combat(effet, SOURCE)
