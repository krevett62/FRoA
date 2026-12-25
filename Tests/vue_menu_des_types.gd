extends Control

## ⭐⭐⭐⭐⭐ HARNAIS : LE MENU DU CHAMP `types`, TEL QUE L'ÉDITEUR DE DONNÉES LE MONTRE (25 déc. 2026).
##
## Demande de l'auteur : « Oui, menu dynamique dans l'éditeur », « ici ça combine les 2 listes (types de dégâts et
## statuts) », « je suppose qu'on liste en premier types de dégats, puis statuts » — puis, devant l'insuffisance de
## l'inspecteur : « l'édition dans l'inspecteur est impossible pour certains types du coup (pas de statuts) ». ⭐ Les deux
## moitiés sont donc RECOPIÉES dans l'annotation de la fiche (le seul endroit que l'inspecteur de Godot lise), et ce
## harnais monte le formulaire d'un `EffetCapacite` — LE MÊME que l'écran F10 — pour voir ce que l'auteur voit, titre
## séparateur compris (soixante-deux cases ne tiennent pas à l'écran : il faut défiler).
##
## ⚠️ CE QU'ON DOIT LIRE, ET DANS CET ORDRE :
##   1. les mots du MOTEUR (`GameConstants.TYPES_D_EFFET`, dans l'ordre de la constante) ;
##   2. le titre « — identifiants d'états du catalogue — » ;
##   3. les identifiants de `Resources/Statuts`, dans l'ordre du catalogue.
##
## ⭐ ET UN TÉMOIN : le champ porte UN MOT DE CHAQUE MOITIÉ, plus un mot que NI l'une NI l'autre ne connaît (un état
## retiré du catalogue — le cas qui fait qu'une liste à menu ne doit jamais cacher ce qu'elle enregistre). Les trois se
## montrent COCHÉS.
##
## ⚠️ Aucune fiche du projet n'est ouverte, ni écrite : la ressource est fabriquée en mémoire.

## Le mot que le menu ne peut PAS connaître : il est FABRIQUÉ ici (c'est un état retiré du catalogue, ou d'un autre
## monde), et jamais pris dans les données du projet.
const MOT_HORS_MENU: String = "un_etat_retire_du_catalogue"

## De combien de pixels on remonte depuis le titre du catalogue : de quoi voir la FIN des mots du moteur juste avant lui.
const MARGE_AU_DESSUS_DU_TITRE: int = 30

var _la_ressource: EffetCapacite = null
var _defilement: ScrollContainer = null
var _formulaire: FormulaireDeRessource = null


func _ready() -> void:
	_la_ressource = EffetCapacite.new()
	# Un mot du moteur, un identifiant du catalogue, et le témoin hors menu : les deux moitiés à la fois.
	_la_ressource.types = [
		GameConstants.TYPES_D_EFFET[0],
		str(Statuts.get_ids()[0]),
		MOT_HORS_MENU,
	] as Array[String]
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
	titre.text = "LE CHAMP « types » : les mots du moteur, puis ceux du catalogue"
	colonne.add_child(titre)

	_defilement = ScrollContainer.new()
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defilement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_child(_defilement)

	_formulaire = FormulaireDeRessource.new()
	_formulaire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement.add_child(_formulaire)
	_formulaire.poser(_la_ressource)
	# ⚠️⚠️ LES GROUPES SONT REPLIÉS À L'OUVERTURE (c'est ainsi que l'écran F10 se présente) : sans ce geste, le champ
	# `types` serait construit mais INVISIBLE, et l'écran ne montrerait que des titres de groupes.
	_formulaire.deplier_tout(true)


## CE QUE L'ÉCRAN A VRAIMENT MONTÉ, et le cadrage sur la jointure des deux moitiés.
func _compter_et_cadrer() -> void:
	var bloc: Variant = _formulaire.controles().get("types", null)
	if not (bloc is VBoxContainer):
		print("⚠️ le champ « types » ne s'est pas monté en cases à cocher")
		return
	var cases: Array[CheckBox] = []
	var titre_du_catalogue: Label = null
	for enfant in (bloc as VBoxContainer).get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
		elif enfant is Label:
			titre_du_catalogue = enfant as Label
	var titre_lu := "⚠️ AUCUN TITRE"
	if titre_du_catalogue != null:
		titre_lu = "le titre « %s »" % titre_du_catalogue.text
	print("MENU DES TYPES — %d cases : %d mots du moteur, %s, puis les identifiants du catalogue" % [
		cases.size(), GameConstants.TYPES_D_EFFET.size(), titre_lu,
	])
	for mot in _la_ressource.types:
		for case in cases:
			if case.text == mot:
				print("  témoin « %s » : %s" % [mot, "coché" if case.button_pressed else "⚠️ PAS COCHÉ"])
	if titre_du_catalogue != null:
		# ⚠️ LE DÉCALAGE SE MESURE SUR L'ÉCRAN (`global_position`), jamais sur `position` : le titre est posé dans le
		# conteneur de SON groupe, alors que le défilement compte depuis le formulaire entier.
		var ecart := int(titre_du_catalogue.global_position.y - _formulaire.global_position.y)
		_defilement.scroll_vertical = maxi(0, ecart - MARGE_AU_DESSUS_DU_TITRE)
