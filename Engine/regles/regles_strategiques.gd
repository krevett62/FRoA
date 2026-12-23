class_name ReglesStrategiques
extends ReglesD100

## ⭐⭐⭐ LE PLANCHER DES DÉGÂTS EST ZÉRO ICI (21 déc. 2026, demande de l'auteur : « en SRPG, les dégâts mini sont bornés
## à 0, en d100 à 1 »).
##
## ⚠️⚠️ C'EST LA SEULE LIGNE DE CE FICHIER QUI TOUCHE AUX DÉGÂTS, ET ELLE NE CHANGE AUCUNE FORMULE : le d100 du classeur
## garantit un point par coup qui porte ; ici, un coup qui ne passe pas vaut zéro. La raison est dans le mode lui-même —
## ses attaques frappent 1 à 3 fois, et trois coups faibles ne doivent pas valoir trois points garantis.
func plancher_des_degats() -> int:
	return 0



## ⭐⭐⭐ LES RÈGLES DU MODE STRATÉGIQUE (21 déc. 2026) — les formules de l'auteur, écrites UNE fois.
##
## Ce mode joue sur le MÊME socle que le d100 (`extends ReglesD100`) : les dégâts, les résistances, les
## absorptions, les effets, les sauvegardes et les pouvoirs sont identiques au d100, mot pour mot — l'auteur
## l'a dit : « le calcul des dégâts est inchangé, tout est identique ». Ce qui change tient en quatre lignes :
##
##   1. ce qui TOUCHE :  70 + (2·Skill + Luck) − (2·Speed + Luck) + bonus, borné 0..100
##   2. ce qui CRITIQUE : (0,5·Skill + Luck) − (0,5·Speed + Luck) + bonus, borné 0..100
##   3. les COUPS par attaque : 1 + 0,2·(Speed attaquant − Speed défenseur), arrondi vers le bas, minimum 1
##   4. L'ORDRE DU TOUR : pas d'initiative — toutes les unités du joueur, puis toutes celles d'en face
##
## ⭐⭐⭐ ET IL Y A DEUX PROFILS, PARCE QU'UN SORT NE TOUCHE PAS COMME UNE ÉPÉE (21 déc. 2026, demande de l'auteur) :
##   • L'ATTAQUE DE BASE (l'arme tenue) se juge sur **Skill contre Speed** ;
##   • UN POUVOIR (un sort, une capacité) se juge sur **Magie contre Résistance**.
## Les deux profils ont leur variante de critique, et les mots sont ceux de la nomenclature du mode. ⚠️ Le bonus
## de toucher, lui, ne vient pas de la même poche : l'ARME pour l'attaque de base (`FicheItem.bonus_toucher`), la
## CAPACITÉ pour un pouvoir (`FicheCapacite.bonus_toucher`).
##
## ⭐⭐ LE VOCABULAIRE (voir GameConstants.NOMS_DE_CARACTERISTIQUE_PAR_MODE) — le mode renomme ce que le d100
## appelait autrement, SANS toucher aux clés du code :
##   • Skill       = `dexterite`      (la Dextérité du moteur)
##   • Speed       = `agilite`        (l'Agilité)
##   • Magie       = `intelligence`   (l'Intelligence)
##   • Résistance  = `mental`         (le Mental)
##   • Luck        = `chance`         (la Chance du d20, septième caractéristique de ce mode)
##
## ⚠️⚠️ L'ATTAQUE ET LA DÉFENSE DU d100 (`att`/`def`, soit Force et Constitution + équipement) NE SERVENT PAS À
## TOUCHER ICI — et depuis le 24 déc. 2026, elles ne servent plus à toucher dans le d100 non plus : là-bas, la
## touche se juge sur la paire que DÉCLARE chaque capacité (l'« Attack » du classeur compare Dextérité contre
## Agilité, et `ReglesD100.parametres_de_l_attaque_de_base()` fait de même pour une attaque qui n'en déclare
## aucune — voir les constantes `ATTAQUE_DE_BASE_*` en tête de `regles_d100.gd`). `att`/`def` restent, dans les
## DEUX systèmes, les valeurs des DÉGÂTS, et elles n'ont pas bougé.
##
## ⚠️ TOUT PASSE PAR `get_stat_totale` (demande de l'auteur) : un objet, un don, un état ou une montée de niveau
## qui donne « +2 en Dextérité » compte donc dans le toucher sans que rien n'ait à le savoir.

## Le toucher de base du mode, en pour cent — la constante de la formule de l'auteur, au même endroit que le reste.
const BASE_DE_TOUCHE: int = 70
## Ce qu'un point de Vitesse (l'Agilité) change au nombre de coups d'un attaquant plus rapide que sa cible.
const COUPS_PAR_POINT_DE_VITESSE: float = 0.2

## ⭐⭐⭐⭐⭐ LA CONTRE-ATTAQUE EST OUVERTE, ET C'EST LE POINT DU MODE (24 déc. 2026, demande de l'auteur : « une
## nouvelle règle pour le combat SRPG : la riposte »).
##
## ⚠️⚠️ C'EST UNE RÈGLE DE **MODE**, PAS DE SYSTÈME — et la distinction est celle de l'auteur : les trois SYSTÈMES
## sont **d20**, **d100** et **srpg** ; les trois MODES sont **classique**, **tactique** et **stratégique**. Tactique
## et stratégique partagent la base mais divergent sur des points nets — celui-ci en est un. La contre-attaque
## appartient au **STRATÉGIQUE SEUL** : le mode tactique et le couloir du classique ne la connaissent pas.
##
## ⭐⭐ ACTIVE PAR DÉFAUT — « c'est le point du mode stratégique » (l'auteur). ⚠️ Ce que cette constante ouvre est
## une POSSIBILITÉ : chaque attaque décide ensuite si elle la donne, par sa donnée
## (`FicheItem.riposte_active` / `FicheCapacite.riposte_active`, tous deux FAUX par défaut), donc une donnée muette
## n'ouvre rien et rien n'a changé tant que l'auteur n'allume pas.
##
## ⚠️⚠️ LA RIPOSTE D'UN EFFET (`ApplicationEffets`, « Riposte de X ! ») EST AUTRE CHOSE : elle inflige ses dégâts
## et ses états SANS jet, tout de suite, sur une attaque au corps à corps. Ici, c'est un NOUVEAU JET D'ATTAQUE,
## avec son animation et sa ligne de journal, APRÈS la première attaque — la règle est dans
## `ouvre_une_contre_attaque`, juste en bas.
const CONTRE_ATTAQUE_ACTIVE: bool = true

## ⭐⭐⭐ LES DEUX PROFILS DE CARACTÉRISTIQUES (21 déc. 2026, demande de l'auteur) — les clés du code, jamais les
## mots affichés :
##   • L'ATTAQUE DE BASE — l'arme tenue — se juge sur Skill contre Speed ;
##   • UN POUVOIR — un sort, une capacité — se juge sur Magie contre Résistance.
## ⚠️ L'ordre compte : [0] est la caractéristique de l'ATTAQUANT, [1] celle du DÉFENSEUR.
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

## ⚠️ LES FORMULES SONT ÉCRITES TELLES QUELLES, terme à terme, et pas factorisées : c'est le meilleur endroit pour
## vérifier d'un coup d'œil qu'elles disent bien ce que l'auteur a écrit.
##
## ⚠️ LA DEMI-CARACTÉRISTIQUE DU CRITIQUE EST ARRONDIE VERS LE BAS (`_moitie`), comme le « arrondi à l'inférieur »
## qu'il a écrit pour le nombre de coups : les formules se lisent donc de la même façon. C'est la seule précision
## qu'il n'avait pas chiffrée, et elle est ici, à un seul endroit, si elle doit changer.

## L'ATTAQUE DE BASE — Skill contre Speed. `bonus` : ce que l'arme ajoute (voir bonus_de_toucher).
static func chances_de_toucher(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(BASE_DE_TOUCHE + 2 * skill(attaquant) + luck(attaquant)
		- 2 * speed(defenseur) - luck(defenseur) + bonus, 0, 100)


static func chances_de_critique(attaquant: FicheEntite, defenseur: FicheEntite, bonus: int = 0) -> int:
	return clampi(_moitie(skill(attaquant)) + luck(attaquant)
		- _moitie(speed(defenseur)) - luck(defenseur) + bonus, 0, 100)


## UN POUVOIR — Magie contre Résistance (l'auteur : « pour les pouvoirs, on calculera le hit (%) à partir de
## 70 + 2·Int + Luck − (Res + Luck) + bonus_toucher du pouvoir »).
##
## ⚠️ C'EST LA SEULE DIFFÉRENCE AVEC L'ATTAQUE DE BASE, et elle est dans les noms : le reste — la même base de 70,
## le même Luck des deux côtés, le même plafond de 100 — est identique.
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


## LE BONUS DE TOUCHER de ce qui frappe : celui de la CAPACITÉ quand c'est un pouvoir, celui de l'ARME TENUE quand
## c'est l'attaque de base.
##
## ⚠️⚠️ CES DEUX CHAMPS N'EXISTENT QUE POUR CE MODE (`FicheItem.bonus_toucher`, `FicheCapacite.bonus_toucher`) :
## partout ailleurs ils valent 0, et une arme ou un pouvoir d'aujourd'hui n'a donc rien à changer.
##
## ⭐⭐⭐⭐ ET DEPUIS LE 22 DÉC. 2026, LES EFFETS CONDITIONNELS S'Y AJOUTENT (voir `BonusConditionnels`) : c'est ce qui
## fait vivre le TRIANGLE DES ARMES — une épée « forte contre les haches » porte une entrée qui donne son
## `BONUS_TOUCHER` quand l'adversaire tient une hache. ⚠️ IL FAUT DONC LE DÉFENSEUR pour la lire, et il est FACULTATIF :
## un appelant qui ne le connaît pas (la fiche de personnage, qui n'a personne en face) obtient la part inconditionnelle,
## exactement comme avant — rien ne change pour lui, et aucun dé ne s'y tire (voir BonusConditionnels).
static func bonus_de_toucher(attaquant: FicheEntite, capacite: FicheCapacite = null,
		defenseur: FicheEntite = null) -> int:
	# ⭐⭐⭐ UN POUVOIR PORTE SON PROPRE BONUS, PLUS CELUI DE L'OBJET TENU (21 déc. 2026, demande de l'auteur : « il
	# nous faudra ces variables pour bonus_power, la précision côté magie, sur les items »). Le bâton aide le sort,
	# et le sort garde sa propre précision : les deux s'additionnent, comme bonus_attaque et bonus_toucher le font
	# déjà pour une épée. ⚠️ La FICHE, elle, ne peut montrer que la part de l'objet (voir puissance_magique) : le
	# bonus d'un pouvoir dépend du pouvoir, qu'elle ne connaît pas.
	var conditionnels := BonusConditionnels.du_coup(attaquant, defenseur, capacite) if defenseur != null else {}
	if capacite != null:
		return capacite.bonus_toucher + bonus_de_puissance(attaquant) \
			+ BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_PUISSANCE)
	var arme := arme_de(attaquant)
	return (arme.bonus_toucher if arme != null else 0) \
		+ BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_TOUCHER)


## ⭐⭐⭐ LE BONUS DE PRÉCISION MAGIQUE DE L'OBJET TENU (21 déc. 2026, demande de l'auteur) : le pendant magique de
## bonus_de_toucher, et la part que la fiche affiche dans sa ligne PWR (voir puissance_magique).
##
## ⚠️ MÊME SOURCE QUE LES DEUX AUTRES (voir arme_de) : l'objet de la MAIN PRINCIPALE. C'est là que se tient ce qui
## aide à lancer — le bâton, le grimoire, le focaliseur —, exactement comme c'est là que se tient l'arme qui frappe.
static func bonus_de_puissance(attaquant: FicheEntite) -> int:
	var arme := arme_de(attaquant)
	return arme.bonus_power if arme != null else 0


## …et le même, pour le CRITIQUE. Voir FicheCapacite.bonus_critique : sur un pouvoir SANS DÉGÂT, ce bonus ne
## change rien au résultat (le pourcentage est calculé, mais le coup reste une simple touche).
##
## ⚠️ MÊME RÈGLE QUE `bonus_de_toucher` : le DÉFENSEUR est facultatif, et il faut le donner pour que les effets
## conditionnels comptent — c'est ce qui rend le triangle lisible des deux côtés (« +5 au toucher » ET « +3 % de
## critique » contre le même adversaire).
static func bonus_de_critique(attaquant: FicheEntite, capacite: FicheCapacite = null,
		defenseur: FicheEntite = null) -> int:
	var conditionnels := BonusConditionnels.du_coup(attaquant, defenseur, capacite) if defenseur != null else {}
	var du_campement := BonusConditionnels.valeur(conditionnels, GameConstants.EffectTarget.BONUS_CRITIQUE)
	if capacite != null:
		return capacite.bonus_critique + du_campement
	var arme := arme_de(attaquant)
	return (arme.bonus_critique if arme != null else 0) + du_campement


## ⭐⭐⭐ CETTE CAPACITÉ SE JUGE-T-ELLE SUR LES CARACTÉRISTIQUES PHYSIQUES ? (21 déc. 2026, demande de l'auteur :
## « on peut garder cette possibilité d'utiliser skill/speed à la place de magie/res au cas où ».)
##
## Vrai pour l'ATTAQUE DE BASE (aucune capacité : l'arme tenue), et pour une capacité écrite comme une technique
## martiale (`FicheCapacite.attaque_physique`). Faux pour un pouvoir ordinaire, qui se juge sur Magie et Résistance.
##
## ⚠️⚠️ UN SEUL ENDROIT DÉCIDE, ET LES DEUX CALCULS L'APPELLENT — celui de l'issue et celui des pourcentages
## affichés. Sans cela, l'écran pourrait annoncer un profil pendant que le dé en juge un autre.
static func profil_physique(capacite: FicheCapacite = null) -> bool:
	return capacite == null or capacite.attaque_physique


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
## ⚠️ C'est un nombre PAR ACTION (l'auteur l'a confirmé) : il compte les coups d'UNE attaque, pas d'un tour.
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
## ⚠️ LE PROFIL SE CHOISIT ICI : un POUVOIR se juge sur Magie contre Résistance, une attaque de base sur Skill
## contre Speed (voir CARACTERISTIQUES_*). C'est la CAPACITÉ reçue qui le dit, et non les seuils du classeur — le
## mode stratégique n'en lit aucun.
## ⚠️ CE MODE NE CONNAÎT PAS L'EFFLEUREMENT (le multiplicateur 0,5 du d100, la « touche de justesse ») : les trois
## issues de l'auteur sont le critique, la touche et le raté. Un pouvoir qui demandait des demi-dégâts sur
## effleurement (`demi_degats_si_effleure`) n'en obtient donc jamais ici — il frappe ou il rate.
## ⚠️ ET LE CRITIQUE PEUT TOUJOURS ÊTRE ANNULÉ PAR LA CIBLE (sa résistance au critique, voir
## `ReglesCombat.le_critique_est_annule`) : cette règle-là n'appartient pas au mode, elle est celle de la cible.
@warning_ignore("shadowed_variable_base_class")
func _issue_de_touche(_val: int, _facteur_du_coup: float, jet: int, params: ParametresD100, _malus_seuil: int = 0,
		defenseur: FicheEntite = null, attaquant: FicheEntite = null,
		capacite: FicheCapacite = null) -> Dictionary:
	var physique := profil_physique(capacite)
	# ⚠️ LE DÉFENSEUR PASSE AUX DEUX BONUS (22 déc. 2026) : sans lui, les effets conditionnels du triangle
	# (« +5 au toucher contre une hache ») seraient invisibles au dé alors qu'ils s'affichent à l'écran. C'est la
	# MÊME porte que `pourcentages_du_coup`, donc le dé et l'affichage ne peuvent pas diverger.
	var toucher := chances_de_toucher(attaquant, defenseur, bonus_de_toucher(attaquant, capacite, defenseur)) if physique \
		else chances_de_toucher_du_pouvoir(attaquant, defenseur, bonus_de_toucher(attaquant, capacite, defenseur))
	var pourcentage_critique := chances_de_critique(attaquant, defenseur, bonus_de_critique(attaquant, capacite, defenseur)) if physique \
		else chances_de_critique_du_pouvoir(attaquant, defenseur, bonus_de_critique(attaquant, capacite, defenseur))

	# ⭐⭐⭐ UN POUVOIR SANS DÉGÂT NE CRITIQUE PAS (l'auteur : « pour un pouvoir portant seulement un effet/état sans
	# dégât, le critique n'aura aucune influence ») : le pourcentage est calculé — l'écran peut l'afficher —, mais un
	# dé qui tombe dedans reste une simple TOUCHE, parce qu'un critique n'a rien à majorer.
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


## LES DEUX POURCENTAGES D'UN COUP, pour l'écran et le journal (demande de l'auteur : « affiche juste les Hit et
## Crit % »). Un seul endroit les calcule, donc un écran ne peut pas en montrer d'autres que ceux qui sont jugés.
##
## ⚠️ Ils sont calculés MÊME quand ils ne servent à rien (un pouvoir sans dégât, une cible annulant le critique) :
## c'est ce que le joueur veut lire, et c'est le tirage qui décide, pas l'affichage.
func pourcentages_du_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	# ⚠️ LE PROFIL SE DEMANDE, il ne se devine pas (voir profil_physique) : une technique martiale se juge comme une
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
## LES SIX VALEURS DE LA FEUILLE (21 déc. 2026)
## ==============================================================================
## ⭐⭐⭐ LA FEUILLE DE PERSONNAGE LES MONTRE SOUS LEURS SIGLES — PRE (précision), ESQ (esquive), CRT
## (critique), EVI (évitement), PWR (touche en magie), RFL (esquive en magie) — et elles se calculent ICI, pas
## dans l'écran : la fiche lit ce que le combat juge, comme pour tout le reste.
##
## ⚠️⚠️ CE SONT LES DEUX MOITIÉS DES DEUX FORMULES DE TOUCHE, MISES À PLAT (mots de l'auteur) :
##
##     toucher (l'arme)    = 70 + PRE − ESQ + bonus de l'arme
##     toucher (un pouvoir)= 70 + PWR − RFL + bonus du pouvoir ET de l'objet tenu
##     critique (l'arme)   = 0,5·SKL + LCK − (0,5·SPD + LCK) + bonus de l'arme, soit CRT − EVI
##
## ⭐⭐⭐ LA BASE DE 70 N'EST PAS DANS PRE, ET C'EST VOULU : elle appartient au JEU (BASE_DE_TOUCHE), pas au
## personnage — une fiche qui l'ajouterait annoncerait 70 + 2·SKL + LCK à un héros qui n'a encore rien fait.
## ⚠️ ET LE BONUS DE L'ARME EST DANS PRE **ET DANS CRT** (l'auteur : « 2xSKL + LCK + arme », et « on ajoute la
## valeur bonus_toucher ou bonus_critique de l'arme ») : c'est le seul endroit où la fiche peut les montrer, puisque
## le bonus d'un POUVOIR dépend du pouvoir, qu'elle ne connaît pas.
## ⭐⭐⭐ PWR SUIT LA MÊME RÈGLE DEPUIS LE 21 DÉC. 2026 : elle ajoute le BONUS DE PRÉCISION MAGIQUE de l'objet tenu
## (`FicheItem.bonus_power`), le pendant magique de bonus_toucher.
##
## ⚠️ TOUT PASSE PAR `get_stat_totale` (voir skill/speed/magie/resistance/luck) : un objet, un état ou une montée
## de niveau comptent donc dans ces six chiffres sans que rien n'ait à le savoir.

## PRE — la précision : ce que l'attaquant apporte au toucher, ARME TENUE COMPRISE.
static func precision(creature: FicheEntite) -> int:
	return 2 * skill(creature) + luck(creature) + bonus_de_toucher(creature)


## ESQ — l'esquive : ce que la cible RETIRE au toucher de l'adversaire.
static func esquive(creature: FicheEntite) -> int:
	return 2 * speed(creature) + luck(creature)


## CRT — le critique : ce que l'attaquant apporte à ses chances de coup critique, ARME TENUE COMPRISE.
## ⚠️ LA DEMI-CARACTÉRISTIQUE EST ARRONDIE VERS LE BAS, comme dans chances_de_critique (voir `_moitie`) : les
## deux lisent le même chiffre, sans quoi la fiche annoncerait un point de plus que le dé.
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


## ⭐⭐⭐ LES DEUX POURCENTAGES PARTENT AVEC LE RÉSULTAT (21 déc. 2026) : le journal et l'écran ne connaissent aucune
## formule, c'est le RÉSULTAT qui porte ce qui a été jugé (voir ResultatAttaque.pourcentage_toucher).
##
## ⚠️ ON ENRICHIT CE QUE LE d100 VIENT DE RÉSOUDRE, sans rien recalculer ni dupliquer : les dégâts, les résistances,
## les absorptions et les effets restent SON travail, mot pour mot. C'est la seule ligne que ce mode ajoute à la
## résolution — et comme `resoudre_attaque` passe par ici, l'attaque de base en profite aussi.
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
	return "stratégique (d100, sans initiative)"


## ==============================================================================
## LA CONTRE-ATTAQUE ET LA PORTÉE MINIMALE (règles du MODE STRATÉGIQUE, 24 déc. 2026)
## ==============================================================================

## La plus COURTE distance à laquelle cette créature peut frapper, en cases : ce que sa DONNÉE déclare
## (`range_squares_min` de l'arme tenue, ou d'une attaque de base), et **1** quand rien ne dit rien — « 0 » étant
## « je ne dis rien » (la convention du projet), une arme muette frappe au contact.
##
## ⚠️ C'EST LA RÉCIPROQUE DE LA PORTÉE MAXIMALE (`portee_maximale_de`, dont la lecture vit dans l'écran du plateau) :
## ici on ne lit QUE le minimum, et l'intervalle des deux se vérifie en un seul appel (`peut_frapper_a_distance`).
##
## ⭐⭐⭐ ELLE PREND LA PLUS PETITE DES OPTIONS, ET C'EST TOUT L'INTÉRÊT (24 déc. 2026, en câblant la visée) : la question
## posée est « à quelle distance la PLUS COURTE cette créature peut-elle encore frapper ? ». Une seule option qui
## descend au contact — ou qui ne dit rien du tout (0 = muet, la convention du projet) — répond donc 1, et une créature
## qui porte un arc ET des griffes frappe au contact avec ses griffes. ⚠️⚠️ C'EST L'INVERSE DU MAXIMUM, qui prend la plus
## GRANDE : là-haut on cherche ce qu'elle sait faire de mieux, ici ce dont elle reste capable de plus court, et les deux
## se lisent sur la même liste d'options.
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


## Le plus petit des deux minima, en gardant la convention du projet : une donnée MUETTE (0) vaut le contact (1), et un
## minimum encore inconnu (0) se laisse remplacer par le premier lu. Voir `portee_minimale_de`, seule à s'en servir.
static func _le_plus_petit(minimum: int, lu: int) -> int:
	var candidat := maxi(1, lu)
	if minimum <= 0:
		return candidat
	return mini(minimum, candidat)


## La plus GRANDE distance à laquelle cette créature peut frapper : son arme — `range_squares` EN CASES, sinon sa
## bande `portee` — **ET** ses attaques de base, dont la portée se lit par la règle des zones (un cône porte à sa
## taille). C'est mot pour mot la lecture de `_portee_de`, l'écran du plateau, et la règle des zones est partagée
## avec lui (`ReglesTactiques.portee_effective_d_une_capacite`, la base des deux modes).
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


## ⭐⭐⭐ CETTE CRÉATURE PEUT-ELLE FRAPPER À CETTE DISTANCE ? L'INTERVALLE DES DEUX PORTÉES, ET RIEN D'AUTRE.
##
## ⚠️ La distance se mesure entre les CORPS (`PlateauTactique.distance_des_corps`, comme partout sur le plateau) —
## ce n'est pas à cette fonction de la calculer, c'est à l'appelant, qui seul connaît les cases.
## ⭐ Le minimum vient de la DONNÉE (`range_squares_min` de l'arme ou de la capacité, 0 = muet = contact permis) : un
## arc ne frappe donc pas au corps à corps, sans qu'aucune règle du d20 ou du mode tactique n'ait à le savoir. ⚠️ Et il
## se lit sur LES OPTIONS de la créature (`portee_minimale_de`) : qui garde de quoi frapper de court garde le contact.
static func peut_frapper_a_distance(creature: FicheEntite, distance: int) -> bool:
	return distance >= portee_minimale_de(creature) and distance <= portee_maximale_de(creature)


## La DONNÉE qui a porté le coup annonce-t-elle une riposte ? L'ARME tenue, ou la CAPACITÉ lancée — les deux
## portent le même drapeau (`riposte_active`), faux par défaut, et l'auteur a demandé les deux.
static func la_source_ouvre_une_riposte(source: Variant) -> bool:
	if source is FicheItem:
		return (source as FicheItem).riposte_active
	if source is FicheCapacite:
		return (source as FicheCapacite).riposte_active
	return false


## ⭐⭐⭐⭐⭐ QUI A DROIT À UNE CONTRE-ATTAQUE — la règle du mode, écrite UNE fois (24 déc. 2026).
##
## CE QU'ELLE EXIGE, dans l'ordre, et c'est tout :
##   • la règle est OUVERTE (`CONTRE_ATTAQUE_ACTIVE`) et le coup n'a pas DÉJÀ donné lieu à une riposte
##     (`deja_riposte`) : une attaque ouvre UNE contre-attaque, et jamais une contre-attaque sur une
##     contre-attaque — même principe que la riposte des effets, « une réaction répond à une ACTION, jamais à une
##     autre réaction » (voir `Combat._riposte_en_cours`) ;
##   • l'ATTAQUANT et le DÉFENSEUR sont là, et tous les deux VIVANTS : on ne riposte pas sur un cadavre, et un mort
##     ne riposte pas ;
##   • l'attaque REÇUE ouvre la riposte : elle est portée par une donnée qui l'annonce (`source`, l'arme tenue ou
##     la capacité — voir `la_source_ouvre_une_riposte`) ;
##   • l'attaquant est DANS L'INTERVALLE du défenseur (`peut_frapper_a_distance`) — « l'adversaire riposte si son
##     attaquant se trouve dans une case à sa portée », dit l'auteur : c'est ce qui fait qu'un archer riposte à un
##     archer, et qu'un bretteur ne riposte PAS à qui lui tire de trois cases.
##
## ⚠️⚠️ ELLE NE LANCE AUCUN DÉ ET NE MODIFIE RIEN : elle juge, et c'est l'appelant qui résout le second coup
## (`ActionsDeCombat.resoudre_un_coup`, RÔLES INVERSÉS — le défenseur devient l'attaquant) puis le met en scène :
## un délai, la seconde animation, et la ligne de journal SOUS la première. Un seul clic, à la fin.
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
