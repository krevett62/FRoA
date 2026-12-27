class_name SelecteurCompetences
extends AcceptDialog

## ⭐ LE CHOIX DES COMPÉTENCES — une fenêtre modale, la même pour les trois éditions.
##
## Elle n'écrit AUCUNE règle : tout passe par l'API de la fiche — competence_est_de_classe(),
## get_points_competences_disponibles(), depenser_points_competence(), retirer_points_competence(),
## definir_degre_competence(), definir_expertise_competence() — qui sait déjà ce que la CLASSE
## enseigne, ce qu'il reste à donner et jusqu'où le niveau autorise à monter. Seule la façon de
## PAYER change :
##   • 3e : des POINTS (boutons « + » et « − »), répartis à volonté dans les compétences de classe ;
##   • 4e : un NOMBRE de compétences à cocher, une fois pour toutes — elles sont ENTRAÎNÉES (+5) ;
##   • 5e : les mêmes choix — cocher, c'est MAÎTRISER — plus, quand la classe en accorde, une
##     seconde case pour l'EXPERTISE (elle double la maîtrise),
##
## ⚠️ LE DEGRÉ NE SE CHOISIT PAS, et il n'y a donc AUCUN menu déroulant : la demi-maîtrise est un
## trait de classe (le barde en a partout, voir DefinitionClasse.demi_maitrise) et l'expertise est
## un second geste, limité par ce que la classe donne à ce niveau (le voleur : une à la création,
## une seconde au niveau 6). Offrir « à demi / maîtrise / expertise » en liste aurait laissé croire
## qu'on peut s'inventer une demi-maîtrise ou une expertise sans que la classe les accorde.
##
## ⚠️ Rien à donner = rien à ouvrir : l'appelant vérifie qu'il reste des points ou des choix.

signal termine

const COULEUR_GRISE := Color(0.58, 0.56, 0.53)
const COULEUR_INFO := Color(0.82, 0.79, 0.72)

var fiche: FicheEntite = null
var _etat: Label
var _colonne: VBoxContainer
## Une entrée par compétence : { "total", "marque", "de_classe", et selon l'édition "plus"/"moins"
## ou "case" (+ "degre" en 5e) }.
var _lignes: Dictionary = {}


func _init() -> void:
	title = "Compétences"
	ok_button_text = "Terminer"
	min_size = Vector2i(620, 520)

	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(600, 460)
	add_child(defilement)

	_colonne = VBoxContainer.new()
	_colonne.name = "Colonne"
	_colonne.custom_minimum_size = Vector2(580, 0)
	_colonne.add_theme_constant_override("separation", 4)
	defilement.add_child(_colonne)

	_etat = Label.new()
	_etat.name = "LabelEtat"
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etat.custom_minimum_size = Vector2(580, 0)
	_colonne.add_child(_etat)

	confirmed.connect(func(): termine.emit())
	canceled.connect(func(): termine.emit())


## Ouvre la fenêtre sur un personnage. `texte_titre` vide = « Compétences de <nom> ».
func ouvrir(cible: FicheEntite, texte_titre: String = "") -> void:
	fiche = cible
	title = texte_titre if not texte_titre.is_empty() else "Compétences de %s" % cible.nom
	_construire_lignes()
	_rafraichir()
	popup_centered()


## ==============================================================================
## CONSTRUCTION (une ligne par compétence du CATALOGUE — en ajouter une ne touche pas cet écran)
## ==============================================================================

func _construire_lignes() -> void:
	for enfant in _colonne.get_children():
		if enfant != _etat:
			_colonne.remove_child(enfant)
			enfant.queue_free()
	_lignes.clear()
	for entree in GameConstants.COMPETENCES:
		_colonne.add_child(_creer_ligne(entree))


func _creer_ligne(entree: Dictionary) -> HBoxContainer:
	var id := str(entree["id"])
	var de_classe := fiche.competence_est_de_classe(id)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var nom := Label.new()
	nom.text = str(entree["nom"])
	nom.custom_minimum_size = Vector2(215, 0)
	# ⭐⭐⭐ L'INFO-BULLE (demande de l'auteur, 8 déc. 2026 : « il faudra leur rajouter un tooltip en jeu
	# pour préciser leurs différentes utilisations ») : ce que la compétence SERT, avec sa
	# caractéristique. ⚠️ LE TEXTE N'EST PAS ÉCRIT ICI : il vient du CATALOGUE
	# (`GameConstants.get_utilisation_competence`, une seule fois pour tous les écrans) — l'écrire dans
	# cet écran en ferait une deuxième version, qui vieillirait à part.
	nom.tooltip_text = _infobulle_competence(id)
	# Ce que la classe n'enseigne pas reste VISIBLE (le joueur doit savoir que ça existe) mais gris :
	# c'est le seul moyen de comprendre pourquoi on ne peut pas y toucher.
	nom.modulate = Color.WHITE if de_classe else COULEUR_GRISE
	ligne.add_child(nom)

	var total := Label.new()
	total.custom_minimum_size = Vector2(56, 0)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ligne.add_child(total)

	var marque := Label.new()
	marque.custom_minimum_size = Vector2(120, 0)
	marque.modulate = COULEUR_INFO
	ligne.add_child(marque)

	var etat_ligne := {"total": total, "marque": marque, "de_classe": de_classe}
	# ⚠️ La façon de payer dépend de l'ÉDITION DE LA FICHE, jamais de la partie : c'est elle qui dit
	# si les compétences se paient en points (3e) ou se choisissent (4e et 5e).
	match fiche.get_edition():
		GameConstants.EditionD20.EDITION_3:
			etat_ligne["moins"] = _creer_bouton_de_signe(ligne, id, -1)
			etat_ligne["plus"] = _creer_bouton_de_signe(ligne, id, 1)
		GameConstants.EditionD20.EDITION_4:
			etat_ligne["case"] = _creer_case(ligne, id, "entraînée")
		_:
			# Cocher = MAÎTRISER. Et, quand la classe accorde des expertises, une seconde case les
			# propose — sur les seules compétences déjà maîtrisées (voir _rafraichir).
			etat_ligne["case"] = _creer_case(ligne, id, "maîtrisée")
			if fiche.get_expertises_accordees() > 0:
				etat_ligne["expertise"] = _creer_case(ligne, id, "expertise", true)

	_lignes[id] = etat_ligne
	return ligne


## Ce qu'une compétence montre au survol : son nom, la caractéristique qui la porte, et CE QU'ELLE SERT
## — le texte du CATALOGUE, jamais recopié ici (voir `GameConstants.get_utilisation_competence`).
## ⚠️ La caractéristique d'une compétence se lit avec `get_stat_caracteristique_competence` (celle que
## la fiche emploie déjà), et son sigle court avec `get_abrege_stat`.
func _infobulle_competence(id: String) -> String:
	var nom_competence := id
	for entree in GameConstants.COMPETENCES:
		if str(entree["id"]) == id:
			nom_competence = str(entree["nom"])
			break
	var tete := nom_competence
	var caracteristique := GameConstants.get_stat_caracteristique_competence(id)
	if not caracteristique.is_empty():
		tete += " (%s)" % GameConstants.get_abrege_stat(caracteristique)
	var usages := GameConstants.get_utilisation_competence(id)
	if usages.is_empty():
		return tete
	return "%s\n%s" % [tete, usages]


func _creer_bouton_de_signe(parent: HBoxContainer, id: String, delta: int) -> Button:
	var bouton := Button.new()
	bouton.text = "+" if delta > 0 else "−"
	bouton.custom_minimum_size = Vector2(36, 30)
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_on_point.bind(id, delta))
	parent.add_child(bouton)
	return bouton


func _creer_case(parent: HBoxContainer, id: String, texte: String, pour_expertise: bool = false) -> CheckBox:
	var case := CheckBox.new()
	case.text = texte
	case.focus_mode = Control.FOCUS_NONE
	if pour_expertise:
		case.toggled.connect(_on_expertise.bind(id))
	else:
		case.toggled.connect(_on_choix.bind(id))
	parent.add_child(case)
	return case


## ==============================================================================
## LES GESTES DU JOUEUR (chacun appelle l'API de la fiche, qui décide)
## ==============================================================================

func _on_point(id: String, delta: int) -> void:
	if delta > 0:
		fiche.depenser_points_competence(id, 1)
	else:
		fiche.retirer_points_competence(id, 1)
	_rafraichir()


func _on_choix(coche: bool, id: String) -> void:
	if coche:
		# La 5e se choisit d'abord à la MAÎTRISE : c'est le seul geste de degré, et l'expertise se
		# propose ensuite, à côté, sur ce qui vient d'être coché.
		fiche.definir_degre_competence(id, 1.0)
	else:
		fiche.definir_degre_competence(id, 0.0)
	_rafraichir()


func _on_expertise(coche: bool, id: String) -> void:
	fiche.definir_expertise_competence(id, coche)
	_rafraichir()


## ==============================================================================
## AFFICHAGE
## ==============================================================================

func _rafraichir() -> void:
	if fiche == null:
		return
	for entree in GameConstants.COMPETENCES:
		var id := str(entree["id"])
		if not _lignes.has(id):
			continue
		var ligne: Dictionary = _lignes[id]
		var de_classe := bool(ligne["de_classe"])
		# ⭐ LE NOMBRE AFFICHÉ EST CELUI QU'ON JETTE : le modificateur de la CARACTÉRISTIQUE
		# compris (voir FicheEntite.get_total_competence). Un « Athlétisme +0 » en face d'une Force
		# de 18 n'apprend rien et fait croire que le personnage ne sait rien faire.
		var etiquette := ligne["total"] as Label
		var total := fiche.get_total_competence(id)
		etiquette.text = GameConstants.formater_modificateur(total)
		# …et l'infobulle dit d'où vient la part de la caractéristique : sans elle, un « +4 » en
		# face d'une case décochée surprendrait autant que le « +0 » d'avant.
		etiquette.tooltip_text = fiche.get_explication_competence(id)
		(ligne["marque"] as Label).text = fiche.get_marque_competence(id)

		if ligne.has("plus"):
			var rang := fiche.get_rang_competence(id)
			var moins := ligne["moins"] as Button
			var plus := ligne["plus"] as Button
			moins.disabled = not de_classe or rang <= 0
			plus.disabled = (
				not de_classe
				or rang >= fiche.get_rang_maximum()
				or fiche.get_points_competences_disponibles() <= 0
			)
			plus.tooltip_text = "" if de_classe else "Ta classe ne l'enseigne pas"

		if ligne.has("case"):
			# ⚠️ set_pressed_no_signal : la case se contente de MONTRER ce que la fiche dit. Une
			# case cochée par programme qui émettrait `toggled` réécrirait la maîtrise au premier
			# rafraîchissement.
			# ⚠️ Et on lit « est MAÎTRISÉE » (degré ≥ 1.0), pas « a un degré » : la demi-maîtrise
			# d'un barde est un degré de 0.5, qui n'est PAS une maîtrise et ne doit donc rien cocher.
			var a_la_maitrise := fiche.competence_est_maitrisee(id)
			var case := ligne["case"] as CheckBox
			case.set_pressed_no_signal(a_la_maitrise)
			# ⭐⭐⭐⭐⭐ ET CE QU'UN KIT A APPRIS NE SE DÉCOCHE PAS (6 janv. 2027, le PASSÉ) : la case reste cochée et
			# GRISÉE, avec sa raison écrite. ⚠️ Sans ce garde, le joueur la décocherait et la verrait se recocher
			# seule au rafraîchissement suivant — `definir_degre_competence(cle, 0.0)` efface un degré, pas un passé
			# (voir FicheEntite.est_une_maitrise_de_kit). ⭐ Elle ne mange pas non plus les choix de la classe : le
			# compte des maîtrisables ne la voit pas.
			var du_passe: bool = fiche.est_une_maitrise_de_kit(id)
			case.disabled = (
				du_passe
				or not de_classe
				or (not a_la_maitrise and fiche.get_competences_maitrisables_restantes() <= 0)
			)
			case.tooltip_text = (
				"Ton passé te l'a apprise : elle ne se décoche pas"
				if du_passe
				else ("" if de_classe else "Ta classe ne l'enseigne pas")
			)

		# ⭐ LA SECONDE CASE, L'EXPERTISE. Elle ne se montre que sur une compétence DÉJÀ maîtrisée —
		# une expertise double une maîtrise, elle ne la remplace pas — et se désactive quand la
		# classe a donné toutes ses expertises de ce niveau. Décocher reste possible pour la sienne.
		if ligne.has("expertise"):
			var expert := fiche.competence_est_expertisee(id)
			var a_la_maitrise := fiche.competence_est_maitrisee(id)
			var case_expertise := ligne["expertise"] as CheckBox
			case_expertise.set_pressed_no_signal(expert)
			case_expertise.visible = expert or a_la_maitrise
			case_expertise.disabled = not expert and (
				not a_la_maitrise or fiche.get_expertises_restantes() <= 0
			)
			case_expertise.tooltip_text = (
				"Toutes les expertises de ta classe sont déjà prises"
				if not expert and a_la_maitrise and fiche.get_expertises_restantes() <= 0
				else ""
			)
	_ecrire_etat()


func _ecrire_etat() -> void:
	var def_classe := fiche.get_definition_classe()
	if def_classe == null:
		_etat.text = "Ce personnage n'a pas de classe : aucune compétence à distribuer."
		return
	# ⚠️ C'est l'ÉDITION DE LA FICHE qui décide comment on paie, PAS ce que la classe déclare : une
	# même liste de classe porte les DEUX façons de payer (les points de la 3e et le nombre de
	# choix de la 4e/5e, voir COMPETENCES_DE_CLASSE_PAR_ARCHETYPE), et c'est le personnage qui est
	# en 3e ou en 5e. Lire les champs de la classe annoncerait des points à un personnage de 5e.
	if fiche.get_edition() == GameConstants.EditionD20.EDITION_3:
		if def_classe.points_competences_par_niveau <= 0:
			_etat.text = "%s n'enseigne aucun point de compétence : il ne reste que les bonus de naissance." % def_classe.nom
			return
		_etat.text = "Points à répartir : %d sur %d  ·  %s en donne %d par niveau (quatre fois plus au premier)." % [
			fiche.get_points_competences_disponibles(), fiche.get_points_competences_totaux(),
			def_classe.nom, def_classe.points_competences_par_niveau
		]
		return
	if def_classe.competences_maitrisables <= 0:
		_etat.text = "%s ne laisse choisir aucune compétence : il ne reste que les bonus de naissance." % def_classe.nom
		return
	_etat.text = "Compétences à choisir : %d sur %d  ·  %s laisse en entraîner %d (tu peux les garder pour plus tard)." % [
		fiche.get_competences_maitrisables_restantes(), def_classe.competences_maitrisables,
		def_classe.nom, def_classe.competences_maitrisables
	]
	# Les EXPERTISES, quand la classe en accorde : c'est ce qui explique la seconde case, et ce qui
	# prévient le joueur qu'il lui en reste une à donner (le voleur en reçoit une seconde au
	# niveau 6, et revient ici par la fiche pour la placer).
	var expertises := fiche.get_expertises_accordees()
	if expertises > 0:
		_etat.text += "  ·  Expertises à choisir : %d sur %d." % [
			fiche.get_expertises_restantes(), expertises
		]
