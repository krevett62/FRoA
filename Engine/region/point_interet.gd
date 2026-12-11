class_name PointInteret

## LE POINT D'INTÉRÊT (le type `SITE`) : ce qu'on fait d'un lieu qui n'est qu'une icône sur la carte.
##
## Un lieu de ce type ne demande AUCUNE règle nouvelle pour exister : ses effets sont ceux d'un placeable
## (« le geste du lieu », `FicheSite.geste`, appliqué par `ApplicationEffets`), son combat est une
## `TableDonjon`, son écran est un chemin de scène, et sa répétition est bornée par `usage_unique` /
## `usage_delai_minutes`. Ce module ne fait que RELIER ces morceaux.
##
## CONTRAT, le même que `Usage` et `Fouille` : il ne RETIENT rien. L'heure du dernier usage vit dans
## `GameState.usages_sites`, et c'est elle qui part avec la sauvegarde.
##
## ⚠️ LA QUESTION (« L'eau est glacée. Y puiser ? ») N'EST PAS ICI : c'est un geste d'ÉCRAN. La carte la
## pose, et le joueur peut renoncer — exactement comme le combat de route y est « proposé, jamais imposé ».

## Ce lieu a-t-il quelque chose à offrir ? (un écran, un texte, un geste, une rencontre)
## ⚠️ C'est ce que lit la carte pour ne pas ouvrir un bouton qui ne ferait rien.
static func est_utile(site: FicheSite) -> bool:
	if site == null:
		return false
	return (
		not site.ecran.strip_edges().is_empty()
		or not site.texte_action.strip_edges().is_empty()
		or site.geste != null
		or site.rencontre != null
		or not site.gain.is_empty()
		or site.a_un_gain_aleatoire()
		# ⭐ UN LIEU QUI NE FAIT QUE DEMANDER UNE ÉPREUVE EST UTILE AUSSI : c'est même tout ce qu'il fait
		# (voir FicheSite.a_un_test) — sans quoi son bouton ne s'ouvrirait jamais.
		or site.a_un_test()
	)


## Peut-on y revenir maintenant ? Un lieu sans borne de répétition l'est toujours ; un lieu jamais touché
## aussi.
## ⚠️ LA COMPARAISON ELLE-MÊME EST DANS `Usage` (voir `Usage.est_disponible_avec`) : la même règle sert aux
## placeables et aux points d'intérêt, parce qu'elle est la même — elle n'est pas réécrite ici.
static func est_disponible(site: FicheSite) -> bool:
	if site == null:
		return false
	# ⭐⭐⭐ UN LIEU ÉTEINT PAR UN ÉCHEC NE L'EST PLUS, quelle que soit sa borne d'usage (voir
	# FicheSite.echec_desactive_le_site) : c'est cette porte-ci qui décide, et c'est la seule.
	if est_desactive(site):
		return false
	return Usage.est_disponible_avec(
		site.usage_unique,
		site.usage_delai_minutes,
		GameState.get_dernier_usage_du_site(site.id),
		GameState.get_minutes_de_jeu()
	)


## Ce qui se dit quand on ne peut plus rien y faire : c'est ce que la carte affiche au survol. L'épuisement
## se LIT donc là — et « épuisé » ne veut pas dire « effacé » : le lieu reste sur la carte, il raconte.
## ⚠️⚠️ TANT QU'ON PEUT Y ALLER, IL N'Y A RIEN À DIRE — défaut trouvé par le test de cette suite : sans ce
## premier garde, un lieu unique annonçait « vous avez déjà pris tout » AVANT même qu'on y touche (il lisait
## sa fiche, alors que la question est celle de la PARTIE).
static func get_texte_indisponible(site: FicheSite) -> String:
	if site == null or est_disponible(site):
		return ""
	# ⭐ L'ÉPREUVE RATÉE SE DIT AVANT L'USAGE : un lieu éteint par un échec n'a pas été « déjà pris », il a été
	# manqué — et le joueur doit comprendre que revenir n'y changerait rien.
	if est_desactive(site):
		return "Vous avez échoué ici : ce lieu ne donnera plus rien."
	if site.usage_unique:
		return "Vous avez déjà pris tout ce qu'il y avait ici."
	var attente := get_texte_attente(site)
	if attente.is_empty():
		return ""
	return "Il faudra attendre %s avant de pouvoir y revenir." % attente


## Le temps qui reste avant de pouvoir y revenir, écrit comme on le dirait — « 2 j 4 h », « 3 h 20 »,
## « 25 min ». Vide quand on peut y aller tout de suite (ou quand c'est terminé pour de bon).
static func get_texte_attente(site: FicheSite) -> String:
	if site == null:
		return ""
	var minutes := Usage.minutes_restantes_avec(
		site.usage_unique,
		site.usage_delai_minutes,
		GameState.get_dernier_usage_du_site(site.id),
		GameState.get_minutes_de_jeu()
	)
	return get_texte_de_minutes(minutes)


## Des minutes écrites POUR UN JOUEUR : « 2 j 4 h », « 3 h 20 », « 25 min ». Zéro minute = rien à dire.
static func get_texte_de_minutes(minutes: float) -> String:
	var restant := int(ceilf(minutes))
	if restant <= 0:
		return ""
	if restant >= 24 * 60:
		var jours := restant / (24 * 60)
		var heures := (restant % (24 * 60)) / 60
		if heures > 0:
			return "%d j %d h" % [jours, heures]
		return "%d j" % jours
	if restant >= 60:
		return "%d h %02d" % [restant / 60, restant % 60]
	return "%d min" % restant


## AGIR : le geste du lieu — les effets d'un placeable, appliqués par `ApplicationEffets`, donc exactement
## comme un autel de donjon — et les phrases à raconter.
## ⚠️ Ce module ne pose AUCUNE question et ne marque RIEN : c'est l'ÉCRAN qui décide de l'ordre. Il demande
## (si le lieu a un texte), il appelle ceci, puis il inscrit l'usage (voir `marquer_usage`).
## ⭐⭐ IL REND LE MÊME DICTIONNAIRE DE RETOUR QU'UN ÉVÉNEMENT DE ROUTE — `logs`, `ressources`, `or`,
## `objets` (voir `Voyage.appliquer_un_gain`) : l'écran l'applique donc avec la MÊME fonction que les
## événements, et une récolte se raconte exactement comme une trouvaille de chemin.
## ⚠️ IL FAIT LE GESTE, ET RIEN DE PLUS : le GAIN est à part (voir `donner_le_gain`), parce que les deux
## n'arrivent pas toujours au même moment — un lieu dont la résolution est un combat ne donne son butin
## qu'après la victoire.
static func agir(site: FicheSite, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"logs": [] as Array[String],
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
	}
	if site == null:
		return retour
	if site.geste != null:
		var logs: Array[String] = retour["logs"]
		for phrase in Usage.utiliser(site.geste, membres, regles):
			logs.append(phrase)
	return retour


## LE GAIN DU LIEU, SEUL — dans le même dictionnaire de retour que `agir`, et par la MÊME règle que les
## événements de route (`Voyage.appliquer_un_gain`, qui sait lire un gain ou une LISTE de gains).
## ⚠️ Séparé de `agir` pour une raison de CALENDRIER, pas de goût : le gain d'un lieu à combat se ramasse
## après la victoire (voir `est_consomme_au_geste`), et c'est l'écran qui sait quand.
##
## ⭐⭐ DEUX LISTES, ET ELLES SE CUMULENT (demande de l'auteur, 10 déc. 2026) :
##   • `gain` — la récompense FIXE, donnée à chaque fois (une tombe donne toujours ses pierres) ;
##   • `table_de_gain` — la liste ALÉATOIRE, tirée selon `chance_de_gain` et `tirages_de_gain`, dans la même
##     règle pondérée que tout le projet (`TableDonjon.tirer_entree_ponderee`) : un poids nul ne sort jamais.
## ⚠️ La chance se lit ICI et non dans un tirage de butin : un gain de lieu n'est pas un coffre (il donne des
## ressources du camp, de l'or ou des objets, et c'est `Voyage.appliquer_un_gain` qui sait l'appliquer).
static func donner_le_gain(site: FicheSite) -> Dictionary:
	var retour := {
		"logs": [] as Array[String],
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
	}
	if site == null:
		return retour
	if not site.gain.is_empty():
		Voyage.appliquer_un_gain(site.gain, retour)
	var tirables := site.get_gains_tirables()
	if tirables.is_empty():
		return retour
	if DiceUtils.get_value("1d100") > site.chance_de_gain:
		return retour
	var tirages := maxi(0, DiceUtils.get_value(site.tirages_de_gain))
	for _tirage in range(tirages):
		Voyage.appliquer_un_gain(TableDonjon.tirer_entree_ponderee(tirables), retour)
	return retour


## ⭐⭐⭐ QUAND UN LIEU EST-IL CONSOMMÉ ? La RÈGLE est ici, et l'écran la suit — parce que ce n'est pas une
## affaire de présentation : c'est ce qui décide si le joueur peut revenir.
##
## Décision de l'auteur, 7 déc. 2026 : « je pense qu'il faut le consommer à la résolution (exemple une tombe
## qu'on ne fouille pas de suite par peur du combat puis sur laquelle on revient) ».
##
## ⭐⭐⭐ ET LE 7 DÉC. 2026, L'AUTEUR A TRANCHÉ LA QUESTION DU BUTIN : « je trouve plus logique d'avoir le
## combat avant le butin ». Un lieu qui a un COMBAT n'est donc PLUS consommé au geste : son combat est son
## épreuve, et ce qu'il donne (son `gain`) se ramasse APRÈS, une fois le combat GAGNÉ. Fuir ou perdre ne
## consomme RIEN : on peut revenir, et refaire le lieu.
##
## ⭐ LA RÈGLE TIENT DONC EN UNE QUESTION — y a-t-il un combat ?
##   • NON ⇒ le lieu a donné ce qu'il avait dès qu'on l'a touché (un filon qu'on extrait, une stèle qu'on
##           lit, une auberge qu'on ouvre) : consommé AU GESTE ;
##   • OUI ⇒ consommé quand le combat est GAGNÉ, et c'est à ce moment-là que son gain se ramasse (voir
##           worldmap._livrer_le_butin_attendu).
static func est_consomme_au_geste(site: FicheSite) -> bool:
	if site == null:
		return false
	return site.rencontre == null


## INSCRIRE L'USAGE DANS LA PARTIE : l'heure du geste, en minutes de jeu. C'est ce qui rend `usage_unique`
## et `usage_delai_minutes` effectifs — et, comme tout ce qui vit dans `GameState`, ce qui part avec la
## sauvegarde.
## ⚠️ ON L'INSCRIT QUAND LE LIEU A ÉTÉ VÉCU, jamais à la simple visite : c'est `est_consomme_au_geste` qui dit
## si c'est maintenant ou à la résolution d'un combat (voir au-dessus).
static func marquer_usage(site: FicheSite) -> void:
	if site == null or site.id.strip_edges().is_empty():
		return
	GameState.usages_sites[site.id] = GameState.get_minutes_de_jeu()
	# ⭐ LA QUÊTE : ce lieu vient de servir — la cible et le lieu sont le même identifiant (voir
	# `Quetes.signaler`) : « utiliser N fois l'autel de X ».
	Quetes.signaler(int(GameConstants.TypeObjectif.UTILISER), site.id, 1.0, site.id)


## ==============================================================================
## L'ÉPREUVE DU LIEU
## ==============================================================================

## ⭐⭐⭐ ÉTEINDRE UN LIEU POUR DE BON — c'est l'ÉCHEC d'une épreuve qui l'a voulu (`FicheSite
## .echec_desactive_le_site`), et l'état part dans la partie (`GameState.sites_desactives`).
## ⚠️ Le lieu RESTE sur la carte : « épuisé » ne veut pas dire « effacé » (voir get_texte_indisponible).
static func desactiver(site: FicheSite) -> void:
	if site == null:
		return
	GameState.desactiver_le_site(site.id)


## LE LIEU A-T-IL ÉTÉ ÉTEINT PAR UN ÉCHEC ? C'est cette question que `est_disponible` pose en premier, et le
## survol de la carte la raconte. Faux pour un lieu inconnu.
static func est_desactive(site: FicheSite) -> bool:
	if site == null:
		return false
	return GameState.est_site_desactive(site.id)


## LE JET DE L'ÉPREUVE, ET RIEN D'AUTRE : la COMPÉTENCE si le lieu en règle une, sinon la CARACTÉRISTIQUE
## (voir FicheSite.a_un_test, qui est la règle du « laquelle des deux »).
##
## ⚠️ LE DÉ EST JETÉ PAR LE SYSTÈME (voir ReglesCombat.resoudre_competence / resoudre_caracteristique) : ici on
## ne fait que choisir lequel des deux appels, et un lieu qui ne règle aucune épreuve rend null.
static func get_resultat_du_test(
	site: FicheSite, perso: FicheEntite, regles: ReglesCombat
) -> ResultatCompetence:
	if site == null or perso == null or regles == null or not site.a_un_test():
		return null
	if not site.competence.strip_edges().is_empty():
		return regles.resoudre_competence(perso, site.competence, site.difficulte)
	return regles.resoudre_caracteristique(perso, site.caracteristique, site.difficulte)


## ⭐⭐ QUI L'ÉCHEC ATTEINT — la liste passée à `Voyage.appliquer_evenement`, et jamais vide.
##
##   • à `false` (le défaut) : LE SEUL PERSONNAGE QUI A TENTÉ. L'auteur : « on subit un peu de fatigue ou de
##     faibles dégâts sur la personne qui a effectué le test (laisser le choix ici plutôt que de tester
##     uniquement le meilleur !) » ;
##   • à `true` : TOUTE L'ÉQUIPE ACTIVE — « parfois il peut aussi déclencher une conséquence pour tous c'est
##     bien d'avoir l'option ». ⭐ C'est alors la `cible` de l'événement (ALL / ALLY) qui trie, DANS la troupe,
##     qui est touché : la même règle que sur la route (`Voyage.get_cibles`), pas une de plus.
##
## ⚠️⚠️ SANS ÉQUIPE ACTIVE, ON RETOMBE SUR CELUI QUI A TENTÉ : une liste de cibles vide ne déclencherait rien du
## tout, et un test qui monte son personnage sans troupe doit continuer de mesurer quelque chose.
static func get_cibles_de_l_echec(site: FicheSite, perso: FicheEntite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	if site != null and site.echec_affecte_equipe and GameState.equipe_active != null:
		# ⚠️ ON RECOPIE LA LISTE au lieu de la passer telle quelle : `appliquer_evenement` reçoit ainsi une
		# liste à nous, et personne ne peut modifier celle de l'équipe par effet de bord.
		for membre in GameState.equipe_active.membres:
			if membre != null:
				cibles.append(membre)
	if cibles.is_empty() and perso != null:
		cibles.append(perso)
	return cibles


## ⭐⭐⭐ L'ÉPREUVE DU LIEU, TENTÉE PAR UN PERSONNAGE CHOISI — la demande de l'auteur (10 déc. 2026) : « Répondre
## oui à la question testera la capacité ou la compétence réglée -> réussite on résoud le site comme prévu /
## échec -> on insère un évènement d'échec et un bool "désactive le site" ».
##
## Rend le MÊME dictionnaire que `agir` et `donner_le_gain` — `logs`, `ressources`, `or`, `objets` — pour que
## l'écran l'applique avec sa porte unique (`worldmap._appliquer_un_retour`), plus ce que l'épreuve ajoute :
##   • "reussi"  : vrai si le test est passé. ⚠️ L'APPELANT NE RÉSOUT LE LIEU QUE DANS CE CAS (geste, gains,
##                 combat) — c'est lui qui enchaîne, comme il le fait déjà pour un lieu sans épreuve ;
##   • "jet"     : le `ResultatCompetence` du système, pour que la ligne du journal dise le dé et la marge ;
##   • "rencontre" / "surprise_possible" / "statut_du_combat" : ce qu'un événement d'ÉCHEC peut déclencher —
##                 même vocabulaire que la route, même application par l'écran.
##
## ⚠️⚠️ L'ÉCHEC TOMBE SUR LE SEUL PERSONNAGE QUI A TENTÉ, et jamais sur la troupe : c'est
## `Voyage.appliquer_evenement` appelé sur une liste d'un seul membre. L'auteur l'a dit ainsi : « on subit un
## peu de fatigue ou de faibles dégâts sur la personne qui a effectué le test (laisser le choix ici plutôt que
## de tester uniquement le meilleur !) ».
## ⭐ SAUF si la fiche demande le contraire : `echec_affecte_equipe` envoie alors l'événement à TOUTE la troupe
## (voir `get_cibles_de_l_echec`) — « parfois il peut aussi déclencher une conséquence pour tous ».
##
## ⚠️ ET LE LIEU NE SE FERME QUE SI SA FICHE LE DIT : « cela ne "désactive" pas le site on peut retenter, seule
## la réussite + la résolution du combat désactive le site » (l'auteur, sur sa tombe).
static func tester(site: FicheSite, perso: FicheEntite, regles: ReglesCombat) -> Dictionary:
	var retour := {
		"reussi": false,
		"jet": null,
		"logs": [] as Array[String],
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
		"rencontre": null,
		"surprise_possible": true,
		"statut_du_combat": "",
	}
	if site == null or perso == null or regles == null or not site.a_un_test():
		return retour

	var logs: Array[String] = retour["logs"]
	var jet := get_resultat_du_test(site, perso, regles)
	retour["jet"] = jet
	if jet == null or not jet.valide:
		return retour
	# La ligne du test : « Ragnar : Force réussie (d20 14 + FOR +1 = 15 contre 12) ».
	logs.append("%s : %s" % [perso.nom, jet.get_texte(site.get_nom_du_test())])
	retour["reussi"] = jet.reussi
	if jet.reussi:
		return retour

	# --- L'ÉCHEC ---
	if site.echec_desactive_le_site:
		desactiver(site)
		logs.append("Ce lieu ne donnera plus rien : l'épreuve l'a brisé.")
	if site.evenement_echec == null:
		return retour
	# ⚠️ UNE LISTE DE CIBLES, JAMAIS VIDE : celui qui a tenté tout seul (le défaut), ou la troupe entière quand
	# la fiche le demande.
	var cibles := get_cibles_de_l_echec(site, perso)
	var evenement := Voyage.appliquer_evenement(site.evenement_echec, cibles)
	for ligne in evenement["logs"]:
		logs.append(ligne)
	# ⚠️ UN ÉVÉNEMENT NE PORTE PAS DE RESSOURCES : « ressources » est le vocabulaire des GAINS (voir
	# Voyage.appliquer_un_gain) — un événement donne de l'or, des objets, un état, un combat. On ne recopie donc
	# que ce qu'il a vraiment, et par `.get` : une clé absente ne doit JAMAIS faire échouer une épreuve.
	retour["or"] = int(retour["or"]) + int(evenement.get("or", 0))
	for objet in evenement.get("objets", []):
		retour["objets"].append(objet)
	retour["rencontre"] = evenement.get("rencontre", null)
	retour["surprise_possible"] = bool(evenement.get("surprise_possible", true))
	retour["statut_du_combat"] = str(evenement.get("statut_du_combat", ""))
	return retour
