extends Control

## L'écran d'options du menu principal.
##
## Il porte les réglages de partie : mode de sauvegarde, PV au niveau 1 et à la montée, PV des ennemis tirés,
## recopie infaillible des parchemins et leur survie à l'échec, signes de chance, méthode et puissance de
## création. Chaque clé ajoutée à `Engine/jeu/options.gd` reçoit son contrôle ici : une clé, un contrôle, pas
## un nouveau système.
##
## Ce qu'on choisit ici ne touche aucune partie existante : le mode d'une partie vit dans sa sauvegarde et ne
## change plus une fois la partie commencée (voir GameConstants.ModeSauvegarde).

const COULEUR_DETAIL := Color(0.72, 0.7, 0.64)

@onready var choix_mode: OptionButton = find_child("ChoixMode", true, false)
@onready var label_detail: Label = find_child("LabelDetail", true, false)
## PV de départ au niveau 1 : booléen, donc une case à cocher (« Maximum du dé de vie » est coché ou ne l'est
## pas).
@onready var choix_pv_niveau_1: CheckButton = find_child("ChoixPvNiveau1", true, false)
@onready var label_detail_pv: Label = find_child("LabelDetailPv", true, false)
## Le même réglage pour la montée de niveau. Les deux sont voisins mais ne se confondent pas : celui-ci vaut
## pour les montées des parties EN COURS (il est lu à chaque montée), l'autre ne concerne que les personnages
## créés ensuite.
@onready var choix_pv_montee: CheckButton = find_child("ChoixPvMontee", true, false)
@onready var label_detail_pv_montee: Label = find_child("LabelDetailPvMontee", true, false)
## PV des ennemis : au début d'une rencontre, les créatures d'en face TIRENT leurs points de vie de leurs dés
## de vie, avec repli sur ceux de leur fiche quand elles n'en écrivent aucun (tout le bestiaire du d100). Ne
## concerne que les ennemis, et seulement au début du combat.
@onready var choix_ennemis_pv_tires: CheckButton = find_child("ChoixEnnemisPvTires", true, false)
@onready var label_detail_ennemis_pv_tires: Label = find_child("LabelDetailEnnemisPvTires", true, false)
## Recopie des parchemins sans échec. Seule la RECOPIE est concernée : lancer depuis un parchemin un sort
## qu'on ne maîtrise pas demande toujours son jet (voir Parchemins).
@onready var choix_recopie_infaillible: CheckButton = find_child("ChoixRecopieInfaillible", true, false)
@onready var label_detail_recopie: Label = find_child("LabelDetailRecopie", true, false)
## Survie des parchemins à l'échec : l'autre moitié du même sujet — la case du dessus dit si la recopie JETTE,
## celle-ci dit si l'échec COÛTE l'objet.
@onready var choix_survit_echec: CheckButton = find_child("ChoixSurvitEchec", true, false)
@onready var label_detail_survit_echec: Label = find_child("LabelDetailSurvitEchec", true, false)
## Signes porte-bonheur. Celui-ci est COCHÉ d'origine, contrairement à tous les autres : c'est le comportement
## du jeu, et la case n'existe que pour qui n'en veut pas. Le détail le dit, pour qu'on ne croie pas avoir
## activé quelque chose.
@onready var choix_signes_chance: CheckButton = find_child("ChoixSignesChance", true, false)
@onready var label_detail_signes_chance: Label = find_child("LabelDetailSignesChance", true, false)
## Création des personnages : la MÉTHODE (« répartition » ou « tirage ») et la PUISSANCE (« standard »,
## « élevée », « héroïque »). Deux listes, comme le mode de sauvegarde.
##
## Quand le jeu dit AUCUNE, les deux sont grisées : sa création est une règle de ce jeu-là (le d100 ne
## distribue rien, c'est la classe qui donne le profil), il n'y a donc rien à choisir (voir
## CreationPersonnage.get_methode).
@onready var choix_methode_creation: OptionButton = find_child("ChoixMethodeCreation", true, false)
@onready var choix_puissance: OptionButton = find_child("ChoixPuissance", true, false)
@onready var label_creation: Label = find_child("LabelCreation", true, false)
@onready var label_puissance: Label = find_child("LabelPuissance", true, false)
@onready var label_detail_creation: Label = find_child("LabelDetailCreation", true, false)
@onready var label_detail_puissance: Label = find_child("LabelDetailPuissance", true, false)
## La langue du jeu : la liste est celle des catalogues PRÉSENTS (voir Traduction.langues) — il n'y a jamais
## qu'une seule entrée (Français) tant qu'aucun catalogue n'est rempli. Elle s'applique tout de suite, à la
## différence des réglages au-dessus qui ne valent que pour les parties à venir.
@onready var choix_langue: OptionButton = find_child("ChoixLangue", true, false)
@onready var label_detail_langue: Label = find_child("LabelDetailLangue", true, false)


func _ready() -> void:
	if choix_mode == null:
		return
	# On remplit le choix depuis l'énuméré, jamais à la main : ajouter un mode, c'est une ligne dans
	# GameConstants.ModeSauvegarde — les deux libellés ci-dessous sont les seuls mots à écrire.
	choix_mode.clear()
	for mode in [GameConstants.ModeSauvegarde.HARDCORE, GameConstants.ModeSauvegarde.MANUEL]:
		choix_mode.add_item(_libelle_mode(mode))
		choix_mode.set_item_metadata(choix_mode.item_count - 1, int(mode))
	choix_mode.selected = int(Options.get_mode_par_defaut())
	choix_mode.item_selected.connect(_on_mode_choisi)
	_ecrire_le_detail()

	# La case des PV, sur le même principe : on la remplit depuis le réglage et on ne branche son signal
	# qu'APRÈS — sinon la poser déclencherait son propre gestionnaire, et le réglage se réécrirait tout seul à
	# chaque ouverture de l'écran.
	if choix_pv_niveau_1 != null:
		choix_pv_niveau_1.button_pressed = Options.get_pv_max_niveau_1()
		choix_pv_niveau_1.toggled.connect(_on_pv_niveau_1_toggled)
		_ecrire_le_detail_pv()

	# Et la case de la MONTÉE, même principe : remplir, PUIS brancher.
	if choix_pv_montee != null:
		choix_pv_montee.button_pressed = Options.get_pv_max_a_la_montee()
		choix_pv_montee.toggled.connect(_on_pv_montee_toggled)
		_ecrire_le_detail_pv_montee()

	# Et celle des PV des ennemis, toujours le même geste : remplir, PUIS brancher.
	if choix_ennemis_pv_tires != null:
		choix_ennemis_pv_tires.button_pressed = Options.get_pv_des_ennemis_tires()
		choix_ennemis_pv_tires.toggled.connect(_on_ennemis_pv_tires_toggled)
		_ecrire_le_detail_ennemis_pv_tires()

	# Et celle de la RECOPIE DES PARCHEMINS, toujours pareil : remplir, PUIS brancher.
	if choix_recopie_infaillible != null:
		choix_recopie_infaillible.button_pressed = Options.get_recopie_des_parchemins_infaillible()
		choix_recopie_infaillible.toggled.connect(_on_recopie_infaillible_toggled)
		_ecrire_le_detail_recopie()

	# Et celle des parchemins ratés, même geste : remplir, PUIS brancher.
	if choix_survit_echec != null:
		choix_survit_echec.button_pressed = Options.get_parchemins_survivent_a_l_echec()
		choix_survit_echec.toggled.connect(_on_survit_echec_toggled)
		_ecrire_le_detail_survit_echec()

	# Et celle des signes porte-bonheur, toujours pareil : remplir, PUIS brancher. Elle arrive COCHÉE (le
	# défaut du jeu), et c'est le réglage qui le dit — jamais un `button_pressed = true` écrit ici, sinon la
	# case mentirait dès qu'un joueur la décoche.
	if choix_signes_chance != null:
		choix_signes_chance.button_pressed = Options.get_signes_de_chance_actifs()
		choix_signes_chance.toggled.connect(_on_signes_chance_toggled)
		_ecrire_le_detail_signes_chance()

	# La méthode de création, toujours pareil : on remplit depuis l'énuméré, on sélectionne le réglage, PUIS
	# on branche — sinon poser la sélection déclencherait son propre gestionnaire.
	# Les deux listes ne proposent jamais AUCUNE : ce n'est pas un choix de joueur mais une règle du jeu — et
	# quand le jeu la déclare, ces deux listes sont grisées (voir _remplir_le_choix_de_creation).
	if choix_methode_creation != null:
		choix_methode_creation.clear()
		for methode in [GameConstants.MethodeCaracteristiques.REPARTITION,
				GameConstants.MethodeCaracteristiques.TIRAGE]:
			choix_methode_creation.add_item(GameConstants.get_nom_methode_caracteristiques(methode))
			choix_methode_creation.set_item_metadata(
				choix_methode_creation.item_count - 1, int(methode))

	if choix_puissance != null:
		choix_puissance.clear()
		for puissance in [GameConstants.PuissanceCaracteristiques.STANDARD,
				GameConstants.PuissanceCaracteristiques.ELEVEE,
				GameConstants.PuissanceCaracteristiques.HEROIQUE]:
			choix_puissance.add_item(GameConstants.get_nom_puissance(puissance))
			choix_puissance.set_item_metadata(choix_puissance.item_count - 1, int(puissance))

	# La sélection, l'état grisé et les deux détails se posent dans un seul endroit : la méthode change ce que
	# la puissance DONNE (les six constantes de GameConstants), donc les deux se relisent ensemble.
	_remplir_le_choix_de_creation()
	if choix_methode_creation != null:
		choix_methode_creation.item_selected.connect(_on_methode_creation_choisie)
	if choix_puissance != null:
		choix_puissance.item_selected.connect(_on_puissance_choisie)

	# La langue : la liste vient de Traduction.langues (la langue source, puis chaque catalogue qui porte au
	# moins un texte), elle ne se remplit donc jamais à la main. Remplir, PUIS brancher, comme les autres.
	if choix_langue != null:
		choix_langue.clear()
		var courante := Traduction.langue()
		for code in Traduction.langues():
			choix_langue.add_item(Traduction.nom_de_langue(code))
			choix_langue.set_item_metadata(choix_langue.item_count - 1, code)
			if code == courante:
				choix_langue.selected = choix_langue.item_count - 1
		choix_langue.item_selected.connect(_on_langue_choisie)
		_ecrire_le_detail_langue()


## Le libellé d'une entrée du choix.
## Le mot vient de GameConstants.get_nom_mode ; ce que ce menu écrit en plus, c'est ce que le mode CHANGE —
## son explication, pas son nom.
func _libelle_mode(mode: GameConstants.ModeSauvegarde) -> String:
	if mode == GameConstants.ModeSauvegarde.MANUEL:
		return Traduction.texte("%s — on sauvegarde soi-même") % GameConstants.get_nom_mode(mode)
	return Traduction.texte("%s — la partie s'écrit toute seule") % GameConstants.get_nom_mode(mode)


func _on_mode_choisi(index: int) -> void:
	# On relit le mode dans les MÉTADONNÉES de l'entrée : c'est lui qui fait foi, pas le rang de la ligne (un
	# jour où l'on réordonnerait le menu, le rang ne voudrait plus rien dire).
	var mode := choix_mode.get_item_metadata(index) as GameConstants.ModeSauvegarde
	Options.set_mode_par_defaut(mode)
	_ecrire_le_detail()


## Ce que le mode choisi change, en clair — et surtout ce qu'il NE change PAS.
func _ecrire_le_detail() -> void:
	if label_detail == null:
		return
	var mode := Options.get_mode_par_defaut()
	var texte := ""
	if mode == GameConstants.ModeSauvegarde.MANUEL:
		texte = (Traduction.texte("La partie ne s'écrit plus toute seule : le jeu tient à jour une SAUVEGARDE AUTOMATIQUE, "
			+ "que tu peux reprendre depuis l'écran de chargement. C'est toi qui sauvegardes, à la taverne "
			+ "ou au menu de camp — et tu peux quitter sans sauvegarder.\n\n"
			+ "⚠️ Une défaite renvoie donc à TA dernière sauvegarde, ou à la sauvegarde automatique."))
	else:
		texte = (Traduction.texte("Le jeu écrit la partie tout seul : à chaque changement d'écran, à chaque début et à chaque "
			+ "fin de combat. Il n'y a rien à faire, et rien à annuler — c'est le mode original, et le plus impitoyable."))
	label_detail.text = texte
	label_detail.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_pv_niveau_1_toggled(actif: bool) -> void:
	Options.set_pv_max_niveau_1(actif)
	_ecrire_le_detail_pv()


## La recopie des parchemins : le réglage s'écrit, puis son détail se réécrit.
func _on_recopie_infaillible_toggled(actif: bool) -> void:
	Options.set_recopie_des_parchemins_infaillible(actif)
	_ecrire_le_detail_recopie()


## Seule la RECOPIE est concernée : lancer depuis un parchemin un sort qu'on ne maîtrise pas — niveau trop
## bas, ou sort d'une autre classe — demande toujours son jet (voir Parchemins).
func _ecrire_le_detail_recopie() -> void:
	if label_detail_recopie == null:
		return
	var texte := ""
	if Options.get_recopie_des_parchemins_infaillible():
		texte = (Traduction.texte("Recopier un parchemin dans son grimoire réussit toujours : le jet de la caractéristique "
			+ "d'incantation n'est pas lancé. Le parchemin est consommé, comme d'habitude."))
	else:
		texte = (Traduction.texte("La recopie se tente : un jet de la caractéristique d'incantation du personnage contre la "
			+ "difficulté écrite sur le parchemin. ⚠️ Un échec perd le parchemin — et il est perdu aussi "
			+ "quand la recopie réussit : c'est le prix de l'étude."))
	texte += (Traduction.texte("\n\n⚠️ Seule la RECOPIE est concernée. L'incantation depuis un parchemin d'un sort qu'on ne maîtrise "
		+ "pas — niveau trop bas, ou sort d'une autre classe — demande toujours son jet."))
	label_detail_recopie.text = texte
	label_detail_recopie.add_theme_color_override("font_color", COULEUR_DETAIL)


## Les parchemins ratés : le réglage s'écrit, puis son détail se réécrit.
func _on_survit_echec_toggled(actif: bool) -> void:
	Options.set_parchemins_survivent_a_l_echec(actif)
	_ecrire_le_detail_survit_echec()


## Il ne touche que l'ÉCHEC : un parchemin dont la recopie RÉUSSIT est consommé, comme toujours. Ce qu'un
## échec coûte alors :
##   • en le RECOPIANT : l'objet reste au sac, mais le même sort attend le délai de jeu avant d'être retenté ;
##   • en le LANÇANT : seul le geste est perdu — en combat, le tour — et le parchemin reste.
func _ecrire_le_detail_survit_echec() -> void:
	if label_detail_survit_echec == null:
		return
	var texte := ""
	if Options.get_parchemins_survivent_a_l_echec():
		texte = (Traduction.texte("Un échec ne consomme plus le parchemin : il reste au sac.\n\n"
			+ "• Recopier : le même sort ne se retente pas avant %s de jeu — on étudie, on ne force pas.\n"
			+ "• Incantation : le geste est perdu (en combat, le tour), et le parchemin reste.")) % (
				FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES))
	else:
		texte = (Traduction.texte("Un échec détruit le parchemin : c'est le prix de l'étude, et il n'y a donc plus rien à "
			+ "retenter — ni la recopie, ni le lancer ratés ne laissent l'objet."))
	texte += (Traduction.texte("\n\n⚠️ Un parchemin dont la recopie ou l'incantation RÉUSSIT est consommé dans tous les cas : ce réglage ne "
		+ "concerne que l'échec."))
	label_detail_survit_echec.text = texte
	label_detail_survit_echec.add_theme_color_override("font_color", COULEUR_DETAIL)


## Les PV d'un personnage sont décidés à sa CRÉATION et vivent ensuite dans sa sauvegarde : ce réglage ne
## touche aucune partie commencée (voir FicheEntite).
func _ecrire_le_detail_pv() -> void:
	if label_detail_pv == null:
		return
	var texte := ""
	if Options.get_pv_max_niveau_1():
		texte = (Traduction.texte("Chaque personnage de niveau 1 part avec le MAXIMUM de son dé de vie, plus la Constitution "
			+ "si sa classe la compte. C'est la convention des jeux dont celui-ci s'inspire : un héros qui "
			+ "commence avec 1 PV n'est pas jouable.\n\n"
			+ "⚠️ Les montées de niveau, elles, dépendent d'une seconde option."))
	else:
		texte = (Traduction.texte("Le dé de vie est LANCÉ à la création: deux personnages de la même classe ne commencent "
			+ "donc pas avec les mêmes points de vie.\n\n"
			+ "⚠️ Une partie déjà commencée n'est pas concernée : ses points de vie sont écrits dans sa "
			+ "sauvegarde, et ce réglage ne vaut que pour les personnages créés ensuite."))
	label_detail_pv.text = texte
	label_detail_pv.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_pv_montee_toggled(actif: bool) -> void:
	Options.set_pv_max_a_la_montee(actif)
	_ecrire_le_detail_pv_montee()


## Ce second réglage est lu à CHAQUE montée, donc il vaut aussi pour une partie en cours.
func _ecrire_le_detail_pv_montee() -> void:
	if label_detail_pv_montee == null:
		return
	var texte := ""
	if Options.get_pv_max_a_la_montee():
		texte = ((Traduction.texte("Chaque montée de niveau donne le MAXIMUM du dé de vie de la classe, au lieu du dé lancé. "
			+ "Un personnage ne peut donc plus « rater » un niveau, ce qui égalise la progression de toute "
			+ "l'équipe.\n\n"
			+ "⚠️ Contrairement au réglage du dessus, celui-ci s'applique aux parties DÉJÀ COMMENCÉES : il est "
			+ "lu au moment de chaque montée. ⚠️ Il ne concerne que les points de vie : les réserves (magie, "
			+ "%s) gagnées à la montée viennent des tables de la classe, pas d'un dé."))
			% GameConstants.get_nom_reserve_sp())
	else:
		texte = (Traduction.texte("Le dé de vie de la classe est LANCÉ à chaque montée, comme dans les jeux dont celui-ci "
			+ "s'inspire : une montée peut donc rapporter peu, et le hasard fait partie de la progression."))
	label_detail_pv_montee.text = texte
	label_detail_pv_montee.add_theme_color_override("font_color", COULEUR_DETAIL)


## Les PV des ennemis : le réglage s'écrit, puis son détail se réécrit.
func _on_ennemis_pv_tires_toggled(actif: bool) -> void:
	Options.set_pv_des_ennemis_tires(actif)
	_ecrire_le_detail_ennemis_pv_tires()


## Il ne touche que les créatures d'en face, et seulement celles qui annoncent des dés de vie : les PV des
## héros sont à eux, gagnés niveau après niveau (voir FicheEntite.tirer_les_pv_de_ses_des_de_vie).
func _ecrire_le_detail_ennemis_pv_tires() -> void:
	if label_detail_ennemis_pv_tires == null:
		return
	var texte := ""
	if Options.get_pv_des_ennemis_tires():
		texte = (Traduction.texte("Au début de chaque rencontre, les créatures TIRENT leurs points de vie de leurs dés de vie : "
			+ "cinq gobelins de « 3d8 » n'ont plus tous 13 PV, et une bande devient imprévisible d'une rencontre "
			+ "à l'autre. C'est vrai des créatures d'en face comme de celles qu'on INVOQUE — les deux camps."))
	else:
		texte = (Traduction.texte("Les créatures gardent les points de vie de leur fiche : tous les gobelins d'une même bande "
			+ "ont donc exactement les mêmes."))
	texte += (Traduction.texte("\n\n⚠️ Seulement celles qui annoncent des dés de vie : une créature qui n'en écrit aucun — tout le "
		+ "bestiaire du d100 — garde les points de vie de sa fiche. ⚠️ Les HÉROS ne sont jamais concernés : leurs "
		+ "points de vie sont les leurs, gagnés niveau après niveau. ⚠️ Un renfort et un allié invoqué tirent "
		+ "aussi, au moment où ils entrent en scène."))
	label_detail_ennemis_pv_tires.text = texte
	label_detail_ennemis_pv_tires.add_theme_color_override("font_color", COULEUR_DETAIL)


## Les signes porte-bonheur : le réglage s'écrit, puis son détail se réécrit.
func _on_signes_chance_toggled(actif: bool) -> void:
	Options.set_signes_de_chance_actifs(actif)
	_ecrire_le_detail_signes_chance()


## Un personnage qui a déjà son signe le garde. Celui-ci arrive COCHÉ : le texte le dit, pour qu'on ne croie
## pas avoir ouvert quelque chose en venant ici.
func _ecrire_le_detail_signes_chance() -> void:
	if label_detail_signes_chance == null:
		return
	var texte := ""
	if Options.get_signes_de_chance_actifs():
		texte = (Traduction.texte("C'est le réglage du jeu, et il est donc actif d'origine : en règles d20, chaque personnage TIRE "
			+ "AU SORT un signe porte-bonheur en arrivant — à sa création comme à l'entrée d'un personnage du "
			+ "roster de départ. C'est un don permanent, dont le bonus vaut le MODIFICATEUR de Chance du "
			+ "personnage, sur la caractéristique que le signe choisit (CA, initiative, PV maximum, etc…).\n\n"
			+ "⚠️ Les règles d100 ne connaissent pas les signes de chance : elles n'en donnent aucun."))
	else:
		texte = (Traduction.texte("Personne ne tire de signe porte-bonheur : les personnages arrivent sans lui, en d20 comme "
			+ "en d100."))
	texte += (Traduction.texte("\n\n⚠️ Cela ne vaut que pour les personnages qui ARRIVENT : ceux qui ont déjà leur signe le "
		+ "gardent, et rien n'est retiré d'une partie en cours."))
	label_detail_signes_chance.text = texte
	label_detail_signes_chance.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_retour_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)


## ==============================================================================
## LA CRÉATION DES PERSONNAGES : LA MÉTHODE ET LA PUISSANCE
## ==============================================================================

## Remplit les deux listes depuis les réglages, grise si le jeu a tranché, et réécrit les détails. Un seul
## endroit, appelé à l'ouverture et après chaque geste : la méthode change ce que la puissance DONNE (voir
## GameConstants.get_jet_de), donc les deux se relisent toujours ensemble.
func _remplir_le_choix_de_creation() -> void:
	var par_le_jeu := (
		ConfigurationPartie.get_active().methode_caracteristiques
		== GameConstants.MethodeCaracteristiques.AUCUNE
	)

	if choix_methode_creation != null:
		choix_methode_creation.disabled = par_le_jeu
		if par_le_jeu:
			# Rien de sélectionné, et c'est voulu : afficher « répartition de points » quand le jeu, lui, ne
			# répartit rien serait un mensonge. Le détail juste en dessous dit ce que le jeu fait.
			choix_methode_creation.selected = -1
		else:
			_selectionner(choix_methode_creation, int(CreationPersonnage.get_methode()))
	if choix_puissance != null:
		choix_puissance.disabled = par_le_jeu
		if par_le_jeu:
			choix_puissance.selected = -1
		else:
			_selectionner(choix_puissance, int(Options.get_puissance_creation()))

	# Le mot aussi se grise : une liste grisée sous un titre qui ne l'est pas laisse croire qu'on peut cliquer
	# le titre. Le titre reste lisible — il dit seulement qu'il n'y a rien à décider ici.
	_griser_une_etiquette(label_creation, par_le_jeu)
	_griser_une_etiquette(label_puissance, par_le_jeu)

	_ecrire_le_detail_creation()
	_ecrire_le_detail_puissance()


## Sélectionne l'entrée dont la MÉTADONNÉE vaut `valeur` — jamais un rang écrit à la main (le geste de
## _on_mode_choisi).
func _selectionner(choix: OptionButton, valeur: int) -> void:
	for index in range(choix.item_count):
		if int(choix.get_item_metadata(index)) == valeur:
			choix.selected = index
			return


func _griser_une_etiquette(etiquette: Label, grise: bool) -> void:
	if etiquette == null:
		return
	if grise:
		etiquette.add_theme_color_override("font_color", COULEUR_DETAIL)
	else:
		etiquette.remove_theme_color_override("font_color")


func _on_methode_creation_choisie(index: int) -> void:
	if choix_methode_creation == null:
		return
	Options.set_methode_creation(
		choix_methode_creation.get_item_metadata(index) as GameConstants.MethodeCaracteristiques)
	# La méthode change le jet de CHAQUE puissance : les deux détails se réécrivent.
	_remplir_le_choix_de_creation()


func _on_puissance_choisie(index: int) -> void:
	if choix_puissance == null:
		return
	Options.set_puissance_creation(
		choix_puissance.get_item_metadata(index) as GameConstants.PuissanceCaracteristiques)
	_remplir_le_choix_de_creation()


## Ce que la méthode change — et rien d'une partie en cours. Le jet est montré EN CLAIR parce que c'est lui
## qui décide de la puissance des héros ; il est LU (get_jet), jamais recopié.
##
## On n'appelle pas `get_points_de_repartition()` ici : avec une formule, elle LANCE les dés — un texte
## d'écran changerait à chaque affichage. On montre la formule, pas son résultat.
func _ecrire_le_detail_creation() -> void:
	if label_detail_creation == null:
		return
	var methode := CreationPersonnage.get_methode()
	var texte := ""
	if methode == GameConstants.MethodeCaracteristiques.AUCUNE:
		texte = (Traduction.texte("Ce jeu ne laisse rien choisir : il crée ses personnages selon ses propres règles (%s), et "
			+ "c'est donc LUI qui décide — les deux réglages ci-dessus sont grisés pour le dire.")) % (
				GameConstants.get_nom_methode_caracteristiques(methode))
	elif methode == GameConstants.MethodeCaracteristiques.TIRAGE:
		texte = (Traduction.texte("Chaque caractéristique est TIRÉE à la création : le jet « %s » est lancé pour chacune "
			+ "d'elles, et le résultat reste. Deux personnages de la même classe ne se ressemblent donc "
			+ "pas — la chance fait partie du héros.")) % CreationPersonnage.get_jet()
	else:
		texte = (Traduction.texte("Chaque caractéristique part de %d, et une RÉSERVE de points se répartit à volonté : le "
			+ "nombre de points vient de la puissance choisie (« %s »). C'est la création des jeux dont "
			+ "celui-ci s'inspire — on décide de son héros au lieu de le tirer.")) % [
				CreationPersonnage.get_base(), CreationPersonnage.get_jet()
			]
	texte += (Traduction.texte("\n\n⚠️ Ce réglage vaut pour les personnages créés ENSUITE : ceux qui existent déjà gardent "
		+ "leurs caractéristiques."))
	label_detail_creation.text = texte
	label_detail_creation.add_theme_color_override("font_color", COULEUR_DETAIL)


## Ce que la puissance change : le jet lui-même (les trois valeurs de chaque méthode, dans
## GameConstants.get_jet_de). Ce qui est affiché est le jet EN VIGUEUR — il peut encore venir de la
## configuration du jeu tant que le joueur n'a rien choisi ici (voir Options.a_une_puissance_choisie).
func _ecrire_le_detail_puissance() -> void:
	if label_detail_puissance == null:
		return
	var methode := CreationPersonnage.get_methode()
	var texte := ""
	if methode == GameConstants.MethodeCaracteristiques.AUCUNE:
		texte = (Traduction.texte("Ce jeu ne tire rien : sa création ne dépend pas d'un jet, il n'y a donc aucune puissance "
			+ "à choisir."))
	else:
		var puissance := Options.get_puissance_creation()
		texte = "« %s » : %s" % [
			GameConstants.get_nom_puissance(puissance), _phrase_de_puissance(puissance)
		]
		if methode == GameConstants.MethodeCaracteristiques.TIRAGE:
			texte += Traduction.texte(" Ici, le jet « %s » est lancé une fois par caractéristique.") % CreationPersonnage.get_jet()
		else:
			texte += Traduction.texte(" Ici, le jet « %s » remplit la réserve de points à répartir.") % CreationPersonnage.get_jet()
		#texte += ("\n\nLe jeu peut écrire son propre jet dans sa configuration : c'est le sien qui est lu "
			#+ "tant que tu n'as pas choisi de puissance ici.")
	label_detail_puissance.text = texte
	label_detail_puissance.add_theme_color_override("font_color", COULEUR_DETAIL)


## Le joueur a choisi une langue : elle s'applique TOUT DE SUITE (les textes déjà affichés changent sous ses
## yeux) et se range dans les options, d'où le démarrage suivant la relira (voir
## Traduction.appliquer_la_langue_des_options).
func _on_langue_choisie(index: int) -> void:
	var code := str(choix_langue.get_item_metadata(index))
	Traduction.choisir(code)
	Options.set_langue(code)
	_ecrire_le_detail_langue()


## Ce que la langue change — et ce qu'elle ne change pas encore : seuls les textes passés par `Traduction`
## (et ceux des scènes, que Godot traduit seul) suivent le choix ; le reste du jeu reste en français tant
## qu'il n'a pas été repris, ce qui se fait fichier par fichier (voir README, « Traduire le jeu »).
func _ecrire_le_detail_langue() -> void:
	if label_detail_langue == null:
		return
	var langue := Traduction.langue()
	var texte := Traduction.texte(
		"Le français est la langue d'origine du jeu : la colonne fr des catalogues de Languages/ peut réécrire "
		+ "ses textes. Les autres langues viennent des mêmes catalogues — une colonne de langue remplie dans un "
		+ "CSV et elle apparaît dans cette liste."
	)
	if langue != Traduction.LANGUE_SOURCE:
		texte = (Traduction.texte("Langue choisie : %s. Les textes traduits changent tout de suite ; ceux qui n'ont pas "
			+ "encore de traduction restent en français.")) % Traduction.nom_de_langue(langue)
	label_detail_langue.text = texte
	label_detail_langue.add_theme_color_override("font_color", COULEUR_DETAIL)


## Ce qu'une puissance veut dire, en un mot. Qualitatif à dessein, sans aucun chiffre : les jets sont les
## constantes de GameConstants, et l'écran les LIT — un « 3d6 » écrit ici mentirait le jour où elles changent.
func _phrase_de_puissance(puissance: GameConstants.PuissanceCaracteristiques) -> String:
	match puissance:
		GameConstants.PuissanceCaracteristiques.ELEVEE:
			return Traduction.texte("des personnages plus doués que la normale. Puissance similaire aux JDR sur table modernes")
		GameConstants.PuissanceCaracteristiques.HEROIQUE:
			return Traduction.texte("des personnages d'exception, pour qui veut forcer le destin.")
		_:
			return Traduction.texte("les valeurs du jeu de base, telles qu'il les annonce. Puissance similaire aux JDR sur table de type OSR.")
