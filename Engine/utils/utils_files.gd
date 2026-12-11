class_name FileUtils
extends RefCounted

# Retourne un tableau contenant tous les chemins des fichiers d'un dossier
# Optionnel : filtrer par extension (ex: ["png", "jpg"] ou ["tres"])
static func get_files_in_dir(folder_path: String, extensions: Array[String] = []) -> Array[String]:
	var files: Array[String] = []
	# ⚠️ UN DOSSIER ABSENT N'EST PAS UNE ERREUR, c'est une liste vide : c'est la règle qu'applique déjà
	# `GameConstants.fichiers_de`, le seul autre lister de fichiers du projet. Elle évite deux ennuis
	# réels : le dossier `user://portraits/` d'un joueur qui n'y a encore rien déposé, et le dossier de
	# test d'une suite qui n'a pas encore écrit dedans — lequel faisait ÉCHOUER le test, puisque tout
	# `push_error` fait échouer.
	if not DirAccess.dir_exists_absolute(folder_path):
		return files
	var dir := DirAccess.open(folder_path)
	
	if dir == null:
		push_error("Impossible d'ouvrir le dossier : " + folder_path)
		return files
		
	# S'assure que le chemin se termine bien par un "/"
	if not folder_path.ends_with("/"):
		folder_path += "/"
		
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	
	while file_name != "":
		if not dir.current_is_dir():
			# IMPORTANT POUR L'EXPORT : Quand tu exporteras ton jeu (.exe), Godot renomme 
			# les images en ".png.import" ou ".remap". On nettoie ce suffixe pour que load() marche toujours !
			var clean_name: String = file_name.trim_suffix(".import").trim_suffix(".remap")
			
			# On évite les doublons (si le fichier original et son .import coexistent dans l'éditeur)
			if not clean_name.ends_with(".uid"):
				var full_path: String = folder_path + clean_name
				if not full_path in files:
					if extensions.is_empty() or clean_name.get_extension().to_lower() in extensions:
						files.append(full_path)
						
		file_name = dir.get_next()
		
	dir.list_dir_end()
	return files
