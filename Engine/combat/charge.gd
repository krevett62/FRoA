class_name Charge

## LA CHARGE : ce qu'un personnage porte, et ce que ça lui coûte.
##
## ⭐⭐ CHAQUE SYSTÈME COMPTE À SA FAÇON, derrière la même règle :
##   • **d20** — le POIDS, en kilos (`get_poids_total()` : le sac ET l'équipement). On porte sans peine
##     **2,5 fois sa Force** (voir GameConstants.CHARGE_D20_ENCOMBRE) ;
##   • **d100** — le NOMBRE D'OBJETS du sac, l'équipement NON compté (`inventaire.size()`, et rien
##     d'autre : un objet équipé SORT du sac, voir FicheEntite.equiper_item) — **8 objets**
##     (GameConstants.CHARGE_D100_ENCOMBRE). Le classeur d'origine ne donne aucun poids (ses 164 objets
##     pèsent tous 1,0 kg), une règle au kilo y serait donc fictive.
##
## ⭐⭐ LES QUATRE SEUILS SONT DANS GameConstants, EN HAUT DU FICHIER, à la suite de la liste des
## constantes : c'est ce que l'auteur règle pour ajuster le rythme du jeu. Ici il n'y a que la LECTURE —
## `get_seuil()` (l'encombrement) et `get_seuil_surcharge()` (l'immobilisation).
##
## Les PALIERS (des données, voir `PalierCharge`) se déclenchent sur le RATIO charge / seuil : 1.0 =
## encombré, `get_ratio_surcharge()` = surchargé (2.0 en d20, 1,875 en d100). Rien n'est codé en dur sur
## les malus — changer un palier, c'est changer une donnée.
##
## Les malus sont des états CURSE de source « Charge », posés par `rafraichir()` : ils se retrouvent
## dans `get_stat_totale()`, exactement comme ceux de la fatigue. C'est ce qui donne au jet d'attaque,
## aux dégâts et à la défense de souffrir sans toucher au moteur de combat.

## Le nom donné aux états posés par la charge : c'est par lui qu'on les retire quand le palier change
## (il ne faut JAMAIS deux paliers à la fois — c'est aussi ce qui garantit l'idempotence).
const SOURCE: String = "Charge"

static var _paliers: Array[PalierCharge] = []
## ⚠️ LES PALIERS SONT RECONSTRUITS QUAND LE SYSTÈME CHANGE : leur malus est écrit dans l'échelle du
## système en cours (2 en d20, 10 en d100), et une partie ne change pas de système en cours de route —
## mais un test, lui, en change sans relancer le jeu.
static var _systeme_des_paliers: int = -1


## ==============================================================================
## LES PALIERS (données)
## ==============================================================================

static func get_paliers() -> Array[PalierCharge]:
	# ⭐⭐⭐ LE SRPG NE S'ENCOMBRE PAS (demande de l'auteur, 21 déc. 2026 : « pas de système de fatigue ni de charge,
	# juste une limite d'objets dans l'inventaire »). Il n'a donc QU'UN palier, franchement léger : aucun malus ne
	# peut en sortir, aucun pas n'est bloqué — et ses deux seuils valent ZÉRO, ce qui veut dire « aucune limite »
	# (voir get_ratio). Sa seule règle de sac est la limite d'objets, INVENTAIRE_MAX_SRPG, que la fiche affiche.
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.SRPG:
		var sans_encombrement: Array[PalierCharge] = [
			_creer(0.0, "Légère", "Aucun encombrement : ce jeu compte les objets, il ne les pèse pas."),
		]
		return sans_encombrement
	if _paliers.is_empty() or _systeme_des_paliers != int(GameState.systeme_de_regles):
		_systeme_des_paliers = int(GameState.systeme_de_regles)
		_paliers = [
			_creer(0.0, "Légère", "Rien de trop lourd : ils marchent et se battent comme d'habitude."),
			_creer(1.0, "Encombré",
				"La charge pèse : le geste est moins sûr, et la marche use plus vite.",
				_malus(GameConstants.get_malus_encombrement()), false, GameConstants.FATIGUE_ENCOMBRE),
			_creer(get_ratio_surcharge(), "Surchargé",
				"Il faut se délester : sans quoi pas un pas de plus.",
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


## ⭐ LES MALUS D'UN PALIER : l'ATTAQUE et LA DÉFENSE DU SYSTÈME EN COURS, dans son échelle (2 en d20,
## 10 en d100). En d100 la défense est sa « Déf » du classeur ; en d20 c'est la CA — et il a fallu le
## branchement : viser `DEFENSE` dans un jeu d20 ne touchait RIEN, parce que la CA s'y lit sous
## `classe_armure` (voir FicheEntite.get_stat_totale). Un personnage encombré du d20 gardait donc
## toute sa défense.
##
## ⚠️⚠️ JAMAIS `ALL_STATS`, ni aucune caractéristique, pour deux raisons. D'abord la règle de
## l'auteur : l'encombrement gêne les gestes — attaque et défense, et rien d'autre : il ne change ni
## les compétences ni les sorts, et il n'affaiblit pas le corps. Ensuite une leçon apprise à la dure :
## ce palier se calcule sur la FORCE TOTALE (« 2,5 fois sa Force »), si bien qu'un malus touchant la
## Force abaisserait le seuil… ce qui ferait monter le ratio… ce qui renforcerait le malus. Le
## personnage s'enfoncerait tout seul, sans qu'on ait rien ajouté à son sac.
## ⭐⭐⭐ LES DEUX PALIERS ONT CHACUN LA SIENNE (demande de l'auteur, 8 déc. 2026) : `valeur` arrive en
## paramètre, alors qu'avant les deux partageaient le même chiffre — on peut donc durcir la surcharge
## sans toucher à l'encombrement. Comme les seuils et ces valeurs, la marche plus chère du chargé se
## règle dans GameConstants.FATIGUE_ENCOMBRE.
static func _malus(valeur: int) -> Array[EffetCapacite]:
	var effets: Array[EffetCapacite] = []
	for cible in [GameConstants.EffectTarget.ATTAQUE, _cible_de_defense()]:
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.CURSE
		effet.cible_stat = cible
		effet.formule = str(valeur)
		# ⭐⭐ UN PALIER EST UNE CONDITION, PAS UN SORT — la MÊME ligne que la fatigue (voir
		# Fatigue._malus, qui porte le même avertissement). Sans elle, la durée par défaut de l'effet (0)
		# le faisait poser pour UN SEUL tour : le journal annonçait « L'effet Charge sur <nom> se dissipe »
		# au début de CHAQUE tour — et deux fois, puisqu'un palier est fait de deux états (l'attaque et la
		# défense). Le palier n'a qu'un seul écrivain, `rafraichir`, qui remplace l'ancien quand la charge
		# change : il n'a donc rien à dire tant que la charge, elle, n'a pas changé.
		effet.duree_type = GameConstants.EffectDuration.PERMANENT
		effets.append(effet)
	return effets


## ⭐⭐ LA DÉFENSE DU SYSTÈME EN COURS : la CA en d20, la « Déf » du classeur en d100. Les deux
## s'appellent « la défense » pour un joueur, mais ce ne sont pas les mêmes statistiques dans le
## moteur — la CA du d20 se calcule sous `classe_armure` (voir FicheEntite.get_stat_totale).
static func _cible_de_defense() -> GameConstants.EffectTarget:
	# ⚠️ LE SRPG VISE LA « Déf » COMME LE d100 (il en descend, et sa feuille affiche les mêmes quatre valeurs
	# dérivées) — jamais la CA, qu'il n'a pas. Il ne s'en sert pas aujourd'hui (aucun palier ne s'applique), mais
	# un palier ajouté demain doit trouver la bonne statistique sans qu'on y pense.
	if get_systeme() != GameConstants.SystemeRegles.D20:
		return GameConstants.EffectTarget.DEFENSE
	return GameConstants.EffectTarget.AC


## ==============================================================================
## LIRE LA CHARGE
## ==============================================================================

## Le système de la partie EN COURS : c'est lui qui décide de ce qu'on compte.
static func get_systeme() -> GameConstants.SystemeRegles:
	return GameState.systeme_de_regles


## ⭐ CE QUI COMPTE POUR CE PERSONNAGE : son poids porté en kilos (d20), le nombre d'objets de son sac
## (d100 ET SRPG, l'équipement non compté). C'est LA fonction qui connaît la différence entre les systèmes.
## ⚠️ Le SRPG compte comme le d100 : il ne pèse rien, il compte ses objets — et c'est ce même compte que sa
## fiche affiche (« Inventaire : 3 / 6 »), donc les deux ne peuvent pas diverger.
static func get_charge(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	if get_systeme() != GameConstants.SystemeRegles.D20:
		return float(perso.inventaire.size())
	return perso.get_poids_total()


## ⭐ CE QU'IL PORTE SANS PEINE — le seuil de l'ENCOMBREMENT : 2,5 fois sa Force en kilos (d20), ou
## 8 objets de sac (d100). Les deux chiffres vivent dans GameConstants, en haut du fichier (voir
## CHARGE_D20_ENCOMBRE et CHARGE_D100_ENCOMBRE). 0 = aucune limite.
static func get_seuil(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	# ⭐⭐⭐ ZÉRO = AUCUNE LIMITE, en SRPG (voir get_ratio) : ce jeu ne s'encombre pas, sa limite est le nombre
	# d'objets du sac (GameConstants.INVENTAIRE_MAX_SRPG) — une autre règle, lue ailleurs.
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		return 0.0
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return float(GameConstants.CHARGE_D100_ENCOMBRE)
	return maxf(0.0, float(perso.get_stat_totale("force")) * GameConstants.CHARGE_D20_ENCOMBRE)


## ⭐⭐ LE SEUIL DE LA SURCHARGE — celui où l'on ne bouge plus : 5 fois sa Force en kilos (d20), ou
## 15 objets de sac (d100). C'est le SECOND réglage de l'auteur, et le palier « Surchargé » s'y accroche.
static func get_seuil_surcharge(perso: FicheEntite) -> float:
	if perso == null:
		return 0.0
	# Zéro aussi : il n'y a pas de surcharge là où il n'y a pas d'encombrement (voir get_seuil).
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		return 0.0
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return float(GameConstants.CHARGE_D100_SURCHARGE)
	return maxf(0.0, float(perso.get_stat_totale("force")) * GameConstants.CHARGE_D20_SURCHARGE)


## ⭐⭐⭐ CE PERSONNAGE PEUT-IL ENCORE PRENDRE DES OBJETS DANS SON SAC ? (21 déc. 2026, demande de l'auteur :
## « pas de transfert/achat dans un inventaire plein ».)
##
## ⚠️⚠️ UN SEUL SYSTÈME RÉPOND NON, ET C'EST LE SRPG : le d20 PÈSE (il ne refuse rien, il fait payer), le d100
## s'ENCOMBRE au-delà de huit objets — et c'est la surcharge qui l'immobilise, une autre règle (voir
## `peut_se_deplacer`), pas un plafond. Aucun des deux n'a de limite dure, et cette question leur répond donc
## toujours oui : leurs parties ne changent pas d'un poil. Le SRPG, lui, a UNE limite : INVENTAIRE_MAX_SRPG objets.
##
## ⭐ ELLE VIT ICI PARCE QUE C'EST LA QUESTION DE LA CHARGE : la charge est ce qu'un sac peut porter, et ce fichier
## est le seul à savoir ce que chaque système COMPTE (des kilos, des objets, ou une limite). Un écran qui recopierait
## cette règle finirait par autoriser un objet que la feuille de personnage annonce en trop.
static func a_de_la_place_pour(perso: FicheEntite, nombre: int = 1) -> bool:
	if perso == null:
		return false
	if nombre <= 0:
		return true
	if get_systeme() != GameConstants.SystemeRegles.SRPG:
		return true
	return perso.inventaire.size() + nombre <= GameConstants.INVENTAIRE_MAX_SRPG


## ⭐⭐⭐⭐⭐ CET OBJET PEUT-IL ENTRER DANS CE SAC ? (23 déc. 2026, demande de l'auteur : « si le sac est plein (ou
## personnage en surcharge en d20) peut-on proposer de jeter au choix un des objets du sac (ou l'objet offert) ? »)
##
## ⚠️⚠️ C'EST LA QUESTION DE `a_de_la_place_pour`, PLUS CELLE DU POIDS, et les deux comptent : un sac encore
## aéré du SRPG peut être plein, et un sac du d20 qui n'a AUCUNE limite d'objets peut être déjà trop lourd pour
## un pas de plus.
##
## La règle est celle du SECOND palier, le seul qui immobilise : on accepte tant que la charge, l'objet compris,
## reste SOUS le seuil de surcharge. ⚠️ Un système sans seuil (le SRPG, dont les deux seuils valent zéro) n'a
## donc rien à refuser de ce côté-là : c'est son nombre d'objets qui décide, et c'est la ligne du dessus.
##
## ⭐⭐ ELLE NE DÉCIDE PAS SEULE : l'écran qui donne l'objet peut, LUI, demander au joueur de se délester — c'est
## la seule façon de ne rien perdre (voir `CombatTactique._faire_de_la_place_pour`). Ici, on ne fait que
## répondre à la question ; un « non » honnête vaut mieux qu'un objet qui disparaît.
static func peut_recevoir(perso: FicheEntite, item: FicheItem = null) -> bool:
	if perso == null:
		return false
	if not a_de_la_place_pour(perso, 1):
		return false
	var seuil := get_seuil_surcharge(perso)
	if seuil <= 0.0:
		return true
	var poids_en_plus := item.poids if item != null else 0.0
	return get_charge(perso) + poids_en_plus < seuil


## ⭐ LE RATIO DU SECOND PALIER, vu du premier : les deux seuils de GameConstants suffisent à le dire
## (5 / 2,5 = 2.0 en d20 ; 15 / 8 = 1,875 en d100). C'est lui que porte le palier « Surchargé ».
static func get_ratio_surcharge() -> float:
	# Aucun second palier en SRPG : le premier n'est jamais franchi, et un rapport sans seuil n'existe pas
	# (le palier « Surchargé » n'est même pas construit, voir get_paliers).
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
## ⚠️ « Franchir », et non « atteindre » : les règles disent qu'on porte SANS PEINE jusqu'à 5 livres par
## point de Force — être exactement à la limite, c'est donc encore aller bien (voir get_palier).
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


## ⭐ « 23,6 / 80,0 kg — Encombré » en d20, « 8 / 15 objets — Encombré » en d100 : une seule phrase
## pour la fiche, qui dit où l'on en est ET ce que ça coûte.
##
## ⭐⭐ LE SECOND CHIFFRE EST CELUI DE LA SURCHARGE (demande de l'auteur, 7 déc. 2026) : c'est la limite
## qui COMPTE, celle où l'on ne fait plus un pas — au-delà, il ne s'agit plus de ralentir mais de jeter
## des objets. Le seuil d'encombrement n'est plus un chiffre de cette ligne : il se lit avec les paliers,
## dans l'info-bulle de la fiche (voir get_detail_des_paliers), qui est le seul endroit où tous les
## seuils se lisent ensemble. C'est la bonne place : « 44,1 / 40,0 kg » se lisait comme une limite
## dépassée de peu, alors que c'est la MOITIÉ du chemin vers l'immobilisation.
static func get_texte(perso: FicheEntite) -> String:
	if perso == null:
		return ""
	if get_systeme() == GameConstants.SystemeRegles.SRPG:
		# ⭐ LE SRPG DIT « SUR COMBIEN D'OBJETS », PAS « SUR QUEL SEUIL » (voir INVENTAIRE_MAX_SRPG) : c'est
		# exactement ce que sa fiche écrit, à la même source de chiffres.
		return "%d / %d objets — %s" % [
			int(get_charge(perso)), GameConstants.INVENTAIRE_MAX_SRPG, get_nom(perso)
		]
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return "%d / %d objets — %s" % [
			int(get_charge(perso)), int(get_seuil_surcharge(perso)), get_nom(perso)
		]
	return "%.1f / %.1f kg — %s" % [
		get_charge(perso), get_seuil_surcharge(perso), get_nom(perso)
	]


## ⭐⭐⭐ LES PALIERS DÉTAILLÉS, POUR L'INFO-BULLE DE LA FICHE (demande de l'auteur : « au pire on
## détaille les paliers en tooltip ») : où l'on bascule, ce que ça coûte, et jusqu'où l'on va — lu par
## un survol de la ligne de charge, qui ne peut pas tout dire sur une seule ligne.
##
## ⚠️ TOUT EST DÉDUIT DES DONNÉES : les noms, les seuils, les malus et le rythme de marche viennent des
## paliers et des deux constantes de GameConstants. Régler un seuil, c'est régler la phrase — rien n'est
## recopié ici, et un palier ajouté demain s'y écrira tout seul.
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
			cout = "immobilisé — il faut jeter des objets"
		elif palier.multiplicateur_fatigue > 1.0 and Fatigue.est_geree():
			# ⚠️ « la marche use plus vite » ne se dit QUE si le système gère la fatigue (le d100
			# l'ignore complètement, voir Fatigue) : annoncer un coût que le jeu ne prélève pas
			# serait pire que de se taire.
			cout = "%s, et la marche use %.1f fois plus vite" % [cout, palier.multiplicateur_fatigue]
		# ⭐⭐⭐ PAS DE PARENTHÈSES QUAND IL N'Y A RIEN À DIRE (demande de l'auteur, 8 déc. 2026 : « au
		# niveau de la liste des réductions, "Aucune" apparaît entre parenthèses, pourquoi ? »). Le
		# palier de repos n'a aucun malus : il s'écrit donc « Légère : jusqu'à 40,0 kg » et non
		# « Légère : jusqu'à 40,0 kg (aucun malus) ». C'est `PalierCharge.a_un_malus` qui tranche —
		# jamais le texte, qu'on ne relit pas ici.
		var suffixe := ""
		if palier.a_un_malus():
			suffixe = " (%s)" % cout
		if i + 1 < paliers.size():
			var haut := paliers[i + 1].ratio * seuil
			if is_zero_approx(bas):
				lignes.append("%s : jusqu'à %s%s" % [
					palier.nom, _mesure(haut, perso), suffixe
				])
			else:
				lignes.append("%s : de %s à %s%s" % [
					palier.nom, _mesure(bas, perso), _mesure(haut, perso), suffixe
				])
		else:
			lignes.append("%s : au-delà de %s%s" % [
				palier.nom, _mesure(bas, perso), suffixe
			])
	return "\n".join(lignes)


## L'UNITÉ DU SYSTÈME — le poids en kilos en d20, le nombre d'objets du sac en d100 : la même que celle
## de get_texte, écrite une fois pour les deux.
##
## ⚠️ LE PERSONNAGE N'ENTRE PAS DANS LA MESURE : l'unité est celle du SYSTÈME de la partie (voir
## get_systeme), la même pour tout le monde. Il reste en signature pour que l'appel se lise « la mesure
## POUR ce personnage » — d'où le souligné devant, qui tait l'avertissement de GDScript.
static func _mesure(valeur: float, _perso: FicheEntite) -> String:
	if get_systeme() == GameConstants.SystemeRegles.D100:
		return "%d objets" % int(valeur)
	return "%.1f kg" % valeur


## Peut-il encore faire un pas ? Faux quand il est immobilisé : il faut jeter des objets avant.
static func peut_se_deplacer(perso: FicheEntite) -> bool:
	return not get_palier(perso).bloque_le_pas


## ⭐ CE QUE LA MARCHE LUI COÛTE EN PLUS : le multiplicateur du rythme de fatigue, selon sa charge.
## C'est ce qui fait qu'un personnage chargé s'use plus vite que ses camarades.
static func get_multiplicateur_fatigue(perso: FicheEntite) -> float:
	return get_palier(perso).multiplicateur_fatigue


## La phrase qui explique un blocage, pour le journal (vide quand tout va bien).
static func get_message_blocage(perso: FicheEntite) -> String:
	if perso == null or peut_se_deplacer(perso):
		return ""
	return "%s est immobilisé par sa charge (%s) : il faut jeter des objets pour avancer." % [
		perso.nom, get_texte(perso)
	]


## ==============================================================================
## APPLIQUER (les règles n'écrivent QUE sur les fiches)
## ==============================================================================

## Pose le palier courant du personnage comme état actif, en retirant d'abord le précédent.
## Idempotent : appeler cette fonction cent fois ne cumule jamais deux paliers.
##
## ⚠️ À APPELER dès que la charge a pu changer : après tout ce qui touche au sac ou à l'équipement
## (voir FicheEntite.equiper_item, desequiper_slot, donner_item, les écrans qui font du commerce), au
## chargement d'une partie, et aux moments où la règle MORD (un pas, un voyage, un combat).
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
