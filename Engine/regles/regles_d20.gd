class_name ReglesD20
extends ReglesCombat

## Système d20 (D&D / Wizardry), celui du jeu aujourd'hui :
##   1. jet = 1d20 ; score = jet + bonus d'attaque (caractéristique de l'arme comprise)
##   2. un 1 naturel échoue toujours, quel que soit le score
##   3. un 20 naturel touche toujours et majore les dégâts (×1,5)
##   4. sinon, le score doit atteindre la classe d'armure de la cible
## Les dégâts viennent de l'arme (ou de l'attaque naturelle de la fiche), puis passent
## par les résistances et les réductions de la cible.

## Faces du dé de touche
const DE_TOUCHE: int = 20
## Le dé le plus bas : échec critique, quoi que dise le total
const ECHEC_AUTOMATIQUE: int = 1
## Le « 10 + modificateurs » du test passif : pas de dé, un score stable. C'est ce qui permet
## au groupe de « remarquer » quelque chose en marchant sans lancer les dés à chaque pas.
const PRISE_PASSIVE: int = 10
## ⭐ LES COMPÉTENCES ET LEUR CARACTÉRISTIQUE VIVENT DANS LE CATALOGUE COMMUN
## (GameConstants.COMPETENCES), pas ici : les trois éditions du d20 partagent les mêmes dix
## compétences, et une seule liste évite qu'elles divergent. Le catalogue nomme la STATISTIQUE
## ("force", "sagesse", "chance") — le vocabulaire de FicheEntite.get_modificateur — parce que
## « Chance », le CHA des livres, n'a pas d'entrée dans l'énuméré `Abilities`.
##
## `caracteristique_de_competence()` reste là pour les appelants qui veulent l'énuméré (un
## affichage, un test), et rend NONE quand la statistique n'y a pas d'équivalent.


func nom_du_systeme() -> String:
	return "d20 (D&D / Wizardry)"


## L'initiative du d20 : `1d20 + le modificateur de Dextérité + le total « initiative » de la
## fiche`. Le total passe par `get_stat_totale("initiative")`, ce qui fait compter le CHAMP de la
## fiche et ses modificateurs (un don « Réflexes du félin », un objet, un état).
##
## `agilite_maximale` n'est pas utilisé : la marge sur l'Agilité maximale du combat est une règle
## du d100 (voir ReglesD100.jet_initiative), pas du d20.
## ⭐⭐⭐ LE BONUS D'INITIATIVE, SANS LE DÉ : ce qui s'ajoute au d20 de l'ordre du combat, et ce que la FICHE
## DU PERSONNAGE affiche (voir popup_fiche_perso, onglet « Caractéristiques »). Demande de l'auteur, 7 déc.
## 2026 : « sur la feuille de personnage au niveau de l'initiative peux-tu indiquer le bonus total de
## celle-ci en incluant le modificateur de dextérité (comme elle est calculée en combat) ».
##
## ⚠️⚠️ LA FORMULE VIT ICI, ET LE JET L'APPELLE : l'écran qui écrit ce nombre et le combat qui le joue
## doivent lire la MÊME addition. La fiche affichait `get_stat_totale("initiative")` seul — le champ de la
## fiche et ses dons, mais pas la part de la Dextérité — si bien qu'un personnage nerveux voyait un bonus que
## le combat n'appliquait pas : +2 annoncé, +5 joué. C'est le genre d'écart qu'un joueur ne peut ni voir ni
## comprendre.
##
## ⭐ La Dextérité qui compte est la TOTALE (la caractéristique plus ce qui la modifie) et elle n'est PAS
## plafonnée par l'armure : le plafond de Dextérité d'une armure ne mord que sur la CA (voir FicheEntite),
## jamais sur l'initiative.
func bonus_initiative(cible: FicheEntite) -> int:
	if cible == null:
		return 0
	# Le modificateur de Dextérité, écrit comme le jeu l'écrit pour les quatre autres
	# caractéristiques : « (DEX − 10) / 2 », arrondi vers le bas.
	var modificateur_de_dexterite := floori((cible.get_stat_totale("dexterite") - 10) / 2.0)
	return modificateur_de_dexterite + int(cible.get_stat_totale("initiative"))


func jet_initiative(cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	if cible == null:
		return 0
	return DiceUtils.random_int(1, 20) + bonus_initiative(cible)


## La fuite du d20 : `1d20 + l'écart de Dextérité moyenne` doit ATTEINDRE ce seuil. 8 sur 20,
## soit 65 % à égalité — le pendant exact du SEUIL_FUITE du d100, qui est une chance sur 100.
## ⚠️ LES SEUILS DE SURPRISE, EUX, VIVENT DANS GameConstants (`SURPRISE_DONJON_*` et `SURPRISE_EXTERIEUR_*`) :
## ce sont des réglages de jeu, et l'auteur les règle là, avec les autres.
const SEUIL_FUITE: int = 8

## Les deux compétences de la surprise hors donjon, par leur identifiant de CATALOGUE (voir GameConstants,
## « COMPETENCES ») : la Perception du meilleur guetteur contre la Discrétion du plus maladroit des adversaires.
const COMPETENCE_PERCEPTION: String = "perception"
const COMPETENCE_DISCRETION: String = "discretion"


## ⭐⭐⭐ LA SURPRISE DU d20 — DEUX RÉGIMES, ET C'EST LA SEULE DIFFÉRENCE ENTRE EUX.
##
##   • DANS UN DONJON (`en_donjon = true`) : un **1d100 NU** — la règle d'origine, où la surprise est une affaire
##     de chance. Décision de l'auteur, 10 déc. 2026 : « en donjon je ne sais plus je crois que c'est un simple
##     % +- c'est bien comme ça ».
##   • HORS D'UN DONJON : `1d20 + la PERCEPTION du meilleur membre du groupe − la DISCRÉTION du moins bon des
##     adversaires` — demande de l'auteur, mot pour mot : « avant le début du combat […] on effectue le jet
##     suivant 1d20 + perception (meilleur membre du groupe) - discretion (moins bon membre des adversaires) ->
##     si résultat < 3 le groupe est surpris, si résultat > 17 les monstres sont surpris ». ⭐ C'est aussi ce que
##     dit la fiche de la compétence Perception, écrite bien avant : « Evite la surprise lors des combats en
##     extérieur ».
##
## ⚠️ Le défaut `true` est le comportement d'avant : un appelant qui ne dit rien garde la règle du donjon.
## L'écran de combat, lui, DIT toujours où il se bat (voir GameState.le_combat_se_deroule_en_donjon).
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
## C'est le jet qui vivait dans combat.gd ; il est ici, avec les règles, et l'écran ne calcule
## plus rien.
func fuite_reussie(camp_groupe: Array[FicheEntite], camp_ennemis: Array[FicheEntite]) -> bool:
	var ecart := (
		moyenne_de_caracteristique(camp_groupe, "dexterite")
		- moyenne_de_caracteristique(camp_ennemis, "dexterite")
	)
	return DiceUtils.random_int(1, 20) + ecart >= SEUIL_FUITE


## Bonus total pour toucher : bonus d'attaque (fiche + équipement + états) et
## caractéristique déclarée par l'arme (Force, Dextérité, ou aucune).
## ⭐ `main_secondaire` : le jet de l'attaque de la GAUCHE, qui suit la caractéristique de son arme
## (voir FicheEntite.get_caracteristique_arme).
func bonus_attaque(attaquant: FicheEntite, main_secondaire: bool = false) -> int:
	if attaquant == null:
		return 0
	return attaquant.get_bonus_attaque_arme(main_secondaire)


## ⭐⭐⭐⭐ LE BONUS DE TOUCHE COMPLET — CIBLE COMPRISE (22 déc. 2026, demande de l'auteur : « je cible un humain […]
## alors je bénéficie de +1 pour toucher »).
##
## ⚠️⚠️ CE QUI LA SÉPARE DE `bonus_attaque` : celle-là ne connaît que l'attaquant (son arme, ses objets, ses états),
## tandis qu'un bonus de PEUPLE dépend de la personne VISÉE — il lui faut donc les deux. C'est la seule raison de son
## existence, et c'est aussi pourquoi elle vit ici plutôt que dans la fiche, qui ne saura jamais qui elle va frapper.
##
## ⭐⭐⭐ ET C'EST LA PORTE DE L'APERÇU AUSSI (`ChancesDeToucher._pour_le_d20` l'appelle) : la promesse du projet est
## qu'une info-bulle annonce exactement ce que le dé juge, donc l'aperçu et le combat doivent passer par les mêmes
## fonctions — pas par deux calculs qui se ressemblent.
##
## ⚠️ `capacite` EST TRANSMISE, ET CE N'EST PAS UN DÉTAIL (22 déc. 2026) : `_bonus_de_touche` sait qu'un sort à jet
## d'attaque suit SA caractéristique et ses propres bonus (`is_spell_attack`) là où `bonus_attaque` ne connaît que
## l'arme. L'aperçu d'un sort annonçait donc, avant ce jour, un chiffre que le dé ne suivait pas.
func bonus_de_touche_contre(attaquant: FicheEntite, defenseur: FicheEntite,
		main_secondaire: bool = false, capacite: FicheCapacite = null) -> int:
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)
	var conditionnel := BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE)
	# ⭐⭐ UN SORT À JET D'ATTAQUE A SON PROPRE BONUS (22 déc. 2026) : « attaque des sorts » s'ajoute, comme
	# `FicheCapacite.get_attaque_de_sort` additionne déjà la table de la classe et la caractéristique. L'aperçu d'un
	# sort doit donc l'annoncer, sans quoi il annoncerait un chiffre que le dé ne suivrait pas.
	if capacite != null and capacite.is_spell_attack:
		conditionnel += BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE_SORT)
	return _bonus_de_touche(attaquant, main_secondaire, capacite) + conditionnel


## ⭐ QUEL BONUS POUR CE JET — l'arme de l'attaquant, ou le SORT qu'il lance. C'est le seul endroit
## qui tranche, et c'est la capacité qui le dit (voir FicheCapacite.is_spell_attack) : un sort à jet
## d'attaque se calcule comme une arme, mais avec SA caractéristique et ses propres bonus — jamais
## avec l'épée qu'on tient dans l'autre main.
##
## Une capacité ordinaire (`is_spell_attack` faux et pas de caractéristique déclarée) et un coup d'arme
## passent donc par le même chemin, exactement comme avant : rien ne change pour ce qui existait déjà.
##
## ⭐⭐⭐⭐ UNE CAPACITÉ QUI DÉCLARE SA CARACTÉRISTIQUE TIRE SON ATTAQUE D'ELLE (5 janv. 2027, décision de
## l'auteur) — que ce soit un sort à jet d'attaque (le « trait de feu » d'un mage) ou l'ATTAQUE DE BASE d'un
## monstre : le Cimeterre d'un gobelin se joue à la Dextérité, le Contact paralysant d'une liche à
## l'Intelligence. Sans cette lecture, ces attaques retombaient sur la Force, faute d'arme équipée sur une
## fiche de monstre (mesuré : 100 fiches de `d20_edited` attendent la Dextérité, et leurs attaques ne l'ont
## jamais eue). `FicheCapacite.stat_attaque` le dit une fois pour toutes, et `get_attaque_de_sort` le lit.
func _bonus_de_touche(attaquant: FicheEntite, main_secondaire: bool, capacite: FicheCapacite = null) -> int:
	if capacite != null \
			and (capacite.is_spell_attack or capacite.stat_attaque != GameConstants.Abilities.NONE):
		return capacite.get_attaque_de_sort(attaquant)
	return bonus_attaque(attaquant, main_secondaire)


## ⭐⭐⭐ LE d20 N'A QU'UNE RAISON DE LANCER UN DÉ POUR UNE CAPACITÉ (14 déc. 2026) : le sort qui DEMANDE un jet
## d'attaque (voir FicheCapacite.is_spell_attack) — un « trait de feu » qui vise la classe d'armure comme une
## arme, mais avec sa propre caractéristique et ses propres bonus (voir _bonus_de_touche).
##
## Aucun pouvoir du d20 ne tire sa valeur du classeur : ce que la capacité fait, elle le dit par ses EFFETS, et
## ils suivent tous le chemin commun. C'est pourquoi il n'y a ici que deux réponses possibles.
##
## ⚠️ ELLE NE LANCE AUCUN DÉ : c'est l'appelant qui le fait, quand la réponse le demande.
func genre_de_pouvoir(
		_lanceur: FicheEntite, capacite: FicheCapacite, _cible: FicheEntite,
		un_coup_est_deja_resolu: bool = false
	) -> GameConstants.GenreDePouvoir:
	if un_coup_est_deja_resolu or capacite == null:
		return GameConstants.GenreDePouvoir.AUCUN
	if capacite.is_spell_attack:
		return GameConstants.GenreDePouvoir.JET_DE_TOUCHE
	return GameConstants.GenreDePouvoir.AUCUN


func valeur_defense(defenseur: FicheEntite) -> int:
	if defenseur == null:
		return 0
	return defenseur.get_stat_totale("classe_armure")


## ⭐⭐⭐⭐ LA DÉFENSE DE CETTE CIBLE DEVANT CET ATTAQUANT (22 déc. 2026) — la même table de peuples, LUE DE L'AUTRE
## CÔTÉ : l'auteur l'a relevé lui-même (« cela permet à l'inverse d'avoir une armure qui protège mieux contre un type »),
## et c'est ce que dit la clé `defense` d'une ligne. Sans elle, une seule table ne saurait parler que des attaquants.
##
## ⚠️ ELLE EXISTE POUR QUE L'APERÇU NE MENTE PAS : `ChancesDeToucher` a besoin d'une défense qui tienne compte de
## l'attaquant en face, et `valeur_defense` seule ne peut pas la donner (elle ne le voit pas).
##
## ⚠️ ELLE NE LIT QUE LES ENTRÉES CONDITIONNELLES : les autres traits de la personne (équipement, états, classe) sont
## déjà rassemblés par `get_stat_totale`, dans `valeur_defense` — celle-ci ne fait que s'y ajouter.
func valeur_defense_contre(defenseur: FicheEntite, attaquant: FicheEntite,
		capacite: FicheCapacite = null, main_secondaire: bool = false) -> int:
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)
	return valeur_defense(defenseur) + BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.AC)


## LA CIBLE D'EFFET D'UNE SAUVEGARDE, par son nom de fiche (voir DEFENSES_DE_SAUVEGARDE) : c'est ce qui permet à une
## entrée conditionnelle de dire « +2 en réflexe contre les lances » ou « +2 à toutes mes sauvegardes ». Une sauvegarde
## inconnue retombe sur la vigueur, comme partout ailleurs.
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
	# ⭐ LE BONUS CONDITIONNEL A BESOIN DE SAVOIR CONTRE QUOI ON SAUVEGARDE (18 déc. 2026) : un appelant qui a
	# l'effet sous la main le passe. ⚠️ Les deux derniers arguments sont FACULTATIFS, donc la forme d'origine —
	# un simple nom de sauvegarde, sans effet — joue exactement comme avant, sans le moindre dé en plus.
	var valeur := defenseur.get_stat_totale(sauvegarde)
	if effet != null:
		valeur += int(bonus_de_sauvegarde_contre(defenseur, effet, source, source_entite).get("valeur", 0))
	return jet + valeur >= difficulte


## Résistance aux sorts (d20 SEULEMENT) : l'attaquant oppose son niveau et sa pénétration de sorts
## à la RM du défenseur. Rend true quand la cible RÉSISTE.
## Un total STRICTEMENT inférieur à celui de la défense n'a aucun effet — l'égalité passe.
## La pénétration de sorts de l'attaquant est fournie par l'appelant (aucun champ n'existe
## encore pour elle : on ne l'invente pas ici).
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
## chacun pour soi (`EffetCapacite.sauvegarde`, avec sa propre difficulté), comme dans le VBA :
## une même capacité peut passer ses dégâts pendant que son effet de statut est résisté.
##
## ⚠️ Les dégâts rendus ici sont ceux de l'ARME (voie ordinaire). Une capacité qui tire ses dégâts
## de ses propres effets les applique à l'étape 4 : ce qui fait foi dans ce résultat, c'est
## l'ISSUE, et les valeurs jet/attaque/défense pour le journal.
func resoudre_touche_de_capacite(attaquant: FicheEntite, defenseur: FicheEntite, capacite: FicheCapacite) -> ResultatAttaque:
	if capacite == null:
		return resoudre_attaque(attaquant, defenseur)
	if not capacite.no_attack:
		# Une cible morte : la voie ordinaire la refuse (un coup sur un cadavre n'a pas de sens),
		# sauf si la capacité DÉCLARE qu'elle vise les morts — et alors elle ne lance même pas le
		# dé : elle le touche. C'est le `cible_les_morts` de la fiche, le P_DEAD du classeur.
		# ⭐⭐ ET LA CIBLE DOIT S'Y PRÊTER (7 janv. 2027) : `cible_les_morts` ne fait pas viser « n'importe quel »
		# mort — « Cendres » n'est atteignable que par un pouvoir qui les lève (voir FicheEntite.est_atteignable_par).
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


## Le nom de sauvegarde que ce système attend, à partir de l'énum de l'effet. Un type inconnu
## (AUCUNE) retombe sur la vigueur : c'est l'appelant qui décide de ne pas lancer de jet.
const NOMS_DE_SAUVEGARDE: Dictionary = {
	GameConstants.TypeSauvegarde.VIGUEUR: "vigueur",
	GameConstants.TypeSauvegarde.REFLEXE: "reflexe",
	GameConstants.TypeSauvegarde.VOLONTE: "volonte",
}


## La sauvegarde d'un effet, version d20 : le jet de la cible contre la difficulté de l'effet.
## ⭐⭐⭐ LA SAUVEGARDE D'UN EFFET, MESURÉE ET NON PLUS SEULEMENT JUGÉE (16 déc. 2026, demande de l'auteur :
## « j'aimerais avoir le détail des jets de sauvegarde également en d20 »). Elle lance le d20 UNE fois, ici,
## et rend tout ce qu'elle a lu — le journal recopie, il ne relance jamais (voir
## `JournalDeCombat.detail_de_la_sauvegarde`).
##
## ⚠️⚠️ LES MÊMES LECTURES, DANS LE MÊME ORDRE QUE `jet_de_sauvegarde_contre` : le nom de la sauvegarde
## d'abord (replié sur « vigueur » s'il est inconnu — c'est ce que fait la voie ordinaire), puis le dé, puis
## le total de la fiche. Un effet qui ne demande AUCUNE sauvegarde, ou une cible absente, ne tire donc
## TOUJOURS RIEN : l'ordre des dés du jeu ne bouge pas d'un iota.
func details_jet_de_sauvegarde(cible: FicheEntite, effet: EffetCapacite, difficulte: int,
		source: FicheCapacite = null, source_entite: FicheEntite = null) -> Dictionary:
	var details := {
		"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
		"dd": difficulte, "stat": "", "reussi": false,
		# ⭐⭐⭐ LE BONUS CONDITIONNEL (18 déc. 2026) : la part de `valeur` qui vient d'un effet visant
		# `SAUVEGARDES_CONTRE_TYPES`, et les types de l'effet SUBI qui l'ont déclenché. Le journal s'en sert
		# pour l'écrire, et un test peut le lire sans rien deviner.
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
	# ⚠️ LE DÉ EST TIRÉ AVANT LE BONUS, et c'est l'ordre d'origine : le bonus ne consomme rien pour une formule
	# sans dé (« 2 »), et il ne se calcule que si un effet correspond — un combat sans ces bonus tire donc
	# exactement ses dés comme avant.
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
	# ⭐ UNE SEULE PORTE, UN SEUL DÉ : la forme courte ne fait que LIRE ce que la longue a mesuré.
	return bool(details_jet_de_sauvegarde(cible, effet, difficulte, source, source_entite).get("reussi", false))


## ⭐⭐⭐ LE BONUS CONDITIONNEL D'UNE SAUVEGARDE (18 déc. 2026 — demande de l'auteur : « un système de bonus
## spécifique aux jets de sauvegarde, quels qu'ils soient, contre certains types »).
##
## LA RÈGLE : on additionne, sur la CIBLE, les effets qui visent `SAUVEGARDES_CONTRE_TYPES` et dont la liste de types
## VISÉS recoupe celle de l'effet SUBI (voir `ReglesCombat.types_de_l_effet`). Leur formule EST leur valeur —
## « 2 » pour +2, « -2 » pour un malus : c'est la convention du projet, un effet n'écrit jamais son signe
## autrement.
##
## ⚠️⚠️ CE SONT LES `types_vises` DE L'EFFET QUI PARLENT, JAMAIS SES `types` (25 déc. 2026 — l'auteur : « il faut bien
## séparer ce sont les mêmes listes utilisées mais pas pour la même chose! ») : `types` dit ce que l'effet EST, et c'est
## l'autre champ qui dit CONTRE QUOI il protège. Un effet de feu qui ne vise rien ne donne donc aucun bonus, même s'il
## porte le mot « feu » — c'est exactement le piège que la séparation ferme.
##
## ⚠️⚠️ UNE LISTE VIDE VAUT « TOUS LES TYPES » : c'est l'ancien `ALL_SAVES` écrit avec la cible conditionnelle,
## et il n'y a donc qu'une seule façon d'écrire un bonus à toutes les sauvegardes.
##
## ⚠️ À QUOI ELLE NE SERT PAS : rien ne déduit « objet ». Les bonus d'un objet vivent dans ses effets, et c'est
## là que le mot s'écrit si l'auteur le veut (« +2 contre les objets »). « spell », lui, est déduit de la
## catégorie de la capacité source.
##
## ⚠️ AUCUN DÉ N'EST CONSOMMÉ QUAND RIEN NE CORRESPOND : la formule n'est évaluée que pour un effet qui recoupe,
## et une formule sans dé (« 2 ») n'en tire aucun — l'ordre des tirages d'un combat ne bouge donc pas.
##
## Rend `{ "valeur": int, "types": Array[String] }`, les types rendus étant ceux de l'EFFET SUBI qui ont
## déclenché le bonus : c'est ce que le journal écrit, et ce qu'un test peut lire.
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
	# ⭐⭐⭐ LES OBJETS ÉQUIPÉS ET LA CLASSE PARLENT AUSSI (21 déc. 2026) : leurs bonus vivent dans LEURS fiches,
	# pas dans un état porté — c'est `FicheEntite.get_bonus_de_sauvegarde_contre` qui les connaît, et il juge
	# avec la même comparaison de types. ⚠️ Toujours aucun dé : ce sont des entiers de fiche.
	var de_la_fiche: int = cible.get_bonus_de_sauvegarde_contre(subis)
	if de_la_fiche != 0:
		total += de_la_fiche
		for mot in subis:
			if not declencheurs.has(mot):
				declencheurs.append(mot)
	# ⭐⭐⭐⭐⭐ LE SECOND AXE DU « CONTRE » : LE TYPE DE LA CRÉATURE QUI AGIT (13 janv. 2027). Le porteur d'un objet
	# `bonus_sauvegarde_contre_type` reçoit son montant contre toute attaque ou tout effet venant d'une entité de ce
	# type — la source est connue quand l'appelant la transmet (ApplicationEffets passe son lanceur).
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


## ⭐⭐⭐⭐ LE BONUS D'UN DICTIONNAIRE « type : montant », POUR CES TYPES SUBIS (25 déc. 2026 — c'est la forme qu'ont
## prise `DefinitionClasse.bonus_sauvegarde_contre`, celle de la RACE et celle d'un OBJET).
##
## ⚠️⚠️ C'EST LA MÊME COMPARAISON QUE `les_types_se_recoupent`, ET ELLE EST APPLIQUÉE CLÉ PAR CLÉ : chaque type du
## dictionnaire porte SON montant, ce qui permet un bonus sur l'un et un malus sur l'autre — c'est la raison du
## changement de forme.
##
## ⚠️ LA CLÉ `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) VAUT « tous les types » : c'est l'héritière de l'ancienne
## liste VIDE, et elle est traitée en passant une liste vide à la comparaison — la règle du vide reste donc écrite UNE
## fois, juste en dessous.
##
## ⚠️ AUCUN DÉ : ce sont des entiers de fiche (voir `FicheEntite.get_bonus_de_sauvegarde_contre`).
static func le_bonus_contre_types(bonus: Dictionary, types_subis: Array[String]) -> int:
	var total := 0
	for cle in bonus.keys():
		var liste: Array[String] = []
		if str(cle) != GameConstants.MOT_DE_TOUS_LES_TYPES:
			liste.append(str(cle))
		if les_types_se_recoupent(liste, types_subis):
			total += int(bonus[cle])
	return total


## ⭐⭐⭐ CE BONUS-LÀ PORTE-T-IL SUR CES TYPES ? (21 déc. 2026) — la règle de comparaison des types, exposée
## parce que les FICHES s'en servent aussi : un objet équipé et une classe donnent leur bonus conditionnel sans
## passer par un effet (`FicheEntite.get_bonus_de_sauvegarde_contre`). Qui juge les types juge tout le monde.
##
## ⚠️ UNE LISTE DE BONUS VIDE VAUT « TOUS LES TYPES », donc elle recoupe toujours. Et les mots se comparent en
## minuscules, sans espaces autour : « Feu » et « feu » sont le même type.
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


## ⚠️ LA RÈGLE DU CRITIQUE ANNULÉ VIT DANS LE SOCLE (`ReglesCombat.le_critique_est_annule`) : elle est la même
## pour les deux systèmes, et elle se contente de lire la fiche (aucun dé n'est tiré quand la résistance est
## nulle). Le d20 l'appelle au moment du 20 naturel, le d100 quand son multiplicateur est celui du critique.


## ⭐ LA MARGE DE SÉCURITÉ du désamorçage, en POINTS de d20 : cinq. Un échec de cinq points ou moins
## ne déclenche RIEN — c'est l'écart au DD qui se lit, et `get_marge()` le donne (négatif quand le test
## échoue). Voir `ReglesCombat.a_echoue_de_loin`.
const MARGE_DE_SECURITE: int = 5


func a_echoue_de_loin(resultat: ResultatCompetence) -> bool:
	if resultat == null or not resultat.valide:
		return false
	return not resultat.reussi and resultat.get_marge() < -MARGE_DE_SECURITE


func texte_attaque(attaquant: FicheEntite) -> String:
	# ⭐ LE BONUS TOTAL, et pas la seule caractéristique : `get_bonus_attaque_arme()` réunit le bonus
	# de la fiche, la maîtrise de classe, l'arme magique et les états, PLUS la caractéristique de
	# l'arme. C'est ce total que le dé rejoint pour atteindre la CA — écrire « FOR +3 » seul faisait
	# croire que la maîtrise et l'arme ne comptaient pas. La mention « (2 mains) » reste : c'est elle
	# qui explique des dégâts plus hauts.
	if attaquant == null:
		return ""

	var texte := GameConstants.formater_modificateur(bonus_attaque(attaquant))
	var arme := attaquant.get_arme_equipee()
	if arme != null and arme.est_versatile() and attaquant.est_tenue_deux_mains():
		texte += " (2 mains)"
	return texte


## ⭐⭐ LES DÉGÂTS DE L'ARME, ÉCRITS COMME ON LES LIT : « 1d8 +3 ». Demande de l'auteur (10 déc. 2026) : « une
## ligne indiquant les dégâts de l'arme actuellement équipée sous forme dé + bonus/malus total (et une seconde
## ligne en dessous si on tient une arme en main gauche aussi) ».
##
## ⚠️ LE CALCUL N'EST PAS ICI : il vient de la fiche (`FicheEntite.get_degats_arme`), donc de la règle-là même
## que le combat joue (voir `attaquer_avec_arme`) — ici on ne fait que l'écrire. C'est pourquoi cette fonction
## vit avec les règles, comme `texte_attaque` juste au-dessus.
##
## ⚠️ Le bonus s'écrit AVEC SON SIGNE (« +3 », « −1 », « +0 »), exactement comme l'attaque : une fiche ne doit
## pas montrer l'un signé et l'autre nu, et « +0 » dit quelque chose (aucun bonus) là où une absence laisse un
## doute. Vide quand il n'y a rien à annoncer (main secondaire sans arme).
func texte_degats_arme(attaquant: FicheEntite, main_secondaire: bool = false) -> String:
	if attaquant == null:
		return ""
	var degats: Dictionary = attaquant.get_degats_arme(main_secondaire)
	var formule := str(degats.get("formule", "")).strip_edges()
	if formule.is_empty():
		return ""
	return "%s %s" % [formule, GameConstants.formater_modificateur(int(degats.get("bonus", 0)))]


## Le jet d'attaque ordinaire : contre la classe d'armure. Une simple délégation, pour que les
## appels existants ne changent pas et qu'il n'y ait qu'UNE seule logique d'attaque.
func resoudre_attaque(attaquant: FicheEntite, defenseur: FicheEntite, main_secondaire: bool = false) -> ResultatAttaque:
	return resoudre_attaque_contre(attaquant, defenseur, "classe_armure", main_secondaire)


## Méthode 1 de résolution d20 : le jet d'attaque contre la défense CHOISIE — la classe d'armure
## par défaut, ou l'une des trois défenses de sauvegarde (vigueur, réflexe, volonté), à la manière
## de D&D 4e. Tout le reste (1 naturel, 20 naturel, dégâts, mitigation) est identique.
##
## ⭐ `capacite` : la CAPACITÉ qui frappe, quand c'est elle et non une arme — c'est elle qui sait si
## son attaque est magique (FicheCapacite.is_spell_attack) et quelle caractéristique la porte. Sans
## elle, c'est l'attaque ordinaire de l'attaquant (son arme). Le reste du pipeline est le même : un
## sort qui touche passe par le même dé, le même 1 naturel, la même dissimulation.
func resoudre_attaque_contre(attaquant: FicheEntite, defenseur: FicheEntite, nom_defense: String = "classe_armure", main_secondaire: bool = false, capacite: FicheCapacite = null) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	if attaquant == null or defenseur == null or not defenseur.est_vivant():
		resultat.valide = false
		return resultat

	# ⭐ LA DISSIMULATION, AVANT LE DÉ : une cible cachée fait rater l'attaque sans qu'aucun jet de
	# touche ait lieu (voir ReglesCombat.dissimule). C'est ICI et pas ailleurs parce que TOUTE
	# attaque d20 qui a un jet de touche passe par cette fonction — l'attaque ordinaire comme une
	# capacité qui vise une défense — tandis qu'une capacité `no_attack` n'y vient jamais.
	if dissimule(defenseur):
		resultat.dissimule = true
		resultat.issue = ResultatAttaque.Issue.RATE
		return resultat

	# ⭐⭐⭐⭐ CE QUE LA CIBLE DÉCLENCHE — UNE FOIS, POUR TOUT LE COUP (22 déc. 2026) : les trois étapes qui suivent
	# l'attaque, la défense et les dégâts lisent ce même paquet, et AUCUNE autre ligne de ce fichier ne redemande la
	# race, la classe ou l'arme de quiconque. C'est la réponse à la crainte de l'auteur — « ça veut dire qu'à chaque
	# fois il faut checker classe/race de la cible… est-ce trop lourd ? » : non, une fois par coup, et une fois PAR
	# CIBLE quand un pouvoir en touche plusieurs (voir BonusConditionnels.du_coup).
	# ⚠️ AUCUN DÉ N'EST TIRÉ ICI (les formules sont lues à leur moyenne) : le jet qui suit est donc celui d'avant,
	# dans le même ordre, et `Tests/test_bonus_conditionnels.gd` le prouve à graine égale.
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, capacite, main_secondaire)

	# ⭐⭐⭐ L'AVANTAGE DU COUP, EN UN SEUL TOTAL (17 déc. 2026) : la CACHETTE (voir Discretion), ce que
	# L'ATTAQUANT porte (`Statut.avantage_attaque` — un aveugle frappe avec désavantage) et ce que la CIBLE
	# offre à qui la vise (`Statut.avantage_adversaire` — une créature paralysée ou étourdie « offre l'avantage
	# à ses attaquants », comme le disent les commentaires de GameConstants.States).
	# ⚠️ `DiceUtils.random_roll` reçoit ce total RAMENÉ À ±1 et lance d'autant de dés qu'il en faut : 1 = deux
	# dés en gardant le meilleur, -1 = deux dés en gardant le pire, 0 = un seul dé, le jet simple d'avant.
	# L'ATTAQUANT porte (`Statut.avantage_attaque` — un aveugle frappe avec désavantage) et ce que la CIBLE
	# offre à qui la vise (`Statut.avantage_adversaire` — une créature paralysée ou étourdie « offre l'avantage
	# à ses attaquants », comme le disent les commentaires de GameConstants.States).
	# ⚠️ `DiceUtils.random_roll` reçoit ce total RAMENÉ À ±1 et lance d'autant de dés qu'il en faut : 1 = deux
	# dés en gardant le meilleur, -1 = deux dés en gardant le pire, 0 = un seul dé, le jet simple d'avant.
	var avantage := Discretion.avantage_total(attaquant, defenseur)
	resultat.jet = (
		DiceUtils.random_roll(1, DE_TOUCHE, 0, avantage) if avantage != 0
		else DiceUtils.random_int(1, DE_TOUCHE)
	)
	# ⚠️ LES DEUX LECTURES DU PEUPLE VISÉ SONT ICI, ET NULLE PART AILLEURS : `toucher` du côté de qui frappe,
	# `defense` du côté de qui encaisse. La même ligne de table peut donc dire les deux, et l'auteur décide.
	resultat.attaque = resultat.jet + _bonus_de_touche(attaquant, main_secondaire, capacite) \
		+ BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE)
	if capacite != null and capacite.is_spell_attack:
		resultat.attaque += BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.ATTAQUE_SORT)
	# ⭐⭐⭐ LA DÉFENSE AUSSI A SA CIBLE (22 déc. 2026, demande de l'auteur : « le minimum que ces bonus conditionnels
	# doivent pouvoir affecter est l'ensemble des défenses (CA, jets de sauvegardes) ») : la CA prend la sienne, et une
	# défense de SAUVEGARDE prend la sienne (« vigueur », « réflexe », « volonté »), plus « toutes les sauvegardes ».
	# ⚠️ LES DEUX NE SE MÉLANGENT PAS : un bonus de CA ne protège pas d'un sort qui demande une sauvegarde, et c'est
	# exactement ce que disent les deux branches.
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
		# ⭐ UN SORT À JET D'ATTAQUE N'EMPRUNTE QUE L'ISSUE. Ses dégâts viennent de ses EFFETS (la
		# quatrième étape du combat), jamais de l'arme de celui qui le lance : publier ici les
		# dégâts de l'épée qu'il tient ferait annoncer un coup qui n'a pas eu lieu, et deux fois.
		# Ce résultat dit seulement « il touche » — un 20 naturel reste un critique, mais il ne
		# double rien ici.
		if capacite != null and capacite.is_spell_attack:
			resultat.issue = (
				ResultatAttaque.Issue.CRITIQUE if resultat.jet == DE_TOUCHE and not le_critique_est_annule(defenseur)
				else ResultatAttaque.Issue.TOUCHE
			)
			return resultat

		var info_arme: Dictionary = attaquant.attaquer_avec_arme(main_secondaire)
		# ⭐⭐⭐ LA TROISIÈME LECTURE DU PEUPLE VISÉ, ET ELLE ARRIVE AU BON MOMENT (22 déc. 2026) : le bonus de dégâts
		# s'ajoute AVANT `resoudre_defenses`, donc la résistance de la cible s'applique toujours par-dessus, et il
		# est emporté par le ×1,5 du critique — exactement le chemin du `bonus_degats` d'un objet, qui vit au même
		# endroit (voir FicheItem.bonus_degats). Un « +2 contre les humains » vaut donc +3 sur un critique, comme
		# n'importe quel bonus de dégâts, et il n'y a pas deux règles à retenir.
		var degats_bruts: int = info_arme.degats + BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.DEGATS)
		if resultat.jet == DE_TOUCHE and not le_critique_est_annule(defenseur):
			resultat.issue = ResultatAttaque.Issue.CRITIQUE
			degats_bruts = floori(degats_bruts * GameConstants.BASE_CRIT_MULTIPLIER)
		else:
			resultat.issue = ResultatAttaque.Issue.TOUCHE

		# ⭐⭐⭐⭐⭐ LA CATÉGORIE DE L'ARME DESCEND AVEC LE COUP (7 janv. 2027) : un coup d'arme n'a pas de capacité, donc
		# c'est l'ARME qui se prononce, et elle traverse une protection d'un type de dégâts inférieur au sien (voir
		# GameConstants.rarete_perce). `info_arme.rarete` vient d'`attaquer_avec_arme`, la même porte que son type.
		# ⭐⭐⭐⭐⭐ ET SA MATIÈRE AVEC (10 janv. 2027) : une lame d'argent perce une protection que la catégorie seule ne
		# perce pas — `info_arme.matiere` vient d'`attaquer_avec_arme`, la même porte que sa rareté.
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
## ⚠️⚠️ DEUX REPLIS, ET ILS NE VEULENT PAS DIRE LA MÊME CHOSE :
##   • un NOM DE COMPÉTENCE inconnu ne rend pas NONE : le catalogue répond alors sa valeur par défaut
##     (`get_stat_caracteristique_competence` → « sagesse »), donc la Sagesse — la compétence d'attention ;
##   • un MOT DU CATALOGUE que ce `match` ne connaît pas rend **NONE**, et ça, c'est un vrai défaut : la
##     compétence n'a plus aucune caractéristique du tout. C'est arrivé avec « chance » (corrigé le
##     10 déc. 2026 : une compétence du catalogue la déclare, et elle rendait NONE).
## ⭐ Toute valeur ajoutée à la colonne `caracteristique` du catalogue doit donc avoir son cas ICI —
## `test_competences_utilisations` balaie le catalogue entier et le vérifie.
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
## contre la difficulté cible. On réussit en l'ATTEIGNANT (≥), comme un jet de touche contre
## une classe d'armure — et un 20 naturel n'accorde rien de spécial ici : c'est un test, pas
## une attaque.
##
## Le CHECK PASSIF ne lance pas de dé : le score vaut 10 + modificateur + bonus, ce qui rend
## l'indice stable (on ne « sent » pas quelque chose une fois sur deux).
func resoudre_competence(entite: FicheEntite, competence: String, difficulte: int, passif: bool = false) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.competence = competence
	resultat.difficulte = difficulte
	resultat.actif = not passif
	if entite == null:
		resultat.valide = false
		return resultat

	# ⚠️ On demande la STATISTIQUE au catalogue (et non un `Abilities`) : c'est ce qui permet à
	# « Personnalité » de se jouer sur « chance », le CHA des livres, qui n'a pas d'entrée dans
	# l'énuméré.
	var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
	resultat.modificateur = entite.get_modificateur(nom_stat)
	resultat.bonus = entite.get_bonus_competence(competence)
	resultat.jet = 0 if passif else DiceUtils.random_int(1, DE_TOUCHE)
	resultat.total = (PRISE_PASSIVE if passif else resultat.jet) + resultat.modificateur + resultat.bonus
	resultat.reussi = resultat.total >= difficulte
	resultat.detail = _detail_competence(resultat, nom_stat)
	return resultat


## ⭐⭐ UNE CARACTÉRISTIQUE PURE CONTRE UNE DIFFICULTÉ : 1d20 + SON SEUL modificateur, et rien d'autre.
##
## ⚠️ RIEN D'AUTRE, ET C'EST TOUTE LA DIFFÉRENCE AVEC `resoudre_competence` JUSTE AU-DESSUS : pas de bonus de
## compétence, et pas de caractéristique choisie par le catalogue. Desceller une tombe est une affaire de
## FORCE — celui qui la force n'a pas besoin d'être doué, il doit être fort. Demande de l'auteur (10 déc. 2026) :
## « ajouter un champ caractéristique un champ compétence et un champ difficulté. Répondre oui à la question
## testera la capacité ou la compétence réglée » (voir FicheSite, et PointInteret.tester qui s'en sert).
##
## On réussit en ATTEIGNANT la difficulté (≥), comme un test de compétence et comme un jet de touche.
## ⚠️ `GameConstants.Abilities.NONE` n'a pas de statistique : le résultat est INVALIDE et rien n'est joué —
## c'est ce que rend un lieu qui ne règle aucune épreuve (voir FicheSite.a_un_test).
##
## ⚠️ `ResultatCompetence.competence` porte ici le NOM DE LA STATISTIQUE (« force »), puisque c'est elle qui a
## été jouée : la fiche et les écrans y lisent ce qu'ils affichent, exactement comme pour une compétence.
func resoudre_caracteristique(entite: FicheEntite, caracteristique: GameConstants.Abilities, difficulte: int) -> ResultatCompetence:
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
	resultat.detail = "%s = %d contre %d" % [" ".join(morceaux), resultat.total, difficulte]
	return resultat


## « d20 14 + SAG +1 +2 = 17 contre 15 », ou « 10 + SAG +1 = 11 contre 15 » pour un passif.
## Les libellés sont ceux de ce système : la présentation ne fait que l'afficher.
func _detail_competence(resultat: ResultatCompetence, nom_stat: String) -> String:
	var de := "%d (passif)" % PRISE_PASSIVE if not resultat.actif else "d20 %d" % resultat.jet
	var morceaux := PackedStringArray([de])
	var abrege := GameConstants.get_abrege_stat(nom_stat)
	# La caractéristique ne s'affiche que si elle apporte quelque chose : un « SAG +0 » dans
	# la ligne n'apprend rien au joueur.
	if not nom_stat.is_empty() and not abrege.is_empty() and resultat.modificateur != 0:
		morceaux.append("%s %s" % [abrege, GameConstants.formater_modificateur(resultat.modificateur)])
	if resultat.bonus != 0:
		morceaux.append(GameConstants.formater_modificateur(resultat.bonus))
	return "%s = %d contre %d" % [" ".join(morceaux), resultat.total, resultat.difficulte]
