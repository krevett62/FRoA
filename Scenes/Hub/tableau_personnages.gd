class_name TableauPersonnages
extends RefCounted

## ⭐ LE TABLEAU DES PERSONNAGES — le même dans l'auberge, la taverne et le temple.
##
## Une ligne d'EN-TÊTE, puis une ligne par personnage, en colonnes à largeur FIXE (sans elles, chaque
## ligne danserait d'un personnage à l'autre et le tableau ne se lirait plus). Le d20 montre ce dont
## ses combats se servent — attaque signée, dégâts, CA, PV — et le d100 ses quatre dérivées puis ses
## deux réserves, sous les noms de SON classeur (« HP » et « TP »).
##
## ⭐ LA DERNIÈRE COLONNE DU d20 EST LA FATIGUE : c'est elle qui dit si le personnage qu'on s'apprête
## à envoyer au donjon est encore en état. Elle porte le NOMBRE (« 42/100 », la même valeur que la
## fiche du héros) ; le PALIER — « Fatigué », « Épuisé », « Rompu » — se lit dans l'info-bulle du nom
## avec tout le résumé (voir `resume`). ⚠️ EN d100 ELLE N'EXISTE PAS : ce système ignore la fatigue
## (voir Fatigue.est_geree), donc ni colonne, ni ligne d'info-bulle.
##
## La deuxième colonne porte la CLASSE ET LE NIVEAU en abrégé (« Cle N1 », voir
## GameConstants.get_abrege_classe), et le nom reste un BOUTON plat : c'est le chemin vers la fiche
## complète, comme dans la boutique.
##
## ⚠️ C'EST ICI, ET NULLE PART AILLEURS, que se décident les colonnes : les trois écrans qui montrent
## une équipe lisent ce fichier. Un écran qui voudrait d'autres colonnes passerait les siennes à
## `construire_ligne` — mais c'est le jeu de colonnes du système qu'il faut, pas un jeu par écran.
##
## ⚠️ La somme des largeurs PLUS les séparations doit tenir dans le panneau de l'écran : chaque jeu de
## colonnes l'annonce en commentaire, et c'est cette largeur qui décide de celle du panneau.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
## La teinte des titres : plus sourde que les valeurs, pour qu'ils se lisent comme des titres.
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)
## L'écart entre deux colonnes. Il COMPTE dans la largeur totale (voir l'avertissement ci-dessus).
const SEPARATION: int = 6
## Le nom de la ligne d'en-tête, et celui des lignes de membres (`Membre_<index>`, comme avant).
const NOM_ENTETE: String = "EnTete"

## d20 : 635 px de colonnes + 6 séparations = 671 px (l'auberge donne 680 px à son panneau).
const COLONNES_D20: Array = [
	["Nom", 165], ["Classe", 60], ["att", 65], ["dmg", 120], ["CA", 55], ["PV", 100],
	["Fatigue", 70]
]
## ⚠️ PAS DE COLONNE FATIGUE EN d100 : ce système l'ignore complètement (voir Fatigue.est_geree).
## 545 px + 7 séparations = 587 px. Deux colonnes de plus qu'en d20, donc des colonnes plus étroites.
const COLONNES_D100: Array = [
	["Nom", 130], ["Classe", 55], ["Att", 50], ["Def", 50], ["Mag", 50], ["Mdf", 50],
	["HP", 80], ["TP", 80]
]


## ==============================================================================
## LES COLONNES
## ==============================================================================

## Les colonnes du SYSTÈME DE LA PARTIE : le d20 et le d100 ne montrent pas les mêmes nombres.
static func colonnes() -> Array:
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return COLONNES_D100
	return COLONNES_D20


## ⭐ LE TEXTE DES PV D'UN MEMBRE — « 12/12 », exactement ce que porte la colonne « PV » du d20 et « HP »
## du d100 (voir les jeux de colonnes). Un écran qui ne peut pas aligner de colonnes — la ligne d'ordre du
## camp — le lit ici au lieu de réécrire le format : les PV se lisent pareil partout.
##
## ⚠️ Le MOT (« PV » ou « HP ») n'est pas ici : c'est le TITRE de la colonne, et il change avec le système.
## Une ligne sans en-tête le dit donc en clair dans son info-bulle, par `resume()`.
static func texte_pv(perso: FicheEntite) -> String:
	return "%d/%d" % [perso.pv_actuels, perso.get_pv_max_totale()]


## Les valeurs d'un personnage, dans l'ORDRE de ses colonnes.
static func valeurs(perso: FicheEntite) -> PackedStringArray:
	var pv := texte_pv(perso)
	var classe: String = perso.get_classe_et_niveau()
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		# Le classeur du d100 : son Attaque, sa Défense, sa Magie puis sa Défense magique, et ses
		# deux réserves. Aucun de ces nombres n'est SIGNÉ : ce sont des totaux, pas des
		# modificateurs — c'est la comparaison de l'Attaque à la Défense qui décide du coup.
		return PackedStringArray([
			perso.nom,
			classe,
			str(perso.get_stat_totale("attaque")),
			str(perso.get_stat_totale("defense")),
			str(perso.get_stat_totale("magie")),
			str(perso.get_stat_totale("mdf")),
			pv,
			"%d/%d" % [perso.mp_actuels, perso.get_mp_max_totale()],
			Fatigue.get_texte_valeur(perso.fatigue),
		])
	# Le d20 : l'attaque est un MODIFICATEUR (« att +5 »), les dégâts sont la ligne de l'arme tenue,
	# et la CA comme les PV se lisent d'un coup d'œil.
	#
	# ⚠️ L'attaque affichée est celle de l'ARME (bonus de la fiche + caractéristique de l'arme) : le
	# seul nombre qui annonce vraiment le jet, et celui de l'exemple de l'auteur (« Guerrier1 +5 »,
	# soit +2 de la fiche et +3 de Force).
	# ⭐ LA FATIGUE FERME LA LIGNE dans les deux systèmes : c'est elle qui dit si le personnage qu'on
	# s'apprête à envoyer sous terre est encore en état de marcher (le PALIER est dans l'info-bulle).
	return PackedStringArray([
		perso.nom,
		classe,
		GameConstants.formater_modificateur(perso.get_bonus_attaque_arme()),
		texte_degats(perso),
		str(perso.get_stat_totale("classe_armure")),
		pv,
		Fatigue.get_texte_valeur(perso.fatigue),
	])


## ⭐ LA LIGNE DE DÉGÂTS TELLE QU'ELLE SE LIT : les dés de l'arme tenue plus ce que le personnage y
## ajoute — la caractéristique de l'arme selon sa prise, puis le bonus aux dégâts des objets et des
## états —, exactement ce que `attaquer_avec_arme` totalise. Sans arme : ses dégâts naturels.
##
## ⚠️ Une arme SANS DÉ (`effet_value` vide ou « 0 », ce que portent les armes du d100 importées) ne
## compte pas comme une arme qui frappe : on retombe sur les dégâts naturels de la fiche. Sans cela
## un mage afficherait « 0−1 », ce qui ne veut rien dire.
static func texte_degats(perso: FicheEntite) -> String:
	var arme := perso.get_arme_equipee()
	var des := perso.degats
	var bonus := perso.get_stat_totale("degats")
	if arme != null and not arme.effet_value.is_empty() and arme.effet_value != "0":
		des = arme.effet_value
		bonus += perso.get_modificateur_degats_arme()
	return "%s%s" % [des, GameConstants.formater_modificateur(bonus)]


## ⭐ LA MÊME INFORMATION EN UNE SEULE LIGNE, pour les écrans qui ne peuvent pas aligner de colonnes
## (un choix déroulant, une ligne d'état) : « att +3    dmg 1d6+1    CA 14    PV 7/7    Fatigue 42/100 ».
##
## ⚠️ Le NOM et la CLASSE n'y sont pas répétés : l'appelant les écrit déjà à côté (« Guerrier1 —
## Gue N1 »), et « Classe Gue N1 » ne se lirait pas. Ce sont les MESURES que cette ligne porte.
static func texte_mesures(perso: FicheEntite) -> String:
	var colonnes_du_systeme := colonnes()
	var valeurs_du_personnage := valeurs(perso)
	var morceaux := PackedStringArray()
	for i in range(colonnes_du_systeme.size()):
		if i == 0 or str(colonnes_du_systeme[i][0]) == "Classe":
			continue # le nom et la classe : à l'appelant de les placer
		morceaux.append("%s %s" % [colonnes_du_systeme[i][0], valeurs_du_personnage[i]])
	return "    ".join(morceaux)


## ⭐ LE RÉSUMÉ D'UN MEMBRE, POUR L'INFO-BULLE DE SA LIGNE : toutes les colonnes du tableau (fatigue
## comprise), puis ce qu'elles ne peuvent pas dire — ses réserves d'endurance, le palier de fatigue en
## clair, et le mot « TOMBÉ ». Les trois écrans s'en servent : l'info-bulle dit la même chose partout.
static func resume(perso: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	morceaux.append("%s — %s" % [perso.nom, perso.get_classe_et_niveau()])
	morceaux.append(texte_mesures(perso))
	if perso.get_sp_max_totale() > 0:
		morceaux.append("%s %d/%d" % [
			GameConstants.get_nom_reserve_sp(), perso.sp_actuels, perso.get_sp_max_totale()
		])
	# ⚠️ Rien sur la fatigue en d100 : le système l'ignore (voir Fatigue.est_geree).
	if Fatigue.est_geree():
		morceaux.append("fatigue %s" % Fatigue.get_texte(perso.fatigue))
	if not perso.est_vivant():
		morceaux.append("TOMBÉ")
	return "    ".join(morceaux)


## ==============================================================================
## LA CONSTRUCTION DES LIGNES
## ==============================================================================

## ⭐ UNE LIGNE DU TABLEAU. Un `perso` nul (avec `index` à −1) construit l'EN-TÊTE, dont les libellés
## sont de simples étiquettes ; une ligne de membre y met un BOUTON plat à la première colonne — le
## chemin vers la fiche — et des étiquettes pour le reste.
static func construire_ligne(
	colonnes_du_tableau: Array, valeurs_du_personnage: PackedStringArray, index: int,
	perso: FicheEntite
) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.name = NOM_ENTETE if perso == null else "Ligne_%d" % index
	ligne.add_theme_constant_override("separation", SEPARATION)
	for i in range(colonnes_du_tableau.size()):
		var largeur: int = colonnes_du_tableau[i][1]
		if i == 0 and perso != null:
			var bouton := Button.new()
			bouton.name = "Membre_%d" % index
			bouton.text = valeurs_du_personnage[i]
			bouton.flat = true
			# ⚠️ LE NOM RESTE À GAUCHE, seul de sa ligne : une colonne d'identification se lit de
			# haut en bas, et c'est elle qui tient le bord gauche du tableau droit. La ligne
			# d'en-tête (« Nom ») suit la même règle, sinon le titre ne serait plus au-dessus de
			# ses valeurs (voir l'alignement des autres colonnes, plus bas).
			bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bouton.focus_mode = Control.FOCUS_NONE
			bouton.custom_minimum_size = Vector2(largeur, 0)
			# ⚠️ Un nom plus long que sa colonne est TRONQUÉ et non rogné en douce : sans cela il
			# pousserait les colonnes suivantes, et le tableau ne s'alignerait plus ligne à ligne. Le
			# nom entier reste lisible dans l'info-bulle, que l'appelant remplit.
			bouton.clip_text = true
			bouton.modulate = COULEUR_ECHEC if not perso.est_vivant() else COULEUR_INFO
			ligne.add_child(bouton)
			continue
		var etiquette := Label.new()
		etiquette.text = colonnes_du_tableau[i][0] if perso == null else valeurs_du_personnage[i]
		etiquette.custom_minimum_size = Vector2(largeur, 0)
		etiquette.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# ⭐⭐ LES VALEURS COURTES SE CENTRENT DANS LEUR COLONNE : c'est ce qui les décolle de leur
		# voisine. Mesuré à l'écran (Tests/vue_tableau_hub.tscn) : collée au bord GAUCHE de sa case,
		# « Cle N1 » laissait ses 35 px de reste à droite et le « +3 » de l'attaque venait se poser
		# juste après la séparation — « Cle N1 +3 » se lisait d'un seul mot.
		# Le TITRE suit la même règle que ses valeurs, sinon il flotterait au-dessus de rien.
		etiquette.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		)
		# ⚠️ Même règle que pour le nom : une valeur plus large que sa colonne est tronquée.
		etiquette.clip_text = true
		if perso == null:
			etiquette.modulate = COULEUR_TITRE
		elif not perso.est_vivant():
			etiquette.modulate = COULEUR_ECHEC
		ligne.add_child(etiquette)
	return ligne


## ⭐ LA LIGNE D'EN-TÊTE : c'est elle qui annonce ce qu'on regarde. Un écran qui affiche le tableau la
## pose AVANT ses lignes, et personne d'autre ne décide de ses libellés.
static func ligne_d_entete() -> HBoxContainer:
	return construire_ligne(colonnes(), PackedStringArray(), -1, null)
