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
## son niveau.
##
## ⭐⭐⭐ ET LA LISTE QU'ON ÉCRIT ICI EST CELLE DU PROCHAIN REPOS (demande de l'auteur, 10 déc. 2026 :
## « quand je prépare mes sorts ils sont préparés immédiatement alors qu'ils ne devraient l'être qu'à mon
## prochain repos […] ils ne doivent changer qu'une fois reposé (le préciser) »). Les gestes passent donc
## par `FicheEntite.memoriser` / `oublier`, qui écrivent la liste À VENIR, et l'écran le DIT : sans cette
## phrase, un joueur qui prépare verrait sa nouvelle liste ne rien faire, et croirait à un défaut.
##
## ⚠️ ET RIEN ICI NE DÉCIDE : `remplir` écrit des boutons, les gestes passent par `FicheEntite.
## memoriser` / `oublier`. Un écran ne propose que ce qu'il croit possible — le moteur tranche.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)

## ⭐⭐⭐ LA PHRASE QUI DIT QUAND LA LISTE PREND EFFET (demande de l'auteur : « le préciser »). Elle est EN
## TÊTE DE LISTE, une seule fois : c'est une règle de l'écran, pas une étiquette à répéter par lanceur.
const AVIS_DU_REPOS := "La liste se prépare pour le PROCHAIN REPOS : elle prendra effet quand le groupe dormira."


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
##
## ⭐⭐⭐ ET QUAND UNE LISTE ATTEND LE REPOS, ELLE S'AJOUTE À LA SUITE (« → 4/7 au prochain repos ») : c'est
## la seule façon de lire, d'un coup d'œil, ce qui part aujourd'hui ET ce qui partira demain.
static func texte_preparation(perso: FicheEntite) -> String:
	var ligne := "%d/%d préparé(s)" % [perso.get_nb_sorts_memorises(), perso.get_nb_sorts_preparables()]
	if perso.a_une_preparation_en_attente():
		ligne += "  →  %d/%d au prochain repos" % [
			perso.get_nb_sorts_prevus(), perso.get_nb_sorts_preparables()
		]
	return ligne


## Les sorts d'une LISTE qui se préparent à un niveau donné — le pendant de `FicheEntite.get_sorts_memorises`
## pour la liste à venir (la sienne ne regarde que ce qui est préparé aujourd'hui).
static func sorts_du_niveau(liste: Array[FicheCapacite], niveau: int) -> Array[FicheCapacite]:
	var trouves: Array[FicheCapacite] = []
	for cap in liste:
		if cap != null and maxi(1, cap.niveau_slot) == maxi(1, niveau):
			trouves.append(cap)
	return trouves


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
	# ⭐⭐⭐ ON LE DIT UNE FOIS, EN TÊTE : c'est la règle de l'écran, et c'est ce que l'auteur a demandé
	# (« ils ne doivent changer qu'une fois reposé (le préciser) »).
	if not trouves.is_empty():
		var avis := Label.new()
		avis.name = "AvisPreparation"
		avis.text = AVIS_DU_REPOS
		avis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		avis.modulate = COULEUR_INFO
		conteneur.add_child(avis)
	for perso in trouves:
		_ajouter_lanceur(conteneur, perso, sur_geste)
	return not trouves.is_empty()


## Vide un conteneur de ses enfants — le geste que chaque écran refaisait pour lui-même.
static func vider_conteneur(conteneur: Node) -> void:
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()


## Un lanceur : son titre, la liste qui s'appliquera au prochain repos, puis ce qu'il reste à y ajouter.
## ⭐⭐⭐ LA LISTE MONTÉE EST CELLE DU PROCHAIN REPOS (voir FicheEntite.get_preparation_prevue) : tant que rien
## n'attend, c'est celle d'aujourd'hui — l'écran ne montre donc jamais autre chose que ce qui va partir.
static func _ajouter_lanceur(conteneur: Node, perso: FicheEntite, sur_geste: Callable) -> void:
	var titre := Label.new()
	titre.text = "%s — %s" % [perso.nom, texte_preparation(perso)]
	titre.modulate = COULEUR_TITRE
	conteneur.add_child(titre)

	# ⚠️ LA PLACE LIBRE SE LIT SUR LE COMPTE GLOBAL (voir FicheEntite.get_nb_sorts_preparables), JAMAIS
	# sur les emplacements d'un niveau : ce sont deux choses différentes depuis la règle du 9 déc. 2026.
	# Les emplacements disent ce qu'on peut LANCER ; le compte dit ce qu'on peut PRÉPARER.
	var prevue := perso.get_preparation_prevue()
	var reste := perso.get_nb_sorts_preparables() - prevue.size()

	for niveau in niveaux_d_emplacements(perso):
		# 1. CE QUE LA LISTE PORTERA : une ligne par sort, avec de quoi le retirer. ⚠️ Un sort qui vient
		# d'être ajouté le DIT (« à partir du prochain repos ») : il n'est pas encore lançable, et c'est
		# exactement ce qu'un joueur vient vérifier ici.
		for sort in sorts_du_niveau(prevue, niveau):
			var ligne := HBoxContainer.new()

			var nom_sort := Label.new()
			var mention := "" if perso.est_memorise(sort) else "   (à partir du prochain repos)"
			nom_sort.text = "     %s (niv. %d)%s" % [sort.nom, niveau, mention]
			nom_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ligne.add_child(nom_sort)

			var retirer := Button.new()
			retirer.name = "Retirer_%s" % sort.get_identifiant()
			retirer.text = "Retirer"
			retirer.focus_mode = Control.FOCUS_NONE
			retirer.tooltip_text = "%s ne partira plus à partir du prochain repos." % sort.nom
			retirer.pressed.connect(_oublier.bind(perso, sort, sur_geste))
			ligne.add_child(retirer)

			conteneur.add_child(ligne)

		# 2. CE QU'IL RESTE À AJOUTER : les sorts connus de ce niveau qui ne sont PAS dans la liste —
		# ⚠️ c'est la liste elle-même qui les écarte, et non `est_memorise` : un sort qui vient d'être
		# ajouté est déjà dans la liste, donc n'est plus proposé, sans être encore préparé pour autant.
		var a_preparer: Array[FicheCapacite] = []
		for sort in sorts_preparables(perso, niveau):
			if not prevue.has(sort):
				a_preparer.append(sort)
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
			preparer.disabled = reste <= 0
			if reste <= 0:
				preparer.tooltip_text = "Déjà %d sort(s) préparé(s) : retire d'abord un sort." % (
					perso.get_nb_sorts_preparables()
				)
			else:
				preparer.tooltip_text = "%s le préparera pour le prochain repos." % perso.nom
			preparer.pressed.connect(_memoriser.bind(perso, sort, sur_geste))
			rangee.add_child(preparer)

		conteneur.add_child(rangee)


## ⚠️ LE GESTE PASSE PAR LA FICHE, jamais par la liste : c'est `memoriser` qui juge (sort connu, place
## libre). Un refus se DIT — un bouton qui ne fait rien laisse croire à un défaut.
## ⭐⭐ ET CE QUI SE DIT AUSSI, C'EST LE MOMENT : la phrase rappelle que la liste part au prochain repos.
static func _memoriser(perso: FicheEntite, sort: FicheCapacite, sur_geste: Callable) -> void:
	if perso.memoriser(sort):
		_annoncer(sur_geste, "%s prépare %s — ce sera pour après le prochain repos." % [perso.nom, sort.nom])
		return
	_annoncer(sur_geste, "%s ne peut pas préparer %s : ce sort doit être connu, et il faut une place \
libre." % [perso.nom, sort.nom])


static func _oublier(perso: FicheEntite, sort: FicheCapacite, sur_geste: Callable) -> void:
	perso.oublier(sort)
	_annoncer(sur_geste, "%s ne préparera plus %s — à partir du prochain repos." % [perso.nom, sort.nom])


static func _annoncer(sur_geste: Callable, phrase: String) -> void:
	if sur_geste.is_valid():
		sur_geste.call(phrase)
