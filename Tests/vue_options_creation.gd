extends Control

## LE BAS DE L'ÉCRAN D'OPTIONS — les deux réglages de création (la méthode et la puissance), qu'il faut
## faire DÉFILER pour voir : c'est un harnais de vérification à l'œil.
##
## Il monte le VRAI écran et le fait descendre jusqu'en bas, puis dit ce que les deux choix affichent et
## s'ils sont grisés — ce que la capture ne dit pas toujours d'un coup d'œil.
##
## ⚠️ IL REDIRIGE LE FICHIER D'OPTIONS (11 déc. 2026) : les réglages de création vivent chez le joueur, et
## regarder un écran ne doit ni lire les siens ni les écrire.

const CHEMIN_OPTIONS_DU_HARNAIS: String = "user://sauvegardes_test/options_harnais.cfg"


func _ready() -> void:
	Options.chemin = CHEMIN_OPTIONS_DU_HARNAIS
	var ecran := (load("res://Scenes/Menu/options_screen.tscn") as PackedScene).instantiate()
	add_child(ecran)

	# ⚠️ ON ATTEND UNE IMAGE : les conteneurs répartissent leurs enfants à la fin de la première, et un
	# défilement demandé avant ne mènerait nulle part.
	await get_tree().process_frame
	var defilement: ScrollContainer = ecran.find_child("Defilement", true, false)
	if defilement != null:
		defilement.scroll_vertical = 100000

	var methode: OptionButton = ecran.find_child("ChoixMethodeCreation", true, false)
	var puissance: OptionButton = ecran.find_child("ChoixPuissance", true, false)
	print("Méthode : « %s » (%s) — %d entrée(s)" % [
		_texte_du_choix(methode),
		"grisée" if methode != null and methode.disabled else "active",
		methode.item_count if methode != null else 0,
	])
	print("Puissance : « %s » (%s) — %d entrée(s)" % [
		_texte_du_choix(puissance),
		"grisée" if puissance != null and puissance.disabled else "active",
		puissance.item_count if puissance != null else 0,
	])
	var detail: Label = ecran.find_child("LabelDetailPuissance", true, false)
	if detail != null:
		print("Détail de la puissance : ", detail.text.replace("\n", " "))


## ⚠️ UNE LISTE PEUT N'AVOIR RIEN DE SÉLECTIONNÉ (`selected = -1`) : c'est le cas quand le jeu décide de la
## création, et l'écran le fait exprès. Lire le texte de la sélection demande donc un garde — sans lui, le
## harnais lui-même jette une erreur et salit le journal de la vérification.
func _texte_du_choix(choix: OptionButton) -> String:
	if choix == null:
		return "absente"
	if choix.selected < 0:
		return "aucune (le jeu décide)"
	return choix.get_item_text(choix.selected)
