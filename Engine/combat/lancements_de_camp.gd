class_name LancementsDeCamp
extends RefCounted

## ⭐ LES POUVOIRS QU'ON LANCE HORS COMBAT — au camp du donjon, et depuis la fiche de personnage.
##
## Deux écrans les proposent : la fiche (`PopupFichePerso`, section « sorts de camp ») et le camp du
## donjon (`MenuCamp`, section « Objets utilisables »). La règle vit donc ICI, une seule fois, et les
## deux écrans la lisent : sans ce fichier, chacun porterait sa version des cibles à proposer — et
## une potion soignerait l'équipe d'un côté, une seule personne de l'autre.
##
## ⚠️ RIEN ICI NE SAIT CE QUI EST LANCÉ : un sort préparé et le pouvoir d'une potion empruntent le
## même chemin. C'est l'`objet` qui fait la différence — voir `lancer`.


## ⭐⭐⭐ QUI UN PERSONNAGE PEUT CIBLER HORS COMBAT (règle de l'auteur, 7 déc. 2026) : « il ne peut cibler
## que les membres de son équipe ou lui-même en fonction des sorts (SELF, ALLY, ALL_ALLY) […] s'il ne fait
## partie d'aucune équipe, il ne cible que lui-même ! ».
##
## ⚠️ « SON équipe », et non « l'équipe active » : on cherche l'équipe dont CE personnage est membre — un
## personnage peut être rangé dans une équipe pendant qu'une autre explore. ⚠️ Et sans équipe, il est sa
## propre cible : c'est ce qui lui permet de lire et de lancer ses soins de camp tout seul.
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


## Les cibles, dites EN CLAIR : « toute l'équipe », le nom quand il n'y en a qu'une, ou
## « toute l'équipe (Alys, Ragnar) » — la phrase que la confirmation ci-dessous pose.
static func cibles_en_clair(cibles: Array) -> String:
	var noms := PackedStringArray()
	for cible in cibles:
		if cible is FicheEntite:
			noms.append(cible.nom)
	if noms.size() == 1:
		return noms[0]
	if noms.size() > 1:
		return "toute l'équipe (%s)" % ", ".join(noms)
	return "toute l'équipe"


## ⭐⭐⭐ LA QUESTION AVANT UN GESTE QUI TOUCHE TOUTE L'ÉQUIPE — « Utiliser Potion de soin sur toute l'équipe
## (Alys, Ragnar) ? ». Elle NOMME les personnes concernées : une équipe ne se soigne pas à l'aveugle, et
## c'est le dernier moment où l'on voit qui va recevoir quoi.
##
## ⚠️⚠️ ELLE VIT ICI PARCE QUE DEUX ÉCRANS LA POSENT : le camp du donjon (`MenuCamp`) et la fiche de
## personnage (`PopupFichePerso`). Chacun l'avait écrite de son côté, mot pour mot — seule la règle de
## `cibles_pour` était partagée. Eux seuls connaissent leur TITRE, leur VERBE et ce qui suit la
## confirmation ; tout le reste est ici.
##
## ⚠️ Le dialogue est bâti À CHAQUE FOIS puis libéré : la liste des cibles change d'un sort à l'autre et
## d'un porteur à l'autre — une fenêtre gardée finirait par mentir. `exclusive = false` pour qu'elle
## n'emporte pas l'écran qu'elle recouvre.
##
## `hote` : l'écran qui reçoit la fenêtre. `suite` : ce qui se passe si l'on confirme.
static func confirmer_sur_les_cibles(hote: Node, titre: String, verbe: String, sujet: String,
		cibles: Array, suite: Callable) -> void:
	if hote == null or not suite.is_valid():
		return
	var dialogue := ConfirmationDialog.new()
	dialogue.title = titre
	dialogue.dialog_text = "%s %s sur %s ?" % [verbe, sujet, cibles_en_clair(cibles)]
	dialogue.ok_button_text = verbe
	dialogue.cancel_button_text = "Renoncer"
	dialogue.exclusive = false
	dialogue.confirmed.connect(suite)
	dialogue.confirmed.connect(dialogue.queue_free)
	dialogue.canceled.connect(dialogue.queue_free)
	hote.add_child(dialogue)
	dialogue.popup_centered()


## Les lancements possibles d'une capacité hors combat : un par cible, ou un seul pour toute
## l'équipe. La cible visée est celle que la CAPACITÉ déclare (`FicheCapacite.cible`).
##
## ⚠️ Une capacité OFFENSIVE n'a AUCUNE cible hors combat : appliquer_effet_hors_combat ignore les
## dégâts (il n'y a personne à frapper au camp), donc elle ne figure pas ici — l'écran ne propose
## jamais un bouton qui ne ferait rien.
static func cibles_possibles(cap: FicheCapacite, perso: FicheEntite,
		membres: Array[FicheEntite]) -> Array[Dictionary]:
	var lancements: Array[Dictionary] = []
	if cap == null or perso == null:
		return lancements

	match cap.cible:
		GameConstants.Target.SELF:
			if cap.accepte_l_entite(perso):
				lancements.append({ "libelle": "Lancer sur %s (soi)" % perso.nom, "cibles": [perso] })
		GameConstants.Target.ALL_ALLY:
			# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : seuls les membres de son `targettype` sont
			# proposés. Quand il vaut `ALL` (le défaut), la liste est celle d'avant, sans filtre.
			var compatibles: Array[FicheEntite] = []
			for membre in membres:
				if cap.accepte_l_entite(membre):
					compatibles.append(membre)
			if not compatibles.is_empty():
				# ⭐ Seul à pouvoir en profiter (aucune équipe : voir cibles_pour), le sort ne dit pas
				# « toute l'équipe (1) » — il NOMME la personne, comme tous les autres sorts de la liste.
				var libelle := "Lancer sur toute l'équipe (%d)" % compatibles.size()
				if compatibles.size() == 1:
					libelle = "Lancer sur %s (soi)" % compatibles[0].nom
				lancements.append({ "libelle": libelle, "cibles": compatibles })
		GameConstants.Target.ALLY:
			for membre in membres:
				if not cap.accepte_l_entite(membre):
					continue
				var libelle := "Lancer sur %s" % membre.nom
				if membre == perso:
					libelle += " (soi)"
				lancements.append({ "libelle": libelle, "cibles": [membre] })

	return lancements


## Lance une capacité hors combat, et paie ce qu'elle coûte.
##
## Rend un rapport `{ "succes": bool, "phrases": PackedStringArray, "consomme": bool }` :
##   • `succes`   : faux quand la réserve manque — rien n'est alors appliqué, ni consommé ;
##   • `phrases`  : ce qui s'est réellement passé, une phrase par chose (`appliquer_effet_hors_combat`
##                  les écrit) — c'est au journal de les rassembler, pas à cette fonction ;
##   • `consomme` : vrai quand l'objet a bel et bien quitté le sac.
##
## ⚠️ Un OBJET n'est pas un lanceur : c'est le MOYEN du pouvoir, donc c'est LUI qui paie — sa réserve,
## ou sa disparition — et jamais les réserves du porteur (voir FicheEntite.payer_cout). Et il disparaît
## en servant : un CONSOMMABLE toujours (c'est son TYPE qui le dit, FicheItem.est_consommable), un objet
## à réserve quand elle tombe à zéro et que `detruire_si_vide` le veut bien.
##
## `regles` : les règles de la partie (GameState.get_regles). ⭐ Elles décident QUELS EFFETS la
## capacité produit — le d100 ne les écrit pas dans sa fiche (voir ReglesD100.effets_hors_combat).
## Sans elles (un appel isolé), la fiche parle toute seule : c'est le cas du d20, et celui des tests.
static func lancer(perso: FicheEntite, cap: FicheCapacite, cibles: Array,
		objet: FicheItem = null, regles: ReglesCombat = null) -> Dictionary:
	var rapport := { "succes": false, "phrases": PackedStringArray(), "consomme": false }
	if perso == null or cap == null:
		return rapport

	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : aucune cible compatible veut dire aucun lancement,
	# donc ni parchemin perdu ni coût payé. Le filtre est le même que celui de `cibles_possibles`.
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

	# ⭐⭐⭐ UN PARCHEMIN QU'ON NE MAÎTRISE PAS SE FORCE (règle de l'auteur, 9 déc. 2026 : « si le sort est dans
	# la liste de la classe et que le personnage a le niveau requis pas besoin de jet ; sinon le jet est
	# nécessaire »). ⚠️ LE JET PASSE AVANT TOUT LE RESTE : un échec PERD le parchemin et ne lance rien, donc
	# il n'y a ni coût à payer ni effet à appliquer. Le rapport garde les deux choses séparées : `succes` dit
	# que rien n'est parti, `consomme` que le parchemin y est resté, et `phrases` porte le mot de la règle.
	var tentative := Parchemins.tenter_le_lancement(perso, objet, cap)
	if tentative["jet"]:
		rapport["phrases"].append(str(tentative["phrase"]))
		if not tentative["reussi"]:
			# ⭐⭐⭐ QUI A CONSUMÉ LE PARCHEMIN ? LA RÈGLE, ET ELLE SEULE (voir Parchemins.jet_pour_lancer) :
			# sans le réglage « un parchemin raté survit », il est perdu ; avec, il reste au sac. L'écran
			# recopie donc son verdict au lieu de le supposer.
			rapport["consomme"] = bool(tentative["consomme"])
			rapport["rate_par_le_jet"] = true
			return rapport

	# ⭐⭐⭐ LE COÛT EST PAYÉ PAR LA FICHE — ET, QUAND C'EST UN OBJET QUI SERT LA CAPACITÉ, PAR L'OBJET :
	# sa réserve ou sa disparition, jamais les réserves du porteur, même si la capacité coûte un
	# emplacement de sort. La règle vit dans FicheEntite.payer_cout ; ici on lui donne l'objet sous la
	# main, parce que deux parchemins du même sort sont deux exemplaires, donc deux réserves.
	if not perso.payer_cout(cap, 0, objet):
		return rapport

	var phrases := PackedStringArray()
	# Le pouvoir peut avoir laissé une phrase en se brisant : elle part AVANT le résultat.
	for phrase in perso.vider_messages():
		phrases.append(phrase)

	for cible in cibles_retenues:
		if cible == null:
			continue
		# ⭐ UN MORT NE SE RELÈVE PAS PAR MÉGARDE : viser un corps doit se DÉCLARER, exactement comme
		# en combat (ReglesD20 / ReglesD100 : `cible_les_morts` sur la fiche, ou le P_DEAD du classeur
		# dans ses paramètres d100). Sans ce drapeau, la potion de soin ordinaire ne fait rien pour
		# lui — et surtout ne le ranime pas.
		var etait_mort: bool = not cible.est_vivant()
		if etait_mort and not peut_viser_un_mort(cap, cible):
			continue

		var effets: Array[EffetCapacite] = (
			regles.effets_hors_combat(perso, cible, cap) if regles != null else cap.effets
		)
		for effet in effets:
			# ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT SUIVENT L'EFFET (voir FicheEntite.ajouter_etat) : le niveau du
			# PERSONNAGE qui lance, et l'emplacement qu'il dépense — le camp ne surclasse pas, c'est donc
			# `niveau_d_emplacement_depense(cap)` sans surplus. Un renfort lancé ici porte donc son lanceur, et
			# la levée le retrouvera même après une sauvegarde.
			# ⭐⭐⭐⭐⭐ LE NIVEAU DU LANCEUR PASSE PAR SA PORTE (25 déc. 2026) : un « caster level bonus » fait donc
			# aussi grandir les sorts lancés au camp, comme en combat — et la marque que l'état emporte le dit.
			var phrase: String = cible.appliquer_effet_hors_combat(
					effet, cap.nom, perso.niveau_de_lanceur(), perso.niveau_d_emplacement_depense(cap),
					perso.bonus_de_levee(effet.methode_dispel), cap.niveau_slot)

			if not phrase.is_empty():
				phrases.append(phrase)

		# ⭐ LE RÉVEIL : la cible était à terre et se relève (ses PV sont remontés au-dessus de zéro).
		# C'est ce que font les deux Dew du classeur, et cela se dit.
		if etait_mort and cible.est_vivant():
			phrases.append("%s revient à lui !" % cible.nom)

		# ⭐ LES ÉTATS LEVÉS : la RÈGLE COMPLÈTE vit dans la fiche — sa liste `statuts_soignes`, sa
		# forme ancienne, ses sentinelles (« tout », « tout sauf ce qui appartient aux morts ») et le
		# drapeau le plus large — et elle ne rend que des états RÉELLEMENT portés par la cible (voir
		# FicheCapacite.get_statuts_a_lever). Ici, on les retire et on le dit, rien de plus.
		for statut in cap.get_statuts_a_lever(cible.get_statuts_actifs()):
			cible.retirer_statut(statut)
			phrases.append("%s n'a plus « %s »" % [cible.nom, Statuts.get_nom(statut)])

	rapport["succes"] = true
	rapport["phrases"] = phrases
	if objet != null:
		rapport["consomme"] = perso.epuiser_objet(objet)
	return rapport


## La capacité peut-elle viser un MORT ? C'est la MÊME règle qu'en combat, lue aux mêmes endroits :
## le drapeau de la FICHE (FicheCapacite.cible_les_morts, le P_DEAD du classeur) — que le d20 lit
## aussi (ReglesD20) — ou, pour un pouvoir du d100, celui de ses paramètres
## (ParametresD100.affecte_les_morts, que ReglesD100 consulte en plus).
##
## ⭐⭐⭐⭐⭐ ELLE RÉPOND POUR UN CORPS PRÉCIS QUAND ON LE LUI DONNE (7 janv. 2027 — l'auteur : « attention target
## dead ok pour destroyed et dead mais pas ashes ») : viser les morts ne veut pas dire viser N'IMPORTE QUEL mort.
## Les deux questions se posent donc ENSEMBLE, et c'est cette fonction qui les tient toutes les deux — le clic, la
## surbrillance, le plateau et le camp n'en écrivent aucune :
##   • la CAPACITÉ le déclare-t-elle ? (`cible_les_morts`, ou le bit P_DEAD du classeur) ;
##   • ce CORPS-là s'y prête-t-il encore ? (`FicheEntite.est_atteignable_par` : « Cendres » non, sauf pour qui les
##     lève — « * » de la SolDew, ou l'état nommé).
## ⚠️ Sans cible — l'appel d'un essai, ou une question générale sur la capacité — la seconde réponse est « oui » :
## c'est volontaire, sinon un écran qui n'a pas encore de cible ne saurait rien de la première question.
static func peut_viser_un_mort(cap: FicheCapacite, cible: FicheEntite = null) -> bool:
	if cap == null:
		return false
	if cible != null and not cible.est_atteignable_par(cap):
		return false
	if cap.cible_les_morts:
		return true
	return cap.parametres_d100 != null and cap.parametres_d100.affecte_les_morts
