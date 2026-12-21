class_name Fatigue

## LA FATIGUE : marcher use.
##
## ⭐⭐ ELLE N'EXISTE QU'EN d20. L'auteur l'a tranché : le d100 est un jeu d'un autre genre — le
## classeur d'origine ne connaît pas l'usure —, et on l'y IGNORE complètement. Dans ce système, rien
## ne s'accumule (`FicheEntite.ajouter_fatigue` ne fait rien), aucun palier ne s'applique
## (`rafraichir` nettoie les anciens), et RIEN ne s'affiche : ni la fiche du héros, ni les tableaux de
## l'auberge, de la taverne et du temple, ni la ligne du donjon. Une seule question pour s'en
## assurer : `est_geree()`.
##
## C'est un COMPTEUR FIN porté par chaque personnage (`FicheEntite.fatigue`, 0 = reposé,
## FATIGUE_MAX = à bout) et des PALIERS déclarés en données (PalierFatigue) qui disent ce
## qu'il en coûte. Rien n'est codé en dur sur le malus : changer un palier, c'est changer
## une donnée.
##
## ⭐⭐ ELLE NE S'ARRONDIT JAMAIS — ni le calcul, ni la valeur : un pas de donjon vaut 0,17 point
## (2 minutes à 5/heure), et trente pas valent donc exactement une heure de marche. Seule
## l'ÉCRITURE pour le joueur arrondit (`get_texte`), sur la fiche du héros.
##
## ⭐⭐ ET CHACUN L'ACCUMULE À SON RYTHME, SELON SA CONSTITUTION (`get_ratio_constitution`) : un
## personnage frêle se fatigue plus vite qu'un colosse, à la marche comme sous terre.
##
## Elle MONTE avec les heures marchées : les écrans disent seulement à quel rythme
## (`GameState.avancer_le_temps(heures, fatigue_par_heure)`), le donjon passant
## PAR_HEURE_DONJON et la route PAR_HEURE_ROUTE.
##
## Elle REDESCEND au repos, par ratio de qualité (`QualiteRepos.ratio_fatigue`), exactement
## comme les PV, le mana et les SP : écurie, dortoir, chambre, suite, camp.
##
## Les malus d'un palier sont des EffetCapacite de type CURSE : ils deviennent des états
## actifs de la fiche et se retrouvent dans `get_stat_totale()` — d'où leur effet réel sur
## le jet d'attaque, les dégâts et la défense, sans une ligne dans le moteur de combat.

## ⭐⭐ LES CHIFFRES VIVENT DANS GameConstants, EN HAUT DU FICHIER (le maximum, les deux rythmes, les
## trois seuils, les minutes des gestes, les ratios de repos) : c'est ce que l'auteur règle. Les
## constantes ci-dessous ne portent aucune valeur, elles LES NOMMENT dans le vocabulaire de la
## fatigue — il n'y a donc qu'un seul endroit à ouvrir pour changer le rythme du jeu.
##
## Les rythmes, pour mémoire : à 5/h sous terre, dix heures de marche amènent au premier palier,
## quinze à l'épuisement et vingt au bout du rouleau ; sur la route, à 3/h, la grande traversée de
## Cendregarde aux cryptes (16 h) coûte 48 — tout près du premier palier, donc une seconde étape
## dans la journée le franchit.
const FATIGUE_MAX: int = GameConstants.FATIGUE_MAX
const PAR_HEURE_DONJON: float = GameConstants.FATIGUE_PAR_HEURE_DONJON
const PAR_HEURE_ROUTE: float = GameConstants.FATIGUE_PAR_HEURE_ROUTE

## LES TROIS SEUILS : 50 = fatigué, 75 = épuisé, 100 = rompu (= FATIGUE_MAX).
const SEUIL_FATIGUE: int = GameConstants.FATIGUE_SEUIL_FATIGUE
const SEUIL_EPUISE: int = GameConstants.FATIGUE_SEUIL_EPUISE
const SEUIL_ROMPU: int = GameConstants.FATIGUE_SEUIL_ROMPU

## Le nom donné aux états posés par la fatigue : c'est par lui qu'on les retire quand le
## palier change (il ne faut JAMAIS deux paliers à la fois).
const SOURCE: String = "Fatigue"

static var _paliers: Array[PalierFatigue] = []


## ==============================================================================
## LES PALIERS (données)
## ==============================================================================
## Valeurs paliers modifiées par mes soins (remplacées par des constantes)
static func get_paliers() -> Array[PalierFatigue]:
	if _paliers.is_empty():
		_paliers = [
			_creer(0, "Frais", "Rien à signaler : l'équipe marche d'un bon pas."),
			_creer(SEUIL_FATIGUE, "Fatigué", "La marche commence à peser.",
				[_malus(GameConstants.EffectTarget.TOUS_JETS, GameConstants.FATIGUE_EFFET_SEUIL_1)]),
			_creer(SEUIL_EPUISE, "Épuisé", "Les jambes sont lourdes et le geste moins sûr.",
				[_malus(GameConstants.EffectTarget.TOUS_JETS, GameConstants.FATIGUE_EFFET_SEUIL_2)]),
			# Le dernier palier ajoute la VULNÉRABILITÉ : « double dégâts ». Une résistance de
			# −100 fait exactement le double dans les deux systèmes (le facteur des dégâts vaut
			# 1 − résistance / 100, voir ReglesCombat.mitiger) — c'est le même mécanisme que le
			# DRAINED du d20, qui porte lui aussi « double dégâts » dans la liste des états.
			_creer(SEUIL_ROMPU, "Rompu", "L'équipe tient debout par habitude. Il est temps de se reposer.",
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
	# ⭐⭐ UN PALIER EST UNE CONDITION, PAS UN SORT : il ne se dissipe pas tout seul, et il ne se
	# décompte pas au tour de combat. Sans cette ligne, la durée par défaut de l'effet (0) le faisait
	# poser pour UN SEUL tour (voir FicheEntite.appliquer_effet_hors_combat) : le malus s'évaporait
	# donc dès le premier round, et les valeurs du personnage changeaient en pleine bataille. Le
	# palier n'a qu'un seul écrivain, `rafraichir`, qui remplace l'ancien quand la fatigue change.
	effet.duree_type = GameConstants.EffectDuration.PERMANENT
	# ⭐⭐ ET IL NE SE DISSIPE PAS (demande de l'auteur, 8 déc. 2026 : « la fatigue crée un effet CURSE
	# qui pourrait être dissipé avec un sort »). Marcher use, et aucun sort de levée ne rend le repos :
	# le malus d'un palier échappe donc même à une levée UNIVERSELLE. C'est `rafraichir` qui l'enlève
	# quand la fatigue redescend, et lui seul.
	effet.dispellable = false
	return effet


## ==============================================================================
## LE SYSTÈME DE LA PARTIE
## ==============================================================================

## ⭐⭐ LA FATIGUE EST-ELLE SEULEMENT GÉRÉE ? Le d100 l'ignore complètement (voir le début de ce
## fichier) : c'est LA question que posent tous ceux qui accumulent ou qui affichent — la fiche du
## héros, les tableaux du hub, la ligne du donjon, l'ajout de fatigue.
##
## ⭐⭐⭐ ET LE SRPG L'IGNORE AUSSI (demande de l'auteur, 21 déc. 2026 : « pas de système de fatigue ni de charge,
## juste une limite d'objets dans l'inventaire ») : c'est donc le d20, et lui SEUL, qui la gère. Écrit ainsi
## plutôt que « différent du d100 », pour qu'un système ajouté demain ne l'hérite pas par inadvertance — c'est la
## leçon de `get_stats_du_systeme`. Ses paliers, eux, ne sont jamais consultés : tout ce qui les lit passe par
## cette question (voir `rafraichir` et la fiche).
static func est_geree() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20


## ⭐⭐ LE RYTHME PROPRE À CE PERSONNAGE : `15 / Constitution`, la VALEUR de la caractéristique — pas
## son modificateur (voir GameConstants.FATIGUE_CONSTITUTION_REFERENCE). Un personnage de
## Constitution 15 accumule comme le rythme nominal, un 10 une fois et demie plus vite, un 20 à
## 0,75 fois.
##
## ⚠️ ON LIT LE TOTAL (`get_stat_totale`), comme pour toute statistique : un objet, une race ou un
## sort qui RENFORCE la Constitution ralentit donc vraiment l'usure. C'est sans danger — et c'est
## voulu — parce que la fatigue ne touche JAMAIS les caractéristiques : son malus vise « tous les
## jets » (EffectTarget.TOUS_JETS), il gêne les gestes sans affaiblir le corps. Si elle visait
## ALL_STATS, le rythme s'emballerait sur lui-même (plus le personnage s'use, plus il s'userait
## vite) — c'est le piège que la charge évite autrement, en ne touchant jamais la Force.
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


## LE NOMBRE SEUL, tel qu'il s'écrit : « 42/100 ». C'est ce que montre une COLONNE de tableau (voir
## TableauPersonnages), où le palier n'a pas la place. ⭐ C'est ici, et nulle part ailleurs, que la
## valeur fine est TRONQUÉE : la fiche n'annonce jamais plus de fatigue qu'il n'y en a, et elle ne
## peut donc pas contredire le palier affiché à côté.
static func get_texte_valeur(fatigue: float) -> String:
	return "%d/%d" % [floori(clampf(fatigue, 0.0, float(FATIGUE_MAX))), FATIGUE_MAX]


## « 42/100 — Fatigué ». Le PALIER se calcule toujours sur la valeur EXACTE — c'est elle qui décide
## des malus —, jamais sur le nombre affiché.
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
## Idempotent : appeler cette fonction cent fois ne cumule jamais deux paliers.
## ⭐ EN d100, ELLE NETTOIE AU LIEU DE POSER : le système ignore la fatigue, donc un palier hérité
## d'une autre partie (ou d'un test) est retiré, et le personnage ne traîne aucun malus d'usure.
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
