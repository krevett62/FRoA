extends Control

## ⭐⭐⭐ L'ÉCRAN D'OPTIONS DU MENU PRINCIPAL (demande de l'auteur, 7 déc. 2026 : « on fait maintenant + l'écran
## des options — il n'y en aura qu'une pour le moment mais au moins la base sera là si on veut rajouter des
## options par la suite »).
##
## Il ne porte donc QU'UN RÉGLAGE : le mode de sauvegarde des parties à venir. En ajouter un, c'est une clé
## dans Engine/jeu/options.gd et un contrôle de plus ici — pas un nouveau système.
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
			+ "⚠️ Une défaite renvoie donc à TA dernière sauvegarde, pas au début du combat.")
	else:
		texte = ("Le jeu écrit la partie tout seul : à chaque changement d'écran, à chaque début et à chaque "
			+ "fin de combat. Il n'y a rien à faire, et rien à annuler — c'est le mode le plus dur.")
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
	texte += ("\n\n⚠️ Seule la RECOPIE est concernée. Lancer depuis un parchemin un sort qu'on ne maîtrise "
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
			+ "• Lancer : le geste est perdu (en combat, le tour), et le parchemin reste.") % (
				FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES))
	else:
		texte = ("Un échec dévore le parchemin : c'est le prix de l'étude, et il n'y a donc plus rien à "
			+ "retenter — ni la recopie, ni le lancer ratés ne laissent l'objet.")
	texte += ("\n\n⚠️ Un parchemin dont la recopie RÉUSSIT est consommé dans tous les cas : ce réglage ne "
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
			+ "⚠️ Les montées de niveau, elles, lancent toujours le dé.")
	else:
		texte = ("Le dé de vie est LANCÉ à la création, comme il l'est à chaque montée de niveau : deux "
			+ "personnages de la même classe ne commencent donc pas avec les mêmes points de vie.\n\n"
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
			+ "personnage, sur la caractéristique que le signe choisit (CA, initiative, PV maximum…).\n\n"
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
