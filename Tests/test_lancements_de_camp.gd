extends Node

## ⭐⭐⭐ LA QUESTION « SUR QUI ? » — celle qui précède un geste de camp qui touche toute l'équipe.
##
## ⚠️⚠️ ELLE VIT DANS `LancementsDeCamp` PARCE QUE DEUX ÉCRANS LA POSENT : le camp du donjon
## (`MenuCamp`) et la fiche de personnage (`PopupFichePerso`) l'avaient écrite chacun de son côté, mot pour
## mot (nettoyage du 10 déc. 2026). Ce fichier garde les deux moitiés de la règle — la PHRASE des cibles, la
## FENÊTRE elle-même — et vérifie que les deux écrans passent bien par là.
##
## ⚠️ Aucune valeur n'est recopiée : les noms viennent des fiches que ce test monte lui-même.

var echecs: Array[String] = []
## Ce que la fenêtre appelle si l'on confirme (méthode NOMMÉE, jamais une lambda : voir les conventions).
var confirme: bool = false


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	confirme = false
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


func _perso(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


func _sur_confirmation() -> void:
	confirme = true


## La fenêtre que la règle a posée sur CE nœud (il ne peut y en avoir qu'une : elle se libère après usage).
func _la_fenetre() -> ConfirmationDialog:
	for enfant in get_children():
		if enfant is ConfirmationDialog:
			return enfant
	return null


## ⚠️ Une fenêtre ouverte par un test se ferme : celle-ci n'est pas exclusive, mais elle reste à l'écran.
func _fermer(fenetre: ConfirmationDialog) -> void:
	if is_instance_valid(fenetre):
		fenetre.hide()
		remove_child(fenetre)
		fenetre.free()


## ==============================================================================
## 1. LA PHRASE DES CIBLES
## ==============================================================================

func test_les_cibles_se_disent_en_clair() -> void:
	_debut("La phrase des cibles")
	var alys := _perso("Alys")
	var ragnar := _perso("Ragnar")

	# Rien de nommable : le geste touche « toute l'équipe ». ⚠️ Un élément qui n'est pas une fiche est
	# ignoré, exactement comme le faisaient les deux écrans.
	_egal(LancementsDeCamp.cibles_en_clair([]), "toute l'équipe", "aucune cible")
	_egal(
		LancementsDeCamp.cibles_en_clair([null]), "toute l'équipe",
		"une cible qui n'est pas un personnage ne se nomme pas"
	)

	# Une seule : elle est NOMMÉE — c'est tout l'intérêt, et le cas d'un personnage sans équipe (voir
	# cibles_pour, qui le rend alors seul).
	_egal(LancementsDeCamp.cibles_en_clair([alys]), "Alys", "une seule cible : son nom")

	# Plusieurs : l'équipe ET les noms.
	_egal(
		LancementsDeCamp.cibles_en_clair([alys, ragnar]), "toute l'équipe (Alys, Ragnar)",
		"plusieurs cibles : l'équipe et leurs noms"
	)

	_fin("La phrase des cibles")


## ==============================================================================
## 2. LA FENÊTRE, POSÉE PAR LA RÈGLE
## ==============================================================================

func test_la_fenetre_est_celle_du_moteur() -> void:
	_debut("La fenêtre de confirmation")
	var alys := _perso("Alys")
	var ragnar := _perso("Ragnar")
	var cibles: Array[FicheEntite] = [alys, ragnar]

	# ⚠️ L'hôte est CE nœud de test : il est dans l'arbre, et c'est la condition pour qu'une fenêtre
	# s'ouvre (hors de l'arbre, `popup_centered` échoue).
	LancementsDeCamp.confirmer_sur_les_cibles(
		self, "Sort de camp", "Lancer", "Bénédiction", cibles, _sur_confirmation
	)

	var fenetre := _la_fenetre()
	if fenetre == null:
		echecs.append("la règle n'a posé aucune fenêtre")
		_fin("La fenêtre de confirmation")
		return

	_egal(fenetre.title, "Sort de camp", "le titre est celui de l'appelant")
	_egal(
		fenetre.dialog_text, "Lancer Bénédiction sur toute l'équipe (Alys, Ragnar) ?",
		"la question NOMME les personnes concernées"
	)
	_egal(fenetre.ok_button_text, "Lancer", "le bouton d'accord reprend le verbe de l'appelant")
	_egal(fenetre.cancel_button_text, "Renoncer", "…et le refus dit la même chose partout")
	_verifier(not fenetre.exclusive, "la fenêtre n'emporte pas l'écran qu'elle recouvre")

	# ⭐ ET LA SUITE PART BIEN : confirmer appelle ce que l'appelant a confié (boire l'objet, lancer le sort).
	fenetre.confirmed.emit()
	_verifier(confirme, "Confirmer déclenche le geste de l'appelant")

	_fermer(fenetre)
	_fin("La fenêtre de confirmation")


## ==============================================================================
## 3. LES DEUX ÉCRANS PASSENT PAR LA RÈGLE (c'est tout l'objet du nettoyage)
## ==============================================================================

func test_les_deux_ecrans_posent_la_meme_question() -> void:
	_debut("Les deux écrans passent par la règle")
	# ⚠️ Le texte ANCIEN de chaque écran : c'est lui qui ne doit plus exister nulle part (les deux en
	# avaient un, mot pour mot). ⚠️ On ne cherche PAS « ConfirmationDialog.new() » : ces écrans en ouvrent
	# d'autres, bien à eux (le dialogue de bourse, par exemple) — seul CE dialogue-ci est devenu commun.
	var ecrans := {
		"le camp": [
			"res://Scenes/Dungeon/menu_camp.gd", "Utiliser %s sur %s ?"
		],
		"la fiche": [
			"res://Scenes/Hub/popup_fiche_perso.gd", "Lancer %s sur %s ?"
		],
	}
	for nom in ecrans:
		var morceaux: Array = ecrans[nom]
		var texte := FileAccess.get_file_as_string(morceaux[0])
		_verifier(
			texte.contains("LancementsDeCamp.confirmer_sur_les_cibles("),
			"%s demande confirmation PAR la règle" % nom
		)
		_verifier(
			not texte.contains(morceaux[1]),
			"%s ne recompose plus sa question lui-même (« %s »)" % [nom, morceaux[1]]
		)
		_verifier(
			not texte.contains("toute l'équipe (%s)"),
			"%s ne recompose plus la phrase des cibles" % nom
		)
	_fin("Les deux écrans passent par la règle")
