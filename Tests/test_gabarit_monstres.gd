extends Node

## LE GABARIT DES MONSTRES (leur taille au sens de D&D).
##
## Deux sources, deux chemins, un seul champ — `FicheEntite.gabarit` :
##   - les monstres du CLASSEUR (d100) n'ont AUCUNE taille écrite : leur colonne « SpriteSize » vaut
##     0 pour les 156. Elle se déduit de l'image, parce que dans le dossier PSIV les sprites sont
##     découpés au plus juste autour de la créature — la taille du fichier EST celle de la créature ;
##   - les monstres du COMPENDIUM 5e portent un `<size>` que l'outil traduit sans arithmétique.
##
## ⚠️ La table de dérivation est un barème ARTISTIQUE, donné par l'auteur et vérifié sur les 142
## sprites PSIV : 54 px = un humain (le ZiosGuard), 80 px = « Large », plus de 100 px =
## « Gargantuesque ». La catégorie se lit sur la PLUS GRANDE des deux dimensions — un monstre large
## compte autant qu'un monstre haut. Ce test ne juge donc pas l'équilibrage : il vérifie que la
## donnée importée et la table disent la même chose.

const DOSSIER_CLASSEUR := "res://Resources/Monsters/d100_ps4"
## ⚠️ DEUX DOSSIERS, ET IL FAUT LES DEUX : l'import 5e écrit dans `d20_custom`, et l'auteur DÉPLACE
## vers `d20_edited` toute fiche qu'il retouche (câbler un sprite, c'est la retoucher). Le compte par
## gabarit ci-dessous n'est juste que sur l'ensemble des deux.
const DOSSIERS_5E: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]
const CHEMIN_XML := "res://Docs/XML/DD5_Monster.xml"

## Les six mots du compendium et le gabarit qu'ils doivent donner. Le NOMBRE attendu de chacun n'est
## pas écrit ici : il est compté dans le compendium lui-même, qui fait foi.
const MOTS_5E: Dictionary = {
	"Tiny": GameConstants.Gabarit.TRES_PETITE,
	"Small": GameConstants.Gabarit.PETITE,
	"Medium": GameConstants.Gabarit.MOYENNE,
	"Large": GameConstants.Gabarit.GRANDE,
	"Huge": GameConstants.Gabarit.ENORME,
	"Gargantuan": GameConstants.Gabarit.GIGANTESQUE
}

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ==============================================================================
## LE BARÈME : LES NOMS ET LES BORNES
## ==============================================================================

func test_les_noms_des_gabarits() -> void:
	_debut("Les six gabarits portent un nom")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.TRES_PETITE), "Très petite", "Très petite")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.PETITE), "Petite", "Petite")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.MOYENNE), "Moyenne", "Moyenne")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.GRANDE), "Grande", "Grande")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.ENORME), "Énorme", "Énorme")
	_egal(GameConstants.get_nom_gabarit(GameConstants.Gabarit.GIGANTESQUE), "Gigantesque", "Gigantesque")
	_fin("Les six gabarits portent un nom")


func test_les_bornes_du_bareme() -> void:
	_debut("Les bornes du barème de l'auteur")
	# Les repères que l'auteur a nommés lui-même : le gabarit humain est à 54 px, pas à 80.
	_egal(GameConstants.get_gabarit_pour_dimension(54), GameConstants.Gabarit.MOYENNE,
		"Le ZiosGuard (54 px) est un humain, et la Dark Witch est du même gabarit")
	_egal(GameConstants.get_gabarit_pour_dimension(62), GameConstants.Gabarit.MOYENNE,
		"Browen486 (62 px) est « légèrement plus grand », il reste du gabarit humain")
	_egal(GameConstants.get_gabarit_pour_dimension(80), GameConstants.Gabarit.GRANDE,
		"80 px est la taille « Large » de D&D — en hauteur comme en largeur")
	# Les bornes exactes des cinq bandes, de part et d'autre.
	_egal(GameConstants.get_gabarit_pour_dimension(22), GameConstants.Gabarit.PETITE,
		"22 px : la plus petite bestiole du dossier")
	_egal(GameConstants.get_gabarit_pour_dimension(50), GameConstants.Gabarit.PETITE, "50 px : Petite")
	_egal(GameConstants.get_gabarit_pour_dimension(51), GameConstants.Gabarit.MOYENNE, "51 px : Moyenne")
	_egal(GameConstants.get_gabarit_pour_dimension(70), GameConstants.Gabarit.MOYENNE, "70 px : Moyenne")
	_egal(GameConstants.get_gabarit_pour_dimension(71), GameConstants.Gabarit.GRANDE, "71 px : Grande")
	_egal(GameConstants.get_gabarit_pour_dimension(81), GameConstants.Gabarit.ENORME, "81 px : Énorme")
	_egal(GameConstants.get_gabarit_pour_dimension(100), GameConstants.Gabarit.ENORME, "100 px : Énorme")
	_egal(GameConstants.get_gabarit_pour_dimension(101), GameConstants.Gabarit.GIGANTESQUE,
		"101 px : Gargantuesque")
	_egal(GameConstants.get_gabarit_pour_dimension(320), GameConstants.Gabarit.GIGANTESQUE,
		"320 px : un boss du dossier")
	_fin("Les bornes du barème de l'auteur")


func test_le_defaut_d_une_fiche_neuve() -> void:
	_debut("Une fiche neuve est de gabarit humain")
	var fiche := FicheEntite.new()
	_egal(fiche.gabarit, GameConstants.Gabarit.MOYENNE,
		"Le défaut est MOYENNE : les fiches écrites avant ce champ ne changent pas de gabarit")
	_fin("Une fiche neuve est de gabarit humain")


## ==============================================================================
## LA DONNÉE : LES DEUX CATALOGUES
## ==============================================================================

## La plus grande dimension de l'image d'une fiche, ou 0 quand elle n'en porte pas.
##
## ⚠️ On lit le FICHIER, pas la texture importée : le gabarit se déduit de l'image elle-même, alors
## que l'import de Godot peut avoir un temps de retard sur une modification — le fichier est déjà à la
## bonne taille sur le disque que la texture en mémoire ne l'est pas encore, et le test échouerait
## pour une raison qui n'a rien à voir avec la donnée.
func _grande_dimension(fiche: FicheEntite) -> int:
	if fiche.sprite == null:
		return 0
	var chemin := fiche.sprite.resource_path
	if not chemin.is_empty():
		var image := Image.load_from_file(ProjectSettings.globalize_path(chemin))
		if image != null:
			return maxi(image.get_width(), image.get_height())
	return maxi(fiche.sprite.get_width(), fiche.sprite.get_height())


func _fichiers(dossier: String) -> PackedStringArray:
	var liste := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dossier):
		return liste
	for nom_fichier in DirAccess.get_files_at(dossier):
		if nom_fichier.ends_with(".tres"):
			liste.append("%s/%s" % [dossier, nom_fichier])
	return liste


func test_les_monstres_du_classeur() -> void:
	_debut("Les monstres du classeur tiennent leur gabarit de leur sprite")
	var fichiers := _fichiers(DOSSIER_CLASSEUR)
	_verifier(fichiers.size() > 0, "Le catalogue du classeur est vide : %s" % DOSSIER_CLASSEUR)
	var par_gabarit := {}
	var sans_image := 0
	for chemin in fichiers:
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			echecs.append("%s ne se charge pas" % chemin.get_file())
			continue
		var dimension := int(float(_grande_dimension(monstre)) / float(GameConstants.FACTEUR_MODERNISATION))
		if dimension == 0:
			# Une poignée de monstres du classeur n'ont AUCUNE image (le classeur nomme des .jpg
			# que le dossier ne contient pas) : sans image il n'y a pas de taille à déduire, et le
			# défaut du champ tient. On les compte à part plutôt que de les juger.
			sans_image += 1
			continue
		var attendu := GameConstants.get_gabarit_pour_dimension(dimension)
		if monstre.gabarit != attendu:
			echecs.append(
				"%s : gabarit %s, mais son sprite ramené à l'échelle PSIV vaut %d px, ce qui donne %s (relance l'import du classeur)"
					% [monstre.nom, GameConstants.get_nom_gabarit(monstre.gabarit), dimension,
						GameConstants.get_nom_gabarit(attendu)]
			)
		par_gabarit[monstre.gabarit] = int(par_gabarit.get(monstre.gabarit, 0)) + 1
	print("  %d monstre(s) du classeur, %d sans image (gabarit par défaut), par gabarit :" % [
		fichiers.size(), sans_image
	])
	for gabarit in par_gabarit:
		var nom := GameConstants.get_nom_gabarit(gabarit as GameConstants.Gabarit)
		print("    %-14s %d" % [nom, int(par_gabarit[gabarit])])
	_fin("Les monstres du classeur tiennent leur gabarit de leur sprite")


func test_les_monstres_de_5e() -> void:
	_debut("Les monstres de 5e suivent la taille écrite dans le compendium")
	var texte := FileAccess.get_file_as_string(CHEMIN_XML)
	_verifier(not texte.is_empty(), "Le compendium 5e est illisible : %s" % CHEMIN_XML)
	var fichiers := PackedStringArray()
	for dossier in DOSSIERS_5E:
		fichiers.append_array(_fichiers(dossier))
	_verifier(fichiers.size() > 0, "Les dossiers des monstres de 5e sont vides : %s" % str(DOSSIERS_5E))
	# Chaque fiche n'est lue qu'UNE fois : on compte par gabarit, on compare ensuite au compendium.
	var par_gabarit := {}
	for chemin in fichiers:
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			echecs.append("%s ne se charge pas" % chemin.get_file())
			continue
		par_gabarit[monstre.gabarit] = int(par_gabarit.get(monstre.gabarit, 0)) + 1
	for mot in MOTS_5E:
		var gabarit := MOTS_5E[mot] as GameConstants.Gabarit
		var attendus := texte.count("<size>%s</size>" % mot)
		var trouve := int(par_gabarit.get(gabarit, 0))
		if trouve != attendus:
			echecs.append(
				"« %s » (%s) : %d fiche(s) importée(s) pour %d monstre(s) dans le compendium (relance l'import 5e)"
					% [mot, GameConstants.get_nom_gabarit(gabarit), trouve, attendus]
			)
	print("  %d monstre(s) de 5e lu(s), %d taille(s) comparée(s) au compendium" % [
		fichiers.size(), MOTS_5E.size()
	])
	_fin("Les monstres de 5e suivent la taille écrite dans le compendium")
