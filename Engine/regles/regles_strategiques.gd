class_name ReglesStrategiques
extends ReglesD100

## LE PLANCHER DES DÉGÂTS EST ZÉRO ICI, contre 1 en d100 : le d100 du classeur garantit un point par coup qui
## porte, ici un coup qui ne passe pas vaut zéro. C'est la seule ligne de ce fichier qui touche aux dégâts,
## et elle ne change aucune formule : les attaques du mode frappent 1 à 3 fois, et trois coups faibles ne
## doivent pas valoir trois points garantis.
func plancher_des_degats() -> int:
	return 0



## LES RÈGLES DU MODE STRATÉGIQUE — les formules, écrites UNE fois.
##
## Même socle que le d100 (`extends ReglesD100`) : dégâts, résistances, absorptions, effets, sauvegardes et
## pouvoirs sont identiques. Quatre lignes changent :
##
##   1. ce qui TOUCHE :  70 + (2·Skill + Luck) − (2·Speed + Luck) + bonus, borné 0..100
##   2. ce qui CRITIQUE : (0,5·Skill + Luck) − (0,5·Speed + Luck) + bonus, borné 0..100
##   3. les COUPS par attaque : 1 + 0,2·(Speed attaquant − Speed défenseur), arrondi vers le bas, minimum 1
##   4. L'ORDRE DU TOUR : pas d'initiative — toutes les unités du joueur, puis toutes celles d'en face
##
## Deux profils, parce qu'un sort ne touche pas comme une épée : l'ATTAQUE DE BASE (l'arme tenue) se juge
## sur Skill contre Speed, un POUVOIR (un sort, une capacité) sur Magie contre Résistance ; les deux ont leur
## variante de critique. Le bonus de toucher vient de l'ARME (`FicheItem.bonus_toucher`) ou de la CAPACITÉ
## (`FicheCapacite.bonus_toucher`).
##
## VOCABULAIRE (voir GameConstants.NOMS_DE_CARACTERISTIQUE_PAR_MODE) — le mode renomme sans toucher aux clés
## du code : Skill = `dexterite`, Speed = `agilite`, Magie = `intelligence`, Résistance = `mental`,
## Luck = `chance` (la Chance du d20, septième caractéristique de ce mode).
##
## `att`/`def` (Force, Constitution + équipement) ne servent PAS à toucher ici : la touche se juge sur la
## paire que DÉCLARE chaque capacité (`ReglesD100.parametres_de_l_attaque_de_base()` pour une attaque sans
## capacité — voir `ATTAQUE_DE_BASE_*` dans `regles_d100.gd`). Ils restent les valeurs des DÉGÂTS. Tout passe
## par `get_stat_totale` : un objet, un don, un état ou une montée de niveau comptent dans le toucher.

## Le toucher de base du mode, en pour cent (constante de la formule).
const BASE_DE_TOUCHE: int = 70
## Ce qu'un point de Vitesse (l'Agilité) change au nombre de coups d'un attaquant plus rapide que sa cible.
const COUPS_PAR_POINT_DE_VITESSE: float = 0.2

## LA CONTRE-ATTAQUE EST OUVERTE, ET C'EST LE POINT DU MODE.
##
## C'est une règle de MODE, pas de système : les SYSTÈMES sont d20, d100 et srpg ; les MODES classique,
## tactique et stratégique. La contre-attaque appartient au STRATÉGIQUE SEUL.
##
## ACTIVE PAR DÉFAUT. La constante ouvre une POSSIBILITÉ : chaque attaque décide ensuite si elle la donne,
## par sa donnée (`FicheItem.riposte_active` / `FicheCapacite.riposte_active`, FAUX par défaut).
##
## La riposte d'un EFFET (`ApplicationEffets`, « Riposte de X ! ») est autre chose : elle inflige ses dégâts
## et ses états SANS jet, tout de suite, au corps à corps. Ici c'est un NOUVEAU JET D'ATTAQUE, avec son
## animation et sa ligne de journal, APRÈS la première attaque — voir `ouvre_une_contre_attaque`.
const CONTRE_ATTAQUE_ACTIVE: bool = true

## LES DEUX PROFILS DE CARACTÉRISTIQUES — les clés du code, jamais les mots affichés :
##   • L'ATTAQUE DE BASE — l'arme tenue — se juge sur Skill contre Speed ;
##   • UN POUVOIR — un sort, une capacité — se juge sur Magie contre Résistance.
## L'ordre compte : [0] est la caractéristique de l'ATTAQUANT, [1] celle du DÉFENSEUR.
const CARACTERISTIQUES_DE_L_ATTAQUE: Array[String] = ["dexterite", "agilite"]
const CARACTERISTIQUES_D_UN_POUVOIR: Array[String] = ["intelligence", "mental"]


## ==============================================================================
## LES CINQ CARACTÉRISTIQUES QUI COMPTENT, lues AU TOTAL (base + objets + dons + états)
## ==============================================================================

static func skill(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale(CARACTERISTIQUES_DE_L_ATTAQUE[0])


static func speed(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale(CARACTERISTIQUES_DE_L_ATTAQUE[1])


static func magie(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale(CARACTERISTIQUES_D_UN_POUVOIR[0])


static func resistance(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale(CARACTERISTIQUES_D_UN_POUVOIR[1])


static func luck(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale("chance")


## ==============================================================================
## 1. TOUCHER, 2. CRITIQUE — deux profils, quatre pourcentages, un seul dé
## ==============================================================================

## LES FORMULES SONT ÉCRITES TELLES QUELLES, terme à terme, et pas factorisées.
## La demi-caractéristique du critique est arrondie vers le bas (`_moitie`), comme le nombre de coups.

## L'ATTAQUE DE BASE — Skill contre Speed. `bonus` : ce que l'arme ajoute (voir bonus_de_toucher).
static func chances_de_toucher(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(BASE_DE_TOUCHE + 2 * skill(attaquant) + luck(attaquant)
		- 2 * speed(defenseur) - luck(defenseur) + bonus, 0, 100)


static func chances_de_critique(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(_moitie(skill(attaquant)) + luck(attaquant)
		- _moitie(speed(defenseur)) - luck(defenseur) + bonus, 0, 100)


## UN POUVOIR — Magie contre Résistance. Seule différence avec l'attaque de base : les noms — la même base de
## 70, le même Luck des deux côtés, le même plafond de 100.
static func chances_de_toucher_du_pouvoir(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(BASE_DE_TOUCHE + 2 * magie(attaquant) + luck(attaquant)
		- 2 * resistance(defenseur) - luck(defenseur) + bonus, 0, 100)


static func chances_de_critique_du_pouvoir(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(_moitie(magie(attaquant)) + luck(attaquant)
		- _moitie(resistance(defenseur)) - luck(defenseur) + bonus, 0, 100)


static func _moitie(valeur: int) -> int:
	return int(floor(float(valeur) / 2.0))


## ==============================================================================
## LES DEUX CHAMPS DU MODE : ce qui frappe porte son bonus
## ==============================================================================

## L'ARME TENUE EN MAIN PRINCIPALE (voir GameConstants.SlotType.MAIN_D) — c'est la même main que lit le combat
## tactique pour les coups d'un monstre. Rend null quand il n'y a rien dans cette main.
static func arme_de(attaquant: FicheEntite) -> FicheItem:
	if attaquant == null:
		return null
	return attaquant.equipement.get(GameConstants.SlotType.MAIN_D)


## LE BONUS DE TOUCHER de ce qui frappe : celui de la CAPACITÉ quand c'est un pouvoir, celui de l'ARME TENUE
## quand c'est l'attaque de base. Ces deux champs n'existent que pour ce mode (`FicheItem.bonus_toucher`,
## `FicheCapacite.bonus_toucher`) : partout ailleurs ils valent 0.
##
## Les effets conditionnels s'y ajoutent (voir `BonusConditionnels`), ce qui fait vivre le TRIANGLE DES ARMES
## — une épée « forte contre les haches » donne son `BONUS_TOUCHER` quand l'adversaire tient une hache. Le
## DÉFENSEUR est donc FACULTATIF : un appelant qui ne le connaît pas (la fiche de personnage, qui n'a
## personne en face) obtient la part inconditionnelle, et aucun dé ne s'y tire.
static func bonus_de_toucher(attaquant: FicheEntite, capacite: FicheCapacite = null,
		defenseur: FicheEntite = null) -> int:
	# UN POUVOIR PORTE SON PROPRE BONUS, PLUS CELUI DE L'OBJET TENU : le bâton aide le sort et le sort garde sa
	# propre précision, les deux s'additionnent. La FICHE, elle, ne peut montrer que la part de l'objet (voir
	# puissance_magique) : le bonus d'un pouvoir dépend du pouvoir, qu'elle ne connaît pas.
	var conditionnels := BonusConditionnels.du_coup(attaquant, defenseur, capacite) if defenseur != null else {}
	if capacite != null:
		return capacite.bonus_toucher + bonus_de_puissance(attaquant) \
			+ BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_PUISSANCE)
	var arme := arme_de(attaquant)
	return (arme.bonus_toucher if arme != null else 0) \
		+ BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_TOUCHER)


## LE BONUS DE PRÉCISION MAGIQUE DE L'OBJET TENU : le pendant magique de bonus_de_toucher, et la part que la
## fiche affiche dans sa ligne PWR (voir puissance_magique).
## Même source que les deux autres (voir arme_de) : l'objet de la MAIN PRINCIPALE — bâton, grimoire,
## focaliseur —, comme c'est là que se tient l'arme qui frappe.
static func bonus_de_puissance(attaquant: FicheEntite) -> int:
	var arme := arme_de(attaquant)
	return arme.bonus_power if arme != null else 0


## Le même bonus, pour le CRITIQUE. Voir FicheCapacite.bonus_critique : sur un pouvoir SANS DÉGÂT, ce bonus ne
## change rien au résultat (le pourcentage est calculé, mais le coup reste une simple touche).
## Même règle que `bonus_de_toucher` : le DÉFENSEUR est facultatif, et il faut le donner pour que les effets
## conditionnels comptent.
static func bonus_de_critique(attaquant: FicheEntite, capacite: FicheCapacite = null,
		defenseur: FicheEntite = null) -> int:
	var conditionnels := BonusConditionnels.du_coup(attaquant, defenseur, capacite) if defenseur != null else {}
	var du_campement := BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_CRITIQUE)
	if capacite != null:
		return capacite.bonus_critique + du_campement
	var arme := arme_de(attaquant)
	return (arme.bonus_critique if arme != null else 0) + du_campement


## CETTE CAPACITÉ SE JUGE-T-ELLE SUR LES CARACTÉRISTIQUES PHYSIQUES ?
##
## Vrai pour l'ATTAQUE DE BASE (aucune capacité : l'arme tenue) et pour une technique martiale
## (`FicheCapacite.attaque_physique`), faux pour un pouvoir ordinaire, jugé sur Magie et Résistance.
## Un seul endroit décide, et les deux calculs l'appellent — celui de l'issue et celui des pourcentages
## affichés.
static func profil_physique(capacite: FicheCapacite = null) -> bool:
	return capacite == null or capacite.attaque_physique


## ==============================================================================
## 3. LE NOMBRE DE COUPS D'UNE ATTAQUE
## ==============================================================================

## `1 + 0,2·(Speed attaquant − Speed défenseur)`, arrondi vers le bas, minimum 1.
##
## La formule est calculée en flottant, pas en entier : `0,2 × 6` vaut 1,2 et l'arrondi final (vers le bas, de
## la SOMME) donne 2 — un pas de « 1 coup tous les 5 points » s'écarterait sur les valeurs impaires.
## Le défenseur est nécessaire : contrairement à la table de classe du d100, contre plus rapide que soi on
## frappe MOINS qu'une fois par action.
## C'est un nombre PAR ACTION : il compte les coups d'UNE attaque, pas d'un tour.
func nombre_de_coups(attaquant: FicheEntite, defenseur: FicheEntite) -> int:
	var ecart := speed(attaquant) - speed(defenseur)
	return maxi(1, int(floor(1.0 + COUPS_PAR_POINT_DE_VITESSE * float(ecart))))


## ==============================================================================
## 4. L'ORDRE DU TOUR : AUCUNE INITIATIVE
## ==============================================================================

## CE MODE NE TIRE PAS L'INITIATIVE : l'ordre se lit sur la LISTE, que `_tous_les_combattants` donne déjà dans
## le bon sens — la troupe, ses invoqués, puis les groupes d'en face.
func a_une_initiative() -> bool:
	return false


## Inerte, et c'est voulu : personne ne demande la valeur (voir a_une_initiative), mais un appelant qui la
## demande quand même reçoit 0 pour tout le monde — donc l'ordre reçu, sans tirage caché.
func jet_initiative(_cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	return 0


## ==============================================================================
## L'ISSUE D'UN COUP : UN SEUL d100, DEUX POURCENTAGES
## ==============================================================================

## « On jette le d100 : si ≤ critique, critique ; si ≤ toucher, touche ; sinon raté. »
##
## C'EST LA SEULE RÈGLE DU d100 QUE CE FICHIER REMPLACE — le dé, la valeur brute et les options du pouvoir sont
## ceux du d100 (voir ReglesD100.resoudre_capacite, qui appelle ici), et tout ce qui suit (dégâts, résistances,
## absorptions, effets, sauvegardes) reste IDENTIQUE.
##
## Le profil se choisit ici : un POUVOIR se juge sur Magie contre Résistance, une attaque de base sur Skill
## contre Speed (voir CARACTERISTIQUES_*). C'est la CAPACITÉ reçue qui le dit, non les seuils du classeur.
## Ce mode ne connaît pas l'EFFLEUREMENT : les trois issues sont le critique, la touche et le raté, et
## `demi_degats_si_effleure` n'a donc aucun effet ici.
## Le critique peut être annulé par la cible (sa résistance au critique, voir
## `ReglesCombat.le_critique_est_annule`) : cette règle est celle de la cible, pas du mode.
@warning_ignore("shadowed_variable_base_class")
func _issue_de_touche(_val: int, _facteur_du_coup: float, jet: int, params: ParametresD100, _malus_seuil: int = 0,
		defenseur: FicheEntite = null, attaquant: FicheEntite = null,
		capacite: FicheCapacite = null) -> Dictionary:
	var physique := profil_physique(capacite)
	# LE DÉFENSEUR PASSE AUX DEUX BONUS : sans lui, les effets conditionnels du triangle (« +5 au toucher
	# contre une hache ») seraient invisibles au dé alors qu'ils s'affichent à l'écran. Même porte que
	# `pourcentages_du_coup`, donc le dé et l'affichage ne peuvent pas diverger.
	var toucher := chances_de_toucher(attaquant, defenseur, bonus_de_toucher(attaquant, capacite, defenseur)) if physique \
		else chances_de_toucher_du_pouvoir(attaquant, defenseur, bonus_de_toucher(attaquant, capacite, defenseur))
	var pourcentage_critique := chances_de_critique(attaquant, defenseur, bonus_de_critique(attaquant, capacite, defenseur)) if physique \
		else chances_de_critique_du_pouvoir(attaquant, defenseur, bonus_de_critique(attaquant, capacite, defenseur))

	# UN POUVOIR SANS DÉGÂT NE CRITIQUE PAS : le pourcentage est calculé — l'écran peut l'afficher —, mais un dé
	# qui tombe dedans reste une simple TOUCHE, parce qu'un critique n'a rien à majorer.
	var porte_des_degats := params.type_effet == GameConstants.Effect.DAMAGE

	var multiplicateur := 0.0
	if porte_des_degats and jet <= pourcentage_critique:
		multiplicateur = GameConstants.BASE_CRIT_MULTIPLIER
	elif jet <= toucher:
		multiplicateur = 1.0

	# Les options du pouvoir recadrent le résultat, comme partout ailleurs (voir ReglesD100._issue_de_touche) :
	# un pouvoir qui touche toujours touche, et un pouvoir sans critique ne critique pas.
	if params.touche_toujours and multiplicateur < 1.0:
		multiplicateur = 1.0
	if not params.autorise_critique and multiplicateur > 1.0:
		multiplicateur = 1.0
	if multiplicateur == GameConstants.BASE_CRIT_MULTIPLIER and le_critique_est_annule(defenseur):
		multiplicateur = 1.0

	var issue := ResultatAttaque.Issue.RATE
	if multiplicateur == GameConstants.BASE_CRIT_MULTIPLIER:
		issue = ResultatAttaque.Issue.CRITIQUE
	elif multiplicateur == 1.0:
		issue = ResultatAttaque.Issue.TOUCHE
	else:
		multiplicateur = 0.0
	return { "issue": issue, "multiplicateur": multiplicateur }


## LES DEUX POURCENTAGES D'UN COUP, pour l'écran et le journal. Un seul endroit les calcule, donc un écran ne
## peut pas en montrer d'autres que ceux qui sont jugés.
## Ils sont calculés MÊME quand ils ne servent à rien (un pouvoir sans dégât, une cible annulant le critique) :
## c'est ce que le joueur veut lire, et c'est le tirage qui décide.
func pourcentages_du_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	# LE PROFIL SE DEMANDE, il ne se devine pas (voir profil_physique) : une technique martiale se juge comme une
	# épée, et l'écran doit annoncer exactement ce que le dé va juger.
	if not profil_physique(capacite):
		return {
			"toucher": chances_de_toucher_du_pouvoir(attaquant, defenseur,
				bonus_de_toucher(attaquant, capacite, defenseur)),
			"critique": chances_de_critique_du_pouvoir(attaquant, defenseur,
				bonus_de_critique(attaquant, capacite, defenseur)),
		}
	return {
		"toucher": chances_de_toucher(attaquant, defenseur, bonus_de_toucher(attaquant, capacite, defenseur)),
		"critique": chances_de_critique(attaquant, defenseur, bonus_de_critique(attaquant, capacite, defenseur)),
	}


## ==============================================================================
## LES SIX VALEURS DE LA FEUILLE
## ==============================================================================
## LA FEUILLE DE PERSONNAGE LES MONTRE SOUS LEURS SIGLES — PRE (précision), ESQ (esquive), CRT (critique), EVI
## (évitement), PWR (touche en magie), RFL (esquive en magie) — et elles se calculent ICI, pas dans l'écran :
## la fiche lit ce que le combat juge.
##
## Ce sont les deux moitiés des deux formules de touche, mises à plat :
##
##     toucher (l'arme)    = 70 + PRE − ESQ + bonus de l'arme
##     toucher (un pouvoir)= 70 + PWR − RFL + bonus du pouvoir ET de l'objet tenu
##     critique (l'arme)   = 0,5·SKL + LCK − (0,5·SPD + LCK) + bonus de l'arme, soit CRT − EVI
##
## La base de 70 n'est PAS dans PRE : elle appartient au JEU (BASE_DE_TOUCHE), pas au personnage.
## Le bonus de l'ARME est dans PRE ET DANS CRT — le seul endroit où la fiche peut le montrer, puisque le
## bonus d'un POUVOIR dépend du pouvoir, qu'elle ne connaît pas. PWR ajoute le BONUS DE PRÉCISION MAGIQUE de
## l'objet tenu (`FicheItem.bonus_power`).
## Tout passe par `get_stat_totale` : un objet, un état ou une montée de niveau compte dans ces six chiffres.

## PRE — la précision : ce que l'attaquant apporte au toucher, ARME TENUE COMPRISE.
static func precision(creature: FicheEntite) -> int:
	return 2 * skill(creature) + luck(creature) + bonus_de_toucher(creature)


## ESQ — l'esquive : ce que la cible RETIRE au toucher de l'adversaire.
static func esquive(creature: FicheEntite) -> int:
	return 2 * speed(creature) + luck(creature)


## CRT — le critique : ce que l'attaquant apporte à ses chances de coup critique, ARME TENUE COMPRISE.
## La demi-caractéristique est arrondie vers le bas, comme dans chances_de_critique (voir `_moitie`) : les deux
## lisent le même chiffre, sans quoi la fiche annoncerait un point de plus que le dé.
static func critique(creature: FicheEntite) -> int:
	return _moitie(skill(creature)) + luck(creature) + bonus_de_critique(creature)


## EVI — l'évitement : ce que la cible RETIRE au critique de l'adversaire.
static func evitement(creature: FicheEntite) -> int:
	return _moitie(speed(creature)) + luck(creature)


## PWR — la touche en magie : ce qu'un POUVOIR de l'attaquant apporte au toucher, OBJET TENU COMPRIS.
static func puissance_magique(creature: FicheEntite) -> int:
	return 2 * magie(creature) + luck(creature) + bonus_de_puissance(creature)


## RFL — l'esquive en magie : ce que la cible RETIRE au toucher d'un pouvoir.
static func reflet_magique(creature: FicheEntite) -> int:
	return 2 * resistance(creature) + luck(creature)


## LES DEUX POURCENTAGES PARTENT AVEC LE RÉSULTAT : le journal et l'écran ne connaissent aucune formule, c'est
## le RÉSULTAT qui porte ce qui a été jugé (voir ResultatAttaque.pourcentage_toucher).
##
## On ENRICHIT ce que le d100 vient de résoudre, sans rien recalculer : dégâts, résistances, absorptions et
## effets restent son travail. Comme `resoudre_attaque` passe par ici, l'attaque de base en profite aussi.
func resoudre_capacite(attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null,
		defense_active: bool = false) -> ResultatAttaque:
	var resultat: ResultatAttaque = super(attaquant, cible, capacite, defense_active)
	if resultat == null:
		return resultat
	var pourcentages := pourcentages_du_coup(attaquant, cible, capacite)
	resultat.pourcentage_toucher = int(pourcentages.get("toucher", -1))
	resultat.pourcentage_critique = int(pourcentages.get("critique", -1))
	return resultat


## LE SYSTÈME, EN UNE PHRASE (journal, écran de règles).
func nom_du_systeme() -> String:
	return Traduction.texte("REGLE_STRATEGIQUE_NOM_DU_SYSTEME_TEXT")


## ==============================================================================
## LA CONTRE-ATTAQUE ET LA PORTÉE MINIMALE (règles du MODE STRATÉGIQUE)
## ==============================================================================

## La plus COURTE distance à laquelle cette créature peut frapper, en cases : ce que sa DONNÉE déclare
## (`range_squares_min` de l'arme tenue ou d'une attaque de base), et 1 quand rien ne dit rien — 0 étant
## « je ne dis rien » (la convention du projet), une arme muette frappe au contact.
##
## C'est la réciproque de la portée maximale (`portee_maximale_de`) : l'intervalle des deux se vérifie en un
## seul appel (`peut_frapper_a_distance`).
## Elle prend la PLUS PETITE des options : une seule option qui descend au contact — ou qui ne dit rien —
## répond 1, si bien qu'une créature qui porte un arc ET des griffes frappe au contact avec ses griffes. C'est
## l'inverse du maximum, qui prend la plus GRANDE sur la même liste d'options.
static func portee_minimale_de(creature: FicheEntite) -> int:
	if creature == null:
		return 1
	var minimum := 0
	var arme := creature.get_arme_equipee()
	if arme != null:
		minimum = _le_plus_petit(minimum, arme.range_squares_min)
	for attaque in creature.get_attaques_de_base():
		if attaque != null:
			minimum = _le_plus_petit(minimum, attaque.range_squares_min)
	return maxi(1, minimum)


## Le plus petit des deux minima, avec la convention du projet : une donnée MUETTE (0) vaut le contact (1), et un
## minimum encore inconnu (0) se laisse remplacer par le premier lu. Voir `portee_minimale_de`.
static func _le_plus_petit(minimum: int, lu: int) -> int:
	var candidat := maxi(1, lu)
	if minimum <= 0:
		return candidat
	return mini(minimum, candidat)


## La plus GRANDE distance à laquelle cette créature peut frapper : son arme — `range_squares` EN CASES, sinon sa
## bande `portee` — ET ses attaques de base, dont la portée se lit par la règle des zones (un cône porte à sa
## taille). La règle des zones est partagée avec l'écran du plateau
## (`ReglesTactiques.portee_effective_d_une_capacite`).
static func portee_maximale_de(creature: FicheEntite) -> int:
	if creature == null:
		return 1
	var portee: int = creature.portee
	var arme := creature.get_arme_equipee()
	if arme != null:
		portee = arme.range_squares if arme.range_squares > 0 else arme.portee
	for attaque in creature.get_attaques_de_base():
		if attaque != null:
			portee = maxi(portee, ReglesTactiques.portee_effective_d_une_capacite(attaque))
	return maxi(1, portee)


## CETTE CRÉATURE PEUT-ELLE FRAPPER À CETTE DISTANCE ? L'intervalle des deux portées, et rien d'autre.
##
## La distance se mesure entre les CORPS (`PlateauTactique.distance_des_corps`) : c'est à l'appelant, qui seul
## connaît les cases, de la calculer.
## Le minimum vient de la DONNÉE (`range_squares_min` de l'arme ou de la capacité, 0 = muet = contact permis) —
## un arc ne frappe donc pas au corps à corps — et se lit sur LES OPTIONS de la créature
## (`portee_minimale_de`).
static func peut_frapper_a_distance(creature: FicheEntite, distance: int) -> bool:
	return distance >= portee_minimale_de(creature) and distance <= portee_maximale_de(creature)


## La DONNÉE qui a porté le coup annonce-t-elle une riposte ? L'ARME tenue ou la CAPACITÉ lancée portent le même
## drapeau (`riposte_active`), faux par défaut.
static func la_source_ouvre_une_riposte(source: Variant) -> bool:
	if source is FicheItem:
		return (source as FicheItem).riposte_active
	if source is FicheCapacite:
		return (source as FicheCapacite).riposte_active
	return false


## QUI A DROIT À UNE CONTRE-ATTAQUE — la règle du mode, écrite UNE fois.
##
## Ce qu'elle exige, dans l'ordre :
##   • la règle est OUVERTE (`CONTRE_ATTAQUE_ACTIVE`) et le coup n'a pas déjà donné lieu à une riposte
##     (`deja_riposte`) : une attaque ouvre UNE contre-attaque, jamais une contre-attaque sur une
##     contre-attaque (voir `Combat._riposte_en_cours`) ;
##   • l'ATTAQUANT et le DÉFENSEUR sont là, et tous les deux VIVANTS ;
##   • l'attaque REÇUE ouvre la riposte : sa donnée l'annonce (`source`, l'arme tenue ou la capacité — voir
##     `la_source_ouvre_une_riposte`) ;
##   • l'attaquant est DANS L'INTERVALLE du défenseur (`peut_frapper_a_distance`) : un archer riposte à un
##     archer, un bretteur ne riposte pas à qui lui tire de trois cases.
##
## Elle ne lance aucun dé et ne modifie rien : l'appelant résout le second coup
## (`ActionsDeCombat.resoudre_un_coup`, rôles inversés — le défenseur devient l'attaquant) puis le met en scène :
## un délai, la seconde animation, la ligne de journal SOUS la première.
static func ouvre_une_contre_attaque(attaquant: FicheEntite, defenseur: FicheEntite, source: Variant,
		distance: int, deja_riposte: bool) -> bool:
	if not CONTRE_ATTAQUE_ACTIVE or deja_riposte:
		return false
	if attaquant == null or defenseur == null:
		return false
	if not attaquant.est_vivant() or not defenseur.est_vivant():
		return false
	if not la_source_ouvre_une_riposte(source):
		return false
	return peut_frapper_a_distance(defenseur, distance)
