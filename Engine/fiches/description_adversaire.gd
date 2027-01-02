class_name DescriptionAdversaire
extends RefCounted

## Ce qu'on sait d'un adversaire — le texte, et rien que le texte.
##
## À partir d'une `FicheEntite` et d'un RANG de connaissance (voir `Identification`), rend le texte que
## l'écran affichera ; ce qui n'est pas connu s'écrit « ??? ». Aucun dé n'est lancé ici : le jet vit dans
## `Identification`, et le rang en vient.
##
## Les sections, dans l'ordre des seuils (`GameConstants.IDENTIFICATION_SEUILS` en d20,
## `IDENTIFICATION_SEUILS_D100` / `IDENTIFICATION_DIFFICULTE_D100` en d100) :
##   1. les CARACTÉRISTIQUES (le nom, lui, est le TITRE de la fiche) ;
##   2. les POINTS DE VIE — « hp: X/Y ou ??? / Y (si une seule partie découverte) » ;
##   3. les ATTAQUES & CAPACITÉS ;
##   4. les RÉSISTANCES (et ce qu'elles comprennent : réductions, RM, DIS).
## Rien de nul ne s'écrit : une caractéristique à 0 ou une résistance à 0 % ne font pas une ligne, et une
## section ouverte mais vide dit « aucune ».

## Ce qui s'écrit à la place de ce qu'on ignore.
const INCONNU := "???"

## Ce qu'écrit une section OUVERTE qui n'a rien à dire (même mot que la fiche de personnage).
const RIEN := "COMMON_AUCUNE_MINUSCULE_TEXT"

## Les sections, dans l'ordre où elles s'ouvrent. `rang` est le niveau de connaissance qu'il faut
## ATTEINDRE pour que la section cesse de dire « ??? ». L'ORDRE est celui des seuils, un par section —
## `Identification` s'appuie là-dessus pour compter les rangs.
const SECTIONS: Array = [
	{"id": "caracteristiques", "titre": "ADVERSAIRE_SECTION_CARACTERISTIQUES_TITLE", "rang": 1},
	{"id": "hp", "titre": "ADVERSAIRE_SECTION_HP_TITLE", "rang": 2},
	{"id": "attaques", "titre": "ADVERSAIRE_SECTION_ATTAQUES_TITLE", "rang": 3},
	{"id": "resistances", "titre": "ADVERSAIRE_SECTION_RESISTANCES_TITLE", "rang": 4},
]


## Le rang le plus haut que le catalogue connaît : un appelant qui veut « tout savoir » n'a pas à
## écrire un chiffre (et n'aura pas à le corriger si une section s'ajoute).
static func get_rang_maximal() -> int:
	var haut := 0
	for section in SECTIONS:
		haut = maxi(haut, int(section["rang"]))
	return haut


## La section est-elle ouverte à ce rang-là ? Publique, pour qu'un écran puisse composer sa propre mise
## en page (en-têtes, couleurs) sans réécrire la règle des rangs.
static func est_ouverte(section: Dictionary, rang: int) -> bool:
	return rang >= int(section.get("rang", 0))


## Le NOM de la créature est-il connu à ce rang ? C'est l'ouverture du premier seuil (celui des
## caractéristiques) qui le décide — le même seuil que `get_titre`, dit ici pour que le journal et les
## écrans n'aient pas à recopier le numéro du seuil. Faux au rang 0 : on ne connaît pas encore son nom.
static func le_nom_est_connu(rang: int) -> bool:
	return est_ouverte(_section("caracteristiques"), rang)


## Le titre de la créature : son nom dès que la première section est ouverte, « ??? » (ou son nom
## d'attente) avant — avant ce seuil, on ne sait même pas à quoi on a affaire.
##
## `nom_origine` est le nom de la créature si l'appelant le connaît : un groupe d'ennemis RENOMME ses
## instances (« Acolyte A », voir GroupeEnnemis) pour qu'on les distingue en combat, et la fiche parle
## de l'ESPÈCE — `GroupeEnnemis.nom_groupe` garde le nom d'origine. Vide, on retombe sur le nom de
## l'instance.
static func get_titre(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	if le_nom_est_connu(rang):
		return nom_origine if not nom_origine.is_empty() else adversaire.nom
	# Le nom qu'on lui donne faute de le connaître : « nom_inconnu », le pendant de
	# `FicheItem.nom_non_identifie` — une silhouette se décrit même quand on ignore son nom.
	# Vide, on retombe sur « ??? » — la règle du zéro, comme partout.
	return adversaire.nom_inconnu if not adversaire.nom_inconnu.is_empty() else INCONNU


## Le texte complet : le titre, puis chaque section — ouverte, ou « ??? ». C'est ce qu'on écrit dans un
## journal ou une info-bulle, là où il n'y a pas de label pour porter le titre à part.
static func get_texte(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	return "[b]%s[/b]\n%s" % [get_titre(adversaire, rang, nom_origine), get_corps(adversaire, rang)]


## Les sections seules, sans le titre : la petite fiche a un label pour le titre, et donner `get_texte` à
## un écran qui l'affiche montrerait le nom de la créature DEUX FOIS.
static func get_corps(adversaire: FicheEntite, rang: int) -> String:
	if adversaire == null:
		return ""
	var lignes := PackedStringArray()
	# Ce qu'elle est, en quelques mots (voir FicheEntite.description) : avant l'identité, elle se tait —
	# même règle que le titre (voir get_titre).
	if rang >= 1 and not adversaire.description.strip_edges().is_empty():
		lignes.append(adversaire.description.strip_edges())
	for section in SECTIONS:
		lignes.append("")
		lignes.append("[b]%s[/b]" % Traduction.texte(str(section["titre"])))
		# Fermée et vide ne sont pas la même chose : une section fermée affiche « ??? » (on ignore), une
		# section OUVERTE qui n'a rien à annoncer affiche « aucune » (on sait, et il n'y a rien).
		if not est_ouverte(section, rang):
			lignes.append(INCONNU)
			continue
		var corps := _texte_de_section(adversaire, str(section["id"]), rang)
		lignes.append(corps if not corps.is_empty() else Traduction.texte(RIEN))
	return "\n".join(lignes)


## Une section de la table, par son identifiant — pour ne jamais dépendre de son ORDRE.
static func _section(id: String) -> Dictionary:
	for section in SECTIONS:
		if str(section["id"]) == id:
			return section
	return {}


## Le corps d'UNE section. Vide quand elle est fermée — l'appelant écrit alors « ??? ».
static func _texte_de_section(adversaire: FicheEntite, id: String, rang: int) -> String:
	if not est_ouverte(_section(id), rang):
		return ""
	match id:
		"caracteristiques":
			return _caracteristiques(adversaire)
		"hp":
			return _hp(adversaire, rang)
		"attaques":
			return _attaques(adversaire)
		"resistances":
			return _resistances(adversaire)
	return ""


## Les caractéristiques du SYSTÈME DE LA PARTIE : le d20 n'a ni Mental ni Agilité, le d100 n'a ni Sagesse
## ni Chance, c'est `GameConstants` qui tranche. Le NOM de la créature n'est pas ici : c'est le titre de la
## fiche (voir `get_titre`).
##
## Puis ce qui compte pour se battre : le déplacement, et selon le système les quatre dérivées (d100 et
## SRPG), la CA et les trois défenses de sauvegarde (d20), les six valeurs de toucher (SRPG). Le SRPG se
## lit comme le d100 pour les dérivées (il en descend) et AJOUTE ses six valeurs ; le d20 n'a aucune
## dérivée. C'est le partage de la feuille de personnage (`PopupFichePerso.est_le_d20` / `est_le_srpg`).
## Tout se LIT, rien ne se RECALCULE ici : déplacement par `get_vitesse_cases_totale` (la porte que
## `ReglesTactiques.points_de_mouvement` joue), dérivées par `get_stat_totale` avec les sigles du SYSTÈME
## (`GameConstants.get_abrege_stat_derivee`), toucher par `ReglesStrategiques` — une fiche qui referait
## un calcul annoncerait autre chose que le jet.
## L'arme tenue est montrée : elle se VOIT en combat, ce n'est donc pas une connaissance à gagner (son
## nom affiché, et ses dés quand le système en lance — `FicheItem.get_degats_texte` se tait en d100).
static func _caracteristiques(adversaire: FicheEntite) -> String:
	var lignes := PackedStringArray()
	var morceaux := PackedStringArray()
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		var total := adversaire.get_stat_totale(cle)
		if total == 0:
			continue
		morceaux.append("%s %d" % [GameConstants.get_abrege_stat(cle), total])
	if not morceaux.is_empty():
		lignes.append("  ·  ".join(morceaux))

	# Le déplacement, dans tous les systèmes, dans les mots de la feuille de personnage (« Déplacement :
	# N cases », voir popup_fiche_perso) : deux façons de le dire feraient deux valeurs à vérifier.
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_DEPLACEMENT_CASES") % adversaire.get_vitesse_cases_totale())

	# Pour le d20, ce qui encaisse et ce qui résiste : sa classe d'armure, puis ses TROIS DÉFENSES DE
	# SAUVEGARDE, écrites comme la feuille de personnage (« VIG +3 (13) » : le modificateur, puis la
	# valeur, qui vaut 10 + la sauvegarde comme la CA vaut 10 + l'armure).
	#
	# Rien n'est recalculé ni recopié : la CA se LIT (`get_stat_totale`), la sauvegarde et sa valeur
	# viennent de `ReglesD20` (le même lecteur que le dé), l'ORDRE des trois est celui des RÈGLES
	# (`ReglesD20.DEFENSES_DE_SAUVEGARDE`) et leurs MOTS ceux du CATALOGUE
	# (`GameConstants.get_abrege_defense_de_sauvegarde`).
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_CA") % adversaire.get_stat_totale("classe_armure"))
		var regles_d20 := ReglesD20.new()
		var defenses := PackedStringArray()
		for cle in ReglesD20.DEFENSES_DE_SAUVEGARDE:
			defenses.append("%s %s (%d)" % [
				GameConstants.get_abrege_defense_de_sauvegarde(cle),
				GameConstants.formater_modificateur(adversaire.get_stat_totale(cle)),
				regles_d20.valeur_defense_de_sauvegarde(adversaire, cle),
			])
		lignes.append("   ".join(defenses))

	# Les quatre dérivées (d100 et SRPG) : ce qui touche et ce qui encaisse, avec les abrégés du système.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("attaque"), adversaire.get_stat_totale("attaque"),
			GameConstants.get_abrege_stat_derivee("magie"), adversaire.get_stat_totale("magie")
		])
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("defense"), adversaire.get_stat_totale("defense"),
			GameConstants.get_abrege_stat_derivee("mdf"), adversaire.get_stat_totale("mdf")
		])

	# Les six valeurs de toucher du SRPG (PRE, ESQ, CRT, EVI, FOC, EGD) : les deux moitiés de ses deux
	# formules — l'arme pour PRE et CRT, le pouvoir pour FOC et RFL — et leurs deux défenses (ESQ, EVI).
	# Elles remplacent la RM et la DIS, que ce système ne juge pas (voir `_resistances`, qui les tait).
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.SRPG:
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("precision"), ReglesStrategiques.precision(adversaire),
			GameConstants.get_sigle_valeur_de_combat("esquive"), ReglesStrategiques.esquive(adversaire)
		])
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("critique"), ReglesStrategiques.critique(adversaire),
			GameConstants.get_sigle_valeur_de_combat("evitement"), ReglesStrategiques.evitement(adversaire)
		])
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("puissance_magique"),
			ReglesStrategiques.puissance_magique(adversaire),
			GameConstants.get_sigle_valeur_de_combat("reflet_magique"),
			ReglesStrategiques.reflet_magique(adversaire)
		])
		# Et l'arme qu'elle manie : sans elle, PRE et CRT ne disent pas avec quoi elle frappe. SON NOM
		# SEUL, SANS LES DÉS : le mode stratégique ne lance aucun dé de dégâts d'arme (la seule règle de
		# dégâts qu'il ajoute au d100 est le PLANCHER, voir ReglesStrategiques.plancher_des_degats), donc
		# « 1d6 + FOR » y promettrait une mécanique que ce système ne joue pas.
		var arme := adversaire.get_arme_equipee()
		if arme != null:
			lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ARME") % arme.get_nom_affiche())

	return "\n".join(lignes)


## « hp: X/Y ou ??? / Y (si une seule partie découverte) ». Le maximum se découvre AVANT ce qu'il lui
## reste : tant qu'on n'a que lui, c'est « ??? » qui occupe la première place.
## On lit donc le rang de LA SECTION SUIVANTE (les attaques), qui est celui de la découverte des PV
## restants — même seuil que dans la mécanique d'origine (« Seuil 3: pv_actuels, pouvoirs »).
static func _hp(adversaire: FicheEntite, rang: int) -> String:
	# `get_pv_max_totale()` ET NON LE CHAMP : c'est le point de lecture des PV maximum, et le seul juste
	# (voir FicheEntite). Un monstre doté d'un objet ou d'un état qui touche PV_MAX passe par ici.
	if rang >= int(_section("attaques").get("rang", 0)):
		return "%d / %d" % [adversaire.pv_actuels, adversaire.get_pv_max_totale()]
	return "%s / %d" % [INCONNU, adversaire.get_pv_max_totale()]


## Les attaques & capacités : combien de coups il porte, et ce dont il est capable. Les capacités sont
## celles qu'il PEUT réellement lancer (voir FicheEntite.get_capacites_utilisables) : une capacité hors
## règles ne se montre pas. Un seul coup ne s'annonce pas (c'est le cas ordinaire).
static func _attaques(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	if adversaire.nb_attaques > 1:
		morceaux.append(Traduction.texte("ADVERSAIRE_ATTAQUES_TEXT") % adversaire.nb_attaques)
	for capacite in adversaire.get_capacites_utilisables():
		if capacite != null:
			morceaux.append(_ligne_d_attaque(adversaire, capacite))
	return "  ·  ".join(morceaux)


## La ligne d'une attaque de base, par système : en d20 « Nom (+att, xdy+5 dégâts d'élément + état) », en
## d100 « morsure (poison 30%) », les dégâts du d100 se calculant autrement.
##
## Rien ne se recalcule ici, et aucun dé ne se lance : le bonus de touche vient du TEXTE DES RÈGLES du
## système (`ReglesCombat.texte_attaque`, celui que la feuille de personnage montre aussi), les dés de
## l'EFFET qui frappe (`get_effets_pour(true)`), l'élément de `get_element_declare`, et la chance de
## l'état de l'EFFET qui le porte (`EffetCapacite.chance`).
##
## Le d100 n'annonce aucun dégât : son système compare l'Attaque à la Défense — n'y écrire que ce que
## l'attaque peut POSER. Le SRPG ne change rien à cette ligne (ses six valeurs disent le reste).
static func _ligne_d_attaque(adversaire: FicheEntite, capacite: FicheCapacite) -> String:
	if capacite == null:
		return ""
	# Une capacité qui n'est pas une ATTAQUE DE BASE n'a rien de plus à dire que son nom (un sort, une aptitude) :
	# c'est `FicheEntite.est_attaque_de_base` qui tranche, jamais ce fichier.
	if not adversaire.est_attaque_de_base(capacite):
		return capacite.nom

	var morceaux := PackedStringArray()
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20:
		var bonus := _bonus_de_touche(adversaire, capacite)
		if not bonus.is_empty():
			morceaux.append(bonus)

	# Les dégâts, puis ce qu'ils POSENT — « 1d8+3 dégâts de perforant + Poison 30 % » : l'état vient
	# après les dés.
	var texte := _degats_de_l_attaque(adversaire, capacite)
	var etats := _etats_de_l_attaque(capacite)
	if not etats.is_empty():
		var suite := " + ".join(etats)
		texte = suite if texte.is_empty() else "%s + %s" % [texte, suite]
	if not texte.is_empty():
		morceaux.append(texte)

	if morceaux.is_empty():
		return capacite.nom
	return "%s (%s)" % [capacite.nom, ", ".join(morceaux)]


## Le bonus de touche d'UNE capacité, tel que le dé l'utilise : celui d'un JET DE SORT quand la capacité en
## est un (les mots de `ReglesD20._bonus_de_touche`, la règle unique), celui de l'attaquant sinon — écrit
## par le système lui-même, jamais reformaté ici.
static func _bonus_de_touche(adversaire: FicheEntite, capacite: FicheCapacite) -> String:
	# La même condition que `ReglesD20._bonus_de_touche` : une capacité qui DÉCLARE sa caractéristique se
	# joue sur elle, même sans le drapeau `is_spell_attack` — c'est le cas de toute attaque de base d'un
	# monstre (le Cimeterre d'un gobelin se joue à la Dextérité). Ne lire que le drapeau annoncerait un
	# autre toucher que le dé. Et `utilise_l_arme` l'emporte : le coup suit le chemin de l'arme.
	if not capacite.utilise_l_arme \
			and (capacite.is_spell_attack or capacite.stat_attaque != GameConstants.Abilities.NONE):
		return GameConstants.formater_modificateur(capacite.get_attaque_de_sort(adversaire))
	var regles := GameState.get_regles()
	if regles == null:
		return ""
	return regles.texte_attaque(adversaire)


## Les dés d'une attaque, dans les mots du journal : « 1d8+3 dégâts de perforant ». Vide là où le système
## ne lance pas de dé (le d100) et quand rien ne frappe.
##
## `formule` est la valeur ÉCRITE sur l'effet, jamais un tirage : « 2d6+3 » s'affiche tel quel. Un effet qui
## nomme quand même sa caractéristique voit son abrégé s'ajouter, comme la ligne de dégâts d'une arme.
static func _degats_de_l_attaque(adversaire: FicheEntite, capacite: FicheCapacite) -> String:
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return ""
	var formules := PackedStringArray()
	for effet in capacite.get_effets_pour(true):
		if effet == null or effet.type != GameConstants.Effect.DAMAGE:
			continue
		var formule := effet.formule.strip_edges()
		if formule.is_empty() or formule == "0":
			continue
		if effet.stat_effet != GameConstants.Abilities.NONE:
			var abrege := GameConstants.get_abrege_caracteristique(effet.stat_effet)
			if not abrege.is_empty():
				formule += " + " + abrege
		formules.append(formule)
	if formules.is_empty():
		return ""
	var texte := " + ".join(formules) + Traduction.texte("ADVERSAIRE_DEGATS_DE_L_ATTAQUE_TEXT")
	var element := capacite.get_element_declare(adversaire)
	if element != GameConstants.TypeDegats.AUCUN:
		# La même phrase que le journal (« 12 dégâts de feu ») : c'est `JournalDeCombat.avec_de` qui pose
		# le « de », l'élision comprise.
		texte += JournalDeCombat.avec_de(GameConstants.get_nom_type_degats(element).to_lower())
	return texte


## Ce qu'une attaque peut POSER : « Poison 30 % ». Le catalogue les nomme (`Statuts.get_nom`, qui rend
## l'identifiant brut quand il ne le connaît pas), et la chance est celle de L'EFFET qui le porte — un état
## toujours posé (100 %) ne s'annonce pas.
##
## Un par état, et par effet : un effet en porte autant qu'il veut, et c'est la porte de l'effet qui les
## rend. Un pouvoir du CLASSEUR garde son champ d'état dans son groupe d100 — c'est `get_etat_pose` qui
## répond, sans chance à annoncer (le classeur pose son état d'un bloc).
static func _etats_de_l_attaque(capacite: FicheCapacite) -> PackedStringArray:
	var morceaux := PackedStringArray()
	for effet in capacite.get_effets_pour(true):
		if effet == null:
			continue
		for etat_de_l_effet in effet.les_etats_infliges():
			morceaux.append(_etat_en_clair(etat_de_l_effet, effet.chance))
	if morceaux.is_empty():
		var pose := capacite.get_etat_pose()
		if not pose.is_empty():
			morceaux.append(_etat_en_clair(pose, 100))
	return morceaux


static func _etat_en_clair(identifiant: String, chance: int) -> String:
	var nom := Statuts.get_nom(identifiant)
	if chance >= 100:
		return nom
	return "%s %d %%" % [nom, chance]


## Les résistances : ce qu'il encaisse (en POURCENTAGES : 100 % = immunité, au-delà il absorbe), ce qu'il
## retranche (les réductions), puis ses deux protections de haut niveau — la RM et la DIS.
static func _resistances(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for type_degat in adversaire.resistances:
		var valeur := int(adversaire.resistances[type_degat])
		if valeur != 0:
			morceaux.append("%s %d%%" % [GameConstants.get_nom_type_degats(type_degat), valeur])
	for type_degat in adversaire.reduction:
		var valeur := adversaire.get_reduction_totale(type_degat)
		if valeur != 0:
			morceaux.append("%s -%d" % [GameConstants.get_nom_type_degats(type_degat), valeur])
	var rm := adversaire.get_stat_totale("mr")
	if rm != 0:
		morceaux.append(Traduction.texte("ADVERSAIRE_RESISTANCES_TEXT_RM") % rm)
	# La résistance aux états : le second chiffre « MagicResist% » de Wizardry, et la seule des défenses
	# qui ne se voie pas à l'œuvre — elle se lit donc ICI, entre la RM (les sorts qui frappent) et la
	# DIS (les coups qui se jettent).
	var rm_etats := adversaire.get_stat_totale("statuts_resistance")
	if rm_etats != 0:
		morceaux.append(Traduction.texte("ADVERSAIRE_RESISTANCES_TEXT_RM_ETATS") % rm_etats)
	var dis := adversaire.get_stat_totale("dissimulation")
	if dis != 0:
		morceaux.append(Traduction.texte("ADVERSAIRE_RESISTANCES_TEXT_DIS") % dis)
	return "  ·  ".join(morceaux)
