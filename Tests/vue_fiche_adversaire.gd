extends Control

## LE HARNAIS DE LA FICHE D'ADVERSAIRE (voir Scenes/Hub/popup_fiche_adversaire.gd).
##
## Il monte une créature EN CODE (aucune ressource du projet n'est touchée), lui pose deux états — un poison
## qu'on vient de lui inoculer et une bénédiction —, puis ouvre la petite fiche à plusieurs rangs de
## connaissance pour qu'on VOIE, à l'écran, ce qui se cache et ce qui ne se cache pas.
##
## ⚠️ Les états doivent se voir DÈS LE RANG 0 (demande de l'auteur : « même sur un monstre non identifié,
## ça peut servir de mémoire ») : c'est la première chose à vérifier sur la capture.
##
## Régler `rang` sur 0, 1, 2, 3 ou 4 pour regarder une autre étape de la connaissance.

@export var rang: int = 0


func _ready() -> void:
	var monstre := FicheEntite.new()
	monstre.nom = "Gnoll de la fosse"
	monstre.level = 3
	monstre.pv_max = 22
	monstre.pv_actuels = 11
	monstre.nb_attaques = 2
	monstre.force = 15
	monstre.dexterite = 12
	monstre.constitution = 14
	monstre.resistances[GameConstants.TypeDegats.TRANCHANT] = 25
	monstre.reduction[GameConstants.TypeDegats.PERFORANT] = 3
	monstre.mr = 15
	monstre.appliquer_statut("poison")
	monstre.appliquer_statut("blessing")

	var fiche := PopupFicheAdversaire.new()
	add_child(fiche)
	fiche.ouvrir(monstre, rang)
	# ⭐ On la CENTRE dans la fenêtre : la petite fiche se pose au milieu de l'écran, comme un panneau.
	await get_tree().process_frame
	fiche.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	print("harness — rang affiché : ", fiche.get_rang_affiche())
	# ⭐ LES DEUX RANGS D'ESSENTIEL : celui qu'on regarde, et le tout-premier (le titre, les « ??? » et les
	# points de vie dont seul le maximum est connu : « ??? / 22 »).
	print("harness — rang 0 : ", DescriptionAdversaire.get_texte(monstre, 0).replace("\n", " | "))
	print("harness — rang maximal : ",
		DescriptionAdversaire.get_texte(monstre, DescriptionAdversaire.get_rang_maximal()).replace("\n", " | "))
	print("harness — États : ", PopupFicheAdversaire.get_texte_des_etats(monstre))
	print("harness — titre : ", DescriptionAdversaire.get_titre(monstre, rang))
