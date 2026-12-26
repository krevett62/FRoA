extends Control

## LE HARNAIS DE LA FICHE D'ADVERSAIRE (voir Scenes/Hub/popup_fiche_adversaire.gd).
##
## Il monte une créature EN CODE (aucune ressource du projet n'est touchée), lui pose deux états — un poison
## qu'on vient de lui inoculer et une bénédiction —, puis ouvre la petite fiche à plusieurs rangs de
## connaissance pour qu'on VOIE, à l'écran, ce qui se cache et ce qui ne se cache pas.
##
## ⚠️ Les états doivent se voir DÈS LE RANG 0 (demande de l'auteur : « même sur un monstre non identifié,
## ça peut servir de mémoire ») : c'est la première chose à vérifier sur la capture.
##
## Régler `rang` sur 0, 1, 2, 3 ou 4 pour regarder une autre étape de la connaissance.
##
## ⭐⭐⭐ ET LE SYSTÈME SE CHOISIT (24 déc. 2026) : « Projet » prend celui du jeu (d20), « d20 », « d100 » ou
## « SRPG » le forcent — c'est ce qui permet de VOIR les lignes que chacun ajoute : le déplacement partout, les
## quatre dérivées en d100 ET en SRPG, les six valeurs de toucher et l'arme tenue en SRPG seulement.
## ⚠️ Il écrit `GameState.systeme_de_regles`, un réglage GLOBAL : c'est un harnais qu'on regarde, pas un essai
## qui tourne en série (les suites, elles, repartent du socle — voir Tests/socle_du_projet.gd).

@export var rang: int = 0
@export_enum("Projet", "d20", "d100", "SRPG") var systeme: int = 3


func _ready() -> void:
	match systeme:
		1: GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
		2: GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
		3: GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG

	var monstre := FicheEntite.new()
	monstre.nom = "Gnoll de la fosse"
	monstre.level = 3
	monstre.pv_max = 22
	monstre.pv_actuels = 11
	monstre.nb_attaques = 2
	monstre.force = 15
	monstre.dexterite = 12
	monstre.constitution = 14
	# ⭐ LES SEPT DU SRPG : ce que ses six valeurs de toucher lisent (voir ReglesStrategiques.skill/speed/
	# magie/resistance/luck, qui passent par get_stat_totale). ⚠️ LES QUATRE DÉRIVÉES NE SE POSENT PAS : en d100
	# comme en SRPG elles PARTENT d'une caractéristique (« Att = Force + bonus », voir FicheEntite.get_stat_totale
	# et GameConstants.STATS_DERIVEES_D100) — les écrire ici serait un doublon que le moteur refuse.
	monstre.agilite = 9
	monstre.intelligence = 6
	monstre.mental = 8
	monstre.chance = 7
	monstre.resistances[GameConstants.TypeDegats.TRANCHANT] = 25
	monstre.reduction[GameConstants.TypeDegats.PERFORANT] = 3
	monstre.mr = 15
	monstre.appliquer_statut("poison")
	monstre.appliquer_statut("blessing")

	# ⭐ L'ARME TENUE : montée en code comme le reste (un type, un emplacement, des dés), pour que la ligne
	# « Arme : … » du SRPG ait quelque chose à dire.
	var arme := FicheItem.new()
	arme.id = "epee_de_la_fosse"
	arme.nom = "Épée large"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_value = "1d8"
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	monstre.inventaire.append(arme)
	monstre.equiper_item(arme)

	# ⭐⭐⭐ DEUX ATTAQUES DE BASE (24 déc. 2026) : la fiche doit les détailler — « Morsure (+5, 1d6+3 dégâts de
	# perforant + Poison 30 %) » en d20, « Morsure (Poison 30 %) » en d100, et rien de plus en SRPG. Montées en
	# code comme le reste, avec leur effet de TOUCHE (c'est lui que le combat lit, voir get_effets_pour).
	monstre.capacites_innées.append(_attaque("Morsure", "1d6+3", GameConstants.TypeDegats.PERFORANT, "poison", 30))
	monstre.capacites_innées.append(
		_attaque("Griffes", "1d4+2", GameConstants.TypeDegats.TRANCHANT, "", 100)
	)

	var fiche := PopupFicheAdversaire.new()
	add_child(fiche)
	fiche.ouvrir(monstre, rang)
	# ⭐ On la CENTRE dans la fenêtre : la petite fiche se pose au milieu de l'écran, comme un panneau.
	await get_tree().process_frame
	fiche.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	print("harness — rang affiché : ", fiche.get_rang_affiche())
	# ⭐ LES DEUX RANGS D'ESSENTIEL : celui qu'on regarde, et le tout-premier (le titre, les « ??? » et les
	# points de vie dont seul le maximum est connu : « ??? / 22 »).
	print("harness — rang 0 : ", DescriptionAdversaire.get_texte(monstre, 0).replace("\n", " | "))
	print("harness — rang maximal : ",
		DescriptionAdversaire.get_texte(monstre, DescriptionAdversaire.get_rang_maximal()).replace("\n", " | "))
	print("harness — États : ", PopupFicheAdversaire.get_texte_des_etats(monstre))
	print("harness — titre : ", DescriptionAdversaire.get_titre(monstre, rang))

	# ⭐⭐⭐ LES TROIS SYSTÈMES À LA SUITE (24 déc. 2026) : la ligne d'une attaque de base change de FORME selon le
	# système (voir DescriptionAdversaire._ligne_d_attaque) — un harnais le MONTRE au lieu de le laisser supposer.
	var systeme_affiche := GameState.systeme_de_regles
	var noms := ["d20", "d100", "SRPG"]
	print("harness — l'attaque de base, dans les trois systèmes :")
	for i in range(noms.size()):
		GameState.systeme_de_regles = i as GameConstants.SystemeRegles
		var corps: String = DescriptionAdversaire.get_corps(monstre, DescriptionAdversaire.get_rang_maximal())
		print("  %s : %s" % [noms[i], corps.replace("\n", " | ")])
	GameState.systeme_de_regles = systeme_affiche


## UNE ATTAQUE DE BASE D'ESSAI : un effet de TOUCHE qui frappe, et — quand on en donne un — un effet qui pose un
## état avec sa chance. C'est exactement ce qu'un monstre importé porte (voir Outils/monstres_5e_vers_tres.gd).
func _attaque(nom: String, des: String, element: GameConstants.TypeDegats, etat: String, chance: int) -> FicheCapacite:
	var capacite := FicheCapacite.new()
	capacite.nom = nom
	capacite.id = "%s_de_la_fosse" % nom.to_lower()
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
