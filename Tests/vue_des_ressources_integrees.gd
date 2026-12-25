extends Control

## ⭐⭐⭐⭐⭐ HARNAIS : UNE LISTE DE RESSOURCES, MOITIÉ LIENS ET MOITIÉ INTÉGRÉES, TELLE QUE L'ÉDITEUR DE DONNÉES LA MONTRE
## (25 déc. 2026 — demande de l'auteur : « ce ne sont pas des listes encodées, ce sont soit une ressource que l'on crée
## directement à l'intérieur de la ressource mère (comme les capacités des monstres par exemple) ou un lien direct vers
## fiche capacité/sort »).
##
## ⚠️ CE QU'ON DOIT LIRE, ligne par ligne :
##   • le NOM quand la capacité est INTÉGRÉE à la fiche (une `sub_resource` n'a pas de fichier à elle) ;
##   • le CHEMIN dans le catalogue quand la capacité est un LIEN vers une fiche ;
##   • et JAMAIS « FicheCapacite (sans fichier) », qui était ce que le formulaire annonçait pour les intégrées — cinq fois
##     de suite, sans qu'on sache lesquelles.
##
## ⚠️ LA FICHE EST UNE COPIE EN MÉMOIRE d'un monstre du catalogue (le monstre choisi mêle volontairement les deux formes :
## l'Abjurer porte vingt capacités liées et cinq intégrées). Rien n'est écrit, rien n'est enregistré.

const CHEMIN_D_UN_MONSTRE: String = "res://Resources/Monsters/d20_custom/abjurer.tres"
## LE CHAMP MONTÉ : celui des capacités d'entrée d'une entité, le plus chargé du bestiaire.
const CHAMP_A_MONTRER: String = "capacites_innées"
## De combien de pixels on remonte depuis le champ, pour que son titre reste lisible en haut de l'écran.
const MARGE_AU_DESSUS_DU_CHAMP: int = 4

var _la_ressource: FicheEntite = null
var _defilement: ScrollContainer = null
var _formulaire: FormulaireDeRessource = null


func _ready() -> void:
	var modele := load(CHEMIN_D_UN_MONSTRE) as FicheEntite
	if modele == null:
		push_error("Harnais : le monstre %s ne se charge pas" % CHEMIN_D_UN_MONSTRE)
		return
	_la_ressource = modele.duplicate(true) as FicheEntite
	_montrer()
	await get_tree().process_frame
	await get_tree().process_frame
	_compter_et_cadrer()


func _montrer() -> void:
	var colonne := VBoxContainer.new()
	colonne.set_anchors_preset(Control.PRESET_FULL_RECT)
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)

	var titre := Label.new()
	titre.text = "LES CAPACITÉS D'UN MONSTRE : les liens vers le catalogue, et celles qui vivent DANS la fiche"
	colonne.add_child(titre)

	_defilement = ScrollContainer.new()
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defilement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_child(_defilement)

	_formulaire = FormulaireDeRessource.new()
	_formulaire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement.add_child(_formulaire)
	_formulaire.poser(_la_ressource)
	# ⚠️ LES GROUPES SONT REPLIÉS À L'OUVERTURE : sans ce geste, le champ serait construit mais invisible.
	_formulaire.deplier_tout(true)


## CE QUE L'ÉCRAN A VRAIMENT MONTÉ : combien de lignes, combien d'intégrées, et le cadrage sur le champ.
func _compter_et_cadrer() -> void:
	var champ: Variant = _formulaire.controles().get(CHAMP_A_MONTRER, null)
	if not (champ is VBoxContainer):
		print("⚠️ le champ « %s » n'est pas monté en lignes" % CHAMP_A_MONTRER)
		return
	var lignes := 0
	var integrees := 0
	for ligne in (champ as VBoxContainer).get_children():
		for sous in ligne.get_children():
			if not (sous is Button) or (sous as Button).text == "✕":
				continue
			lignes += 1
			if (sous as Button).text.contains("intégrée"):
				integrees += 1
	print("CAPACITÉS — %d ligne(s) : %d intégrée(s) à la fiche, %d lien(s) vers le catalogue" % [
		lignes, integrees, lignes - integrees,
	])
	var a_cadrer := champ as Control
	var ecart := int(a_cadrer.global_position.y - _formulaire.global_position.y)
	_defilement.scroll_vertical = maxi(0, ecart - MARGE_AU_DESSUS_DU_CHAMP)
