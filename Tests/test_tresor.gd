extends Node

## LE TRÉSOR D'UN MONSTRE — trois choses, et il ne faut pas les confondre :
##
##   1. **L'OR** (`goldvalue`) tombe **à CHAQUE victoire**. La « drop chance » ne le concerne pas :
##      au classeur, les valeurs sont hautes parce que l'échelle du d100 l'est aussi (un « blob »
##      lâche bien ses 40 po à tous les coups).
##   2. **LA TABLE** (`table_de_tresor`) a des ENTRÉES PONDÉRÉES, une chance et des tirages. Au d100,
##      la colonne « GameDrop » ne nomme qu'UN objet : sa table n'a donc qu'une entrée (poids 1) et
##      l'on tire une fois. Un jeu d20 en déclare autant qu'il veut, avec leurs poids.
##   3. **La ligne « Drop »** (« or//chance//tirages//table ») servait aux tirages **SUR TABLE** :
##      le jeu n'en prend que l'or. On vérifie quand même son découpage, pour que sa signification
##      reste écrite quelque part.
##
## ⚠️ Aucun monstre du projet n'est lu : un .tres que l'auteur peut remplacer ne doit pas faire
## tomber un test. Les dés sont amenés à leurs bornes (chance 0 ou 100, poids 0) plutôt que laissés
## au hasard — sauf le poids d'un tirage, qui se MESURE (c'est une fréquence, pas une valeur).

## L'outil d'import du classeur : c'est lui qui connaît les deux colonnes.
const OUTIL_IMPORT := "res://Docs/VBA/monstres_vers_tres.gd"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Un objet de laboratoire : c'est sa fiche qui dit s'il peut tomber.
func _objet(nom: String, droppable: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.valeur_or = 10
	item.droppable = droppable
	return item


## Une ENTRÉE PONDÉRÉE, la même forme que FicheRencontre.objets_possibles et FicheTresor.entrees.
func _entree(item: FicheItem, poids: int = 1, qte: String = "1") -> Dictionary:
	return { "item": item, "poids": poids, "qte": qte }


## Une FICHE DE BUTIN nommée — ce qu'une créature partage, ou ce qu'un coffre contient.
func _fiche_tresor(item: FicheItem, chance: int = 100, or_texte: String = "", tirages: String = "1") -> FicheTresor:
	var fiche := FicheTresor.new()
	fiche.id = "butin_de_test"
	fiche.nom = "Butin de test"
	fiche.or_tresor = or_texte
	fiche.chance = chance
	fiche.tirages = tirages
	fiche.entrees = [_entree(item)] as Array[Dictionary]
	return fiche


## Un monstre de laboratoire : « 1d1+4 » d'or (donc 5, sans hasard), la table et la chance voulues.
func _monstre(chance: int, tirages: String, table: Array[Dictionary]) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = "Cobaye"
	monstre.goldvalue = "1d1+4"
	monstre.chance_de_tresor = chance
	monstre.tirages_de_tresor = tirages
	monstre.table_de_tresor = table
	return monstre


## ==============================================================================
## 1. LES DEUX COLONNES DU CLASSEUR
## ==============================================================================

func test_le_decoupage_des_deux_colonnes() -> void:
	_debut("« Drop » (les tirages sur table) et « GameDrop » (le trésor du jeu) se découpent")

	var outil: GDScript = load(OUTIL_IMPORT)
	_verifier(outil != null, "L'outil d'import des monstres se charge")

	# La ligne « Drop » : quatre champs, dont le jeu ne prend QUE le premier.
	var table: Dictionary = outil.decouper_le_tresor("3d10+5//2//1//ConsumableA")
	_egal(table["or"], "3d10+5", "Le premier champ de « Drop » est l'or")
	_egal(table["chance"], 2, "…le deuxième était la chance des tirages SUR TABLE")
	_egal(table["tirages"], "1", "…le troisième, leur nombre de tirages")
	_egal(table["table"], "ConsumableA", "…et le quatrième, leur table")

	var rien: Dictionary = outil.decouper_le_tresor("336//0//0//")
	_egal(rien["or"], "336", "Un monstre sans table garde son or")
	_egal(rien["chance"], 0, "…et sa ligne « Drop » ne dit rien d'autre")

	# La colonne « GameDrop » : la chance ET l'objet — le trésor du jeu.
	var drop: Dictionary = outil.decouper_le_game_drop("100//Monomate")
	_egal(drop["chance"], 100, "« GameDrop » commence par la chance")
	_egal(drop["objet"], "Monomate", "…et se termine par le nom de l'objet")

	# ⚠️ Cellule vide ou bancale : jamais d'erreur, toujours les deux clés.
	var vide: Dictionary = outil.decouper_le_game_drop("")
	_egal(vide["chance"], 0, "Sans « GameDrop », aucune chance de tirer")
	_egal(vide["objet"], "", "…et aucun objet")

	var bancal: Dictionary = outil.decouper_le_game_drop("beaucoup//")
	_egal(bancal["chance"], 0, "Une chance illisible retombe sur 0")
	_egal(bancal["objet"], "", "…et il n'y a pas d'objet")

	_fin("« Drop » (les tirages sur table) et « GameDrop » (le trésor du jeu) se découpent")


## ==============================================================================
## 2. L'OR TOMBE À CHAQUE FOIS
## ==============================================================================

func test_l_or_tombe_a_chaque_fois() -> void:
	_debut("L'or n'a pas de chance : il tombe à chaque victoire")

	# Sans table du tout : l'or tombe quand même (le cas de la plupart des créatures).
	var sans_table := _monstre(0, "1", [] as Array[Dictionary])
	_egal(int(sans_table.tirer_butin()["gold"]), 5, "Un monstre sans table laisse quand même son or")
	_egal((sans_table.tirer_butin()["items"] as Array).size(), 0, "…et rien à ramasser, évidemment")

	# Provoqué vingt fois : une chance de 0 sur la TABLE ne doit jamais retenir l'or.
	var avare := _monstre(0, "1", [_entree(_objet("Épée courte"))] as Array[Dictionary])
	for _i in range(20):
		var butin: Dictionary = avare.tirer_butin()
		if int(butin["gold"]) != 5:
			_verifier(false, "Une chance de 0 sur la table ne doit pas retenir l'or (obtenu %s)" % str(butin["gold"]))
			break
		if (butin["items"] as Array).size() != 0:
			_verifier(false, "…et aucun objet ne doit sortir")
			break

	# Un or « 2d6 » est un VRAI jet : on mesure l'intervalle plutôt que la valeur.
	var hasardeux := _monstre(0, "1", [] as Array[Dictionary])
	hasardeux.goldvalue = "2d6"
	for _i in range(10):
		var or_obtenu := int(hasardeux.tirer_butin()["gold"])
		if or_obtenu < 2 or or_obtenu > 12:
			_verifier(false, "2d6 doit rester entre 2 et 12 (obtenu %d)" % or_obtenu)
			break

	_fin("L'or n'a pas de chance : il tombe à chaque victoire")


## ==============================================================================
## 3. LA TABLE : SES ENTRÉES PONDÉRÉES, SA CHANCE ET SES TIRAGES
## ==============================================================================

func test_la_table_et_ses_tirages() -> void:
	_debut("La table tire dans des entrées PONDÉRÉES, autant de fois que ses tirages")

	var epee := _objet("Épée courte")

	# Chance 0 : on ne tire jamais — et l'or tombe toujours.
	var jamais := _monstre(0, "3", [_entree(epee)] as Array[Dictionary])
	for _i in range(20):
		if (jamais.tirer_butin()["items"] as Array).size() != 0:
			_verifier(false, "Une chance de 0 ne doit jamais faire sortir d'objet")
			break

	# Chance 100 : on tire à tous les coups.
	var toujours := _monstre(100, "1", [_entree(epee, 1, "1")] as Array[Dictionary])
	var tombe := 0
	for _i in range(20):
		if (toujours.tirer_butin()["items"] as Array).size() == 1:
			tombe += 1
	_egal(tombe, 20, "Une chance de 100 tire à tous les coups")

	# ⭐ UNE TABLE D'UNE SEULE ENTRÉE EST LE CAS DU d100 : le tirage ne peut rendre que celle-là.
	var butin: Dictionary = toujours.tirer_butin()
	_egal((butin["items"] as Array)[0], epee, "…et le tirage rend l'objet de l'entrée")

	# Les TIRAGES décident du nombre de passes : « 3 » sort trois exemplaires.
	var trois := _monstre(100, "3", [_entree(epee)] as Array[Dictionary])
	_egal((trois.tirer_butin()["items"] as Array).size(), 3, "Trois tirages rendent trois objets")

	# …et la QUANTITÉ de chaque entrée aussi : « 2 » en donne deux par tirage.
	var paire := _monstre(100, "1", [_entree(epee, 1, "2")] as Array[Dictionary])
	_egal((paire.tirer_butin()["items"] as Array).size(), 2, "Une quantité de 2 rend deux exemplaires")

	# « 0 tirage » : la table existe, la chance passe, et il n'en sort rien.
	var zero := _monstre(100, "0", [_entree(epee)] as Array[Dictionary])
	_egal((zero.tirer_butin()["items"] as Array).size(), 0, "Zéro tirage ne rend rien")

	_fin("La table tire dans des entrées PONDÉRÉES, autant de fois que ses tirages")


## ==============================================================================
## 4. LE POIDS DÉCIDE LA FRÉQUENCE — ET 0 VEUT DIRE JAMAIS
## ==============================================================================

func test_le_poids_ecarte_ou_favorise() -> void:
	_debut("Un poids de 0 écarte une entrée pour de bon ; un poids fort la fait sortir plus souvent")

	var commune := _objet("Dague")
	var rare := _objet("Anneau de rubis")

	# ⚠️ Poids 0 = JAMAIS, même à 100 % de chance : c'est la règle des pouvoirs de l'IA.
	var ecartee := _monstre(100, "5", [
		_entree(rare, 0), _entree(commune, 5)
	] as Array[Dictionary])
	_egal(ecartee.get_entrees_tirables().size(), 1, "Le poids 0 sort de la liste des entrées tirables")
	for _i in range(30):
		for sorti in ecartee.tirer_butin()["items"]:
			if sorti == rare:
				_verifier(false, "Une entrée à poids 0 ne doit JAMAIS sortir")
				break

	# Une table entièrement à 0 ne donne rien — mais l'or tombe quand même.
	var eteinte := _monstre(100, "3", [_entree(rare, 0)] as Array[Dictionary])
	_egal((eteinte.tirer_butin()["items"] as Array).size(), 0, "Tous les poids à 0 : rien ne tombe")
	_egal(int(eteinte.tirer_butin()["gold"]), 5, "…et l'or tombe malgré tout")

	# Le poids est une FRÉQUENCE : on la mesure au lieu de la supposer.
	var balancee := _monstre(100, "1", [
		_entree(commune, 90), _entree(rare, 10)
	] as Array[Dictionary])
	var fois_commune := 0
	var fois_rare := 0
	for _i in range(200):
		var sorti: Array = balancee.tirer_butin()["items"]
		if sorti.is_empty():
			continue
		if sorti[0] == commune:
			fois_commune += 1
		elif sorti[0] == rare:
			fois_rare += 1
	_egal(fois_commune + fois_rare, 200, "Chaque tirage rend une des deux entrées")
	_verifier(
		fois_commune > fois_rare,
		"Un poids de 90 doit sortir plus souvent qu'un poids de 10 (mesuré : %d contre %d)" % [fois_commune, fois_rare]
	)

	_fin("Un poids de 0 écarte une entrée pour de bon ; un poids fort la fait sortir plus souvent")


## ==============================================================================
## 5. UN OBJET QU'ON NE VEUT PAS VOIR TOMBER
## ==============================================================================

func test_un_objet_non_droppable_ne_tombe_pas() -> void:
	_debut("« droppable = false » : la fiche sert au catalogue sans tomber des monstres")

	var quete := _objet("Clé du sanctuaire", false)
	var monstre := _monstre(100, "5", [_entree(quete, 1, "3")] as Array[Dictionary])

	_egal((monstre.tirer_butin()["items"] as Array).size(), 0, "L'objet de quête ne tombe jamais")
	_egal(int(monstre.tirer_butin()["gold"]), 5, "…mais son or tombe quand même")

	_fin("« droppable = false » : la fiche sert au catalogue sans tomber des monstres")


## ==============================================================================
## 6. LA TABLE PAR DÉFAUT DE LA CRÉATURE (`fiche_tresor`)
## ==============================================================================

func test_la_table_par_defaut_de_la_fiche() -> void:
	_debut("« fiche_tresor » : la table par défaut, que la table propre de la créature surclasse")

	var partage := _objet("Écu de bois")
	var propre := _objet("Croc de loup")
	var fiche := _fiche_tresor(partage, 100, "1d1+2")

	# 1. La créature n'a AUCUNE table : c'est celle de la fiche qui joue — entrées ET or.
	var heritiere := _monstre(0, "0", [] as Array[Dictionary])
	heritiere.goldvalue = ""
	heritiere.fiche_tresor = fiche
	_egal(int(heritiere.tirer_butin()["gold"]), 3, "Sans or à elle, la créature prend celui de sa fiche")
	_egal((heritiere.tirer_butin()["items"] as Array)[0], partage, "…et l'objet de la fiche tombe")

	# 2. ⭐ LE SPÉCIFIQUE PRIME, et pour tout le bloc : entrées, chance ET tirages. La fiche est mise à
	#    0 % : si elle était lue, il ne tomberait jamais rien.
	fiche.chance = 0
	var avec_la_sienne := _monstre(100, "1", [_entree(propre)] as Array[Dictionary])
	avec_la_sienne.fiche_tresor = fiche
	_egal(avec_la_sienne.get_entrees_tirables().size(), 1, "Sa table à elle est la seule tirable")
	_egal(avec_la_sienne.get_chance_effective(), 100, "…et c'est SA chance qui commande, pas celle de la fiche")
	for _i in range(20):
		var sorti: Array = avec_la_sienne.tirer_butin()["items"]
		if sorti.size() != 1 or sorti[0] != propre:
			_verifier(false, "Une table propre doit écarter la fiche par défaut")
			break

	# 3. La MÊME créature, sa table retirée, retombe sur la fiche.
	fiche.chance = 100
	avec_la_sienne.table_de_tresor = [] as Array[Dictionary]
	_verifier(not avec_la_sienne.a_une_table_propre(), "Sans table à elle, il n'y a plus de table propre")
	_egal(avec_la_sienne.get_chance_effective(), 100, "…et la chance de la fiche reprend la main")
	var rendu: Array = avec_la_sienne.tirer_butin()["items"]
	_egal(rendu.size(), 1, "…son entrée tombe")
	_egal(rendu[0], partage, "…et c'est bien l'objet de la fiche")

	# 4. Une table propre dont TOUS les poids sont à 0 ne compte pas : la fiche reprend la main.
	var eteinte := _monstre(100, "1", [_entree(propre, 0)] as Array[Dictionary])
	eteinte.goldvalue = ""
	eteinte.fiche_tresor = fiche
	_verifier(not eteinte.a_une_table_propre(), "Une table dont tous les poids sont à 0 n'est pas une table propre")
	_egal(eteinte.get_entrees_tirables().size(), 1, "…la fiche par défaut reprend la main")
	_egal((eteinte.tirer_butin()["items"] as Array)[0], partage, "…et c'est son objet qui tombe")

	# 5. Ni table ni fiche : la créature ne laisse que son or (le cas de 115 monstres du classeur).
	var nue := _monstre(100, "1", [] as Array[Dictionary])
	_egal((nue.tirer_butin()["items"] as Array).size(), 0, "Sans table ni fiche, aucun objet")
	_egal(int(nue.tirer_butin()["gold"]), 5, "…mais son or tombe toujours")

	_fin("« fiche_tresor » : la table par défaut, que la table propre de la créature surclasse")


## ==============================================================================
## 7. LA FICHE SE TIRE SEULE : LE CONTENU D'UN COFFRE
## ==============================================================================

func test_fiche_tresor_seule_pour_un_coffre() -> void:
	_debut("Une FicheTresor se tire seule : c'est le contenu d'un coffre")

	var pieces := _objet("Pieces of eight")

	# Un coffre généreux : son or, ses entrées, ses tirages et ses quantités.
	# « 2d1+10 » = 12 po, 3 tirages, « 2 » exemplaires par tirage.
	var coffre := _fiche_tresor(pieces, 100, "2d1+10", "3")
	coffre.entrees = [_entree(pieces, 1, "2")] as Array[Dictionary]
	var butin: Dictionary = coffre.tirer_butin()
	_egal(int(butin["gold"]), 12, "Le coffre donne son propre or")
	_egal((butin["items"] as Array).size(), 6, "…et ses 3 tirages donnent 2 exemplaires chacun")
	_verifier(not coffre.est_vide(), "Un coffre garni n'est pas vide")

	# ⭐ UNE SEULE RÈGLE POUR TOUS LES BUTINS (voir §8) : la chance ne concerne QUE les tirages.
	# L'or d'un coffre tombe donc toujours, exactement comme celui d'un monstre.
	var ferme := _fiche_tresor(pieces, 0, "2d1+10", "3")
	ferme.entrees = [_entree(pieces, 1, "2")] as Array[Dictionary]
	_egal(int(ferme.tirer_butin()["gold"]), 12, "À 0 %%, la chance ne retient pas l'OR du coffre")
	_egal((ferme.tirer_butin()["items"] as Array).size(), 0, "…elle retient les OBJETS, et rien d'autre")

	# Un coffre dont la seule entrée est à poids 0 : rien, et il se repère comme vide.
	var vide := _fiche_tresor(pieces, 100, "")
	vide.entrees = [_entree(pieces, 0)] as Array[Dictionary]
	_egal((vide.tirer_butin()["items"] as Array).size(), 0, "Une entrée à poids 0 ne donne rien")
	_verifier(vide.est_vide(), "…et le coffre se repère comme vide")

	_fin("Une FicheTresor se tire seule : c'est le contenu d'un coffre")


## ==============================================================================
## 8. ⭐ UNE SEULE ÉCRITURE DU BUTIN : le monstre, le placeable, la fiche de trésor
## ==============================================================================

## Demandé par l'auteur : « je veux le même type d'écriture pour tous les butins (entité/plaçable,
## etc…), la seule différence étant qu'une entité ne peut pas avoir de butin caché ».
##
## Le MÊME butin est donc écrit trois fois ici — sur un monstre, sur un placeable (un coffre) et sur
## une `FicheTresor` partagée — et les trois doivent se comporter à l'identique : l'or tombe toujours,
## la récompense « toujours » aussi, et la CHANCE ne décide que des tirages.
func test_une_seule_ecriture_du_boutin() -> void:
	_debut("Un monstre, un placeable et une FicheTresor s'écrivent et se tirent de la même façon")

	var relique := _objet("Relique")
	var perle := _objet("Perle")
	# La MÊME écriture : une entrée annoncée, une entrée tirée, un or en clair.
	var annoncee := { "item": relique, "toujours": true, "poids": 1 }
	var tiree := _entree(perle, 10, "1")
	var table := [annoncee, tiree] as Array[Dictionary]

	# 1. Sur un MONSTRE.
	var monstre := _monstre(100, "1", table)
	monstre.goldvalue = "50"
	# 2. Sur un PLACEABLE (un coffre qui porte sa propre table).
	var coffre := FichePlaceable.new()
	coffre.nom = "Coffre de pierre"
	coffre.goldvalue = "50"
	coffre.chance_de_tresor = 100
	coffre.tirages_de_tresor = "1"
	coffre.table_de_tresor = table
	# 3. Sur une FICHE DE TRÉSOR partagée (le contenu d'un coffre, ou le butin par défaut).
	var fiche := FicheTresor.new()
	fiche.id = "butin_commun"
	fiche.nom = "Butin commun"
	fiche.or_tresor = "50"
	fiche.chance = 100
	fiche.tirages = "1"
	fiche.entrees = table

	for cas in [["monstre", monstre], ["placeable", coffre], ["fiche de trésor", fiche]]:
		var nom: String = cas[0]
		var butin: Dictionary = (cas[1] as Object).call("tirer_butin")
		_egal(int(butin["gold"]), 50, "%s : l'or tombe" % nom)
		_verifier(relique in (butin["items"] as Array), "%s : la récompense « toujours » tombe" % nom)
		_verifier(perle in (butin["items"] as Array), "%s : l'entrée tirée tombe aussi" % nom)
		_egal((butin["items"] as Array).size(), 2, "%s : deux objets, pas un de plus" % nom)

	# ⭐ ET À ZÉRO DE CHANCE : l'or et la récompense écrite tombent quand même ; seul le tirage s'arrête.
	monstre.chance_de_tresor = 0
	coffre.chance_de_tresor = 0
	fiche.chance = 0
	for cas in [["monstre", monstre], ["placeable", coffre], ["fiche de trésor", fiche]]:
		var nom: String = cas[0]
		var butin: Dictionary = (cas[1] as Object).call("tirer_butin")
		_egal(int(butin["gold"]), 50, "%s : à 0 %% de chance, l'or tombe quand même" % nom)
		_verifier(relique in (butin["items"] as Array),
			"%s : …et la récompense écrite d'avance aussi" % nom)
		_egal((butin["items"] as Array).size(), 1, "%s : …mais le tirage, non" % nom)

	# Et la récompense seule, sans rien à tirer : l'entrée « toujours » suffit à faire une table.
	var recompense := FicheTresor.new()
	recompense.or_tresor = "250"
	recompense.entrees = [annoncee] as Array[Dictionary]
	_verifier(not recompense.est_vide(), "Une fiche de pure récompense n'est pas vide")
	var donnees: Dictionary = recompense.tirer_butin()
	_egal(int(donnees["gold"]), 250, "…elle donne son or en clair")
	_egal((donnees["items"] as Array)[0], relique, "…et son objet annoncé")

	_fin("Un monstre, un placeable et une FicheTresor s'écrivent et se tirent de la même façon")


## ==============================================================================
## 9. LA FICHE DE TRÉSOR D'UN ÉVÉNEMENT DE VOYAGE
## ==============================================================================

## Demande de l'auteur : « Pour les évènements ce n'est pas possible de mettre également un fichetresor dans
## les objets gagnés à côté de la liste fixée (si on ne veut pas forcément un objet fixé à l'avance en
## fonction de l'évènement) ».
##
## ⭐ `EvenementVoyage.fiche_tresor` porte une `FicheTresor` partagée, tirée EN PLUS des `objet_gagne` fixes :
## l'événement peut donc donner une récompense écrite d'avance ET rouler le contenu d'une table. La règle du
## tirage est celle de tout le jeu (`Butin.tirer_butin`) : l'or tombe toujours, les entrées « toujours »
## aussi, la chance ne décide que des tirages, et les objets arrivent en COPIE. Les lecteurs (route, porte,
## point d'intérêt, quête) lisent tous `resultat["objets"]` et `resultat["or"]` : il n'y a rien de plus à
## brancher chez eux.
func test_la_fiche_tresor_d_un_evenement_de_voyage() -> void:
	_debut("Un événement de voyage tire sa FicheTresor en plus de ses objets fixes")

	var fixe := _objet("Sabre fixe")
	var annonce := _objet("Relique annoncée")
	var tire := _objet("Perle")
	var tresor := FicheTresor.new()
	tresor.id = "butin_evenement"
	tresor.nom = "Butin d'événement"
	tresor.or_tresor = "2d1+10" # 12 po, sans hasard
	tresor.chance = 100
	tresor.tirages = "1"
	tresor.entrees = [
		{ "item": annonce, "toujours": true, "poids": 1 },
		_entree(tire, 10, "1"),
	] as Array[Dictionary]

	var evenement := EvenementVoyage.new()
	evenement.id = "evenement_avec_tresor"
	evenement.nom = "Bon présage"
	evenement.or_gain = "3"
	evenement.objet_gagne = [fixe] as Array[FicheItem]
	evenement.fiche_tresor = tresor

	var heros := FicheEntite.new()
	heros.nom = "Curieux"
	heros.pv_max = 30
	heros.pv_actuels = 30
	var troupe: Array[FicheEntite] = [heros]

	# 1. Les DEUX listes se cumulent : l'objet fixe + la table entière (annoncé + tiré), et l'or des deux.
	var recit := Voyage.appliquer_evenement(evenement, troupe)
	var objets: Array = recit["objets"]
	_egal(objets.size(), 3, "L'objet fixe ET les deux objets de la table : %s" % str(objets))
	_egal(int(recit["or"]), 3 + 12, "L'or de l'événement ET celui du trésor tombent")
	var ids: Array[String] = []
	for objet in objets:
		if objet is FicheItem:
			ids.append((objet as FicheItem).id)
	_verifier(ids.has(fixe.id), "L'objet fixe de l'événement est là")
	_verifier(ids.has(annonce.id), "L'entrée « toujours » de la table est là")
	_verifier(ids.has(tire.id), "L'entrée tirée de la table est là")
	for objet in objets:
		_verifier(objet != fixe and objet != annonce and objet != tire,
			"Les objets remis sont des COPIES, jamais les modèles de la table")

	# 2. À 0 % de chance : l'or, l'objet fixe et l'entrée « toujours » tombent quand même ; le tirage s'arrête.
	tresor.chance = 0
	var sans_tirage := Voyage.appliquer_evenement(evenement, troupe)
	var objets_sans: Array = sans_tirage["objets"]
	_egal(objets_sans.size(), 2, "Sans tirage : l'objet fixe et l'entrée « toujours »")
	_egal(int(sans_tirage["or"]), 3 + 12, "…et l'or du trésor tombe toujours, comme sa récompense écrite")

	# 3. Sans fiche de trésor, l'événement se comporte comme avant : la liste fixe seule.
	evenement.fiche_tresor = null
	var fixe_seul := Voyage.appliquer_evenement(evenement, troupe)
	_egal((fixe_seul["objets"] as Array).size(), 1, "Sans table, seul l'objet fixe tombe")
	_egal(int(fixe_seul["or"]), 3, "…et seul l'or de l'événement")

	# 4. Le résumé l'annonce même quand la liste fixe est vide : une table garnie, c'est « 1 objet ».
	var avec_table := EvenementVoyage.new()
	avec_table.fiche_tresor = tresor
	_verifier(
		avec_table.get_resume().contains(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_OBJET_TROUVE")),
		"Le résumé d'un événement qui n'a qu'une table de trésor annonce ses objets : %s" % avec_table.get_resume()
	)

	# 5. Et par la porte d'un LIEU (son événement de réussite), le trésor arrive aussi dans les objets rendus.
	var site := FicheSite.new()
	site.id = "lieu_a_tresor"
	site.nom = "Lieu à trésor"
	site.evenement_reussite = evenement
	tresor.chance = 100
	evenement.fiche_tresor = tresor
	var retour := PointInteret.agir(site, troupe, GameState.get_regles())
	_egal((retour["objets"] as Array).size(), 3, "Le lieu qui porte l'événement rend fixe + table")
	_egal(int(retour["or"]), 3 + 12, "…avec l'or des deux")

	_fin("Un événement de voyage tire sa FicheTresor en plus de ses objets fixes")
