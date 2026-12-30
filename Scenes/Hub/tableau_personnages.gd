class_name TableauPersonnages
extends RefCounted

## Le tableau des personnages — le même dans l'auberge, la taverne et le temple.
##
## Une ligne d'EN-TÊTE, puis une ligne par personnage, en colonnes à largeur FIXE. Le d20 montre ce
## dont ses combats se servent (attaque signée, dégâts, CA, PV, fatigue) ; le d100 ses quatre dérivées
## puis ses deux réserves, sous les noms de son classeur (« HP », « TP »), sans fatigue (ignorée en
## d100, voir Fatigue.est_geree). La 2e colonne porte la CLASSE ET LE NIVEAU en abrégé (« Cle N1 », voir
## GameConstants.get_abrege_classe) ; le nom est un bouton plat, chemin vers la fiche complète.
##
## Les colonnes se décident ici seul : les trois écrans qui montrent une équipe lisent ce fichier. La
## somme des largeurs PLUS les séparations doit tenir dans le panneau de l'écran.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
## La teinte des titres : plus sourde que les valeurs, pour qu'ils se lisent comme des titres.
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)
## L'écart entre deux colonnes. Il COMPTE dans la largeur totale (voir l'avertissement ci-dessus).
const SEPARATION: int = 6
## Le nom de la ligne d'en-tête, et celui des lignes de membres (`Membre_<index>`).
const NOM_ENTETE: String = "EnTete"

## d20 : 635 px de colonnes + 6 séparations = 671 px (l'auberge donne 680 px à son panneau).
const COLONNES_D20: Array = [
	["COMMON_NOM_TEXT", 165], ["TABLE_PERSONNAGES_COLONNE_CLASSE_TEXT", 60], ["TABLE_PERSONNAGES_COLONNE_ATT_TEXT", 65], ["TABLE_PERSONNAGES_COLONNE_DMG_TEXT", 120], ["COMMON_CA_TEXT", 55], ["COMMON_PV_TEXT", 100],
	["TABLE_PERSONNAGES_COLONNE_FATIGUE_TEXT", 70]
]
## Pas de colonne fatigue en d100 (voir Fatigue.est_geree).
## 545 px + 7 séparations = 587 px. Deux colonnes de plus qu'en d20, donc des colonnes plus étroites.
const COLONNES_D100: Array = [
	["COMMON_NOM_TEXT", 130], ["TABLE_PERSONNAGES_COLONNE_CLASSE_TEXT", 55], ["COMMON_ATT_TEXT", 50], ["TABLE_PERSONNAGES_COLONNE_DEF_TEXT", 50], ["COMMON_MAG_TEXT", 50], ["COMMON_MDF_TEXT", 50],
	["TABLE_PERSONNAGES_COLONNE_HP_TEXT", 80], ["COMMON_TP_TEXT", 80]
]


## ==============================================================================
## LES COLONNES
## ==============================================================================

## Les colonnes du SYSTÈME DE LA PARTIE : le d20 et le d100 ne montrent pas les mêmes nombres.
static func colonnes() -> Array:
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return COLONNES_D100
	return COLONNES_D20


## Le texte des PV d'un membre — « 12/12 », exactement ce que porte la colonne « PV » du d20 et « HP »
## du d100 (voir les jeux de colonnes). À lire ici plutôt que réécrire le format.
##
## Le MOT (« PV » ou « HP ») n'est pas ici : c'est le TITRE de la colonne, qui change avec le système.
## Une ligne sans en-tête le dit en clair dans son info-bulle, par `resume()`.
static func texte_pv(perso: FicheEntite) -> String:
	return "%d/%d" % [perso.pv_actuels, perso.get_pv_max_totale()]


## Les valeurs d'un personnage, dans l'ORDRE de ses colonnes.
static func valeurs(perso: FicheEntite) -> PackedStringArray:
	var pv := texte_pv(perso)
	var classe: String = perso.get_classe_et_niveau()
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		# Le classeur du d100 : Attaque, Défense, Magie, Défense magique et les deux réserves. Aucun
		# de ces nombres n'est SIGNÉ : ce sont des totaux, c'est Attaque contre Défense qui décide.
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
	# Le d20 : l'attaque est un MODIFICATEUR (« att +5 »), les dégâts sont la ligne de l'arme tenue, et
	# la CA comme les PV se lisent d'un coup d'œil.
	# L'attaque affichée est celle de l'ARME (bonus de la fiche + caractéristique de l'arme) : le seul
	# nombre qui annonce vraiment le jet.
	# La fatigue ferme la ligne (le PALIER est dans l'info-bulle, voir `resume`).
	return PackedStringArray([
		perso.nom,
		classe,
		GameConstants.formater_modificateur(perso.get_bonus_attaque_arme()),
		texte_degats(perso),
		str(perso.get_stat_totale("classe_armure")),
		pv,
		Fatigue.get_texte_valeur(perso.fatigue),
	])


## La ligne de dégâts telle qu'elle se lit : les dés de l'arme tenue plus ce que le personnage y ajoute
## (caractéristique de l'arme selon sa prise, puis bonus des objets et des états), ce que
## `attaquer_avec_arme` totalise. Sans arme : ses dégâts naturels.
##
## Une arme SANS DÉ (`effet_value` vide ou « 0 », cas des armes du d100 importées) ne compte pas : on
## retombe sur les dégâts naturels de la fiche.
static func texte_degats(perso: FicheEntite) -> String:
	var arme := perso.get_arme_equipee()
	var des := perso.degats
	var bonus := perso.get_stat_totale("degats")
	if arme != null and not arme.effet_value.is_empty() and arme.effet_value != "0":
		des = arme.effet_value
		bonus += perso.get_modificateur_degats_arme()
	return "%s%s" % [des, GameConstants.formater_modificateur(bonus)]


## La même information en une seule ligne, pour les écrans qui ne peuvent pas aligner de colonnes :
## « att +3    dmg 1d6+1    CA 14    PV 7/7    Fatigue 42/100 ».
##
## Le NOM et la CLASSE n'y sont pas répétés : l'appelant les écrit déjà à côté. Ce sont les MESURES.
static func texte_mesures(perso: FicheEntite) -> String:
	var colonnes_du_systeme := colonnes()
	var valeurs_du_personnage := valeurs(perso)
	var morceaux := PackedStringArray()
	for i in range(colonnes_du_systeme.size()):
		if i == 0 or str(colonnes_du_systeme[i][0]) == "TABLE_PERSONNAGES_COLONNE_CLASSE_TEXT":
			continue # le nom et la classe : à l'appelant de les placer
		morceaux.append("%s %s" % [Traduction.texte(str(colonnes_du_systeme[i][0])), valeurs_du_personnage[i]])
	return "    ".join(morceaux)


## Le résumé d'un membre, pour l'info-bulle de sa ligne : toutes les colonnes du tableau, puis les
## réserves d'endurance, le palier de fatigue en clair et le mot « TOMBÉ ».
static func resume(perso: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	morceaux.append("%s — %s" % [perso.nom, perso.get_classe_et_niveau()])
	morceaux.append(texte_mesures(perso))
	if perso.get_sp_max_totale() > 0:
		morceaux.append("%s %d/%d" % [
			GameConstants.get_nom_reserve_sp(), perso.sp_actuels, perso.get_sp_max_totale()
		])
	# Rien sur la fatigue en d100 : le système l'ignore (voir Fatigue.est_geree).
	if Fatigue.est_geree():
		morceaux.append(Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_GEREE") % Fatigue.get_texte(perso.fatigue))
	if not perso.est_vivant():
		morceaux.append(Traduction.texte("COMMON_TOMBE_TEXT"))
	return "    ".join(morceaux)


## ==============================================================================
## LA CONSTRUCTION DES LIGNES
## ==============================================================================

## Une ligne du tableau. Un `perso` nul (avec `index` à −1) construit l'EN-TÊTE, dont les libellés sont
## de simples étiquettes ; une ligne de membre met un bouton plat à la première colonne (le chemin vers
## la fiche) et des étiquettes pour le reste.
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
			# Le nom reste à gauche, seul de sa ligne : c'est lui qui tient le bord gauche du
			# tableau. La ligne d'en-tête (« Nom ») suit la même règle.
			bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bouton.focus_mode = Control.FOCUS_NONE
			bouton.custom_minimum_size = Vector2(largeur, 0)
			# Un nom plus long que sa colonne est TRONQUÉ : sinon il pousserait les colonnes
			# suivantes et le tableau ne s'alignerait plus. Le nom entier reste dans l'info-bulle.
			bouton.clip_text = true
			bouton.modulate = COULEUR_ECHEC if not perso.est_vivant() else COULEUR_INFO
			ligne.add_child(bouton)
			continue
		var etiquette := Label.new()
		etiquette.text = Traduction.texte(str(colonnes_du_tableau[i][0])) if perso == null else valeurs_du_personnage[i]
		etiquette.custom_minimum_size = Vector2(largeur, 0)
		etiquette.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# Les valeurs courtes se centrent dans leur colonne : collées à gauche, « Cle N1 » venait
		# toucher le « +3 » de la colonne voisine. Le TITRE suit la même règle que ses valeurs.
		etiquette.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		)
		# Même règle que pour le nom : une valeur plus large que sa colonne est tronquée.
		etiquette.clip_text = true
		if perso == null:
			etiquette.modulate = COULEUR_TITRE
		elif not perso.est_vivant():
			etiquette.modulate = COULEUR_ECHEC
		ligne.add_child(etiquette)
	return ligne


## La ligne d'en-tête : un écran qui affiche le tableau la pose AVANT ses lignes, et ses libellés
## viennent d'ici seul.
static func ligne_d_entete() -> HBoxContainer:
	return construire_ligne(colonnes(), PackedStringArray(), -1, null)
