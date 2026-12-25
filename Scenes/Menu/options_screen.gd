extends Control

## ⭐⭐⭐ L'ÉCRAN D'OPTIONS DU MENU PRINCIPAL (demande de l'auteur, 7 déc. 2026 : « on fait maintenant + l'écran
## des options — il n'y en aura qu'une pour le moment mais au moins la base sera là si on veut rajouter des
## options par la suite »).
##
## Il porte donc les RÉGLAGES DE PARTIE : le mode de sauvegarde, les PV au niveau 1 et à la montée, la
## recopie infaillible des parchemins et leur survie à l'échec, les signes de chance, et la méthode de
## création (répartition ou jets, avec sa puissance). ⚠️⚠️ CE COMMENTAIRE ANNONÇAIT « QU'UN SEUL RÉGLAGE » :
## c'était vrai au premier jour de cet écran, et plus depuis — chaque clé ajoutée à `Engine/jeu/options.gd` a
## reçu son contrôle ici, ce qui reste la règle (une clé, un contrôle, pas un nouveau système).
##
## ⚠️⚠️ CE QU'ON CHOISIT ICI NE TOUCHE AUCUNE PARTIE EXISTANTE. Le mode d'une partie vit dans SA sauvegarde
## et ne change plus une fois la partie commencée (voir GameConstants.ModeSauvegarde). L'écran le dit deux
## fois — dans l'en-tête et sous le choix — parce que c'est exactement ce qu'un joueur vient vérifier en
## ouvrant les options au milieu d'une partie.

const COULEUR_DETAIL := Color(0.72, 0.7, 0.64)

@onready var choix_mode: OptionButton = find_child("ChoixMode", true, false)
@onready var label_detail: Label = find_child("LabelDetail", true, false)
## ⭐⭐⭐ LES PV DE DÉPART AU NIVEAU 1 (demande de l'auteur, 8 déc. 2026). Un booléen se demande avec une
## case à cocher, pas avec une liste : « Maximum du dé de vie » est coché ou ne l'est pas.
@onready var choix_pv_niveau_1: CheckButton = find_child("ChoixPvNiveau1", true, false)
@onready var label_detail_pv: Label = find_child("LabelDetailPv", true, false)
## ⭐⭐⭐ ET LE MÊME RÉGLAGE POUR LA MONTÉE DE NIVEAU (demande de l'auteur, le même jour). ⚠️ Les deux sont
## VOISINS MAIS NE SE CONFONDENT PAS : celui-ci vaut pour les montées des parties EN COURS (il est lu à
## chaque montée), l'autre ne concerne que les personnages créés ensuite.
@onready var choix_pv_montee: CheckButton = find_child("ChoixPvMontee", true, false)
@onready var label_detail_pv_montee: Label = find_child("LabelDetailPvMontee", true, false)
## ⭐⭐⭐ ET CELLE DES PV DES ENNEMIS (demande de l'auteur, 25 déc. 2026 : « les tirer au lancement de chaque
## rencontre ... uniquement sur une option activée ou non ») : au début d'une rencontre, les créatures d'en face
## TIRENT leurs points de vie de leurs dés de vie, avec REPLI sur ceux de leur fiche quand elles n'en écrivent
## aucun (tout le bestiaire du d100). ⚠️ Elle ne concerne QUE les ennemis, et seulement au début du combat.
@onready var choix_ennemis_pv_tires: CheckButton = find_child("ChoixEnnemisPvTires", true, false)
@onready var label_detail_ennemis_pv_tires: Label = find_child("LabelDetailEnnemisPvTires", true, false)
## ⭐⭐ ET LA RECOPIE DES PARCHEMINS (demande de l'auteur, 9 déc. 2026 : « il faudra une option dans le menu
## "la recopie des parchemins n'échoue jamais" »). ⚠️ SEULE LA RECOPIE est concernée : lancer depuis un
## parchemin un sort qu'on ne maîtrise pas demande toujours son jet (voir Parchemins).
@onready var choix_recopie_infaillible: CheckButton = find_child("ChoixRecopieInfaillible", true, false)
@onready var label_detail_recopie: Label = find_child("LabelDetailRecopie", true, false)
## ⭐⭐⭐ ET LES PARCHEMINS RATÉS (demande de l'auteur, 9 déc. 2026 : « une option que les parchemins ne soient
## pas consommés en cas d'échec »). C'est l'autre moitié du même sujet : la case du dessus dit si la recopie
## JETTE, celle-ci dit si l'échec COÛTE l'objet.
@onready var choix_survit_echec: CheckButton = find_child("ChoixSurvitEchec", true, false)
@onready var label_detail_survit_echec: Label = find_child("LabelDetailSurvitEchec", true, false)
## ⭐⭐⭐ ET LES SIGNES PORTE-BONHEUR (demande de l'auteur, 10 déc. 2026 : « tu peux également ajouter une option
## dans le menu (activer les signes porte-bonheur) défaut sur vrai celle-ci »).
## ⚠️⚠️ CELUI-CI EST COCHÉ D'ORIGINE, contrairement à tous les autres : c'est le comportement du jeu, et la case
## n'existe que pour qui n'en veut pas. Le détail le dit, pour qu'on ne croie pas avoir activé quelque chose.
@onready var choix_signes_chance: CheckButton = find_child("ChoixSignesChance", true, false)
@onready var label_detail_signes_chance: Label = find_child("LabelDetailSignesChance", true, false)
## ⭐⭐⭐ LA CRÉATION DES PERSONNAGES (demande de l'auteur, 11 déc. 2026) : la MÉTHODE (« répartition » ou
## « tirage ») et la PUISSANCE (« standard », « élevée », « héroïque »). Deux listes, comme le mode de
## sauvegarde — c'est le même geste pour les six réglages de cet écran.
##
## ⚠️⚠️ QUAND LE JEU DIT AUCUNE, LES DEUX SONT GRISÉS : sa création est une règle de ce jeu-là (le d100 ne
## distribue rien, c'est la classe qui donne le profil), et il n'y a donc rien à choisir. C'est le seul cas
## où la configuration du jeu a le dernier mot contre le joueur (voir CreationPersonnage.get_methode).
@onready var choix_methode_creation: OptionButton = find_child("ChoixMethodeCreation", true, false)
@onready var choix_puissance: OptionButton = find_child("ChoixPuissance", true, false)
@onready var label_creation: Label = find_child("LabelCreation", true, false)
@onready var label_puissance: Label = find_child("LabelPuissance", true, false)
@onready var label_detail_creation: Label = find_child("LabelDetailCreation", true, false)
@onready var label_detail_puissance: Label = find_child("LabelDetailPuissance", true, false)


func _ready() -> void:
	if choix_mode == null:
		return
	# ⭐ On remplit le choix DEPUIS L'ÉNUMÉRÉ, jamais à la main : ajouter un mode un jour, c'est une ligne
	# dans GameConstants.ModeSauvegarde — les deux libellés ci-dessous sont les seuls mots à écrire.
	choix_mode.clear()
	for mode in [GameConstants.ModeSauvegarde.HARDCORE, GameConstants.ModeSauvegarde.MANUEL]:
		choix_mode.add_item(_libelle_mode(mode))
		choix_mode.set_item_metadata(choix_mode.item_count - 1, int(mode))
	choix_mode.selected = int(Options.get_mode_par_defaut())
	choix_mode.item_selected.connect(_on_mode_choisi)
	_ecrire_le_detail()

	# ⭐⭐⭐ LA CASE DES PV, sur le même principe : on la remplit DEPUIS LE RÉGLAGE, et on ne branche son
	# signal qu'APRÈS — sinon la poser déclencherait son propre gestionnaire, et le réglage se réécrirait
	# tout seul à chaque ouverture de l'écran (c'est déjà le geste de `choix_mode` juste au-dessus).
	if choix_pv_niveau_1 != null:
		choix_pv_niveau_1.button_pressed = Options.get_pv_max_niveau_1()
		choix_pv_niveau_1.toggled.connect(_on_pv_niveau_1_toggled)
		_ecrire_le_detail_pv()

	# ⭐ Et la case de la MONTÉE, sur le même principe exactement (remplir, PUIS brancher).
	if choix_pv_montee != null:
		choix_pv_montee.button_pressed = Options.get_pv_max_a_la_montee()
		choix_pv_montee.toggled.connect(_on_pv_montee_toggled)
		_ecrire_le_detail_pv_montee()

	# ⭐⭐⭐ ET CELLE DES PV DES ENNEMIS (25 déc. 2026), toujours le même geste : remplir, PUIS brancher.
	if choix_ennemis_pv_tires != null:
		choix_ennemis_pv_tires.button_pressed = Options.get_pv_des_ennemis_tires()
		choix_ennemis_pv_tires.toggled.connect(_on_ennemis_pv_tires_toggled)
		_ecrire_le_detail_ennemis_pv_tires()

	# ⭐ Et celle de la RECOPIE DES PARCHEMINS, toujours pareil : remplir, PUIS brancher.
	if choix_recopie_infaillible != null:
		choix_recopie_infaillible.button_pressed = Options.get_recopie_des_parchemins_infaillible()
		choix_recopie_infaillible.toggled.connect(_on_recopie_infaillible_toggled)
		_ecrire_le_detail_recopie()

	# ⭐⭐⭐ ET CELLE DES PARCHEMINS RATÉS (demande de l'auteur, 9 déc. 2026), même geste : remplir, PUIS
	# brancher.
	if choix_survit_echec != null:
		choix_survit_echec.button_pressed = Options.get_parchemins_survivent_a_l_echec()
		choix_survit_echec.toggled.connect(_on_survit_echec_toggled)
		_ecrire_le_detail_survit_echec()

	# ⭐⭐⭐ ET CELLE DES SIGNES PORTE-BONHEUR (demande de l'auteur, 10 déc. 2026), toujours pareil : remplir,
	# PUIS brancher. ⚠️ Elle arrive COCHÉE (le défaut du jeu), et c'est le réglage qui le dit — jamais un
	# `button_pressed = true` écrit ici, sinon la case mentirait dès qu'un joueur la décoche.
	if choix_signes_chance != null:
		choix_signes_chance.button_pressed = Options.get_signes_de_chance_actifs()
		choix_signes_chance.toggled.connect(_on_signes_chance_toggled)
		_ecrire_le_detail_signes_chance()

	# ⭐⭐⭐ LA MÉTHODE DE CRÉATION (demande de l'auteur, 11 déc. 2026), toujours pareil : on remplit DEPUIS
	# L'ÉNUMÉRÉ, on sélectionne le réglage, PUIS on branche — sinon poser la sélection déclencherait son
	# propre gestionnaire et le réglage s'écrirait tout seul à chaque ouverture de l'écran.
	# ⚠️⚠️ LES DEUX LISTES NE PROPOSENT JAMAIS « AUCUNE » : elle n'est pas un choix de joueur, c'est une
	# règle du jeu — et quand le jeu la déclare, ces deux listes sont GRISÉES (voir _remplir_le_choix_de_creation).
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

	# La sélection, l'état grisé et les deux détails se posent dans UN SEUL endroit : la méthode change ce
	# que la puissance DONNE (les six constantes de GameConstants), donc les deux se relisent ensemble.
	_remplir_le_choix_de_creation()
	if choix_methode_creation != null:
		choix_methode_creation.item_selected.connect(_on_methode_creation_choisie)
	if choix_puissance != null:
		choix_puissance.item_selected.connect(_on_puissance_choisie)


## Le libellé d'une entrée du choix : ce que le joueur lit d'un coup d'œil.
## ⭐⭐⭐ LE MOT VIENT DE GameConstants.get_nom_mode (son propre commentaire dit « le mot vit ICI et nulle
## part ailleurs ») : le menu de chargement s'en sert déjà (`save_slots.gd`). Ce que ce menu écrit en plus,
## c'est ce que le mode CHANGE — son explication, pas son nom. Corrigé le 10 déc. 2026 : les deux noms
## étaient recopiés ici, donc rebaptiser un mode ne l'aurait pas changé là.
func _libelle_mode(mode: GameConstants.ModeSauvegarde) -> String:
	if mode == GameConstants.ModeSauvegarde.MANUEL:
		return "%s — on sauvegarde soi-même" % GameConstants.get_nom_mode(mode)
	return "%s — la partie s'écrit toute seule" % GameConstants.get_nom_mode(mode)


func _on_mode_choisi(index: int) -> void:
	# ⚠️ On relit le mode dans les MÉTADONNÉES de l'entrée : c'est lui qui fait foi, pas le rang de la ligne
	# (un jour où l'on réordonnerait le menu, le rang ne voudrait plus rien dire).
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
		texte = ("La partie ne s'écrit plus toute seule : le jeu tient à jour une SAUVEGARDE AUTOMATIQUE, "
			+ "que tu peux reprendre depuis l'écran de chargement. C'est toi qui sauvegardes, à la taverne "
			+ "ou au menu de camp — et tu peux quitter sans sauvegarder.\n\n"
			+ "⚠️ Une défaite renvoie donc à TA dernière sauvegarde, ou à la sauvegarde automatique.")
	else:
		texte = ("Le jeu écrit la partie tout seul : à chaque changement d'écran, à chaque début et à chaque "
			+ "fin de combat. Il n'y a rien à faire, et rien à annuler — c'est le mode original, et le plus impitoyable.")
	label_detail.text = texte
	label_detail.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_pv_niveau_1_toggled(actif: bool) -> void:
	Options.set_pv_max_niveau_1(actif)
	_ecrire_le_detail_pv()


## ⭐⭐ LA RECOPIE DES PARCHEMINS : le réglage s'écrit, puis son détail se réécrit — comme les autres.
func _on_recopie_infaillible_toggled(actif: bool) -> void:
	Options.set_recopie_des_parchemins_infaillible(actif)
	_ecrire_le_detail_recopie()


## ⭐⭐⭐ CE QUE CE RÉGLAGE CHANGE, ET SURTOUT CE QU'IL NE CHANGE PAS : seule la RECOPIE est concernée. Lancer
## depuis un parchemin un sort qu'on ne maîtrise pas — niveau trop bas, ou sort d'une autre classe — demande
## toujours son jet (voir Parchemins).
func _ecrire_le_detail_recopie() -> void:
	if label_detail_recopie == null:
		return
	var texte := ""
	if Options.get_recopie_des_parchemins_infaillible():
		texte = ("Recopier un parchemin dans son grimoire réussit toujours : le jet de la caractéristique "
			+ "d'incantation n'est pas lancé. Le parchemin est consommé, comme d'habitude.")
	else:
		texte = ("La recopie se tente : un jet de la caractéristique d'incantation du personnage contre la "
			+ "difficulté écrite sur le parchemin. ⚠️ Un échec perd le parchemin — et il est perdu aussi "
			+ "quand la recopie réussit : c'est le prix de l'étude.")
	texte += ("\n\n⚠️ Seule la RECOPIE est concernée. L'incantation depuis un parchemin d'un sort qu'on ne maîtrise "
		+ "pas — niveau trop bas, ou sort d'une autre classe — demande toujours son jet.")
	label_detail_recopie.text = texte
	label_detail_recopie.add_theme_color_override("font_color", COULEUR_DETAIL)


## ⭐⭐⭐ LES PARCHEMINS RATÉS : le réglage s'écrit, puis son détail se réécrit — comme les autres.
func _on_survit_echec_toggled(actif: bool) -> void:
	Options.set_parchemins_survivent_a_l_echec(actif)
	_ecrire_le_detail_survit_echec()


## ⭐⭐⭐ CE QUE CE RÉGLAGE CHANGE, ET CE QU'IL NE CHANGE PAS. ⚠️ Il ne touche que l'ÉCHEC : un parchemin dont
## la recopie RÉUSSIT est consommé, comme toujours. Ce qu'un échec coûte alors :
##   • en le RECOPIANT : l'objet reste au sac, mais le même sort attend le délai de jeu avant d'être retenté ;
##   • en le LANÇANT : seul le geste est perdu — en combat, le tour — et le parchemin reste.
func _ecrire_le_detail_survit_echec() -> void:
	if label_detail_survit_echec == null:
		return
	var texte := ""
	if Options.get_parchemins_survivent_a_l_echec():
		texte = ("Un échec ne consomme plus le parchemin : il reste au sac.\n\n"
			+ "• Recopier : le même sort ne se retente pas avant %s de jeu — on étudie, on ne force pas.\n"
			+ "• Incantation : le geste est perdu (en combat, le tour), et le parchemin reste.") % (
				FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES))
	else:
		texte = ("Un échec détruit le parchemin : c'est le prix de l'étude, et il n'y a donc plus rien à "
			+ "retenter — ni la recopie, ni le lancer ratés ne laissent l'objet.")
	texte += ("\n\n⚠️ Un parchemin dont la recopie ou l'incantation RÉUSSIT est consommé dans tous les cas : ce réglage ne "
		+ "concerne que l'échec.")
	label_detail_survit_echec.text = texte
	label_detail_survit_echec.add_theme_color_override("font_color", COULEUR_DETAIL)


## ⭐⭐⭐ CE QUE CE RÉGLAGE CHANGE, ET CE QU'IL NE CHANGE PAS — la même politesse que pour le mode de
## sauvegarde : un joueur qui ouvre les options au milieu d'une partie doit pouvoir lire d'un coup d'œil
## si cela touche sa partie. ⚠️ Ici, la réponse est NON : les PV d'un personnage sont décidés à sa CRÉATION
## et vivent ensuite dans sa sauvegarde (voir FicheEntite).
func _ecrire_le_detail_pv() -> void:
	if label_detail_pv == null:
		return
	var texte := ""
	if Options.get_pv_max_niveau_1():
		texte = ("Chaque personnage de niveau 1 part avec le MAXIMUM de son dé de vie, plus la Constitution "
			+ "si sa classe la compte. C'est la convention des jeux dont celui-ci s'inspire : un héros qui "
			+ "commence avec 1 PV n'est pas jouable.\n\n"
			+ "⚠️ Les montées de niveau, elles, dépendent d'une seconde option.")
	else:
		texte = ("Le dé de vie est LANCÉ à la création: deux personnages de la même classe ne commencent "
			+ "donc pas avec les mêmes points de vie.\n\n"
			+ "⚠️ Une partie déjà commencée n'est pas concernée : ses points de vie sont écrits dans sa "
			+ "sauvegarde, et ce réglage ne vaut que pour les personnages créés ensuite.")
	label_detail_pv.text = texte
	label_detail_pv.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_pv_montee_toggled(actif: bool) -> void:
	Options.set_pv_max_a_la_montee(actif)
	_ecrire_le_detail_pv_montee()


## ⭐⭐⭐ CE QUE LE SECOND RÉGLAGE CHANGE — et la différence avec le premier, qui est la seule chose qu'un
## joueur doive comprendre ici : celui-ci est lu à CHAQUE montée, donc il vaut pour sa partie en cours.
func _ecrire_le_detail_pv_montee() -> void:
	if label_detail_pv_montee == null:
		return
	var texte := ""
	if Options.get_pv_max_a_la_montee():
		texte = (("Chaque montée de niveau donne le MAXIMUM du dé de vie de la classe, au lieu du dé lancé. "
			+ "Un personnage ne peut donc plus « rater » un niveau, ce qui égalise la progression de toute "
			+ "l'équipe.\n\n"
			+ "⚠️ Contrairement au réglage du dessus, celui-ci s'applique aux parties DÉJÀ COMMENCÉES : il est "
			+ "lu au moment de chaque montée. ⚠️ Il ne concerne que les points de vie : les réserves (magie, "
			+ "%s) gagnées à la montée viennent des tables de la classe, pas d'un dé.")
			% GameConstants.get_nom_reserve_sp())
	else:
		texte = ("Le dé de vie de la classe est LANCÉ à chaque montée, comme dans les jeux dont celui-ci "
			+ "s'inspire : une montée peut donc rapporter peu, et le hasard fait partie de la progression.")
	label_detail_pv_montee.text = texte
	label_detail_pv_montee.add_theme_color_override("font_color", COULEUR_DETAIL)


## ⭐⭐⭐ LES PV DES ENNEMIS : le réglage s'écrit, puis son détail se réécrit — comme tous les autres.
func _on_ennemis_pv_tires_toggled(actif: bool) -> void:
	Options.set_pv_des_ennemis_tires(actif)
	_ecrire_le_detail_ennemis_pv_tires()


## ⭐⭐⭐ CE QUE CE RÉGLAGE CHANGE, ET CE QU'IL NE CHANGE PAS : il ne touche QUE les créatures d'en face, et
## seulement celles qui annoncent des dés de vie. Le dire ici évite au joueur de croire que son équipe bouge —
## ses PV sont à elle, gagnés niveau après niveau (voir FicheEntite.tirer_les_pv_de_ses_des_de_vie).
func _ecrire_le_detail_ennemis_pv_tires() -> void:
	if label_detail_ennemis_pv_tires == null:
		return
	var texte := ""
	if Options.get_pv_des_ennemis_tires():
		texte = ("Au début de chaque rencontre, les créatures TIRENT leurs points de vie de leurs dés de vie : "
			+ "cinq gobelins de « 3d8 » n'ont plus tous 13 PV, et une bande devient imprévisible d'une rencontre "
			+ "à l'autre. C'est vrai des créatures d'en face comme de celles qu'on INVOQUE — les deux camps.")
	else:
		texte = ("Les créatures gardent les points de vie de leur fiche : tous les gobelins d'une même bande "
			+ "ont donc exactement les mêmes.")
	texte += ("\n\n⚠️ Seulement celles qui annoncent des dés de vie : une créature qui n'en écrit aucun — tout le "
		+ "bestiaire du d100 — garde les points de vie de sa fiche. ⚠️ Les HÉROS ne sont jamais concernés : leurs "
		+ "points de vie sont les leurs, gagnés niveau après niveau. ⚠️ Un renfort et un allié invoqué tirent "
		+ "aussi, au moment où ils entrent en scène.")
	label_detail_ennemis_pv_tires.text = texte
	label_detail_ennemis_pv_tires.add_theme_color_override("font_color", COULEUR_DETAIL)


## ⭐⭐⭐ LES SIGNES PORTE-BONHEUR : le réglage s'écrit, puis son détail se réécrit — comme tous les autres.
func _on_signes_chance_toggled(actif: bool) -> void:
	Options.set_signes_de_chance_actifs(actif)
	_ecrire_le_detail_signes_chance()


## ⭐⭐⭐ CE QUE CE RÉGLAGE CHANGE — et, comme pour le mode de sauvegarde, ce qu'il NE change PAS : un personnage
## qui a déjà son signe le garde. ⚠️ Celui-ci arrive COCHÉ : le texte le dit, pour qu'on ne croie pas avoir
## ouvert quelque chose en venant ici.
func _ecrire_le_detail_signes_chance() -> void:
	if label_detail_signes_chance == null:
		return
	var texte := ""
	if Options.get_signes_de_chance_actifs():
		texte = ("C'est le réglage du jeu, et il est donc actif d'origine : en règles d20, chaque personnage TIRE "
			+ "AU SORT un signe porte-bonheur en arrivant — à sa création comme à l'entrée d'un personnage du "
			+ "roster de départ. C'est un don permanent, dont le bonus vaut le MODIFICATEUR de Chance du "
			+ "personnage, sur la caractéristique que le signe choisit (CA, initiative, PV maximum, etc…).\n\n"
			+ "⚠️ Les règles d100 ne connaissent pas les signes de chance : elles n'en donnent aucun.")
	else:
		texte = ("Personne ne tire de signe porte-bonheur : les personnages arrivent sans lui, en d20 comme "
			+ "en d100.")
	texte += ("\n\n⚠️ Cela ne vaut que pour les personnages qui ARRIVENT : ceux qui ont déjà leur signe le "
		+ "gardent, et rien n'est retiré d'une partie en cours.")
	label_detail_signes_chance.text = texte
	label_detail_signes_chance.add_theme_color_override("font_color", COULEUR_DETAIL)


func _on_retour_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)


## ==============================================================================
## LA CRÉATION DES PERSONNAGES : LA MÉTHODE ET LA PUISSANCE
## ==============================================================================

## ⭐⭐⭐ REMPLIT LES DEUX LISTES DEPUIS LES RÉGLAGES, GRISE SI LE JEU A TRANCHÉ, ET RÉÉCRIT LES DÉTAILS.
## Un seul endroit, appelé à l'ouverture ET après chaque geste : la méthode change ce que la puissance
## DONNE (voir GameConstants.get_jet_de), donc les deux se relisent toujours ensemble.
func _remplir_le_choix_de_creation() -> void:
	var par_le_jeu := (
		ConfigurationPartie.get_active().methode_caracteristiques
		== GameConstants.MethodeCaracteristiques.AUCUNE
	)

	if choix_methode_creation != null:
		choix_methode_creation.disabled = par_le_jeu
		if par_le_jeu:
			# ⚠️ RIEN DE SÉLECTIONNÉ, ET C'EST VOULU : afficher « répartition de points » quand le jeu, lui,
			# ne répartit rien serait un mensonge. Le détail juste en dessous dit ce que le jeu fait.
			choix_methode_creation.selected = -1
		else:
			_selectionner(choix_methode_creation, int(CreationPersonnage.get_methode()))
	if choix_puissance != null:
		choix_puissance.disabled = par_le_jeu
		if par_le_jeu:
			choix_puissance.selected = -1
		else:
			_selectionner(choix_puissance, int(Options.get_puissance_creation()))

	# ⚠️ LE MOT AUSSI SE GRISE : une liste grisée sous un titre qui ne l'est pas laisse croire qu'on peut
	# cliquer le titre. Le titre reste lisible — il dit seulement qu'il n'y a rien à décider ici.
	_griser_une_etiquette(label_creation, par_le_jeu)
	_griser_une_etiquette(label_puissance, par_le_jeu)

	_ecrire_le_detail_creation()
	_ecrire_le_detail_puissance()


## Sélectionne l'entrée dont la MÉTADONNÉE vaut `valeur` — jamais un rang écrit à la main : le jour où l'on
## réordonnerait les entrées, un rang ne voudrait plus rien dire (le geste de _on_mode_choisi).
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
	# ⚠️ La méthode change le jet de CHAQUE puissance : les deux détails se réécrivent.
	_remplir_le_choix_de_creation()


func _on_puissance_choisie(index: int) -> void:
	if choix_puissance == null:
		return
	Options.set_puissance_creation(
		choix_puissance.get_item_metadata(index) as GameConstants.PuissanceCaracteristiques)
	_remplir_le_choix_de_creation()


## ⭐⭐⭐ CE QUE LA MÉTHODE CHANGE — et, comme toujours sur cet écran, ce qu'elle NE change PAS : rien d'une
## partie en cours. ⚠️ Le jet est montré EN CLAIR parce que c'est lui qui décide de la puissance des héros ;
## il est LU (get_jet), jamais recopié.
## ⚠️⚠️ ON N'APPELLE PAS `get_points_de_repartition()` ICI : avec une formule, elle LANCE les dés — un texte
## d'écran qui changerait à chaque affichage. On montre la formule, pas son résultat.
func _ecrire_le_detail_creation() -> void:
	if label_detail_creation == null:
		return
	var methode := CreationPersonnage.get_methode()
	var texte := ""
	if methode == GameConstants.MethodeCaracteristiques.AUCUNE:
		texte = ("Ce jeu ne laisse rien choisir : il crée ses personnages selon ses propres règles (%s), et "
			+ "c'est donc LUI qui décide — les deux réglages ci-dessus sont grisés pour le dire.") % (
				GameConstants.get_nom_methode_caracteristiques(methode))
	elif methode == GameConstants.MethodeCaracteristiques.TIRAGE:
		texte = ("Chaque caractéristique est TIRÉE à la création : le jet « %s » est lancé pour chacune "
			+ "d'elles, et le résultat reste. Deux personnages de la même classe ne se ressemblent donc "
			+ "pas — la chance fait partie du héros.") % CreationPersonnage.get_jet()
	else:
		texte = ("Chaque caractéristique part de %d, et une RÉSERVE de points se répartit à volonté : le "
			+ "nombre de points vient de la puissance choisie (« %s »). C'est la création des jeux dont "
			+ "celui-ci s'inspire — on décide de son héros au lieu de le tirer.") % [
				CreationPersonnage.get_base(), CreationPersonnage.get_jet()
			]
	texte += ("\n\n⚠️ Ce réglage vaut pour les personnages créés ENSUITE : ceux qui existent déjà gardent "
		+ "leurs caractéristiques.")
	label_detail_creation.text = texte
	label_detail_creation.add_theme_color_override("font_color", COULEUR_DETAIL)


## ⭐⭐⭐ CE QUE LA PUISSANCE CHANGE : le jet lui-même (les trois valeurs de chaque méthode, dans
## GameConstants.get_jet_de). ⚠️ Ce qui est affiché est le jet EN VIGUEUR — il peut encore venir de la
## configuration du jeu tant que le joueur n'a rien choisi ici (voir Options.a_une_puissance_choisie).
func _ecrire_le_detail_puissance() -> void:
	if label_detail_puissance == null:
		return
	var methode := CreationPersonnage.get_methode()
	var texte := ""
	if methode == GameConstants.MethodeCaracteristiques.AUCUNE:
		texte = ("Ce jeu ne tire rien : sa création ne dépend pas d'un jet, il n'y a donc aucune puissance "
			+ "à choisir.")
	else:
		var puissance := Options.get_puissance_creation()
		texte = "« %s » : %s" % [
			GameConstants.get_nom_puissance(puissance), _phrase_de_puissance(puissance)
		]
		if methode == GameConstants.MethodeCaracteristiques.TIRAGE:
			texte += " Ici, le jet « %s » est lancé une fois par caractéristique." % CreationPersonnage.get_jet()
		else:
			texte += " Ici, le jet « %s » remplit la réserve de points à répartir." % CreationPersonnage.get_jet()
		#texte += ("\n\n⚠️ Le jeu peut écrire son propre jet dans sa configuration : c'est le sien qui est lu "
			#+ "tant que tu n'as pas choisi de puissance ici.")
	label_detail_puissance.text = texte
	label_detail_puissance.add_theme_color_override("font_color", COULEUR_DETAIL)


## Ce qu'une puissance veut dire, en un mot. ⚠️ QUALITATIF À DESSEIN, sans aucun chiffre : les jets sont les
## constantes de GameConstants (l'auteur les règle), et l'écran les LIT — un « 3d6 » écrit ici mentirait le
## jour où il les change.
func _phrase_de_puissance(puissance: GameConstants.PuissanceCaracteristiques) -> String:
	match puissance:
		GameConstants.PuissanceCaracteristiques.ELEVEE:
			return "des personnages plus doués que la normale. Puissance similaire aux JDR sur table modernes"
		GameConstants.PuissanceCaracteristiques.HEROIQUE:
			return "des personnages d'exception, pour qui veut forcer le destin."
		_:
			return "les valeurs du jeu de base, telles qu'il les annonce. Puissance similaire aux JDR sur table de type OSR."
