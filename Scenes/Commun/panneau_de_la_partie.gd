class_name PanneauDeLaPartie
extends PanelContainer

## ⭐⭐⭐ LE BANDEAU DE LA PARTIE — UNE SEULE SCÈNE, PLUSIEURS ÉCRANS.
##
## Demande de l'auteur (24 déc. 2026) : « le bandeau affiché sur la carte du monde, on ne pourrait pas lui créer sa
## propre scène et l'instancier ? Comme ça tu ne dois pas refaire deux fois le travail entre la vue du donjon et la
## vue de la world map, ils appellent tous les deux le même bandeau avec les mêmes infos. »
##
## Il porte le cadre, la police et les cinq lignes de la partie — le LIEU, la BOURSE, l'HEURE, l'ÉQUIPE ACTIVE et la
## SAUVEGARDE — et il les REMPLIT LUI-MÊME (voir `rafraichir`) : aucun écran hôte n'a de phrase à écrire, ni de
## style à recopier.
##
## ⚠️ CHAQUE HÔTE CHOISIT CE QU'IL MONTRE (voir les trois réglages plus bas) : le hub est le poste de commandement et
## montre tout ; la carte du monde a déjà le lieu (« Vous êtes à … », « En route vers … ») et l'horloge dans sa
## colonne, et un écran de voyage n'a pas à parler de sauvegarde — elle ne garde donc que la bourse et l'équipe
## active. Une ligne cachée n'est pas une phrase perdue : c'est la MÊME scène, pour deux usages.
##
## ⚠️⚠️ LES NOMS DES NŒUDS NE CHANGENT PAS (`LabelLieu`, `LabelGold`, `LabelTemps`, `LabelEquipeActive`,
## `LabelSauvegarde`) : les écrans hôtes et les essais les retrouvent par `find_child` (ou par leur chemin dans la
## colonne), quelle que soit la scène qui les instancie.

## Le lieu où l'on se trouve : le hub le nomme (« Cendregarde — ville »), la carte le tait (sa colonne dit déjà
## « Vous êtes à … » ou « En route vers … »).
@export var montrer_le_lieu: bool = true
## L'horloge de la partie : montrée par le hub, tue sur la carte, dont la colonne porte déjà son `LabelTemps`.
@export var montrer_le_temps: bool = true
## Le rappel de sauvegarde : il parle du poste de commandement (le slot, le mode manuel), donc le hub seul le montre.
@export var montrer_la_sauvegarde: bool = true
## ⭐⭐ CE QU'ON ÉCRIT QUAND PERSONNE N'EST ACTIF. Le hub, poste de commandement, NOMME le cas (« Aucune équipe active
## sélectionnée ») ; la carte n'a rien à en dire et CACHE la ligne — d'où la chaîne vide que pose la scène de la
## carte. La phrase « il y a une équipe », elle, vient de `GameState` : les deux écrans disent la même.
@export var texte_sans_equipe: String = "Aucune équipe active sélectionnée"
## ⭐⭐ LA LIGNE DE BOURSE EST LONGUE (l'or ET six ressources) : dans une colonne étroite — celle de la carte du
## monde — elle DOIT revenir à la ligne, sinon elle déborde de son cadre ; dans le hub, qui a toute la largeur, elle
## reste d'un seul tenant, comme elle l'a toujours été (⚠️ mesuré : repliée à 600 px, elle fait mordre l'encart sur
## le menu du hub — voir Tests/test_ecrans_hub.gd::test_le_menu_ne_mord_pas_l_encart). C'est une question de
## LOGEMENT, pas de contenu : les mots, eux, ne changent pas d'un écran à l'autre.
@export var bourse_retour_a_la_ligne: bool = false
## ⭐⭐ LA TAILLE DES DEUX LIGNES QUI SE PARTAGENT, par hôte : le hub a toute la largeur et lit grand (26 et 22,
## ses tailles d'origine) ; dans une colonne — celle de la carte, celle du donjon — on baisse d'un cran. Demande de
## l'auteur, 24 déc. 2026 : « pour le panneau de ressources réduis un peu la police quand on est en exploration ».
## ⚠️ Les lignes CACHÉES (lieu, temps, sauvegarde) gardent les tailles de la scène : rien à régler pour elles.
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


## ⭐⭐⭐ LE REMPLISSAGE DE CES CINQ LIGNES, ET LE SEUL DU PROJET. Tout est LU : la bourse et l'équipe active viennent
## de `GameState` (voir `get_texte_bourse` / `get_texte_equipe_active`), l'heure de l'horloge de la partie, le lieu
## de la fiche du site. Changer une phrase une fois la change partout.
func rafraichir() -> void:
	if label_lieu != null and montrer_le_lieu:
		var site := GameState.site_actuel
		if site == null:
			label_lieu.text = "Aucun lieu (voir %s)" % DefinitionsSites.DOSSIER_SITES
		else:
			label_lieu.text = "%s — %s" % [site.nom, "ville" if site.est_une_ville() else "donjon"]

	if label_gold != null:
		# ⭐⭐⭐ LA BOURSE EST UNE PHRASE DE `GameState` : l'or ET les trois ressources (camp, bricolage,
		# composantes de sort) — demande de l'auteur : « un décompte de ressources en bandeau pour la partie ».
		label_gold.text = GameState.get_texte_bourse()

	if label_temps != null and montrer_le_temps and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()

	if label_equipe_active != null:
		# ⭐⭐ LA PHRASE EST PARTAGÉE (voir GameState.get_texte_equipe_active) : le hub et la carte affichent le
		# même bandeau, et deux formulations finiraient par diverger. Elle est VIDE sans équipe active ; c'est
		# l'hôte qui décide alors quoi dire (voir `texte_sans_equipe`, vide = on cache la ligne).
		var texte_equipe: String = GameState.get_texte_equipe_active()
		if texte_equipe.is_empty():
			texte_equipe = texte_sans_equipe
		label_equipe_active.visible = not texte_equipe.is_empty()
		label_equipe_active.text = texte_equipe

	if label_sauvegarde != null and montrer_la_sauvegarde:
		# Rappel du slot sur lequel la partie en cours s'écrit toute seule, ET de son mode : en manuel, le joueur
		# doit savoir que le jeu n'écrit plus de lui-même, et par où il peut le faire (voir GameConstants).
		if GameState.slot_actuel > 0:
			var nom := GameState.nom_sauvegarde_actuelle
			if nom.is_empty():
				nom = "Partie %d" % GameState.slot_actuel
			label_sauvegarde.text = "Sauvegarde : %s (slot %d)" % [nom, GameState.slot_actuel]
			if GameState.sauvegarde_manuelle():
				label_sauvegarde.text += "  ·  MANUEL — pense à sauvegarder (taverne, camp)"
		else:
			label_sauvegarde.text = "Aucune partie en cours"
