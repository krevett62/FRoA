class_name Charge

## LA CHARGE : ce qu'un personnage porte, et ce que ça lui coûte.
##
## CHAQUE SYSTÈME COMPTE À SA FAÇON, derrière la même règle :
##   • d20 — le POIDS en kilos (`get_poids_total()` : le sac ET l'équipement), sans peine jusqu'à 2,5 fois
##     sa Force (voir GameConstants.CHARGE_D20_ENCOMBRE) ;
##   • d100 — le NOMBRE D'OBJETS du sac, l'équipement NON compté (`inventaire.size()`, un objet équipé
##     SORT du sac, voir FicheEntite.equiper_item), 8 objets (CHARGE_D100_ENCOMBRE) ; le classeur
##     d'origine ne donne aucun poids (ses 164 objets pèsent tous 1,0 kg).
##
## Les seuils sont dans GameConstants, en haut du fichier ; ici il n'y a que la LECTURE. Les PALIERS
## (données, voir `PalierCharge`) se déclenchent sur le RATIO charge / seuil : 1.0 = encombré,
## `get_ratio_surcharge()` = surchargé (2.0 en d20, 1,875 en d100). Les malus sont des états CURSE de
## source « Charge » posés par `rafraichir()` : ils se retrouvent dans `get_stat_totale()`.

## Le nom donné aux états posés par la charge : c'est par lui qu'on les retire quand le palier change
## (d'où l'idempotence : jamais deux paliers à la fois).
const SOURCE: String = "Charge"

static var _paliers: Array[PalierCharge] = []
## Les paliers sont reconstruits quand le système change : leur malus est écrit dans l'échelle du système
## en cours (2 en d20, 10 en d100). Une partie ne change pas de système en cours de route, un test si.
static var _systeme_des_paliers: int = -1


## ==============================================================================
## LES PALIERS (données)
## ==============================================================================

static func get_paliers() -> Array[PalierCharge]:
	# LE SRPG NE S'ENCOMBRE PAS : il n'a qu'un palier, franchement léger — aucun malus ne peut en sortir,
	# aucun pas n'est bloqué — et ses deux seuils valent ZÉRO, ce qui veut dire « aucune limite » (voir
	# get_ratio). Sa seule règle de sac est INVENTAIRE_MAX_SRPG, que la fiche affiche.
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.SRPG:
		var sans_encombrement: Array[PalierCharge] = [
			_creer(0.0, Traduction.texte("COMMON_LEGERE_TEXT"), Traduction.texte("CHARGE_PALIERS_TEXT_AUCUN_ENCOMBREMENT")),
		]
		return sans_encombrement
	if _paliers.is_empty() or _systeme_des_paliers != int(GameState.systeme_de_regles):
		_systeme_des_paliers = int(GameState.systeme_de_regles)
		_paliers = [
			_creer(0.0, Traduction.texte("COMMON_LEGERE_TEXT"), Traduction.texte("CHARGE_PALIERS_TEXT_RIEN_TROP")),
			_creer(1.0, Traduction.texte("CHARGE_PALIERS_TEXT_ENCOMBRE"),
				Traduction.texte("CHARGE_PALIERS_TEXT_CHARGE_PESE"),
				_malus(GameConstants.get_malus_encombrement()), false, GameConstants.FATIGUE_ENCOMBRE),
			_creer(get_ratio_surcharge(), Traduction.texte("CHARGE_PALIERS_TEXT_SURCHARGE"),
				Traduction.texte("CHARGE_PALIERS_TEXT_FAUT_DELESTER"),
				_malus(GameConstants.get_malus_surcharge()), true, GameConstants.FATIGUE_ENCOMBRE),
		]
	return _paliers


static func _creer(ratio: float, nom: String, description: String,
		effets: Array[EffetCapacite] = [], bloque_le_pas: bool = false,
		multiplicateur_fatigue: float = 1.0) -> PalierCharge:
	var palier := PalierCharge.new()
	palier.ratio = ratio
	palier.nom = nom
	palier.description = description
	palier.effets = effets
	palier.bloque_le_pas = bloque_le_pas
	palier.multiplicateur_fatigue = multiplicateur_fatigue
	return palier


## Les malus d'un palier : l'ATTAQUE et LA DÉFENSE DU SYSTÈME EN COURS, dans son échelle (2 en d20,
## 10 en d100). En d100 la défense est sa « Déf » du classeur ; en d20 c'est la CA, qui se lit sous
## `classe_armure` (voir FicheEntite.get_stat_totale).
##
## JAMAIS `ALL_STATS`, ni aucune caractéristique : l'encombrement ne gêne que l'attaque et la défense, et
## un malus touchant la FORCE abaisserait le seuil, ce qui ferait monter le ratio et renforcerait le
## malus. Les deux paliers ont chacun la leur : `valeur` arrive en paramètre. La marche plus chère du
## chargé se règle dans GameConstants.FATIGUE_ENCOMBRE.
static func _malus(valeur: int) -> Array[EffetCapacite]:
	var effets: Array[EffetCapacite] = []
	for cible in [GameConstants.EffectTarget.ATTAQUE, _cible_de_defense()]:
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.CURSE
		effet.cible_stat = cible
		effet.formule = str(valeur)
		# Un palier est une condition, pas un sort (même ligne dans Fatigue._malus) : sans PERMANENT, la
		# durée par défaut (0) le faisait poser pour un seul tour et le journal annonçait sa dissipation à
		# chaque tour. Le palier n'a qu'un seul écrivain, `rafraichir`, qui remplace l'ancien quand la
		# charge change.
		effet.duree_type = GameConstants.EffectDuration.PERMANENT
		effets.append(effet)
	return effets


## La défense du système en cours : la CA en d20, la « Déf » du classeur en d100. La CA du d20 se calcule
## sous `classe_armure` (voir FicheEntite.get_stat_totale).
static func _cible_de_defense() -> GameConstants.EffectTarget:
	# Le SRPG vise la « Déf » comme le d100 (sa feuille affiche les mêmes valeurs dérivées), jamais la CA
	# qu'il n'a pas. Aucun palier ne s'y applique aujourd'hui, mais un palier ajouté demain doit trouver
	# la bonne statistique.
	if get_systeme() != GameConstants.SystemeRegles.D20:
		return GameConstants.EffectTarget.DEFENSE
	return GameConstants.EffectTarget.AC


## ==============================================================================
## LIRE LA CHARGE
## ==============================================================================

## Le système de la partie EN COURS : c'est lui qui décide de ce qu'on compte.
static func get_systeme() -> GameConstants.SystemeRegles:
	return GameState.systeme_de_regles


## Ce qui compte pour ce personnage : son poids porté en kilos (d20), le nombre d'objets de son sac
## (d100 ET SRPG, l'équipement non compté). C'est LA fonction qui connaît la différence entre les systèmes.
## Le SRPG compte comme le d100 : c'est le même compte que sa fiche affiche (« Inventaire : 3 / 6 »).
static func get_charge(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	if get_systeme() != GameConstants.SystemeRegles.D20:
		return float(perso.inventaire.size())
	return perso.get_poids_total()


## Ce qu'il porte sans peine — le seuil de l'ENCOMBREMENT : 2,5 fois sa Force en kilos (d20), ou 8 objets
## de sac (d100). Voir GameConstants.CHARGE_D20_ENCOMBRE et CHARGE_D100_ENCOMBRE. 0 = aucune limite.
static func get_seuil(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	# ZÉRO = AUCUNE LIMITE, en SRPG (voir get_ratio) : sa limite est le nombre d'objets du sac
	# (GameConstants.INVENTAIRE_MAX_SRPG).
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		return 0.0
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return float(GameConstants.CHARGE_D100_ENCOMBRE)
	return maxf(0.0, float(perso.get_stat_totale("force")) * GameConstants.CHARGE_D20_ENCOMBRE)


## Le seuil de la surcharge — celui où l'on ne bouge plus : 5 fois sa Force en kilos (d20), ou 15 objets
## de sac (d100). Le palier « Surchargé » s'y accroche.
static func get_seuil_surcharge(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	# Zéro aussi : il n'y a pas de surcharge là où il n'y a pas d'encombrement (voir get_seuil).
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		return 0.0
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return float(GameConstants.CHARGE_D100_SURCHARGE)
	return maxf(0.0, float(perso.get_stat_totale("force")) * GameConstants.CHARGE_D20_SURCHARGE)


## Ce personnage peut-il encore prendre des objets dans son sac ?
##
## UN SEUL SYSTÈME RÉPOND NON, ET C'EST LE SRPG : le d20 PÈSE (il ne refuse rien, il fait payer), le d100
## s'ENCOMBRE au-delà de huit objets et c'est la surcharge qui l'immobilise (voir `peut_se_deplacer`), pas
## un plafond. Le SRPG, lui, a UNE limite : INVENTAIRE_MAX_SRPG objets.
## La règle vit ici parce que ce fichier est le seul à savoir ce que chaque système COMPTE.
static func a_de_la_place_pour(perso: FicheEntite, nombre: int = 1) -> bool:
	if perso == null:
		return false
	if nombre <= 0:
		return true
	if get_systeme() != GameConstants.SystemeRegles.SRPG:
		return true
	return perso.inventaire.size() + nombre <= GameConstants.INVENTAIRE_MAX_SRPG


## Cet objet peut-il entrer dans ce sac ?
##
## C'est la question de `a_de_la_place_pour`, PLUS celle du poids : un sac encore aéré du SRPG peut être
## plein, et un sac du d20 sans limite d'objets peut être déjà trop lourd pour un pas de plus.
## La règle est celle du SECOND palier, le seul qui immobilise : on accepte tant que la charge, l'objet
## compris, reste SOUS le seuil de surcharge. Un système sans seuil (le SRPG) n'a donc rien à refuser de
## ce côté-là : c'est son nombre d'objets qui décide.
## L'écran qui donne l'objet peut demander au joueur de se délester (voir
## `CombatTactique._faire_de_la_place_pour`) ; ici on ne fait que répondre à la question.
##
## La PILE de l'objet compte aussi (`FicheEntite.peut_recevoir_item`) : une potion empilable dont la pile
## est déjà à `max_pile` exemplaires ne rentre pas, même dans un sac aéré.
static func peut_recevoir(perso: FicheEntite, item: FicheItem = null) -> bool:
	if perso == null:
		return false
	if not a_de_la_place_pour(perso, 1):
		return false
	if item != null and not perso.peut_recevoir_item(item):
		return false
	var seuil := get_seuil_surcharge(perso)
	if seuil <= 0.0:
		return true
	var poids_en_plus := item.poids if item != null else 0.0
	return get_charge(perso) + poids_en_plus < seuil


## Le ratio du second palier, vu du premier : les deux seuils de GameConstants le disent (5 / 2,5 = 2.0 en
## d20 ; 15 / 8 = 1,875 en d100). C'est lui que porte le palier « Surchargé ».
static func get_ratio_surcharge() -> float:
	# Aucun second palier en SRPG : le palier « Surchargé » n'est même pas construit (voir get_paliers).
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		return 0.0
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return float(GameConstants.CHARGE_D100_SURCHARGE) / float(GameConstants.CHARGE_D100_ENCOMBRE)
	return GameConstants.CHARGE_D20_SURCHARGE / GameConstants.CHARGE_D20_ENCOMBRE


## Le rapport charge / seuil : 1.0 = juste à la limite, 1.25 = l'immobilisation. 0 sans limite.
static func get_ratio(perso: FicheEntite) -> float:
	var seuil := get_seuil(perso)
	if seuil <= 0.0:
		return 0.0
	return get_charge(perso) / seuil


## Le palier atteint : le plus haut dont le ratio est FRANCHI.
## « Franchir », et non « atteindre » : les règles disent qu'on porte SANS PEINE jusqu'à la limite, être
## exactement dessus c'est donc encore aller bien.
static func get_palier(perso: FicheEntite) -> PalierCharge:
	var paliers := get_paliers()
	var ratio := get_ratio(perso)
	var trouve: PalierCharge = paliers[0]
	for palier in paliers:
		if ratio > palier.ratio:
			trouve = palier
	return trouve


static func get_nom(perso: FicheEntite) -> String:
	return get_palier(perso).nom


## « 23,6 / 80,0 kg — Encombré » en d20, « 8 / 15 objets — Encombré » en d100 : une seule phrase pour la
## fiche, qui dit où l'on en est ET ce que ça coûte.
## Le second chiffre est celui de la SURCHARGE : c'est la limite qui compte, celle où l'on ne fait plus un
## pas. Le seuil d'encombrement se lit avec les paliers, dans l'info-bulle de la fiche (voir
## get_detail_des_paliers), seul endroit où tous les seuils se lisent ensemble.
static func get_texte(perso: FicheEntite) -> String:
	if perso == null:
		return ""
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		# Le SRPG dit « sur combien d'objets », pas « sur quel seuil » (voir INVENTAIRE_MAX_SRPG) : la même
		# source de chiffres que sa fiche.
		return Traduction.texte("CHARGE_TEXTE_TEXT_OBJETS") % [
			int(get_charge(perso)), GameConstants.INVENTAIRE_MAX_SRPG, get_nom(perso)
		]
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return Traduction.texte("CHARGE_TEXTE_TEXT_OBJETS") % [
			int(get_charge(perso)), int(get_seuil_surcharge(perso)), get_nom(perso)
		]
	return Traduction.texte("CHARGE_TEXTE_TEXT_KG") % [
		get_charge(perso), get_seuil_surcharge(perso), get_nom(perso)
	]


## Les paliers détaillés, pour l'info-bulle de la fiche : où l'on bascule, ce que ça coûte, et jusqu'où
## l'on va — lu par un survol de la ligne de charge.
## Tout est déduit des données : les noms, les seuils, les malus et le rythme de marche viennent des
## paliers et des deux constantes de GameConstants ; régler un seuil règle la phrase.
static func get_detail_des_paliers(perso: FicheEntite) -> String:
	if perso == null:
		return ""
	var lignes := PackedStringArray()
	var paliers := get_paliers()
	var seuil := get_seuil(perso)
	for i in paliers.size():
		var palier: PalierCharge = paliers[i]
		# Le BAS du palier est le ratio du sien (le premier s'ouvre à zéro : il prend tout ce qui est
		# en dessous de la charge libre), le HAUT est le ratio du suivant — et le dernier n'en a pas.
		var bas := palier.ratio * seuil
		var cout := palier.get_resume()
		if palier.bloque_le_pas:
			cout = Traduction.texte("CHARGE_DETAIL_DES_PALIERS_TEXT_IMMOBILISE_FAUT")
		elif palier.multiplicateur_fatigue > 1.0 and Fatigue.est_geree():
			# « la marche use plus vite » ne se dit que si le système gère la fatigue (le d100 l'ignore,
			# voir Fatigue) : annoncer un coût que le jeu ne prélève pas serait pire que de se taire.
			cout = Traduction.texte("CHARGE_DETAIL_DES_PALIERS_TEXT_GEREE") % [cout, palier.multiplicateur_fatigue]
		# PAS DE PARENTHÈSES QUAND IL N'Y A RIEN À DIRE : le palier de repos n'a aucun malus et s'écrit
		# donc « Légère : jusqu'à 40,0 kg », sans « (aucun malus) ». C'est `PalierCharge.a_un_malus` qui
		# tranche, jamais le texte.
		var suffixe := ""
		if palier.a_un_malus():
			suffixe = " (%s)" % cout
		if i + 1 < paliers.size():
			var haut := paliers[i + 1].ratio * seuil
			if is_zero_approx(bas):
				lignes.append(Traduction.texte("CHARGE_DETAIL_DES_PALIERS_TEXT_ZERO_APPROX") % [
					palier.nom, _mesure(haut, perso), suffixe
				])
			else:
				lignes.append(Traduction.texte("CHARGE_DETAIL_DES_PALIERS_TEXT_2") % [
					palier.nom, _mesure(bas, perso), _mesure(haut, perso), suffixe
				])
		else:
			lignes.append(Traduction.texte("CHARGE_DETAIL_DES_PALIERS_TEXT_DELA") % [
				palier.nom, _mesure(bas, perso), suffixe
			])
	return "\n".join(lignes)


## L'unité du système — le poids en kilos en d20, le nombre d'objets du sac en d100 : la même que celle de
## get_texte.
## Le personnage n'entre pas dans la mesure, l'unité est celle du SYSTÈME de la partie (voir
## get_systeme) ; il reste en signature pour que l'appel se lise « la mesure POUR ce personnage » — d'où
## le souligné, qui tait l'avertissement de GDScript.
static func _mesure(valeur: float, _perso: FicheEntite) -> String:
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return Traduction.texte("CHARGE_MESURE_TEXT_D100") % int(valeur)
	return Traduction.texte("CHARGE_MESURE_TEXT_KG") % valeur


## Peut-il encore faire un pas ? Faux quand il est immobilisé : il faut jeter des objets avant.
static func peut_se_deplacer(perso: FicheEntite) -> bool:
	return not get_palier(perso).bloque_le_pas


## Ce que la marche lui coûte en plus : le multiplicateur du rythme de fatigue, selon sa charge.
static func get_multiplicateur_fatigue(perso: FicheEntite) -> float:
	return get_palier(perso).multiplicateur_fatigue


## La phrase qui explique un blocage, pour le journal (vide quand tout va bien).
static func get_message_blocage(perso: FicheEntite) -> String:
	if perso == null or peut_se_deplacer(perso):
		return ""
	return Traduction.texte("CHARGE_MESSAGE_BLOCAGE_TEXT") % [
		perso.nom, get_texte(perso)
	]


## ==============================================================================
## APPLIQUER (les règles n'écrivent QUE sur les fiches)
## ==============================================================================

## Pose le palier courant du personnage comme état actif, en retirant d'abord le précédent.
## Idempotent : appeler cette fonction cent fois ne cumule jamais deux paliers.
##
## À APPELER dès que la charge a pu changer : après tout ce qui touche au sac ou à l'équipement (voir
## FicheEntite.equiper_item, desequiper_slot, donner_item, les écrans qui font du commerce), au chargement
## d'une partie, et aux moments où la règle MORD (un pas, un voyage, un combat).
static func rafraichir(perso: FicheEntite) -> void:
	if perso == null:
		return
	perso.retirer_etats_de_source(SOURCE)
	var palier := get_palier(perso)
	for effet in palier.effets:
		if effet != null:
			perso.appliquer_effet_hors_combat(effet, SOURCE)


## Rafraîchit toute une équipe : le cas courant d'un pas de donjon ou d'un voyage.
static func rafraichir_equipe(membres: Array[FicheEntite]) -> void:
	for membre in membres:
		rafraichir(membre)
