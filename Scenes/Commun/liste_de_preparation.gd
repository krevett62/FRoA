class_name ListeDePreparation
extends RefCounted

## ⭐⭐⭐ LA PRÉPARATION DES SORTS — QUI prépare, QUOI, et COMBIEN DE PLACES : la même liste pour le camp
## du donjon, l'auberge et la taverne (demande de l'auteur, 9 déc. 2026 : « auberge, taverne (hub) et
## camp »).
##
## ⚠️ LES TROIS RÉPONSES VIVENT ICI, et nulle part ailleurs :
##   • QUI     — les personnages dont la CLASSE exige la mémorisation (`memorisation_requise`) ;
##   • QUOI    — les sorts CONNUS de ce niveau qui se paient d'un EMPLACEMENT (un tour de magie, à
##               volonté, n'a rien à préparer) ;
##   • COMBIEN — autant que d'emplacements MAXIMUM du niveau (`get_slots_max`, dons et états compris) :
##               c'est la même borne que celle de `FicheEntite.memoriser`, qui reste le SEUL juge.
##
## ⚠️ PRÉPARER NE COÛTE AUCUN EMPLACEMENT : c'est l'incantation qui en dépense un (voir
## FicheEntite.payer_cout). Un sort préparé se lance donc autant de fois qu'il reste d'emplacements de
## son niveau, et il reste préparé jusqu'à ce qu'on le retire.
##
## ⚠️ ET RIEN ICI NE DÉCIDE : `remplir` écrit des boutons, les gestes passent par `FicheEntite.
## memoriser` / `oublier`. Un écran ne propose que ce qu'il croit possible — le moteur tranche.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)


## Les personnages de l'équipe qui doivent préparer leurs sorts.
static func lanceurs(membres: Array[FicheEntite]) -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for perso in membres:
		if perso != null and perso.memorisation_requise:
			liste.append(perso)
	return liste


## Y a-t-il quelqu'un à qui proposer la préparation ? ⭐ C'est ce qu'un écran demande AVANT d'afficher sa
## section ou son bouton : une liste toujours vide fait croire à un défaut du jeu (l'auteur l'a signalé
## sur la section du camp, avant que son roster ne suive sa classe).
static func a_preparer_quelqu_un(membres: Array[FicheEntite]) -> bool:
	return not lanceurs(membres).is_empty()


## Sorts connus de ce niveau qui se PRÉPARENT (ceux qui se paient d'un emplacement de sort).
static func sorts_preparables(perso: FicheEntite, niveau: int) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	if perso == null:
		return liste
	for cap in perso.get_capacites_connues():
		if cap != null and perso.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT \
				and cap.niveau_slot == niveau:
			liste.append(cap)
	return liste


## Les niveaux de sorts qui ont des emplacements, du plus bas au plus haut.
static func niveaux_d_emplacements(perso: FicheEntite) -> Array[int]:
	var liste: Array[int] = []
	if perso == null:
		return liste
	for niveau in range(1, perso.spell_slots_max.size() + 1):
		if perso.get_slots_max(niveau) > 0:
			liste.append(niveau)
	return liste


## Ce qui est préparé, en une ligne : « 3/7 préparé(s) ».
## ⭐⭐ LE COMPTE EST GLOBAL (règle de l'auteur, 9 déc. 2026 : « il mémorise chaque jour un nombre = niveau
## + modificateur d'incantation ») : il ne se découpe donc plus par niveau — voir
## FicheEntite.get_nb_sorts_preparables. Les emplacements, eux, décident de ce qui peut être LANCÉ.
static func texte_preparation(perso: FicheEntite) -> String:
	return "%d/%d préparé(s)" % [perso.get_nb_sorts_memorises(), perso.get_nb_sorts_preparables()]


## Remplit un conteneur avec la préparation de toute l'équipe. `sur_geste` reçoit la PHRASE du geste
## (l'écran la montre et se rafraîchit) ; sans lui, les boutons agissent quand même.
## Rend vrai si au moins un lanceur a été écrit — sinon le conteneur est vidé et l'appelant décide quoi
## dire (voir a_preparer_quelqu_un : c'est ce que font les écrans, chacun avec son mot).
static func remplir(conteneur: Node, membres: Array[FicheEntite],
		sur_geste: Callable = Callable()) -> bool:
	if conteneur == null:
		return false
	vider_conteneur(conteneur)
	var trouves := lanceurs(membres)
	for perso in trouves:
		_ajouter_lanceur(conteneur, perso, sur_geste)
	return not trouves.is_empty()


## Vide un conteneur de ses enfants — le geste que chaque écran refaisait pour lui-même.
static func vider_conteneur(conteneur: Node) -> void:
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()


## Un lanceur : son titre, ce qu'il a préparé, puis ce qu'il reste à préparer niveau par niveau.
static func _ajouter_lanceur(conteneur: Node, perso: FicheEntite, sur_geste: Callable) -> void:
	var titre := Label.new()
	titre.text = "%s — %s" % [perso.nom, texte_preparation(perso)]
	titre.modulate = COULEUR_TITRE
	conteneur.add_child(titre)

	# ⚠️ LA PLACE LIBRE SE LIT SUR LE COMPTE GLOBAL (voir FicheEntite.get_nb_sorts_preparables), JAMAIS
	# sur les emplacements d'un niveau : ce sont deux choses différentes depuis la règle du 9 déc. 2026.
	# Les emplacements disent ce qu'on peut LANCER ; le compte dit ce qu'on peut PRÉPARER.
	var reste := perso.get_nb_sorts_preparables() - perso.get_nb_sorts_memorises()

	for niveau in niveaux_d_emplacements(perso):
		# 1. CE QUI EST PRÉPARÉ : une ligne par sort, avec de quoi le retirer.
		for sort in perso.get_sorts_memorises(niveau):
			var ligne := HBoxContainer.new()

			var nom_sort := Label.new()
			nom_sort.text = "     %s (niv. %d)" % [sort.nom, niveau]
			nom_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ligne.add_child(nom_sort)

			var retirer := Button.new()
			retirer.name = "Retirer_%s" % sort.get_identifiant()
			retirer.text = "Retirer"
			retirer.focus_mode = Control.FOCUS_NONE
			retirer.tooltip_text = "Ne plus préparer %s pour la sortie." % sort.nom
			retirer.pressed.connect(_oublier.bind(perso, sort, sur_geste))
			ligne.add_child(retirer)

			conteneur.add_child(ligne)

		# 2. CE QU'IL RESTE À PRÉPARER : les sorts connus de ce niveau, en boutons.
		var a_preparer := sorts_preparables(perso, niveau)
		if a_preparer.is_empty():
			continue

		var rangee := HBoxContainer.new()
		var etiquette := Label.new()
		etiquette.text = "     à préparer (niv. %d) :" % niveau
		etiquette.modulate = COULEUR_INFO
		rangee.add_child(etiquette)

		for sort in a_preparer:
			var preparer := Button.new()
			preparer.name = "Preparer_%s" % sort.get_identifiant()
			preparer.text = sort.nom
			preparer.focus_mode = Control.FOCUS_NONE
			preparer.disabled = reste <= 0 or perso.est_memorise(sort)
			if perso.est_memorise(sort):
				preparer.tooltip_text = "Déjà préparé."
			elif reste <= 0:
				preparer.tooltip_text = "Déjà %d sort(s) préparé(s) : retire d'abord un sort." % (
					perso.get_nb_sorts_memorises()
				)
			else:
				preparer.tooltip_text = "Préparer %s pour la sortie." % sort.nom
			preparer.pressed.connect(_memoriser.bind(perso, sort, sur_geste))
			rangee.add_child(preparer)

		conteneur.add_child(rangee)


## ⚠️ LE GESTE PASSE PAR LA FICHE, jamais par la liste : c'est `memoriser` qui juge (sort connu, place
## libre). Un refus se DIT — un bouton qui ne fait rien laisse croire à un défaut.
static func _memoriser(perso: FicheEntite, sort: FicheCapacite, sur_geste: Callable) -> void:
	if perso.memoriser(sort):
		_annoncer(sur_geste, "%s prépare %s." % [perso.nom, sort.nom])
		return
	_annoncer(sur_geste, "%s ne peut pas préparer %s : ce sort doit être connu, et il faut une place \
libre à son niveau." % [perso.nom, sort.nom])


static func _oublier(perso: FicheEntite, sort: FicheCapacite, sur_geste: Callable) -> void:
	perso.oublier(sort)
	_annoncer(sur_geste, "%s ne prépare plus %s." % [perso.nom, sort.nom])


static func _annoncer(sur_geste: Callable, phrase: String) -> void:
	if sur_geste.is_valid():
		sur_geste.call(phrase)
