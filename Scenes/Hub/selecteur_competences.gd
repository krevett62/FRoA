class_name SelecteurCompetences
extends AcceptDialog

## Le choix des compétences — une fenêtre modale, la même pour les trois éditions.
##
## Elle n'écrit AUCUNE règle : tout passe par l'API de la fiche — competence_est_de_classe(),
## get_points_competences_disponibles(), depenser_points_competence(), retirer_points_competence(),
## definir_degre_competence(), definir_expertise_competence() — qui sait ce que la CLASSE enseigne, ce qu'il
## reste à donner et jusqu'où le niveau autorise à monter. Seule la façon de PAYER change :
##   • 3e : des POINTS (boutons « + » et « − »), répartis à volonté dans les compétences de classe ;
##   • 4e : un NOMBRE de compétences à cocher, une fois pour toutes — elles sont ENTRAÎNÉES (+5) ;
##   • 5e : les mêmes choix — cocher, c'est MAÎTRISER — plus, quand la classe en accorde, une seconde case
##     pour l'EXPERTISE (elle double la maîtrise).
##
## Le DEGRÉ ne se choisit pas, et il n'y a donc aucun menu déroulant : la demi-maîtrise est un trait de
## classe (le barde en a partout, voir DefinitionClasse.demi_maitrise) et l'expertise est un second geste,
## limité par ce que la classe donne à ce niveau (le voleur : une à la création, une au niveau 6).
##
## Rien à donner = rien à ouvrir : l'appelant vérifie qu'il reste des points ou des choix.

signal termine

const COULEUR_GRISE := Color(0.58, 0.56, 0.53)
const COULEUR_INFO := Color(0.82, 0.79, 0.72)

var fiche: FicheEntite = null
var _etat: Label
var _colonne: VBoxContainer
## Une entrée par compétence : { "total", "marque", "de_classe", et selon l'édition "plus"/"moins"
## ou "case" (+ "expertise" en 5e) }.
var _lignes: Dictionary = {}


func _init() -> void:
	title = Traduction.texte("COMPETENCES_TITLE_TEXT")
	ok_button_text = Traduction.texte("COMMON_TERMINER_TEXT")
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
	title = texte_titre if not texte_titre.is_empty() else Traduction.texte("FICHE_PERSO_COMPETENCES_TEXT_COMPETENCES") % cible.nom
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
	for entree in Competences.get_toutes(int(GameState.systeme_de_regles)):
		_colonne.add_child(_creer_ligne(entree))


func _creer_ligne(entree: FicheCompetence) -> HBoxContainer:
	var id := entree.id
	var de_classe := fiche.competence_est_de_classe(id)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var nom := Label.new()
	nom.text = entree.get_nom_affiche()
	nom.custom_minimum_size = Vector2(215, 0)
	# L'info-bulle : ce que la compétence SERT, avec sa caractéristique. Le texte n'est pas écrit ici, il
	# vient du CATALOGUE (`GameConstants.get_utilisation_competence`, une seule fois pour tous les écrans) —
	# l'écrire ici en ferait une deuxième version qui vieillirait à part.
	nom.tooltip_text = _infobulle_competence(id)
	# Ce que la classe n'enseigne pas reste VISIBLE (le joueur doit savoir que ça existe) mais gris : c'est le
	# seul moyen de comprendre pourquoi on ne peut pas y toucher.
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
	# La façon de payer dépend du SYSTÈME et de l'ÉDITION DE LA FICHE : en d100 (et SRPG), toujours des
	# POINTS (pas de maîtrise) ; en d20, la 3e paie en points, les 4e et 5e se choisissent (voir
	# FicheEntite.utilise_des_points_de_competence).
	if fiche.utilise_des_points_de_competence():
		etat_ligne["moins"] = _creer_bouton_de_signe(ligne, id, -1)
		etat_ligne["plus"] = _creer_bouton_de_signe(ligne, id, 1)
	elif fiche.get_edition() == GameConstants.EditionD20.EDITION_4:
		etat_ligne["case"] = _creer_case(ligne, id, Traduction.texte("COMPETENCES_LIGNE_TEXT_EDITION_4"))
	else:
		# Cocher = MAÎTRISER. Et, quand la classe accorde des expertises, une seconde case les
		# propose — sur les seules compétences déjà maîtrisées (voir _rafraichir).
		etat_ligne["case"] = _creer_case(ligne, id, Traduction.texte("COMPETENCES_LIGNE_TEXT_DEFAUT"))
		if fiche.get_expertises_accordees() > 0:
			etat_ligne["expertise"] = _creer_case(ligne, id, Traduction.texte("COMPETENCES_LIGNE_TEXT_EXPERTISES_ACCORDEES"), true)

	_lignes[id] = etat_ligne
	return ligne


## Ce qu'une compétence montre au survol : son nom, la caractéristique qui la porte, et CE QU'ELLE SERT — le
## texte du CATALOGUE, jamais recopié ici (voir `GameConstants.get_utilisation_competence`). La
## caractéristique se lit avec `get_stat_caracteristique_competence`, son sigle avec `get_abrege_stat`.
func _infobulle_competence(id: String) -> String:
	var fiche_competence := Competences.get_par_id(id)
	var nom_competence := fiche_competence.get_nom_affiche() if fiche_competence != null else id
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
	for entree in Competences.get_toutes(int(GameState.systeme_de_regles)):
		var id := entree.id
		if not _lignes.has(id):
			continue
		var ligne: Dictionary = _lignes[id]
		var de_classe := bool(ligne["de_classe"])
		# Le nombre affiché est celui qu'on jette : le modificateur de la CARACTÉRISTIQUE compris (voir
		# FicheEntite.get_total_competence). Un « Athlétisme +0 » en face d'une Force de 18 n'apprend rien.
		var etiquette := ligne["total"] as Label
		var total := fiche.get_total_competence(id)
		# En d100 le total est une VALEUR brute (stat + compétence + bonus), sans signe ; en d20 c'est un
		# modificateur signé (« +4 »).
		etiquette.text = (
			GameConstants.formater_modificateur(total)
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
			else str(total)
		)
		# …et l'infobulle dit d'où vient la part de la caractéristique : sans elle, un « +4 » en face d'une
		# case décochée surprendrait.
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
			plus.tooltip_text = "" if de_classe else Traduction.texte("COMPETENCES_RAFRAICHIR_TIP")

		if ligne.has("case"):
			# set_pressed_no_signal : la case se contente de MONTRER ce que la fiche dit. Une case cochée par
			# programme qui émettrait `toggled` réécrirait la maîtrise au premier rafraîchissement.
			# Et on lit « est MAÎTRISÉE » (degré ≥ 1.0), pas « a un degré » : la demi-maîtrise d'un barde est
			# un degré de 0.5, qui n'est PAS une maîtrise et ne doit donc rien cocher.
			var a_la_maitrise := fiche.competence_est_maitrisee(id)
			var case := ligne["case"] as CheckBox
			case.set_pressed_no_signal(a_la_maitrise)
			# Ce qu'un KIT a appris ne se décoche pas : la case reste cochée et GRISÉE, avec sa raison écrite.
			# Sans ce garde, le joueur la décocherait et la verrait se recocher seule au rafraîchissement suivant
			# — `definir_degre_competence(cle, 0.0)` efface un degré, pas un passé (voir
			# FicheEntite.est_une_maitrise_de_kit). Elle ne mange pas non plus les choix de la classe : le compte
			# des maîtrisables ne la voit pas.
			var du_passe: bool = fiche.est_une_maitrise_de_kit(id)
			case.disabled = (
				du_passe
				or not de_classe
				or (not a_la_maitrise and fiche.get_competences_maitrisables_restantes() <= 0)
			)
			case.tooltip_text = (
				Traduction.texte("COMPETENCES_CASE_TIP_PASSE_TE")
				if du_passe
				else ("" if de_classe else Traduction.texte("COMPETENCES_RAFRAICHIR_TIP"))
			)

		# La seconde case, l'expertise. Elle ne se montre que sur une compétence DÉJÀ maîtrisée — une expertise
		# double une maîtrise, elle ne la remplace pas — et se désactive quand la classe a donné toutes ses
		# expertises de ce niveau. Décocher reste possible pour la sienne.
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
				Traduction.texte("COMPETENCES_CASE_EXPERTISE_TIP")
				if not expert and a_la_maitrise and fiche.get_expertises_restantes() <= 0
				else ""
			)
	_ecrire_etat()


func _ecrire_etat() -> void:
	var def_classe := fiche.get_definition_classe()
	if def_classe == null:
		_etat.text = Traduction.texte("COMPETENCES_ETAT_TEXT_PERSONNAGE_CLASSE")
		return
	# C'est le SYSTÈME puis l'ÉDITION DE LA FICHE qui décident comment on paie, PAS ce que la classe déclare :
	# en d100 (et SRPG), toujours des points (pas de maîtrise) ; en d20, la 3e paie en points et les 4e/5e
	# choisissent des maîtrises (voir `FicheEntite.utilise_des_points_de_competence`).
	if fiche.utilise_des_points_de_competence():
		if def_classe.points_competences_par_niveau <= 0:
			_etat.text = Traduction.texte("COMPETENCES_ETAT_TEXT_ENSEIGNE_AUCUN") % def_classe.nom
			return
		_etat.text = Traduction.texte("COMPETENCES_ETAT_TEXT_EDITION_3") % [
			fiche.get_points_competences_disponibles(), fiche.get_points_competences_totaux(),
			def_classe.nom, def_classe.points_competences_par_niveau
		]
		return
	if def_classe.competences_maitrisables <= 0:
		_etat.text = Traduction.texte("COMPETENCES_ETAT_TEXT_LAISSE_CHOISIR") % def_classe.nom
		return
	_etat.text = Traduction.texte("COMPETENCES_ETAT_TEXT_COMPETENCES_CHOISIR") % [
		fiche.get_competences_maitrisables_restantes(), def_classe.competences_maitrisables,
		def_classe.nom, def_classe.competences_maitrisables
	]
	# Les expertises, quand la classe en accorde : c'est ce qui explique la seconde case, et ce qui prévient
	# le joueur qu'il lui en reste une à donner (le voleur en reçoit une seconde au niveau 6).
	var expertises := fiche.get_expertises_accordees()
	if expertises > 0:
		_etat.text += Traduction.texte("COMPETENCES_ETAT_TEXT_EXPERTISES") % [
			fiche.get_expertises_restantes(), expertises
		]
