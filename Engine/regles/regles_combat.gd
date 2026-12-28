class_name ReglesCombat
extends RefCounted

## INTERFACE de résolution d'un combat : le moteur (la boucle de tours, l'IA, l'écran)
## ne fait que demander « que se passe-t-il ? » et appliquer la réponse. Chaque système
## de jeu fournit son implémentation :
##   - ReglesD20  : 1d20 + bonus contre la classe d'armure (D&D / Wizardry) ;
##   - ReglesD100 : la touche se juge sur un SEUIL porté par la capacité, contre la Défense de la cible ; les
##     dégâts passent par des facteurs multiplicatifs (le « J-RPG » du classeur, res://Docs/VBA).
##
## ⚠️ LES DEUX SONT ÉCRITES ET EN SERVICE : c'est `pour_systeme` (plus bas dans ce fichier) qui choisit laquelle
## sert, selon le système de la partie. Ce commentaire annonçait encore le d100 « à venir » — corrigé le
## 24 déc. 2026, alors que `ReglesD100` est appelée en dur par le moteur (voir `actions_de_combat.gd`).
##
## CONTRAT : ces méthodes ne modifient RIEN. Elles calculent et renvoient un
## ResultatAttaque ; c'est l'appelant qui applique les dégâts. Un système de règles se
## teste donc sans combat, et une résolution peut être simulée sans conséquence.
##
## L'implémentation ne vit pas ici : c'est l'écran de combat qui choisit laquelle instancier dans sa
## variable `regles` (voir la fabrique `pour_systeme`, qui suit le système de la partie).


## ⚠️⚠️ LA TABLE DES PEUPLES A VÉCU ICI, ET ELLE A ÉTÉ RETIRÉE LE 22 DÉC. 2026, LE JOUR MÊME OÙ ELLE A ÉTÉ ÉCRITE :
## l'auteur a tranché — « je ne comprends pas le principe d'avoir ce BONUS_CONTRE_PEUBLES qui liste une constante de
## bonus dans le code (ça pollue les milliers de constantes qu'on a déjà) ». La donnée vit maintenant sur les FICHES
## (`EffetConditionnel`, porté par les objets et les capacités) et `BonusConditionnels.du_coup` la lit au moment du
## coup. Un ESSAI n'a donc plus rien à injecter : il monte son propre objet, comme partout ailleurs dans ce projet.


## Nom lisible du système, pour un journal détaillé ou un écran de règles.
func nom_du_systeme() -> String:
	return "système inconnu"


## Bonus d'attaque apporté par l'attaquant, hors dé : caractéristique, équipement, états.
func bonus_attaque(_attaquant: FicheEntite) -> int:
	return 0


## Valeur de défense visée par une attaque (la classe d'armure en d20).
func valeur_defense(_defenseur: FicheEntite) -> int:
	return 0


## ⭐ CE QUI ATTAQUE, écrit pour le journal — et c'est le SYSTÈME qui le dit, parce que les deux ne
## comptent pas la même chose. Le d20 ajoute un dé au BONUS TOTAL, donc il écrit ce bonus (« +8 » :
## caractéristique, maîtrise de classe, arme magique et états réunis) ; montrer la seule
## caractéristique laisserait croire que la maîtrise et l'arme ne comptent pas. Le d100 ne connaît
## aucun bonus : il compare une VALEUR d'attaque à la Défense, et écrit donc cette valeur.
##
## Vide = le système n'a rien à dire : l'appelant montre la valeur brute du résultat.
func texte_attaque(_attaquant: FicheEntite) -> String:
	return ""


## ⭐⭐⭐ CE QUE CE POUVOIR DEMANDE À FAIRE POUR CETTE CIBLE (14 déc. 2026) — et c'est le SYSTÈME qui le dit,
## parce que les deux systèmes ne partagent pas cette réponse : le d100 a des pouvoirs du classeur (deux jets,
## une valeur qui peut devenir un soin ou un maléfice), le d20 a des sorts à jet de touche.
##
## C'est LA règle qui décidait, dans l'écran de combat, laquelle de ses trois branches emprunter. Elle vit ici
## pour qu'un second écran — le plateau tactique — en juge PAREIL, et c'est elle que l'écran interroge désormais.
##
## ⚠️⚠️ ELLE NE LANCE AUCUN DÉ : elle lit la fiche, la cible et l'état du combat. C'est l'appelant qui lance les
## jets, et leur ORDRE compte (voir Tests/test_ordre_des_des.gd, écrit avant ce remaniement pour l'épingler).
##
## `un_coup_est_deja_resolu` : quand l'appelant sait déjà qu'un coup est tombé pour ce pouvoir sur cette cible
## (il le lui passe), on ne relance pas une attaque — il n'obtiendra donc ni COUP_HOSTILE ni JET_DE_TOUCHE.
##
## L'interface ne sait rien faire : un système sans pouvoir particulier répond AUCUN, et c'est inerte.
func genre_de_pouvoir(
		_lanceur: FicheEntite, _capacite: FicheCapacite, _cible: FicheEntite,
		_un_coup_est_deja_resolu: bool = false
	) -> GameConstants.GenreDePouvoir:
	return GameConstants.GenreDePouvoir.AUCUN


## L'INITIATIVE d'un combattant : ce qui décide de l'ordre du tour, à chaque round.
##
## C'est le SEUL endroit du combat où les deux systèmes ne lisent pas la même chose :
##   • d20  : `1d20 + le modificateur de Dextérité + le total « initiative » de la fiche` — c'est
##     ce qui donne son sens à `EffectTarget.INITIATIVE` (un don, un objet, un état) ;
##   • d100 : `Agilité + RandomInt(1, Agilité maximale / 2)`, la formule du VBA — c'est l'Agilité
##     qui décide, et un don qui veut peser sur l'ordre du tour vise donc l'AGILITÉ.
##
## `agilite_maximale` est la plus haute Agilité EN PRÉSENCE, tous camps confondus : le d100 en
## tire sa marge, le d20 l'ignore. L'appelant la calcule une fois pour tout le combat.
##
## CONTRAT : aucun effet de bord. L'interface de base ne sait rien faire : un système doit
## l'implémenter (voir ReglesD20 et ReglesD100).
func jet_initiative(_cible: FicheEntite, _agilite_maximale: int = 0) -> int:
	return 0


## ⭐⭐⭐ CE SYSTÈME TIRE-T-IL UNE INITIATIVE ? (21 déc. 2026, mode stratégique.) Le mode stratégique joue par CAMP :
## toutes les unités du joueur, puis toutes celles d'en face. La question vit ICI parce que l'ordre du tour se
## calcule en un seul endroit pour tous les modes (voir ReglesTactiques.ordre_initiative) : un système qui répond
## NON se fait rendre la liste DANS L'ORDRE REÇU — qui est déjà celui de `_tous_les_combattants`, la troupe, ses
## invoqués, puis les groupes d'en face.
##
## ⚠️ Un système d'aujourd'hui n'a rien à dire : il tire son initiative, comme avant.
func a_une_initiative() -> bool:
	return true


## ⭐⭐⭐ LE NOMBRE DE COUPS D'UNE ATTAQUE, quand le SYSTÈME le décide lui-même (mode stratégique : une formule sur
## la Vitesse des deux camps, voir ReglesStrategiques.nombre_de_coups).
##
## Rend 0 quand il n'a pas d'avis — et l'appelant garde alors la règle d'hier : la TABLE DE LA CLASSE
## (`FicheEntite.get_nb_attaques`), plus la main secondaire du d20. C'est ce 0 qui fait qu'aucun mode existant ne
## change d'un coup.
func nombre_de_coups(_attaquant: FicheEntite, _defenseur: FicheEntite) -> int:
	return 0


## LE JET DE SURPRISE d'une rencontre : un seul jet, tiré à l'ouverture du combat, qui dit QUI
## a l'avantage — et c'est le MÊME jet qui décide de la FUITE (voir fuite_reussie). Les camps
## sont passés entiers : chaque système y lit ce qu'il veut (le d20 ne lit rien, le d100
## moyenne l'Agilité des vivants).
##   • d20  : 1d100 nu DANS UN DONJON, et `1d20 + Perception − Discrétion` AILLEURS (voir ReglesD20) ;
##   • d100 : 1d100 + (Agilité du groupe − Agilité des ennemis), la base de 50 % du VBA — partout.
##
## ⚠️ `en_donjon` DIT OÙ SE DÉROULE LE COMBAT, et c'est l'appelant qui le sait (l'écran de combat, par
## `GameState.le_combat_se_deroule_en_donjon`) : les RÈGLES ne lisent jamais la partie. Le défaut `true` est le
## comportement d'avant — un appelant qui ne dit rien garde la règle du donjon.
## CONTRAT : aucun effet de bord. L'interface de base ne sait rien faire.
func jet_de_surprise(_camp_groupe: Array[FicheEntite], _camp_ennemis: Array[FicheEntite], _en_donjon: bool = true) -> int:
	return 50


## Le GROUPE est-il pris de court ? (les ennemis ouvrent le combat)
## CONTRAT : aucun effet de bord. L'interface de base ne sait rien faire.
func le_groupe_est_surpris(_jet: int, _en_donjon: bool = true) -> bool:
	return false


## Les ENNEMIS sont-ils pris de court ? (c'est l'équipe qui ouvre le combat)
## CONTRAT : aucun effet de bord. L'interface de base ne sait rien faire.
func les_ennemis_sont_surpris(_jet: int, _en_donjon: bool = true) -> bool:
	return false


## La FUITE réussit-elle ? Chaque système la juge à sa façon, et c'est la même règle que la
## surprise : le d20 jette son propre dé sur l'écart de Dextérité, le d100 réutilise son jet de
## surprise tel quel (un camp rapide fuit plus sûrement qu'un camp lourd).
## CONTRAT : aucun effet de bord. L'interface de base ne sait rien faire.
func fuite_reussie(_camp_groupe: Array[FicheEntite], _camp_ennemis: Array[FicheEntite]) -> bool:
	return false


## Résout une attaque d'attaquant contre defenseur.
## Aucun effet de bord : les dégâts sont RENVOYÉS, jamais appliqués.
func resoudre_attaque(_attaquant: FicheEntite, _defenseur: FicheEntite, _main_secondaire: bool = false) -> ResultatAttaque:
	return ResultatAttaque.new()


## RÉSOUT UN POUVOIR contre une cible : la touche ET les dégâts, quand c'est le SYSTÈME qui les
## décide. Le d100 en a besoin — chaque pouvoir du classeur porte ses propres seuils, son facteur,
## sa variance et son élément (voir ReglesD100.resoudre_capacite) — et c'est ce qui fait qu'un
## pouvoir de dégâts d100 frappe vraiment, au lieu d'attendre des effets qu'il n'a pas.
##
## Le d20 n'en a pas besoin : ses pouvoirs portent leurs dégâts dans leurs EFFETS (voir
## FicheCapacite.get_effets_pour), et l'interface rend donc une résolution NON VALIDE, que
## l'appelant ignore. Un système qui n'a rien à dire ne fait rien échouer en silence.
##
## CONTRAT : aucun effet de bord — les dégâts sont RENVOYÉS, jamais appliqués.
func resoudre_capacite(_attaquant: FicheEntite, _cible: FicheEntite, _capacite: FicheCapacite = null, _defense_active: bool = false) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	resultat.valide = false
	return resultat


## ⭐ CE QU'UNE CAPACITÉ FAIT — POUR L'IA. Et c'est le SYSTÈME qui le dit, parce que les deux
## systèmes ne déclarent pas la même chose au même endroit :
##   • le d20 écrit tout dans les EFFETS de la capacité (`EffetCapacite.type`) — c'est ce que lit
##     le défaut ci-dessous, et c'est la lecture de tous les pouvoirs du d20 ;
##   • le d100 n'écrit AUCUN effet à ses pouvoirs : leurs dégâts, leurs soins et leurs renforts sont
##     dans leurs PARAMÈTRES (`ParametresD100.type_effet` et `cible_effet`), exactement comme le VBA
##     les lit dans ses colonnes « Type » et « Target » (GameScripts.bas:737-778). C'est ReglesD100
##     qui le dit, et sans lui un monstre du classeur paraissait n'avoir que des pouvoirs sans
##     effet : l'IA ne lui faisait donc JAMAIS lancer ses attaques spéciales.
##
## `est_offensive` = ce qui fait mal à l'ennemi (dégâts et affaiblissements), `est_soin` = ce qui
## rend des points de vie, `est_renfort` = ce qui hausse une statistique. Une capacité peut n'être
## aucun des trois — un état infligé, une téléportation, une mort subite : c'est le cas de beaucoup
## de pouvoirs du classeur, et l'IA ne les lance pas d'elle-même.
func est_offensive(cap: FicheCapacite) -> bool:
	return contient_un_effet(cap, GameConstants.Effect.DAMAGE) \
		or contient_un_effet(cap, GameConstants.Effect.CURSE)


func est_soin(cap: FicheCapacite) -> bool:
	return contient_un_effet(cap, GameConstants.Effect.HEAL)


## LES QUATRE FAÇONS DE PROTÉGER DU CLASSEUR (18 déc. 2026) : immunité à un type de dégâts, à un état, à une
## capacité nommée, ou aux sorts d'un niveau d'emplacement. Aucune ne touche une statistique ni ne rend des
## points de vie — sans cette liste, « Heroism » n'était ni un soin ni un renfort, et l'IA la gardait pour
## toujours (voir est_renfort).
const PROTECTIONS: Array[int] = [
	GameConstants.Effect.IMMUNITE_TYPE_DEGATS,
	GameConstants.Effect.IMMUNITE_STATUTS,
	GameConstants.Effect.IMMUNITE_CAPACITE,
	GameConstants.Effect.IMMUNITE_SORT_NIVEAU,
	GameConstants.Effect.IMMUNITE_TYPES,
]


## ⭐⭐⭐ CE QUI COMPTE COMME UN RENFORT, POUR L'IA QUI SE LANCE UN POUVOIR SUR ELLE-MÊME.
##
## Trois familles, grandies par retours successifs de l'auteur :
##   • UNE HAUSSE DE STATISTIQUE (`Effect.BOOST`) — la règle du classeur, depuis toujours ;
##   • UNE PROTECTION (18 déc. 2026, devant un Cacodaemon dont « Heroism » ne partait jamais) : le classeur a
##     quatre façons de protéger (un type de dégâts, un état, une capacité, un niveau de sort — voir
##     PROTECTIONS). Heroism ne porte ni dégât, ni soin, ni hausse de statistique : la créature la gardait pour
##     toujours, et le journal la comptait parmi les pouvoirs impossibles ;
##   • L'ÉTAT QU'UN EFFET POSE, QUAND LE CATALOGUE DIT QU'IL AIDE (même jour : « oui on prend les états que le
##     catalogue dit favorable ») — la famille de « Haste », « Shield » et « Mirror Image », qui posent un état
##     sans toucher à une statistique. C'est `Statut.positif` qui tranche, et jamais un nom écrit ici.
##
## ⚠️⚠️ UN POUVOIR QUI FRAPPE N'EST PAS UN RENFORT, MÊME S'IL S'ÉCLAIRE EN CHEMIN : on demande `est_offensive`
## AVANT de lire les états. Sans cela, une attaque qui se pose un état favorable ne serait ni hostile (est_hostile
## s'arrête sur un renfort) ni renfort (la priorité ne prend que les pouvoirs bienveillants) : inutilisable, la
## pire des trois réponses.
##
## ⚠️ LE NOMBRE D'ÉTATS POSÉS NE COMPTE PAS : un seul état favorable suffit.
func est_renfort(cap: FicheCapacite) -> bool:
	if contient_un_effet(cap, GameConstants.Effect.BOOST):
		return true
	# ⭐⭐⭐ UNE INVOCATION EST UN RENFORT (21 déc. 2026) : elle ne s'en prend à personne, elle fait venir quelqu'un
	# POUR SOI — c'est la définition d'une aide. Sans cette ligne, l'IA ne la lancerait JAMAIS : ni hostile (aucun
	# effet qui nuit), ni soin, ni hausse de statistique, elle n'entrait dans aucun des trois tiroirs et restait au
	# fond de la poche. La priorité des renforts s'en charge donc, avec son seuil et son tirage au poids habituels.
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


## ⭐⭐⭐ CET EFFET POSE-T-IL UN ÉTAT QUE LE CATALOGUE DIT FAVORABLE (18 déc. 2026) ? La polarité se lit toujours
## au même endroit — `Statut.positif` — jamais sur un nom d'état écrit dans le moteur : le catalogue est seul
## juge de ce qui aide (voir aussi `est_bienveillant`, qui s'en sert pour la polarité inverse).
##
## ⚠️ UN ÉTAT QUE LE CATALOGUE NE CONNAÎT PAS NE COMPTE PAS : une règle d'essai sans fichier rend null, et
## « inconnu » n'est pas « favorable ».
func pose_un_etat_favorable(effet: EffetCapacite) -> bool:
	if effet == null:
		return false
	# ⚠️⚠️ LA LISTE, JAMAIS L'ANCIEN SINGULIER (5 janv. 2027) : `statut_inflige` d'un effet a été migré
	# dans `statuts_infliges`, et cette lecture seule le rendait toujours faux — donc un pouvoir qui pose
	# un état favorable n'était plus un renfort pour l'IA. On passe par la porte de la fiche, qui réunit
	# les deux, et qui voit donc aussi un effet qui en pose PLUSIEURS.
	for identifiant in effet.les_etats_infliges():
		var statut := Statuts.get_statut(identifiant)
		if statut != null and statut.positif:
			return true
	return false


## ⭐⭐⭐ LES TYPES D'UN EFFET, TOUS ENSEMBLE (18 déc. 2026 — la pièce qui fait marcher les bonus de sauvegarde
## contre certains types).
##
## DEUX SOURCES, ET LA PREMIÈRE SEULE S'ÉCRIT :
##   • LES MOTS ÉCRITS PAR L'AUTEUR : `EffetCapacite.types`, ou ceux de sa CAPACITÉ quand l'effet n'en déclare
##     aucun — ⚠️ l'effet l'emporte ENTIÈREMENT (on ne fusionne pas, sinon un effet ne pourrait plus jamais
##     retirer un mot que sa capacité lui donne) ;
##   • CE QUE LE MOTEUR SAIT DÉJÀ, et qui n'a donc pas à être recopié : le TYPE DE DÉGÂTS de l'effet (« feu »,
##     « froid » — le nom de l'énumération en minuscules), l'ÉTAT qu'il inflige (« poison »), et « spell » quand la
##     capacité d'où il vient est de catégorie « Sort ».
##
## ⭐ C'EST CE QUI REND L'EXEMPLE DE L'AUTEUR VRAI SANS DONNÉE SUPPLÉMENTAIRE : un sort de feu est « feu » (son
## type de dégâts) ET « spell » (sa catégorie), donc un objet donnant « +2 contre le feu » ou « +2 contre les
## sorts » l'attrape ; et un sort étiqueté « psychique » à la main, qui ne fait aucun dégât psychique, ne l'est
## que parce que l'auteur l'a écrit.
##
## ⚠️ TOUT EST RAMENÉ EN MINUSCULES, SANS ESPACES AUTOUR : « Feu », « feu » et « FEU » sont le même type. C'est
## nécessaire, parce que les types de dégâts sont des INDEX là où les états sont des CHAÎNES — la comparaison,
## elle, ne voit que des mots.
## ⚠️ « AUCUN » N'EST PAS UN TYPE : un effet sans type de dégâts ne reçoit pas le mot « aucun », sinon tous les
## sorts sans élément se ressembleraient.
## ⚠️ AUCUN DÉ N'EST CONSOMMÉ ICI : la fonction ne fait que lire une fiche (l'ordre des tirages d'un tour est
## sacré, voir l'avertissement en tête de IaDeMonstre).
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
	# L'ÉTAT QU'IL POSE (le mot est déjà celui du catalogue). ⚠️ UN PAR ÉTAT (5 janv. 2027) : un effet en porte autant
	# qu'il veut, et les mots d'immunité d'une cible couvrent donc chacun d'eux.
	# ⚠️⚠️ ET LA FAMILLE QU'UN EFFET D'IMMUNITÉ NOMMAIT N'EST PLUS AJOUTÉE ICI (7 janv. 2027) : le champ `type_statuts`
	# a été retiré, et son rôle est tenu par `statuts_immunises` — qui, lui, DIT ce que la cible ne peut pas attraper
	# sans se faire passer pour un effet de ce type.
	for etat_de_l_effet in effet.les_etats_infliges():
		_ajouter_un_type(mots, etat_de_l_effet)
	# « SPELL » : la catégorie de la capacité d'origine. Le mot est celui de l'auteur, et il s'écrit tel quel
	# dans une liste de types. (Rien ne déduit « objet » : les bonus d'un objet vivent dans ses effets, et c'est
	# là que le mot s'écrit si l'auteur le veut — voir la note de FicheCapacite.types.)
	# « SPELL » ET « OBJET » : la catégorie de la capacité d'origine. Les deux mots sont ceux de l'auteur, et
	# ils s'écrivent tels quels dans une liste de types (« +2 contre les sorts », « +2 contre les objets ») —
	# voir FicheCapacite.categorie, où « Objet » est la cinquième entrée.
	_ajouter_la_categorie(mots, source)
	return mots


## ⭐⭐⭐⭐⭐ LES TYPES DE TOUT CE QU'UNE CAPACITÉ ENVOIE (13 janv. 2027) — ce que lit le bonus de CA « contre le feu »,
## « contre les sorts » ou « contre le poison » (voir `FicheItem.bonus_classe_armure_contre`). Réunit les types de la
## capacité elle-même, sa CATÉGORIE (« spell »/« objet »), puis, pour chacun de ses effets, ce que `types_de_l_effet`
## en déduit : ses propres types, son type de dégâts, ses états infligés. ⚠️ Une capacité sans effet garde quand même
## ses types et sa catégorie ; une capacité qui en porte plusieurs (un sort qui brûle ET étourdit) les fait tous parler.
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


## LE MOT D'UN TYPE DE DÉGÂTS DANS LA LANGUE DES TYPES (« FEU » → « feu »), ou "" pour `AUCUN` — qui n'est pas un type.
## ⚠️ Une seule lecture pour tout le projet : `types_de_l_effet` et les bonus « contre un type d'effet » d'une arme
## partagent ce mot, et ne peuvent donc pas diverger.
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


## ⭐⭐⭐ LE CRITIQUE EST-IL ANNULÉ PAR LA RÉSISTANCE DE LA CIBLE ? (21 déc. 2026 — demande de l'auteur : « si on
## subit un critique avec 50 % de résistance on a 1 chance sur 2 de prendre un coup normal à la place (ce n'est
## pas une réduction des dégâts mais une "annulation" du critique) »).
##
## Répond OUI quand la cible porte une résistance au critique — objets équipés et effets qui s'appliquent, voir
## `FicheEntite.get_resistance_au_critique` — ET que le d100 du moment tombe dedans. Le critique devient alors un
## coup NORMAL : les dégâts sont recalculés sans le ×1,5, et l'issue n'est plus un critique du tout.
##
## ⚠️ ELLE VIT DANS LE SOCLE, ET LES DEUX SYSTÈMES L'APPELLENT : le d20 au moment du 20 naturel (les armes ET les
## attaques de sort), le d100 quand son multiplicateur est celui du critique. Une règle, un seul chiffre.
##
## ⚠️⚠️ AUCUN DÉ N'EST TIRÉ QUAND LA RÉSISTANCE EST NULLE, et c'est tout l'intérêt : rien ne la porte aujourd'hui,
## donc l'ordre des tirages d'un combat ne bouge pas d'un iota tant que l'auteur n'en donne pas à quelqu'un.
func le_critique_est_annule(cible: FicheEntite) -> bool:
	if cible == null:
		return false
	var resistance: int = cible.get_resistance_au_critique()
	if resistance <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= resistance


## ⭐⭐⭐ CE POUVOIR EST-IL BIENVEILLANT — ce qu'une créature peut se lancer À ELLE-MÊME (16 déc. 2026) ?
## C'est la question des DEUX PREMIÈRES PRIORITÉS de l'IA d'un monstre (le soin et le renfort), qui visent
## sa propre personne : un pouvoir qui soigne EN FAISANT MAL — une morsure vampirique, des DÉGÂTS et un
## SOIN dans la même liste — la blesserait pour la soigner.
##
## ⚠️⚠️ `est_hostile` NE SUFFIT PAS ICI, ET C'EST LE PIÈGE : cette fonction rend FAUX dès qu'un pouvoir
## contient un soin ou un renfort (voir sa première ligne), si bien qu'un remède empoisonné passe pour
## inoffensif. On demande donc autre chose : ne porter AUCUN effet qui nuit.
##
## Les deux refus, et eux seuls :
##   • un effet OFFENSIF (des dégâts, une malédiction — voir `est_offensive`) ou une MISE À MORT
##     (`Effect.EXECUTION`, qui ne porte aucune valeur et échappe donc à `est_offensive`) ;
##   • l'état qu'un effet pose, quand le CATALOGUE dit qu'il nuit (`Statut.positif` faux) — c'est lui qui
##     tranche la polarité d'un état, jamais un nom écrit ici.
##
## ⚠️ La lecture passe par les TROIS listes d'effets (voir `contient_un_effet`) : un pouvoir importé range
## souvent tout ce qu'il fait dans `effets_hit`.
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
			# ⚠️ UN EFFET PEUT EN PORTER PLUSIEURS (5 janv. 2027) : le moindre état nuisible suffit à dire que le
			# pouvoir n'est pas un renfort. C'est la porte de l'effet qui les rend, jamais le champ d'une fiche.
			for etat_de_l_effet in effet.les_etats_infliges():
				var statut := Statuts.get_statut(etat_de_l_effet)
				if statut != null and not statut.positif:
					return false
	return true


## ⭐⭐⭐ CE POUVOIR S'EN PREND-IL AU CAMP D'EN FACE ? — la question que pose l'IA d'un monstre quand elle
## CHOISIT ce qu'elle lance, et ce n'est PAS « est-offensive ».
##
## ⚠️⚠️ POURQUOI LES DEUX EXISTENT : `est_offensive` répond « est-ce une ATTAQUE ? », et elle exige une VALEUR
## — c'est le sens qu'elle a pour la dissimulation (voir `ReglesD100._est_une_attaque`), et il est juste : un
## pouvoir de sommeil ou de mort subite ne frappe personne. Mais l'IA, elle, a besoin d'une autre question,
## parce qu'un pouvoir qui ne frappe pas peut être EXACTEMENT celui qu'un boss doit lancer.
##
## ⚠️⚠️ MESURÉE SUR LE LASHIEC DE L'AUTEUR (16 déc. 2026 : « il n'a utilisé qu'une seule attaque: thunder
## halbert (alors qu'il est censé en avoir d'autres) ») : son `.tres` de monstre est fidèle au classeur, mais
## `est_offensive` ne laissait QUE DEUX de ses cinq pouvoirs à l'IA — « Possession » (Effect → Sleep) et
## « DeathSpell » (Death) ne portent aucune valeur, et ne pouvaient donc JAMAIS sortir, quel que soit le jet.
## Un boss qui ne peut pas lancer sa mort subite n'est pas un boss.
##
## ⚠️ ET IL FAUT QU'IL FASSE QUELQUE CHOSE (voir `_fait_quelque_chose`) : une donnée vide ne doit pas coûter
## son tour à une créature, sans quoi « hostile » deviendrait un mot pour rien.
func est_hostile(cap: FicheCapacite) -> bool:
	if cap == null or est_soin(cap) or est_renfort(cap):
		return false
	if est_offensive(cap):
		return true
	return ActionsDeCombat.le_ciblage_est_hostile(cap.cible) and _fait_quelque_chose(cap)


## Le pouvoir A-T-IL QUELQUE CHOSE À FAIRE ? C'est le garde-fou d'`est_hostile`, et il lit ce que le socle
## connaît des DEUX systèmes : les effets écrits sur la capacité, et l'état qu'elle déclare poser.
## ⚠️ Le d100 le COMPLÈTE de ses colonnes de classeur, qui ne sont pas des effets (voir ReglesD100) : sans
## quoi un pouvoir dont tout le propos vit dans « Paramètres d100 » passerait pour vide.
func _fait_quelque_chose(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	# ⚠️ « ELLE POSE UN ÉTAT » PASSE PAR LA PORTE (5 janv. 2027) : le champ de la fiche n'existe plus, et un état
	# peut aussi bien vivre dans le groupe d100 d'un pouvoir du classeur que dans l'effet qui le porte.
	return not cap.effets.is_empty() or not cap.get_etat_pose().is_empty()


## La capacité porte-t-elle un effet de ce type ? C'est la lecture du d20, et le socle dont le d100
## se sert pour ne rien perdre d'une capacité à qui on aurait écrit un effet à la main.
## ⭐⭐⭐ L'ÉLÉMENT QUI DÉCIDE SI L'ON PEUT TOUCHER CETTE CIBLE — l'élément du JET DE TOUCHE, et NON celui des
## dégâts. Les deux se confondent en d20 (l'attaque passe par la défense de la cible, sans élément), et ce sont donc
## les dégâts qui font foi ici, comme avant. Le d100, lui, a un véritable élément de touche, et le redéfinit
## (voir ReglesD100.element_touche, et ParametresD100 qui explique la colonne « HitElem » du classeur).
func element_touche(_attaquant: FicheEntite, capacite: FicheCapacite = null) -> GameConstants.TypeDegats:
	if capacite == null or capacite.effets.is_empty():
		return GameConstants.TypeDegats.AUCUN
	return capacite.effets[0].type_degats


## ⭐⭐⭐ CETTE CIBLE RÉPOND-ELLE À CE POUVOIR ? — la règle du CLASSEUR, écrite dans ses fonctions de ciblage
## (`GameScripts.bas` : GetDamageTarget, GetStatusTarget, GetDebuffTarget, GetDeathspellTarget) : chacune ne retient
## que les cibles dont `Cells(party, HitElem) >= 0.5`, c'est-à-dire celles qui encaissent AU MOINS LA MOITIÉ. Aucune
## ne vise jamais une créature immunisée — et quand la liste reste vide, l'IA repart à « PowerSelection », donc elle
## essaie un autre pouvoir.
##
## ⚠️⚠️ L'ÉLÉMENT DE TOUCHE, PAS L'ÉLÉMENT DES DÉGÂTS : DeathSpell touche par le BIO alors que son effet est une
## MORT. Lire les dégâts laissait donc l'IA viser une créature insensible au sort — c'est le bug de ciblage signalé
## par l'auteur le 16 déc. 2026 (un DeathSpell lancé sur un personnage immunisé).
##
## ⚠️ AUCUN élément (« None » dans le classeur) veut dire AUCUNE RÉSISTANCE : tout le monde répond, comme le dit
## ParametresD100 (« une créature immunisée au feu reste touchable par un sort de feu »).
func la_cible_repond_au_pouvoir(attaquant: FicheEntite, capacite: FicheCapacite, cible: FicheEntite) -> bool:
	if cible == null:
		return false
	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ (12 janv. 2027) : une capacité dont le `targettype` vise un type précis ne « répond »
	# que sur les créatures de ce type. L'IA des deux écrans lit cette porte avant de gaspiller un tour ; une
	# capacité `ALL` (le défaut) laisse tout le monde passer, comme avant.
	if capacite != null and not capacite.accepte_l_entite(cible):
		return false
	# ⭐⭐⭐ ET ELLE PEUT ÉCARTER LE POUVOIR ENTIER (21 déc. 2026) : une immunité à CETTE capacité, ou aux sorts
	# de ce niveau d'emplacement. C'est la même question que le classeur pose avec ses facteurs — « cette cible
	# répond-elle ? » — et l'IA s'en sert pour essayer autre chose au lieu de gaspiller son tour.
	# ⚠️ Le niveau d'emplacement réellement dépensé n'est pas connu ici : on répond avec celui de la CAPACITÉ
	# (le niveau de base de son sort), ce qui est exact tant que l'IA ne surclasse pas son sort — et elle ne le
	# fait pas.
	if cible.ecarte_la_capacite(capacite, _niveau_d_emplacement_de_base(attaquant, capacite)):
		return false
	var element := element_touche(attaquant, capacite)
	if element == GameConstants.TypeDegats.AUCUN:
		return true
	# ⭐⭐⭐⭐⭐ ET LA CATÉGORIE DE CE QUI FRAPPE ENTRE DANS LE JUGEMENT (7 janv. 2027) : sans elle, l'IA écartait une
	# cible que son pouvoir d'une catégorie supérieure traverse (voir GameConstants.rarete_perce) — elle visait plus
	# bas que son dû. Le juge est ici, et c'est le seul de l'IA : les deux écrans l'appellent par
	# `cibles_du_pouvoir` (voir Combat.calculer_action_ia et le plateau).
	# ⚠️⚠️ ELLE VIENT DE L'ATTAQUANT, PAS DE LA CIBLE : sa CAPACITÉ quand il en lance une, son ARME sinon (voir
	# FicheEntite.categorie_de_l_attaque). Un lanceur absent — la question se pose pourtant sans lui — rend « aucun »,
	# et le jugement redevient exactement celui d'avant.
	var categorie_source := GameConstants.Rarete.AUCUN
	var matiere_source := GameConstants.Matiere.AUCUNE
	if attaquant != null:
		categorie_source = attaquant.categorie_de_l_attaque(capacite)
		# ⭐⭐⭐⭐⭐ ET LA MATIÈRE AVEC (10 janv. 2027) : une lame d'argent traverse ce qu'un sort sans matière ne
		# traverse pas, et l'IA doit le voir comme elle voit la catégorie — même source, même porte.
		matiere_source = attaquant.matiere_de_l_attaque(capacite)
	return cible.get_resistance_totale(element, categorie_source, matiere_source) \
		<= GameConstants.RESISTANCE_QUI_ECARTE_UNE_CIBLE


## Le niveau d'emplacement qu'une capacité coûterait au lanceur, ou -1 quand elle n'en coûte AUCUN (un pouvoir
## du classeur, une arme, un piège) : c'est ce que lit l'immunité aux sorts d'un niveau, qui ne doit arrêter
## que ce qui se paie avec un emplacement (voir FicheEntite.ecarte_la_capacite).
func _niveau_d_emplacement_de_base(attaquant: FicheEntite, capacite: FicheCapacite) -> int:
	if attaquant == null or capacite == null:
		return -1
	if attaquant.get_cout_effectif(capacite) != GameConstants.AbilityCost.SLOT:
		return -1
	return maxi(0, capacite.niveau_slot)


func contient_un_effet(cap: FicheCapacite, type_recherche: GameConstants.Effect) -> bool:
	if cap == null:
		return false
	# ⚠️⚠️ LES TROIS LISTES, ET PAS SEULEMENT LA PREMIÈRE (16 déc. 2026, mesuré sur la « Regeneration »
	# du Dark Lord de l'auteur : son effet — « récupère 10 PV par tour » — vit dans `effets_hit`, la
	# liste de ce qui tombe QUAND LE COUP PORTE). Jugé sur les seuls `effets`, ce pouvoir était
	# « ni soin, ni renfort, ni hostile » : l'IA ne pouvait JAMAIS le lancer, et le journal le
	# disait — « « Regeneration » ne peut pas partir d'ici ».
	# ⚠️ CETTE LECTURE NE TIRE AUCUN DÉ : elle ne fait que comparer des types, donc l'ordre des
	# tirages d'un tour ne bouge pas d'un iota.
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


## UN TEST DE COMPÉTENCE (perception, désamorçage, crochetage...) contre une difficulté cible.
##
## Chaque système a le sien, et c'est tout l'intérêt : le d20 lance 1d20 + modificateur de
## caractéristique + bonus de compétence contre le DD (voir ReglesD20.resoudre_competence),
## le d100 convertit les mêmes bonus en seuil de pourcentage (ReglesD100).
##
## `passif = true` demande le CHECK PASSIF : pas de dé, le SCORE passif du personnage affronte
## la même difficulté. C'est ainsi qu'un groupe « remarque » quelque chose en marchant, sans
## lancer les dés à chaque pas.
##
## CONTRAT : aucun effet de bord, et rien d'écrit dans la partie — l'appelant lit `reussi`.
## L'interface de base ne sait rien faire : un système doit l'implémenter.
func resoudre_competence(_entite: FicheEntite, _competence: String, _difficulte: int, _passif: bool = false) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.valide = false
	return resultat


## ⭐⭐ UNE CARACTÉRISTIQUE PURE, CONTRE UNE DIFFICULTÉ — le frère de `resoudre_competence`, un cran plus bas.
##
## ⚠️ LA DIFFÉRENCE EST TOUT : une compétence AJOUTE son bonus de compétence (`get_bonus_competence`) et se
## joue sur la caractéristique que le catalogue lui donne ; une caractéristique pure ne prend RIEN d'autre que
## son modificateur. Desceller une tombe est une affaire de FORCE, pas d'athlétisme : celui qui veut la forcer
## n'a pas à être doué — il doit être fort.
##
## Demande de l'auteur, 10 déc. 2026 : « ajouter un champ caractéristique un champ compétence et un champ
## difficulté. Répondre oui à la question testera la capacité ou la compétence réglée ». Le lieu qui ne règle
## qu'une caractéristique passe donc par ici ; le même appel sert les deux, et c'est le système qui sait
## comment (voir ReglesD20 et ReglesD100).
##
## CONTRAT : aucun effet de bord, rien d'écrit dans la partie — l'appelant lit `reussi`.
## L'interface de base ne sait rien faire : un système doit l'implémenter.
func resoudre_caracteristique(_entite: FicheEntite, _caracteristique: GameConstants.Abilities, _difficulte: int) -> ResultatCompetence:
	var resultat := ResultatCompetence.new()
	resultat.valide = false
	return resultat


## ==============================================================================
## QUI, DANS UN CAMP, PORTE UNE COMPÉTENCE — le meilleur et le moins bon
## ==============================================================================

## ⭐⭐ LE MEILLEUR SCORE PASSIF D'UN CAMP sur une compétence : le guetteur du groupe (sa Perception), celui
## qu'on envoie repérer. Les MORTS ne comptent pas, et un camp vide vaut 0.
##
## ⚠️ C'est le SCORE PASSIF qui est demandé (`resoudre_competence(…, passif = true)`), donc SANS DÉ et stable :
## la surprise d'un combat ne doit pas dépendre de deux hasards, seulement de son 1d20 (voir ReglesD20).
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


## ⭐⭐ LE MOINS BON SCORE PASSIF D'UN CAMP sur une compétence — celui qui TRAHIT la troupe : la Discrétion des
## adversaires se lit sur le plus maladroit d'entre eux, pas sur leur chef (« moins bon membre des
## adversaires », demande de l'auteur, 10 déc. 2026).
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


## Le score passif d'UNE entité sur une compétence : demandé au SYSTÈME (voir `resoudre_competence`), jamais
## recalculé ici — c'est ce qui fait que le meilleur repéreur d'un groupe d100 et celui d'un groupe d20 se
## désignent de la même façon, chacun selon ses règles. 0 quand il n'y a rien à mesurer.
func get_score_competence(entite: FicheEntite, competence: String) -> int:
	if entite == null:
		return 0
	var verdict := resoudre_competence(entite, competence, 0, true)
	return verdict.total if verdict.valide else 0


## ⭐ LES EFFETS QU'UNE CAPACITÉ PRODUIT HORS COMBAT (au camp du donjon, dans la fiche de
## personnage) : ceux que sa fiche déclare, tout simplement.
##
## ⚠️ Le d100 ne les écrit PAS dans sa capacité : il les fait d'une VALEUR et d'un TYPE, lus dans ses
## colonnes au moment de les jouer (voir ParametresD100.effet_du_classeur). C'est pourquoi cette
## méthode existe : l'écran demande « quels effets ? » au SYSTÈME, exactement comme le combat le fait
## pour un coup, et n'a donc pas à savoir lequel des deux il parle.
func effets_hors_combat(_lanceur: FicheEntite, _cible: FicheEntite, cap: FicheCapacite) -> Array[EffetCapacite]:
	if cap == null:
		return [] as Array[EffetCapacite]
	return cap.effets


## ⭐⭐⭐⚠️⚠️ C'EST LE SYSTÈME QUI DÉCIDE, ET PLUS LE MODE (21 déc. 2026, décision de l'auteur : « il faut qu'on fasse
## comme ça dans l'enum, appelle le système "SRPG" », et « on peut très bien utiliser le plateau et les cartes en d20 »).
##
## Ce qui a changé, et pourquoi : le mode STRATÉGIQUE imposait SA classe de règles (`ReglesStrategiques`) du seul fait
## qu'il était là — un mode disait donc COMMENT LE MONDE MARCHE, alors qu'un mode ne dit que COMMENT SE JOUE UNE
## BATAILLE. Les deux axes sont maintenant séparés : le plateau, son écran, son déploiement et ses quantités suivent le
## MODE ; les formules suivent le SYSTÈME. Un jeu d20 peut donc jouer sur le plateau avec ses propres règles, et le jeu
## SRPG emporte ses quatre règles où qu'il se batte.
##
## ⚠️ `mode` RESTE DANS LA SIGNATURE : les appelants le passent (`GameState.get_regles`), et il n'est simplement plus
## consulté ici. Le jour où un MODE changera vraiment une formule, c'est à cette ligne que ça se lira.
##
## ⚠️ Et un système inconnu retombe sur le d20, comme avant.
@warning_ignore("unused_parameter")
static func pour_systeme(systeme: GameConstants.SystemeRegles, mode: int = -1) -> ReglesCombat:
	match systeme:
		GameConstants.SystemeRegles.D100:
			return ReglesD100.new()
		GameConstants.SystemeRegles.SRPG:
			return ReglesStrategiques.new()
		_:
			return ReglesD20.new()


## LA SAUVEGARDE PROPRE À UN EFFET (voir EffetCapacite.sauvegarde) : la cible tente d'échapper à
## CET effet, pas à la capacité entière — c'est ainsi que le VBA fonctionne, et une même capacité
## peut donc passer ses dégâts pendant que son effet de statut est annulé. Rend true quand la
## cible résiste.
##
## Chaque système a la sienne : le d20 compare `1d20 + sa sauvegarde` à la difficulté, le d100
## ajoute `Fix(caractéristique / 4)` à un 1d100 et le compare à un seuil (le DoSavingThrow du VBA,
## 70 par défaut). C'est ICI que le moteur appelle, jamais une formule recopiée dans un écran.
##
## L'interface rend false — « pas de résistance » est le comportement sûr : un système qui n'a pas
## ce concept ne fait rien échouer en silence.
func jet_de_sauvegarde_d_effet(_cible: FicheEntite, _effet: EffetCapacite, _difficulte: int,
		_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> bool:
	return false


## ⭐⭐⭐ LE DÉTAIL D'UN JET DE SAUVEGARDE (16 déc. 2026, demande de l'auteur : « j'aimerais avoir le détail
## des jets de sauvegarde également en d20 (un peu comme les effets secondaires du d100) »).
##
## ⚠️⚠️ LE JOURNAL NE RELANCE RIEN : il recopie ce que la RÈGLE a mesuré UNE fois. C'est la règle du projet
## depuis l'effet secondaire du d100 (voir `ReglesD100.details_effet_secondaire`), et c'est ce qui protège
## l'ORDRE DES DÉS — un second tirage donnerait à la cible une seconde chance de résister.
##
## Rend : `a_sauvegarde` (cet effet en demande-t-il une ?), `tire` (un dé a-t-il été lancé), `jet` (le d20),
## `valeur` (le total de la sauvegarde de la fiche, HORS dé), `dd`, `stat` (le nom de la sauvegarde) et
## `reussi`. ⚠️ Le dé et le total restent SÉPARÉS : c'est ce qui permet d'écrire « Jet 14 | Vigueur 5 |
## DD 12 », la forme que le d20 lit partout ailleurs (voir `JournalDeCombat.detail_de_la_sauvegarde`).
##
## ⚠️ LA BASE NE SAUVEGARDE RIEN : un système qui n'a pas cette mécanique — le d100 juge ses effets
## autrement, par son « effet secondaire » — laisse `a_sauvegarde` faux, et le journal ne dit donc rien de
## plus qu'avant. Seul le d20 la surcharge.
##
## ⚠️ `source` EST LA CAPACITÉ D'OÙ VIENT L'EFFET, quand l'appelant la connaît : le d20 s'en sert pour les
## BONUS CONDITIONNELS (les types d'un effet se lisent aussi sur sa capacité — voir `types_de_l_effet`). La
## base l'ignore, et elle est facultative pour que rien ne casse chez ceux qui ne l'ont pas.
func details_jet_de_sauvegarde(_cible: FicheEntite, _effet: EffetCapacite, difficulte: int,
		_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> Dictionary:
	return {
		"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
		"dd": difficulte, "stat": "", "reussi": false,
	}


## ⭐ UN ÉCHEC QUI N'EST PAS CUISANT : le test a raté, mais de si peu que RIEN ne se déclenche. C'est
## la règle du DÉSAMORÇAGE (voir `Piege.desamorcer`) — rater un mécanisme de deux points ne doit pas
## faire sauter la dalle sous les pieds de celui qui s'y est mis.
##
## ⚠️ LA MARGE APPARTIENT AU SYSTÈME : « cinq points » n'ont pas le même sens en d20 (cinq faces d'un
## dé de vingt) qu'en d100 (un quart de l'échelle des pour centaines). Chacun déclare donc la sienne,
## et la base est IMPITOYABLE : un système qui n'a pas ce concept ne surprend personne.
## ⚠️ Un test INVALIDE (personne, compétence inconnue) n'est pas un échec : rien n'a été joué, donc
## rien ne se déclenche.
func a_echoue_de_loin(resultat: ResultatCompetence) -> bool:
	if resultat == null or not resultat.valide:
		return false
	return not resultat.reussi


## RÉSISTANCE MAGIQUE : la cible peut résister entièrement, AVANT même qu'on lance l'attaque.
## Rend true quand elle résiste — et une cible qui résiste n'est pas attaquée du tout.
##
## Vaut pour les DEUX systèmes : un tirage de pourcentage contre la RM de la cible (RM 25 = 25 %).
## `mr_modifier` vient de la capacité : la valeur de la cible est ajustée pour ce pouvoir SEUL
## (« RM − mr_modifier »), sans jamais modifier sa fiche. Un modificateur positif rend le pouvoir
## plus difficile à résister — il peut transpercer une RM de 100 %. Au-delà de 100 la cible
## résiste toujours, en dessous de 0 jamais : le calcul n'est pas borné, c'est voulu.
func resister_par_rm(defenseur: FicheEntite, mr_modifier: int = 0) -> bool:
	if defenseur == null:
		return false
	var rm_effective := defenseur.get_stat_totale("mr") - mr_modifier
	return DiceUtils.random_int(1, 100) <= rm_effective


## ⭐⭐⭐ RÉSISTANCE MAGIQUE AUX ÉTATS — le SECOND chiffre « MagicResist% » du bestiaire de Wizardry V
## (voir FicheEntite.statuts_resistance). C'est la sœur de `resister_par_rm`, et la distinction est
## celle que l'auteur a expliquée :
##
##   • `mr` (juste au-dessus) : les sorts qui FRAPPENT, ceux qui enlèvent des PV — Halito, Tiltowait ;
##   • celle-ci : les sorts qui INFLIGENT un état subi, sans dégâts — Katino (sommeil), Bolatu
##     (pétrification), Makanito (mort subite), un drain.
##
## Rend true quand la cible RÉSISTE — et un état résisté n'est pas posé du tout. C'est un tirage de
## pourcentage, comme la RM, et la valeur n'est donc PAS bornée : au-delà de 100 la cible résiste
## toujours, en dessous de 0 jamais.
##
## ⭐⭐ LES DEUX RÉPONSES QUI VIVENT ICI, ET NULLE PART AILLEURS :
##   • UN ÉTAT FAVORABLE NE SE RÉSISTE PAS (`Statut.positif` : une bénédiction, un renfort, une
##     potion). C'est le CATALOGUE qui le dit — sa pastille verte —, donc il n'y a rien à régler sur
##     les capacités, et un allié qui vous bénit ne se heurte jamais à votre résistance ;
##   • UNE VALEUR NULLE NE CONSOMME AUCUN DÉ. « 0 = je ne résiste rien » doit être gratuit : sans ce
##     retour avant le tirage, chaque état posé décalerait la suite des dés d'un combat, et les mêmes
##     parties ne se rejoueraient plus pareil (Tests/test_ordre_des_des en est le garde-fou).
##
## ⚠️ La question ne se pose que pour un état qui VIENT D'UN EFFET SUBI : c'est l'appelant qui le
## déclare (voir FicheEntite.appliquer_statut, argument `resistible`), sans quoi une créature
## résisterait à sa propre mort ou à l'intrigue que son patron lui repose.
##
## ⚠️⚠️ STATIQUE À DESSEIN, comme `mitiger`, et pour la même raison : l'état tombe aussi HORS d'un
## combat — un piège, un événement de route, une embuscade au camp — où aucun système de règles n'est
## instancié. Le point de passage des états doit donc pouvoir tirer sans qu'on lui prête un système.
static func resister_aux_statuts(defenseur: FicheEntite, statut: Statut) -> bool:
	if defenseur == null or statut == null or statut.positif:
		return false
	var chances := defenseur.get_stat_totale("statuts_resistance")
	if chances <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= chances


## LA DISSIMULATION (le « concealment » des anciennes éditions) : AVANT tout jet d'attaque, un
## tirage de pourcentage contre la valeur de la cible — et quand il passe, l'attaque est un RATÉ
## AUTOMATIQUE : le dé de touche n'est jamais lancé.
##
## Vaut pour les DEUX systèmes, comme la RM dont elle est le pendant OFFENSIF (la RM annule un sort,
## la dissimulation fait rater un coup), et se tire toujours au d100 puisque la valeur est un
## pourcentage.
##
## ⚠️ Le pourcentage est BORNÉ à 0..100, contrairement à la RM : au-delà de 100 il n'y a plus rien
## à cacher, et une valeur négative ne doit pas non plus être offerte au hasard.
##
## ⚠️ C'est à l'APPELANT de ne poser la question que pour une attaque QUI FAIT UN JET : chaque
## système l'appelle là où il lance son dé de touche (ReglesD20.resoudre_attaque_contre,
## ReglesD100.resoudre_capacite) et jamais pour une capacité `no_attack`.
##
## ⭐ Comme la RM juste au-dessus, elle se lit en TOTAL (FicheEntite.get_stat_totale) : le champ de
## la fiche en est la BASE, et les objets équipés (la cape qui déplace l'image), les ÉTATS — « Flou »
## 20 %, « Dissimulation » 50 % — et les dons passifs s'y ajoutent. Deux renforts sur une même
## valeur ne se cumulent donc pas, c'est le meilleur qui compte.
func dissimule(defenseur: FicheEntite) -> bool:
	if defenseur == null:
		return false
	var chances := clampi(defenseur.get_stat_totale("dissimulation"), 0, 100)
	if chances <= 0:
		return false
	return DiceUtils.random_int(1, 100) <= chances


## RÉSISTANCE AUX SORTS (le « spell resistance » du d20) : l'attaquant oppose son niveau et sa
## pénétration de sorts à la RM du défenseur. Rend true quand la cible résiste.
##
## ⚠️ L'interface ne sait rien faire et rend false : c'est un concept du d20, et le d100 n'a pas
## de seconde résistance — son `resister_par_rm` EST sa résistance. Même contrat que les autres
## méthodes du système : le moteur appelle, le système décide.
func resister_par_sr(_attaquant: FicheEntite, _defenseur: FicheEntite, _penetration_de_sorts: int = 0) -> bool:
	return false


## LA MITIGATION. Une seule échelle pour résister et absorber : la résistance, en pourcentage.
##
##  • RÉSISTANCE > 100 % — la cible ABSORBE. Le dépassement est la part des dégâts BRUTS qu'elle
##    récupère en PV : à 150 %, la moitié des dégâts rend des PV, à 200 %, la totalité. Elle ne
##    subit AUCUN dégât, et la RÉDUCTION EST IGNORÉE — elle n'aurait rien à réduire. C'est
##    l'absorption du classeur d'origine : le Ghoul et la Momie sont à 200 % sur deux types, donc
##    la nécromancie les nourrit.
##
##  • SINON — l'absorption EXPLICITE de la fiche d'abord, prise sur les dégâts bruts (celle d'un
##    bouclier absorbeur, d'une race élémentaire), PUIS la réduction fixe, PUIS la résistance au
##    pourcentage : sur 100 dégâts avec 10 de réduction et 50 % de résistance, (100 − 10) × 50 %
##    = 45.
##
## LA MITIGATION, en un seul endroit, pour les deux systèmes.
##
## Une seule grandeur défensive par type : la RÉSISTANCE. Sa valeur se lit sur trois plages —
## négative elle aggrave, jusqu'à 100 % elle réduit, au-delà la cible SE NOURRIT de l'élément :
## l'excédent des dégâts BRUTS devient des PV rendus et rien ne l'atteint (la réduction n'a
## alors rien à réduire).
##
## C'est cette lecture qui remplace l'ancienne « absorption » : une absorption de 50 % EST une
## résistance de 150 % (mêmes soins, mêmes dégâts encaissés). FicheEntite convertit en
## conséquence les effets qui s'appellent encore « absorption » (100 + la valeur).
##
## STATIQUE à dessein : un effet qui dure (le poison d'un tour) doit subir la même
## mitigation qu'un coup d'épée, alors même qu'aucun écran de combat ni aucun système de
## règles n'est instancié — voir FicheEntite.traiter_debut_tour(), Voyage.appliquer_evenement()
## et Piege.declencher(). Un appel `maRegle.resoudre_defenses(...)` continue de marcher.
##
## Renvoie AUSSI les PV que l'élément nourrit : la cible peut en sortir grandie.
## ⭐⭐⭐⭐⭐ `categorie_de_la_source` EST LA CATÉGORIE DE CE QUI FRAPPE (7 janv. 2027 — voir `GameConstants.Rarete`) :
## elle descend TELLE QUELLE aux deux juges de la cible — `FicheEntite.est_immunise_au_type_de_degats` et
## `FicheEntite.get_resistance_totale` — qui, seuls, savent quelle protection elle traverse (voir
## `GameConstants.rarete_perce`, la règle, écrite une fois).
## ⚠️⚠️ LE DÉFAUT (AUCUN) LAISSE TOUT INCHANGÉ, et c'est ce que tous les appelants qui ne se prononcent pas — un
## piège, un événement de voyage, un effet par tour sans catégorie — continuent de passer : rien de ce qui existe
## aujourd'hui ne change de comportement.
## ⭐⭐⭐⭐⭐ `matiere_de_la_source` EST LA MATIÈRE DE CE QUI FRAPPE (10 janv. 2027 — voir `GameConstants.Matiere`) : le
## SECOND axe, à côté de la catégorie, et il descend jusqu'aux MÊMES deux juges. Une protection qui nomme les deux
## exige les deux (`GameConstants.protection_percee`) ; le défaut AUCUNE ne change rien à ce qui existe.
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

	# ⭐⭐⭐ L'IMMUNITÉ EN PREMIER, AVANT TOUT LE RESTE (21 déc. 2026) : elle est ABSOLUE — ni réduction, ni
	# résistance, ni absorption. C'est ce qui la distingue d'une résistance de 100 %, qui laisse l'absorption
	# parler (une peau de flammes à +50 transforme bien 150 % en PV rendus) : une créature insensible au feu ne
	# se nourrit pas du feu.
	if cible.est_immunise_au_type_de_degats(type_degat, categorie_de_la_source, matiere_de_la_source):
		resultat.immunise = true
		return resultat

	var resistance := cible.get_resistance_totale(type_degat, categorie_de_la_source, matiere_de_la_source)
	if resistance > 100:
		resultat.soins = floori(brut * (resistance - 100) / 100.0)
		resultat.degats = 0
		return resultat

	# ⭐⭐⭐⭐⭐ ET LA RÉDUCTION SE FRANCHIT AUSSI (7 janv. 2027) : la « DR n » d'une fiche s'ouvre à partir du niveau
	# qu'annonce son `drlevel` (voir FicheEntite.get_reduction_totale et FicheEntite.drlevel) — c'est le « DR n/magie »
	# des blocs de statistiques, et la catégorie de la source est la même que celle qui perce les résistances.
	var apres_reduction := maxi(
		0, brut - cible.get_reduction_totale(type_degat, categorie_de_la_source, matiere_de_la_source))
	resultat.degats = maxi(0, floori(apres_reduction * (1.0 - (resistance / 100.0))))
	return resultat


## La même chose, appelable sur une instance : c'est le point d'entrée des écrans, et le
## seul que peut redéfinir un système de règles (une méthode statique, elle, ne se
## surcharge pas).
## `categorie_de_la_source` : la catégorie de ce qui frappe, et le défaut ne se prononce pas (voir `mitiger`).
func resoudre_defenses(
	degats: int,
	type_degat: GameConstants.TypeDegats,
	cible: FicheEntite,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> ResultatDefenses:
	return mitiger(degats, type_degat, cible, categorie_de_la_source, matiere_de_la_source)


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
