class_name Portraits
extends RefCounted

## Les portraits des personnages : un personnage porte son portrait, et un personnage créé au centre
## d'entraînement n'en a aucun — il faut donc pouvoir lui en assigner un.
##
## DEUX DOSSIERS SONT BALAYÉS, le second appartenant à l'utilisateur :
##   • `GameConstants.DOSSIER_PORTRAITS` — ceux livrés avec le jeu, dans les assets du projet ;
##   • `GameConstants.DOSSIER_PORTRAITS_JOUEUR` — dans les DONNÉES du jeu (`user://`, à côté des
##     sauvegardes et du fichier d'options) : c'est ce dossier-là qui survit à une mise à jour du jeu.
##
## Une image de `user://` n'est PAS importée par Godot : `ResourceLoader.exists` rend FAUX sur elle et
## `load()` rend `null` (avec une erreur) — seule `Image.load_from_file` la lit ; le jeu importé, lui, se
## charge par `load()`. On ne stocke donc jamais la texture choisie mais son CHEMIN (voir
## `FicheEntite.chemin_du_portrait`), que `charger()` relit à chaque affichage. Un dossier ABSENT n'est pas
## une erreur (installation neuve) : on rend une liste vide sans rien signaler.


## Tous les portraits disponibles, les deux dossiers confondus, triés par chemin. Le chemin rendu se
## donne tel quel à `charger()` et se range dans `FicheEntite.chemin_du_portrait`.
static func get_les_portraits() -> Array[String]:
	var trouves: Array[String] = []
	for dossier in [GameConstants.DOSSIER_PORTRAITS, GameConstants.DOSSIER_PORTRAITS_JOUEUR]:
		for chemin in _lister_les_images(dossier):
			if not trouves.has(chemin):
				trouves.append(chemin)
	trouves.sort()
	return trouves


## Le nom à MONTRER pour un portrait : le nom du fichier sans dossier ni extension (« ragnar.png » se lit
## « ragnar »).
static func get_nom_du_portrait(chemin: String) -> String:
	return chemin.get_file().get_basename()


## Charge un portrait, ou null s'il n'existe pas ou n'est pas une image. Les DEUX façons de lire une image
## selon d'où elle vient (voir l'avertissement de tête) sont ici ; l'appelant n'a pas à le savoir.
static func charger(chemin: String) -> Texture2D:
	if chemin.is_empty():
		return null
	if chemin.begins_with("res://"):
		if not ResourceLoader.exists(chemin):
			return null
		var importee := load(chemin)
		if importee is Texture2D:
			return importee
		return null
	if not FileAccess.file_exists(chemin):
		return null
	var image := Image.load_from_file(chemin)
	if image == null:
		return null
	return ImageTexture.create_from_image(image)


## Les images d'un dossier, ET DE SES SOUS-DOSSIERS : les portraits du jeu sont rangés en sous-dossiers
## (`Assets/Portraits/Characters/`), ne pas descendre les cacherait TOUS. La descente est bornée.
static func _lister_les_images(dossier: String, profondeur: int = 0) -> Array[String]:
	var images: Array[String] = []
	if not DirAccess.dir_exists_absolute(dossier):
		return images
	var acces := DirAccess.open(dossier)
	if acces == null:
		return images
	var extensions := ["png", "jpg", "jpeg", "webp", "bmp", "tga"]
	var prefixe := dossier if dossier.ends_with("/") else dossier + "/"
	acces.list_dir_begin()
	var nom := acces.get_next()
	while nom != "":
		if acces.current_is_dir():
			if not nom.begins_with(".") and profondeur < 3:
				images.append_array(_lister_les_images(prefixe + nom + "/", profondeur + 1))
			nom = acces.get_next()
			continue
		# À L'EXPORT, Godot renomme les images (« .png.import » / « .remap ») : on nettoie le suffixe, sans
		# quoi le jeu exporté ne trouverait plus ses propres portraits.
		var propre := nom.trim_suffix(".import").trim_suffix(".remap")
		var complet := prefixe + propre
		# On teste le FICHIER, PAS `ResourceLoader` : celui-ci dit NON à une image de `user://`, et la
		# filtrer ainsi ferait disparaître les portraits de l'utilisateur.
		if propre.get_extension().to_lower() in extensions \
				and not images.has(complet) and FileAccess.file_exists(complet):
			images.append(complet)
		nom = acces.get_next()
	acces.list_dir_end()
	return images
