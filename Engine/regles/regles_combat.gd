class_name ReglesCombat
extends RefCounted

## INTERFACE de résolution d'un combat : le moteur (boucle de tours, IA, écran) demande
## « que se passe-t-il ? » et applique la réponse. Deux implémentations :
##   - ReglesD20  : 1d20 + bonus contre la classe d'armure (D&D / Wizardry) ;
##   - ReglesD100 : la touche se juge sur un SEUIL porté par la capacité, contre la Défense de la
##     cible ; les dégâts passent par des facteurs multiplicatifs (res://Docs/VBA).
##
## CONTRAT : aucune méthode ne modifie rien ; c'est l'appelant qui applique les dégâts.
## `pour_systeme` (plus bas) choisit l'implémentation selon le système de la partie.


## Le bonus contre les peuples ne vit pas ici : la donnée est sur les FICHES (`EffetConditionnel`, porté
## par les objets et les capacités) et `BonusConditionnels.du_coup` la lit au moment du coup.


## Nom lisible du système, pour un journal détaillé ou un écran de règles.
func nom_du_systeme() -> String:
	return Traduction.texte("REGLE_COMBAT_NOM_DU_SYSTEME_TEXT")


## Bonus d'attaque apporté par l'attaquant, hors dé : caractéristique, équipement, états.
func bonus_attaque(_attaquant: FicheEntite) -> int:
	return 0


## Valeur de défense visée par une attaque (la classe d'armure en d20).
func valeur_defense(_defenseur: FicheEntite) -> int:
	return 0


## Ce qui attaque, écrit pour le journal — et c'est le SYSTÈME qui le dit : le d20 ajoute un dé au
## BONUS TOTAL et écrit ce bonus (« +8 » : caractéristique, maîtrise, arme magique et états réunis) ;
## le d100 ne connaît aucun bonus et écrit la VALEUR d'attaque comparée à la Défense.
##
## Vide = le système n'a rien à dire : l'appelant montre la valeur brute du résultat.
## `capacite` (facultative) est le pouvoir qui frappe, quand c'est lui : un sort à jet d'attaque n'a pas le
## même bonus qu'une arme (voir ReglesD20.texte_attaque).
func texte_attaque(_attaquant: FicheEntite, _capacite: FicheCapacite = null) -> String:
	return ""


## Ce que ce pouvoir demande à faire pour cette cible — et c'est le SYSTÈME qui le dit : le d100 a des
## pouvoirs du classeur (deux jets, une valeur qui peut devenir un soin ou un maléfice), le d20 a des sorts
## à jet de touche. Règle partagée par l'écran de combat et le plateau tactique.
##
## NE LANCE AUCUN DÉ : elle lit la fiche, la cible et l'état du combat ; l'ORDRE des jets appartient à
## l'appelant. `un_coup_est_deja_resolu` : un coup déjà tombé pour ce pouvoir sur cette cible, on ne
## relance pas d'attaque (ni COUP_HOSTILE ni JET_DE_TOUCHE). L'interface répond AUCUN.
func genre_de_pouvoir(
		_lanceur: FicheEntite, _capacite: FicheCapacite, _cible: FicheEntite,
		_un_coup_est_deja_resolu: bool = false
	) -> GameConstants.GenreDePouvoir:
	return GameConstants.GenreDePouvoir.AUCUN


## L'INITIATIVE d'un combattant : ce qui décide de l'ordre du tour, à chaque round.
##   • d20  : `1d20 + le modificateur de Dextérité + le total « initiative » de la fiche` — ce qui donne
##     son sens à `EffectTarget.INITIATIVE` (un don, un objet, un état) ;
##   • d100 : `Agilité + RandomInt(1, Agilité maximale / 2)`, la formule du VBA — un don qui veut peser
##     sur l'ordre du tour vise donc l'AGILITÉ.
## `agilite_maximale` est la plus haute Agilité EN PRÉSENCE, tous camps confondus (le d100 en tire sa
## marge, le d20 l'ignore), calculée une fois pour tout le combat. Aucun effet de bord.
func jet_initiative(_cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	return 0


## Ce système tire-t-il une initiative ? (le mode stratégique joue par CAMP : toutes les unités du joueur,
## puis celles d'en face). Un système qui répond NON se fait rendre la liste DANS L'ORDRE REÇU, celui de
## `_tous_les_combattants` : la troupe, ses invoqués, puis les groupes d'en face.
## L'ordre du tour se calcule en un seul endroit (voir ReglesTactiques.ordre_initiative).
func a_une_initiative() -> bool:
	return true


## Le NOMBRE DE COUPS D'UNE ATTAQUE quand le SYSTÈME le décide lui-même (mode stratégique : une formule sur
## la Vitesse des deux camps, voir ReglesStrategiques.nombre_de_coups).
## Rend 0 quand il n'a pas d'avis : l'appelant garde alors la TABLE DE LA CLASSE
## (`FicheEntite.get_nb_attaques`), plus la main secondaire du d20.
func nombre_de_coups(_attaquant: FicheEntite, _defenseur: FicheEntite) -> int:
	return 0


## LE JET DE SURPRISE d'une rencontre : un seul jet, tiré à l'ouverture du combat, qui dit QUI a
## l'avantage — et c'est le MÊME jet qui décide de la FUITE (voir fuite_reussie). Les camps sont passés
## entiers : chaque système y lit ce qu'il veut (le d100 moyenne l'Agilité des vivants).
##   • d20  : 1d100 nu DANS UN DONJON, et `1d20 + Perception − Discrétion` AILLEURS (voir ReglesD20) ;
##   • d100 : 1d100 + (Agilité du groupe − Agilité des ennemis), la base de 50 % du VBA — partout.
##
## `en_donjon` dit où se déroule le combat et c'est l'appelant qui le sait
## (`GameState.le_combat_se_deroule_en_donjon`) : les RÈGLES ne lisent jamais la partie. Le défaut `true`
## garde la règle du donjon. CONTRAT : aucun effet de bord.
func jet_de_surprise(_camp_groupe: Array[FicheEntite], _camp_ennemis: Array[FicheEntite], _en_donjon: bool = true) -> int:
	return 50


## Le GROUPE est-il pris de court ? (les ennemis ouvrent le combat) Aucun effet de bord.
func le_groupe_est_surpris(_jet: int, _en_donjon: bool = true) -> bool:
	return false


## Les ENNEMIS sont-ils pris de court ? (c'est l'équipe qui ouvre le combat) Aucun effet de bord.
func les_ennemis_sont_surpris(_jet: int, _en_donjon: bool = true) -> bool:
	return false


## La FUITE réussit-elle ? Le d20 jette son propre dé sur l'écart de Dextérité, le d100 réutilise son
## jet de surprise tel quel (un camp rapide fuit plus sûrement qu'un camp lourd). Aucun effet de bord.
func fuite_reussie(_camp_groupe: Array[FicheEntite], _camp_ennemis: Array[FicheEntite]) -> bool:
	return false


## Résout une attaque d'attaquant contre defenseur.
## Aucun effet de bord : les dégâts sont RENVOYÉS, jamais appliqués.
func resoudre_attaque(_attaquant: FicheEntite, _defenseur: FicheEntite, _main_secondaire: bool = false) -> ResultatAttaque:
	return ResultatAttaque.new()


## RÉSOUT UN POUVOIR contre une cible : la touche ET les dégâts, quand c'est le SYSTÈME qui les décide.
## Le d100 en a besoin — chaque pouvoir du classeur porte ses propres seuils, son facteur, sa variance et
## son élément (voir ReglesD100.resoudre_capacite).
##
## Le d20 n'en a pas besoin : ses pouvoirs portent leurs dégâts dans leurs EFFETS (voir
## FicheCapacite.get_effets_pour), et l'interface rend une résolution NON VALIDE que l'appelant ignore.
## CONTRAT : aucun effet de bord — les dégâts sont RENVOYÉS, jamais appliqués.
func resoudre_capacite(_attaquant: FicheEntite, _cible: FicheEntite, _capacite: FicheCapacite = null, _defense_active: bool = false) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	resultat.valide = false
	return resultat


## LE JET D'ATTAQUE D'UNE SOURCE SANS ATTAQUANT — un piège à dards, une lame qui jaillit, une dalle
## qui projette quelque chose (voir `FichePiege.jet_attaque`, EN d20 SEULEMENT). La source n'a pas de fiche
## de créature : elle annonce son bonus de toucher (`bonus_attaque`) et la DÉFENSE qu'elle vise
## (`defense_ciblee` — la classe d'armure, ou une défense de sauvegarde). Aucun effet de bord : les dégâts
## d'un piège viennent de ses EFFETS, seule la TOUCHE est jugée ici.
##
## Seul le d20 sait juger cette attaque (voir `ReglesD20.resoudre_attaque_du_piege`) : en d100 un piège qui
## attaque porte une `FichePiege.capacite_d100`, un pouvoir du classeur résolu comme une capacité
## (`ReglesD100.resoudre_capacite`). Le socle rend donc un résultat NON VALIDE, et l'appelant laisse passer
## (`ApplicationEffets`).
func resoudre_attaque_du_piege(_defenseur: FicheEntite, _bonus_attaque: int = 0, _defense_ciblee: String = "classe_armure") -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	resultat.valide = false
	return resultat


## CE QU'UNE CAPACITÉ FAIT — POUR L'IA, et c'est le SYSTÈME qui le dit : les deux systèmes ne
## déclarent pas la même chose au même endroit.
##   • le d20 écrit tout dans les EFFETS de la capacité (`EffetCapacite.type`), ce que lit le défaut
##     ci-dessous ;
##   • le d100 n'écrit AUCUN effet à ses pouvoirs : dégâts, soins et renforts sont dans leurs
##     PARAMÈTRES (`ParametresD100.type_effet` et `cible_effet`), comme le VBA les lit dans ses
##     colonnes « Type » et « Target » (GameScripts.bas:737-778) — c'est ReglesD100 qui le dit.
##
## `est_offensive` = ce qui fait mal à l'ennemi (dégâts, affaiblissements), `est_soin` = ce qui rend
## des points de vie, `est_renfort` = ce qui hausse une statistique. Une capacité peut n'être aucun
## des trois (état infligé, téléportation, mort subite) : l'IA ne les lance pas d'elle-même.
func est_offensive(cap: FicheCapacite) -> bool:
	return contient_un_effet(cap, GameConstants.Effect.DAMAGE) \
		or contient_un_effet(cap, GameConstants.Effect.CURSE)


func est_soin(cap: FicheCapacite) -> bool:
	return contient_un_effet(cap, GameConstants.Effect.HEAL)


## LES FAÇONS DE PROTÉGER DU CLASSEUR : immunité à un type de dégâts, à un état, à une capacité nommée,
## ou aux sorts d'un niveau d'emplacement. Aucune ne touche une statistique ni ne rend des points de vie
## (voir est_renfort).
const PROTECTIONS: Array[int] = [
	GameConstants.Effect.IMMUNITE_TYPE_DEGATS,
	GameConstants.Effect.IMMUNITE_STATUTS,
	GameConstants.Effect.IMMUNITE_CAPACITE,
	GameConstants.Effect.IMMUNITE_SORT_NIVEAU,
	GameConstants.Effect.IMMUNITE_TYPES,
]


## CE QUI COMPTE COMME UN RENFORT, POUR L'IA QUI SE LANCE UN POUVOIR SUR ELLE-MÊME :
##   • UNE HAUSSE DE STATISTIQUE (`Effect.BOOST`) ;
##   • UNE PROTECTION (un type de dégâts, un état, une capacité, un niveau de sort — voir PROTECTIONS) ;
##   • L'ÉTAT QU'UN EFFET POSE, QUAND LE CATALOGUE DIT QU'IL AIDE — « Haste », « Shield », « Mirror
##     Image » : c'est `Statut.positif` qui tranche, jamais un nom écrit ici ;
##   • UNE INVOCATION (`Effect.INVOCATION`), qui fait venir quelqu'un POUR SOI.
##
## UN POUVOIR QUI FRAPPE N'EST PAS UN RENFORT, MÊME S'IL S'ÉCLAIRE EN CHEMIN : `est_offensive` est demandé
## AVANT de lire les états, sinon l'attaque ne serait ni hostile ni renfort. Le NOMBRE d'états posés ne
## compte pas : un seul état favorable suffit.
func est_renfort(cap: FicheCapacite) -> bool:
	if contient_un_effet(cap, GameConstants.Effect.BOOST):
		return true
	# UNE INVOCATION EST UN RENFORT : elle ne s'en prend à personne, elle fait venir quelqu'un POUR SOI.
	# Sans cette ligne, l'IA ne la lancerait jamais (ni hostile, ni soin, ni hausse de statistique).
	if contient_un_effet(cap, GameConstants.Effect.INVOCATION):
		return true
	if cap == null or est_offensive(cap):
		return false
	for liste in [cap.effets, cap.effets_hit, cap.effets_miss]:
		for element in liste:
			var effet: EffetCapacite = element
			if effet == null:
				continue
			if effet.type in PROTECTIONS:
				return true
			if pose_un_etat_favorable(effet):
				return true
	return false


## CET EFFET POSE-T-IL UN ÉTAT QUE LE CATALOGUE DIT FAVORABLE ? La polarité se lit toujours dans
## `Statut.positif`, jamais sur un nom d'état écrit dans le moteur ; le catalogue est seul juge de ce qui
## aide (voir aussi `est_bienveillant`, pour la polarité inverse).
## UN ÉTAT QUE LE CATALOGUE NE CONNAÎT PAS NE COMPTE PAS (« inconnu » n'est pas « favorable »).
func pose_un_etat_favorable(effet: EffetCapacite) -> bool:
	if effet == null:
		return false
	# LA LISTE, JAMAIS L'ANCIEN SINGULIER : passer par la porte de la fiche, qui réunit `statuts_infliges`
	# et l'ancien `statut_inflige`, et voit donc aussi un effet qui en pose PLUSIEURS.
	for identifiant in effet.les_etats_infliges():
		var statut := Statuts.get_statut(identifiant)
		if statut != null and statut.positif:
			return true
	return false


## LES TYPES D'UN EFFET, TOUS ENSEMBLE. Deux sources, et la première seule s'écrit :
##   • LES MOTS ÉCRITS DANS LES DONNÉES : `EffetCapacite.types`, ou ceux de sa CAPACITÉ quand l'effet n'en
##     déclare aucun — l'effet l'emporte ENTIÈREMENT (sans fusion, un effet ne pourrait plus retirer un mot
##     que sa capacité lui donne) ;
##   • CE QUE LE MOTEUR SAIT DÉJÀ : le TYPE DE DÉGÂTS de l'effet (« feu », « froid » — nom de l'énumération en
##     minuscules), l'ÉTAT qu'il inflige (« poison »), et « spell » pour une capacité de catégorie « Sort ».
## Un sort de feu est donc « feu » ET « spell » : un objet donnant « +2 contre le feu » ou « +2 contre les
## sorts » l'attrape.
##
## TOUT EST RAMENÉ EN MINUSCULES, SANS ESPACE AUTOUR (« Feu » = « feu » = « FEU »). « AUCUN » N'EST PAS UN
## TYPE. AUCUN DÉ N'EST CONSOMMÉ ICI : la fonction ne fait que lire une fiche (voir IaDeMonstre).
static func types_de_l_effet(effet: EffetCapacite, source: FicheCapacite = null) -> Array[String]:
	var mots: Array[String] = []
	if effet == null:
		return mots
	var ecrits: Array[String] = effet.types
	if ecrits.is_empty() and source != null:
		ecrits = source.types
	for mot in ecrits:
		_ajouter_un_type(mots, mot)
	# LE TYPE DE DÉGÂTS : le nom du membre de l'énumération, en minuscules (« FEU » → « feu »).
	_ajouter_un_type(mots, mot_du_type_degats(effet.type_degats))
	# L'ÉTAT QU'IL POSE (le mot est déjà celui du catalogue) : un mot par état, autant que l'effet en porte.
	for etat_de_l_effet in effet.les_etats_infliges():
		_ajouter_un_type(mots, etat_de_l_effet)
	# « SPELL » ET « OBJET » : la catégorie de la capacité d'origine, tels quels dans une liste de types
	# (« +2 contre les sorts », « +2 contre les objets ») — voir FicheCapacite.categorie.
	_ajouter_la_categorie(mots, source)
	return mots


## LES TYPES DE TOUT CE QU'UNE CAPACITÉ ENVOIE — ce que lit le bonus de CA « contre le feu », « contre les
## sorts » ou « contre le poison » (voir `FicheItem.bonus_classe_armure_contre`). Réunit les types de la
## capacité elle-même, sa CATÉGORIE (« spell »/« objet »), puis, pour chacun de ses effets, ce que
## `types_de_l_effet` en déduit : ses propres types, son type de dégâts, ses états infligés. Une capacité sans
## effet garde ses types et sa catégorie ; celle qui en porte plusieurs les fait tous parler.
static func types_de_la_capacite(capacite: FicheCapacite) -> Array[String]:
	var mots: Array[String] = []
	if capacite == null:
		return mots
	for mot in capacite.types:
		_ajouter_un_type(mots, mot)
	_ajouter_la_categorie(mots, capacite)
	for paquet in [capacite.effets, capacite.effets_hit, capacite.effets_miss]:
		for element in paquet:
			var effet: EffetCapacite = element
			if effet == null:
				continue
			for mot in types_de_l_effet(effet, capacite):
				_ajouter_un_type(mots, mot)
	return mots


## Le mot d'un type de dégâts dans la langue des types (« FEU » → « feu »), ou "" pour `AUCUN`, qui n'est pas un
## type. Une seule lecture pour tout le projet : `types_de_l_effet` et les bonus « contre un type d'effet » d'une
## arme partagent ce mot et ne peuvent donc pas diverger.
static func mot_du_type_degats(type_degats: GameConstants.TypeDegats) -> String:
	if type_degats == GameConstants.TypeDegats.AUCUN:
		return ""
	var noms := GameConstants.TypeDegats.keys()
	var index := int(type_degats)
	if index < 0 or index >= noms.size():
		return ""
	return str(noms[index]).to_lower()


## Ajoute « spell » ou « objet » quand la capacité source se déclare dans cette catégorie.
static func _ajouter_la_categorie(mots: Array[String], source: FicheCapacite) -> void:
	if source == null:
		return
	if source.categorie == "Sort":
		_ajouter_un_type(mots, "spell")
	elif source.categorie == "Objet":
		_ajouter_un_type(mots, "objet")


## Ajoute un mot de type s'il dit quelque chose : les espaces autour et la casse ne comptent pas, et un mot
## déjà présent ne se répète pas.
static func _ajouter_un_type(mots: Array[String], mot: String) -> void:
	var propre := mot.strip_edges().to_lower()
	if not propre.is_empty() and not mots.has(propre):
		mots.append(propre)


## LE CRITIQUE EST-IL ANNULÉ PAR LA RÉSISTANCE DE LA CIBLE ? Répond OUI quand la cible porte une résistance
## au critique — objets équipés et effets, voir `FicheEntite.get_resistance_au_critique` — ET que le d100 du
## moment tombe dedans : le critique devient un coup NORMAL, dégâts recalculés sans le ×1,5.
##
## ELLE VIT DANS LE SOCLE, ET LES DEUX SYSTÈMES L'APPELLENT : le d20 au moment du 20 naturel (armes et attaques
## de sort), le d100 quand son multiplicateur est celui du critique. Une règle, un seul chiffre.
## AUCUN DÉ N'EST TIRÉ QUAND LA RÉSISTANCE EST NULLE : l'ordre des tirages d'un combat ne bouge pas.
func le_critique_est_annule(cible: FicheEntite) -> bool:
	if cible == null:
		return false
	var resistance: int = cible.get_resistance_au_critique()
	if resistance <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= resistance


## CE POUVOIR EST-IL BIENVEILLANT — ce qu'une créature peut se lancer À ELLE-MÊME ? C'est la question des
## deux premières priorités de l'IA d'un monstre (soin, renfort) : un pouvoir qui soigne EN FAISANT MAL
## (morsure vampirique : DÉGÂTS et SOIN dans la même liste) la blesserait pour la soigner.
##
## `est_hostile` NE SUFFIT PAS ICI : elle rend FAUX dès qu'un pouvoir contient un soin ou un renfort, si bien
## qu'un remède empoisonné passerait pour inoffensif. Les deux refus, et eux seuls :
##   • un effet OFFENSIF (voir `est_offensive`) ou une MISE À MORT (`Effect.EXECUTION`, sans valeur et donc
##     invisible pour `est_offensive`) ;
##   • l'état qu'un effet pose quand le CATALOGUE dit qu'il nuit (`Statut.positif` faux, jamais un nom écrit ici).
## La lecture passe par les TROIS listes d'effets (voir `contient_un_effet`).
func est_bienveillant(cap: FicheCapacite) -> bool:
	if cap == null or est_offensive(cap):
		return false
	for liste in [cap.effets, cap.effets_hit, cap.effets_miss]:
		for element in liste:
			var effet: EffetCapacite = element
			if effet == null:
				continue
			if effet.type == GameConstants.Effect.EXECUTION:
				return false
			# UN EFFET PEUT EN PORTER PLUSIEURS : le moindre état nuisible suffit, et c'est la porte de l'effet
			# qui les rend, jamais le champ d'une fiche.
			for etat_de_l_effet in effet.les_etats_infliges():
				var statut := Statuts.get_statut(etat_de_l_effet)
				if statut != null and not statut.positif:
					return false
	return true


## CE POUVOIR S'EN PREND-IL AU CAMP D'EN FACE ? — la question que pose l'IA d'un monstre quand elle CHOISIT
## ce qu'elle lance, et ce n'est PAS « est-offensive ».
##
## `est_offensive` répond « est-ce une ATTAQUE ? » et exige une VALEUR — son sens pour la dissimulation (voir
## `ReglesD100._est_une_attaque`). L'IA a besoin d'une autre question : un pouvoir qui ne frappe pas (sommeil,
## mort subite, aucune valeur) peut être celui qu'un boss doit lancer. D'où `_fait_quelque_chose` : une donnée
## vide ne doit pas coûter son tour à une créature.
func est_hostile(cap: FicheCapacite) -> bool:
	if cap == null or est_soin(cap) or est_renfort(cap):
		return false
	if est_offensive(cap):
		return true
	return ActionsDeCombat.le_ciblage_est_hostile(cap.cible) and _fait_quelque_chose(cap)


## Le pouvoir A-T-IL QUELQUE CHOSE À FAIRE ? Garde-fou d'`est_hostile` ; il lit ce que le socle connaît des
## deux systèmes : les effets écrits sur la capacité, et l'état qu'elle déclare poser. Le d100 le COMPLÈTE de
## ses colonnes de classeur (voir ReglesD100), sans quoi un pouvoir dont tout le propos vit dans « Paramètres
## d100 » passerait pour vide.
func _fait_quelque_chose(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	# « ELLE POSE UN ÉTAT » PASSE PAR LA PORTE : le champ de la fiche n'existe plus, et un état peut aussi bien
	# vivre dans le groupe d100 d'un pouvoir du classeur que dans l'effet qui le porte.
	return not cap.effets.is_empty() or not cap.get_etat_pose().is_empty()


## La capacité porte-t-elle un effet de ce type ? C'est la lecture du d20, et le socle dont le d100 se sert
## pour ne rien perdre d'une capacité à qui on aurait écrit un effet à la main.
## L'ÉLÉMENT QUI DÉCIDE SI L'ON PEUT TOUCHER CETTE CIBLE : celui du JET DE TOUCHE, et NON celui des dégâts.
## Les deux se confondent en d20 (les dégâts font donc foi) ; le d100 a un véritable élément de touche et le
## redéfinit (voir ReglesD100.element_touche, et ParametresD100 pour la colonne « HitElem »).
func element_touche(_attaquant: FicheEntite, capacite: FicheCapacite = null) -> GameConstants.TypeDegats:
	if capacite == null or capacite.effets.is_empty():
		return GameConstants.TypeDegats.AUCUN
	return capacite.effets[0].type_degats


## CETTE CIBLE RÉPOND-ELLE À CE POUVOIR ? — la règle du CLASSEUR, écrite dans ses fonctions de ciblage
## (`GameScripts.bas` : GetDamageTarget, GetStatusTarget, GetDebuffTarget, GetDeathspellTarget) : chacune ne
## retient que les cibles dont `Cells(party, HitElem) >= 0.5`. Quand la liste reste vide, l'IA repart à
## « PowerSelection » et essaie un autre pouvoir.
##
## L'ÉLÉMENT DE TOUCHE, PAS L'ÉLÉMENT DES DÉGÂTS : DeathSpell touche par le BIO alors que son effet est une
## MORT. AUCUN élément (« None » dans le classeur) veut dire AUCUNE RÉSISTANCE : tout le monde répond.
func la_cible_repond_au_pouvoir(attaquant: FicheEntite, capacite: FicheCapacite, cible: FicheEntite) -> bool:
	if cible == null:
		return false
	# LE TYPE D'ENTITÉ : une capacité dont le `targettype` vise un type précis ne « répond » que sur les
	# créatures de ce type ; une capacité `ALL` (le défaut) laisse tout le monde passer.
	if capacite != null and not capacite.accepte_l_entite(cible):
		return false
	# ELLE PEUT ÉCARTER LE POUVOIR ENTIER : une immunité à CETTE capacité, ou aux sorts de ce niveau
	# d'emplacement. Le niveau réellement dépensé n'est pas connu ici : on répond avec celui de la CAPACITÉ
	# (le niveau de base de son sort), ce qui est exact tant que l'IA ne surclasse pas son sort.
	if cible.ecarte_la_capacite(capacite, _niveau_d_emplacement_de_base(attaquant, capacite)):
		return false
	var element := element_touche(attaquant, capacite)
	if element == GameConstants.TypeDegats.AUCUN:
		return true
	# ET LA CATÉGORIE DE CE QUI FRAPPE ENTRE DANS LE JUGEMENT : sans elle, l'IA écartait une cible que son
	# pouvoir d'une catégorie supérieure traverse (voir GameConstants.rarete_perce). Le juge est ici, et c'est
	# le seul de l'IA : les deux écrans l'appellent par `cibles_du_pouvoir`.
	# ELLE VIENT DE L'ATTAQUANT, PAS DE LA CIBLE : sa CAPACITÉ quand il en lance une, son ARME sinon (voir
	# FicheEntite.categorie_de_l_attaque). Un lanceur absent rend « aucun ».
	var categorie_source := GameConstants.Rarete.AUCUN
	var matiere_source := GameConstants.Matiere.AUCUNE
	if attaquant != null:
		categorie_source = attaquant.categorie_de_l_attaque(capacite)
		# ET LA MATIÈRE AVEC : une lame d'argent traverse ce qu'un sort sans matière ne traverse pas — même
		# source, même porte.
		matiere_source = attaquant.matiere_de_l_attaque(capacite)
	return cible.get_resistance_totale(element, categorie_source, matiere_source) \
		<= GameConstants.RESISTANCE_QUI_ECARTE_UNE_CIBLE


## Le niveau d'emplacement qu'une capacité coûterait au lanceur, ou -1 quand elle n'en coûte AUCUN (pouvoir du
## classeur, arme, piège) : ce que lit l'immunité aux sorts d'un niveau, qui n'arrête que ce qui se paie avec
## un emplacement (voir FicheEntite.ecarte_la_capacite).
func _niveau_d_emplacement_de_base(attaquant: FicheEntite, capacite: FicheCapacite) -> int:
	if attaquant == null or capacite == null:
		return -1
	if attaquant.get_cout_effectif(capacite) != GameConstants.AbilityCost.SLOT:
		return -1
	return maxi(0, capacite.niveau_slot)


func contient_un_effet(cap: FicheCapacite, type_recherche: GameConstants.Effect) -> bool:
	if cap == null:
		return false
	# LES TROIS LISTES, ET PAS SEULEMENT LA PREMIÈRE : un effet qui tombe QUAND LE COUP PORTE vit dans
	# `effets_hit` (ex. « récupère 10 PV par tour ») ; jugé sur les seuls `effets`, le pouvoir passerait pour
	# « ni soin, ni renfort, ni hostile » et l'IA ne pourrait jamais le lancer.
	# CETTE LECTURE NE TIRE AUCUN DÉ : elle ne fait que comparer des types.
	for effet in cap.effets:
		if effet != null and effet.type == type_recherche:
			return true
	for effet in cap.effets_hit:
		if effet != null and effet.type == type_recherche:
			return true
	for effet in cap.effets_miss:
		if effet != null and effet.type == type_recherche:
			return true
	return false


## Les DÉFAUTS d'un test en d100, offerts à l'interface commune : `cible_d100` (la chance de base
## en %) et `difficulte_d100` (ce qui la réduit). Voir ReglesD100.seuil_competence.
const CIBLE_D100_DEFAUT: int = 60
const DIFFICULTE_D100_DEFAUT: int = 0
## Le JET OPPOSÉ du d100 (discrétion contre perception) : on part de l'ÉGALITÉ (50 %), puis on ajoute la
## compétence utilisée et on retire celle de l'opposant (voir Discretion.se_cacher).
const CIBLE_D100_OPPOSEE: int = 50


## UN TEST DE COMPÉTENCE (perception, désamorçage, crochetage...) contre une difficulté cible.
##   • d20 : 1d20 + modificateur de caractéristique + bonus de compétence contre le DD (voir
##     ReglesD20.resoudre_competence) ;
##   • d100 : seuil (%) = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
##
## `passif = true` demande le CHECK PASSIF : c'est le MOTEUR qui lance le test tout seul, du meilleur
## score du groupe, sans bouton ni action du joueur (un groupe « remarque » ainsi quelque chose en
## marchant). Le dé est lancé comme pour l'actif :
##   • d20  : 1d20 + compétence passive contre le DD passif ;
##   • d100 : 1d100 ≤ clamp(cible_d100 + BONUS_PASSIF + compétence totale − difficulté_d100, 5, 95)
##     (voir ReglesD100.BONUS_PASSIF).
## `cible_d100` et `difficulte_d100` sont les paramètres d100 de la donnée testée (le d20 les ignore).
## Aucun effet de bord : l'appelant lit `reussi`.
func resoudre_competence(_entite: FicheEntite, _competence: String, _difficulte: int,
		_passif: bool = false, _cible_d100: int = CIBLE_D100_DEFAUT,
		_difficulte_d100: int = DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.valide = false
	return resultat


## UNE CARACTÉRISTIQUE PURE, CONTRE UNE DIFFICULTÉ — le frère de `resoudre_competence`, un cran plus bas.
##
## Une compétence AJOUTE son bonus de compétence (`get_bonus_competence`) et se joue sur la caractéristique
## que le catalogue lui donne ; une caractéristique pure ne prend RIEN d'autre que sa valeur (le d100 ne
## dérive aucun modificateur de caractéristique).
## Desceller une tombe est une affaire de FORCE, pas d'athlétisme.
##
## Le même appel sert les deux, c'est le système qui sait comment (voir ReglesD20 et ReglesD100).
## Aucun effet de bord : l'appelant lit `reussi`.
func resoudre_caracteristique(_entite: FicheEntite, _caracteristique: GameConstants.Abilities, _difficulte: int,
		_cible_d100: int = CIBLE_D100_DEFAUT, _difficulte_d100: int = DIFFICULTE_D100_DEFAUT) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.valide = false
	return resultat


## ==============================================================================
## QUI, DANS UN CAMP, PORTE UNE COMPÉTENCE — le meilleur et le moins bon
## ==============================================================================

## LE MEILLEUR SCORE PASSIF D'UN CAMP sur une compétence : le guetteur du groupe (sa Perception), celui qu'on
## envoie repérer. Les MORTS ne comptent pas, un camp vide vaut 0.
##
## C'est le SCORE PASSIF STABLE (`get_score_passif`) qui est lu, pas un jet passif : la surprise d'un
## combat ne dépend pas de hasards supplémentaires, seulement de son 1d20 (voir ReglesD20).
func get_meilleur_score_competence(camp: Array[FicheEntite], competence: String) -> int:
	var score := 0
	var vu := false
	for membre in camp:
		if membre == null or not membre.est_vivant():
			continue
		var sien := get_score_competence(membre, competence)
		if not vu or sien > score:
			score = sien
			vu = true
	return score


## LE MOINS BON SCORE PASSIF D'UN CAMP sur une compétence — celui qui TRAHIT la troupe : la Discrétion des
## adversaires se lit sur le plus maladroit d'entre eux, pas sur leur chef.
func get_plus_mauvais_score_competence(camp: Array[FicheEntite], competence: String) -> int:
	var score := 0
	var vu := false
	for membre in camp:
		if membre == null or not membre.est_vivant():
			continue
		var sien := get_score_competence(membre, competence)
		if not vu or sien < score:
			score = sien
			vu = true
	return score


## Le SCORE PASSIF d'une compétence, une VALEUR STABLE (aucun dé) : le d20 y met « 10 + modificateur +
## bonus », le d100 la compétence totale. C'est lui qui CLASSE deux membres d'un groupe (« le meilleur
## perceveur ») et que la surprise du d20 lit. Le TEST passif, lui, lance le dé : voir
## `resoudre_competence(..., passif = true)`. 0 quand il n'y a rien à mesurer.
func get_score_competence(entite: FicheEntite, competence: String) -> int:
	if entite == null:
		return 0
	return get_score_passif(entite, competence)


## LE SCORE PASSIF DU SYSTÈME, sans dé. La base n'en a pas (0) ; chaque système le sien :
##   • d20  : PRISE_PASSIVE (10) + modificateur de caractéristique + bonus de compétence ;
##   • d100 : la compétence totale (stat brute + champ + points + bonus, voir FicheEntite).
func get_score_passif(_entite: FicheEntite, _competence: String) -> int:
	return 0


## La difficulté qu'un OPPOSANT fait peser sur un test (se cacher contre la Perception du guetteur) : le
## score passif du système (d20 : 10 + modificateur + bonus ; d100 : la compétence totale, sans le
## forfait `cible_d100`). En d100 le jet opposé part de l'égalité (`CIBLE_D100_OPPOSEE` = 50 %) : deux
## compétences égales jouent donc à 50 %.
func get_difficulte_opposee(entite: FicheEntite, competence: String) -> int:
	return get_score_competence(entite, competence)


## LES EFFETS QU'UNE CAPACITÉ PRODUIT HORS COMBAT (au camp du donjon, dans la fiche de personnage) :
## ceux que sa fiche déclare. Le d100 ne les écrit PAS dans sa capacité : il les fait d'une VALEUR et d'un
## TYPE, lus dans ses colonnes au moment de les jouer (voir ParametresD100.effet_du_classeur). L'écran
## demande donc « quels effets ? » au SYSTÈME, sans avoir à savoir lequel des deux il parle.
func effets_hors_combat(_lanceur: FicheEntite, _cible: FicheEntite, cap: FicheCapacite) -> Array[EffetCapacite]:
	if cap == null:
		return [] as Array[EffetCapacite]
	return cap.effets


## C'EST LE SYSTÈME QUI DÉCIDE DES FORMULES, ET PLUS LE MODE : le plateau, son écran, son déploiement et
## ses quantités suivent le MODE ; les formules suivent le SYSTÈME. Un jeu d20 peut donc jouer sur le
## plateau avec ses propres règles, et le SRPG emporte ses quatre règles où qu'il se batte.
##
## `mode` RESTE DANS LA SIGNATURE (les appelants le passent, voir `GameState.get_regles`) mais n'est plus
## consulté ici. Un système inconnu retombe sur le d20.
@warning_ignore("unused_parameter")
static func pour_systeme(systeme: GameConstants.SystemeRegles, mode: int = -1) -> ReglesCombat:
	match systeme:
		GameConstants.SystemeRegles.D100:
			return ReglesD100.new()
		GameConstants.SystemeRegles.SRPG:
			return ReglesStrategiques.new()
		_:
			return ReglesD20.new()


## LA SAUVEGARDE PROPRE À UN EFFET (voir EffetCapacite.sauvegarde) : la cible tente d'échapper à CET
## effet, pas à la capacité entière — une même capacité peut donc passer ses dégâts pendant que son effet
## de statut est annulé. Rend true quand la cible résiste.
##
## Chaque système a la sienne : le d20 compare `1d20 + sa sauvegarde` à la difficulté, le d100 ajoute
## `Fix(caractéristique / 4)` à un 1d100 et le compare à un seuil (DoSavingThrow du VBA, 70 par défaut).
## C'est ICI que le moteur appelle. L'interface rend false : un système sans ce concept ne fait rien
## échouer en silence.
func jet_de_sauvegarde_d_effet(_cible: FicheEntite, _effet: EffetCapacite, _difficulte: int,
		_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> bool:
	return false


## LE DÉTAIL D'UN JET DE SAUVEGARDE.
##
## LE JOURNAL NE RELANCE RIEN : il recopie ce que la RÈGLE a mesuré UNE fois (voir
## `ReglesD100.details_effet_secondaire`), ce qui protège l'ORDRE DES DÉS — un second tirage donnerait à
## la cible une seconde chance de résister.
##
## Rend `a_sauvegarde`, `tire`, `jet` (le d20), `valeur` (le total de la sauvegarde de la fiche, HORS dé),
## `dd`, `stat` (nom de la sauvegarde) et `reussi`. Le dé et le total restent SÉPARÉS : c'est ce qui permet
## d'écrire « Jet 14 | Vigueur 5 | DD 12 » (voir `JournalDeCombat.detail_de_la_sauvegarde`).
##
## LA BASE NE SAUVEGARDE RIEN, seul le d20 surcharge. `source` est la CAPACITÉ d'où vient l'effet : le d20
## s'en sert pour les BONUS CONDITIONNELS (voir `types_de_l_effet`), la base l'ignore.
func details_jet_de_sauvegarde(_cible: FicheEntite, _effet: EffetCapacite, difficulte: int,
		_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> Dictionary:
	return {
		"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
		"dd": difficulte, "stat": "", "reussi": false,
	}


## L'ÉCART CRITIQUE APPARTIENT AU SYSTÈME : « plus de cinq points » en d20, « plus de 25 points » en
## d100 (voir `get_ecart_critique`, surchargé par chacun). La base n'en met aucun : tout échec est
## cuisant.
func get_ecart_critique() -> int:
	return 0


## UN ÉCHEC QUI N'EST PAS CUISANT : le test a raté, mais de si peu que RIEN ne se déclenche. C'est la règle
## du DÉSAMORÇAGE (voir `Piege.desamorcer`) et du MATÉRIEL DE CROCHETAGE (voir `Serrure.materiel_consomme`).
##
## L'écart se lit sur `ResultatCompetence.get_marge()` (négatif sur un échec) : en d20 l'écart au DD, en
## d100 l'écart du jet au seuil. Un test INVALIDE (personne, compétence inconnue) n'est pas un échec.
func a_echoue_de_loin(resultat: ResultatCompetence) -> bool:
	if resultat == null or not resultat.valide:
		return false
	return not resultat.reussi and resultat.get_marge() < -get_ecart_critique()


## RÉSISTANCE MAGIQUE : la cible peut résister entièrement, AVANT même qu'on lance l'attaque.
## Rend true quand elle résiste — une cible qui résiste n'est pas attaquée du tout.
##
## Vaut pour les DEUX systèmes : tirage de pourcentage contre la RM de la cible (RM 25 = 25 %).
## `mr_modifier` vient de la capacité : la valeur de la cible est ajustée pour ce pouvoir SEUL
## (« RM − mr_modifier »), sans modifier sa fiche ; un modificateur positif peut percer une RM de 100 %.
## Le calcul n'est pas borné, c'est voulu : au-delà de 100 la cible résiste toujours, sous 0 jamais.
func resister_par_rm(defenseur: FicheEntite, mr_modifier: int = 0) -> bool:
	if defenseur == null:
		return false
	var rm_effective := defenseur.get_stat_totale("mr") - mr_modifier
	return DiceUtils.random_int(1, 100) <= rm_effective


## RÉSISTANCE MAGIQUE AUX ÉTATS — le SECOND chiffre « MagicResist% » du bestiaire de Wizardry V
## (voir FicheEntite.statuts_resistance). La sœur de `resister_par_rm` :
##   • `mr` : les sorts qui FRAPPENT, ceux qui enlèvent des PV — Halito, Tiltowait ;
##   • celle-ci : les sorts qui INFLIGENT un état subi, sans dégâts — Katino, Bolatu, un drain.
##
## Rend true quand la cible RÉSISTE : l'état n'est pas posé. Tirage de pourcentage non borné, comme la RM.
##   • UN ÉTAT FAVORABLE NE SE RÉSISTE PAS (`Statut.positif` : bénédiction, renfort, potion) — c'est le
##     CATALOGUE qui le dit, donc rien à régler sur les capacités ;
##   • UNE VALEUR NULLE NE CONSOMME AUCUN DÉ : sans ce retour avant le tirage, chaque état posé décalerait
##     la suite des dés d'un combat.
##
## La question ne se pose que pour un état qui VIENT D'UN EFFET SUBI (voir FicheEntite.appliquer_statut,
## argument `resistible`). STATIQUE À DESSEIN, comme `mitiger` : l'état tombe aussi HORS d'un combat
## (piège, événement de route), où aucun système de règles n'est instancié.
static func resister_aux_statuts(defenseur: FicheEntite, statut: Statut) -> bool:
	if defenseur == null or statut == null or statut.positif:
		return false
	var chances := defenseur.get_stat_totale("statuts_resistance")
	if chances <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= chances


## LA DISSIMULATION (le « concealment » des anciennes éditions) : AVANT tout jet d'attaque, un tirage de
## pourcentage contre la valeur de la cible — et quand il passe, l'attaque est un RATÉ AUTOMATIQUE, le dé
## de touche n'est jamais lancé. Vaut pour les DEUX systèmes, comme la RM dont elle est le pendant
## OFFENSIF, et se tire toujours au d100 puisque la valeur est un pourcentage.
##
## Le pourcentage est BORNÉ à 0..100, contrairement à la RM. C'est à l'APPELANT de ne poser la question
## que pour une attaque QUI FAIT UN JET (ReglesD20.resoudre_attaque_contre, ReglesD100.resoudre_capacite,
## jamais pour une capacité `no_attack`).
##
## Elle se lit en TOTAL (FicheEntite.get_stat_totale) : le champ de la fiche en est la BASE, les objets
## équipés (la cape qui déplace l'image), les ÉTATS (« Flou » 20 %, « Dissimulation » 50 %) et les dons
## passifs s'y ajoutent — c'est le meilleur qui compte, pas la somme.
func dissimule(defenseur: FicheEntite) -> bool:
	if defenseur == null:
		return false
	var chances := clampi(defenseur.get_stat_totale("dissimulation"), 0, 100)
	if chances <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= chances


## RÉSISTANCE AUX SORTS (le « spell resistance » du d20) : l'attaquant oppose son niveau et sa pénétration
## de sorts à la RM du défenseur. Rend true quand la cible résiste. Concept du d20 seulement : le d100 n'a
## pas de seconde résistance, son `resister_par_rm` EST sa résistance.
func resister_par_sr(_attaquant: FicheEntite, _defenseur: FicheEntite, _penetration_de_sorts: int = 0) -> bool:
	return false


## LA MITIGATION, en un seul endroit pour les deux systèmes : une seule grandeur défensive par type, la
## RÉSISTANCE, en pourcentage, lue sur trois plages — négative elle aggrave, jusqu'à 100 % elle réduit,
## au-delà la cible SE NOURRIT de l'élément (l'excédent des dégâts BRUTS devient des PV rendus et rien ne
## l'atteint, la réduction n'a alors rien à réduire).
##   • résistance > 100 % : absorption, aucun dégât subi ; les effets encore nommés « absorption » valent
##     100 + leur valeur (50 % d'absorption = résistance de 150 %, voir FicheEntite) ;
##   • sinon : absorption EXPLICITE de la fiche sur les dégâts bruts, PUIS réduction fixe, PUIS
##     résistance au pourcentage — 100 dégâts, 10 de réduction et 50 % de résistance = 45.
##
## STATIQUE à dessein : un effet qui dure (le poison d'un tour) subit la même mitigation alors qu'aucun
## écran ni système n'est instancié (voir FicheEntite.traiter_debut_tour(), Voyage.appliquer_evenement,
## Piege.declencher()). Renvoie AUSSI les PV que l'élément nourrit.
## `categorie_de_la_source` (GameConstants.Rarete) et `matiere_de_la_source` (GameConstants.Matiere) : les
## deux axes de ce qui frappe, descendus tels quels aux juges de la cible
## (`est_immunise_au_type_de_degats`, `get_resistance_totale`) — voir GameConstants.rarete_perce et
## GameConstants.protection_percee. Leurs défauts AUCUN / AUCUNE ne changent rien aux appelants qui ne se
## prononcent pas (piège, événement de voyage, effet par tour sans catégorie).
static func mitiger(
	degats: int,
	type_degat: GameConstants.TypeDegats,
	cible: FicheEntite,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> ResultatDefenses:
	var resultat := ResultatDefenses.new()
	var brut := maxi(0, degats)
	if cible == null:
		resultat.degats = brut
		return resultat

	# L'IMMUNITÉ EN PREMIER, AVANT TOUT LE RESTE : elle est ABSOLUE — ni réduction, ni résistance, ni
	# absorption. Une résistance de 100 % laisse au contraire l'absorption parler (une peau de flammes à +50
	# transforme 150 % en PV rendus) : une créature insensible au feu ne se nourrit pas du feu.
	if cible.est_immunise_au_type_de_degats(type_degat, categorie_de_la_source, matiere_de_la_source):
		resultat.immunise = true
		return resultat

	var resistance := cible.get_resistance_totale(type_degat, categorie_de_la_source, matiere_de_la_source)
	if resistance > 100:
		resultat.soins = floori(brut * (resistance - 100) / 100.0)
		resultat.degats = 0
		return resultat

	# ET LA RÉDUCTION SE FRANCHIT AUSSI : la « DR n » d'une fiche s'ouvre à partir du niveau qu'annonce son
	# `drlevel` (voir FicheEntite.get_reduction_totale et FicheEntite.drlevel) — c'est le « DR n/magie » des
	# blocs de statistiques ; la catégorie de la source perce comme pour les résistances.
	var apres_reduction := maxi(
		0, brut - cible.get_reduction_totale(type_degat, categorie_de_la_source, matiere_de_la_source))
	resultat.degats = maxi(0, floori(apres_reduction * (1.0 - (resistance / 100.0))))
	return resultat


## La même chose, appelable sur une instance : c'est le point d'entrée des écrans, et le seul que peut
## redéfinir un système de règles (une méthode statique ne se surcharge pas).
## `categorie_de_la_source` : la catégorie de ce qui frappe (voir `mitiger`).
func resoudre_defenses(
	degats: int,
	type_degat: GameConstants.TypeDegats,
	cible: FicheEntite,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> ResultatDefenses:
	return mitiger(degats, type_degat, cible, categorie_de_la_source, matiere_de_la_source)


## La POSTURE DÉFENSIVE (`defense`) sur des dégâts DÉJÀ MITIGÉS : en d100, c'est la réduction de
## `ReglesD100.DEFENSE_FACTOR` (celle que lit aussi `ReglesD100.resoudre_capacite`) ; en d20, la posture
## ne réduit rien — elle donne ses +2 aux défenses par l'effet de l'état lui-même. Cette porte sert aux
## dégâts qui ne passent pas par `resoudre_capacite` : effets directs (pièges, autels) et ancienne forme.
func degats_apres_posture_defensive(degats: int, _cible: FicheEntite) -> int:
	return degats


## Raccourci pour les appelants qui ne se soucient que des dégâts. ATTENTION : les PV rendus
## à une cible qui se nourrit de l'élément sont perdus — un écran de combat doit passer par
## resoudre_defenses() pour les appliquer.
func appliquer_defenses(
	degats: int,
	type_degat: GameConstants.TypeDegats,
	cible: FicheEntite,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> int:
	return mitiger(degats, type_degat, cible, categorie_de_la_source, matiere_de_la_source).degats
