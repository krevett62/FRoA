extends Button

## Vignette d'un personnage, utilisée aussi bien dans le bandeau du donjon que dans les
## portraits du combat : elle montre l'essentiel (nom, PV, MP) et, depuis peu, les ÉTATS
## en cours (Poison, Bénédiction...) sous forme de pastilles vertes ou rouges.

@onready var label_nom: Label = find_child("LabelNom", true, false)
@onready var label_pos: Label = find_child("LabelPos", true, false)
@onready var portrait: TextureRect = find_child("Portrait", true, false)
@onready var bar_pv: TextureProgressBar = find_child("BarPV", true, false)
@onready var bar_mp: TextureProgressBar = find_child("BarMP", true, false)
@onready var valeur_pv: Label = find_child("ValeurPV", true, false)
@onready var valeur_mp: Label = find_child("ValeurMP", true, false)
@onready var hbox_effets: HBoxContainer = find_child("HBoxEffets", true, false)

const COULEUR_POSITIF := Color(0.45, 0.9, 0.5)
const COULEUR_NEGATIF := Color(1.0, 0.45, 0.4)
const COULEUR_AUTRE := Color(0.78, 0.78, 0.85)
## Au-delà, on compte les états au lieu de les énumérer : une vignette fait 200 px.
const NB_EFFETS_MAX := 4

func actualiser(fiche: FicheEntite, rang: int) -> void:
	if label_nom != null: label_nom.text = fiche.nom
	if label_pos != null: label_pos.text = "#%d" % rang
	if portrait != null:
		portrait.texture = fiche.icon if fiche.icon != null else fiche.sprite
	if bar_pv != null:
		bar_pv.max_value = fiche.get_pv_max_totale()
		bar_pv.value = fiche.pv_actuels
	if bar_mp != null:
		bar_mp.max_value = max(1, fiche.get_mp_max_totale())
		bar_mp.value = fiche.mp_actuels
		bar_mp.modulate.a = 1.0 if fiche.get_mp_max_totale() > 0 else 0.0
		#bar_mp.visible = (fiche.get_mp_max_totale() > 0)
	if valeur_pv != null:
		# ⭐ LES PV EMPRUNTÉS SE VOIENT : « 27/20 (+15 temp.) ». Sans ce mot, une réserve au-dessus du
		# maximum passerait pour un bug — et l'échéance qui la reprend, pour un vol.
		var emprunt := fiche.get_pv_temporaires()
		valeur_pv.text = "%d/%d%s" % [
			fiche.pv_actuels, fiche.get_pv_max_totale(),
			"" if emprunt <= 0 else " (+%d temp.)" % emprunt,
		]
	if valeur_mp != null:
		valeur_mp.text = str(fiche.mp_actuels) + "/" + str(fiche.get_mp_max_totale())
		valeur_mp.modulate.a = 1.0 if fiche.get_mp_max_totale() > 0 else 0.0
		#valeur_mp.visible = (fiche.get_mp_max_totale() > 0)
	_rafraichir_effets(fiche)
	rappeler_la_teinte(fiche)


## ⭐⭐⭐ LA TEINTE QUE LA VIGNETTE PORTE D'ELLE-MÊME : grise dès que son personnage est tombé, blanche
## sinon. C'est LE seul endroit qui la décide, et c'est pourquoi tout ce qui touche à la surbrillance
## doit passer par elle plutôt que d'écrire « blanc » à la main : la surbrillance et le deuil se
## disputaient la même propriété (`modulate`), et remettre les cibles à zéro RALLLUMAIT un mort avec
## les autres — à chaque nouveau héros, et donc à chaque fin de round (demande de l'auteur : « le
## portrait de Thief1 même mort est redevenu en surbrillance comme les autres portraits »).
## ⚠️ `modulate` et `self_modulate` sont deux choses : le deuil passe par `modulate`, l'éclat du héros
## actif par `self_modulate` (voir combat.gd) — ils ne se marchent donc plus sur les pieds.
func rappeler_la_teinte(fiche: FicheEntite) -> void:
	modulate = Color(0.4, 0.4, 0.4) if fiche != null and not fiche.est_vivant() else Color.WHITE


## ==============================================================================
## ÉTATS EN COURS (pastilles)
## ==============================================================================

## Une pastille par état en cours : verte si elle aide, rouge si elle nuit, la couleur
## venant de l'effet lui-même (la Rage donne de la Force ET retire de la défense).
## Le détail complet est dans l'info-bulle de la vignette et sur la fiche.
func _rafraichir_effets(fiche: FicheEntite) -> void:
	if hbox_effets == null:
		return
	for enfant in hbox_effets.get_children():
		hbox_effets.remove_child(enfant)
		enfant.queue_free()

	if fiche == null:
		return

	var effets := fiche.get_effets_actifs()
	for i in range(effets.size()):
		if i == NB_EFFETS_MAX:
			var reste := effets.size() - NB_EFFETS_MAX
			hbox_effets.add_child(_creer_pastille("+%d" % reste, COULEUR_AUTRE,
				"%d autre(s) état(s) — voir la fiche" % reste))
			break
		var entree: Dictionary = effets[i]
		# ⭐⭐⭐ UN ÉTAT SANS EFFET (la cachette) N'EST NI UN BONUS NI UN MALUS : il prend la couleur
		# NEUTRE, celle qui sert déjà aux pastilles hors des deux familles — voir
		# FicheEntite.get_effets_actifs, qui pose la clé « neutre ».
		var couleur := COULEUR_AUTRE
		if not bool(entree.get("neutre", false)):
			couleur = COULEUR_POSITIF if bool(entree.get("positif", false)) else COULEUR_NEGATIF
		# ⭐⭐⭐ LE SIGLE DIT COMBIEN DE FOIS L'ÉTAT S'EST CUMULÉ (demande de l'auteur, 16 déc. 2026 :
		# « quand il est cumulatif, ce serait bien de savoir combien d'instances on a cumulées »). La
		# pastille est trop petite pour un mot, mais « DRN×3 » y tient — et l'info-bulle dit déjà tout :
		# elle lit `entree.texte`, qui porte le « ×3 » ET le niveau d'effet.
		var sigle := str(entree.get("sigle", "?"))
		var instances := int(entree.get("instances", 1))
		if instances > 1:
			sigle += "×%d" % instances
		hbox_effets.add_child(_creer_pastille(sigle, couleur, _infobulle_effet(entree)))

	# L'info-bulle de la vignette dit tout : les pastilles sont trop petites pour ça, et
	# elles ne captent pas la souris (le clic doit ouvrir la fiche).
	tooltip_text = _infobulle_effets(fiche, effets)


## Le mot de la CHUTE : le nom de l'état que la fiche porte VRAIMENT et que le catalogue réserve aux morts
## (voir Statuts.get_reserves_aux_morts — la Mort, les Cendres, et ce que l'auteur y ajoutera). « Mort » à
## défaut : des PV à zéro, c'est cela, et le taire serait pire que le dire.
func _etat_de_chute(fiche: FicheEntite) -> String:
	for statut in Statuts.get_reserves_aux_morts():
		if statut != null and fiche.a_le_statut(statut.id):
			return statut.nom
	return "Mort"


func _infobulle_effet(entree: Dictionary) -> String:
	var texte := str(entree.get("texte", ""))
	var description := str(entree.get("description", ""))
	var polarite := "favorable" if bool(entree.get("positif", false)) else "subi"
	var phrase := "%s — %s" % [texte, polarite]
	if not description.is_empty():
		phrase += "\n" + description
	return phrase


func _infobulle_effets(fiche: FicheEntite, effets: Array[Dictionary]) -> String:
	# ⭐⭐⭐ UN PERSONNAGE TOMBÉ NE DIT PAS « aucun état en cours » (demande de l'auteur) : son état, c'est
	# sa chute, et c'est la première chose à lire au survol de son portrait. ⚠️ Le mot vient du CATALOGUE
	# (`Statuts.get_reserves_aux_morts`) et de ce que la fiche PORTE VRAIMENT : « Mort », « Cendres », ou
	# ce que l'auteur y ajoutera un jour — jamais un mot écrit ici. Un mort qui ne porte encore aucun état
	# du catalogue est simplement dit « Mort » : les PV à zéro, c'est cela.
	if not fiche.est_vivant():
		return "%s : %s" % [fiche.nom, _etat_de_chute(fiche)]
	if effets.is_empty():
		return "%s : aucun état en cours" % fiche.nom
	var lignes := PackedStringArray()
	lignes.append("%s — états en cours :" % fiche.nom)
	for entree in effets:
		lignes.append("• " + _infobulle_effet(entree))
	return "\n".join(lignes)


## Pastille : un fond translucide de la couleur de l'état, un liseré, le sigle au centre.
## Elle ne prend jamais le clic (mouse_filter IGNORE) : la vignette entière reste le bouton.
func _creer_pastille(texte: String, couleur: Color, infobulle: String) -> PanelContainer:
	var pastille := PanelContainer.new()
	pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastille.tooltip_text = infobulle

	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(couleur.r, couleur.g, couleur.b, 0.35)
	fond.border_color = couleur
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(4)
	fond.content_margin_left = 4
	fond.content_margin_right = 4
	fond.content_margin_top = 0
	fond.content_margin_bottom = 0
	pastille.add_theme_stylebox_override("panel", fond)

	var label := Label.new()
	label.text = texte
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", couleur)
	label.add_theme_font_size_override("font_size", 14)
	pastille.add_child(label)

	return pastille
