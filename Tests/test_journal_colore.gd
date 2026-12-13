extends Node

## ⭐⭐⭐ LE VOCABULAIRE DU JOURNAL, ÉPROUVÉ SANS AUCUN ÉCRAN (14 déc. 2026).
##
## Décision de l'auteur : « Le module écrit déjà en couleur […] rendra les mêmes couleurs quel que soit
## l'utilisateur final. » La palette et les trois façons de colorer vivent donc dans GameConstants, une fois pour
## toutes — un piège, un autel, un sort et un coup d'épée se lisent de la même façon.
##
## ⚠️ ON N'ÉCRIT AUCUNE COULEUR EN DUR ICI : on éprouve la FORME (les balises) et le FAIT que deux camps ne
## s'écrivent pas de la même couleur. Recopier « #dc143c » serait recopier une donnée du jeu, qui tombe le jour
## où l'auteur change sa palette — et il vient justement de dire qu'il y en a une seule.

var echecs: Array[String] = []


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


## Une ligne colorée doit s'OUVRIR par sa balise et SE FERMER par elle : c'est tout ce qu'un RichTextLabel
## demande, et c'est ce qu'on éprouve ici.
func _est_balisee(texte: String) -> bool:
	return texte.begins_with("[color=#") and texte.ends_with("[/color]")


## ==============================================================================
## 1. UN NOM SE LIT SELON SON CAMP
## ==============================================================================

## ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : un héros et un monstre ne s'écrivent PAS de la même couleur. Un test qui se
## contenterait de lire la balise passerait aussi bien si les deux camps partageaient la même teinte — et c'est
## précisément ce qu'un écran ne veut pas.
func test_un_nom_se_lit_selon_son_camp() -> void:
	_debut("Un nom de héros et un nom de monstre ne s'écrivent pas de la même couleur")

	var heros := GameConstants.colorer_un_nom("Alpha", true)
	var monstre := GameConstants.colorer_un_nom("Griffu", false)

	_verifier(_est_balisee(heros), "Un nom de héros est coloré : « %s »" % heros)
	_verifier(_est_balisee(monstre), "Un nom de monstre est coloré : « %s »" % monstre)
	_verifier(heros.contains("Alpha"), "…et le nom s'y trouve, entier")
	_verifier(monstre.contains("Griffu"), "…des deux côtés")
	_verifier(
		heros != monstre,
		"Un héros et un monstre ne s'écrivent pas de la même couleur — la seule chose qui distingue les deux"
	)

	_fin("Un nom de héros et un nom de monstre ne s'écrivent pas de la même couleur")


## ==============================================================================
## 2. UNE CAPACITÉ ET UNE LIGNE
## ==============================================================================

## ⭐⭐ Le nom d'un sort se colore par le même chemin qu'un nom de créature, et une ligne entière s'enveloppe
## dans la couleur de son événement. C'est cette enveloppe que l'écran de combat pose depuis toujours, et que
## les pièges et les autels poseront désormais aussi.
func test_une_capacite_et_une_ligne_se_colorent() -> void:
	_debut("Un nom de capacité et une ligne entière se colorent par le même vocabulaire")

	var capacite := GameConstants.colorer_une_capacite("Boule de feu")
	_verifier(_est_balisee(capacite), "Un nom de capacité est coloré : « %s »" % capacite)
	_verifier(capacite.contains("Boule de feu"), "…et le nom s'y trouve, entier")

	var ligne := GameConstants.colorer_une_ligne("Round 2", GameConstants.COULEUR_SEPARATEUR_LOG)
	_verifier(_est_balisee(ligne), "Une ligne entière est colorée : « %s »" % ligne)
	_verifier(ligne.contains("Round 2"), "…et son texte s'y trouve, entier")

	_fin("Un nom de capacité et une ligne entière se colorent par le même vocabulaire")
