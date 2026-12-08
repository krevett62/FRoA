extends Node
## Le préfixe « PS4- » du classeur est le repère de travail de l'auteur (« pas encore retouché
## dans Excel »), pas un nom de monstre : l'import doit l'enlever du NOM comme du FICHIER, et ne
## jamais réécrire de `ps4_*.tres`. Sans cette garde, le préfixe revient au moindre import.


func test_aucun_monstre_ne_porte_encore_le_prefixe() -> void:
	var noms: PackedStringArray = []
	var fichiers: PackedStringArray = []
	for chemin in _fichiers("res://Resources/Monsters"):
		if chemin.get_file().to_lower().begins_with("ps4_"):
			fichiers.append(chemin)
		var fiche: FicheEntite = load(chemin)
		if fiche != null and fiche.nom.to_lower().begins_with("ps4"):
			noms.append("%s (%s)" % [fiche.nom, chemin])

	_verifier(fichiers.is_empty(), "Aucun fichier préfixé ne subsiste : %s" % ", ".join(fichiers))
	_verifier(noms.is_empty(), "Aucun monstre ne garde le préfixe dans son nom : %s" % ", ".join(noms))


func _fichiers(dossier: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	for fichier in DirAccess.get_files_at(dossier):
		if fichier.ends_with(".tres"):
			trouves.append("%s/%s" % [dossier, fichier])
	for sous_dossier in DirAccess.get_directories_at(dossier):
		trouves.append_array(_fichiers("%s/%s" % [dossier, sous_dossier]))
	return trouves


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
