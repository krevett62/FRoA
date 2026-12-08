extends Node

## LES TYPES DE DÉGÂTS DES DEUX SYSTÈMES.
##
## Le moteur porte un énuméré commun (GameConstants.TypeDegats) que les deux jeux PARTAGENT :
## un type qui veut dire la même chose des deux côtés (Feu, Poison, Sacré…) n'existe qu'une
## fois, avec le même index. Ce qui change d'un jeu à l'autre, c'est la LISTE qu'il utilise
## (TYPES_DEGATS_SYSTEME_D20 / TYPES_DEGATS_SYSTEME_D100) — le d20 en a 15 depuis l'import de
## D&D 5e (le psychique et le sonique s'y sont ajoutés), le d100 les 24 du classeur d'origine.
##
## ⚠️ Ce fichier vérifie aussi l'INDEX des types historiques : ils sont sauvegardés tels quels
## dans les résistances des fiches et les éléments des capacités, donc ils ne doivent JAMAIS
## bouger.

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
## 1. LES DEUX LISTES
## ==============================================================================

func test_les_deux_listes() -> void:
	_debut("Chaque système a sa liste de types, et le vocabulaire est partagé")

	var d20 := GameConstants.get_types_du_systeme(GameConstants.SystemeRegles.D20)
	var d100 := GameConstants.get_types_du_systeme(GameConstants.SystemeRegles.D100)

	_egal(d20.size(), 15, "Le d20 en a 15 : ses treize, plus le psychique et le sonique")
	_egal(d100.size(), 24, "Le d100 a les 24 types de la feuille d'origine")
	_verifier(d20 != d100, "Les deux listes ne sont pas la même")

	# Les deux types venus avec l'import de D&D 5e : « thunder » (le sonique, qui manquait au
	# moteur) et « psychic » (le psychique, qui existait pour le d100 mais pas dans la liste d20).
	_verifier(d20.has(GameConstants.TypeDegats.SONIQUE), "Le d20 connaît le sonique")
	_verifier(d20.has(GameConstants.TypeDegats.PSYCHIQUE), "Le d20 connaît le psychique")
	_egal(
		GameConstants.get_nom_type_degats(GameConstants.TypeDegats.SONIQUE), "Sonique",
		"…et le sonique a un nom affichable"
	)

	# L'ordre du d100 est celui de la feuille : Physical, Slashing, Piercing, Blunt, Energy…
	_egal(d100[0], GameConstants.TypeDegats.PHYSIQUE, "Le d100 commence par « Physical »")
	_egal(d100[4], GameConstants.TypeDegats.ENERGIE, "…puis « Energy »")
	_egal(d100[17], GameConstants.TypeDegats.PSYCHIQUE, "« Psychic » au 18e rang")
	_egal(d100[23], GameConstants.TypeDegats.NECROTIQUE, "…et « Dark » en dernier")

	# Le vocabulaire COMMUN : partagé, donc présent des deux côtés avec le même identifiant
	for commun in [
		GameConstants.TypeDegats.TRANCHANT, GameConstants.TypeDegats.FEU,
		GameConstants.TypeDegats.FROID, GameConstants.TypeDegats.ACIDE,
		GameConstants.TypeDegats.ELECTRICITE, GameConstants.TypeDegats.POISON,
		GameConstants.TypeDegats.SOIN, GameConstants.TypeDegats.MAGIQUE,
		GameConstants.TypeDegats.SACRE
	]:
		_verifier(d20.has(commun) and d100.has(commun), "Le type %d est partagé" % commun)

	# Chaque type a un nom affiché, et aucun n'est vide
	for type in d100:
		var nom := GameConstants.get_nom_type_degats(type)
		_verifier(not nom.is_empty() and nom != "Inconnu", "Le type %d a un nom (%s)" % [type, nom])

	# Les trois NATURES n'existent que côté d100 : le d20 ne les connaît pas
	for nature in [
		GameConstants.TypeDegats.BIO, GameConstants.TypeDegats.MECHANIQUE,
		GameConstants.TypeDegats.MORT_VIVANT
	]:
		_verifier(d100.has(nature), "Le d100 a la nature %d" % nature)
		_verifier(not d20.has(nature), "…et le d20 ne l'a pas")

	_fin("Chaque système a sa liste de types, et le vocabulaire est partagé")


## ==============================================================================
## 2. LES INDEX HISTORIQUES NE BOUGENT PAS
## ==============================================================================

func test_les_index_historiques() -> void:
	_debut("Les types existants gardent leur index (sauvegardes)")

	# Les 13 du d20 dans l'ordre où ils ont toujours été
	_egal(GameConstants.TypeDegats.TRANCHANT, 0, "Tranchant reste 0")
	_egal(GameConstants.TypeDegats.PERFORANT, 1, "Perforant reste 1")
	_egal(GameConstants.TypeDegats.CONTONDANT, 2, "Contondant reste 2")
	_egal(GameConstants.TypeDegats.FEU, 3, "Feu reste 3")
	_egal(GameConstants.TypeDegats.FROID, 4, "Froid reste 4")
	_egal(GameConstants.TypeDegats.ACIDE, 5, "Acide reste 5")
	_egal(GameConstants.TypeDegats.ELECTRICITE, 6, "Électricité reste 6")
	_egal(GameConstants.TypeDegats.FORCE, 7, "Force reste 7")
	_egal(GameConstants.TypeDegats.MAGIQUE, 8, "Magique reste 8")
	_egal(GameConstants.TypeDegats.SACRE, 9, "Sacré reste 9")
	_egal(GameConstants.TypeDegats.NECROTIQUE, 10, "Nécrotique reste 10")
	_egal(GameConstants.TypeDegats.SOIN, 11, "Soin reste 11")
	_egal(GameConstants.TypeDegats.POISON, 12, "Poison reste 12")

	# Les nouveaux viennent APRÈS, dans l'ordre où on les a ajoutés
	_egal(GameConstants.TypeDegats.PHYSIQUE, 13, "Physique suit, en 13")
	_verifier(GameConstants.TypeDegats.ARME > GameConstants.TypeDegats.PHYSIQUE, "…et Arme est plus loin")
	# Le sonique ferme l'énuméré : ajouté pour le « thunder » de D&D 5e, il n'a déplacé personne.
	_egal(GameConstants.TypeDegats.PSYCHIQUE, 20, "Le psychique n'a pas bougé de sa place")
	_egal(GameConstants.TypeDegats.SONIQUE, 27, "Le sonique ferme la liste, en 27")

	_fin("Les types existants gardent leur index (sauvegardes)")


## ==============================================================================
## 3. UNE FICHE PORTE LES TYPES DU d100
## ==============================================================================

## ⚠️ Le moteur stocke les résistances en POURCENTAGE (entier), pas en multiplicateur :
##    0 = normal, +50 = résiste (0,5), -50 = vulnérable (1,5), 100 = intouchable (0).
## C'est ReglesD100._facteur() qui repasse en multiplicateur : 1 - resistance / 100.
func test_une_fiche_multiplie() -> void:
	_debut("Une fiche du d100 multiplie les résistances (0 = normal, 100 = intouchable)")

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	# Une créature vivante : insensible aux attaques « Mech » et « Undead » (intouchable),
	# vulnérable au feu (1,5), et résistante au poison (0,5)
	perso.resistances = {
		GameConstants.TypeDegats.MECHANIQUE: 100,
		GameConstants.TypeDegats.MORT_VIVANT: 100,
		GameConstants.TypeDegats.FEU: -50,
		GameConstants.TypeDegats.POISON: 50
	}
	perso.resistances[GameConstants.TypeDegats.BIO] = 100

	# Les deux extrêmes, puis les deux multiplicateurs : la conversion est celle des règles
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.MECHANIQUE), 100, "Mech : intouchable")
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.BIO), 100, "Bio : intouchable")
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.FEU), -50, "Le feu est une faiblesse")
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.POISON), 50, "Le poison est une résistance")
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.GRAVITE), 0, "Un type absent ne résiste pas")

	# Le multiplicateur que les règles en tirent : 100 % ⇒ 0, -50 % ⇒ 1,5, 50 % ⇒ 0,5
	var feu: float = 1.0 - float(perso.get_resistance_totale(GameConstants.TypeDegats.FEU)) / 100.0
	var poison: float = 1.0 - float(perso.get_resistance_totale(GameConstants.TypeDegats.POISON)) / 100.0
	var mech: float = 1.0 - float(perso.get_resistance_totale(GameConstants.TypeDegats.MECHANIQUE)) / 100.0
	_egal(feu, 1.5, "Le feu fait 1,5 fois plus mal")
	_egal(poison, 0.5, "Le poison fait moitié mal")
	_egal(mech, 0.0, "Une attaque Mech ne fait rien")

	_fin("Une fiche du d100 multiplie les résistances (0 = normal, 100 = intouchable)")


## ==============================================================================
## LA CHASSE AUX CLÉS MAL ÉCRITES (toute la donnée du projet)
## ==============================================================================

## Les dictionnaires de résistance se lisent par la CLÉ du type (l'index de GameConstants.TypeDegats :
## 3 FEU, 12 POISON…). Écrire le NOM du type y crée une clé TEXTE que le moteur ne trouvera jamais :
## la résistance ne compte pas, et l'onglet Status plantait avant de savoir le dire. L'inspecteur ne
## peut pas l'interdire (le champ est un dictionnaire libre), c'est donc ici qu'on le refuse — c'est
## du texte, la relecture de tous les .tres du projet est instantanée.
const CHAMPS_A_CLES_DE_TYPE: Array[String] = ["resistances", "reduction", "bonus_resistances"]

func test_les_cles_de_type_sont_des_index() -> void:
	_debut("Aucune donnée n'écrit le NOM d'un type de dégâts comme clé de dictionnaire")

	var fautifs := PackedStringArray()
	_parcourir_les_tres("res://Resources", fautifs)
	_egal(
		fautifs.size(), 0,
		"Toutes les clés de type sont des index%s" % (
			"" if fautifs.is_empty() else " — fautives : %s" % ", ".join(fautifs)
		)
	)

	_fin("Aucune donnée n'écrit le NOM d'un type de dégâts comme clé de dictionnaire")


func _parcourir_les_tres(dossier: String, fautifs: PackedStringArray) -> void:
	var dir := DirAccess.open(dossier)
	if dir == null:
		return
	for fichier in dir.get_files():
		if not fichier.ends_with(".tres"):
			continue
		var chemin := "%s/%s" % [dossier, fichier]
		var texte := FileAccess.get_file_as_string(chemin)
		for champ in CHAMPS_A_CLES_DE_TYPE:
			var cle := _cle_texte_du_champ(texte, champ)
			if not cle.is_empty():
				fautifs.append("%s (%s → « %s »)" % [chemin, champ, cle])
	for sous_dossier in dir.get_directories():
		_parcourir_les_tres("%s/%s" % [dossier, sous_dossier], fautifs)


## La première clé entre GUILLEMETS d'un bloc `champ = { … }`, ou "" si le bloc n'en a aucune
## (le bloc s'arrête à l'accolade fermante en début de ligne, comme l'écrit Godot).
func _cle_texte_du_champ(texte: String, champ: String) -> String:
	var debut := texte.find("\n%s = {" % champ)
	if debut < 0:
		return ""
	var fin := texte.find("\n}", debut)
	var bloc := texte.substr(debut, (fin - debut) if fin > debut else texte.length() - debut)
	for ligne in bloc.split("\n"):
		var net := ligne.strip_edges()
		if net.begins_with("\"") and net.contains("\":"):
			return net.get_slice("\"", 1)
	return ""
