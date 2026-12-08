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


## Le libellé d'une entrée du choix : ce que le joueur lit d'un coup d'œil.
func _libelle_mode(mode: GameConstants.ModeSauvegarde) -> String:
	if mode == GameConstants.ModeSauvegarde.MANUEL:
		return "Manuel — on sauvegarde soi-même"
	return "Hardcore — la partie s'écrit toute seule"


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


func _on_retour_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)
