extends Control

## LE TEMPLE DU HUB : on y achète un sacrement pour un fidèle.
##
## Ici, AUCUNE règle de jeu : le catalogue des services, leurs prix — dont deux PAR NIVEAU du
## personnage —, ce qu'ils refusent et ce qu'ils font viennent tous de `ServicesDuTemple`. L'écran
## ne fait que présenter, annoncer le prix, débiter l'or et montrer le journal du prêtre —
## exactement comme l'auberge avec `Repos`, et le centre d'entraînement avec ses tables.
##
## ⚠️ L'état du fidèle est relu APRÈS le sacrement, jamais supposé : c'est ce qui permet au même
## écran de servir une bénédiction, un soin, une résurrection ou un miracle.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)

@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_or: Label = find_child("LabelOr", true, false)
## ⭐⭐⭐ L'OBJET À IDENTIFIER (voir le sacrement « identification » de ServicesDuTemple). C'est le SEUL
## sacrement qui porte sur une chose et non sur le fidèle : il lui faut donc sa propre liste.
@onready var option_objet: OptionButton = find_child("OptionObjet", true, false)
@onready var option_fidele: OptionButton = find_child("OptionFidele", true, false)
@onready var label_etat: Label = find_child("LabelEtat", true, false)
@onready var liste_services: VBoxContainer = find_child("ListeServices", true, false)
@onready var label_cout: Label = find_child("LabelCout", true, false)
@onready var btn_payer: Button = find_child("BtnPayer", true, false)
@onready var label_message: Label = find_child("LabelMessage", true, false)
@onready var btn_retour: Button = find_child("BtnRetour", true, false)

## Le fidèle qui reçoit, et le sacrement choisi
## L'identifiant du sacrement qui porte sur un OBJET : c'est lui qui décide si la liste des objets
## apparaît (voir ServicesDuTemple.SERVICES).
const SERVICE_IDENTIFICATION := "identification"

var fidele: FicheEntite = null
## ⭐⭐ L'OBJET CHOISI dans le sac du fidèle, pour le sacrement d'identification — « 100 po pour un seul
## objet », comme l'a tranché l'auteur. Nul pour tous les autres sacrements, qui n'en veulent pas.
var objet_choisi: FicheItem = null
var service_choisi: String = ""

## Le groupe des boutons de sacrement (un seul choix à la fois, comme les qualités de l'auberge)
var groupe_services: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	# ⚠️ LANCEMENT DIRECT depuis l'éditeur : aucune partie n'est chargée, la guilde serait vide et
	# le temple n'aurait aucun fidèle à montrer. On reprend alors la sauvegarde la plus récente —
	# le même geste, aux mêmes lignes, que le hub (voir town_hub.gd).
	if GameState.guilde_personnages.is_empty() and GameState.slot_actuel == GameState.SLOT_AUCUN:
		var slot_recent := GameState.trouver_slot_le_plus_recent()
		if slot_recent > 0:
			GameState.charger_partie(slot_recent)
		else:
			GameState.charger_guilde_initiale()

	if label_titre != null:
		label_titre.text = "Temple"
		if GameState.site_actuel != null:
			label_titre.text = "Temple — %s" % GameState.site_actuel.nom

	_construire_services()

	if btn_payer != null:
		btn_payer.pressed.connect(_on_payer_pressed)
	if btn_retour != null:
		btn_retour.pressed.connect(_on_retour_pressed)
	if option_fidele != null:
		option_fidele.item_selected.connect(_on_fidele_choisi)
	if option_objet != null:
		option_objet.item_selected.connect(_on_objet_choisi)

	_rafraichir()


## ==============================================================================
## CONSTRUCTION DE LA LISTE DES SACREMENTS
## ==============================================================================

## ⭐⭐ LES SACREMENTS DE CE TEMPLE, pas ceux du catalogue : c'est le LIEU qui dit ce qu'il propose
## (voir FicheSite.services_temple). Le temple d'un village peut ne faire que des soins et des
## bénédictions ; celui d'une grande ville relève les morts. Un catalogue qui décide seul mentirait sur
## les deux.
##
## ⚠️ Sans lieu (le lancement direct d'un écran, en test), on montre tout le catalogue : c'est la règle
## des listes vides — « vide = tout » —, pas une exception.
func _services_du_temple() -> Array:
	var site := GameState.site_actuel
	if site == null:
		return ServicesDuTemple.get_services()
	return site.get_services_temple()


## ⭐⭐ LE PRIX VIENT DU LIEU AUSSI, et pour la même raison que la liste : la MAJORATION est un réglage
## du SITE (FicheSite.majoration_prix_temple : 1.5 = 50 % plus cher), exactement comme à l'auberge.
## L'écran ne la connaît donc pas — il la demande. Sans lieu, le prix du catalogue.
func _prix_du_sacrement(id: String) -> int:
	var site := GameState.site_actuel
	if site == null:
		return ServicesDuTemple.cout_pour(id, fidele)
	return site.get_prix_temple(id, fidele)


## Le même prix, écrit comme on l'annonce (« 1 500 po (500 × niveau 3) »).
func _prix_du_sacrement_ecrit(id: String) -> String:
	var site := GameState.site_actuel
	if site == null:
		return ServicesDuTemple.get_texte_cout(id, fidele)
	return site.get_texte_prix_temple(id, fidele)


func _majoration_du_temple() -> float:
	var site := GameState.site_actuel
	return site.majoration_prix_temple if site != null else 1.0


func _construire_services() -> void:
	if liste_services == null:
		return

	for enfant in liste_services.get_children():
		liste_services.remove_child(enfant)
		enfant.queue_free()

	var premier := true
	for service in _services_du_temple():
		var btn := Button.new()
		btn.name = "Service_%s" % str(service.get("id", ""))
		btn.toggle_mode = true
		btn.button_group = groupe_services
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(520, 52)
		btn.set_meta("service_id", str(service.get("id", "")))
		btn.tooltip_text = str(service.get("description", ""))
		btn.pressed.connect(_on_service_choisi.bind(str(service.get("id", ""))))
		liste_services.add_child(btn)

		if premier:
			btn.button_pressed = true
			service_choisi = str(service.get("id", ""))
			premier = false


## ==============================================================================
## RAFRAÎCHISSEMENT
## ==============================================================================

func _rafraichir() -> void:
	_rafraichir_fideles()
	_rafraichir_services()

	if label_or != null:
		label_or.text = GameState.get_texte_bourse()


## Les fidèles possibles : tout ce que la guilde compte, où que chacun soit. On garde celui qui
## était choisi s'il est toujours là — l'écran se rafraîchit après chaque sacrement, et le fidèle
## ne doit pas sauter à chaque fois.
func _rafraichir_fideles() -> void:
	if option_fidele == null:
		return

	var roster := _get_roster()
	option_fidele.clear()
	for perso in roster:
		option_fidele.add_item(_texte_entree(perso))

	if roster.is_empty():
		fidele = null
	else:
		if fidele == null or not roster.has(fidele):
			fidele = GameState.equipe_active.membres[0] if _equipe_active_valide(roster) else roster[0]
		option_fidele.select(roster.find(fidele))

	_rafraichir_etat()


## Ce que l'on lit du fidèle : de quoi juger avant de payer.
func _rafraichir_etat() -> void:
	if label_etat == null:
		return
	if fidele == null:
		label_etat.text = "Aucun fidèle : la guilde est vide."
		label_etat.modulate = COULEUR_INFO
		return
	label_etat.text = _texte_fidele(fidele)
	label_etat.modulate = COULEUR_INFO if fidele.est_vivant() else COULEUR_ECHEC


## Les prix suivent le fidèle choisi (deux sacrements sont PAR NIVEAU) : la liste se réécrit donc
## à chaque changement de fidèle.
func _rafraichir_services() -> void:
	if liste_services == null:
		return

	for enfant in liste_services.get_children():
		var btn: Button = enfant
		var id := str(btn.get_meta("service_id"))
		var service := ServicesDuTemple.get_service(id)
		if service.is_empty():
			continue
		var faisable := fidele != null and ServicesDuTemple.peut_rendre(id, fidele, objet_choisi)
		btn.text = "%s — %s%s" % [
			str(service.get("nom", id)),
			_prix_du_sacrement_ecrit(id),
			"" if faisable else "   (rien à faire)"
		]
		btn.disabled = fidele == null

	_rafraichir_prix()


func _rafraichir_prix() -> void:
	if label_cout == null or btn_payer == null:
		return

	# ⭐⭐⭐ LE CHOIX DE L'OBJET SE REMET À JOUR ICI, ET NULLE PART AILLEURS : c'est le dernier geste de tout
	# ce qui change l'écran — un autre fidèle, un autre sacrement, un objet pris — donc la liste ne peut
	# pas mentir sur ce qui reste à identifier (le rafraîchissement suit le sacrement qu'on vient de rendre).
	_rafraichir_objets()

	if fidele == null or service_choisi.is_empty():
		label_cout.text = "—"
		btn_payer.disabled = true
		btn_payer.text = "Payer"
		return

	var cout := _prix_du_sacrement(service_choisi)
	var service := ServicesDuTemple.get_service(service_choisi)
	var nom := str(service.get("nom", service_choisi))
	var faisable := ServicesDuTemple.peut_rendre(service_choisi, fidele, objet_choisi)
	var abordable := GameState.gold >= cout

	var texte := "%s : %d po" % [nom, cout]
	if not faisable:
		texte += " — le prêtre refuse : %s" % str(service.get("refus", "rien à faire")).replace("%s", fidele.nom)
	elif not abordable:
		texte += " — il manque %d po" % (cout - GameState.gold)
	label_cout.text = texte
	label_cout.modulate = COULEUR_INFO if (faisable and abordable) else COULEUR_ECHEC

	btn_payer.text = "Payer %d po" % cout
	btn_payer.disabled = not (faisable and abordable)
	btn_payer.tooltip_text = "" if btn_payer.disabled else "Recevoir %s" % nom


## ==============================================================================
## ACTIONS
## ==============================================================================

func _on_fidele_choisi(index: int) -> void:
	var roster := _get_roster()
	if index >= 0 and index < roster.size():
		fidele = roster[index]
		_rafraichir_etat()
		_rafraichir_services()


func _on_service_choisi(id: String) -> void:
	service_choisi = id
	_rafraichir_prix()


## ⭐⭐⭐ LA LISTE DES OBJETS À IDENTIFIER — ce que le fidèle porte sans le reconnaître, et rien d'autre
## (voir `Identification.get_objets_a_identifier`).
## ⚠️ ELLE N'APPARAÎT QUE POUR CE SACREMENT-LÀ : payer une bénédiction n'a aucun objet à choisir, et une
## liste toujours présente apprendrait au joueur à ne plus la regarder.
func _rafraichir_objets() -> void:
	if option_objet == null:
		return

	if service_choisi != SERVICE_IDENTIFICATION:
		objet_choisi = null
		option_objet.visible = false
		return
	option_objet.visible = true

	var objets := Identification.get_objets_a_identifier(fidele)
	option_objet.clear()
	if objets.is_empty():
		# Rien à identifier : la liste le DIT au lieu de rester vide, et le prêtre refusera (son `refus`
		# est écrit pour ce cas). L'écran n'a donc aucune phrase à inventer.
		objet_choisi = null
		option_objet.add_item("Aucun objet à identifier")
		option_objet.disabled = true
		return
	option_objet.disabled = false
	for objet in objets:
		option_objet.add_item(objet.get_nom_affiche())
	# ⚠️ ON GARDE L'OBJET CHOISI S'IL EST ENCORE LÀ : l'écran se rafraîchit après chaque sacrement, et
	# l'objet identifié quitte la liste — le joueur ne doit pas sauter au suivant sans l'avoir voulu.
	if objet_choisi == null or not objets.has(objet_choisi):
		objet_choisi = objets[0]
	option_objet.select(objets.find(objet_choisi))


func _on_objet_choisi(index: int) -> void:
	# ⚠️ On indexe la MÊME liste que celle qui a rempli le bouton : elle est reconstruite à chaque
	# rafraîchissement, donc l'indice et l'objet se répondent toujours.
	var objets := Identification.get_objets_a_identifier(fidele)
	if index >= 0 and index < objets.size():
		objet_choisi = objets[index]
		_rafraichir_prix()


func _on_payer_pressed() -> void:
	if fidele == null or service_choisi.is_empty():
		return

	var rapport := ServicesDuTemple.rendre(
		service_choisi, fidele, GameState.gold, _majoration_du_temple(), objet_choisi
	)
	if not rapport["succes"]:
		_ecrire_message(str(rapport["message"]), false)
		_rafraichir()
		return

	# C'est l'écran qui paie : les règles se contentent d'annoncer le coût (comme l'auberge).
	GameState.gold = maxi(0, GameState.gold - int(rapport["cout"]))
	_ecrire_message(str(rapport["message"]), true)
	_rafraichir()
	# Un sacrement coûte de l'or et laisse une trace : on sauvegarde tout de suite.
	GameState.sauvegarder_partie()


func _on_retour_pressed() -> void:
	GameState.sauvegarder_partie()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


## ==============================================================================
## TEXTES
## ==============================================================================

## Les fidèles possibles : ceux qui SONT LÀ (voir GameState.get_personnages_a_l_auberge). ⚠️ Le temple
## ne sert plus qui que ce soit où que ce soit : la règle est celle de la ville, et elle est dans le
## moteur — un héros garé au fond d'un donjon ne reçoit pas de sacrement à distance (l'auteur :
## « les personnages d'une équipe en exploration ne peuvent pas bénéficier des options de la ville »).
## On garde celui qui était choisi s'il est toujours là — l'écran se rafraîchit après chaque
## sacrement, et le fidèle ne doit pas sauter à chaque fois.
func _get_roster() -> Array[FicheEntite]:
	return GameState.get_personnages_a_l_auberge()


func _equipe_active_valide(roster: Array[FicheEntite]) -> bool:
	return GameState.equipe_active != null \
		and not GameState.equipe_active.membres.is_empty() \
		and roster.has(GameState.equipe_active.membres[0])


## ⭐ Ce que l'on lit du fidèle, pour le CHOISIR : son nom, puis sa classe et son niveau en abrégé
## (« Clerc1 — Cle N1 »), les mêmes colonnes que les tableaux de l'auberge et de la taverne (voir
## TableauPersonnages) — le temple n'aligne pas de colonnes, il en donne le texte.
func _texte_entree(perso: FicheEntite) -> String:
	return "%s — %s" % [perso.nom, perso.get_classe_et_niveau()]


## La ligne d'état du fidèle : les colonnes du tableau, puis ses réserves et ce qui pèse sur lui.
## C'est ce que le joueur lit avant de choisir — et ce qui change juste après le sacrement.
func _texte_fidele(perso: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	# ⭐ LES MÊMES INFORMATIONS QUE LE TABLEAU : la classe et le niveau, puis l'attaque, les dégâts,
	# la défense et les PV du système de la partie (TableauPersonnages.texte_mesures).
	morceaux.append(TableauPersonnages.texte_mesures(perso))
	# Ce que le temple ajoute au tableau : la réserve magique lui importe (un poison, un miracle),
	# et les états en cours disent pourquoi on paie.
	if perso.get_mp_max_totale() > 0:
		morceaux.append("%s %d/%d" % [
			GameConstants.get_nom_reserve_magie(), perso.mp_actuels, perso.get_mp_max_totale(),
		])
	if not perso.est_vivant():
		morceaux.append("TOMBÉ")
	var etats := PackedStringArray()
	for entree in perso.get_effets_actifs():
		etats.append(str(entree.get("nom", "")))
	if not etats.is_empty():
		morceaux.append("États : %s" % ", ".join(etats))
	return "    ".join(morceaux)


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
