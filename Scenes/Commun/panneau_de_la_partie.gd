class_name PanneauDeLaPartie
extends PanelContainer

## Le bandeau de la partie : une seule scène, plusieurs écrans (le hub, la carte du monde, le donjon).
##
## Il porte le cadre, la police et les cinq lignes de la partie — le LIEU, la BOURSE, l'HEURE, l'ÉQUIPE ACTIVE et
## la SAUVEGARDE — et il les REMPLIT LUI-MÊME (voir `rafraichir`) : aucun écran hôte n'a de phrase à écrire ni de
## style à recopier.
##
## Chaque hôte choisit ce qu'il montre (voir les trois réglages plus bas) : le hub, poste de commandement, montre
## tout ; la carte du monde a déjà le lieu et l'horloge dans sa colonne et ne garde que la bourse et l'équipe
## active.
##
## Les NOMS DES NŒUDS NE CHANGENT PAS (`LabelLieu`, `LabelGold`, `LabelTemps`, `LabelEquipeActive`,
## `LabelSauvegarde`) : les écrans hôtes les retrouvent par `find_child` ou par leur chemin dans la colonne.

## Le lieu où l'on se trouve : le hub le nomme (« Cendregarde — ville »), la carte le tait (sa colonne dit déjà
## où l'on est).
@export var montrer_le_lieu: bool = true
## L'horloge de la partie : montrée par le hub, tue sur la carte, dont la colonne porte déjà son `LabelTemps`.
@export var montrer_le_temps: bool = true
## Le rappel de sauvegarde : il parle du poste de commandement (le slot, le mode manuel), donc le hub seul le montre.
@export var montrer_la_sauvegarde: bool = true
## Ce qu'on écrit quand personne n'est actif : le hub, poste de commandement, NOMME le cas (« Aucune équipe
## active sélectionnée ») ; la carte met la chaîne vide et CACHE la ligne. La phrase « il y a une équipe » vient
## de `GameState` : les deux écrans disent la même.
@export var texte_sans_equipe: String = Traduction.texte("PANNEAU_EQUIPE_ACTIVE_TEXT")
## La ligne de bourse est LONGUE (l'or ET six ressources) : dans une colonne étroite — celle de la carte — elle
## DOIT revenir à la ligne, sinon elle déborde de son cadre ; dans le hub, qui a toute la largeur, elle reste
## d'un seul tenant. Question de LOGEMENT, pas de contenu.
@export var bourse_retour_a_la_ligne: bool = false
## Taille des deux lignes qui se partagent, par hôte : le hub a toute la largeur et lit grand (26 et 22, ses
## tailles d'origine) ; dans une colonne — carte, donjon — on baisse d'un cran. Les lignes CACHÉES (lieu, temps,
## sauvegarde) gardent les tailles de la scène.
@export var taille_de_la_bourse: int = 26
@export var taille_de_l_equipe: int = 22

@onready var label_lieu: Label = find_child("LabelLieu", true, false)
@onready var label_gold: Label = find_child("LabelGold", true, false)
@onready var label_temps: Label = find_child("LabelTemps", true, false)
@onready var label_equipe_active: Label = find_child("LabelEquipeActive", true, false)
@onready var label_sauvegarde: Label = find_child("LabelSauvegarde", true, false)


func _ready() -> void:
	# Les lignes que l'hôte ne veut pas sont cachées AVANT le premier remplissage : rien ne se dessine pour être
	# effacé une image plus tard.
	if label_lieu != null:
		label_lieu.visible = montrer_le_lieu
		label_lieu.autowrap_mode = TextServer.AUTOWRAP_OFF
	if label_temps != null:
		label_temps.visible = montrer_le_temps
		label_temps.autowrap_mode = TextServer.AUTOWRAP_OFF
	if label_sauvegarde != null:
		label_sauvegarde.visible = montrer_la_sauvegarde
		# Ces deux-là sont LONGUES sur les deux écrans (« Sauvegarde : Partie 3 (slot 3)  ·  MANUEL — pense à
		# sauvegarder (taverne, camp) ») : elles reviennent à la ligne partout.
		label_sauvegarde.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if label_gold != null:
		label_gold.add_theme_font_size_override("font_size", taille_de_la_bourse)
		label_gold.autowrap_mode = (
			TextServer.AUTOWRAP_WORD_SMART if bourse_retour_a_la_ligne else TextServer.AUTOWRAP_OFF
		)
	if label_equipe_active != null:
		label_equipe_active.add_theme_font_size_override("font_size", taille_de_l_equipe)
		label_equipe_active.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rafraichir()


## Le remplissage de ces cinq lignes, et le seul du projet. Tout est LU : la bourse et l'équipe active viennent
## de `GameState` (voir `get_texte_bourse` / `get_texte_equipe_active`), l'heure de l'horloge de la partie, le lieu
## de la fiche du site. Changer une phrase une fois la change partout.
func rafraichir() -> void:
	if label_lieu != null and montrer_le_lieu:
		var site := GameState.site_actuel
		if site == null:
			label_lieu.text = Traduction.texte("PANNEAU_LIEU_TEXT") % DefinitionsSites.DOSSIER_SITES
		else:
			label_lieu.text = "%s — %s" % [site.nom, Traduction.texte("PANNEAU_RAFRAICHIR_TEXT_VILLE") if site.est_une_ville() else Traduction.texte("PANNEAU_RAFRAICHIR_TEXT_DONJON")]

	if label_gold != null:
		# La bourse est une phrase de `GameState` : l'or et les ressources (camp, bricolage, composantes de
		# sort).
		label_gold.text = GameState.get_texte_bourse()

	if label_temps != null and montrer_le_temps and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()

	if label_equipe_active != null:
		# La phrase est PARTAGÉE (voir GameState.get_texte_equipe_active) : deux formulations divergeraient. Elle
		# est VIDE sans équipe active, et l'hôte décide alors quoi dire (voir `texte_sans_equipe`, vide = on
		# cache la ligne).
		var texte_equipe: String = GameState.get_texte_equipe_active()
		if texte_equipe.is_empty():
			texte_equipe = texte_sans_equipe
		label_equipe_active.visible = not texte_equipe.is_empty()
		label_equipe_active.text = texte_equipe

	if label_sauvegarde != null and montrer_la_sauvegarde:
		# Rappel du slot sur lequel la partie s'écrit toute seule, ET de son mode : en manuel, le joueur doit
		# savoir que le jeu n'écrit plus de lui-même, et par où il peut le faire (voir GameConstants).
		if GameState.slot_actuel > 0:
			var nom := GameState.nom_sauvegarde_actuelle
			if nom.is_empty():
				nom = Traduction.texte("PANNEAU_RAFRAICHIR_TEXT_EMPTY") % GameState.slot_actuel
			label_sauvegarde.text = Traduction.texte("PANNEAU_SAUVEGARDE_TEXT_SAUVEGARDE_SLOT") % [nom, GameState.slot_actuel]
			if GameState.sauvegarde_manuelle():
				label_sauvegarde.text += Traduction.texte("PANNEAU_SAUVEGARDE_TEXT_NOTE")
		else:
			label_sauvegarde.text = Traduction.texte("COMMON_AUCUNE_PARTIE_EN_COURS_TEXT")
