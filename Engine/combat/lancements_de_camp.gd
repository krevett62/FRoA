class_name LancementsDeCamp
extends RefCounted

## Pouvoirs lancés hors combat : au camp du donjon et depuis la fiche de personnage.
##
## Deux écrans les proposent : la fiche (`PopupFichePerso`, section « sorts de camp ») et le camp du
## donjon (`MenuCamp`, section « Objets utilisables »). La règle vit ici, une seule fois, pour que
## les deux écrans proposent les mêmes cibles.
##
## Rien ici ne sait ce qui est lancé : un sort préparé et le pouvoir d'une potion empruntent le même
## chemin, c'est l'`objet` qui fait la différence — voir `lancer`.


## Cibles hors combat d'un personnage : les membres de son équipe, selon SELF, ALLY et ALL_ALLY.
##
## C'est SON équipe, pas l'équipe active : on cherche celle dont ce personnage est membre, car un
## personnage peut être rangé dans une équipe pendant qu'une autre explore. Sans équipe, il est sa
## propre cible.
static func cibles_pour(perso: FicheEntite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	if perso == null:
		return cibles
	for equipe in GameState.equipes:
		if equipe != null and equipe.membres.has(perso):
			for membre in equipe.membres:
				if membre != null:
					cibles.append(membre)
			return cibles
	cibles.append(perso)
	return cibles


## Les cibles en clair : « toute l'équipe », le nom quand il n'y en a qu'une, ou
## « toute l'équipe (Alys, Ragnar) ».
static func cibles_en_clair(cibles: Array) -> String:
	var noms := PackedStringArray()
	for cible in cibles:
		if cible is FicheEntite:
			noms.append(cible.nom)
	if noms.size() == 1:
		return noms[0]
	if noms.size() > 1:
		return Traduction.texte("LANCEMENT_CAMP_CIBLES_EN_CLAIR_TEXT") % ", ".join(noms)
	return Traduction.texte("LANCEMENT_CAMP_CIBLES_EN_CLAIR_TEXT_2")


## Question posée avant un geste qui touche toute l'équipe — « Utiliser Potion de soin sur toute
## l'équipe (Alys, Ragnar) ? ». Elle nomme les personnes concernées.
##
## Partagée par le camp du donjon (`MenuCamp`) et la fiche de personnage (`PopupFichePerso`) : eux
## seuls connaissent leur titre, leur verbe et ce qui suit la confirmation.
##
## Le dialogue est bâti à chaque fois puis libéré : la liste des cibles change d'un sort à l'autre.
## `exclusive = false` pour qu'il n'emporte pas l'écran qu'il recouvre.
##
## `hote` : l'écran qui reçoit la fenêtre. `suite` : ce qui se passe si l'on confirme.
static func confirmer_sur_les_cibles(hote: Node, titre: String, verbe: String, sujet: String,
		cibles: Array, suite: Callable) -> void:
	if hote == null or not suite.is_valid():
		return
	var dialogue := ConfirmationDialog.new()
	dialogue.title = titre
	dialogue.dialog_text = Traduction.texte("LANCEMENT_CAMP_CONFIRMER_SUR_LES_CIBLES_TEXT") % [verbe, sujet, cibles_en_clair(cibles)]
	dialogue.ok_button_text = verbe
	dialogue.cancel_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue.exclusive = false
	dialogue.confirmed.connect(suite)
	dialogue.confirmed.connect(dialogue.queue_free)
	dialogue.canceled.connect(dialogue.queue_free)
	hote.add_child(dialogue)
	dialogue.popup_centered()


## Lancements possibles d'une capacité hors combat : un par cible, ou un seul pour toute l'équipe.
## La cible visée est celle que la capacité déclare (`FicheCapacite.cible`).
##
## Une capacité offensive n'a aucune cible hors combat (`appliquer_effet_hors_combat` ignore les
## dégâts), donc elle ne figure pas ici.
static func cibles_possibles(cap: FicheCapacite, perso: FicheEntite,
		membres: Array[FicheEntite]) -> Array[Dictionary]:
	var lancements: Array[Dictionary] = []
	if cap == null or perso == null:
		return lancements

	match cap.cible:
		GameConstants.Target.SELF:
			if cap.accepte_l_entite(perso):
				lancements.append({ "libelle": Traduction.texte("LANCEMENT_CAMP_CIBLES_POSSIBLES_TEXT") % perso.nom, "cibles": [perso] })
		GameConstants.Target.ALL_ALLY:
			# Seuls les membres du `targettype` de la capacité sont proposés ; `ALL` (le défaut) ne
			# filtre rien.
			var compatibles: Array[FicheEntite] = []
			for membre in membres:
				if cap.accepte_l_entite(membre):
					compatibles.append(membre)
			if not compatibles.is_empty():
				# Seul à pouvoir en profiter (aucune équipe : voir cibles_pour), le libellé nomme la
				# personne au lieu de dire « toute l'équipe (1) ».
				var libelle := Traduction.texte("LANCEMENT_CAMP_CIBLES_POSSIBLES_TEXT_EMPTY") % compatibles.size()
				if compatibles.size() == 1:
					libelle = Traduction.texte("LANCEMENT_CAMP_CIBLES_POSSIBLES_TEXT") % compatibles[0].nom
				lancements.append({ "libelle": libelle, "cibles": compatibles })
		GameConstants.Target.ALLY:
			for membre in membres:
				if not cap.accepte_l_entite(membre):
					continue
				var libelle := Traduction.texte("LANCEMENT_CAMP_CIBLES_POSSIBLES_TEXT_LANCER") % membre.nom
				if membre == perso:
					libelle += Traduction.texte("LANCEMENT_CAMP_CIBLES_POSSIBLES_TEXT_NOTE")
				lancements.append({ "libelle": libelle, "cibles": [membre] })

	return lancements


## Lance une capacité hors combat et paie ce qu'elle coûte.
##
## Rend un rapport `{ "succes": bool, "phrases": PackedStringArray, "consomme": bool }` :
##   • `succes`   : faux quand la réserve manque — rien n'est alors appliqué, ni consommé ;
##   • `phrases`  : une phrase par effet appliqué (`appliquer_effet_hors_combat` les écrit), à
##                  rassembler par le journal ;
##   • `consomme` : vrai quand l'objet a quitté le sac.
##
## Un objet n'est pas un lanceur mais le moyen du pouvoir : c'est lui qui paie — sa réserve ou sa
## disparition — jamais les réserves du porteur (voir FicheEntite.payer_cout). Il disparaît en servant
## s'il est CONSOMMABLE (`FicheItem.est_consommable`), ou quand sa réserve tombe à zéro et que
## `detruire_si_vide` le veut bien.
##
## `regles` : les règles de la partie (`GameState.get_regles`) ; elles décident des effets produits
## (voir ReglesD100.effets_hors_combat). Sans elles, la fiche parle seule (d20).
static func lancer(perso: FicheEntite, cap: FicheCapacite, cibles: Array,
		objet: FicheItem = null, regles: ReglesCombat = null) -> Dictionary:
	var rapport := { "succes": false, "phrases": PackedStringArray(), "consomme": false }
	if perso == null or cap == null:
		return rapport

	# Aucune cible compatible veut dire aucun lancement : ni parchemin perdu ni coût payé. Même
	# filtre que `cibles_possibles`.
	var cibles_retenues: Array[FicheEntite] = []
	if cap.targettype == GameConstants.TypeEntite.ALL:
		for cible in cibles:
			if cible is FicheEntite:
				cibles_retenues.append(cible)
	else:
		for cible in cibles:
			if cible is FicheEntite and cap.accepte_l_entite(cible):
				cibles_retenues.append(cible)
		if cibles_retenues.is_empty() and not cibles.is_empty():
			return rapport

	# Un parchemin non maîtrisé se force : le jet passe avant tout le reste. Un échec perd le parchemin
	# et ne lance rien, donc ni coût payé ni effet appliqué. Le rapport sépare les deux : `succes` dit
	# que rien n'est parti, `consomme` que le parchemin y est resté, `phrases` porte le mot de la règle.
	var tentative := Parchemins.tenter_le_lancement(perso, objet, cap)
	if tentative["jet"]:
		rapport["phrases"].append(str(tentative["phrase"]))
		if not tentative["reussi"]:
			# Qui a consommé le parchemin ? La règle seule (voir Parchemins.jet_pour_lancer) : sans le
			# réglage « un parchemin raté survit », il est perdu ; avec, il reste au sac.
			rapport["consomme"] = bool(tentative["consomme"])
			rapport["rate_par_le_jet"] = true
			return rapport

	# Le coût est payé par la fiche, et par l'objet quand c'est lui qui sert la capacité : sa réserve
	# ou sa disparition, jamais les réserves du porteur (voir FicheEntite.payer_cout). L'objet est
	# passé ici parce que deux parchemins du même sort sont deux exemplaires, donc deux réserves.
	if not perso.payer_cout(cap, 0, objet):
		return rapport

	var phrases := PackedStringArray()
	# Une phrase laissée par un objet qui se brise part avant le résultat.
	for phrase in perso.vider_messages():
		phrases.append(phrase)

	for cible in cibles_retenues:
		if cible == null:
			continue
		# Viser un corps doit se déclarer, comme en combat (ReglesD20 / ReglesD100 : `cible_les_morts`
		# sur la fiche, ou le P_DEAD du classeur). Sans ce drapeau, un soin ne le ranime pas.
		var etait_mort: bool = not cible.est_vivant()
		if etait_mort and not peut_viser_un_mort(cap, cible):
			continue

		var effets: Array[EffetCapacite] = (
			regles.effets_hors_combat(perso, cible, cap) if regles != null else cap.effets
		)
		for effet in effets:
			# Les deux marques du lancement suivent l'effet (voir FicheEntite.ajouter_etat) : le niveau du
			# personnage qui lance, via `niveau_de_lanceur()` — un bonus monte donc aussi les sorts de
			# camp — et l'emplacement dépensé, sans surplus au camp. La levée retrouve le lanceur même
			# après une sauvegarde.
			var phrase: String = cible.appliquer_effet_hors_combat(
					effet, cap.nom, perso.niveau_de_lanceur(), perso.niveau_d_emplacement_depense(cap),
					perso.bonus_de_levee(effet.methode_dispel), cap.niveau_slot)

			if not phrase.is_empty():
				phrases.append(phrase)

		# Le réveil : la cible était à terre et ses PV sont remontés au-dessus de zéro.
		if etait_mort and cible.est_vivant():
			phrases.append(Traduction.texte("LANCEMENT_CAMP_LANCER_TEXT_VIVANT") % cible.nom)

		# Les états levés : la règle complète vit dans la fiche (voir FicheCapacite.get_statuts_a_lever),
		# qui ne rend que des états réellement portés par la cible. Ici, on les retire et on le dit.
		for statut in cap.get_statuts_a_lever(cible.get_statuts_actifs()):
			cible.retirer_statut(statut)
			phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT") % [cible.nom, Statuts.get_nom(statut)])

	rapport["succes"] = true
	rapport["phrases"] = phrases
	# Le SON DE LANCEMENT de la capacité (voir `FicheCapacite.son`, sinon le générique de la configuration), le même
	# qu'en combat : un sort lancé au camp ou depuis la fiche sonne comme en bataille.
	Son.jouer_le_son_de_cast(cap)
	if objet != null:
		rapport["consomme"] = perso.epuiser_objet(objet)
	return rapport


## La capacité peut-elle viser un mort ? Même règle qu'en combat, lue aux mêmes endroits : le drapeau
## de la fiche (FicheCapacite.cible_les_morts, le P_DEAD du classeur), que le d20 lit aussi (ReglesD20),
## ou pour un pouvoir du d100 celui de ses paramètres (ParametresD100.affecte_les_morts, que
## ReglesD100 consulte en plus).
##
## Avec une cible, elle répond aussi pour ce corps précis — viser les morts n'autorise pas n'importe
## quel mort, et cette fonction tient les deux questions ensemble :
##   • la capacité le déclare-t-elle ? (`cible_les_morts`, ou le bit P_DEAD du classeur) ;
##   • ce corps-là s'y prête-t-il ? (`FicheEntite.est_atteignable_par` : « Cendres » non, sauf pour qui
##     les lève).
## Sans cible, la seconde réponse est « oui » : un écran qui n'a pas encore de cible sait ainsi lire la
## première.
static func peut_viser_un_mort(cap: FicheCapacite, cible: FicheEntite = null) -> bool:
	if cap == null:
		return false
	if cible != null and not cible.est_atteignable_par(cap):
		return false
	if cap.cible_les_morts:
		return true
	return cap.parametres_d100 != null and cap.parametres_d100.affecte_les_morts
