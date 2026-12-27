class_name CreationPersonnage

## Règles de CRÉATION et d'ENTRAÎNEMENT d'un aventurier (logique pure et testable :
## l'écran du centre d'entraînement ne fait que l'appeler).
##
## Rien n'est codé ici en dur sur les classes ou les races : tout vient des définitions
## (DefinitionsPersonnage, DefinitionClasse, DefinitionRace). Ce sont donc elles qui décident qui
## l'on peut créer — une classe que la race n'ouvre pas, un prérequis non atteint — et non un
## réglage de partie : chaque classe et chaque race fait comme elle l'entend.

## Les caractéristiques de la création : celles du SYSTÈME DE LA PARTIE. Il y en a six dans
## les deux cas, mais ce ne sont pas les mêmes — le d100 échange la Sagesse et la Chance
## contre le Mental et l'Agilité (voir GameConstants.STATS_SYSTEME_D20 / _D100).
static func get_stats_cles() -> Array[String]:
	return GameConstants.get_stats_du_systeme(GameState.systeme_de_regles)

## Leur nom affiché, dans le même ordre.
static func get_stats_noms() -> Array[String]:
	var noms: Array[String] = []
	for cle in get_stats_cles():
		noms.append(GameConstants.get_nom_caracteristique(cle))
	return noms

## ⭐ LE PLAFOND D'UNE CARACTÉRISTIQUE À LA CRÉATION : 18, la « caractéristique parfaite », et
## SEULEMENT dans un jeu du d20 — le classeur du d100 n'a pas cette limite, ses profils de classe
## montent jusqu'à 20. Un modificateur de race s'y ajoute PAR-DESSUS, d'où la règle « 18 + le
## modificateur de la race au niveau 1 » (voir get_stats_finales).
##
## ⚠️⚠️ IL NE VAUT QU'À LA CRÉATION, et pour personne d'autre : la MONTÉE DE NIVEAU ne limite RIEN
## (une croissance peut pousser une caractéristique au-delà de 18 — voir _ajouter_stat_base, qui ne
## borne jamais). On ne le lit donc que dans le tirage et dans l'écran de création.
const STAT_MAX: int = 18

## La valeur à rendre quand il n'y a AUCUN plafond — c'est la convention du moteur pour « aucune
## limite » (voir FicheEntite.get_plafond_de_dexterite, qui rend -1 quand l'armure n'en impose pas).
const AUCUN_PLAFOND: int = -1


## LE PLAFOND DE LA CRÉATION, pour la partie en cours : 18 en d20, AUCUN (-1) partout ailleurs. C'est
## la question que posent le tirage et l'écran de création — jamais la montée de niveau.
static func get_plafond() -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return AUCUN_PLAFOND
	return STAT_MAX

## ⭐ LA BASE DE LA RÉPARTITION et LE JET DE LA PARTIE ont quitté ce fichier : ce sont des règles de
## PARTIE (ConfigurationPartie.methode_caracteristiques et .jet_caracteristiques), et le système n'en
## donne plus qu'un défaut (GameConstants.BASES_DE_REPARTITION, JETS_CARACTERISTIQUES_PAR_METHODE).
## Ce qui vivait ici — la base de 8 partout, et une réserve de points TIRÉE au hasard (7 à 12, avec
## dix pour cent de chance d'un gros tirage de 8 à 12) — est remplacé par ces deux réglages.
# const BASE_REPARTITION: int = 8
# const POINTS_MIN: int = 7
# const POINTS_MAX: int = 12
# const CHANCE_GROS_TIRAGE: int = 10
# const GROS_TIRAGE_MIN: int = 8
# const GROS_TIRAGE_MAX: int = 12


## ==============================================================================
## CE QU'ON PEUT CRÉER
## ==============================================================================

## Races proposées au joueur.
##
## ⭐ LA RÈGLE VIENT DE LA DÉFINITION : `proposable` (voir DefinitionRace). C'est CE drapeau qu'on
## baisse pour une race qu'on ajoute — pas une liste d'identifiants dans ce fichier.
##
## ⚠️ Les deux garde-fous qui suivent restent des RÈGLES DU MOTEUR, et elles ne se règlent pas
## dans une fiche : ALL et MONSTRE sont des valeurs d'énuméré avant d'être des espèces (ALL est le
## passe-partout des restrictions, MONSTRE la race que porte tout le bestiaire).
static func get_races_jouables() -> Array[DefinitionRace]:
	var liste: Array[DefinitionRace] = []
	for def_race in DefinitionsPersonnage.get_races_du_systeme():
		if not def_race.proposable:
			continue
		if def_race.id in [GameConstants.Races.ALL, GameConstants.Races.MONSTRE]:
			continue
		liste.append(def_race)
	liste.sort_custom(func(a, b): return a.nom < b.nom)
	return liste


## Classes proposées au joueur.
##
## ⭐ LA RÈGLE VIENT DE LA DÉFINITION : `proposable` (voir DefinitionClasse). Pour une classe qu'on
## ajoute — un second monstre, un archétype réservé — c'est le drapeau qu'on baisse, dans
## l'inspecteur, sans toucher à ce fichier.
##
## ⚠️ Les deux garde-fous qui suivent restent des RÈGLES DU MOTEUR : ALL est le passe-partout des
## restrictions (« toutes les classes »), et une classe de l'archétype MONSTRE n'est pas une classe
## de héros — c'est vrai du Monstre du d20 comme des archétypes du d100 (Minion, Elite, Champion,
## Magicien, Boss), et l'archétype porte aussi leurs tables (aucune attaque, aucune sauvegarde).
static func get_classes_jouables() -> Array[DefinitionClasse]:
	var liste: Array[DefinitionClasse] = []
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme():
		if not def_classe.proposable:
			continue
		if def_classe.id in [GameConstants.Classes.ALL, GameConstants.Classes.MONSTRE]:
			continue
		var archetype: DefinitionsPersonnage.Archetype = DefinitionsPersonnage.ARCHETYPE_PAR_CLASSE.get(
			def_classe.id, DefinitionsPersonnage.Archetype.NEUTRE
		)
		if archetype == DefinitionsPersonnage.Archetype.MONSTRE:
			continue
		liste.append(def_classe)
	liste.sort_custom(func(a, b): return a.nom < b.nom)
	return liste


## ⭐⭐⭐⭐⭐ LES BACKGROUNDS PROPOSÉS AU JOUEUR (6 janv. 2027), la liste que lit l'écran de création.
##
## ⭐ LA RÈGLE VIENT DE LA DÉFINITION : `proposable` (voir DefinitionBackground). Pour un background qu'on retire du
## choix — le temps de le relire, ou parce qu'il appartient à un autre jeu — c'est ce drapeau qu'on baisse, dans
## l'inspecteur, sans toucher à ce fichier ni à l'écran.
##
## ⚠️⚠️ CETTE LISTE PEUT ÊTRE VIDE, ET C'EST UN RÉSULTAT NORMAL : un jeu sans backgrounds (le d100), ou un dossier
## qu'on n'a pas encore garni. L'écran de création doit alors simplement ne rien proposer — jamais refuser de créer
## un personnage pour ça (voir le bandeau de DefinitionsPersonnage.DOSSIER_BACKGROUNDS).
##
## ⚠️ Il n'y a PAS de garde-fou d'énuméré ici, contrairement aux races et aux classes (ALL, MONSTRE, l'archétype
## du bestiaire) : un background n'est jamais une valeur du moteur, donc rien n'est à écarter d'office. Ses deux
## seuls filtres sont le SYSTÈME de la partie, lu par `get_backgrounds_du_systeme`, et ce drapeau.
static func get_backgrounds_jouables() -> Array[DefinitionBackground]:
	var liste: Array[DefinitionBackground] = []
	for def_background in DefinitionsPersonnage.get_backgrounds_du_systeme():
		if not def_background.proposable:
			continue
		liste.append(def_background)
	liste.sort_custom(func(a, b): return a.nom < b.nom)
	return liste


## ==============================================================================
## RÉPARTITION DES CARACTÉRISTIQUES
## ==============================================================================

## ⭐⭐⭐ LA MÉTHODE DE LA PARTIE — trois voix, et UNE SEULE règle de priorité (demande de l'auteur,
## 11 déc. 2026 : le choix passe dans le menu des options, mais un jeu qui annonce AUCUNE reste maître) :
##
##   1. la configuration du JEU dit **AUCUNE** ⇒ c'est elle, et rien d'autre (le d100 ne distribue rien :
##      sa création est une règle de ce jeu-là). L'écran d'options grise alors son choix ;
##   2. le RÉGLAGE DU JOUEUR, s'il a choisi (Options) ;
##   3. sinon, ce que le JEU annonce — sa configuration, qui ne dit jamais rien de vide.
##
## ⚠️ L'écran de création ne fait que suivre : il n'a aucune règle à lui.
static func get_methode() -> GameConstants.MethodeCaracteristiques:
	var du_jeu := ConfigurationPartie.get_active().methode_caracteristiques
	if du_jeu == GameConstants.MethodeCaracteristiques.AUCUNE:
		return du_jeu
	return Options.get_methode_creation(du_jeu)


## ⭐⭐⭐ LE JET DE LA PARTIE — même principe, et c'est la PUISSANCE qui le donne quand le joueur a parlé
## (les six constantes de GameConstants, une par couple méthode × puissance) :
##
##   1. le joueur a choisi une puissance ⇒ le jet de SA puissance, pour la méthode en vigueur ;
##   2. sinon, le jet ÉCRIT dans la configuration du jeu (« 27 », « 4d6h3 »…), qui est la valeur de départ
##      de ce réglage — et un jeu qui n'écrit rien retombe sur le défaut de sa méthode.
##
## ⚠️ LA CHAÎNE EST LUE PAR DiceUtils dans les deux cas : un nombre est une formule sans dé, et une formule
## est légitime dans les deux méthodes (voir get_points_de_repartition et get_formule_de_tirage).
static func get_jet() -> String:
	var ecrit := ConfigurationPartie.get_active().jet_caracteristiques.strip_edges()
	# ⭐⭐⭐ LE JEU DIT AUCUNE : il n'y a ni réserve ni tirage, donc aucune puissance à lire — c'est son jet
	# qui est rendu (il ne sert à rien, mais il ne doit pas mentir pour autant).
	if get_methode() != GameConstants.MethodeCaracteristiques.AUCUNE and Options.a_une_puissance_choisie():
		return GameConstants.get_jet_de(get_methode(), Options.get_puissance_creation())
	if ecrit.is_empty():
		return GameConstants.get_jet_caracteristiques_par_defaut(get_methode())
	return ecrit


## LA RÉSERVE DE POINTS à répartir (mode REPARTITION) : le jet de la partie, lu par **DiceUtils** —
## un entier fixe (« 27 ») comme une formule (« 1d10e+4 », la réserve est alors TIRÉE à chaque
## personnage). Un jet vide retombe sur le défaut de la méthode (voir get_jet).
##
## ⚠️ JAMAIS `int(texte)`, et c'est un vrai piège : Godot COLLE les chiffres qu'il rencontre, si bien
## que int(« 1d10e+4 ») vaut 1104. L'écran de création a affiché « 1104 points à répartir » tant que
## cette lecture passait par un `int()` au lieu de DiceUtils.get_value.
static func get_points_de_repartition() -> int:
	return maxi(0, DiceUtils.get_value(get_jet()))


## LA FORMULE lancée PAR CARACTÉRISTIQUE (mode TIRAGE) : le même jet, lu par DiceUtils — une formule
## (« 4d6h3 ») comme un nombre (un 12 sec donne 12 partout). La différence avec la répartition n'est
## donc PAS la chaîne écrite, c'est ce qu'on en fait : ici elle REMPLACE la caractéristique, là elle
## remplit une réserve qu'on répartit.
static func get_formule_de_tirage() -> String:
	return get_jet()


## LA BASE d'une méthode de création, pour le système de la partie : c'est ICI, et nulle part
## ailleurs, que la règle se décide. Elle ne dépend PAS de la méthode choisie par la partie — un
## appelant qui décrit le mode AUCUNE part de sa base (10 en d20, 7 en d100) même si la partie, elle,
## répartit.
static func get_base_de(methode: GameConstants.MethodeCaracteristiques) -> int:
	match methode:
		GameConstants.MethodeCaracteristiques.AUCUNE:
			return GameConstants.get_base_sans_repartition(GameState.systeme_de_regles)
		GameConstants.MethodeCaracteristiques.TIRAGE:
			return 1
		_:
			return GameConstants.get_base_de_repartition(GameState.systeme_de_regles)


## LA BASE de la méthode DE LA PARTIE : ce que l'écran affiche et ce que la répartition remplit.
static func get_base() -> int:
	return get_base_de(get_methode())


## Le tirage de départ, quelle que soit la méthode : { "base", "stats", "points" }.
## C'est LA porte d'entrée de l'écran de création. Les modificateurs de race et de CLASSE ne
## sont pas inclus : ils viennent des définitions, appliqués à la création (une seule source
## de vérité), et `get_stats_finales()` les réunit pour l'affichage et les prérequis.
##
## ⭐⭐⭐ EN MODE TIRAGE, LE RÉSULTAT OUVRE TOUJOURS AU MOINS UNE CLASSE : c'est cette porte qui le garantit
## (voir _rouler_tirage_ouvert), pas l'écran. `_rouler_tirage()` reste le tirage BRUT : c'est lui que lisent
## la distribution et les tests du dé.
static func rouler_caracteristiques() -> Dictionary:
	match get_methode():
		GameConstants.MethodeCaracteristiques.TIRAGE:
			return _rouler_tirage_ouvert()
		GameConstants.MethodeCaracteristiques.REPARTITION:
			return rouler_repartition()
		_:
			return _stats_de_base()


## Mode AUCUNE (le d100) : la base partout, aucun point. C'est la CLASSE qui donne le profil.
static func _stats_de_base() -> Dictionary:
	var base := {}
	for cle in get_stats_cles():
		base[cle] = get_base_de(GameConstants.MethodeCaracteristiques.AUCUNE)
	return { "base": base.duplicate(), "stats": base.duplicate(), "points": 0 }


## Mode TIRAGE : un lancer de la FORMULE de la partie par caractéristique.
## ⚠️ Le dé est borné à [1, le PLAFOND DE LA CRÉATION] — 18 en d20, aucune limite dans un jeu du
## d100 (voir get_plafond). C'est le modificateur de la RACE qui porte ensuite la caractéristique
## au-delà (18 + son modificateur), et c'est voulu : la règle de l'auteur est « 18 + modificateur de
## la race au niveau 1 », pas « 18 en tout ».
static func _rouler_tirage() -> Dictionary:
	var plafond := get_plafond()
	var valeurs := {}
	for cle in get_stats_cles():
		var valeur := DiceUtils.get_value(get_formule_de_tirage())
		if plafond > 0:
			valeurs[cle] = clampi(valeur, 1, plafond)
		else:
			valeurs[cle] = maxi(1, valeur)
	return { "base": valeurs.duplicate(), "stats": valeurs.duplicate(), "points": 0 }


## ⭐⭐⭐ UN TIRAGE LAISSE TOUJOURS AU MOINS UNE CLASSE ACCESSIBLE (demande de l'auteur, 12 déc. 2026 : « en
## méthode roll il est possible de ne pas avoir les prérequis pour aucune classe — [relancer] afin d'avoir
## toujours au minimum une classe accessible »).
##
## ⚠️⚠️ ON NE DRESSE AUCUNE LISTE DE CLASSES ICI : c'est _un_tirage_ouvre_une_classe qui balaie tout le
## catalogue — toutes les classes jouables ET toutes les races jouables — et lit leurs exigences. Le jour où
## l'auteur ajoute une classe, ou déplace un seuil, elle compte sans qu'on touche à cette fonction.
##
## ⚠️ LA BORNE EST VOULUE : un jeu dont les classes demandent plus que ce que ses dés donnent n'aura JAMAIS
## de tirage valable, et la boucle doit rendre la main quand même (voir GameConstants.TIRAGES_MAX_POUR_UNE_CLASSE).
## L'écran d'entraînement, lui, dit alors ce qui manque.
static func _rouler_tirage_ouvert() -> Dictionary:
	var tirage := _rouler_tirage()
	var essais := 1
	while essais < GameConstants.TIRAGES_MAX_POUR_UNE_CLASSE and not _un_tirage_ouvre_une_classe(tirage.stats):
		tirage = _rouler_tirage()
		essais += 1
	return tirage


## ⭐⭐ LE TIRAGE OUVRE-T-IL QUELQUE CHOSE ? Vrai dès qu'UN couple (race, classe) est accessible avec ces
## caractéristiques : la question que se pose le tirage pour savoir s'il garde son résultat, et exactement le
## jugement que l'écran porte sur chaque classe de sa liste (voir est_classe_ouverte).
##
## ⚠️ LES RACES COMPTENT, et pas seulement les classes : leurs modificateurs entrent dans les
## caractéristiques finales (un nain gagne 2 en Constitution), et une race peut interdire une classe
## (peut_embrasser). Toute la vérité vient donc des fiches, jamais d'une règle écrite ici.
static func _un_tirage_ouvre_une_classe(stats: Dictionary) -> bool:
	for def_race in get_races_jouables():
		for def_classe in get_classes_jouables():
			if est_classe_ouverte(def_race.id, def_classe.id, stats):
				return true
	return false


## Mode REPARTITION (le d20) : la base du SYSTÈME partout, plus la réserve de points de la PARTIE.
##
## ⚠️ Les points étaient tirés au hasard (7 à 12, avec dix pour cent de chance d'un gros tirage de 8
## à 12) : c'était un réglage du moteur caché dans une constante. Il est passé dans la configuration —
## `jet_caracteristiques` porte désormais le nombre de points, et une partie qui veut la loterie
## écrit son propre jet.
static func rouler_repartition() -> Dictionary:
	var base := {}
	for cle in get_stats_cles():
		base[cle] = get_base()
	return {
		"base": base.duplicate(),
		"stats": base.duplicate(),
		"points": get_points_de_repartition()
	}


## Caractéristiques finales d'une répartition pour une race — et, si on la donne, une classe :
## ce que le joueur aura vraiment (base + modificateurs raciaux + modificateurs de CLASSE).
## Sert à l'affichage et aux prérequis. `id_classe` a pour défaut ALL, qui ne porte aucun
## modificateur : les appelants qui ne jugent qu'une race n'ont rien à changer.
static func get_stats_finales(
	stats: Dictionary,
	id_race: GameConstants.Races,
	id_classe: GameConstants.Classes = GameConstants.Classes.ALL
) -> Dictionary:
	var def_race := DefinitionsPersonnage.get_race(id_race)
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	var finales := {}
	# Les DIX caractéristiques du moteur, pas seulement les six du système de la partie : une
	# classe du d100 touche l'Agilité et le Mental, qui n'existent pas dans la liste du d20.
	# Les écrans, eux, n'affichent que les leurs (CreationPersonnage.get_stats_cles()).
	for cle in GameConstants.CARACTERISTIQUES:
		# ⭐ UNE RACE PEUT N'AVOIR AUCUNE CARACTÉRISTIQUE — les cyborgs du d100 n'ont ni Intelligence
		# ni Mental. Elle le DIT (`sans_caracteristiques`), et la valeur est alors 0 quel que soit le
		# mode de création : une répartition partirait de la base, un tirage lui donnerait un vrai
		# score, et aucun des deux n'a de sens pour un esprit qui n'existe pas.
		if def_race != null and def_race.n_a_pas(cle):
			finales[cle] = 0
			continue
		var modificateur := def_race.get_modificateur(cle) if def_race != null else 0
		if def_classe != null:
			modificateur += def_classe.get_modificateur(cle)
		finales[cle] = int(stats.get(cle, get_base())) + modificateur
	return finales


## Modificateurs raciaux mis en forme : "Dextérité +2, Constitution -1, ..."
static func get_texte_modificateurs_race(id_race: GameConstants.Races) -> String:
	var def_race := DefinitionsPersonnage.get_race(id_race)
	if def_race == null:
		return ""
	var morceaux := PackedStringArray()
	var cles := get_stats_cles()
	var noms := get_stats_noms()
	for i in range(cles.size()):
		var valeur := def_race.get_modificateur(cles[i])
		if valeur != 0:
			morceaux.append("%s %s" % [noms[i], GameConstants.formater_modificateur(valeur)])
	return ", ".join(morceaux)


## Modificateurs de CLASSE mis en forme : "Force +2, Mental -1, ..." (même présentation que
## ceux d'une race). Vide quand la classe n'impose aucun profil (toutes les classes du d20).
static func get_texte_modificateurs_classe(id_classe: GameConstants.Classes) -> String:
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	if def_classe == null:
		return ""
	var morceaux := PackedStringArray()
	var cles := get_stats_cles()
	var noms := get_stats_noms()
	for i in range(cles.size()):
		var valeur := def_classe.get_modificateur(cles[i])
		if valeur != 0:
			morceaux.append("%s %s" % [noms[i], GameConstants.formater_modificateur(valeur)])
	return ", ".join(morceaux)


## ==============================================================================
## ÉLIGIBILITÉ D'UNE CLASSE
## ==============================================================================

## ⭐⭐ LA CLASSE EST-ELLE OUVERTE À CE PERSONNAGE ? C'est LA question que posent l'écran — pour griser une
## classe de sa liste — et le tirage, pour savoir si son résultat ouvre quelque chose : les restrictions
## écrites dans la RACE d'abord, puis les exigences de la CLASSE jugées sur les caractéristiques qu'ELLE
## donnera (son propre profil compte — voir get_stats_finales).
##
## ⚠️ ELLE VIT ICI, et pas dans l'écran : les deux la lisent, ils ne peuvent donc pas se contredire.
static func est_classe_ouverte(
	id_race: GameConstants.Races,
	id_classe: GameConstants.Classes,
	stats: Dictionary
) -> bool:
	if not DefinitionsPersonnage.peut_embrasser(id_race, id_classe):
		return false
	return est_eligible(id_classe, get_stats_finales(stats, id_race, id_classe))


## Les prérequis de la classe sont-ils remplis par ces caractéristiques ?
static func est_eligible(id_classe: GameConstants.Classes, stats_finales: Dictionary) -> bool:
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	if def_classe == null:
		return false
	for nom_stat in def_classe.exigences:
		if int(stats_finales.get(nom_stat, 0)) < int(def_classe.exigences[nom_stat]):
			return false
	return true


## Exigences mises en forme pour l'interface : "Force 11, Sagesse 11"
static func get_texte_exigences(id_classe: GameConstants.Classes) -> String:
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	if def_classe == null or def_classe.exigences.is_empty():
		return "Aucun prérequis"
	var morceaux := PackedStringArray()
	for cle in def_classe.exigences:
		morceaux.append("%s %d" % [str(cle).capitalize(), int(def_classe.exigences[cle])])
	return ", ".join(morceaux)


## Ce qui manque pour embrasser la classe, ou "" si tout est bon
static func get_manque_classe(id_classe: GameConstants.Classes, stats_finales: Dictionary) -> String:
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	if def_classe == null:
		return "Classe inconnue"
	var manque := PackedStringArray()
	for cle in def_classe.exigences:
		var requis := int(def_classe.exigences[cle])
		var actuel := int(stats_finales.get(cle, 0))
		if actuel < requis:
			manque.append("%s %d (actuel %d)" % [str(cle).capitalize(), requis, actuel])
	return "Il faut " + ", ".join(manque) if not manque.is_empty() else ""


## ==============================================================================
## CRÉATION
## ==============================================================================

## Crée un aventurier de niveau 1 — ou au NIVEAU DE DÉPART du code, s'il a été relevé (voir
## GameConstants.NIVEAU_DEPART) : caractéristiques, race puis classe (dans cet ordre).
## Renvoie { "succes", "personnage", "logs", "message" }. Ne l'ajoute PAS à la guilde :
## c'est l'appelant qui décide (l'écran le fait après un dernier contrôle).
##
## ⭐⭐⭐⭐⭐ `id_background` EST LE PASSÉ DU PERSONNAGE (6 janv. 2027), et c'est le DERNIER paramètre À DESSEIN : il a
## une valeur par défaut (« aucun passé »), donc tous les appels qui existaient avant lui continuent de compiler et
## de se comporter exactement pareil. Un jeu sans backgrounds, ou un écran qui n'en propose pas, n'écrit rien.
##
## ⚠️⚠️ UN IDENTIFIANT INCONNU N'EST PAS UNE ERREUR, ET LA CRÉATION N'ÉCHOUE PAS POUR LUI : il n'ajoute simplement
## rien (voir DefinitionBackground et DefinitionsPersonnage.get_background). C'est la différence de fond avec une
## classe ou une race, dont l'absence rendrait le personnage injouable — un passé est un EXTRA.
static func creer(
	nom_perso: String,
	id_classe: GameConstants.Classes,
	id_race: GameConstants.Races,
	stats: Dictionary,
	points_restants: int = 0,
	id_background: String = ""
) -> Dictionary:
	var nom_classe := DefinitionsPersonnage.nom_de_classe(id_classe)
	var nom_race := DefinitionsPersonnage.nom_de_race(id_race)

	if not DefinitionsPersonnage.peut_embrasser(id_race, id_classe):
		return _echec("Un %s ne peut pas embrasser la voie de %s dans ce style de jeu." % [nom_race.to_lower(), nom_classe.to_lower()])
	if not est_eligible(id_classe, get_stats_finales(stats, id_race, id_classe)):
		return _echec(
			"%s : %s" % [
				nom_classe,
				get_manque_classe(id_classe, get_stats_finales(stats, id_race, id_classe))
			]
		)
	if points_restants > 0:
		return _echec("Il reste %d point(s) à répartir." % points_restants)
	if GameState.guilde_personnages.size() >= GameConstants.MAX_CHARACTERS:
		return _echec("La guilde est complète (%d aventuriers)." % GameConstants.MAX_CHARACTERS)

	var perso := FicheEntite.new()
	var nom_propre := nom_perso.strip_edges()
	perso.nom = nom_propre if not nom_propre.is_empty() else "Recrue %d" % (GameState.guilde_personnages.size() + 1)
	perso.classe = id_classe
	perso.race = id_race
	# ⭐⭐⭐⭐⭐ SON PASSÉ, POSÉ TEL QUEL : c'est la fiche qui le garde (donc la sauvegarde), et c'est
	# `appliquer_background` qui en tire ce qu'il donne. ⚠️ On ne le VALIDE pas ici : un background inconnu
	# n'ajoute rien et ne casse rien (voir le bandeau de `creer`).
	perso.background = id_background.strip_edges()
	for cle in get_stats_cles():
		perso.set(cle, int(stats.get(cle, 10)))

	# Race d'abord (elle écrit ses modificateurs dans les caractéristiques de base),
	# puis la classe (ses tables de progression partent de là), puis le PASSÉ — en dernier parce qu'il ne fait
	# qu'AJOUTER aux deux premiers (compétences, capacités, et les objets par la dotation).
	var logs: Array[String] = []
	logs.append_array(perso.appliquer_race())
	logs.append_array(perso.appliquer_definition_classe())
	logs.append_array(perso.appliquer_background())

	# ⭐ LA DOTATION DE LA CLASSE : donnée non vendable, mais jetable (voir la fonction).
	logs.append_array(donner_l_equipement_de_depart(perso))

	# Un aventurier sans arme se bat à mains nues.
	perso.degats = "1d3"
	# ⭐ LA CA N'EST PAS FIGÉE ICI : elle se CALCULE (10 + la Dextérité du moment, plafonnée par les
	# armures — voir FicheEntite.get_stat_totale). Le champ ne porte que la base, et c'est ce qui fait
	# qu'un niveau, un objet ou une race qui change la Dextérité déplace la CA avec lui.
	perso.classe_armure = FicheEntite.BASE_DE_LA_CA

	# ⭐ LE NIVEAU DE DÉPART (debug, voir GameConstants.NIVEAU_DEPART) : à 1, le défaut, rien ne se
	# passe. Au-delà, la recrue arrive déjà hissée, d'une vraie montée par niveau.
	logs.append_array(perso.appliquer_le_niveau_de_depart())

	# ⭐⭐⭐ SON SIGNE DE CHANCE (demande de l'auteur, 10 déc. 2026) : chaque recrue en TIRE UN au sort en
	# arrivant — c'est l'influence du score de Chance sur les personnages, et elle vit dans `SignesDeChance`
	# pour que la création et l'arrivée d'un personnage de ROSTER disent exactement la même chose (voir
	# FicheEntite.arriver_du_roster). ⚠️ Rien en d100, et rien si le dossier est vide.
	var signe := SignesDeChance.donner_a(perso)
	if signe != null:
		logs.append(SignesDeChance.get_texte(signe))

	return {
		"succes": true,
		"personnage": perso,
		"logs": logs,
		# ⚠️ Le niveau annoncé est celui de la FICHE, jamais un « 1 » figé : avec un départ plus haut,
		# la phrase doit dire ce qui est.
		"message": "%s, %s %s, rejoint la guilde (niveau %d)." % [
			perso.nom, nom_race, nom_classe, perso.level
		]
	}


## ==============================================================================
## LA DOTATION DE LA CLASSE
## ==============================================================================

## ⭐ LA MARQUE DE LA DOTATION : ce qui sépare l'épée que la classe remet de l'épée du même nom
## qu'on achète en boutique — celle-là se revend, celle-ci non. Le nom devient « Épée de recrue ».
const SUFFIXE_DE_RECRUE: String = " de recrue"


## ⭐ LA DOTATION : ce que la CLASSE remet à l'aventurier qui l'embrasse (DefinitionClasse
## .equipement_de_depart) — ET, depuis le 6 janvier 2027, ce que son BACKGROUND lui met dans le sac
## (DefinitionBackground.objets_de_depart). Renvoie les phrases à écrire au journal — vide si ni l'une ni
## l'autre ne déclare rien, ce qui est le cas par défaut : **la création est alors exactement ce qu'elle était**.
##
## ⭐⭐⭐⭐⭐ UNE SEULE PORTE POUR LES DEUX (décision du 6 janv. 2027) : le sac d'un aventurier ne se remplit qu'ICI, et
## la marque ci-dessous ne se pose qu'ici. Un second chemin pour le background aurait recopié la boucle — donc la
## règle de la copie invendable, et le jour où elle change, la recopie oubliée.
##
## ⚠️⚠️ CHAQUE PIÈCE EST DONNÉE **NON VENDABLE** : c'est une COPIE marquée `sellable = false`, et
## c'est elle qui ferme la boucle que l'auteur a signalée — créer un personnage, revendre son
## équipement, créer un autre, recommencer (de l'or infini, et sans fin). La marque est posée sur la
## COPIE, jamais sur la ressource : le même objet ramassé dans un coffre reste vendable.
##
## ⚠️ ELLE RESTE JETABLE (`droppable` intact) : c'est le seul chemin de sortie d'une pièce
## invendable, et le retirer remplirait le sac de choses dont on ne peut rien faire (voir
## FicheItem.peut_etre_jete). Seul un objet de QUÊTE se refuse au rebut.
##
## ⭐ ELLE EST PORTÉE D'OFFICE quand elle le peut : un aventurier qui part avec son épée l'a à la
## main, pas dans son sac. Une pièce qui ne se met pas — une potion, une arme dont les conditions ne
## sont pas remplies — reste au sac, et JAMAIS la création n'échoue pour ça.
static func donner_l_equipement_de_depart(perso: FicheEntite) -> Array[String]:
	var logs: Array[String] = []
	if perso == null:
		return logs

	# ⚠️ LA CLASSE ABSENTE N'ARRÊTE PLUS RIEN (voir juste en dessous) : c'est le background qui décide de la suite.
	var def_classe := perso.get_definition_classe()
	if def_classe != null:
		for ligne in def_classe.equipement_de_depart:
			logs.append_array(_donner_une_dotation(perso, ligne, "Dotation"))

	# ⭐⭐⭐ LE PASSÉ : les mêmes lignes, la même forme `{ item, quantite }`, la même marque de recrue — et une ligne
	# de journal à part, pour que le joueur lise ce qui vient de sa classe et ce qui vient de son passé.
	var def_background: DefinitionBackground = perso.get_definition_background()
	if def_background != null:
		for ligne in def_background.objets_de_depart:
			logs.append_array(_donner_une_dotation(perso, ligne, "Dotation du passé"))
	return logs


## UNE ligne de dotation (`{ item, quantite }`) : la copie invendable, l'équipement d'office quand la pièce s'y
## prête, et SA phrase de journal. Séparée pour que la classe et le background la lisent tous les deux — c'est la
## seule différence entre les deux, le mot qui ouvre la phrase.
static func _donner_une_dotation(
	perso: FicheEntite,
	ligne: Variant,
	intitule: String
) -> Array[String]:
	var logs: Array[String] = []
	if perso == null or not (ligne is Dictionary):
		return logs
	var modele: FicheItem = ligne.get("item", null)
	if modele == null:
		return logs
	var quantite := int(ligne.get("quantite", 1))
	if quantite <= 0:
		quantite = 1
	var portees := 0
	for _exemplaire in range(quantite):
		var copie := modele.creer_copie()
		copie.sellable = false
		copie.nom = modele.nom + SUFFIXE_DE_RECRUE
		copie.nom_non_identifie = modele.nom_non_identifie + SUFFIXE_DE_RECRUE
		perso.inventaire.append(copie)
		# ⚠️ Le sac d'ABORD, l'équipement ensuite : `equiper_item` RETIRE l'objet du sac (voir
		# FicheEntite.equiper_item). Si elle ne se porte pas, elle y reste — c'est tout.
		if perso.equiper_item(copie).succes:
			portees += 1
	logs.append("%s : %s%s%s%s." % [
		intitule,
		modele.get_nom_affiche(),
		SUFFIXE_DE_RECRUE,
		"" if quantite == 1 else " ×%d" % quantite,
		"" if portees == quantite else " (%d au sac)" % (quantite - portees)
	])
	return logs

## Monte le personnage d'un niveau SI LA PARTIE LE DEMANDE (voir ConfigurationPartie.mode_montee) :
## c'est le CHEMIN DU CENTRE D'ENTRAÎNEMENT, et il n'a de sens qu'en mode ENTRAINEMENT — dans les
## deux autres, la montée passe par la fiche (l'XP tout de suite, ou après un repos).
## Renvoie { "succes", "message", "cout", "logs" } — `cout` est l'or à déduire par l'appelant (0
## quand la classe ne déclare aucun coût : la montée y est alors GRATUITE).
static func entrainer(perso: FicheEntite, or_disponible: int) -> Dictionary:
	if perso == null:
		return _echec("Aucun aventurier sélectionné.")
	if DefinitionsPersonnage.get_mode_montee() != GameConstants.ModeMontee.ENTRAINEMENT:
		return _echec("La montée ne se fait pas au centre d'entraînement (%s)." % GameConstants.get_nom_mode_montee(DefinitionsPersonnage.get_mode_montee()))
	if perso.plafond_atteint():
		return _echec("%s a atteint son niveau maximum (%d)." % [perso.nom, perso.niveau_maximum()])
	if not perso.peut_monter_niveau(or_disponible):
		return _echec(raison_refus(perso, or_disponible))

	# ⭐ ON PAIE CE QUE LA CLASSE DÉCLARE — et rien du tout quand elle ne déclare aucun coût : la seule
	# limitation est alors d'être dans une ville qui a un centre (c'est cet écran, et lui seul, qui
	# appelle cette fonction).
	var cout := perso.cout_entrainement()

	var logs := perso.augmenter_niveau()
	return {
		"succes": true,
		"message": "%s s'entraîne et passe au niveau %d." % [perso.nom, perso.level],
		"cout": cout,
		"logs": logs
	}


## Pourquoi la montée de niveau est refusée (texte pour l'interface)
static func raison_refus(perso: FicheEntite, or_disponible: int) -> String:
	if perso == null:
		return "Aucun aventurier sélectionné."
	if perso.plafond_atteint():
		return "%s a atteint son niveau maximum (%d)." % [perso.nom, perso.niveau_maximum()]

## ⭐ L'XP D'ABORD : elle est la condition de TOUS les modes (voir FicheEntite.peut_monter_niveau) —
## c'est elle qui manquait au centre d'entraînement, où l'on montait donc sans fin dès la création.
	var manque_xp := perso.xp_requis_prochain_niveau() - perso.xp_actuelle
	if manque_xp > 0:
		if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.REPOS:
			return "Il manque %d XP (il en a %d sur %d) — ou du repos, car un niveau se prend en se couchant." % [
				manque_xp, perso.xp_actuelle, perso.xp_requis_prochain_niveau()
			]
		return "Il manque %d XP (il en a %d sur %d)." % [
			manque_xp, perso.xp_actuelle, perso.xp_requis_prochain_niveau()
		]

	# …PUIS ce que le mode ajoute : au centre, l'or que la CLASSE réclame pour l'entraînement.
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return "Il faut %d pièce(s) d'or pour l'entraînement (il en reste %d)." % [
			perso.cout_entrainement(), or_disponible
		]
	return "Il faut avoir reposé (campement ou auberge) pour monter de niveau."


static func _echec(message: String) -> Dictionary:
	return { "succes": false, "personnage": null, "logs": [], "message": message, "cout": 0 }
