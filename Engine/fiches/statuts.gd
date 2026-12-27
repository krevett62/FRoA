class_name Statuts
extends RefCounted

## CATALOGUE DES ÉTATS DU JEU : Sommeil, Poison, Paralysie, Défense, Hâte, Sceau…
##
## ⭐ **UNE SEULE LISTE, POUR LES DEUX SYSTÈMES** : chaque entrée déclare son `etat`
## (`GameConstants.States`, le vocabulaire commun) et l'identifiant de l'entrée CANONIQUE d'une
## famille EST ce nom-là, en minuscules — ses variantes s'appellent librement et suivent. Le d100
## en utilise moins que le d20, mais il les nomme pareil — ce sont les MÉCANIQUES qui changent
## d'un système à l'autre, jamais le vocabulaire. Un test vérifie cette correspondance.
##
## ⭐ LE CATALOGUE VIT EN RESSOURCES, PAS EN CODE : un `.tres` par état dans
## `res://Resources/Statuts/`, écrit dans l'inspecteur comme un objet ou une classe — et autant de
## VARIANTES qu'on veut par famille (« disease », puis « disease_con », puis « disease_dex ») sans
## toucher à une ligne de code. Ce fichier-ci garde la MÉCANIQUE (charger, trier, retrouver,
## interroger) et l'ancienne liste de données EN COMMENTAIRE, pour l'histoire du projet.
##
## Un état se décrit avec des `EffetCapacite`, donc un état ne contient aucune formule : il
## déclare, et le moteur applique.
##
## Ce qu'un personnage a *en ce moment* n'est PAS ici : c'est `FicheEntite.etats_actifs`,
## où chaque entrée porte l'identifiant de son statut.
##
## ⚠️ Un état PEUT n'avoir aucun effet : c'est alors une RÈGLE (Charmé, Confus, Aveugle, un
## état de script) plutôt qu'un modificateur de statistique. L'entrée existe quand même, et
## c'est elle qui porte le nom, la durée et les drapeaux — voir `FicheEntite.ajouter_etat`.
##
## ⚠️ Ce que dit le CLASSEUR d'origine (mesuré dans Docs/VBA) là où c'est écrit :
##   · `PARALYSIS` : jet de sauvegarde **Constitution contre 80** au début de chaque tour,
##     et NE se dissipe PAS en fin de combat (ArenaCombat.frm:467).
##   · `ASLEEP` : jet **Mental contre 70** à chaque tour, et se dissipe en fin de combat ;
##   · `DEFENSE`, `SEALED`, `STATE_SCRIPT_*` : retirés en fin de combat (SpecificFunctions.bas:552) ;
##   · `POISON` : des dégâts à chaque round — le classeur les calcule sur le NIVEAU de la victime
##     (`1 + Fix(niveau / 4)`), le moteur les prend à la FORCE DU POISON (la formule de l'état,
##     que la source peut remplacer) ;
##   · `DEFENSE` : les dégâts de PV sont multipliés par `DEFENSE_FACTOR` (0,75) ;
##   · l'immunité est testée AVANT de poser l'état (SpecificFunctions.bas:532).

static var _statuts: Array[Statut] = []
static var _par_id: Dictionary = {}
static var _construit: bool = false

## ⭐ LE DOSSIER DU CATALOGUE : c'est de là que viennent les états, maintenant. Un `.tres` par état
## (`disease.tres`, `poison.tres`…), et autant de variantes qu'on veut tant qu'elles déclarent leur
## famille. Le nom du fichier n'importe pas — c'est `Statut.id` qui fait foi.
## ⭐⭐⭐ L'ÉTAT QUE POSE UN EFFET DU CLASSEUR — ses colonnes 16 (« Target », l'action principale) et 22
## (« EffType », le second effet), toutes deux dans `GameConstants.EffetDuClasseur`, traduites dans le
## vocabulaire des états du catalogue. La correspondance vit ICI, avec les identifiants : le moteur ne
## compare donc jamais un mot du classeur.
##
## ⚠️ Deux membres n'y figurent pas, et c'est voulu : `AUCUN` ne pose rien, et `SOIGNER_TOUT`
## (« Cure status ») ne pose pas un état — il les LÈVE TOUS (voir `FicheCapacite.get_statuts_a_lever`).
## Les autres sont les identifiants des fichiers de `Resources/Statuts` : « disease » est celui de
## `disease_for.tres`, le catalogue portant deux variantes de maladie sous ce mot.
const ETAT_DE_L_EFFET_DU_CLASSEUR := {
	GameConstants.EffetDuClasseur.POISON: "poison",
	GameConstants.EffetDuClasseur.MALADIE: "disease",
	GameConstants.EffetDuClasseur.PARALYSIE: "paralysis",
	GameConstants.EffetDuClasseur.SOMMEIL: "sleep",
	GameConstants.EffetDuClasseur.SCEAUX: "sealed",
}


## L'identifiant de l'état que cet effet du classeur POSE — ou une chaîne VIDE quand il n'en pose aucun,
## ce qui est le cas de `AUCUN` et de `SOIGNER_TOUT` (celui-là lève, il ne pose pas).
static func id_de_l_effet_du_classeur(effet: GameConstants.EffetDuClasseur) -> String:
	return str(ETAT_DE_L_EFFET_DU_CLASSEUR.get(effet, ""))


## ⭐⭐⭐ L'IDENTIFIANT DU CATALOGUE D'UN ÉTAT DE `GameConstants.States` — le seul enum des états, celui
## qui porte ceux des DEUX systèmes (l'auteur : « il inclut ceux du d20 donc il est plus conséquent mais
## néanmoins l'ensemble des statuts du classeur sont dedans aussi »).
##
## ⚠️⚠️ AUCUNE TABLE À TENIR : les membres sont nommés exactement comme les identifiants du catalogue,
## en minuscules (`POISON` → « poison », `SEALED` → « sealed », `DISEASE` → « disease »). On s'en sert
## donc directement — et `existe` garantit qu'un membre sans fichier (un état prévu, ou `NONE`) ne
## produit rien plutôt qu'un identifiant fantôme.
static func id_du_statut(etat: GameConstants.States) -> String:
	if etat == GameConstants.States.NONE:
		return ""
	var noms := GameConstants.States.keys()
	if etat < 0 or etat >= noms.size():
		return ""
	var identifiant := str(noms[etat]).to_lower()
	return identifiant if existe(identifiant) else ""


const DOSSIER_STATUTS := "res://Resources/Statuts"


## ==============================================================================
## TOUT LE CATALOGUE
## ==============================================================================

static func _construire() -> void:
	if _construit:
		return
	_statuts.clear()
	_par_id.clear()

	# ⭐ LE CATALOGUE SE LIT DANS `res://Resources/Statuts/` : un `.tres` par état, écrit dans
	# l'inspecteur. Autant de variantes qu'on veut par famille, sans toucher au code.
	# ⚠️ Le bloc de données d'origine reste PLUS BAS, EN COMMENTAIRE : c'est l'histoire du projet,
	# pas la source du jeu. Le jour où une entrée disparaît du dossier, c'est là qu'on la relit.
	_charger_le_dossier()
	_construit = true

	# --- ÉTATS FAVORABLES ---
# ==============================================================================
# ⚠️ GARDÉ POUR MÉMOIRE — LE CATALOGUE TEL QU'IL ÉTAIT ÉCRIT EN CODE
# ==============================================================================
# Le catalogue vit maintenant dans `res://Resources/Statuts/` (un .tres par état, écrit dans
# l'inspecteur, autant de variantes qu'on veut par famille). Ce qui suit est l'ORIGINE : la
# liste de données telle qu'elle a été écrite à la main, gardée telle quelle pour l'histoire du
# projet. Rien de tout ceci n'est lu par le jeu — mais si une entrée disparaît du dossier, c'est
# ici qu'on la relit. Les fonctions `_creer`, `_effet` et `_ajouter`, plus bas, sont TOUJOURS
# vivantes : c'est par elles que les tests fabriquent un état sur mesure.
#
# Pour la réactiver : décommenter, et `_charger_le_dossier()` n'aura plus qu'à être ignoré
# (mais les deux sources porteraient alors le MÊME identifiant — n'en garder qu'une).
# ==============================================================================
# 	_ajouter(_creer("blessing", "Bénédiction", "BEN", GameConstants.States.BLESSING, true,
# 		"Une faveur divine : on encaisse et on frappe mieux.", 10, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "1"),
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ALL_STATS, "1"),
# 		]))
# 	_ajouter(_creer("haste", "Hâte", "HAT", GameConstants.States.HASTE, true,
# 		"Le temps s'accélère : on agit avant les autres, et une ACTION SUPPLÉMENTAIRE par tour "
# 		+ "(en d20, la fin de l'effet laisse une fatigue de 50).", 6, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DEX, "2"),
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2"),
# 		]))
# 	_ajouter(_creer("shield", "Bouclier", "BOU", GameConstants.States.SHIELD, true,
# 		"Une barrière invisible absorbe les coups.", 8, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "4"),
# 		]))
# 	_ajouter(_creer("regeneration", "Régénération", "REG", GameConstants.States.REGENERATION, true,
# 		"Les chairs se referment d'elles-mêmes, tour après tour.", 6, [
# 			_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "1d3", true),
# 		]))
# 	_ajouter(_creer("stoneskin", "Peau de pierre", "PDP", GameConstants.States.STONESKIN, true,
# 		"Un épiderme minéral émousse les armes physiques.", 10, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DR, "25"),
# 		]))
# 	_ajouter(_creer("flameskin", "Peau de flammes", "FLM", GameConstants.States.FLAMESKIN, true,
# 		"Le feu ne blesse plus, il nourrit.", 8, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ABSORPTION, "50"),
# 		]))
	# ⭐ LA DISSIMULATION, en deux degrés : c'est le pendant OFFENSIF de la résistance à la magie
	# (la RM annule un sort, elle fait rater un coup — voir ReglesCombat.dissimule). Ils visent la
	# MÊME valeur, et deux renforts sur une même valeur ne se cumulent jamais : le meilleur compte,
	# donc Flou et Dissimulation ensemble valent 50 % (voir _gagnant_des_non_cumulables).
# 	_ajouter(_creer("blur", "Flou", "FLU", GameConstants.States.BLUR, true,
# 		"La silhouette se brouille : une attaque sur cinq se perd avant même que le dé soit lancé.", 5, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DISSIMULATION, "20"),
# 		]))
# 	_ajouter(_creer("concealed", "Dissimulation", "DIS", GameConstants.States.CONCEALED, true,
# 		"On ne distingue plus qu'une ombre : une attaque sur deux passe à côté sans être jetée.", 5, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DISSIMULATION, "50"),
# 		]))
# 	_ajouter(_creer("rage", "Rage", "RAG", GameConstants.States.RAGE, true,
# 		"Une fureur qui donne de la force et retire toute prudence.", 5, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.FOR, "4"),
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.AC, "2"),
# 		]))
	# Le mode DÉFENSE : le classeur en fait un ÉTAT (ApplyStatus(i, DEFENSE)), posé par l'action
	# « Defense », et il est retiré au DÉBUT DE CHAQUE ROUND — d'où la durée d'un tour.
	# En d20 il donne +2 aux défenses ; en d100, c'est une RÈGLE (les dégâts de PV × 0,75), donc
	# l'effet ci-dessous ne pèse que sur la classe d'armure et ne gêne pas l'autre système.
# 	_ajouter(_creer("defense", "Défense", "DEF", GameConstants.States.DEFENSE, true,
# 		"On se garde : en d20 +2 aux défenses, et dans les deux systèmes les dégâts subis sont "
# 		+ "réduits jusqu'au début du prochain tour.", 1, [
# 			_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2"),
# 		], { "temporaire": true }))
# 
	# --- ÉTATS SUBIS QUI RONGENT ---
	# Le POISON du classeur : des dégâts à chaque round. Sa FORCE est portée par la formule, que
	# la source remplace quand elle en a une (« poison_strength ») ; 1d3 est la valeur par défaut.
# 	_ajouter(_creer("poison", "Poison", "POI", GameConstants.States.POISON, false,
# 		"Le venin ronge lentement : à chaque tour, il inflige la force du poison.", 6, [
# 			_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1d3", true,
# 				GameConstants.TypeDegats.POISON),
# 		]))
	# ONGOING remplace les anciens « brûlure » et « saignement » : c'est le MÊME mécanisme (des
	# dégâts à chaque tour) mais c'est l'ÉLÉMENT qui change tout — une morsure glaciale, un
	# saignement, une flamme qui s'accroche. La source fournit sa formule et son élément ; à
	# défaut, 1d3 sans élément. Plusieurs ONGOING de sources différentes coexistent.
# 	_ajouter(_creer("ongoing", "Dégâts continus", "DGC", GameConstants.States.ONGOING, false,
# 		"Ça continue de faire mal : à chaque tour, des dégâts de l'élément de la source "
# 		+ "(une morsure glaciale, un saignement…).", 5, [
# 			_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1d3", true),
# 		]))
	# ⭐ LA MALADIE RONGE AU LIEU DE FRAPPER — ELLE SE COMPTE EN HEURES, PAS EN TOURS, ET ELLE LAISSE
	# RESPIRER. Là où le poison inflige des dégâts À CHAQUE ROUND, elle retire des points d'une
	# caractéristique toutes les six heures : elle ne tue donc pas en quelques minutes, il faut des
	# jours (ici trois). Le mal s'installe : l'entrée de l'état s'épaissit du tic (voir
	# FicheEntite._tic_d_un_etat), et ce qui est perdu le reste tant que la maladie dure — un soin
	# rend tout d'un coup.
	# ⭐ `resiste_au_tic` : à chaque tic, la victime joue une sauvegarde de Vigueur contre 14. Un
	# succès ANNULE CE TIC — elle ne ronge pas pendant ces six heures — mais ne la soigne pas : il
	# faut un remède. (Dans une partie en d100, c'est `jet_seuil` qui compte, en POURCENTAGE — le
	# même champ, l'autre échelle — et la caractéristique par défaut est la Constitution.)
	# ⚠️ Une caractéristique tombée à ZÉRO tue (FicheEntite.verifier_mort_par_les_caracteristiques) :
	# une maladie non soignée finit donc par emporter sa victime, c'est voulu.
# 	_ajouter(_creer("disease", "Maladie", "MAL", GameConstants.States.DISEASE, false,
# 		"Une fièvre qui ronge les forces : toutes les 6 heures, elle retire 1d3 de Force — et ce "
# 		+ "qui est perdu le reste tant qu'elle dure (trois jours). Une sauvegarde de Vigueur contre "
# 		+ "14 peut annuler le tic de la période, mais ne la soigne pas. Une caractéristique tombée "
# 		+ "à zéro emporte la victime : soignez-la avant.", 6, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "1d3", true),
# 		], {
# 			"periode_heures": 6.0,
# 			"duree_heures": 72.0,
# 			"resiste_au_tic": true,
# 			"jet_sauvegarde": GameConstants.TypeSauvegarde.VIGUEUR,
# 			"jet_seuil": 14,
# 		}))
# 
	# ⭐ UNE SECONDE MALADIE — et la preuve qu'une VARIANTE ne coûte qu'une ligne : ronge la
	# CONSTITUTION là où « disease » ronge la Force, et plus lentement. ⚠️ Elle déclare la MÊME famille
	# d'énuméré (`States.DISEASE`) : l'énuméré dit ce dont il s'agit (le vocabulaire du classeur), il
	# n'y a pas une entrée par réglage — sinon chaque maladie écrite demanderait de toucher au code des
	# constantes. Un test l'exige : une variante vient APRÈS son aînée canonique (`disease`), dont
	# l'identifiant est le nom de la famille en minuscules.
# 	_ajouter(_creer("disease_con", "Maladie de constitution", "MAL", GameConstants.States.DISEASE, false,
# 		"Une fièvre qui ronge la constitution : toutes les 12 heures, elle retire 1d2 de "
# 		+ "Constitution — et ce qui est perdu le reste tant qu'elle dure (trois jours). Une "
# 		+ "sauvegarde de Vigueur contre 16 peut annuler le tic de la période, mais ne la soigne "
# 		+ "pas. Une caractéristique tombée à zéro emporte la victime : soignez-la avant.", 12, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.CON, "1d2", true),
# 		], {
# 			"periode_heures": 12.0,
# 			"duree_heures": 72.0,
# 			"resiste_au_tic": true,
# 			"jet_sauvegarde": GameConstants.TypeSauvegarde.VIGUEUR,
# 			"jet_seuil": 16,
# 		}))
# 
	# --- ÉTATS QUI EMPÊCHENT D'AGIR ---
	# Le classeur ne retire JAMAIS une paralysie en fin de combat (RemoveTemporaryStatus ne la
	# touche pas) : elle dure jusqu'à ce qu'un « Curepara » la lève — d'où PERMANENT.
# 	_ajouter(_creer("paralysis", "Paralysie", "PAR", GameConstants.States.PARALYSIS, false,
# 		"Les membres ne répondent plus. En d100, un jet de Constitution contre 80 au début de "
# 		+ "chaque tour en libère ; en d20, la cible offre l'avantage à ses attaquants.", 3, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ALL_STATS, "3"),
# 		], {
# 			"bloque_action": true,
# 			"duree": GameConstants.EffectDuration.PERMANENT,
# 			"jet_stat": "constitution",
# 			"jet_seuil": 80,
# 			"jet_sauvegarde": GameConstants.TypeSauvegarde.VIGUEUR,
# 		}))
	# Le sommeil : jet de Mental contre 70 à chaque tour, et il se dissipe en fin de combat.
# 	_ajouter(_creer("sleep", "Sommeil", "SOM", GameConstants.States.SLEEP, false,
# 		"Un sommeil magique : la garde s'effondre. En d100, un jet de Mental contre 70 au début de "
# 		+ "chaque tour réveille ; l'état s'efface à la fin du combat.", 4, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.AC, "4"),
# 		], {
# 			"bloque_action": true,
# 			"temporaire": true,
# 			"duree": GameConstants.EffectDuration.PERMANENT,
# 			"jet_stat": "mental",
# 			"jet_seuil": 70,
# 			"jet_sauvegarde": GameConstants.TypeSauvegarde.VOLONTE,
# 		}))
	# L'étourdissement s'arrête TOUT SEUL au tour suivant (là où la paralysie demande un jet).
# 	_ajouter(_creer("stun", "Étourdissement", "ETO", GameConstants.States.STUN, false,
# 		"Le coup a sonné : on vacille sans pouvoir réagir, et ça passe au tour suivant.", 1, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.AC, "2"),
# 		], { "bloque_action": true, "temporaire": true }))
	# Une PIERRE : hors du combat, comme un mort (le classeur compte le retrait du combat).
# 	_ajouter(_creer("petrified", "Pétrifié", "PET", GameConstants.States.PETRIFIED, false,
# 		"Changé en pierre : retiré du combat, il ne peut ni agir ni être blessé.", 3, [],
# 		{ "bloque_action": true, "duree": GameConstants.EffectDuration.PERMANENT }))
# 
	# --- ÉTATS QUI CHANGENT QUI COMMANDE LE PERSONNAGE ---
# 	_ajouter(_creer("confused", "Confusion", "CFU", GameConstants.States.CONFUSED, false,
# 		"L'esprit s'embrouille : l'action part au hasard, et peut viser un allié.", 3, [],
# 		{ "temporaire": true }))
# 	_ajouter(_creer("charmed", "Charme", "CHA", GameConstants.States.CHARMED, false,
# 		"Le combattant passe du côté de l'ennemi : c'est l'adversaire qui choisit ses actions.", 5,
# 		[]))
# 
	# --- ÉTATS SUBIS « DOUX » ---
# 	_ajouter(_creer("fear", "Peur", "PEU", GameConstants.States.FEAR, false,
# 		"La terreur fait trembler la main et la volonté.", 5, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ALL_SAVES, "2"),
# 		]))
# 	_ajouter(_creer("weaken", "Affaiblissement", "AFF", GameConstants.States.WEAKEN, false,
# 		"Les forces quittent les muscles.", 6, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ALL_STATS, "2"),
# 		]))
# 	_ajouter(_creer("curse", "Malédiction", "MAL", GameConstants.States.CURSE, false,
# 		"Un mauvais sort qui pèse sur tout.", 8, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ALL_STATS, "1"),
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ALL_SAVES, "1"),
# 		]))
	# Le SEAL du classeur (« Seals ») : il ferme la magie. C'est un DRAPEAU qui le fait
	# (comme bloque_action fait la paralysie), mais il porte aussi un effet, parce qu'un état
	# n'existe qu'à travers ses effets : la puissance magique de la victime tombe à rien.
# 	_ajouter(_creer("sealed", "Sceau", "SCE", GameConstants.States.SEALED, false,
# 		"La magie ne passe plus : les capacités qui coûtent du mana refusent de partir. Retiré à la "
# 		+ "fin du combat.", 5, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.MAGIE, "99"),
# 		], { "bloque_magie": true, "temporaire": true }))
# 	_ajouter(_creer("slow", "Lenteur", "LEN", GameConstants.States.SLOW, false,
# 		"Le temps se traîne : −5 en initiative, et une seule attaque par tour même pour qui en "
# 		+ "porte davantage. La Hâte et la Lenteur s'annulent.", 5, [
# 			_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.INITIATIVE, "5"),
# 		]))
# 	_ajouter(_creer("blind", "Aveuglement", "AVE", GameConstants.States.BLIND, false,
# 		"On frappe à l'aveugle : l'attaquant lance son dé avec DÉSAVANTAGE.", 5, []))
# 
	# --- ÉTATS DE SCRIPT ET DE FIN ---
	# Les deux états libres du classeur (STATE_SCRIPT_1 / 2) : ils servent à écrire un
	# comportement unique pour un ennemi (un boss, une énigme) sans toucher au moteur.
# 	_ajouter(_creer("state_script_1", "État de script 1", "S1", GameConstants.States.STATE_SCRIPT_1,
# 		false, "Libre : sert à scripter un comportement unique (retiré en fin de combat).", 5, [],
# 		{ "temporaire": true }))
# 	_ajouter(_creer("state_script_2", "État de script 2", "S2", GameConstants.States.STATE_SCRIPT_2,
# 		false, "Libre : sert à scripter un comportement unique (retiré en fin de combat).", 5, [],
# 		{ "temporaire": true }))
	# La MORT, dans le moteur, c'est « PV ≤ 0 » (voir FicheEntite.est_vivant) : cet état est ce
	# qui la NOMME, pour l'affichage et pour les capacités qui visent un mort
	# (`FicheCapacite.cible_les_morts`, le P_DEAD du classeur). Le VBA efface d'ailleurs tous les
	# états d'un personnage qui tombe (ArenaCombat.frm:486).
# 	_ajouter(_creer("dead", "Mort", "MOR", GameConstants.States.DEAD, false,
# 		"Tombé au combat : seules les capacités qui visent un mort peuvent encore le choisir.", 1,
# 		[], { "duree": GameConstants.EffectDuration.PERMANENT, "reserve_aux_morts": true }))
	# Les CENDRES : le corps est perdu, il faut un souhait ou un miracle au temple. Rien à coder
	# côté combat — c'est une porte de scénario, et c'est l'état qui la porte.
# 	_ajouter(_creer("ashes", "Cendres", "CEN", GameConstants.States.ASHES, false,
# 		"Il ne reste que des cendres : seule une intervention divine peut le ramener.", 1, [],
# 		{ "duree": GameConstants.EffectDuration.PERMANENT, "reserve_aux_morts": true }))
# 
# 	_construit = true
# 
# 
## ==============================================================================
## LECTURE
## ==============================================================================

static func get_tous() -> Array[Statut]:
	_construire()
	return _statuts


static func get_positifs() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if statut.positif:
			liste.append(statut)
	return liste


static func get_negatifs() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if not statut.positif:
			liste.append(statut)
	return liste


## Définition d'un état, ou null s'il n'est pas au catalogue.
static func get_statut(id: String) -> Statut:
	_construire()
	return _par_id.get(id)


static func existe(id: String) -> bool:
	return get_statut(id) != null


## L'état du catalogue qui porte cette entrée de `GameConstants.States`.
## C'est le pont entre le vocabulaire commun et le catalogue jouable.
static func get_par_etat(etat: GameConstants.States) -> Statut:
	_construire()
	for statut in _statuts:
		if statut.etat == etat:
			return statut
	return null


## Nom de l'état, ou l'identifiant brut s'il n'est pas au catalogue (un état posé par une
## capacité peut porter n'importe quel nom : on ne veut pas d'un « Inconnu » à l'écran).
static func get_nom(id: String) -> String:
	var statut := get_statut(id)
	return statut.nom if statut != null else id


static func get_sigle(id: String) -> String:
	var statut := get_statut(id)
	return statut.sigle if statut != null else id.substr(0, mini(3, id.length())).to_upper()


## Tous les identifiants, dans l'ordre du catalogue (favorables puis subis).
static func get_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for statut in get_tous():
		ids.append(statut.id)
	return ids


## ⭐⭐⭐⭐⭐ LES IDENTIFIANTS QUI VIENNENT DE FICHIERS — ceux que `Resources/Statuts` porte, dans l'ordre du catalogue.
##
## ⚠️⚠️ POURQUOI CE N'EST PAS `get_ids()` : LE CATALOGUE PEUT GRANDIR EN COURS DE ROUTE. Les essais du projet fabriquent
## des états sur mesure en passant par `_ajouter` (voir `Tests/test_statuts.gd`, « un état de fabrique… il ne vit que dans
## le processus de test »), et ces états-là sont alors DANS le catalogue, sans qu'aucun `.tres` ne les porte.
##
## ⭐ Or ce qu'un MENU doit proposer, c'est ce qui est ÉCRIT — le catalogue que l'auteur édite —, et eux seuls portent
## leur chemin (`Statut.resource_path`, vide pour un état fabriqué en code). C'est cette liste-là que compare
## `get_vocabulaire_des_types_d_effet`, donc l'essai du vocabulaire ne tombe pas parce qu'un autre essai a fabriqué un
## état au passage.
static func get_ids_des_fichiers() -> PackedStringArray:
	var ids := PackedStringArray()
	for statut in get_tous():
		if statut != null and not statut.resource_path.is_empty():
			ids.append(statut.id)
	return ids


## ⭐⭐⭐⭐⭐ LE VOCABULAIRE QUE DOIVENT PORTER LES CHAMPS `types` (25 déc. 2026 — question de l'auteur : « on ne peut pas
## faire ça comme les types d'armes? Certes c'est plus chiant […] mais en l'état actuel, l'édition dans l'inspecteur est
## impossible pour certains types du coup (pas de statuts) »).
##
## C'EST LE SEUL ENDROIT QUI RÉUNIT LES DEUX MOITIÉS : celle du CODE (`GameConstants.TYPES_D_EFFET`, les types de dégâts
## et les deux mots de catégorie que le moteur pose lui-même) et celle des DONNÉES (les identifiants d'états de
## `Resources/Statuts`). C'est le catalogue qui sait ce qu'il porte, donc c'est lui qui rend l'union.
##
## ⚠️⚠️ ELLE NE COMPLÈTE AUCUN MENU TOUTE SEULE, MAIS C'EST ELLE QUE LES MENUS DEMANDENT : c'est chaque fiche qui
## appelle, dans son `_validate_property` (voir `MenusDeLInspecteur`) — et pour que l'inspecteur l'appelle, la fiche doit
## être `@tool`.
##
## ⭐⭐⭐⭐⭐ ET C'EST MESURÉ, DANS LES DEUX SENS, LE 25 DÉC. 2026 : sans `@tool`, la tentative donnait bien les soixante-deux
## mots HORS ÉDITEUR, mais l'inspecteur ne les voyait jamais (le moteur ne construit pas d'instance d'un script sans
## `@tool`) — les champs recopiaient donc la liste à la main. ⭐ L'essai fait ensuite sur `EffetCapacite` a tranché
## l'inverse (l'auteur : « Le @tool fonctionne! ») : les SIX champs qui portent ce vocabulaire (les trois `types` —
## `FicheCapacite`, `EffetCapacite.types`, `EffetCapacite.types_vises` — et les trois dictionnaires de bonus d'une classe,
## d'une race et d'un objet) demandent maintenant ce que rend cette fonction, et plus rien n'est recopié nulle part.
## ⚠️ `Tests/test_types_d_effet.gd` éprouve depuis le MÉCANISME — chaque fiche est-elle encore `@tool` et branchée sur
## cette fonction ?
##
## ⚠️ L'ORDRE : les mots du moteur d'abord (dans l'ordre de la constante), puis les identifiants du catalogue dans SON
## ordre — c'est celui des six menus, et l'éditeur de données s'en sert pour poser son titre séparateur. ⚠️ Et SANS
## DOUBLON : « poison » est un type de dégâts ET un état, il ne compte qu'une fois.
static func get_vocabulaire_des_types_d_effet() -> Array[String]:
	var mots: Array[String] = []
	for mot in GameConstants.TYPES_D_EFFET:
		mots.append(mot)
	# ⚠️ LES ÉTATS ÉCRITS, PAS TOUT LE CATALOGUE DU MOMENT : un état fabriqué par un essai n'a rien à faire dans un menu
	# (voir `get_ids_des_fichiers`, qui dit comment les deux se distinguent).
	for id in get_ids_des_fichiers():
		if not mots.has(str(id)):
			mots.append(str(id))
	return mots


## ⭐⭐⭐ UNE LISTE DE TYPES, ÉCRITE POUR UNE PHRASE : chaque mot par son NOM quand le catalogue le connaît
## (« fear » → « Peur »), TEL QUEL sinon (un type de dégâts — « feu » —, un mot libre — « spell »). C'est la règle
## déjà employée pour les immunités d'une race (`get_nom`).
static func get_noms_des_types(types: Array[String]) -> String:
	var noms := PackedStringArray()
	for mot in types:
		noms.append(get_nom(str(mot)))
	return ", ".join(noms)


## ⭐⭐⭐ LA PHRASE D'UN BONUS DE SAUVEGARDE CONDITIONNEL (25 déc. 2026) : « +2 contre Peur », ou « +2 contre poison ·
## -1 contre feu » quand il vise PLUSIEURS types — c'est le même vocabulaire qu'au moment du jet, chaque montant portant
## son propre SIGNE (un nombre négatif est un malus, et c'est ce qui permet d'avoir un bonus sur un type et un malus sur
## un autre). Vide quand le dictionnaire est vide : c'est ainsi qu'une classe ou une race qui ne dit rien n'ajoute AUCUNE
## ligne à son résumé.
##
## ⚠️ ELLE EST ICI, ET PAS DANS LES TROIS FICHES, PARCE QUE C'EST LE VOCABULAIRE DES TYPES QUI EST EN JEU : la CLASSE, la
## RACE et l'OBJET portent le MÊME champ (`bonus_sauvegarde_contre`, un dictionnaire { type : montant }) et doivent donc
## écrire la MÊME phrase — un seul endroit à corriger si l'auteur veut la lire autrement.
static func formater_le_bonus_contre(bonus: Dictionary) -> String:
	var morceaux := PackedStringArray()
	for cle in bonus.keys():
		var montant := int(bonus[cle])
		if montant == 0:
			continue
		morceaux.append(
			"%s contre %s" % [GameConstants.formater_modificateur(montant), get_nom(str(cle))]
		)
	return " · ".join(morceaux)


## ⭐⭐⭐⭐ LES MOTS QU'UN BONUS DE SAUVEGARDE PEUT VISER, ET CE SONT LES CLÉS DE SON DICTIONNAIRE : tout le vocabulaire
## des types (les mots du moteur PUIS les états écrits), ET LE MOT QUI VEUT DIRE « TOUS LES TYPES ».
##
## ⚠️ IL EXISTE PARCE QUE L'ANCIENNE FORME — un montant seul et une liste de types — SAVAIT DIRE « +2 contre tout » (une
## liste VIDE), et qu'un dictionnaire ne le sait plus : c'est donc une CLÉ, `{ "tout": 2 }`, et elle doit se proposer
## comme les autres, sans quoi l'auteur devrait la taper de mémoire.
static func get_vocabulaire_du_bonus_de_sauvegarde() -> Array[String]:
	var mots := get_vocabulaire_des_types_d_effet()
	mots.append(GameConstants.MOT_DE_TOUS_LES_TYPES)
	return mots


## ⭐⭐⭐⭐ LE VOCABULAIRE DES LEVÉES D'ÉTATS : les catégories que le CODE connaît déjà (`GameConstants.CATEGORIE_BOOST`,
## `CATEGORIE_CURSE`…) PUIS celles que l'auteur a posées sur ses états (`Statut.categorie` — « maladie », « type_a »…),
## dans l'ordre du catalogue.
##
## C'est ce que proposent les DEUX champs qui parlent cette langue : `EffetCapacite.categories_dispel` (ce qu'une levée
## sait viser) et `Statut.categorie` (ce qu'un état EST). ⚠️ Un mot nouveau s'écrit donc sur les ÉTATS d'abord, et il
## apparaît ensuite dans les deux menus — c'est `Tests/test_menus_des_etats.gd` qui le dit si l'un des deux dérive.
static func get_categories_de_levee() -> Array[String]:
	var mots: Array[String] = []
	for mot in GameConstants.get_categories_connues():
		mots.append(str(mot))
	# ⭐⭐⭐⭐ TROISIÈME SOURCE : LES FAMILLES QUE LE JEU CONNAÎT D'AVANCE (26 déc. 2026) — la liste que l'auteur remplit
	# pour ajouter des catégories SANS qu'aucun état ne les porte encore (voir `GameConstants.CATEGORIES_DE_LEVEE`).
	# ⚠️ C'est ce qui répond à « comment je rajoute des éléments dans la liste ? » : ici, ou sur un état.
	for mot in GameConstants.CATEGORIES_DE_LEVEE:
		if not mots.has(mot):
			mots.append(mot)
	# ⚠️ LES ÉTATS ÉCRITS, PAS TOUT LE CATALOGUE DU MOMENT : un état fabriqué par un essai n'a rien à faire dans un menu
	# (voir `get_ids_des_fichiers`) — la règle est la même que pour le vocabulaire des types.
	for id in get_ids_des_fichiers():
		var statut: Statut = get_statut(str(id))
		if statut == null:
			continue
		var categorie: String = statut.categorie.strip_edges()
		if not categorie.is_empty() and not mots.has(categorie):
			mots.append(categorie)
	return mots


## Ceux qui empêchent d'agir (Paralysie, Sommeil, Étourdissement, Pétrifié).
static func get_bloquants() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if statut.bloque_action:
			liste.append(statut)
	return liste


## Ceux qui ferment la magie (le Sceau) : les capacités payantes ne partent plus.
static func get_bloquants_de_magie() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if statut.bloque_magie:
			liste.append(statut)
	return liste


## Ceux qui se dissipent à la FIN DU COMBAT (le RemoveTemporaryStatus du classeur) : c'est
## l'écran de combat qui les retire quand la bataille se termine.
static func get_temporaires() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if statut.temporaire:
			liste.append(statut)
	return liste


## Vrai si l'état ne se dissipe jamais tout seul (une paralysie, une pétrification, la mort).
static func est_permanent(id: String) -> bool:
	var statut := get_statut(id)
	return statut != null and statut.duree == GameConstants.EffectDuration.PERMANENT


## ⭐ Ceux qu'un VIVANT ne peut pas porter : la Mort et les Cendres. Une capacité qui lève « tout
## sauf ce qui appartient aux morts » (`FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS`) s'appuie sur
## cette liste plutôt que de nommer ces états en dur — en ajouter un se ferait donc ici, et
## nulle part ailleurs.
static func get_reserves_aux_morts() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if statut.reserve_aux_morts:
			liste.append(statut)
	return liste


## ⭐⭐⭐⭐⭐ CEUX QU'UN POUVOIR NE PEUT PLUS ATTEINDRE (7 janv. 2027 — demande de l'auteur : « attention target dead
## ok pour destroyed et dead mais pas ashes ») : la Mort et la Destruction n'attendent qu'un soin ou un réveil, les
## Cendres n'attendent que le temple.
##
## ⚠️ Le catalogue le dit (`Statut.relevable_par_un_pouvoir`), donc en basculer un se fait dans son `.tres`, et nulle
## part ailleurs — et c'est cette liste que lit `FicheEntite.est_relevable_par_un_pouvoir`, au ciblage.
static func get_etats_hors_de_portee_des_pouvoirs() -> Array[Statut]:
	var liste: Array[Statut] = []
	for statut in get_tous():
		if not statut.relevable_par_un_pouvoir:
			liste.append(statut)
	return liste


## Le pendant à un seul identifiant, pour juger un état au passage (un état inconnu du catalogue
## n'est jamais « réservé aux morts »).
static func est_reserve_aux_morts(id: String) -> bool:
	var statut := get_statut(id)
	return statut != null and statut.reserve_aux_morts


## ⭐⭐⭐ CET ÉTAT ACCEPTE-T-IL D'ÊTRE LEVÉ ? C'est la promesse de `Statut.dispellable`, lue au même titre
## qu'un Dispel : « non » veut dire NON, y compris pour la sentinelle la plus large (« * », « Cure status »,
## la SolDew). Sans ce lecteur, la levée par les REMÈDES ne consultait pas le marquage, et vidaient la
## fiche de sa mémoire d'IA — les deux `STATE_SCRIPT` du classeur et l'Intrigue qui protège les deux
## premières formes du Profound Darkness.
##
## ⚠️ Un état absent du catalogue est levable : c'est un état fabriqué en code, et c'est son EFFET qui
## décide (`EffetCapacite.dispellable`, voir Fatigue) — jamais cette fonction seule.
static func est_dissipable(id: String) -> bool:
	var statut := get_statut(id)
	return statut == null or statut.dispellable


## ⭐⭐⭐ CET ÉTAT DEMANDE-T-IL QU'ON LE NOMME POUR LE LEVER ? C'est la promesse de
## `Statut.dispellable_seulement_si_nomme`, et elle est lue par les DEUX portes de levée : les Dispel
## (`FicheEntite.dissiper_les_etats`) et les remèdes (`FicheCapacite.get_statuts_a_lever`).
##
## ⭐ L'INTÉRÊT : un état comme le DRAIN DE NIVEAU accepte d'être levé — une potion rare ou un sort
## peuvent le faire — mais refuse de tomber sur un Dispel universel, une sentinelle « tout » ou un
## remède qui guérit l'ensemble. Il faut écrire son nom, et c'est ce qui en fait une perte qu'on
## répare exprès.
##
## ⚠️ Un état absent du catalogue n'exige rien : c'est un état fabriqué en code, et c'est son effet
## qui décide — le même partage des rôles que `est_dissipable`.
static func exige_un_ciblage(id: String) -> bool:
	var statut := get_statut(id)
	return statut != null and statut.dispellable_seulement_si_nomme


## ==============================================================================
## FABRICATION (outils internes)
## ==============================================================================

## ⭐ LE CHARGEMENT DU DOSSIER — c'est LUI le catalogue, maintenant. Chaque `.tres` de
## `res://Resources/Statuts/` est un état ; le fichier s'écrit dans l'inspecteur, et le nom du
## fichier n'a aucune importance (c'est `Statut.id` qui compte).
##
## ⚠️ L'ORDRE COMPTE : la canonique d'une famille passe AVANT ses variantes — c'est elle que
## `get_par_etat` rend, et c'est dans cet ordre que le codex affiche. On trie donc ici au lieu de
## compter sur l'ordre du dossier, qui est alphabétique.
##
## ⚠️ Un dossier vide est une ERREUR, pas un catalogue vide : sans état, le poison ne ferait rien
## et le jeu serait faux en silence.
static func _charger_le_dossier() -> void:
	var dossier := DirAccess.open(DOSSIER_STATUTS)
	if dossier == null:
		push_error("Catalogue des états introuvable : %s" % DOSSIER_STATUTS)
		return
	var charges: Array[Statut] = []
	# ⚠️⚠️ ON PASSE PAR LE LISTER DE `FileUtils`, ET PLUS PAR UN FILTRE « .tres » (18 déc. 2026) : dans un
	# build, Godot range `poison.tres` sous `poison.tres.remap` (mesuré sur un paquet réel) — un
	# `ends_with(".tres")` ne trouvait donc RIEN, et le jeu partait sans un seul état. C'est le même piège
	# que les classes et les races, et le même remède.
	for chemin in FileUtils.get_files_in_dir(DOSSIER_STATUTS, ["tres"]):
		var statut := load(chemin) as Statut
		if statut == null:
			push_error("État illisible : %s" % chemin)
		else:
			charges.append(statut)
	if charges.is_empty():
		push_error("Catalogue des états vide : aucun .tres dans %s" % DOSSIER_STATUTS)
		return
	charges.sort_custom(func(a: Statut, b: Statut) -> bool: return _cle_de_tri(a) < _cle_de_tri(b))
	for statut in charges:
		_ajouter(statut)


## La clé de rangement d'un état — c'est elle qui rend au catalogue l'ORDRE qu'il avait quand il
## était écrit à la main, maintenant que le dossier n'en donne aucun :
##   1. les états FAVORABLES d'abord — c'est l'ordre du codex (voir get_ids) ;
##   2. puis la FAMILLE, pour que les variantes d'une même maladie se suivent ;
##   3. puis la canonique avant ses variantes — c'est elle que `get_par_etat` rend ;
##   4. puis l'identifiant, pour que deux états sans autre lien soient rangés toujours pareil.
static func _cle_de_tri(statut: Statut) -> String:
	var famille := str(GameConstants.States.keys()[statut.etat]).to_lower()
	return "%d/%s/%d/%s" % [
		0 if statut.positif else 1,
		famille,
		0 if statut.id == famille else 1,
		statut.id,
	]


static func _ajouter(statut: Statut) -> void:
	if statut == null or statut.id.is_empty():
		return
	_statuts.append(statut)
	_par_id[statut.id] = statut


## ⚠️ Les drapeaux rares passent par `options` (un dictionnaire) plutôt que par une file de
## booléens : à la lecture d'un appel, `{ "bloque_action": true, "temporaire": true }` dit ce
## qu'il fait, alors que quatre `true` à la suite ne diraient rien.
##
## ⭐ FORME DE `options` — toutes les clés sont FACULTATIVES (une clé absente veut dire « je ne dis
## rien » et la valeur par défaut s'applique) :
##    • « bloque_action »     : bool — l'état empêche d'agir ;
##    • « bloque_magie »      : bool — il empêche de lancer des sorts ;
##    • « temporaire »        : bool — il ne survit pas à la fin de la rencontre ;
##    • « reserve_aux_morts » : bool — il ne se pose que sur un mort-vivant ;
##    • « duree »             : GameConstants.EffectDuration — l'unité de sa durée (ROUNDS…);
##    • « jet_stat »          : String — la caractéristique du jet qui le fait tomber (vide = aucun) ;
##    • « jet_seuil »         : int — le seuil de ce jet ;
##    • « jet_sauvegarde »    : GameConstants.TypeSauvegarde — son type de sauvegarde ;
##    • ⭐ « resiste_au_tic » : bool — le jet ci-dessus est joué À CHAQUE TIC : une réussite annule
##                              le tic de la période, sans lever l'état (une maladie ne se soigne
##                              pas avec un bon jet — elle vous laisse seulement respirer) ;
##    • ⭐ « periode_heures »  : float — le RYTHME d'un effet qui se déclenche (0 = chaque tour de
##                              combat) : « 6 » pour une maladie qui ronge toutes les six heures ;
##    • ⭐ « duree_heures »    : float — sa DURÉE sur l'horloge de ville (0 = en tours de combat) :
##                              « 72 » pour une maladie de trois jours.
static func _creer(id: String, nom: String, sigle: String, etat: GameConstants.States, positif: bool,
		description: String, duree: int, effets: Array[EffetCapacite],
		options: Dictionary = {}) -> Statut:
	var statut := Statut.new()
	statut.id = id
	statut.nom = nom
	statut.sigle = sigle
	statut.etat = etat
	statut.positif = positif
	statut.description = description
	statut.duree_tours = duree
	statut.effets = effets
	statut.bloque_action = options.get("bloque_action", false)
	statut.bloque_magie = options.get("bloque_magie", false)
	statut.temporaire = options.get("temporaire", false)
	statut.reserve_aux_morts = options.get("reserve_aux_morts", false)
	statut.duree = options.get("duree", GameConstants.EffectDuration.ROUNDS)
	statut.jet_stat = options.get("jet_stat", "")
	statut.jet_seuil = options.get("jet_seuil", 0)
	statut.jet_sauvegarde = options.get("jet_sauvegarde", GameConstants.TypeSauvegarde.AUCUNE)
	statut.resiste_au_tic = options.get("resiste_au_tic", false)
	statut.periode_heures = float(options.get("periode_heures", 0.0))
	statut.duree_heures = float(options.get("duree_heures", 0.0))
	return statut


static func _effet(type: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String,
		chaque_tour: bool = false,
		element: GameConstants.TypeDegats = GameConstants.TypeDegats.CONTONDANT) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible
	effet.formule = formule
	effet.type_degats = element
	effet.declencher_chaque_tour = chaque_tour
	return effet
