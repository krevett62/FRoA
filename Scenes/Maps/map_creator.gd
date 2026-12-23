@tool
extends TileMapLayer

# --- CONFIGURATION ---

## Associe Vector3i(source_id, atlas_x, atlas_y) à votre caractère ASCII
## (L'ID de la source est visible à gauche de l'image dans l'onglet TileSet)
@export var tile_to_char: Dictionary = {
	Vector3i(0, 0, 0): ".  ",  # Source 0, tuile (1,0) -> Sol   (CodesDonjon.SOL)
	Vector3i(1, 0, 0): "#  ", # Source 0, tuile (0,0) -> Mur   (CodesDonjon.MUR)
	Vector3i(2, 0, 0): "P  " # Source 1, tuile (0,0) -> Porte  (CodesDonjon.PORTE)
}

## Caractère utilisé pour les cases laissées vides à l'intérieur du plan
@export var empty_char: String = "   "

## Si coché, entoure la carte avec 'const DUNGEON_MAP = [ ... ]'
@export var format_gdscript: bool = true

## Chemin de destination si vous acceptez la sauvegarde en .txt
@export_file("*.txt") var save_path: String = "res://dungeon_map.txt"

# Bouton d'action dans l'inspecteur (Godot 4.4+)
# Note : Si vous êtes sur Godot 4.3 ou antérieur, commentez la ligne ci-dessous
# et décommentez le bloc '@export var exporter' juste après.
## Bouton de l'inspecteur qui EXPORTE la carte en ASCII, dans le format et vers le fichier choisis ci-dessus.
@export_tool_button("Exporter vers ASCII", "Copy") var export_btn = _on_export_pressed
## Bouton de l'inspecteur qui EFFACE la carte (pratique pour repartir d'une planche vide).
@export_tool_button("Effacer la carte", "Clear") var clear_btn = func(): clear()

#@export var exporter_maintenant: bool = false:
	#set(value):
		#if value:
			#_on_export_pressed()


# --- LOGIQUE D'EXPORTATION ---

func _on_export_pressed() -> void:
	var rect: Rect2i = get_used_rect()
	
	if rect.size == Vector2i.ZERO:
		push_warning("La TileMapLayer est vide : rien à exporter.")
		return
		
	var lines: Array[String] = []
	
	# Parcourt la zone dessinée ligne par ligne (Y) et colonne par colonne (X)
	for y in range(rect.position.y, rect.end.y):
		var line := ""
		for x in range(rect.position.x, rect.end.x):
			var cell_pos := Vector2i(x, y)
			var source_id := get_cell_source_id(cell_pos)
			
			if source_id == -1:
				line += empty_char
			else:
				var coords := get_cell_atlas_coords(cell_pos)
				var key := Vector3i(source_id, coords.x, coords.y)
				# Utilise "?" si la tuile n'est pas répertoriée dans tile_to_char
				line += tile_to_char.get(key, "?")
				
		lines.append(line)
	
	var final_ascii := "\n".join(lines)
	
	# Formatage optionnel en tableau GDScript
	if format_gdscript:
		var gd_lines: Array[String] = []
		for l in lines:
			gd_lines.append('\t"' + l + '"')
		final_ascii = "const DUNGEON_MAP = [\n" + ",\n".join(gd_lines) + "\n]"
	
	# 1. Copie dans le presse-papiers
	DisplayServer.clipboard_set(final_ascii)
	
	# 2. Affichage dans la console de sortie
	print("--- EXPORT ASCII (Copié dans le presse-papiers) ---")
	print(final_ascii)
	print("---------------------------------------------------")
	
	# 3. Fenêtre de confirmation Oui/Non pour sauvegarder en .txt
	_ask_save_to_file(final_ascii)


func _ask_save_to_file(content: String) -> void:
	# Sécurité pour éviter d'ouvrir la boîte de dialogue si le jeu tourne
	if not Engine.is_editor_hint():
		return
		
	var dialog := ConfirmationDialog.new()
	dialog.title = "Sauvegarde ASCII"
	dialog.dialog_text = "Voulez-vous enregistrer cette carte dans :\n" + save_path + " ?"
	dialog.ok_button_text = "Oui"
	dialog.cancel_button_text = "Non"
	
	dialog.confirmed.connect(func():
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file:
			file.store_string(content)
			print("Fichier sauvegardé avec succès : ", save_path)
			# Rafraîchit le système de fichiers de Godot pour voir le .txt immédiatement
			EditorInterface.get_resource_filesystem().scan()
		else:
			push_error("Impossible d'écrire le fichier : " + save_path)
		dialog.queue_free()
	)
	
	dialog.canceled.connect(dialog.queue_free)
	
	EditorInterface.get_base_control().add_child(dialog)
	dialog.popup_centered()
	
