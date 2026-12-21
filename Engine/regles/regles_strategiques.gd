class_name ReglesStrategiques
extends ReglesD100

## ⭐⭐⭐ LES RÈGLES DU MODE STRATÉGIQUE (21 déc. 2026) — les formules de l'auteur, écrites UNE fois.
##
## Ce mode joue sur le MÊME socle que le d100 (`extends ReglesD100`) : les dégâts, les résistances, les
## absorptions, les effets, les sauvegardes et les pouvoirs sont identiques au d100, mot pour mot — l'auteur
## l'a dit : « le calcul des dégâts est inchangé, tout est identique ». Ce qui change tient en quatre lignes :
##
##   1. ce qui TOUCHE :  70 + (2·Skill + Luck) − (2·Speed + Luck) + bonus d'arme, borné 0..100
##   2. ce qui CRITIQUE : (0,5·Skill + Luck) − (0,5·Speed + Luck) + bonus d'arme, borné 0..100
##   3. les COUPS par attaque : 1 + 0,2·(Speed attaquant − Speed défenseur), arrondi vers le bas, minimum 1
##   4. L'ORDRE DU TOUR : pas d'initiative — toutes les unités du joueur, puis toutes celles d'en face
##
## ⭐⭐ LE VOCABULAIRE (voir GameConstants.NOMS_DE_CARACTERISTIQUE_PAR_MODE) — le mode renomme ce que le d100
## appelait autrement, SANS toucher aux clés du code :
##   • Skill  = `dexterite`  (la Dextérité du moteur)
##   • Speed  = `agilite`    (l'Agilité)
##   • Luck   = `chance`     (la Chance du d20, septième caractéristique de ce mode)
##
## ⚠️⚠️ L'ATTAQUE ET LA DÉFENSE DU d100 (`att`/`def`, soit Force et Constitution) NE SERVENT PLUS À TOUCHER ici :
## elles restent les valeurs des DÉGÂTS (inchangées), et c'est TOUT — le d100 les comparait pour toucher, ce mode
## ne le fait plus. C'est la seule règle du d100 que ce fichier remplace vraiment.
##
## ⚠️ TOUT PASSE PAR `get_stat_totale` (demande de l'auteur) : un objet, un don, un état ou une montée de niveau
## qui donne « +2 en Dextérité » compte donc dans le toucher sans que rien n'ait à le savoir.

## Le toucher de base du mode, en pour cent — la constante de la formule de l'auteur, au même endroit que le reste.
const BASE_DE_TOUCHE: int = 70
## Ce qu'un point de Vitesse (l'Agilité) change au nombre de coups d'un attaquant plus rapide que sa cible.
const COUPS_PAR_POINT_DE_VITESSE: float = 0.2


## ==============================================================================
## LES TROIS CARACTÉRISTIQUES QUI COMPTENT, lues AU TOTAL (base + objets + dons + états)
## ==============================================================================

static func skill(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale("dexterite")


static func speed(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale("agilite")


static func luck(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_stat_totale("chance")


## ==============================================================================
## 1. TOUCHER, 2. CRITIQUE — les deux pourcentages du même dé
## ==============================================================================

## CE QUI FAIT TOUCHER : `2·Skill + Luck` de l'attaquant.
##
## ⚠️ La moitié de la formule vit ici, et l'autre moitié chez la cible (voir evasion) : c'est ainsi que les
## chiffres restent lisibles dans le journal (« 74 % pour toucher »), et qu'un écran peut montrer les deux
## termes séparément sans refaire le calcul.
static func precision_offensive(attaquant: FicheEntite) -> int:
	return 2 * skill(attaquant) + luck(attaquant)


## CE QUI FAIT RATER : `2·Speed + Luck` de la cible.
static func evasion(defenseur: FicheEntite) -> int:
	return 2 * speed(defenseur) + luck(defenseur)


## LE POURCENTAGE DE TOUCHER — borné entre 0 et 100 (demande de l'auteur).
##
## `bonus_arme` : ce que l'ARME ajoute au toucher. ⚠️⚠️ IL N'EXISTE PAS ENCORE, ET LA FORMULE EST ÉCRITE POUR LE
## JOUR OÙ IL EXISTERA : le d100 ne peut pas prêter son « to hit bonus » (il y est un bonus d'ATTAQUE, donc de
## DÉGÂTS), l'auteur l'a dit — un objet du mode stratégique devra donc porter son propre champ. En attendant, le
## paramètre vaut 0 et la formule est complète.
static func chances_de_toucher(attaquant: FicheEntite, defenseur: FicheEntite, bonus_arme: int = 0) -> int:
	return clampi(BASE_DE_TOUCHE + precision_offensive(attaquant) - evasion(defenseur) + bonus_arme, 0, 100)


## CE QUI AIDE À CRITIQUER : `0,5·Skill + Luck` de l'attaquant.
##
## ⚠️ LA DEMI-CARACTÉRISTIQUE EST ARRONDIE VERS LE BAS (voir _moitie), comme le « arrondi à l'inférieur » que
## l'auteur a écrit pour le nombre de coups : les deux formules se lisent donc de la même façon. C'est la seule
## précision qu'il n'avait pas chiffrée, et elle est ici, à un seul endroit, si elle doit changer.
static func precision_critique(attaquant: FicheEntite) -> int:
	return _moitie(skill(attaquant)) + luck(attaquant)


## CE QUI AIDE À ÉVITER LE CRITIQUE : `0,5·Speed + Luck` de la cible.
static func esquive_critique(defenseur: FicheEntite) -> int:
	return _moitie(speed(defenseur)) + luck(defenseur)


## LE POURCENTAGE DE CRITIQUE — borné entre 0 et 100, avec le même `bonus_arme` que le toucher (et la même
## raison de valoir 0 pour l'instant).
##
## ⚠️ RIEN NE L'OPPOSE AU TOUCHER ICI : un critique supérieur au toucher le reste (la règle de l'auteur est lue
## telle quelle — on juge le critique EN PREMIER, donc un coup qui n'aurait pas touché peut critiquer). Une cible
## d'Agilité minuscule met d'ailleurs le toucher à 100 % : les deux se rejoignent d'eux-mêmes.
static func chances_de_critique(attaquant: FicheEntite, defenseur: FicheEntite, bonus_arme: int = 0) -> int:
	return clampi(precision_critique(attaquant) - esquive_critique(defenseur) + bonus_arme, 0, 100)


static func _moitie(valeur: int) -> int:
	return int(floor(float(valeur) / 2.0))


## ==============================================================================
## 3. LE NOMBRE DE COUPS D'UNE ATTAQUE
## ==============================================================================

## `1 + 0,2·(Speed attaquant − Speed défenseur)`, arrondi vers le bas, minimum 1 (formule de l'auteur).
##
## ⚠️ LA FORMULE EST CALCULÉE EN FLOTTANT, PAS EN ENTIER : `0,2 × 6` vaut 1,2 et l'arrondi final (vers le bas, de
## la SOMME) donne 2 — un calcul en entiers par pas de « 1 coup tous les 5 points » donnerait exactement la même
## table, mais une division tronquée à chaque étape s'en écarterait sur les valeurs impaires.
##
## ⚠️ LE DÉFENSEUR EST NÉCESSAIRE, et c'est une différence avec la table de classe du d100 (où le nombre de coups
## ne dépend que de l'attaquant) : ici, contre plus rapide que soi, on frappe MOINS qu'une fois par action — et le
## plancher de 1 est donc bien un plancher, pas une évidence.
func nombre_de_coups(attaquant: FicheEntite, defenseur: FicheEntite) -> int:
	var ecart := speed(attaquant) - speed(defenseur)
	return maxi(1, int(floor(1.0 + COUPS_PAR_POINT_DE_VITESSE * float(ecart))))


## ==============================================================================
## 4. L'ORDRE DU TOUR : AUCUNE INITIATIVE
## ==============================================================================

## ⭐⭐⭐ CE MODE NE TIRE PAS L'INITIATIVE (décision de l'auteur : « pas d'initiative, le joueur joue ses unités,
## ensuite l'adversaire joue ses unités »). L'ordre se lit donc sur la LISTE, et c'est `_tous_les_combattants`
## qui la donne déjà dans le bon sens : la troupe, ses invoqués, puis les groupes d'en face.
func a_une_initiative() -> bool:
	return false


## Inerte, et c'est voulu : personne ne demande la valeur (voir a_une_initiative), mais un appelant qui la demande
## quand même reçoit 0 pour tout le monde — donc l'ordre reçu, sans tirage caché.
func jet_initiative(_cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	return 0


## ==============================================================================
## L'ISSUE D'UN COUP : UN SEUL d100, DEUX POURCENTAGES
## ==============================================================================

## « On jette le d100 : si ≤ critique, critique ; si ≤ toucher, touche ; sinon raté. »
##
## ⭐⭐ C'EST LA SEULE RÈGLE DU d100 QUE CE FICHIER REMPLACE — le dé, la valeur brute et les options du pouvoir sont
## ceux du d100 (voir ReglesD100.resoudre_capacite, qui appelle ici), et tout ce qui suit (dégâts, résistances,
## absorptions, effets, sauvegardes) reste IDENTIQUE.
##
## ⚠️ CE MODE NE CONNAÎT PAS L'EFFLEUREMENT (le multiplicateur 0,5 du d100, la « touche de justesse ») : les trois
## issues de l'auteur sont le critique, la touche et le raté. Un pouvoir qui demandait des demi-dégâts sur
## effleurement (`demi_degats_si_effleure`) n'en obtient donc jamais ici — il frappe ou il rate.
## ⚠️ ET LE CRITIQUE PEUT TOUJOURS ÊTRE ANNULÉ PAR LA CIBLE (sa résistance au critique, voir
## `ReglesCombat.le_critique_est_annule`) : cette règle-là n'appartient pas au mode, elle est celle de la cible.
func _issue_de_touche(_val: int, _facteur: float, jet: int, params: ParametresD100, _malus_seuil: int = 0,
		defenseur: FicheEntite = null, attaquant: FicheEntite = null) -> Dictionary:
	var toucher := chances_de_toucher(attaquant, defenseur)
	var critique := chances_de_critique(attaquant, defenseur)

	var multiplicateur := 0.0
	if jet <= critique:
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


## LE SYSTÈME, EN UNE PHRASE (journal, écran de règles).
func nom_du_systeme() -> String:
	return "stratégique (d100, sans initiative)"
