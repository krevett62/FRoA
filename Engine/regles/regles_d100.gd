class_name ReglesD100
extends ReglesCombat

## Système d100 (« J-RPG »), porté du moteur VBA d'origine (res://Docs/VBA) : les mêmes formules, sans
## les cellules Excel. Pendant de ReglesD20 : les deux ÉTENDENT `ReglesCombat` et partagent donc toute
## son interface (`bonus_attaque`, `valeur_defense`, `genre_de_pouvoir`…).
##
## JET DE TOUCHE (VBA : DoAttack, SpecificFunctions.bas:322)
##   facteur    = (1 − résistance de la cible à l'élément) × facteur_touche   [0 = intouchable]
##   val        = Fix((attaque + modificateur − défense + 1d100) × facteur)
##   seuil      = seuil_touche de la capacité      crit = max(seuil_critique, seuil)
##   échec_auto = Fix(crit / 10)
##   → dé = 100, ou val ≥ crit       : critique   (×1,5)
##   → val ≥ seuil                   : touché     (×1)
##   → val ≤ échec_auto ou dé = 1    : raté       (dé = 1 : échec critique)
##   → sinon                         : effleuré   (×0,5, qui ne compte que si la capacité l'accepte)
## Sans l'option autorise_critique, le VBA ramène 1,5 à 1 et 0 à 0,5 (ApplyPower, L.504-506).
##
## DÉGÂTS (VBA : DoDamage, L.341) : deux bornes calculées selon `mode_degats` (l'équivalent de
## DAMAGE_CALCULATION), écartées de ± variance %, puis tirées au hasard entre les deux (bornes incluses),
## et multipliées par l'issue.

## Formule de dégâts — l'équivalent de la constante DAMAGE_CALCULATION du VBA (qui valait 1)
enum ModeDegats {
	LINEAIRE,        ## 1 : att × facteur − déf
	RATIO,           ## 2 : (att × att × facteur) / (att + déf)
	RATIO_NIVEAUX,   ## 3 : ((att ^ 1.85) / (20 + def)) * ((1 + niv.att ^ 3) / (1000 + niv.def ^ 2)
	EXPONENTIAL,     ## 4 : (1.015 ^ niv.att) * (1 + (niv.att - niv.def) * 0.02) * (att ^ 1.5) / (10 + def ^ 0.5)
}

## Niveau de surprise d'un engagement, tel que le VBA le lit dans GetAgiDiff
enum Surprise { AUCUNE, GROUPE_SURPRIS, MONSTRES_SURPRIS }

const DICE_BASE: int = 100
const CRITICAL_FAILURE: int = 1
const CRITICAL_SUCCESS: int = 100
## Le facteur de coup critique n'a PAS de constante ici : c'est `GameConstants.BASE_CRIT_MULTIPLIER`, que
## le d20 lit aussi (`regles_d20.gd`). Une règle = un seul chiffre.
const DEFENSE_FACTOR: float = 0.75
const SEUIL_SAUVEGARDE_DEFAUT: int = 70
const BASE_SURPRISE: int = 50
## En dessous, la fuite échoue et l'ennemi joue
const SEUIL_FUITE: int = 35
const SURPRISE_GROUPE: int = 10
const SURPRISE_MONSTRES: int = 90
## L'Agilité du VBA : c'est elle qui touche, esquive et alimente les compétences. Le moteur
## porte désormais la vraie caractéristique (voir GameConstants.CARACTERISTIQUES).
const STAT_AGILITE: String = "agilite"

## CE QUE COMPARE UNE ATTAQUE DE BASE, ET SON SEUIL.
##
## Deux sortes d'attaque dans ce système, et elles ne se jugent pas sur la même chose :
##   • celle d'une créature qui DÉCLARE son attaque de base (l'« Attack » du classeur, `attack.tres`, que 57
##     des monstres du dossier d100 portent, ou un pouvoir nommé dans ses attaques de base) frappe avec SES
##     propres colonnes — la donnée parle ;
##   • celle qui n'en déclare AUCUNE — 49 de ces monstres, et TOUS LES PERSONNAGES — n'a que cette porte :
##     `resoudre_attaque` → `parametres_de_l_attaque_de_base()`, réglée par ces constantes.
##
## La touche compare DEXTÉRITÉ contre AGILITÉ, comme l'« Attack » du classeur ; le SEUIL reste 30, celui de
## sa ligne « Melee attack » (voir `ParametresD100.seuil_touche`).
##
## LES DEUX PAIRES S'ÉCRIVENT EXPLICITEMENT, touche comprise : un `stat_defense_degats` VIDE ne veut pas dire
## « defense » mais « la même que la TOUCHE » (voir `valeurs_degats` et ApercuDuCoup) — sans quoi les dégâts
## d'une attaque de base compareraient attaque contre AGILITÉ au lieu de constitution.
const ATTAQUE_DE_BASE_STAT_ATTAQUE: String = "dexterite"
const ATTAQUE_DE_BASE_STAT_DEFENSE: String = "agilite"
const ATTAQUE_DE_BASE_STAT_DEGATS: String = "attaque"
const ATTAQUE_DE_BASE_STAT_DEFENSE_DEGATS: String = "defense"
const ATTAQUE_DE_BASE_SEUIL_DE_TOUCHE: String = "30"

## Formule de dégâts utilisée (DAMAGE_CALCULATION valait 1 dans le VBA)
var mode_degats: ModeDegats = ModeDegats.LINEAIRE
## Le VBA calcule le seuil d'échec critique sur le seuil de CRITIQUE (Fix(crit / 10)).
## À faux, il est calculé sur le seuil de TOUCHE : la correction, en option.
var seuil_echec_sur_critique: bool = true


func nom_du_systeme() -> String:
	return Traduction.texte("REGLE_D100_NOM_DU_SYSTEME_TEXT")


## L'IA DU CLASSEUR LIT LES COLONNES « Type » ET « Target », PAS DES EFFETS : ses pouvoirs n'en portent
## aucun (voir ParametresD100). Cette lecture est refaite ici mot pour mot (GameScripts.bas:737-778) :
##   « Damage » + HP          → des dégâts sur les PV        → est_offensive
##   « Damage » + statistique → un affaiblissement           → est_offensive
##   « Boost »  + HP          → un soin                      → est_soin
##   « Boost »  + statistique → un renfort                   → est_renfort
## Un pouvoir SANS VALEUR (« Effect », « Death », « Dispel », « Check ») n'est ni l'un ni l'autre : le
## classeur le traite à part. Le socle (les effets écrits à la main) reste lu en dernier.
func est_offensive(cap: FicheCapacite) -> bool:
	return _selon_le_classeur(cap, GameConstants.Effect.DAMAGE) \
		or _selon_le_classeur(cap, GameConstants.Effect.CURSE) \
		or super(cap)


func est_soin(cap: FicheCapacite) -> bool:
	return _selon_le_classeur(cap, GameConstants.Effect.HEAL) or super(cap)


## L'ÉTAT DU CLASSEUR EST AUSSI UNE FAÇON DE SE RENFORCER : la ligne du classeur reste première (« Boost »
## + une statistique), et le socle suit (protections, états qu'un EFFET pose).
##
## L'ÉTAT DU d100 N'EST PAS DANS LES EFFETS : la colonne « Target » d'un pouvoir « Effect » se pose dans
## `parametres_d100.statut_principal`, et le socle ne saurait pas la lire. On la lui ajoute ici, jugée par le
## CATALOGUE. Un pouvoir qui FRAPPE reste dehors, comme dans le socle.
func est_renfort(cap: FicheCapacite) -> bool:
	return _selon_le_classeur(cap, GameConstants.Effect.BOOST) or super(cap) \
		or (not est_offensive(cap) and pose_un_etat_favorable_du_classeur(cap))


## L'état de la colonne « Target » d'un pouvoir du classeur, quand le CATALOGUE dit qu'il aide — la même
## règle que `ReglesCombat.pose_un_etat_favorable`, sur le champ du d100. Un état sans fichier (`NONE`) ne
## produit aucun identifiant, et « inconnu » n'est pas « favorable ».
func pose_un_etat_favorable_du_classeur(cap: FicheCapacite) -> bool:
	if cap == null or cap.parametres_d100 == null:
		return false
	var identifiant := Statuts.id_de_l_effet_du_classeur(cap.parametres_d100.statut_principal)
	if identifiant.is_empty():
		return false
	var statut := Statuts.get_statut(identifiant)
	return statut != null and statut.positif


## CE QUE LE POUVOIR A À FAIRE, VU DU CLASSEUR : ses colonnes ne sont pas des EFFETS (voir
## ParametresD100), donc `ReglesCombat._fait_quelque_chose` ne les voit pas. On ajoute ici ce qu'un pouvoir
## d100 promet vraiment — une valeur, l'ÉTAT qu'il pose (`statut_principal`), ou son second effet
## (`type_effet_secondaire`). C'est ce qui rend `est_hostile` VRAI pour ce genre de pouvoir.
func _fait_quelque_chose(cap: FicheCapacite) -> bool:
	if super(cap):
		return true
	if cap == null or cap.parametres_d100 == null:
		return false
	var params: ParametresD100 = cap.parametres_d100
	return params.porte_une_valeur \
		or params.statut_principal != GameConstants.EffetDuClasseur.AUCUN \
		or params.type_effet_secondaire != GameConstants.EffetDuClasseur.AUCUN


## Le pouvoir du classeur FAIT-IL ce genre de chose ? Sa colonne « Type », traduite avec sa colonne
## « Target » (voir ParametresD100.type_effet), vaut alors exactement DAMAGE, CURSE (« Damage » sur une
## statistique), HEAL (« Boost » sur les PV) ou BOOST. `porte_une_valeur` compte : un pouvoir sans valeur ne
## passe pas pour des dégâts (mort subite, délivrance).
func _selon_le_classeur(cap: FicheCapacite, type_recherche: GameConstants.Effect) -> bool:
	if cap == null or cap.parametres_d100 == null:
		return false
	var params: ParametresD100 = cap.parametres_d100
	return params.porte_une_valeur and params.type_effet == type_recherche


## Les paramètres d'une capacité ; sans capacité (attaque de base), ceux du système.
func parametres_de(capacite: FicheCapacite) -> ParametresD100:
	if capacite != null and capacite.parametres_d100 != null:
		return capacite.parametres_d100
	return parametres_de_l_attaque_de_base()


## LES PARAMÈTRES D'UNE ATTAQUE DE BASE — celle qui ne déclare AUCUNE capacité (voir les constantes en tête
## de fichier).
##
## On part des valeurs par défaut de `ParametresD100` et on ne change QUE la paire de touche et le seuil :
## dégâts, élément, variance et critique restent ce qu'ils étaient ; l'arme apporte ensuite son élément et
## son effet de bord (voir `element_effectif`).
##
## UN JEU NEUF À CHAQUE APPEL, JAMAIS UN PARTAGÉ : plusieurs lecteurs s'en servent (résolution, valeur
## d'attaque du journal, défense de la cible) et un cache partagé serait modifié par le premier qui écrit.
static func parametres_de_l_attaque_de_base() -> ParametresD100:
	var params := ParametresD100.new()
	# LA PAIRE DE TOUCHE.
	params.stat_attaque = ATTAQUE_DE_BASE_STAT_ATTAQUE
	params.stat_defense = ATTAQUE_DE_BASE_STAT_DEFENSE
	# ET LA PAIRE DES DÉGÂTS, ÉCRITE ELLE AUSSI, JAMAIS LAISSÉE AU DÉFAUT : un `stat_defense_degats` VIDE vaut
	# « la même que la TOUCHE » (voir valeurs_degats). Sans ça, les dégâts d'une attaque de base — donc de
	# TOUS LES PERSONNAGES — compareraient attaque contre agilité, pas contre constitution.
	params.stat_degats = ATTAQUE_DE_BASE_STAT_DEGATS
	params.stat_defense_degats = ATTAQUE_DE_BASE_STAT_DEFENSE_DEGATS
	params.seuil_touche = ATTAQUE_DE_BASE_SEUIL_DE_TOUCHE
	return params


## LES EFFETS D'UN POUVOIR DU CLASSEUR, HORS COMBAT : le d100 n'écrit pas ses effets dans sa capacité, il
## les fait de la VALEUR de ses colonnes et de son TYPE (voir ParametresD100.effet_du_classeur).
##
## Hors combat il n'y a pas de jet de TOUCHE, mais la valeur se calcule comme en combat (mêmes colonnes,
## même variance, même élément) : sans cette méthode, un Monomate proposé au camp ne rendrait aucun PV, sa
## capacité ne portant aucun effet.
func effets_hors_combat(lanceur: FicheEntite, cible: FicheEntite, cap: FicheCapacite) -> Array[EffetCapacite]:
	if cap == null:
		return [] as Array[EffetCapacite]
	if cap.parametres_d100 == null:
		return cap.effets
	var params: ParametresD100 = cap.parametres_d100
	if not params.agit_autrement_que_des_degats():
		return cap.effets
	var effets: Array[EffetCapacite] = []
	var resolution := resoudre_capacite(lanceur, cible, cap)
	if resolution != null and resolution.valide and resolution.degats > 0:
		effets.append(params.effet_du_classeur(resolution.degats, element_effectif(lanceur, cap)))
	return effets


## Cette résolution est-elle une ATTAQUE, au sens de la dissimulation ? L'attaque de BASE l'est toujours —
## elle arrive sans capacité, mais le classeur l'écrit comme un pouvoir « Attack ». Un pouvoir l'est quand le
## classeur dit qu'il FRAPPE (dégâts, ou affaiblissement : voir est_offensive) ; un soin, un renfort, une
## délivrance ou un simple jet ne le sont pas : la dissimulation d'un allié n'empêche pas qu'on le soigne.
func _est_une_attaque(capacite: FicheCapacite) -> bool:
	return capacite == null or est_offensive(capacite)


func bonus_attaque(attaquant: FicheEntite) -> int:
	if attaquant == null:
		return 0
	return attaquant.get_stat_totale(parametres_de(null).stat_attaque)


func valeur_defense(defenseur: FicheEntite) -> int:
	if defenseur == null:
		return 0
	return defenseur.get_stat_totale(parametres_de(null).stat_defense)


## En d100 il n'y a AUCUN bonus à détailler : la formule est `Fix((attaque − défense + 1d100) × facteur)`
## comparée à un seuil, donc la caractéristique est DÉJÀ comprise dans la valeur d'attaque. On écrit donc la
## VALEUR d'attaque, telle quelle : c'est elle qu'on compare à la Défense.
func texte_attaque(attaquant: FicheEntite, _capacite: FicheCapacite = null) -> String:
	if attaquant == null:
		return "0"
	return str(bonus_attaque(attaquant))


## LE JET D'ATTAQUE D'UN PIÈGE N'EST PAS AU d100 : le groupe « Jet d'attaque » de `FichePiege` est
## d20 seulement (`bonus_attaque`, `defense_ciblee` sont des nombres et des mots du d20). Un piège d100
## qui ATTAQUE porte une `FichePiege.capacite_d100` — un pouvoir du classeur, résolu COMME UNE CAPACITÉ
## (`resoudre_capacite` / `ActionsDeCombat.lancer_une_capacite`, voir `Piege.lancer_la_capacite_d100`) :
## son jet de touche, sa valeur et son effet viennent de SES colonnes. La méthode du socle rend donc un
## résultat NON VALIDE (voir `ReglesCombat.resoudre_attaque_du_piege`).


## Attaque de base (l'interface commune) — LA route d'une attaque qui ne déclare aucune capacité : ses
## paramètres viennent de `parametres_de_l_attaque_de_base()`, complétés des données de l'arme. En VBA, elle
## est pourtant un pouvoir (l'« Attack » que 57 monstres du dossier d100 portent, seuil 20) : les créatures
## qui ne l'ont pas — 49 monstres, tous les personnages — frappent par ce repli, sur la même paire.
##
## `_main_secondaire` n'est JAMAIS lu ici : le d100 ne connaît pas d'attaque de la main gauche (deux armes
## ajoutent à l'ATTAQUE, donc aux dégâts, mais pas un coup de plus — voir
## FicheEntite.get_attaques_de_la_main_secondaire) ; le paramètre sert l'interface commune.
func resoudre_attaque(attaquant: FicheEntite, defenseur: FicheEntite, _main_secondaire: bool = false) -> ResultatAttaque:
	return resoudre_capacite(attaquant, defenseur, null)


## Résout une capacité (ou l'attaque de base si `capacite` est vide) contre une cible.
## Aucun effet de bord : les dégâts sont renvoyés, jamais appliqués.
##
## `defense_active` force la posture défensive quand l'appelant la connaît ; sans lui, c'est l'état
## « defense » DE LA CIBLE qui décide (voir plus bas), comme le classeur le lit.
func resoudre_capacite(attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null, defense_active: bool = false) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	if attaquant == null or cible == null:
		resultat.valide = false
		return resultat

	var params: ParametresD100 = parametres_de(capacite)
	# Une cible morte annule l'action, sauf capacité prévue pour (P_DEAD) — le drapeau est remonté sur la
	# FICHE (`cible_les_morts`) pour que le d20 en profite aussi ; celui des paramètres d100 reste lu en
	# second. `capacite` peut être VIDE (l'attaque de base) : le test survit à un null.
	# Viser les morts ne suffit pas, la CIBLE doit s'y prêter : `FicheEntite.est_atteignable_par`. Elle
	# reçoit la CAPACITÉ parce qu'un pouvoir qui LÈVE les cendres (SolDew, dont le « * » les nomme) doit
	# continuer de les relever.
	var le_pouvoir_declare: bool = (capacite != null and capacite.cible_les_morts) or params.affecte_les_morts
	if not cible.est_vivant() and not (le_pouvoir_declare and cible.est_atteignable_par(capacite)):
		resultat.valide = false
		return resultat

	# LA CATÉGORIE DE CE QUI FRAPPE (voir GameConstants.Rarete) : celle du SORT quand il y en a un, celle de
	# son ARME sinon, « AUCUN » quand les deux se taisent. Elle descend jusqu'aux protections de la cible
	# (voir FicheEntite.get_resistance_totale, est_immunise_au_type_de_degats, GameConstants.rarete_perce).
	# LUE SANS RIEN LANCER : `categorie_de_l_attaque` passe par `get_categorie_de_l_attaque_de_base`, qui lit
	# l'arme SANS jeter ses dés — contrairement à `attaquer_avec_arme`.
	var categorie_source := attaquant.categorie_de_l_attaque(capacite)
	# LA MATIÈRE DE CE QUI FRAPPE : le SECOND axe, lu comme la catégorie et sans rien lancer.
	var matiere_source := attaquant.matiere_de_l_attaque(capacite)

	# LA DISSIMULATION, AVANT LE DÉ (voir ReglesCombat.dissimule) : elle ne vaut que pour une ATTAQUE
	# (voir _est_une_attaque). Un soin ou un renfort sur un allié dissimulé n'a aucune raison de rater.
	if _est_une_attaque(capacite) and dissimule(cible):
		resultat.dissimule = true
		return resultat

	# LA POSTURE DÉFENSIVE : le classeur la lit SUR LA CIBLE au moment des dégâts (« If GetStatus(j,
	# DEFENSE) Then defstate = DEFENSE_FACTOR ») et ne la fait porter qu'aux DÉGÂTS DE PV : un soin, un
	# renfort ou un affaiblissement n'en subit rien.
	var se_defend := defense_active
	if params.type_effet == GameConstants.Effect.DAMAGE \
			and params.cible_effet == GameConstants.EffectTarget.HP:
		se_defend = se_defend or cible.a_le_statut("defense")
	else:
		se_defend = false

	# Deux éléments distincts, comme dans le VBA : celui du JET DE TOUCHE (« HitElem »,
	# presque toujours sans résistance) et celui des DÉGÂTS (« DamElem »)
	var element := element_effectif(attaquant, capacite)
	var facteur := facteur_touche(
		cible, element_touche(attaquant, capacite), capacite, categorie_source, matiere_source)

	# LES QUATRE DÉRIVÉES DU d100 ONT AUSSI LEUR CIBLE CONDITIONNELLE : `params.stat_attaque` vaut « attaque »
	# (la Force) ou « magie » (l'Intelligence), `params.stat_defense` « defense » (la Constitution) ou « mdf »
	# (le Mental) — voir BonusConditionnels.cible_de_l_attaque_d100. UNE SEULE LECTURE PAR COUP (comme le
	# d20), partagée entre l'attaque et la défense.
	var du_peuple := BonusConditionnels.du_coup(attaquant, cible, capacite)
	resultat.attaque = attaquant.get_stat_totale(params.stat_attaque) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_l_attaque_d100(params.stat_attaque)) \
		+ DiceUtils.get_value(params.modificateur_touche)
	resultat.defense = cible.get_stat_totale(params.stat_defense) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_la_defense_d100(params.stat_defense))
	# LES DEUX NOMS DESCENDENT AVEC LES VALEURS : le journal écrit le nom de chaque statistique À CÔTÉ de sa
	# valeur (« Dextérité 42 | Agilité 30 ») — une attaque de base touche sur la Dextérité contre l'Agilité,
	# un pouvoir du classeur sur ce que ses colonnes « HitAtt »/« HitDef » déclarent.
	resultat.stat_attaque = params.stat_attaque
	resultat.stat_defense = params.stat_defense
	resultat.jet = DiceUtils.random_int(1, DICE_BASE)
	# Fix() du VBA : la troncature, pas l'arrondi
	var val := int(float(resultat.attaque - resultat.defense + resultat.jet) * facteur)

	# LE SEUIL, ET TOUT CE QUI L'ABAISSE : la cachette, ce que l'attaquant porte (`Statut.avantage_attaque`)
	# et ce que la cible offre à qui la vise (`Statut.avantage_adversaire`) — un désavantage le remonte. Un
	# seul total, le même que celui du d20 (voir Discretion.avantage_total).
	# « BONUS TOUCHER » RABAISSE LE SEUIL, comme la discrétion : le seuil est la valeur à ATTEINDRE, le
	# baisser produit ce qu'un +N au jet de touche ferait en d20.
	# LE CRITIQUE SUIT, PAR LA FORMULE DU SYSTÈME (`crit = maxi(seuil_critique, seuil)`, voir
	# _issue_de_touche), donc le seuil ne baisse que là où il est la contrainte. Le mode stratégique ne le
	# compte pas deux fois : son `_issue_de_touche` reçoit ce malus sous le nom `_malus_seuil` sans le lire.
	var malus_de_seuil := Discretion.malus_de_seuil_d100(attaquant, cible) \
		+ BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.BONUS_TOUCHER)
	var issue := _issue_de_touche(val, facteur, resultat.jet, params, malus_de_seuil, cible, attaquant, capacite)
	resultat.issue = issue.issue

	if resultat.issue == ResultatAttaque.Issue.RATE or resultat.issue == ResultatAttaque.Issue.ECHEC_CRITIQUE:
		return resultat

	# LE PAQUET EST PASSÉ (et non relu) : il vient d'être lu par l'issue de touche, et c'est le même pour tout
	# le coup — un calcul par cible, comme le promet BonusConditionnels.
	var degats := valeurs_degats(attaquant, cible, capacite, du_peuple)
	var facteur_degats := facteur_des_degats(
		cible, element, capacite, se_defend, categorie_source, matiere_source)
	# LES MORCEAUX SUIVENT LE COUP jusqu'à la présentation : c'est par eux que le journal explique le chiffre
	# qu'il affiche (« 91 dégâts », « 238 dégâts de feu »). Ils sont DÉJÀ calculés ici : les relire pour
	# l'affichage relancerait des dés et ferait mentir la ligne.
	# LE FACTEUR VIENT AVEC : c'est lui qui explique l'écart entre la valeur de base et les dégâts finaux
	# (résistances, posture de défense) ; il n'est affiché que s'il a changé quelque chose.
	resultat.formule_degats = degats
	resultat.formule_degats["facteur"] = facteur_degats
	var bornes := bornes_degats(degats.valeur, degats.defense, facteur_degats, params.variance_degats, attaquant.level, cible.level)
	var tirage := DiceUtils.random_int(bornes.x, bornes.y)
	# Le multiplicateur de l'issue (0,5 / 1 / 1,5) est appliqué APRÈS le tirage, comme en VBA
	resultat.degats = int(float(tirage) * issue.multiplicateur)

	# Une résistance AU-DELÀ de 100 % : la cible SE NOURRIT de l'élément. Le facteur de résistance
	# (_facteur) ramène les dégâts à zéro dans ce cas, donc les PV rendus se comptent sur un second jeu de
	# bornes calculé SANS ce facteur : c'est le « brut » de ReglesCombat.mitiger. Un seul tirage a lieu.
	var resistance := cible.get_resistance_totale(element, categorie_source, matiere_source)
	if resistance > 100:
		var facteur_brut := params.facteur_degats
		if se_defend:
			facteur_brut *= DEFENSE_FACTOR
		var bornes_brutes := bornes_degats(
			degats.valeur, degats.defense, facteur_brut, params.variance_degats,
			attaquant.level, cible.level
		)
		var brut := DiceUtils.random_int(bornes_brutes.x, bornes_brutes.y)
		resultat.degats = 0
		resultat.soins = floori(
			float(brut) * issue.multiplicateur * float(resistance - 100) / 100.0
		)
		return resultat
	return resultat


## LA POSTURE DÉFENSIVE sur des dégâts DÉJÀ MITIGÉS (voir `ReglesCombat.degats_apres_posture_defensive`) :
## en d100, l'état `defense` réduit les DÉGÂTS DE PV par `DEFENSE_FACTOR`, comme dans `resoudre_capacite`.
func degats_apres_posture_defensive(degats: int, cible: FicheEntite) -> int:
	if degats <= 0 or cible == null or not cible.a_le_statut("defense"):
		return degats
	return floori(float(degats) * DEFENSE_FACTOR)


## LE SECOND JET DU CLASSEUR — `DoEffect` (voir Docs/VBA/GameScripts.bas) : « l'EFFET de cette action
## s'applique-t-il ? ». Jet à part entière, indépendant de celui de la touche : une attaque empoisonneuse
## peut donc porter sans empoisonner. Ses colonnes : « EffAtt », « EffBon », « EffDef », « EffFactor »,
## « Eff TV » et « SecElem » (l'élément dont la résistance module ce jet, distinct de celui des dégâts).
##
## Il n'existe que si le masque du classeur porte le bit P_SECONDARY (`secondaire`) et `P_ALWAYS` le force
## au succès. Il ARRONDIT (Round) là où DoAttack tronque (Fix), n'a que deux issues — réussi ou raté, sans
## critique ni effleurement — et un seuil de 0 (« Eff TV ») veut dire « réussit toujours ».
func resoudre_effet_secondaire(attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null) -> bool:
	return bool(details_effet_secondaire(attaquant, cible, capacite).get("reussi", false))


## LE MÊME JET, AVEC TOUT CE QU'IL A MESURÉ : le journal peut écrire le dé, ce qui attaque, ce qui défend et
## le seuil SANS JAMAIS RELANCER LE DÉ — celui d'ici est le seul, et il est rendu.
##
## L'ORDRE DES TIRAGES NE CHANGE PAS D'UN DÉ : le facteur, PUIS le dé, puis les lectures qui ne tirent rien,
## puis le seuil. Un pouvoir qui échoue à cause d'un facteur nul a donc les mêmes valeurs qu'avant.
##
## Rend un dictionnaire dont `reussi` est le verdict : `resoudre_effet_secondaire` ne fait plus que le lire.
## `tire` dit si un dé a été lancé du tout — « toujours réussi » (l'option `touche_toujours`) ne tire RIEN,
## et le journal doit le dire plutôt que d'afficher un dé qui n'existe pas.
func details_effet_secondaire(
	attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null
) -> Dictionary:
	var params: ParametresD100 = parametres_de(capacite)
	var details := {
		"reussi": false,
		"tire": false,
		"touche_toujours": false,
		"jet": 0,
		"valeur": 0,
		"seuil": 0,
		"valeur_attaque": 0,
		"valeur_defense": 0,
		"stat_attaque": "",
		"stat_defense": "",
		"facteur": 1.0,
	}
	if attaquant == null or cible == null or params == null or not params.secondaire:
		return details
	details["stat_attaque"] = params.stat_attaque_effet
	details["stat_defense"] = params.stat_defense_effet

	# « If action always success, secondary effect too »
	if params.touche_toujours:
		details["touche_toujours"] = true
		details["reussi"] = true
		return details

	# Le SECOND effet du classeur frappe lui aussi : sa catégorie descend de la même source (le sort, sinon
	# l'arme), et une protection inférieure ne l'arrête pas davantage (voir GameConstants.rarete_perce).
	var facteur := _facteur(
		cible, params.element_effet, params.facteur_effet, attaquant.categorie_de_l_attaque(capacite))
	var jet := DiceUtils.random_int(1, DICE_BASE)
	# CHAQUE LECTURE UNE SEULE FOIS, ET DANS L'ORDRE DE LA FORMULE D'ORIGINE (la stat d'attaque, le
	# modificateur, la stat de défense, le dé) : le total est le même, et les tirages aussi.
	var valeur_attaque := attaquant.get_stat_totale(params.stat_attaque_effet)
	var modificateur := DiceUtils.get_value(params.modificateur_effet)
	var valeur_defense := cible.get_stat_totale(params.stat_defense_effet)
	var val := roundi(float(valeur_attaque + modificateur - valeur_defense + jet) * facteur)
	var seuil := DiceUtils.get_value(params.seuil_effet)
	details["facteur"] = facteur
	details["jet"] = jet
	details["valeur"] = val
	details["seuil"] = seuil
	details["valeur_attaque"] = valeur_attaque
	details["valeur_defense"] = valeur_defense
	details["tire"] = true
	details["reussi"] = facteur != 0.0 and jet > CRITICAL_FAILURE \
		and (val >= seuil or jet >= CRITICAL_SUCCESS)
	return details


## CE QUE VAUT UN POUVOIR DU CLASSEUR QUAND IL PORTE — l'EFFET qu'il produit — et `null` quand il ne porte
## pas. Le classeur n'applique son effet que si le coup a VRAIMENT porté (« Success ») ; un EFFLEUREMENT ne
## suffit que pour un pouvoir qui l'annonce (le bit P_HALVED, `demi_degats_si_effleure`) ; et il faut que
## les colonnes du classeur aient donné une VALEUR.
##
## ELLE NE LANCE AUCUN DÉ : elle REÇOIT la résolution déjà obtenue (un pouvoir du classeur a DEUX jets, voir
## resoudre_effet_secondaire) — relancer ici donnerait à la cible une seconde chance de résister et
## déplacerait la suite du combat. L'ÉLÉMENT se calcule ici (element_effectif), et SEULEMENT quand l'effet
## tombe : la consommation de dés reste identique au dé près.
func effet_du_classeur_s_il_porte(
		lanceur: FicheEntite, capacite: FicheCapacite, resolution: ResultatAttaque
	) -> EffetCapacite:
	if lanceur == null or capacite == null or resolution == null:
		return null
	var params: ParametresD100 = parametres_de(capacite)
	if not params.porte_une_valeur:
		return null
	var porte := resolution.a_touche() or (
		resolution.issue == ResultatAttaque.Issue.EFFLEURE and params.demi_degats_si_effleure
	)
	if not porte or resolution.degats <= 0:
		return null
	return params.effet_du_classeur(resolution.degats, element_effectif(lanceur, capacite))


## CE QUE LE CLASSEUR DEMANDE À FAIRE :
##   1. un pouvoir SANS VALEUR ne frappe pas — son travail est son effet ;
##   2. d'abord l'EFFET : un pouvoir dont la valeur n'est pas un coup sur les PV (soin, renfort,
##      affaiblissement, réserve vidée) — chemin du module commun ;
##   3. ensuite le COUP : un pouvoir hostile qui pose sa valeur sur les points de vie, comme une arme ;
##   4. rien du tout si un coup est déjà résolu pour cette cible.
##
## CET ORDRE EST LA RÈGLE : un pouvoir à la fois hostile et « autre chose que des dégâts » part par le
## chemin de l'EFFET. ELLE NE LANCE AUCUN DÉ et ne lit jamais `is_spell_attack` (notion du d20, voir
## ReglesD20.genre_de_pouvoir).
func genre_de_pouvoir(
		lanceur: FicheEntite, capacite: FicheCapacite, cible: FicheEntite,
		un_coup_est_deja_resolu: bool = false
	) -> GameConstants.GenreDePouvoir:
	# UN POUVOIR QU'ON ÉCRIT À LA MAIN N'EST PAS UNE ATTAQUE : `parametres_de` retombe sur
	# `ParametresD100.normaux()` — le jeu d'une ATTAQUE qui n'en déclare aucun, et ce jeu PORTE UNE VALEUR.
	# Sans cette garde, un pouvoir sans colonnes de classeur était traité comme un COUP NORMAL, en PLUS de ses
	# effets. La distinction n'est pas « la fiche a-t-elle des paramètres » mais « est-ce une ATTAQUE » :
	# 722 monstres sur 895 portent une attaque de base SANS AUCUN paramètre.
	var params: ParametresD100 = parametres_de(capacite)
	if capacite != null and capacite.parametres_d100 == null and not capacite.basic_attack:
		return GameConstants.GenreDePouvoir.AUCUN
	if not params.porte_une_valeur:
		# SAUF QUAND LE CLASSEUR LUI A ÉCRIT UN JET DE TOUCHE — le cas des pouvoirs qui ne s'expriment pas en
		# points de vie : « DeathSpell » (« Int contre Men, seuil 45 »), « Possession » (« Int contre Men,
		# seuil 40 »). Le dé est tout ce qui protège la cible : sans lui, un pouvoir sans valeur est une
		# exécution gratuite.
		if capacite != null and params.declare_une_touche() \
				and ActionsDeCombat.le_ciblage_est_hostile(capacite.cible):
			return GameConstants.GenreDePouvoir.COUP_HOSTILE
		return GameConstants.GenreDePouvoir.AUCUN
	if params.agit_autrement_que_des_degats():
		return GameConstants.GenreDePouvoir.EFFET_DU_CLASSEUR
	if un_coup_est_deja_resolu:
		return GameConstants.GenreDePouvoir.AUCUN
	if capacite != null and ActionsDeCombat.le_ciblage_est_hostile(capacite.cible):
		return GameConstants.GenreDePouvoir.COUP_HOSTILE
	return GameConstants.GenreDePouvoir.AUCUN


## Élément des dégâts, en suivant le mot-clé « Weapon » du VBA quand il est demandé.
##
## `sans_lancer` : LA LECTURE D'UN APERÇU — sans lui, cette fonction JETTE LES DÉS DE L'ARME
## (`attaquant.attaquer_avec_arme()` compose un coup complet, donc `arme.lancer_effet()`), et un écran qui
## demande seulement l'ÉLÉMENT d'un futur coup décalerait tous les jets qui suivent. Vrai, elle lit le type
## sans rien lancer (voir `FicheEntite.get_type_de_l_attaque_de_base`).
func element_effectif(attaquant: FicheEntite, capacite: FicheCapacite = null,
		sans_lancer: bool = false) -> GameConstants.TypeDegats:
	if capacite == null:
		return attaquant.get_type_de_l_attaque_de_base() if sans_lancer \
			else attaquant.attaquer_avec_arme().type
	var params: ParametresD100 = capacite.parametres_d100
	if params == null:
		return ParametresD100.normaux().element
	if params.element_de_l_arme:
		return attaquant.get_type_de_l_attaque_de_base() if sans_lancer \
			else attaquant.attaquer_avec_arme().type
	return params.element


## Élément qui module le jet de touche (colonne « HitElem » du VBA) : un élément à part de celui des dégâts —
## dans les données d'origine il vaut « None » presque partout, donc aucune résistance ne s'applique.
func element_touche(_attaquant: FicheEntite, capacite: FicheCapacite = null) -> GameConstants.TypeDegats:
	return parametres_de(capacite).element_touche


## Valeur de base des dégâts, élément et statistique de défense visée.
##
## Le socle est TOUJOURS la statistique déclarée (`stat_degats`, colonne « DamAtt ») augmentée des dés de la
## CAPACITÉ (`modificateur_degats`, colonne « DamVal ») : ce que le VBA passe à DoDamage (GameScripts.bas:509
## et :530). AUCUN dé d'arme n'entre ici : le VBA ne prend de l'arme que son ÉLÉMENT
## (`GetItemSpecificData(weapon, "Element")`, ligne 516) et son effet de bord — elle ne pèse sur les dégâts que
## par son « E-Att », déjà compté dans la statistique d'attaque. Le classeur ne donne aucun dé à ses armes
## (`effet_value = "0"`) : `attaquer_avec_arme()` rend `max(1, 0)` = 1, et prendre ce 1 pour socle ramenait
## toute attaque à 1 dégât (Défense retirée, puis plancher du VBA). Un objet qui ajoute des dés À PART le
## déclare par un champ, jamais par ses dégâts.
##
## `du_peuple` est FACULTATIF : la résolution le passe, l'aperçu le laisse vide et il est lu ici — le paquet
## est le MÊME dans les deux cas, donc l'aperçu n'annonce pas d'autres dégâts que le dé. `lancer_le_de` :
## VRAI pour la RÉSOLUTION (elle tire les dés une fois pour toutes), FAUX pour l'APERÇU (il lit la MOYENNE) —
## un affichage qui tire des dés décale tous les jets suivants.
func valeurs_degats(attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite = null,
		du_peuple: Dictionary = {}, lancer_le_de: bool = true) -> Dictionary:
	var params: ParametresD100 = parametres_de(capacite)
	var nom_defense := params.stat_defense_degats if not params.stat_defense_degats.is_empty() else params.stat_defense
	# LES DEUX STATISTIQUES DE CETTE FORMULE ONT ELLES AUSSI LEUR CIBLE CONDITIONNELLE : celle qui frappe
	# (`stat_degats`, la Force d'une arme ou l'Intelligence d'un sort) et celle qui encaisse, comme dans
	# `resoudre_capacite` — les trois systèmes du jeu lisent le même paquet.
	# ELLES ENTRENT DANS `valeur_stat` ET `valeur_defense`, PAS SEULEMENT DANS LA SOMME : le journal affiche
	# ces deux nombres À CÔTÉ DE LEUR NOM (« [magie 96 | 136 | mdf 0] »), un lecteur doit pouvoir recomposer.
	if du_peuple.is_empty():
		du_peuple = BonusConditionnels.du_coup(attaquant, cible, capacite)
	var valeur_stat := attaquant.get_stat_totale(params.stat_degats) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_l_attaque_d100(params.stat_degats)) \
		+ attaquant.get_bonus_de_degats_contre_type(cible.type_entite)
	var modificateur := DiceUtils.get_value(params.modificateur_degats) if lancer_le_de \
		else int(round(DiceUtils.get_mean_value(params.modificateur_degats)))
	var valeur_defense := cible.get_stat_totale(nom_defense) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_la_defense_d100(nom_defense))
	return {
		"valeur": valeur_stat + modificateur,
		# L'ÉLÉMENT SE DEMANDE SANS LANCER QUAND L'APPELANT NE VEUT AUCUN DÉ : par défaut cette porte passe par
		# `attaquant.attaquer_avec_arme()`, qui TIRE UN DÉ — légitime pour la résolution, interdit à un
		# affichage. Le drapeau de cette fonction descend donc jusqu'ici.
		"element": element_effectif(attaquant, capacite, not lancer_le_de),
		"defense": valeur_defense,
		"stat_degats": params.stat_degats,
		"valeur_stat": valeur_stat,
		"modificateur": modificateur,
		"nom_defense": nom_defense,
	}


## Facteur du jet de touche : la résistance de la cible (multiplicative) × celui de la capacité.
## Une résistance de 100 % rend la cible intouchable ; au-delà, le facteur est ramené à 0.
func facteur_touche(
	cible: FicheEntite,
	element: GameConstants.TypeDegats,
	capacite: FicheCapacite = null,
	categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> float:
	return _facteur(
		cible, element, parametres_de(capacite).facteur_touche, categorie_source, matiere_source)


## Facteur des dégâts : idem, avec le facteur de la capacité, et la réduction de 25 % quand
## la cible se défendait (le VBA n'applique cette réduction QU'aux dégâts de PV).
func facteur_des_degats(
	cible: FicheEntite,
	element: GameConstants.TypeDegats,
	capacite: FicheCapacite = null,
	defense_active: bool = false,
	categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> float:
	var facteur := _facteur(
		cible, element, parametres_de(capacite).facteur_degats, categorie_source, matiere_source)
	if defense_active:
		facteur *= DEFENSE_FACTOR
	return facteur


## Deux bornes de dégâts selon le mode de calcul et la variance, avant le tirage.
## Une borne du mauvais côté du signe du facteur est ramenée au signe : avec un facteur
## positif, on inflige donc toujours au moins 1 point (jamais de dégâts négatifs).
func bornes_degats(off: int, def: int, facteur: float, variance: float = 0.0, niveau_attaquant: int = 1, niveau_cible: int = 1) -> Vector2i:
	var signe := signf(facteur)
	var base := 0.0
	match mode_degats:
		ModeDegats.RATIO:
			base = _division(float(off) * float(off) * facteur, float(off + def)) * signe
		ModeDegats.RATIO_NIVEAUX:
			# FORMULE 3 : les niveaux pèsent sur les ATTRIBUTS eux-mêmes, donc une création de haut niveau frappe
			# plus fort qu'un vétéran de même caractéristique.
			# `att` et `def` sont les valeurs POSITIVES de la formule : le facteur (résistance élémentaire,
			# défense active) et le SIGNE s'appliquent à la fin. `att` EST BORNÉ À ZÉRO AVANT LA PUISSANCE :
			# une caractéristique négative donnerait `pow(-x, 1.85)` = NAN, et un seul NAN corrompt le calcul
			# des dégâts de tout le combat.
			var attributs := _division(pow(maxf(0.0, float(off)), 1.85), 20.0 + float(def))
			var niveaux := _division(
				1.0 + pow(maxf(0.0, float(niveau_attaquant)), 3.0),
				1000.0 + pow(float(niveau_cible), 2.0)
			)
			base = attributs * niveaux * facteur * signe
		ModeDegats.EXPONENTIAL:
			# FORMULE 4 : le niveau de l'attaquant entre dans une puissance (1,015 ^ niveau), l'écart de niveaux
			# donne ±2 % par niveau, et les attributs suivent une puissance 1,5 contre une racine carrée en
			# défense. LES DEUX RACINES ET LA PUISSANCE SONT BORNÉES À ZÉRO, comme en formule 3 (`pow()` d'un
			# négatif en exposant fractionnaire rend NAN) : une défense négative vaut zéro protection.
			var courbe := pow(1.015, float(niveau_attaquant))
			var ecart := 1.0 + float(niveau_attaquant - niveau_cible) * 0.02
			var attributs := _division(
				pow(maxf(0.0, float(off)), 1.5),
				10.0 + pow(maxf(0.0, float(def)), 0.5)
			)
			base = courbe * ecart * attributs * facteur * signe
		_:
			base = float(off) * facteur - float(def) * signe

	var bas := int(base * (100.0 - float(variance)) / 100.0)
	var haut := int(base * (100.0 + float(variance)) / 100.0)
	# LE PLANCHER EST UNE MÉTHODE, ET NON UN 1 ÉCRIT ICI (voir `plancher_des_degats`) : le d100 garantit 1 point à
	# un coup qui porte, le mode stratégique en autorise 0 (ses attaques frappent 1 à 3 fois). Le signe pousse le
	# plancher de l'autre côté du zéro : une absorption (facteur négatif) retire des points.
	var minimum := float(plancher_des_degats())
	if float(bas) * signe < minimum:
		bas = int(minimum * signe)
	if float(haut) * signe < minimum:
		haut = int(minimum * signe)
	return Vector2i(mini(bas, haut), maxi(bas, haut))


## LE PLANCHER DES DÉGÂTS D'UN COUP QUI PORTE.
##
## C'EST UNE MÉTHODE, ET NON UNE CONSTANTE, PARCE QUE DEUX SYSTÈMES EN VIVENT DIFFÉREMMENT : le d100 du classeur
## inflige TOUJOURS au moins 1 point, tandis qu'un système à coups multiples (le stratégique) doit pouvoir
## annoncer 0. Un troisième style n'a qu'à surcharger cette ligne.
## IL EST EN VALEUR ABSOLUE : c'est `bornes_degats` qui le place du bon côté du signe, et personne d'autre.
func plancher_des_degats() -> int:
	return 1


## Jet de sauvegarde du système d100 : 1d100 + Fix(statistique / 4) ≥ seuil (70 par défaut).
## Rien à voir avec celui du d20 (qui compare à un degré de difficulté) : chacun vit dans
## son système. Le VBA l'appelle avec la Constitution (paralysie, 80) ou le Mental (sommeil, 70).
func jet_de_sauvegarde(valeur_statistique: int, seuil: int = SEUIL_SAUVEGARDE_DEFAUT) -> bool:
	var jet := DiceUtils.random_int(1, DICE_BASE)
	return jet + int(float(valeur_statistique) / 4.0) >= seuil


## La sauvegarde d'un effet, version d100 : `1d100 + Fix(caractéristique / 4)` contre le seuil de l'effet. La
## caractéristique est celle que l'effet déclare (`stat_dd`) : un poison se défend par la Constitution, un
## sommeil par le Mental — le VBA ne connaît ni la vigueur ni les réflexes.
func jet_de_sauvegarde_d_effet(cible: FicheEntite, effet: EffetCapacite, difficulte: int,
		_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> bool:
	if cible == null or effet == null:
		return false
	# `NONE` (le défaut) veut dire « aucune caractéristique n'aide la cible » : on ne demande SURTOUT pas son
	# total sous un nom vide, qui retomberait sur la valeur neutre du moteur (les points de vie !).
	var nom := FicheEntite.nom_stat_pour_ability(effet.stat_dd)
	if nom.is_empty():
		return jet_de_sauvegarde(0, difficulte)
	return jet_de_sauvegarde(cible.get_stat_totale(nom), difficulte)


## L'ÉCART CRITIQUE du d100 : 25 points — les cinq points du d20 traduits dans l'échelle du pourcentage.
## Ce qui se mesure est de COMBIEN le dé a DÉPASSÉ le seuil (`seuil − jet` négatif, voir
## `ResultatCompetence.ecart`) : à 25 l'échec reste de justesse, à 26 il est cuisant. Voir
## `ReglesCombat.a_echoue_de_loin`.
const MARGE_DE_SECURITE: int = 25


func get_ecart_critique() -> int:
	return MARGE_DE_SECURITE


## Initiative d'un combattant : Agilité + RandomInt(1, Agilité maximale du combat / 2). L'agilité maximale
## est arrondie à la banquière (le VBA divise des entiers) et la marge vaut au moins 1, sinon
## RandomInt(1, 0) figerait les ex æquo.
##
## Le d100 ne connaît AUCUN « bonus d'initiative » : le total « initiative » de la fiche
## (`EffectTarget.INITIATIVE`) n'entre PAS ici — il appartient au d20. `agilite_maximale` est la plus haute
## Agilité EN PRÉSENCE (les deux camps), que l'appelant calcule une fois pour tout le combat.
func jet_initiative(cible: FicheEntite, agilite_maximale: int = 0) -> int:
	return cible.get_stat_totale(STAT_AGILITE) + DiceUtils.random_int(1, marge_initiative(agilite_maximale))


## La marge du d100, exposée à part : les tests et les sondes la vérifient sans lancer de dé.
func marge_initiative(agilite_maximale: int) -> int:
	return maxi(1, DiceUtils.arrondi_banquier(float(agilite_maximale) / 2.0))


## Moyenne d'Agilité d'un camp (les morts ne comptent pas), pour le jet de surprise
func moyenne_agilite(entites: Array) -> int:
	var total := 0
	var nombre := 0
	for entite in entites:
		if entite != null and entite.est_vivant():
			total += entite.get_stat_totale(STAT_AGILITE)
			nombre += 1
	if nombre == 0:
		return 0
	return DiceUtils.arrondi_banquier(float(total) / float(nombre))


## Jet de surprise et de fuite (VBA : GetAgiDiff) : 1d100 + (Agilité d'un camp − de l'autre). Le VBA ne
## compare que le PREMIER membre vivant du groupe aux ennemis : c'est à l'appelant de choisir la valeur.
##
## Le « 50 » du VBA n'est PAS à ajouter ici : les bandes de degre_surprise() sont à 10 et 90, donc 50 en est
## le CENTRE (BASE_SURPRISE), pas une composante du jet. Le jet va de 1 − écart à 100 + écart : un camp très
## agile surprend (ou fuit) toujours, un camp très lent jamais.
func jet_surprise(agilite_groupe: int, agilite_ennemis: int) -> int:
	return (agilite_groupe - agilite_ennemis) + DiceUtils.random_int(1, DICE_BASE)


func degre_surprise(jet: int) -> Surprise:
	if jet > SURPRISE_MONSTRES:
		return Surprise.MONSTRES_SURPRIS
	if jet < SURPRISE_GROUPE:
		return Surprise.GROUPE_SURPRIS
	return Surprise.AUCUNE


## --- L'interface que l'écran de combat appelle (la même dans les deux systèmes) ---

## Le jet de surprise de la rencontre : `1d100 + (Agilité moyenne du groupe − des ennemis)`. Ce sont les
## MOYENNES des vivants qui comptent ici (voir moyenne_agilite) ; le jet_surprise() brut reste disponible.
##
## LE d100 GARDE CETTE RÈGLE PARTOUT, donjon comme extérieur : la formule « 1d20 + Perception − Discrétion »
## est celle du d20 (voir ReglesD20, et les quatre seuils dans GameConstants). Le paramètre existe pour que
## l'écran de combat appelle les deux systèmes de la MÊME façon, sans savoir lequel il parle.
func jet_de_surprise(camp_groupe: Array[FicheEntite], camp_ennemis: Array[FicheEntite], _en_donjon: bool = true) -> int:
	return jet_surprise(moyenne_agilite(camp_groupe), moyenne_agilite(camp_ennemis))


func le_groupe_est_surpris(jet: int, _en_donjon: bool = true) -> bool:
	return degre_surprise(jet) == Surprise.GROUPE_SURPRIS


func les_ennemis_sont_surpris(jet: int, _en_donjon: bool = true) -> bool:
	return degre_surprise(jet) == Surprise.MONSTRES_SURPRIS


## La fuite du d100 : LE MÊME JET que la surprise (GetAgiDiff du VBA), comparé à SEUIL_FUITE. 35 sur 100,
## soit 65 % à égalité d'Agilité — le pendant du seuil de 8 sur 1d20 de la fuite du d20. Un camp lourd fuit
## mal, un camp agile fuit bien.
func fuite_reussie(camp_groupe: Array[FicheEntite], camp_ennemis: Array[FicheEntite]) -> bool:
	return jet_de_surprise(camp_groupe, camp_ennemis) >= SEUIL_FUITE


## Issue et multiplicateur d'un jet de touche : quatre degrés de réussite, et des options qui les recadrent.
##
## `defenseur` EST FACULTATIF : il ne sert qu'à UNE chose — demander à la cible si elle annule le critique
## (`ReglesCombat.le_critique_est_annule`). `attaquant` et `capacite` le sont aussi : le d100 n'en fait RIEN
## (son seuil vient de la capacité, sa valeur d'attaque est déjà calculée), ils servent aux SOUS-CLASSES —
## le mode stratégique recalcule ses pourcentages à partir des deux fiches et juge un POUVOIR autrement
## qu'une attaque de base (Magie contre Résistance, au lieu de Skill contre Speed) : voir
## ReglesStrategiques._issue_de_touche.
@warning_ignore("unused_parameter")
func _issue_de_touche(val: int, facteur: float, jet: int, params: ParametresD100, malus_seuil: int = 0,
		defenseur: FicheEntite = null, attaquant: FicheEntite = null,
		capacite: FicheCapacite = null) -> Dictionary:
	# LE SEUIL, AVANT TOUT (voir Discretion) : un attaquant qui sort de l'ombre le fait BAISSER, et c'est ainsi
	# que le d100 connaît l'« avantage » — il touche quand `val >= seuil`. La valeur vient de GameConstants,
	# l'appelant dit seulement combien.
	var seuil := DiceUtils.get_value(params.seuil_touche) - malus_seuil
	var crit := maxi(DiceUtils.get_value(params.seuil_critique), seuil)
	var seuil_echec := int(float(crit if seuil_echec_sur_critique else seuil) / 10.0)

	var multiplicateur := 0.0
	if facteur != 0.0 and (jet >= CRITICAL_SUCCESS or (val >= crit and jet > CRITICAL_FAILURE)):
		multiplicateur = GameConstants.BASE_CRIT_MULTIPLIER
	elif facteur != 0.0 and val >= seuil and jet > CRITICAL_FAILURE:
		multiplicateur = 1.0
	elif val <= seuil_echec or jet <= CRITICAL_FAILURE:
		multiplicateur = 0.0
	else:
		multiplicateur = 0.5

	# Les options recadrent le résultat, comme ApplyPower le fait après DoAttack
	if params.touche_toujours and multiplicateur < 1.0:
		multiplicateur = 1.0
	if not params.autorise_critique:
		if multiplicateur > 1.0:
			multiplicateur = 1.0
		elif multiplicateur < 0.5:
			multiplicateur = 0.5

	var issue := ResultatAttaque.Issue.RATE
	# LE CRITIQUE PEUT ÊTRE ANNULÉ PAR LA CIBLE : on REDESCEND le multiplicateur à 1 avant de juger l'issue, et
	# le coup devient NORMAL (dégâts compris), comme dans le d20 où le ×1,5 n'est pas appliqué. Sans ce
	# recalage, l'issue tomberait plus bas dans la chaîne et le coup serait compté RATÉ.
	if multiplicateur == GameConstants.BASE_CRIT_MULTIPLIER and le_critique_est_annule(defenseur):
		multiplicateur = 1.0
	if multiplicateur == GameConstants.BASE_CRIT_MULTIPLIER:
		issue = ResultatAttaque.Issue.CRITIQUE
	elif multiplicateur == 1.0:
		issue = ResultatAttaque.Issue.TOUCHE
	elif multiplicateur == 0.5:
		# Un effleurement ne blesse que si la capacité le prévoit (P_HALVED en VBA)
		if params.demi_degats_si_effleure:
			issue = ResultatAttaque.Issue.EFFLEURE
		else:
			issue = ResultatAttaque.Issue.RATE
			multiplicateur = 0.0
	elif jet <= CRITICAL_FAILURE:
		# Le dé le plus bas : le VBA parle d'un simple « Miss », on garde l'échec critique
		issue = ResultatAttaque.Issue.ECHEC_CRITIQUE

	return { "issue": issue, "multiplicateur": multiplicateur }


func _facteur(
	cible: FicheEntite,
	element: GameConstants.TypeDegats,
	facteur: float,
	categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> float:
	var resistance := cible.get_resistance_totale(element, categorie_source, matiere_source)
	# La résistance du moteur est un pourcentage ; le VBA la multiplie. 100 % ⇒ intouchable,
	# une valeur négative (faiblesse) augmente les dégâts, comme un facteur > 1.
	return maxf(0.0, (1.0 - float(resistance) / 100.0) * facteur)


## Division protégée : les modes 2 à 4 divisent par des sommes qui peuvent être nulles
## (VBA aurait planté sur ces cas, qui n'arrivent pas avec des données réelles).
func _division(numerateur: float, denominateur: float) -> float:
	if is_zero_approx(denominateur):
		return 0.0
	return numerateur / denominateur


## ==============================================================================
## TEST DE COMPÉTENCE (fouille, perception, crochetage) — modèle d100
## ==============================================================================
## En d100 la caractéristique est prise comme un TOUT (aucun modificateur de caractéristique) :
##   compétence totale = caractéristique (valeur brute) + bonus de compétence (champ + points + bonus)
##   seuil (%)         = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95)
## Le test ACTIF réussit en passant sous le seuil (1d100 ≤ seuil). Le check PASSIF est un jet DU MOTEUR
## (automatique, invisible, sans bouton) qui ajoute BONUS_PASSIF au seuil :
##   1d100 ≤ clamp(cible_d100 + BONUS_PASSIF + compétence totale − difficulté_d100, 5, 95)

const SEUIL_COMPETENCE_MIN: int = 5
const SEUIL_COMPETENCE_MAX: int = 95
## Le bonus de SEUIL du check passif, en points de pourcentage : +20 (voir resoudre_competence).
const BONUS_PASSIF: int = 20
## La barre neutre des 50 % : le seuil où deux compétences égales ont une chance sur deux. Sert de
## référence à ResultatCompetence.difficulte en d100.
const SEUIL_PASSIF_NEUTRE: int = 50


## Seuil de réussite d'un test de compétence, en pourcentage.
## Formule : clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95).
func seuil_competence(entite: FicheEntite, competence: String,
		cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> int:
	if entite == null:
		return SEUIL_COMPETENCE_MIN
	return clampi(
		cible_d100 + entite.get_total_competence(competence) - difficulte_d100,
		SEUIL_COMPETENCE_MIN,
		SEUIL_COMPETENCE_MAX
	)


## Le test de compétence du d100 : on réussit en passant SOUS le seuil (1d100 ≤ seuil). Le dé est lancé
## aussi pour le CHECK PASSIF, que le MOTEUR joue tout seul (invisible, sans bouton) : le seuil y reçoit
## le BONUS_PASSIF (+20), soit 1d100 ≤ clamp(cible_d100 + BONUS_PASSIF + compétence totale − difficulté_d100, 5, 95).
##
## L'écart critique se lit sur `ResultatCompetence.get_marge()` : `seuil − jet`, négatif sur un échec.
func resoudre_competence(entite: FicheEntite, competence: String, _difficulte: int,
		passif: bool = false, cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.competence = competence
	resultat.actif = not passif
	if entite == null:
		resultat.valide = false
		return resultat

	var caracteristique := GameConstants.get_stat_caracteristique_competence(competence)
	resultat.bonus = entite.get_bonus_competence(competence)
	resultat.modificateur = entite.get_stat_totale(caracteristique)
	var bonus_passif := BONUS_PASSIF if passif else 0
	var seuil := seuil_competence(entite, competence, cible_d100 + bonus_passif, difficulte_d100)
	resultat.total = seuil
	resultat.difficulte = SEUIL_PASSIF_NEUTRE
	resultat.jet = DiceUtils.random_int(1, DICE_BASE)
	resultat.reussi = resultat.jet <= seuil
	resultat.ecart = seuil - resultat.jet
	resultat.ecart_connu = true
	resultat.detail = (
		Traduction.texte_formate(
			"REGLE_D100_COMPETENCE_TEXT_PASSIF_DE",
			[resultat.jet, seuil, cible_d100, difficulte_d100, BONUS_PASSIF]
		)
		if passif else Traduction.texte_formate(
			"REGLE_D100_COMPETENCE_TEXT_ACTIF",
			[resultat.jet, seuil, cible_d100, difficulte_d100]
		)
	)
	return resultat


## Le SCORE PASSIF STABLE du d100 (aucun dé) : la compétence totale (stat brute + compétence + bonus).
## Voir ReglesCombat.get_score_passif.
func get_score_passif(entite: FicheEntite, competence: String) -> int:
	if entite == null:
		return 0
	return entite.get_total_competence(competence)


## Seuil de réussite d'une CARACTÉRISTIQUE PURE, en pourcentage — la même formule que `seuil_competence`,
## mais SANS le bonus de compétence : clamp(cible_d100 + caractéristique − difficulté_d100, 5, 95).
##
## LA CARACTÉRISTIQUE EST CELLE QU'ON TESTE, et non l'Agilité : une épreuve de FORCE se joue sur la Force.
## `FicheEntite.nom_stat_pour_ability` traduit, exactement comme pour le d20.
func seuil_caracteristique(entite: FicheEntite, caracteristique: GameConstants.Abilities,
		cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> int:
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	if entite == null or nom_stat.is_empty():
		return SEUIL_COMPETENCE_MIN
	return clampi(
		cible_d100 + entite.get_stat_totale(nom_stat) - difficulte_d100,
		SEUIL_COMPETENCE_MIN,
		SEUIL_COMPETENCE_MAX
	)


## UNE CARACTÉRISTIQUE PURE CONTRE UNE DIFFICULTÉ, à la manière du d100 : on réussit en passant SOUS le seuil
## (1d100 ≤ seuil), comme pour une compétence et comme pour un jet de sauvegarde — jamais ≥ comme en d20.
##
## Aucun effet de bord (voir ReglesD20.resoudre_caracteristique) ; `GameConstants.Abilities.NONE` rend un
## résultat INVALIDE plutôt que de jouer un dé pour rien.
## `total` porte le SEUIL et `difficulte` la barre des 50 %, comme dans `resoudre_competence`.
func resoudre_caracteristique(entite: FicheEntite, caracteristique: GameConstants.Abilities, _difficulte: int,
		cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.competence = FicheEntite.nom_stat_pour_ability(caracteristique)
	resultat.actif = true
	resultat.difficulte = SEUIL_PASSIF_NEUTRE
	if entite == null or resultat.competence.is_empty():
		resultat.valide = false
		return resultat
	resultat.modificateur = entite.get_stat_totale(resultat.competence)
	var seuil := seuil_caracteristique(entite, caracteristique, cible_d100, difficulte_d100)
	resultat.total = seuil
	resultat.jet = DiceUtils.random_int(1, DICE_BASE)
	resultat.reussi = resultat.jet <= seuil
	resultat.ecart = seuil - resultat.jet
	resultat.ecart_connu = true
	resultat.detail = Traduction.texte_formate(
		"REGLE_D100_COMPETENCE_TEXT_ACTIF",
		[resultat.jet, seuil, cible_d100, difficulte_d100]
	)
	return resultat
