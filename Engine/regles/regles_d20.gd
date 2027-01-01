class_name ReglesD20
extends ReglesCombat

## Système d20 (D&D / Wizardry) :
##   1. jet = 1d20 ; score = jet + bonus d'attaque (caractéristique de l'arme comprise)
##   2. un 1 naturel échoue toujours, quel que soit le score
##   3. un 20 naturel touche toujours et majore les dégâts (×1,5)
##   4. sinon, le score doit atteindre la classe d'armure de la cible
## Les dégâts viennent de l'arme (ou de l'attaque naturelle de la fiche), puis passent par les
## résistances et les réductions de la cible.

## Faces du dé de touche
const DE_TOUCHE: int = 20
## Le dé le plus bas : échec critique, quoi que dise le total
const ECHEC_AUTOMATIQUE: int = 1
## Le « 10 + modificateurs » du SCORE passif, stable et SANS DÉ (classement dans le groupe, surprise) :
## voir ReglesCombat.get_score_passif. Le TEST passif, lui, lance le d20 comme le test actif.
const PRISE_PASSIVE: int = 10
## Les compétences et leur caractéristique vivent dans le catalogue commun
## (`GameConstants.COMPETENCES`), partagé par les trois éditions du d20 : une seule liste évite
## qu'elles divergent. Le catalogue nomme la STATISTIQUE ("force", "sagesse", "chance") — le
## vocabulaire de `FicheEntite.get_modificateur` — car « Chance », le CHA des livres, n'a pas
## d'entrée dans l'énuméré `Abilities`.
##
## `caracteristique_de_competence()` rend l'énuméré pour les appelants qui en ont besoin, et NONE
## quand la statistique n'y a pas d'équivalent.


func nom_du_systeme() -> String:
	return "d20 (D&D / Wizardry)"


## L'initiative du d20 : `1d20 + le modificateur de Dextérité + le total « initiative » de la
## fiche`. Le total passe par `get_stat_totale("initiative")`, ce qui fait compter le CHAMP de la
## fiche et ses modificateurs (don, objet, état).
##
## Le bonus d'initiative sans le dé, ce qu'ajoute le d20 du combat et ce qu'affiche la FICHE DU
## PERSONNAGE (voir popup_fiche_perso, onglet « Caractéristiques ») : l'écran et le combat lisent la
## MÊME addition. La Dextérité qui compte est la TOTALE et n'est PAS plafonnée par l'armure — ce
## plafond ne mord que sur la CA (voir FicheEntite). `agilite_maximale` n'est pas utilisé : la marge
## sur l'Agilité maximale est une règle du d100 (voir ReglesD100.jet_initiative).
func bonus_initiative(cible: FicheEntite) -> int:
	if cible == null:
		return 0
	# Modificateur de Dextérité, écrit comme pour les quatre autres caractéristiques :
	# « (DEX − 10) / 2 », arrondi vers le bas.
	var modificateur_de_dexterite := floori((cible.get_stat_totale("dexterite") - 10) / 2.0)
	return modificateur_de_dexterite + int(cible.get_stat_totale("initiative"))


func jet_initiative(cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	if cible == null:
		return 0
	return DiceUtils.random_int(1, 20) + bonus_initiative(cible)


## La fuite du d20 : `1d20 + l'écart de Dextérité moyenne` doit ATTEINDRE ce seuil, 8 sur 20
## (65 % à égalité) — le pendant du SEUIL_FUITE du d100, qui est une chance sur 100.
## Les seuils de surprise, eux, vivent dans GameConstants (`SURPRISE_DONJON_*`, `SURPRISE_EXTERIEUR_*`).
const SEUIL_FUITE: int = 8

## Les deux compétences de la surprise hors donjon, par leur identifiant de CATALOGUE (voir GameConstants,
## « COMPETENCES ») : la Perception du meilleur guetteur contre la Discrétion du plus maladroit des adversaires.
const COMPETENCE_PERCEPTION: String = "perception"
const COMPETENCE_DISCRETION: String = "discretion"


## La surprise du d20 — deux régimes, la seule différence entre eux :
##
##   • DANS UN DONJON (`en_donjon = true`) : un 1d100 NU, la surprise y est une affaire de chance ;
##   • HORS D'UN DONJON : `1d20 + la PERCEPTION du meilleur membre du groupe − la DISCRÉTION du moins bon
##     des adversaires` (c'est ce que dit la fiche de la compétence Perception).
##
## Le défaut `true` garde la règle du donjon pour un appelant qui ne dit rien. L'écran de combat dit
## toujours où il se bat (voir GameState.le_combat_se_deroule_en_donjon).
func jet_de_surprise(camp_groupe: Array[FicheEntite], camp_ennemis: Array[FicheEntite], en_donjon: bool = true) -> int:
	if en_donjon:
		return DiceUtils.random_int(1, 100)
	var perception := get_meilleur_score_competence(camp_groupe, COMPETENCE_PERCEPTION)
	var discretion := get_plus_mauvais_score_competence(camp_ennemis, COMPETENCE_DISCRETION)
	return DiceUtils.random_int(1, DE_TOUCHE) + perception - discretion


func le_groupe_est_surpris(jet: int, en_donjon: bool = true) -> bool:
	if en_donjon:
		return jet < GameConstants.SURPRISE_DONJON_SEUIL_GROUPE
	return jet < GameConstants.SURPRISE_EXTERIEUR_SEUIL_GROUPE


func les_ennemis_sont_surpris(jet: int, en_donjon: bool = true) -> bool:
	if en_donjon:
		return jet > GameConstants.SURPRISE_DONJON_SEUIL_ENNEMIS
	return jet > GameConstants.SURPRISE_EXTERIEUR_SEUIL_ENNEMIS


## La moyenne d'une caractéristique sur les VIVANTS d'un camp : les morts ne comptent pas, et un
## camp vide vaut 0. C'est ce que lit la fuite du d20 (sa Dextérité) — le d100 a le pendant sur
## l'Agilité (ReglesD100.moyenne_agilite).
func moyenne_de_caracteristique(camp: Array[FicheEntite], nom_stat: String) -> int:
	var total := 0
	var nombre := 0
	for entite in camp:
		if entite != null and entite.est_vivant():
			total += entite.get_stat_totale(nom_stat)
			nombre += 1
	if nombre == 0:
		return 0
	return floori(float(total) / float(nombre))


## La fuite du d20 : `1d20 + (Dextérité moyenne du groupe − des ennemis)` doit atteindre 8.
func fuite_reussie(camp_groupe: Array[FicheEntite], camp_ennemis: Array[FicheEntite]) -> bool:
	var ecart := (
		moyenne_de_caracteristique(camp_groupe, "dexterite")
		- moyenne_de_caracteristique(camp_ennemis, "dexterite")
	)
	return DiceUtils.random_int(1, 20) + ecart >= SEUIL_FUITE


## Bonus total pour toucher : bonus d'attaque (fiche + équipement + états) et caractéristique
## déclarée par l'arme (Force, Dextérité, ou aucune).
## `main_secondaire` : le jet de l'attaque de la GAUCHE, qui suit la caractéristique de son arme
## (voir FicheEntite.get_caracteristique_arme).
func bonus_attaque(attaquant: FicheEntite, main_secondaire: bool = false) -> int:
	if attaquant == null:
		return 0
	return attaquant.get_bonus_attaque_arme(main_secondaire)


## Le bonus de touche complet, cible comprise : `bonus_attaque` ne connaît que l'attaquant (son
## arme, ses objets, ses états), alors qu'un bonus de PEUPLE dépend de la personne VISÉE — d'où les
## deux arguments, et d'où cette fonction ici plutôt que dans la fiche, qui ne sait pas qui elle
## frappera.
##
## C'est aussi la porte de l'aperçu (`ChancesDeToucher._pour_le_d20` l'appelle) : l'info-bulle et le
## dé doivent passer par les mêmes fonctions.
##
## `capacite` est transmise car `_bonus_de_touche` sait qu'un sort à jet d'attaque suit SA
## caractéristique et ses propres bonus (`is_spell_attack`), là où `bonus_attaque` ne connaît que l'arme.
func bonus_de_touche_contre(attaquant: FicheEntite, defenseur: FicheEntite,
		main_secondaire: bool = false, capacite: FicheCapacite = null) -> int:
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)
	var conditionnel := BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE)
	# Un sort à jet d'attaque a son propre bonus : « attaque des sorts » s'ajoute, comme
	# `FicheCapacite.get_attaque_de_sort` additionne déjà la table de la classe et la caractéristique.
	if capacite != null and capacite.is_spell_attack:
		conditionnel += BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE_SORT)
	return _bonus_de_touche(attaquant, main_secondaire, capacite) + conditionnel


## Quel bonus pour ce jet : l'arme de l'attaquant, ou le SORT qu'il lance. Seul endroit qui
## tranche, et c'est la capacité qui le dit (voir `FicheCapacite.is_spell_attack`) : un sort à jet
## d'attaque se calcule comme une arme, mais avec SA caractéristique et ses propres bonus.
##
## Une capacité qui déclare sa caractéristique tire son attaque d'elle (`FicheCapacite.stat_attaque`,
## lue par `get_attaque_de_sort`) — sort à jet d'attaque ou ATTAQUE DE BASE d'un monstre, qui
## retomberait sinon sur la Force, faute d'arme équipée sur une fiche de monstre.
##
## ⭐ `FicheCapacite.utilise_l_arme` L'EMPORTE SUR TOUT CELA : une capacité qui frappe avec l'arme en
## main suit le chemin d'une arme (`bonus_attaque` → `FicheEntite.get_bonus_attaque_arme`), donc la
## maîtrise d'arme de l'édition et les bonus de catégorie — même si elle a `is_spell_attack`.
##
## Sinon le coup d'arme ordinaire passe par `bonus_attaque`, comme avant.
func _bonus_de_touche(attaquant: FicheEntite, main_secondaire: bool, capacite: FicheCapacite = null) -> int:
	if capacite != null and not capacite.utilise_l_arme \
			and (capacite.is_spell_attack or capacite.stat_attaque != GameConstants.Abilities.NONE):
		return capacite.get_attaque_de_sort(attaquant)
	return bonus_attaque(attaquant, main_secondaire)


## Le d20 ne lance un dé pour une capacité que si elle DEMANDE un jet d'attaque (voir
## `FicheCapacite.is_spell_attack, ou `FicheCapacite.utilise_l_arme` — un coup porté avec l'arme en
## main vise la défense comme une attaque d'arme) — un sort qui vise la classe d'armure comme une
## arme, mais avec sa propre caractéristique et ses propres bonus (voir _bonus_de_touche), ou une
## manœuvre qui frappe avec l'arme (voir _bonus_de_touche : chemin d'arme). Tout le reste passe par
## ses EFFETS, sur le chemin commun.
##
## Ne lance aucun dé : c'est l'appelant qui le fait quand la réponse le demande.
func genre_de_pouvoir(
		_lanceur: FicheEntite, capacite: FicheCapacite, _cible: FicheEntite,
		un_coup_est_deja_resolu: bool = false
	) -> GameConstants.GenreDePouvoir:
	if un_coup_est_deja_resolu or capacite == null:
		return GameConstants.GenreDePouvoir.AUCUN
	if capacite.is_spell_attack or capacite.utilise_l_arme:
		return GameConstants.GenreDePouvoir.JET_DE_TOUCHE
	return GameConstants.GenreDePouvoir.AUCUN


func valeur_defense(defenseur: FicheEntite) -> int:
	if defenseur == null:
		return 0
	return defenseur.get_stat_totale("classe_armure")


## La défense de cette cible devant cet attaquant : la même table de peuples lue de l'autre côté
## (clé `defense` d'une ligne). `valeur_defense` ne voit pas l'attaquant, or `ChancesDeToucher` a
## besoin d'une défense qui en tienne compte.
##
## Ne lit que les entrées conditionnelles : le reste (équipement, états, classe) est déjà rassemblé
## par `get_stat_totale` dans `valeur_defense`.
func valeur_defense_contre(defenseur: FicheEntite, attaquant: FicheEntite,
		capacite: FicheCapacite = null, main_secondaire: bool = false) -> int:
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)
	return valeur_defense(defenseur) + BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.AC)


## LA CIBLE D'EFFET D'UNE SAUVEGARDE, par son nom de fiche (voir DEFENSES_DE_SAUVEGARDE) : elle permet à
## une entrée conditionnelle de dire « +2 en réflexe contre les lances » ou « +2 à toutes mes
## sauvegardes ». Une sauvegarde inconnue retombe sur la vigueur, comme partout ailleurs.
func _cible_de_sauvegarde(nom: String) -> GameConstants.EffectTarget:
	match nom:
		"reflexe": return GameConstants.EffectTarget.REF
		"volonte": return GameConstants.EffectTarget.VOL
		_: return GameConstants.EffectTarget.VIG


## Base commune des défenses. Les trois défenses de sauvegarde en dérivent : il n'y a PAS de
## variable « vigueur » à créer, la sauvegarde en est déjà la source unique de vérité.
const BASE_DEFENSE := 10
## Les trois sauvegardes, dans l'ordre où elles se déclarent partout ailleurs.
const DEFENSES_DE_SAUVEGARDE: Array[String] = ["vigueur", "reflexe", "volonte"]


## Une défense de sauvegarde vaut 10 + la sauvegarde correspondante (vigueur, réflexe, volonté),
## bonus d'équipement et d'états compris — `get_stat_totale` les additionne déjà.
## Une défense inconnue retombe sur la vigueur : c'est la sauvegarde la plus courante.
func valeur_defense_de_sauvegarde(defenseur: FicheEntite, nom: String = "vigueur") -> int:
	var sauvegarde := nom if nom in DEFENSES_DE_SAUVEGARDE else "vigueur"
	if defenseur == null:
		return BASE_DEFENSE
	return BASE_DEFENSE + defenseur.get_stat_totale(sauvegarde)


## Difficulté d'une attaque que la CIBLE doit sauvegarder pour y échapper (méthode 2) : la base
## portée par la capacité PLUS le bonus de caractéristique de l'attaquant. Le bonus est fourni
## par l'appelant : c'est la capacité qui sait quelle caractéristique la porte.
func difficulte_d_attaque(base: int, bonus_de_caracteristique: int) -> int:
	return base + bonus_de_caracteristique


## Méthode 2, côté cible : le jet de sauvegarde contre la difficulté de l'attaque. On y RÉSISTE en
## ATTEIGNANT la difficulté (≥), comme pour un test de compétence — un 20 naturel n'accorde rien
## de particulier, c'est une défense et pas une attaque.
## Rend true quand la cible ÉCHAPPE à l'attaque.
func jet_de_sauvegarde_contre(defenseur: FicheEntite, nom: String, difficulte: int,
		effet: EffetCapacite = null, source: FicheCapacite = null,
		source_entite: FicheEntite = null) -> bool:
	var sauvegarde := nom if nom in DEFENSES_DE_SAUVEGARDE else "vigueur"
	if defenseur == null:
		return false
	var jet := DiceUtils.random_int(1, 20)
	# Le bonus conditionnel a besoin de savoir contre quoi on sauvegarde : un appelant qui a l'effet
	# sous la main le passe. Les deux derniers arguments sont facultatifs : sans effet, le jet est
	# le même qu'avant.
	var valeur := defenseur.get_stat_totale(sauvegarde)
	if effet != null:
		valeur += int(bonus_de_sauvegarde_contre(defenseur, effet, source, source_entite).get("valeur", 0))
	return jet + valeur >= difficulte


## Résistance aux sorts (d20 SEULEMENT) : l'attaquant oppose son niveau et sa pénétration de sorts
## à la RM du défenseur. Rend true quand la cible RÉSISTE. Un total STRICTEMENT inférieur à celui
## de la défense n'a aucun effet — l'égalité passe. La pénétration de sorts est fournie par
## l'appelant.
func resister_par_sr(attaquant: FicheEntite, defenseur: FicheEntite, penetration_de_sorts: int = 0) -> bool:
	if defenseur == null:
		return false
	var attaque := DiceUtils.random_int(1, 20) + penetration_de_sorts
	if attaquant != null:
		attaque += attaquant.level
	var defense := defenseur.get_stat_totale("mr")
	return defense > attaque


## Étape 3 du pipeline, pour le d20 : selon la capacité, soit un jet d'attaque contre la défense
## qu'elle vise (méthode 1), soit AUCUN jet d'attaque — une boule de feu, un souffle. Dans ce
## second cas la capacité atteint simplement sa cible, et ce sont les EFFETS qui se défendent
## chacun pour soi (`EffetCapacite.sauvegarde`, avec sa propre difficulté). Une même capacité peut
## passer ses dégâts pendant que son effet de statut est résisté.
##
## Les dégâts rendus ici sont ceux de l'ARME (voie ordinaire). Une capacité qui tire ses dégâts de
## ses propres effets les applique à l'étape 4 : ce qui fait foi dans ce résultat, c'est l'ISSUE,
## et les valeurs jet/attaque/défense pour le journal.
func resoudre_touche_de_capacite(attaquant: FicheEntite, defenseur: FicheEntite, capacite: FicheCapacite) -> ResultatAttaque:
	if capacite == null:
		return resoudre_attaque(attaquant, defenseur)
	if not capacite.no_attack:
		# Une cible morte : la voie ordinaire la refuse (un coup sur un cadavre n'a pas de sens),
		# sauf si la capacité DÉCLARE qu'elle vise les morts — et alors elle ne lance même pas le
		# dé : elle le touche. C'est le `cible_les_morts` de la fiche, le P_DEAD du classeur. La
		# cible doit aussi s'y prêter : « Cendres » n'est atteignable que par un pouvoir qui les
		# lève (voir FicheEntite.est_atteignable_par).
		if not defenseur.est_vivant() and capacite.cible_les_morts and defenseur.est_atteignable_par(capacite):
			var resultat_du_mort := ResultatAttaque.new()
			resultat_du_mort.issue = ResultatAttaque.Issue.TOUCHE
			return resultat_du_mort
		return resoudre_attaque_contre(attaquant, defenseur, capacite.defense_ciblee, false, capacite)

	var resultat := ResultatAttaque.new()
	if attaquant == null or defenseur == null \
			or (not defenseur.est_vivant()
				and not (capacite.cible_les_morts and defenseur.est_atteignable_par(capacite))):
		resultat.valide = false
		return resultat
	# Aucun jet d'attaque : la capacité porte, et c'est chaque effet qui décidera de son sort.
	resultat.issue = ResultatAttaque.Issue.TOUCHE
	return resultat


## LE JET D'ATTAQUE D'UN PIÈGE, EN d20 SEULEMENT (le groupe « Jet d'attaque » de `FichePiege` ; en d100
## un piège qui attaque porte une `capacite_d100` résolue comme un pouvoir) : la source n'est pas une
## créature — elle annonce son bonus
## de toucher (`bonus_attaque`) et la DÉFENSE qu'elle vise (`defense_ciblee` : la classe d'armure, ou
## « vigueur » / « reflexe » / « volonte », soit 10 + la sauvegarde, comme une capacité). Un 1 naturel
## manque toujours, un 20 naturel touche toujours et sort en CRITIQUE — c'est aux EFFETS de décider ce
## qu'un critique change, ce résultat-ci ne double rien (il n'y a pas d'arme).
##
## ⚠️ Le bonus est celui de la fiche, TEL QUEL : sans attaquant, ni arme, ni caractéristique, ni
## avantage de cachette, et les bonus conditionnels de peuple (`BonusConditionnels.du_coup`) se taisent
## — ils ont besoin des deux fiches. La cible, elle, garde sa défense, ses objets et ses états compris
## dans `valeur_defense` / `valeur_defense_de_sauvegarde`.
func resoudre_attaque_du_piege(defenseur: FicheEntite, bonus_attaque: int = 0, defense_ciblee: String = "classe_armure") -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	if defenseur == null or not defenseur.est_vivant():
		resultat.valide = false
		return resultat
	resultat.jet = DiceUtils.random_int(1, DE_TOUCHE)
	resultat.attaque = resultat.jet + bonus_attaque
	if defense_ciblee in DEFENSES_DE_SAUVEGARDE:
		resultat.defense = valeur_defense_de_sauvegarde(defenseur, defense_ciblee)
	else:
		resultat.defense = valeur_defense(defenseur)
	if resultat.jet == ECHEC_AUTOMATIQUE:
		resultat.issue = ResultatAttaque.Issue.ECHEC_CRITIQUE
	elif resultat.jet == DE_TOUCHE or resultat.attaque >= resultat.defense:
		resultat.issue = (
			ResultatAttaque.Issue.CRITIQUE if resultat.jet == DE_TOUCHE and not le_critique_est_annule(defenseur)
			else ResultatAttaque.Issue.TOUCHE
		)
	else:
		resultat.issue = ResultatAttaque.Issue.RATE
	return resultat


## Le nom de sauvegarde que ce système attend, à partir de l'énum de l'effet. Un type inconnu
## (AUCUNE) retombe sur la vigueur : c'est l'appelant qui décide de ne pas lancer de jet.
const NOMS_DE_SAUVEGARDE: Dictionary = {
	GameConstants.TypeSauvegarde.VIGUEUR: "vigueur",
	GameConstants.TypeSauvegarde.REFLEXE: "reflexe",
	GameConstants.TypeSauvegarde.VOLONTE: "volonte",
}


## La sauvegarde d'un effet, version d20 : le jet de la cible contre la difficulté de l'effet. Elle
## lance le d20 UNE fois, ici, et rend tout ce qu'elle a lu — le journal recopie, il ne relance
## jamais (voir `JournalDeCombat.detail_de_la_sauvegarde`).
##
## LES MÊMES LECTURES, DANS LE MÊME ORDRE QUE `jet_de_sauvegarde_contre` : le nom de la sauvegarde
## d'abord (replié sur « vigueur » s'il est inconnu), puis le dé, puis le total de la fiche. Un effet
## sans sauvegarde, ou une cible absente, ne tire donc rien.
func details_jet_de_sauvegarde(cible: FicheEntite, effet: EffetCapacite, difficulte: int,
		source: FicheCapacite = null, source_entite: FicheEntite = null) -> Dictionary:
	var details := {
		"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
		"dd": difficulte, "stat": "", "reussi": false,
		# Le bonus conditionnel : la part de `valeur` qui vient d'un effet visant
		# `SAUVEGARDES_CONTRE_TYPES`, et les types de l'effet SUBI qui l'ont déclenché. Le journal
		# s'en sert pour l'écrire.
		"bonus": 0, "bonus_types": [],
	}
	if effet == null or effet.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
		return details
	details["a_sauvegarde"] = true
	var sauvegarde := str(NOMS_DE_SAUVEGARDE.get(effet.sauvegarde, "vigueur"))
	if not sauvegarde in DEFENSES_DE_SAUVEGARDE:
		sauvegarde = "vigueur"
	details["stat"] = sauvegarde
	if cible == null:
		# Aucun dé : la voie ordinaire refuse un défenseur absent (`jet_de_sauvegarde_contre`).
		return details
	var jet := DiceUtils.random_int(1, 20)
	# Le dé est tiré AVANT le bonus, et c'est l'ordre d'origine : le bonus ne consomme rien pour
	# une formule sans dé (« 2 ») et ne se calcule que si un effet correspond.
	var conditionnel := bonus_de_sauvegarde_contre(cible, effet, source, source_entite)
	var bonus := int(conditionnel.get("valeur", 0))
	var valeur := cible.get_stat_totale(sauvegarde) + bonus
	details["jet"] = jet
	details["valeur"] = valeur
	details["bonus"] = bonus
	details["bonus_types"] = conditionnel.get("types", [])
	details["tire"] = true
	details["reussi"] = jet + valeur >= difficulte
	return details


func jet_de_sauvegarde_d_effet(cible: FicheEntite, effet: EffetCapacite, difficulte: int,
		source: FicheCapacite = null, source_entite: FicheEntite = null) -> bool:
	# Une seule porte, un seul dé : la forme courte ne fait que lire ce que la longue a mesuré.
	return bool(details_jet_de_sauvegarde(cible, effet, difficulte, source, source_entite).get("reussi", false))


## Bonus conditionnel d'une sauvegarde : on additionne, sur la CIBLE, les effets qui visent
## `SAUVEGARDES_CONTRE_TYPES` et dont les `types_vises` recoupent ceux de l'effet SUBI (voir
## `ReglesCombat.types_de_l_effet`). Leur formule EST leur valeur — « 2 » pour +2, « -2 » pour un
## malus. Ce sont les `types_vises` qui parlent, jamais `types` (ce que l'effet EST) ; une liste
## VIDE vaut « tous les types » (l'ancien `ALL_SAVES`). « spell » est déduit de la catégorie de la
## capacité source, « objet » n'est jamais déduit. Aucun dé n'est consommé quand rien ne correspond.
##
## Rend `{ "valeur": int, "types": Array[String] }`, les types rendus étant ceux de l'EFFET SUBI qui
## ont déclenché le bonus : c'est ce que le journal écrit.
func bonus_de_sauvegarde_contre(cible: FicheEntite, effet: EffetCapacite,
		source: FicheCapacite = null, source_entite: FicheEntite = null) -> Dictionary:
	var resultat := { "valeur": 0, "types": [] }
	if cible == null or effet == null:
		return resultat
	var subis: Array[String] = ReglesCombat.types_de_l_effet(effet, source)
	var total := 0
	var declencheurs: Array[String] = []
	for entree in cible.etats_actifs:
		var porte: EffetCapacite = entree.get("effet")
		if porte == null or porte.cible_stat != GameConstants.EffectTarget.SAUVEGARDES_CONTRE_TYPES:
			continue
		var communs := _types_communs(porte.types_vises, subis)
		if communs.is_empty():
			continue
		total += DiceUtils.get_value(porte.formule)
		for mot in communs:
			if not declencheurs.has(mot):
				declencheurs.append(mot)
	# Les OBJETS ÉQUIPÉS et la CLASSE parlent aussi : leurs bonus vivent dans LEURS fiches, pas dans un
	# état porté — `FicheEntite.get_bonus_de_sauvegarde_contre` les connaît et juge avec la même
	# comparaison de types. Toujours aucun dé : ce sont des entiers de fiche.
	var de_la_fiche: int = cible.get_bonus_de_sauvegarde_contre(subis)
	if de_la_fiche != 0:
		total += de_la_fiche
		for mot in subis:
			if not declencheurs.has(mot):
				declencheurs.append(mot)
	# Le second axe du « contre » : le TYPE DE LA CRÉATURE QUI AGIT. Le porteur d'un objet
	# `bonus_sauvegarde_contre_type` reçoit son montant contre toute attaque ou tout effet venant
	# d'une entité de ce type — la source est connue quand l'appelant la transmet (ApplicationEffets
	# passe son lanceur).
	if source_entite != null:
		var contre_type := cible.get_bonus_de_sauvegarde_contre_type(source_entite.type_entite)
		if contre_type != 0:
			total += contre_type
			var nom := GameConstants.get_nom_type_entite(source_entite.type_entite).to_lower()
			if not declencheurs.has(nom):
				declencheurs.append(nom)
	resultat["valeur"] = total
	resultat["types"] = declencheurs
	return resultat


## Le bonus d'un dictionnaire « type : montant », pour ces types subis — la forme de
## `DefinitionClasse.bonus_sauvegarde_contre`, de celle de la RACE et de celle d'un OBJET.
##
## Même comparaison que `les_types_se_recoupent`, appliquée clé par clé : chaque type porte SON
## montant, ce qui permet un bonus sur l'un et un malus sur l'autre. La clé `tout`
## (`GameConstants.MOT_DE_TOUS_LES_TYPES`) vaut « tous les types », traitée en passant une liste
## vide à la comparaison. Aucun dé : ce sont des entiers de fiche.
static func le_bonus_contre_types(bonus: Dictionary, types_subis: Array[String]) -> int:
	var total := 0
	for cle in bonus.keys():
		var liste: Array[String] = []
		if str(cle) != GameConstants.MOT_DE_TOUS_LES_TYPES:
			liste.append(str(cle))
		if les_types_se_recoupent(liste, types_subis):
			total += int(bonus[cle])
	return total


## Ce bonus porte-t-il sur ces types ? La règle de comparaison des types, exposée parce que les
## FICHES s'en servent aussi (objet équipé, classe : `FicheEntite.get_bonus_de_sauvegarde_contre`).
##
## Une liste de bonus VIDE vaut « tous les types », donc elle recoupe toujours. Les mots se
## comparent en minuscules, sans espaces autour : « Feu » et « feu » sont le même type.
static func les_types_se_recoupent(liste_du_bonus: Array[String], types_subis: Array[String]) -> bool:
	if liste_du_bonus.is_empty():
		return true
	for mot in liste_du_bonus:
		var propre := mot.strip_edges().to_lower()
		if not propre.is_empty() and types_subis.has(propre):
			return true
	return false


## Les types d'un BONUS qui recoupent ceux de l'effet SUBI — la même règle que ci-dessus, mais qui rend les
## MOTS (c'est le journal qui les veut) plutôt qu'un oui/non.
static func _types_communs(liste_du_bonus: Array[String], types_subis: Array[String]) -> Array[String]:
	var communs: Array[String] = []
	if liste_du_bonus.is_empty():
		return types_subis.duplicate()
	for mot in liste_du_bonus:
		var propre := mot.strip_edges().to_lower()
		if not propre.is_empty() and types_subis.has(propre) and not communs.has(propre):
			communs.append(propre)
	return communs


## La règle du critique annulé vit dans le socle (`ReglesCombat.le_critique_est_annule`) : la même
## pour les deux systèmes, elle se contente de lire la fiche (aucun dé tiré quand la résistance est
## nulle). Le d20 l'appelle au 20 naturel, le d100 quand son multiplicateur est celui du critique.


## L'ÉCART CRITIQUE du d20 : cinq points. Un échec de cinq points ou moins ne déclenche RIEN — c'est
## l'écart au DD que `get_marge()` donne (négatif quand le test échoue) ; six points déclenchent.
## Voir `ReglesCombat.a_echoue_de_loin`.
const MARGE_DE_SECURITE: int = 5


func get_ecart_critique() -> int:
	return MARGE_DE_SECURITE


func texte_attaque(attaquant: FicheEntite, capacite: FicheCapacite = null) -> String:
	# Le bonus TOTAL, et pas la seule caractéristique : `get_bonus_attaque_arme()` réunit le bonus
	# de la fiche, la maîtrise de classe, l'arme magique et les états, PLUS la caractéristique de
	# l'arme. La mention « (2 mains) » explique des dégâts plus hauts.
	# ⚠️ Un SORT à jet d'attaque ne se calcule pas comme une arme (voir `_bonus_de_touche`) : c'est la
	# capacité qui le dit, d'où le paramètre facultatif. Sans lui, le journal d'un sort montrait le bonus
	# de l'arme (« +1 ») au lieu de celui du sort (« +5 »).
	if attaquant == null:
		return ""

	var par_le_sort := capacite != null and not capacite.utilise_l_arme and (
		capacite.is_spell_attack or capacite.stat_attaque != GameConstants.Abilities.NONE
	)
	var texte := GameConstants.formater_modificateur(_bonus_de_touche(attaquant, false, capacite))
	if not par_le_sort:
		var arme := attaquant.get_arme_equipee()
		if arme != null and arme.est_versatile() and attaquant.est_tenue_deux_mains():
			texte += Traduction.texte("REGLE_D20_TEXTE_ATTAQUE_TEXT")
	return texte


## Les dégâts de l'ARME, écrits comme on les lit : « 1d8 +3 ». Le calcul n'est pas ici, il vient de
## la fiche (`FicheEntite.get_degats_arme`), donc de la règle que le combat joue (voir
## `attaquer_avec_arme`) : ici on ne fait que l'écrire.
##
## Le bonus s'écrit AVEC SON SIGNE (« +3 », « −1 », « +0 »), comme l'attaque. Vide quand il n'y a
## rien à annoncer (main secondaire sans arme).
func texte_degats_arme(attaquant: FicheEntite, main_secondaire: bool = false) -> String:
	if attaquant == null:
		return ""
	var degats: Dictionary = attaquant.get_degats_arme(main_secondaire)
	var formule := str(degats.get("formule", "")).strip_edges()
	if formule.is_empty():
		return ""
	return "%s %s" % [formule, GameConstants.formater_modificateur(int(degats.get("bonus", 0)))]


## Le jet d'attaque ordinaire : contre la classe d'armure.
func resoudre_attaque(attaquant: FicheEntite, defenseur: FicheEntite, main_secondaire: bool = false) -> ResultatAttaque:
	return resoudre_attaque_contre(attaquant, defenseur, "classe_armure", main_secondaire)


## Méthode 1 de résolution d20 : le jet d'attaque contre la défense CHOISIE — la classe d'armure
## par défaut, ou l'une des trois défenses de sauvegarde (vigueur, réflexe, volonté), à la manière
## de D&D 4e. Tout le reste (1 naturel, 20 naturel, dégâts, mitigation) est identique.
##
## `capacite` : la CAPACITÉ qui frappe, quand c'est elle et non une arme — c'est elle qui sait si
## son attaque est magique (FicheCapacite.is_spell_attack) et quelle caractéristique la porte. Sans
## elle, c'est l'attaque ordinaire de l'attaquant (son arme).
func resoudre_attaque_contre(attaquant: FicheEntite, defenseur: FicheEntite, nom_defense: String = "classe_armure", main_secondaire: bool = false, capacite: FicheCapacite = null) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	if attaquant == null or defenseur == null or not defenseur.est_vivant():
		resultat.valide = false
		return resultat

	# LA DISSIMULATION, AVANT LE DÉ : une cible cachée fait rater l'attaque sans qu'aucun jet de
	# touche ait lieu (voir ReglesCombat.dissimule). C'est ici parce que TOUTE attaque d20 qui a un
	# jet de touche passe par cette fonction, tandis qu'une capacité `no_attack` n'y vient jamais.
	if dissimule(defenseur):
		resultat.dissimule = true
		resultat.issue = ResultatAttaque.Issue.RATE
		return resultat

	# Ce que la cible DÉCLENCHE, une fois pour tout le coup : les trois étapes qui suivent (attaque,
	# défense, dégâts) lisent ce même paquet, et aucune autre ligne de ce fichier ne redemande la
	# race, la classe ou l'arme de quiconque — une fois par coup, et une fois PAR CIBLE quand un
	# pouvoir en touche plusieurs (voir BonusConditionnels.du_coup).
	# Aucun dé n'est tiré ici (les formules sont lues à leur moyenne) : le jet qui suit est celui
	# d'avant, dans le même ordre.
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)

	# L'avantage du coup, en un seul total : la CACHETTE (voir Discretion), ce que L'ATTAQUANT porte
	# (`Statut.avantage_attaque` — un aveugle frappe avec désavantage) et ce que la CIBLE offre à qui
	# la vise (`Statut.avantage_adversaire` — une créature paralysée ou étourdie « offre l'avantage à
	# ses attaquants », comme le disent les commentaires de GameConstants.States).
	# `DiceUtils.random_roll` reçoit ce total RAMENÉ À ±1 : 1 = deux dés en gardant le meilleur,
	# -1 = deux dés en gardant le pire, 0 = un seul dé.
	var avantage := Discretion.avantage_total(attaquant, defenseur)
	resultat.jet = (
		DiceUtils.random_roll(1, DE_TOUCHE, 0, avantage) if avantage != 0
		else DiceUtils.random_int(1, DE_TOUCHE)
	)
	# Les deux lectures du peuple visé sont ici, et nulle part ailleurs : `toucher` du côté de qui
	# frappe, `defense` du côté de qui encaisse. La même ligne de table peut donc dire les deux.
	resultat.attaque = resultat.jet + _bonus_de_touche(attaquant, main_secondaire, capacite) \
		+ BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE)
	if capacite != null and capacite.is_spell_attack:
		resultat.attaque += BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE_SORT)
	# La défense aussi a sa cible : la CA prend la sienne, et une défense de SAUVEGARDE prend la
	# sienne (« vigueur », « réflexe », « volonté »), plus « toutes les sauvegardes ». Les deux ne se
	# mêlent pas : un bonus de CA ne protège pas d'un sort qui demande une sauvegarde.
	resultat.defense = valeur_defense(defenseur) + BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.AC)
	if nom_defense in DEFENSES_DE_SAUVEGARDE:
		resultat.defense = (
			valeur_defense_de_sauvegarde(defenseur, nom_defense)
			+ BonusConditionnels.valeur(du_peuple, _cible_de_sauvegarde(nom_defense))
			+ BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ALL_SAVES)
		)

	# Le 1 naturel échoue même si le score dépassait la classe d'armure
	if resultat.jet == ECHEC_AUTOMATIQUE:
		resultat.issue = ResultatAttaque.Issue.ECHEC_CRITIQUE
		return resultat

	if resultat.jet == DE_TOUCHE or resultat.attaque >= resultat.defense:
		# Un sort à jet d'attaque n'emprunte que l'ISSUE. Ses dégâts viennent de ses EFFETS (la
		# quatrième étape du combat), jamais de l'arme de celui qui le lance : ce résultat dit
		# seulement « il touche » — un 20 naturel reste un critique, mais il ne double rien ici.
		if capacite != null and capacite.is_spell_attack:
			resultat.issue = (
				ResultatAttaque.Issue.CRITIQUE if resultat.jet == DE_TOUCHE and not le_critique_est_annule(defenseur)
				else ResultatAttaque.Issue.TOUCHE
			)
			return resultat

		var info_arme: Dictionary = attaquant.attaquer_avec_arme(main_secondaire)
		# Le bonus de dégâts du peuple visé s'ajoute AVANT `resoudre_defenses` : la résistance de la
		# cible s'applique par-dessus et le ×1,5 du critique l'emporte, comme le `bonus_degats` d'un
		# objet (voir FicheItem.bonus_degats). Un « +2 contre les humains » vaut donc +3 sur un
		# critique.
		var degats_bruts: int = info_arme.degats + BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.DEGATS)
		if resultat.jet == DE_TOUCHE and not le_critique_est_annule(defenseur):
			resultat.issue = ResultatAttaque.Issue.CRITIQUE
			degats_bruts = floori(degats_bruts * GameConstants.BASE_CRIT_MULTIPLIER)
		else:
			resultat.issue = ResultatAttaque.Issue.TOUCHE

		# La catégorie de l'ARME descend avec le coup : un coup d'arme n'a pas de capacité, donc
		# c'est l'arme qui se prononce, et elle traverse une protection d'un type de dégâts inférieur
		# au sien (voir GameConstants.rarete_perce). Sa MATIÈRE aussi : une lame d'argent perce une
		# protection que la catégorie seule ne perce pas. `rarete` et `matiere` viennent
		# d'`attaquer_avec_arme`, la même porte que son type.
		var defenses := resoudre_defenses(
			degats_bruts, info_arme.type, defenseur, info_arme.rarete, info_arme.matiere)
		resultat.degats = defenses.degats
		resultat.soins = defenses.soins
		return resultat

	resultat.issue = ResultatAttaque.Issue.RATE
	return resultat


## La caractéristique qui porte une compétence (Sagesse pour repérer, Dextérité pour les doigts), lue
## dans le catalogue commun (`GameConstants.COMPETENCES`, sa colonne `caracteristique`).
##
## Deux replis différents : un NOM DE COMPÉTENCE inconnu ne rend pas NONE, le catalogue répond alors
## sa valeur par défaut (`get_stat_caracteristique_competence` → « sagesse ») ; un MOT DU CATALOGUE
## que ce `match` ne connaît pas rend NONE, et c'est un vrai défaut — la compétence n'a plus aucune
## caractéristique. Toute valeur ajoutée à la colonne `caracteristique` du catalogue doit donc avoir
## son cas ICI.
func caracteristique_de_competence(competence: String) -> GameConstants.Abilities:
	match GameConstants.get_stat_caracteristique_competence(competence):
		"force": return GameConstants.Abilities.STRENGTH
		"dexterite": return GameConstants.Abilities.DEXTERITY
		"constitution": return GameConstants.Abilities.CONSTITUTION
		"intelligence": return GameConstants.Abilities.INTELLIGENCE
		"sagesse": return GameConstants.Abilities.WISDOM
		"chance": return GameConstants.Abilities.CHANCE
		"agilite": return GameConstants.Abilities.AGILITY
		"mental": return GameConstants.Abilities.MENTAL
	return GameConstants.Abilities.NONE


## Le test de compétence du d20 : 1d20 + modificateur de caractéristique + bonus de compétence
## contre la difficulté cible. On réussit en l'ATTEIGNANT (≥), comme un jet de touche, et un 20
## naturel n'accorde rien de spécial : c'est un test, pas une attaque.
##
## Le CHECK PASSIF est le même jet, que le MOTEUR lance tout seul (invisible, sans bouton) : 1d20 +
## compétence passive contre le DD passif. Le score STABLE qui classe les membres d'un groupe est
## `get_score_passif` (10 + modificateur + bonus), pas ce jet.
func resoudre_competence(entite: FicheEntite, competence: String, difficulte: int, passif: bool = false,
		_cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		_difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.competence = competence
	resultat.difficulte = difficulte
	resultat.actif = not passif
	if entite == null:
		resultat.valide = false
		return resultat

	# On demande la STATISTIQUE au catalogue (et non un `Abilities`) : c'est ce qui permet à
	# « Personnalité » de se jouer sur « chance », le CHA des livres.
	var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
	resultat.modificateur = entite.get_modificateur(nom_stat)
	resultat.bonus = entite.get_bonus_competence(competence)
	resultat.jet = DiceUtils.random_int(1, DE_TOUCHE)
	resultat.total = resultat.jet + resultat.modificateur + resultat.bonus
	resultat.reussi = resultat.total >= difficulte
	resultat.detail = _detail_competence(resultat, nom_stat)
	return resultat


## Le SCORE PASSIF STABLE du d20 (aucun dé) : PRISE_PASSIVE + modificateur + bonus. Voir
## ReglesCombat.get_score_passif.
func get_score_passif(entite: FicheEntite, competence: String) -> int:
	if entite == null:
		return 0
	var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
	return PRISE_PASSIVE + entite.get_modificateur(nom_stat) + entite.get_bonus_competence(competence)


## Une caractéristique PURE contre une difficulté : 1d20 + SON SEUL modificateur, et rien d'autre —
## ni bonus de compétence, ni caractéristique choisie par le catalogue (contrairement à
## `resoudre_competence` juste au-dessus).
##
## On réussit en ATTEIGNANT la difficulté (≥), comme un test de compétence. `GameConstants.Abilities.NONE`
## n'a pas de statistique : le résultat est INVALIDE et rien n'est joué (voir FicheSite.a_un_test, et
## PointInteret.tester qui s'en sert).
##
## `ResultatCompetence.competence` porte ici le NOM DE LA STATISTIQUE (« force »), puisque c'est elle
## qui a été jouée : la fiche et les écrans y lisent ce qu'ils affichent.
func resoudre_caracteristique(entite: FicheEntite, caracteristique: GameConstants.Abilities, difficulte: int,
		_cible_d100: int = ReglesCombat.CIBLE_D100_DEFAUT,
		_difficulte_d100: int = ReglesCombat.DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.difficulte = difficulte
	resultat.actif = true
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	if entite == null or nom_stat.is_empty():
		resultat.valide = false
		return resultat
	resultat.competence = nom_stat
	resultat.modificateur = entite.get_modificateur(nom_stat)
	resultat.jet = DiceUtils.random_int(1, DE_TOUCHE)
	resultat.total = resultat.jet + resultat.modificateur
	resultat.reussi = resultat.total >= difficulte
	# Même écriture que `_detail_competence` : la caractéristique ne s'affiche que si elle apporte quelque
	# chose — un « FOR +0 » dans la ligne n'apprend rien au joueur.
	var morceaux := PackedStringArray(["d20 %d" % resultat.jet])
	if resultat.modificateur != 0:
		morceaux.append("%s %s" % [
			GameConstants.get_abrege_caracteristique(caracteristique),
			GameConstants.formater_modificateur(resultat.modificateur),
		])
	resultat.detail = Traduction.texte("REGLE_D20_CARACTERISTIQUE_TEXT") % [" ".join(morceaux), resultat.total, difficulte]
	return resultat


## « d20 14 + SAG +1 +2 = 17 contre 15 », ou « d20 14 (passif) + SAG +1 = 15 contre 15 » pour un
## check passif. Les libellés sont ceux de ce système : la présentation ne fait que l'afficher.
func _detail_competence(resultat: ResultatCompetence, nom_stat: String) -> String:
	var de := (
		Traduction.texte_formate("REGLE_D20_DETAIL_COMPETENCE_TEXT_PASSIF_DE", [resultat.jet])
		if not resultat.actif else "d20 %d" % resultat.jet
	)
	var morceaux := PackedStringArray([de])
	var abrege := GameConstants.get_abrege_stat(nom_stat)
	# La caractéristique ne s'affiche que si elle apporte quelque chose : un « SAG +0 » dans
	# la ligne n'apprend rien au joueur.
	if not nom_stat.is_empty() and not abrege.is_empty() and resultat.modificateur != 0:
		morceaux.append("%s %s" % [abrege, GameConstants.formater_modificateur(resultat.modificateur)])
	if resultat.bonus != 0:
		morceaux.append(GameConstants.formater_modificateur(resultat.bonus))
	return Traduction.texte("REGLE_D20_CARACTERISTIQUE_TEXT") % [" ".join(morceaux), resultat.total, resultat.difficulte]
