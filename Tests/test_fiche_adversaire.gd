extends Node

## LA FICHE D'ADVERSAIRE — CE QUE CHAQUE SYSTÈME DIT D'UNE ATTAQUE DE BASE.
##
## ⭐⭐⭐ Demandes de l'auteur (24 déc. 2026), mot pour mot :
##   • « en d20 tu peux également afficher les attaques de base et les stats entre parenthèses à côté sous la
##     forme Nom (+att, xdy+5 dégâts d'élément + état) » ;
##   • « en d100 indique l'attaque de base (pas de stats supplémentaires, juste « cause » + état si l'attaque
##     peut poser un statut) … morsure (poison 30%) car les dégâts du d100 sont calculés différemment » ;
##   • « en srpg affiche uniquement le nom de l'arme c'est tout (le 1d6 + for ce système l'ignore !) ».
##
## ⚠️⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI. L'essai MONTE ses attaques — sa formule, son élément, la
## chance de son état —, prend un ÉTAT DU CATALOGUE PAR SA PLACE dans `Statuts.get_ids()` et lit son nom par
## `Statuts.get_nom`, comme la fiche le fait. Ce qui est mesuré, c'est le MÉCANISME : ce qui vient du SYSTÈME
## (les dés ne sortent qu'en d20, l'arme ne dit pas ses dés en SRPG) et ce qui vient de la DONNÉE (la formule,
## l'élément, l'état, sa chance). L'auteur change une donnée sans que cet essai tombe — c'est voulu.

## La chance de l'état de l'essai, telle que l'effet qui le porte la déclare.
const CHANCE_DE_L_ETAT := 30

## Les dés de l'arme de l'essai : ce que le SRPG doit TAIRE et que le d20 n'a jamais eu à dire ici.
const DES_DE_L_ARME := "1d8"

## La formule d'une capacité qui n'est PAS une attaque de base : reconnaissable, et elle ne doit s'écrire nulle
## part — c'est ainsi qu'on voit que la parenthèse est réservée aux attaques de base.
const FORMULE_D_UNE_CAPACITE_ORDINAIRE := "9d9"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# Le projet entier est rendu à son état de référence (système, dossiers de définitions, fenêtres, partie) :
	# une suite voisine ne peut pas laisser le sien derrière elle (voir Tests/socle_du_projet.gd).
	SocleDuProjet.rendre()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	# ⚠️ On repart du système du projet : un essai interrompu par une assertion ne doit pas léguer le sien.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


## ==============================================================================
## CE QUE L'ESSAI FABRIQUE
## ==============================================================================

## Un état du CATALOGUE, pris par sa place — jamais par son identifiant, que l'auteur peut retirer. Son nom
## viendra de `Statuts.get_nom`, comme sur la fiche.
func _etat_du_catalogue() -> String:
	var ids := Statuts.get_ids()
	return "" if ids.is_empty() else ids[0]


## LA CRÉATURE DE L'ESSAI, montée en code : deux attaques de base (une qui peut poser un état, une qui ne pose
## rien) et une capacité ordinaire. Rien n'est écrit dans les ressources du projet.
func _monstre(element: GameConstants.TypeDegats, etat: String) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = "Bête de l'essai"
	monstre.nb_attaques = 2
	monstre.capacites_innées.append(
		_attaque("Morsure de l'essai", "2d4+1", element, etat, CHANCE_DE_L_ETAT)
	)
	monstre.capacites_innées.append(_attaque("Griffes de l'essai", "1d3", element, "", 100))
	monstre.capacites_innées.append(_capacite_ordinaire())
	return monstre


## UNE ATTAQUE DE BASE : un effet de TOUCHE qui frappe — c'est lui que le combat lit (voir
## `FicheCapacite.get_effets_pour`) — et, quand on en donne un, un effet qui pose un état avec sa chance. C'est
## exactement ce qu'un monstre importé porte (voir Outils/monstres_5e_vers_tres.gd).
func _attaque(nom: String, des: String, element: GameConstants.TypeDegats, etat: String, chance: int
) -> FicheCapacite:
	var capacite := FicheCapacite.new()
	capacite.nom = nom
	capacite.id = "%s_id" % nom.to_lower().replace(" ", "_")
	capacite.categorie = "Attaque"
	capacite.type = GameConstants.TypeCapacite.ACTIF
	capacite.cost = GameConstants.AbilityCost.ATWILL
	capacite.basic_attack = true

	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	degats.cible_stat = GameConstants.EffectTarget.HP
	degats.type_degats = element
	degats.formule = des
	var effets: Array[EffetCapacite] = [degats]

	if not etat.is_empty():
		var pose := EffetCapacite.new()
		pose.type = GameConstants.Effect.STATUT
		# ⭐⭐⭐⭐⭐ L'ÉTAT SE RANGE DANS LA LISTE DE L'EFFET (5 janv. 2027) : le champ singulier
		# `EffetCapacite.statut_inflige` a été RETIRÉ — c'est `statuts_infliges` que `les_etats_infliges` relit.
		pose.statuts_infliges = PackedStringArray([etat])
		pose.chance = chance
		effets.append(pose)

	capacite.effets_hit = effets
	return capacite


## UNE CAPACITÉ QUI N'EST PAS UNE ATTAQUE DE BASE : elle frappe pourtant, mais la fiche ne doit lui ajouter
## AUCUNE parenthèse — c'est `FicheEntite.est_attaque_de_base` qui décide, et son seul drapeau suffit.
func _capacite_ordinaire() -> FicheCapacite:
	var capacite := FicheCapacite.new()
	capacite.nom = "Rugissement de l'essai"
	capacite.id = "rugissement_de_l_essai_id"
	capacite.categorie = "Attaque"
	capacite.type = GameConstants.TypeCapacite.ACTIF
	capacite.cost = GameConstants.AbilityCost.ATWILL

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = FORMULE_D_UNE_CAPACITE_ORDINAIRE
	capacite.effets_hit = ([effet] as Array[EffetCapacite])
	return capacite


## L'ARME DE L'ESSAI : une arme ordinaire, avec ses dés. Servira à vérifier que le SRPG ne les écrit pas.
func _arme_de_l_essai() -> FicheItem:
	var arme := FicheItem.new()
	arme.id = "arme_de_l_essai"
	arme.nom = "Épée de l'essai"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_value = DES_DE_L_ARME
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	return arme


## Le corps de la fiche, par la porte PUBLIQUE — celle qu'un écran utilise. Il porte les quatre sections, dont
## celle des attaques.
func _corps_de_la_fiche(monstre: FicheEntite) -> String:
	return DescriptionAdversaire.get_corps(monstre, DescriptionAdversaire.get_rang_maximal())


## ==============================================================================
## 1. LE d20 : TOUT EST LÀ
## ==============================================================================

func test_en_d20_une_attaque_de_base_annonce_ses_chiffres() -> void:
	_debut("En d20, une attaque de base annonce son bonus, ses dés, son élément et son état")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var etat := _etat_du_catalogue()
	_verifier(not etat.is_empty(), "Le catalogue des états est là (%d)" % Statuts.get_ids().size())

	var element := GameConstants.TypeDegats.PERFORANT
	var monstre := _monstre(element, etat)
	var corps := _corps_de_la_fiche(monstre)

	# ⭐ LE BONUS EST CELUI DES RÈGLES — il est LU, jamais recopié : c'est le même texte que la feuille de
	# personnage montre pour son attaque, donc celui que le dé rejoindra.
	var regles := GameState.get_regles()
	_verifier(regles != null, "Le système de règles est là")
	var bonus := "" if regles == null else regles.texte_attaque(monstre)
	_verifier(not bonus.is_empty(), "Le système sait écrire le bonus de touche d'un attaquant")
	_verifier(
		corps.contains("Morsure de l'essai (%s," % bonus),
		"Le bonus du système ouvre la parenthèse (attendu « Morsure de l'essai (%s, … »)" % bonus
	)
	_verifier(corps.contains("2d4+1"), "Les dés de l'attaque s'écrivent tel quel — jamais lancés")
	_verifier(corps.contains("dégâts"), "…et ils sont annoncés comme des dégâts")
	_verifier(
		corps.contains(GameConstants.get_nom_type_degats(element).to_lower()),
		"L'élément vient de l'effet qui frappe, dans les mots du journal"
	)
	_verifier(corps.contains(Statuts.get_nom(etat)), "L'état que l'attaque peut poser est nommé par le catalogue")
	_verifier(
		corps.contains(str(CHANCE_DE_L_ETAT)),
		"…avec sa chance, telle que l'effet la déclare (%d %%)" % CHANCE_DE_L_ETAT
	)

	# ⭐⭐⭐ ET CE QUI ENCAISSE (demande de l'auteur, 24 déc. 2026 : « sur la fiche d20, tu peux également
	# afficher CA et jets de sauvegardes avec les stats de la créature ») : la classe d'armure, et les trois
	# défenses de sauvegarde — lues, jamais recalculées. La CA est comparée à LA FICHE, la sauvegarde aux RÈGLES
	# (le même lecteur que le dé, et la même valeur qu'un jet de sauvegarde joue), et l'abréviation au CATALOGUE.
	_verifier(
		corps.contains("CA : %d" % monstre.get_stat_totale("classe_armure")),
		"La classe d'armure s'affiche (%d)" % monstre.get_stat_totale("classe_armure")
	)
	var regles_d20 := ReglesD20.new()
	for cle in ReglesD20.DEFENSES_DE_SAUVEGARDE:
		var attendu := "%s %s (%d)" % [
			GameConstants.get_abrege_defense_de_sauvegarde(cle),
			GameConstants.formater_modificateur(monstre.get_stat_totale(cle)),
			regles_d20.valeur_defense_de_sauvegarde(monstre, cle),
		]
		_verifier(corps.contains(attendu), "Le jet de sauvegarde « %s » s'écrit comme sur la feuille de personnage" % attendu)

	_fin("En d20, une attaque de base annonce son bonus, ses dés, son élément et son état")


## ==============================================================================
## 2. LE d100 : CE QU'ELLE POSE, RIEN DE PLUS
## ==============================================================================

func test_en_d100_l_attaque_ne_dit_que_ce_qu_elle_pose() -> void:
	_debut("En d100, une attaque de base n'annonce ni dé ni bonus : seulement ce qu'elle peut poser")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var etat := _etat_du_catalogue()
	var monstre := _monstre(GameConstants.TypeDegats.PERFORANT, etat)
	var corps := _corps_de_la_fiche(monstre)

	_verifier(corps.contains(Statuts.get_nom(etat)), "L'état que l'attaque peut poser est nommé")
	_verifier(corps.contains(str(CHANCE_DE_L_ETAT)), "…avec sa chance")
	# ⭐⭐ LA RAISON EST DANS LA RÈGLE, PAS DANS UN GOÛT : ce système ne lance pas les dés d'une arme, il compare
	# l'Attaque à la Défense — y annoncer « 2d4+1 dégâts de perforant » promettrait un calcul qui n'a pas lieu.
	_verifier(not corps.contains("2d4+1"), "Aucun dé de dégâts : le d100 ne les lance pas pour frapper")
	_verifier(not corps.contains("dégâts"), "…donc aucune ligne de dégâts non plus")
	_verifier(
		corps.contains("Griffes de l'essai") and not corps.contains("Griffes de l'essai ("),
		"Une attaque de base qui ne pose rien ne dit que son nom"
	)

	_fin("En d100, une attaque de base n'annonce ni dé ni bonus : seulement ce qu'elle peut poser")


## ==============================================================================
## 3. LE SRPG : L'ARME SE NOMME, SANS SES DÉS
## ==============================================================================

func test_en_srpg_l_arme_ne_dit_pas_ses_des() -> void:
	_debut("En SRPG, la fiche nomme l'arme tenue et tait ses dés")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	var monstre := _monstre(GameConstants.TypeDegats.PERFORANT, "")
	var arme := _arme_de_l_essai()
	monstre.inventaire.append(arme)
	monstre.equiper_item(arme)
	var corps := _corps_de_la_fiche(monstre)

	_verifier(
		corps.contains("Arme : %s" % arme.get_nom_affiche()),
		"L'arme tenue est nommée (attendu « Arme : %s »)" % arme.get_nom_affiche()
	)
	# ⚠️⚠️ LE CŒUR DE LA DEMANDE : « en srpg affiche uniquement le nom de l'arme c'est tout — le 1d6 + FOR ce
	# système l'ignore ! ». Le mode stratégique ne lance aucun dé de dégâts d'arme (sa seule règle de dégâts est
	# le plancher, voir ReglesStrategiques) : écrire ses dés promettrait une mécanique qu'il ne joue pas.
	_verifier(
		not corps.contains(DES_DE_L_ARME),
		"…sans ses dés, que ce système ignore (« %s »)" % DES_DE_L_ARME
	)
	_verifier(
		not corps.contains("Arme : %s —" % arme.get_nom_affiche()),
		"…et sans le tiret qui les introduisait"
	)

	_fin("En SRPG, la fiche nomme l'arme tenue et tait ses dés")


## ==============================================================================
## 4. LA RÈGLE VAUT POUR TOUS : UNE CAPACITÉ ORDINAIRE SE NOMME, UN POINT
## ==============================================================================

func test_une_capacite_ordinaire_garde_son_nom_seul() -> void:
	_debut("Une capacité qui n'est pas une attaque de base garde son nom seul, dans les trois systèmes")

	var etat := _etat_du_catalogue()
	var noms := ["d20", "d100", "SRPG"]
	for i in range(noms.size()):
		GameState.systeme_de_regles = i as GameConstants.SystemeRegles
		var corps := _corps_de_la_fiche(_monstre(GameConstants.TypeDegats.TRANCHANT, etat))
		_verifier(corps.contains("Rugissement de l'essai"), "[%s] La capacité ordinaire est nommée" % noms[i])
		_verifier(
			not corps.contains("Rugissement de l'essai ("),
			"[%s] …sans parenthèse : rien n'est ajouté à une capacité qui n'est pas une attaque de base" % noms[i]
		)
		_verifier(
			not corps.contains(FORMULE_D_UNE_CAPACITE_ORDINAIRE),
			"[%s] …et ses effets ne s'écrivent pas (%s)" % [noms[i], FORMULE_D_UNE_CAPACITE_ORDINAIRE]
		)

	_fin("Une capacité qui n'est pas une attaque de base garde son nom seul, dans les trois systèmes")
