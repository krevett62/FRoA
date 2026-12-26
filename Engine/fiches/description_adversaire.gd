class_name DescriptionAdversaire
extends RefCounted

## ⭐⭐⭐ CE QU'ON SAIT D'UN ADVERSAIRE — LE TEXTE, ET RIEN QUE LE TEXTE.
##
## Demande de l'auteur (8 déc. 2026) : « on a déjà une feuille pour les statistiques de personnage,
## j'aimerais quelque chose de similaire mais un peu moins grand pour afficher des informations sur les
## adversaires, mais ces informations pourront être variables selon des conditions ou même être juste des
## ??? (lié à l'utilisation de la compétence connaissance) ».
##
## ⇒ CE FICHIER EST LA RÈGLE : à partir d'un adversaire — une `FicheEntite`, comme tout le monde dans ce
## jeu — et d'un RANG de connaissance (voir `Identification`), il rend le texte que l'écran affichera. Ce
## qui n'est pas connu s'écrit « ??? ». Un écran qui voudra la fiche d'un adversaire n'aura qu'à poser ce
## texte dans un label : il n'a aucune règle à connaître.
##
## ⭐⭐⭐ LES SECTIONS SONT CELLES DE L'AUTEUR, dans l'ordre de SES quatre seuils (voir
## `GameConstants.IDENTIFICATION_SEUILS`, qui porte les DD) — et dans l'ordre qu'il a redonné le 8 déc. :
##   1. les CARACTÉRISTIQUES (le nom, lui, est le TITRE de la fiche) ;
##   2. les POINTS DE VIE — « hp: X/Y ou ??? / Y (si une seule partie découverte) » ;
##   3. les ATTAQUES & CAPACITÉS ;
##   4. les RÉSISTANCES (et ce qu'elles comprennent : réductions, RM, DIS).
##
## ⚠️⚠️ IL NE LANCE AUCUN DÉ : le jet vit dans `Identification`, et le rang en vient. Cette fonction ne
## connaît que le RÉSULTAT — c'est ce qui permet de le tirer d'un bestiaire, d'un objet identifié ou du
## simple fait d'avoir déjà touché la créature : autant de conditions, un seul lecteur.
##
## ⚠️ LA RÈGLE DU ZÉRO, COMME PARTOUT : rien de nul ne s'écrit. Une caractéristique à 0, une résistance à
## 0 % ne font pas une ligne — une section ouverte mais vide dit « aucune », jamais douze zéros.

## Ce qui s'écrit à la place de ce qu'on ignore.
const INCONNU := "???"

## Ce qu'écrit une section OUVERTE qui n'a rien à dire (même mot que la fiche de personnage).
const RIEN := "aucune"

## LES SECTIONS, DANS L'ORDRE OÙ ELLES S'OUVRENT. `rang` est le niveau de connaissance qu'il faut
## ATTEINDRE pour que la section cesse de dire « ??? ». ⚠️ L'ORDRE EST CELUI DES SEUILS de l'auteur : la
## première section s'ouvre au premier seuil, la deuxième au deuxième, et ainsi de suite — et `Identification`
## s'appuie là-dessus pour compter les rangs.
const SECTIONS: Array = [
	{"id": "caracteristiques", "titre": "CARACTÉRISTIQUES", "rang": 1},
	{"id": "hp", "titre": "hp", "rang": 2},
	{"id": "attaques", "titre": "ATTAQUES & CAPACITÉS", "rang": 3},
	{"id": "resistances", "titre": "RÉSISTANCES", "rang": 4},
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


## ⭐ LE TITRE DE LA CRÉATURE : son nom dès que la première section est ouverte, « ??? » (ou son nom
## d'attente) avant — c'est la demande de l'auteur au premier seuil : avant lui, on ne sait même pas à quoi
## on a affaire.
##
## ⭐⭐ `nom_origine` EST LE NOM DE LA CRÉATURE, SI L'APPELANT LE CONNAÎT (demande de l'auteur, 8 déc. 2026 :
## « juste indique le nom d'origine de la créature "Acolyte", le A/B/C en fonction du premier du groupe on
## peut l'enlever dans la fiche »). Un groupe d'ennemis RENOMME ses instances (« Acolyte A », « Acolyte B »,
## voir GroupeEnnemis) pour qu'on puisse les distinguer en combat ; la fiche, elle, parle de l'ESPÈCE — et
## c'est `GroupeEnnemis.nom_groupe` qui garde le nom d'origine. Vide, on retombe sur le nom de l'instance.
static func get_titre(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	if est_ouverte(_section("caracteristiques"), rang):
		return nom_origine if not nom_origine.is_empty() else adversaire.nom
	# ⭐⭐ LE NOM QU'ON LUI DONNE FAUTE DE LE CONNAÎTRE : « nom_inconnu », le pendant de
	# `FicheItem.nom_non_identifie`. Ça vaut mieux qu'un « ??? » : une silhouette se décrit (« Forme
	# voûtée, à quatre pattes ») même quand on ignore son nom.
	# ⚠️ Vide, on retombe sur « ??? » — la règle du zéro, comme partout.
	return adversaire.nom_inconnu if not adversaire.nom_inconnu.is_empty() else INCONNU


## ⭐ LE TEXTE COMPLET : le titre, puis chaque section — ouverte, ou « ??? ». C'est ce qu'on écrit dans un
## journal ou une info-bulle, là où il n'y a pas de label pour porter le titre à part.
static func get_texte(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	return "[b]%s[/b]\n%s" % [get_titre(adversaire, rang, nom_origine), get_corps(adversaire, rang)]


## ⭐⭐ LES SECTIONS SEULES, SANS LE TITRE (demande de l'auteur, 8 déc. 2026 : la petite fiche a un label
## pour le titre). ⚠️ CONSTATÉ À L'ÉCRAN : en donnant `get_texte` à un écran qui affiche déjà le titre, on
## voyait le nom de la créature DEUX FOIS — une fois en grand, une fois en tête du corps.
static func get_corps(adversaire: FicheEntite, rang: int) -> String:
	if adversaire == null:
		return ""
	var lignes := PackedStringArray()
	# ⭐⭐⭐ CE QU'ELLE EST, EN QUELQUES MOTS (voir FicheEntite.description) : AVANT L'IDENTITÉ, ELLE SE TAIT.
	# Une description d'espèce en dit plus long que n'importe quel nom, et le joueur ne doit rien apprendre
	# qu'il n'a pas gagné — c'est la même règle que le titre (voir get_titre).
	if rang >= 1 and not adversaire.description.strip_edges().is_empty():
		lignes.append(adversaire.description.strip_edges())
	for section in SECTIONS:
		lignes.append("")
		lignes.append("[b]%s[/b]" % str(section["titre"]))
		# ⚠️⚠️ FERMÉE ET VIDE NE SONT PAS LA MÊME CHOSE, et le texte doit le dire : une section fermée
		# affiche « ??? » (on ignore), une section OUVERTE qui n'a rien à annoncer affiche « aucune » (on
		# sait, et il n'y a rien). MESURÉ : sans cette distinction, une créature sans résistance montrait
		# « ??? » devant ses résistances au rang maximal — on aurait cru qu'on les ignorait encore.
		if not est_ouverte(section, rang):
			lignes.append(INCONNU)
			continue
		var corps := _texte_de_section(adversaire, str(section["id"]), rang)
		lignes.append(corps if not corps.is_empty() else RIEN)
	return "\n".join(lignes)


## Une section de la table, par son identifiant — pour ne jamais dépendre de son ORDRE.
static func _section(id: String) -> Dictionary:
	for section in SECTIONS:
		if str(section["id"]) == id:
			return section
	return {}


## ⚠️ LE CŒUR : le corps d'UNE section. Vide quand elle est fermée — l'appelant écrit alors « ??? ».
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


## LES CARACTÉRISTIQUES, CELLES DU SYSTÈME DE LA PARTIE : le d20 n'a ni Mental ni Agilité, le d100 n'a ni
## Sagesse ni Chance. C'est `GameConstants` qui tranche, comme pour la fiche de personnage. ⚠️ Le NOM de la
## créature n'est pas ici : c'est le titre de la fiche (voir `get_titre`).
##
## ⭐⭐⭐ PUIS CE QUI COMPTE POUR SE BATTRE (24 déc. 2026, demandes de l'auteur : « sur la fiche des ennemis tu
## peux ajouter leur valeur déplacement avec leur stats, ainsi que leur stats secondaires dans les systèmes
## d100/srpg », et « spécifiquement pour le système SRPG … ajoute également les 6 valeurs utilisées pour la
## touche (PRE, CRT, ESQ, etc…) et l'arme utilisée par l'unité »).
##
## ⚠️⚠️ TOUT SE LIT, RIEN NE SE RECALCULE ICI : le déplacement par `get_vitesse_cases_totale` — la porte que le
## plateau tactique et stratégique joue (`ReglesTactiques.points_de_mouvement`) —, les quatre dérivées par
## `get_stat_totale` avec les sigles DU SYSTÈME (`GameConstants.get_abrege_stat_derivee`), et les six valeurs de
## toucher par `ReglesStrategiques` (les mêmes fonctions que le dé). Une fiche qui referait un calcul
## annoncerait autre chose que le jet.
##
## ⚠️ LE SRPG SE LIT COMME LE d100 pour les quatre dérivées — il en descend (Att/Mag/Def/Mdf) —, et il AJOUTE
## ses six valeurs ; le d20, lui, n'a aucune dérivée à lui. C'est exactement le partage de la feuille de
## personnage (voir `PopupFichePerso.est_le_d20` / `est_le_srpg`), écrit de ce côté-ci parce qu'un fichier du
## MOTEUR ne peut pas dépendre d'un écran.
##
## ⭐ ET L'ARME TENUE EST MONTRÉE : elle se VOIT en combat (la créature la porte), elle n'est donc pas une
## connaissance à gagner. Son identifiant, son nom affiché (un objet non identifié garde le sien) et ses dés
## quand son système en lance (`FicheItem.get_degats_texte` se tait en d100, qui compare Attaque à Défense).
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

	# ⭐ LE DÉPLACEMENT, DANS TOUS LES SYSTÈMES, ET DANS LES MOTS DE LA FEUILLE DE PERSONNAGE (« Déplacement :
	# N cases », voir popup_fiche_perso) : deux façons de le dire feraient deux valeurs à vérifier.
	lignes.append("Déplacement : %d cases" % adversaire.get_vitesse_cases_totale())

	# ⭐⭐⭐ ET POUR LE d20, CE QUI ENCAISSE ET CE QUI RÉSISTE (demande de l'auteur, 24 déc. 2026 : « sur la fiche
	# d20, tu peux également afficher CA et jets de sauvegardes avec les stats de la créature ») : sa classe
	# d'armure, puis ses TROIS DÉFENSES DE SAUVEGARDE — écrites comme la feuille de personnage les écrit
	# (« VIG +3 (13) » : le modificateur, puis la valeur, qui vaut 10 + la sauvegarde, exactement comme la CA
	# vaut 10 + l'armure).
	#
	# ⚠️⚠️ RIEN N'EST RECALCULÉ, RIEN N'EST RECOPIÉ : la CA se LIT sur la fiche (`get_stat_totale`), la
	# sauvegarde et sa valeur viennent de `ReglesD20` — le même lecteur que le dé de sauvegarde —, l'ORDRE des
	# trois est celui des RÈGLES (`ReglesD20.DEFENSES_DE_SAUVEGARDE`) et leurs MOTS ceux du CATALOGUE
	# (`GameConstants.get_abrege_defense_de_sauvegarde`, où ils vivent depuis que CETTE fiche les écrit aussi).
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20:
		lignes.append("CA : %d" % adversaire.get_stat_totale("classe_armure"))
		var regles_d20 := ReglesD20.new()
		var defenses := PackedStringArray()
		for cle in ReglesD20.DEFENSES_DE_SAUVEGARDE:
			defenses.append("%s %s (%d)" % [
				GameConstants.get_abrege_defense_de_sauvegarde(cle),
				GameConstants.formater_modificateur(adversaire.get_stat_totale(cle)),
				regles_d20.valeur_defense_de_sauvegarde(adversaire, cle),
			])
		lignes.append("   ".join(defenses))

	# ⭐⭐⭐ LES QUATRE DÉRIVÉES (d100 ET SRPG) : ce qui touche et ce qui encaisse, avec les abrégés du système.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("attaque"), adversaire.get_stat_totale("attaque"),
			GameConstants.get_abrege_stat_derivee("magie"), adversaire.get_stat_totale("magie")
		])
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("defense"), adversaire.get_stat_totale("defense"),
			GameConstants.get_abrege_stat_derivee("mdf"), adversaire.get_stat_totale("mdf")
		])

	# ⭐⭐⭐ LES SIX VALEURS DE TOUCHER DU SRPG (PRE, ESQ, CRT, EVI, FOC, EGD) : les deux moitiés de ses deux
	# formules — l'arme pour PRE et CRT, le pouvoir pour FOC et RFL — et leurs deux défenses (ESQ, EVI).
	# ⚠️ ELLES REMPLACENT LA RM ET LA DIS, que ce système ne juge pas (voir `_resistances`, qui les tait).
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
		# Et l'arme qu'elle manie : sans elle, PRE et CRT ne disent pas avec quoi elle frappe.
		# ⚠️⚠️ SON NOM SEUL, SANS LES DÉS (auteur, 24 déc. 2026 : « en srpg affiche uniquement le nom de l'arme
		# c'est tout — le 1d6 + FOR ce système l'ignore ! »). C'est exact : le mode stratégique ne lance aucun dé
		# de dégâts d'arme (la seule règle de dégâts qu'il ajoute au d100 est le PLANCHER, voir
		# ReglesStrategiques.plancher_des_degats, et son toucher se juge en pourcentage sur ses six valeurs).
		# Annoncer « 1d6 + FOR » y promettrait une mécanique que ce système ne joue pas.
		var arme := adversaire.get_arme_equipee()
		if arme != null:
			lignes.append("Arme : %s" % arme.get_nom_affiche())

	return "\n".join(lignes)


## ⭐⭐⭐ « hp: X/Y ou ??? / Y (si une seule partie découverte) » — mot pour mot de l'auteur. Le maximum se
## découvre AVANT ce qu'il lui reste : tant qu'on n'a que lui, c'est « ??? » qui occupe la première place.
## On lit donc le rang de LA SECTION SUIVANTE (les attaques), qui est celui de la découverte des points de
## vie restants — même seuil, comme dans la mécanique de l'auteur (« Seuil 3: pv_actuels, pouvoirs »).
static func _hp(adversaire: FicheEntite, rang: int) -> String:
	# ⚠️ `get_pv_max_totale()` ET NON LE CHAMP : c'est le point de lecture des PV maximum, et le seul
	# juste (voir FicheEntite). Pour un ADVERSaire les deux se confondent — sa fiche porte ses PV finaux,
	# et la Constitution ne s'y ajoute jamais (voir get_pv_de_constitution) — mais un monstre doté d'un
	# objet ou d'un état qui touche PV_MAX passe par ici, et le montre alors comme il faut.
	if rang >= int(_section("attaques").get("rang", 0)):
		return "%d / %d" % [adversaire.pv_actuels, adversaire.get_pv_max_totale()]
	return "%s / %d" % [INCONNU, adversaire.get_pv_max_totale()]


## LES ATTAQUES & CAPACITÉS : combien de coups il porte, et ce dont il est capable. ⚠️ Les capacités sont
## celles qu'il PEUT réellement lancer (voir FicheEntite.get_capacites_utilisables) : une capacité hors
## règles ne se montre pas, puisqu'elle ne se joue pas. Un seul coup ne s'annonce pas (c'est le cas
## ordinaire : le dire n'apprendrait rien).
static func _attaques(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	if adversaire.nb_attaques > 1:
		morceaux.append("%d attaques" % adversaire.nb_attaques)
	for capacite in adversaire.get_capacites_utilisables():
		if capacite != null:
			morceaux.append(_ligne_d_attaque(adversaire, capacite))
	return "  ·  ".join(morceaux)


## ⭐⭐⭐ LA LIGNE D'UNE ATTAQUE DE BASE, PAR SYSTÈME (demande de l'auteur, 24 déc. 2026) — « en d20 tu peux
## également afficher les attaques de base et les stats entre parenthèses à côté sous la forme
## Nom (+att, xdy+5 dégâts d'élément + état) », « en d100 … morsure (poison 30%) car les dégâts du d100 sont
## calculés différemment je te rappelles… ».
##
## ⚠️⚠️ RIEN NE SE RECALCULE ICI, ET AUCUN DÉ NE SE LANCE — c'est la règle de ce fichier depuis le premier jour.
## Le bonus de touche vient du TEXTE DES RÈGLES du système (`ReglesCombat.texte_attaque`, celui que la feuille de
## personnage montre aussi), les dés de l'EFFET qui frappe (`get_effets_pour(true)`, la porte que le combat lit),
## l'élément de `get_element_declare` (qui LIT la fiche de l'arme au lieu de la faire frapper), et la chance de
## l'état de l'EFFET qui le porte (`EffetCapacite.chance`).
##
## ⚠️ LE d100 N'ANNONCE AUCUN DÉGÂT : son système ne lance pas les dés d'une arme, il compare l'Attaque à la
## Défense — n'y écrire que ce que l'attaque peut POSER est donc la seule vérité. Le SRPG, lui, ne change rien
## à cette ligne : ses attaques se lisent par ses six valeurs, affichées plus haut.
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

	# Les dégâts, puis ce qu'ils POSENT — « 1d8+3 dégâts de perforant + Poison 30 % ». Les deux se suivent dans
	# la parenthèse de l'auteur, l'état après les dés.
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


## Le bonus de touche d'UNE capacité, tel que le dé l'utilise : celui d'un JET DE SORT quand la capacité en est
## un (les mots de « ReglesD20._bonus_de_touche », la règle unique), celui de l'attaquant sinon — écrit par le
## système lui-même, jamais reformaté ici.
static func _bonus_de_touche(adversaire: FicheEntite, capacite: FicheCapacite) -> String:
	# ⚠️⚠️ LA MÊME CONDITION QUE `ReglesD20._bonus_de_touche`, ET POUR LA MÊME RAISON (5 janv. 2027) : une
	# capacité qui DÉCLARE sa caractéristique se joue sur elle, même sans le drapeau `is_spell_attack` — c'est
	# le cas de toute attaque de base d'un monstre (le Cimeterre d'un gobelin se joue à la Dextérité, le Contact
	# paralysant d'une liche à l'Intelligence). Tant que cette porte-ci ne lisait que le drapeau, l'info-bulle
	# annonçait le toucher de la FORCE (+1 pour un gobelin) quand le dé en jugeait un autre (+4).
	if capacite.is_spell_attack or capacite.stat_attaque != GameConstants.Abilities.NONE:
		return GameConstants.formater_modificateur(capacite.get_attaque_de_sort(adversaire))
	var regles := GameState.get_regles()
	if regles == null:
		return ""
	return regles.texte_attaque(adversaire)


## LES DÉS D'UNE ATTAQUE, DANS LES MOTS DU JOURNAL : « 1d8+3 dégâts de perforant ». Vide là où le système ne
## lance pas de dé (le d100, dont les dégâts se calculent autrement), et vide quand rien ne frappe.
##
## ⚠️ `formule` est la valeur ÉCRITE sur l'effet, jamais un tirage : « 2d6+3 » s'affiche tel quel. La formule est
## celle du COMPENDIUM (le nombre y est déjà, la caractéristique laissée à NONE par l'import) ; un effet qui
## nomme quand même la sienne voit son abrégé s'ajouter, comme la ligne de dégâts d'une arme.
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
	var texte := " + ".join(formules) + " dégâts"
	var element := capacite.get_element_declare(adversaire)
	if element != GameConstants.TypeDegats.AUCUN:
		# ⭐ LA MÊME PHRASE QUE LE JOURNAL (« 12 dégâts de feu ») : c'est `JournalDeCombat.avec_de` qui pose le
		# « de », l'élision comprise. Deux façons de dire l'élément feraient deux vocabulaires.
		texte += JournalDeCombat.avec_de(GameConstants.get_nom_type_degats(element).to_lower())
	return texte


## CE QU'UNE ATTAQUE PEUT POSER : « Poison 30 % ». Le catalogue les nomme (`Statuts.get_nom`, qui rend
## l'identifiant brut quand il ne le connaît pas), et la chance est celle de L'EFFET qui le porte — un état
## toujours posé (100 %) ne s'annonce pas, comme partout ailleurs dans le jeu.
##
## ⭐⭐⭐⭐ UN PAR ÉTAT, ET PAR EFFET (5 janv. 2027) : un effet en porte autant qu'il veut, et c'est la porte de
## l'effet qui les rend. Le champ d'état de la CAPACITÉ, qui doublait ce qu'un effet disait déjà, a été RETIRÉ ;
## un pouvoir du CLASSEUR, lui, garde le sien dans son groupe d100 — c'est `get_etat_pose` qui répond, et il n'y a
## pas de chance à annoncer (le classeur pose son état d'un bloc).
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


## LES RÉSISTANCES : ce qu'il encaisse (en POURCENTAGES : 100 % = immunité, au-delà il absorbe), ce qu'il
## retranche (les réductions), puis ses deux protections de haut niveau — la RM et la DIS, que l'auteur
## nomme lui-même dans son quatrième seuil.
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
		morceaux.append("RM %d%%" % rm)
	# ⭐⭐ LA RÉSISTANCE AUX ÉTATS : le second chiffre « MagicResist% » de Wizardry, et la seule des
	# défenses qui ne se voie pas à l'œuvre — un état qu'elle refuse ne s'affiche nulle part. Elle se
	# lit donc ICI, entre la RM (les sorts qui frappent) et la DIS (les coups qui se jettent).
	var rm_etats := adversaire.get_stat_totale("statuts_resistance")
	if rm_etats != 0:
		morceaux.append("RM états %d%%" % rm_etats)
	var dis := adversaire.get_stat_totale("dissimulation")
	if dis != 0:
		morceaux.append("DIS %d%%" % dis)
	return "  ·  ".join(morceaux)
