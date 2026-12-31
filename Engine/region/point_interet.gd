class_name PointInteret

## Le point d'intérêt (le type `SITE`) : ce qu'on fait d'un lieu qui n'est qu'une icône sur la carte.
##
## Ses effets sont ceux d'un placeable (« le geste du lieu », `FicheSite.geste`, appliqué par
## `ApplicationEffets`), son combat est une `FicheRencontre`, son écran est un chemin de scène, et sa répétition
## est bornée par `usage_unique` / `usage_delai_minutes`.
##
## Contrat, le même que `Usage` et `Fouille` : il ne RETIENT rien. L'heure du dernier usage vit dans
## `GameState.usages_sites`, et c'est elle qui part avec la sauvegarde. La question posée au joueur
## (« L'eau est glacée. Y puiser ? ») est un geste d'ÉCRAN, pas ce module.

## Ce lieu a-t-il quelque chose à offrir (un écran, un texte, un geste, une rencontre) ? C'est ce que lit la
## carte pour ne pas ouvrir un bouton qui ne ferait rien.
static func est_utile(site: FicheSite) -> bool:
	if site == null:
		return false
	return (
		not site.ecran.strip_edges().is_empty()
		or not site.texte_action.strip_edges().is_empty()
		or site.geste != null
		or site.evenement_reussite != null
		or site.rencontre != null
		or not site.gain.is_empty()
		or site.a_un_gain_aleatoire()
		# Un lieu qui ne fait que demander une ÉPREUVE est utile aussi (voir FicheSite.a_un_test) : sans
		# cela, son bouton ne s'ouvrirait jamais.
		or site.a_un_test()
	)


## Peut-on y revenir maintenant ? Un lieu sans borne de répétition, ou jamais touché, l'est toujours.
## La comparaison elle-même est dans `Usage` (voir `Usage.est_disponible_avec`), partagée avec les placeables.
static func est_disponible(site: FicheSite) -> bool:
	if site == null:
		return false
	# Un lieu éteint par un échec ne l'est plus, quelle que soit sa borne d'usage (voir
	# FicheSite.echec_desactive_le_site) : c'est cette porte-ci qui décide.
	if est_desactive(site):
		return false
	return Usage.est_disponible_avec(
		site.usage_unique,
		site.usage_delai_minutes,
		GameState.get_dernier_usage_du_site(site.id),
		GameState.get_minutes_de_jeu()
	)


## Ce qui se dit quand on ne peut plus rien y faire : ce que la carte affiche au survol. « Épuisé » ne veut
## pas dire « effacé » : le lieu reste sur la carte, il raconte.
## Tant qu'on peut y aller, il n'y a rien à dire : sans ce premier garde, un lieu unique annoncerait « déjà
## pris » avant même qu'on y touche.
static func get_texte_indisponible(site: FicheSite) -> String:
	if site == null or est_disponible(site):
		return ""
	# L'épreuve ratée se dit avant l'usage : un lieu éteint par un échec a été manqué, pas « déjà pris ».
	if est_desactive(site):
		return Traduction.texte("INTERET_TEXTE_INDISPONIBLE_TEXT_DESACTIVE")
	if site.usage_unique:
		return Traduction.texte("INTERET_TEXTE_INDISPONIBLE_TEXT_AVEZ_DEJA")
	var attente := get_texte_attente(site)
	if attente.is_empty():
		return ""
	return Traduction.texte("INTERET_TEXTE_INDISPONIBLE_TEXT_FAUDRA_ATTENDRE") % attente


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
			return Traduction.texte("COMMON_DUREE_JOURS_HEURES_TEXT") % [jours, heures]
		return Traduction.texte("COMMON_DUREE_JOURS_TEXT") % jours
	if restant >= 60:
		return Traduction.texte("COMMON_DUREE_HEURES_MINUTES_TEXT") % [restant / 60, restant % 60]
	return Traduction.texte("INTERET_TEXTE_DE_MINUTES_TEXT") % restant


## Agit : le geste du lieu, ses effets appliqués par `ApplicationEffets` comme un autel de donjon.
##
## Ce module ne pose aucune question et ne marque rien : l'écran décide de l'ordre (demander si le lieu a un
## texte, appeler ceci, puis inscrire l'usage avec `marquer_usage`). Il rend le même dictionnaire de retour
## qu'un événement de route — `logs`, `ressources`, `or`, `objets` (voir `Voyage.appliquer_un_gain`) — que
## l'écran applique avec la même fonction.
##
## Il fait le geste et rien de plus : le gain est à part (voir `donner_le_gain`), un lieu à combat ne donnant
## son butin qu'après la victoire.
static func agir(site: FicheSite, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"logs": [] as Array[String],
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
		# Ce qu'un événement de RÉUSSITE peut entraîner, le même vocabulaire que celui d'un échec ou d'une
		# étape de route (voir `PointInteret.tester` et `Voyage.appliquer_evenement`).
		"rencontre": null,
		"surprise_possible": true,
		"fuite_possible": true,
		"statut_du_combat": "",
		"statuts_du_combat": [] as Array[String],
	}
	if site == null:
		return retour
	# L'ÉVÉNEMENT DE RÉUSSITE (ou de simple visite) : quand la fiche en déclare un, c'est LUI qui résout le lieu —
	# il remplace le geste, le gain et la rencontre (voir FicheSite.evenement_reussite). Le même vocabulaire que
	# l'échec : texte, effets sur la troupe, statut, or, objets, combat — plus son `gain` de ressources, celui des
	# événements de route calme. Tout revient à l'appelant par ce dictionnaire, pour qu'il l'applique d'un coup.
	if site.evenement_reussite != null:
		var evenement := Voyage.appliquer_evenement(site.evenement_reussite, membres, regles)
		var logs_reussite: Array[String] = retour["logs"]
		for ligne in evenement.get("logs", []):
			logs_reussite.append(ligne)
		retour["or"] = int(evenement.get("or", 0))
		var objets_reussite: Array[FicheItem] = retour["objets"]
		for objet in evenement.get("objets", []):
			objets_reussite.append(objet)
		retour["rencontre"] = evenement.get("rencontre", null)
		retour["surprise_possible"] = bool(evenement.get("surprise_possible", true))
		retour["fuite_possible"] = bool(evenement.get("fuite_possible", true))
		retour["statut_du_combat"] = str(evenement.get("statut_du_combat", ""))
		var statuts_reussite: Array[String] = retour["statuts_du_combat"]
		for statut in evenement.get("statuts_du_combat", []):
			statuts_reussite.append(str(statut))
		Voyage.appliquer_un_gain(site.evenement_reussite.gain, retour)
		return retour
	if site.geste != null:
		var logs: Array[String] = retour["logs"]
		for phrase in Usage.utiliser(site.geste, membres, regles):
			logs.append(phrase)
	return retour


## Le gain du lieu, seul : même dictionnaire de retour que `agir`, et même règle que les événements de route
## (`Voyage.appliquer_un_gain`, qui lit un gain ou une LISTE de gains). Séparé de `agir` parce que le gain
## d'un lieu à combat se ramasse après la victoire (voir `est_consomme_au_geste`), et l'écran sait quand.
##
## Deux listes qui se cumulent :
##   • `gain` — la récompense FIXE, donnée à chaque fois (une tombe donne toujours ses pierres) ;
##   • `table_de_gain` — la liste ALÉATOIRE, tirée selon `chance_de_gain` et `tirages_de_gain`, en règle
##     pondérée (`FicheRencontre.tirer_entree_ponderee`) : un poids nul ne sort jamais.
## Un gain de lieu n'est pas un coffre : il donne des ressources du camp, de l'or ou des objets.
static func donner_le_gain(site: FicheSite) -> Dictionary:
	var retour := {
		"logs": [] as Array[String],
		"ressources": {} as Dictionary,
		"or": 0,
		"objets": [] as Array[FicheItem],
	}
	if site == null:
		return retour
	# Un événement de réussite porte son propre gain, versé avec lui par `agir` : il n'y a rien de plus à donner
	# ici (le gain du site — fixe et aléatoire — est remplacé, comme son geste et sa rencontre).
	if site.evenement_reussite != null:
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
		Voyage.appliquer_un_gain(FicheRencontre.tirer_entree_ponderee(tirables), retour)
	return retour


## Quand un lieu est-il consommé ? La règle est ici, et l'écran la suit : c'est ce qui décide si le joueur
## peut revenir. La règle tient en une question — y a-t-il un combat ?
##   • NON ⇒ le lieu a donné ce qu'il avait dès qu'on l'a touché (filon extrait, stèle lue, auberge
##           ouverte) : consommé AU GESTE ;
##   • OUI ⇒ le combat est son épreuve et le gain se ramasse APRÈS, une fois le combat GAGNÉ (voir
##           worldmap._livrer_le_butin_attendu). Fuir ou perdre ne consomme rien : on peut revenir.
static func est_consomme_au_geste(site: FicheSite) -> bool:
	if site == null:
		return false
	return get_la_rencontre(site) == null


## LA RENCONTRE DU LIEU : celle de son événement de réussite (`EvenementVoyage.rencontre`) quand la fiche en
## déclare un — c'est lui qui résout le lieu, et `FicheSite.rencontre` est alors ignorée —, sinon celle du lieu
## (`FicheSite.rencontre`). null = aucun combat.
static func get_la_rencontre(site: FicheSite) -> FicheRencontre:
	if site == null:
		return null
	if site.evenement_reussite != null:
		return site.evenement_reussite.rencontre
	return site.rencontre


## La rencontre du lieu peut-elle surprendre ? Celle de l'événement de réussite porte son propre
## `surprise_possible`, sinon c'est celui du lieu (`FicheSite.surprise_possible`). Les deux vivent sur
## l'ENDROIT et non sur la fiche de rencontre (`FicheRencontre`).
static func la_rencontre_surprend(site: FicheSite) -> bool:
	if site == null:
		return true
	if site.evenement_reussite != null:
		return site.evenement_reussite.surprise_possible
	return site.surprise_possible


## La rencontre du lieu laisse-t-elle FUIR ? Même règle que `la_rencontre_surprend` : la fuite est celle de
## l'événement de réussite quand il porte le combat (`EvenementVoyage.fuite_possible`), sinon celle du lieu
## (`FicheSite.fuite_possible`).
static func la_rencontre_laisse_fuir(site: FicheSite) -> bool:
	if site == null:
		return true
	if site.evenement_reussite != null:
		return site.evenement_reussite.fuite_possible
	return site.fuite_possible


## Inscrit l'usage dans la partie : l'heure du geste, en minutes de jeu. C'est ce qui rend `usage_unique` et
## `usage_delai_minutes` effectifs, et ce qui part avec la sauvegarde.
## À n'inscrire que quand le lieu a été VÉCU, jamais à la simple visite : `est_consomme_au_geste` dit si c'est
## maintenant ou à la résolution d'un combat.
static func marquer_usage(site: FicheSite) -> void:
	if site == null or site.id.strip_edges().is_empty():
		return
	GameState.usages_sites[site.id] = GameState.get_minutes_de_jeu()
	# La quête : la cible et le lieu sont le même identifiant (voir `Quetes.signaler`), « utiliser N fois
	# l'autel de X ».
	Quetes.signaler(int(GameConstants.TypeObjectif.UTILISER), site.id, 1.0, site.id)


## ==============================================================================
## L'ÉPREUVE DU LIEU
## ==============================================================================

## Éteint un lieu pour de bon — l'échec d'une épreuve l'a voulu (`FicheSite.echec_desactive_le_site`), et
## l'état part dans la partie (`GameState.sites_desactives`). Le lieu RESTE sur la carte.
static func desactiver(site: FicheSite) -> void:
	if site == null:
		return
	GameState.desactiver_le_site(site.id)


## Le lieu a-t-il été éteint par un échec ? C'est la première question que pose `est_disponible`, et ce que
## raconte le survol de la carte. Faux pour un lieu inconnu.
static func est_desactive(site: FicheSite) -> bool:
	if site == null:
		return false
	return GameState.est_site_desactive(site.id)


## Le jet de l'épreuve, et rien d'autre : la COMPÉTENCE si le lieu en règle une, sinon la CARACTÉRISTIQUE
## (voir FicheSite.a_un_test).
##
## Le dé est jeté par le système (`ReglesCombat.resoudre_competence` / `resoudre_caracteristique`) ; un lieu
## qui ne règle aucune épreuve rend null.
static func get_resultat_du_test(
	site: FicheSite, perso: FicheEntite, regles: ReglesCombat
) -> ResultatCompetence:
	if site == null or perso == null or regles == null or not site.a_un_test():
		return null
	if not site.competence.strip_edges().is_empty():
		return regles.resoudre_competence(
			perso, site.competence, site.difficulte, false, site.cible_d100, site.difficulte_d100
		)
	return regles.resoudre_caracteristique(
		perso, site.caracteristique, site.difficulte, site.cible_d100, site.difficulte_d100
	)


## Le BONUS que ce personnage présente à l'épreuve de ce lieu, ÉCRIT pour le bouton qui le choisit — le même
## affichage que le choix d'acteur du donjon (voir dungeon._demander_un_acteur) : la compétence que le lieu
## règle, sinon la caractéristique. d20 : « +N » (le total formaté) ; d100 : la valeur brute. VIDE si le lieu
## ne règle aucune épreuve — le bouton n'a alors que le nom.
static func get_bonus_du_test(site: FicheSite, perso: FicheEntite) -> String:
	if site == null or perso == null or not site.a_un_test():
		return ""
	var en_d20 := GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
	var total := 0
	if not site.competence.strip_edges().is_empty():
		total = perso.get_total_competence(site.competence)
	else:
		var nom_stat := FicheEntite.nom_stat_pour_ability(site.caracteristique)
		if nom_stat.is_empty():
			return ""
		if en_d20:
			total = perso.get_modificateur(nom_stat)
		else:
			total = perso.get_stat_totale(nom_stat)
	return GameConstants.formater_modificateur(total) if en_d20 else str(total)


## Qui l'échec atteint — la liste passée à `Voyage.appliquer_evenement`, et jamais vide.
##
##   • à `false` (le défaut) : le SEUL PERSONNAGE QUI A TENTÉ ;
##   • à `true` : TOUTE L'ÉQUIPE ACTIVE, et c'est alors la `cible` de l'événement (ALL / ALLY) qui trie DANS
##     la troupe qui est touché, comme sur la route (`Voyage.get_cibles`).
##
## Sans équipe active, on retombe sur celui qui a tenté : une liste vide ne déclencherait rien du tout.
static func get_cibles_de_l_echec(site: FicheSite, perso: FicheEntite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	if site != null and site.echec_affecte_equipe and GameState.equipe_active != null:
		# On recopie la liste : `appliquer_evenement` reçoit une liste à nous, l'équipe ne peut pas être
		# modifiée par effet de bord.
		for membre in GameState.equipe_active.membres:
			if membre != null:
				cibles.append(membre)
	if cibles.is_empty() and perso != null:
		cibles.append(perso)
	return cibles


## L'épreuve du lieu, tentée par un personnage choisi. Rend le même dictionnaire que `agir` et
## `donner_le_gain` — `logs`, `ressources`, `or`, `objets` — pour que l'écran l'applique avec sa porte unique
## (`worldmap._appliquer_un_retour`), plus ce que l'épreuve ajoute :
##   • "reussi"  : vrai si le test est passé. L'APPELANT n'enchaîne geste, gains et combat que dans ce cas ;
##   • "jet"     : le `ResultatCompetence` du système, pour que le journal dise le dé et la marge ;
##   • "rencontre" / "surprise_possible" / "fuite_possible" / "statut_du_combat" / "statuts_du_combat" :
##                 ce qu'un événement d'ÉCHEC peut déclencher, même vocabulaire que la route.
##
## L'échec tombe sur le seul personnage qui a tenté, sauf si la fiche demande le contraire
## (`echec_affecte_equipe`, voir `get_cibles_de_l_echec`). Le lieu ne se ferme que si sa fiche le dit :
## réussir ne désactive pas le site, on peut retenter.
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
		"fuite_possible": true,
		"statut_du_combat": "",
		"statuts_du_combat": [] as Array[String],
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
		logs.append(Traduction.texte("INTERET_TESTER_TEXT"))
	if site.evenement_echec == null:
		return retour
	# Une liste de cibles, jamais vide : celui qui a tenté tout seul (le défaut), ou la troupe entière quand
	# la fiche le demande.
	var cibles := get_cibles_de_l_echec(site, perso)
	var evenement := Voyage.appliquer_evenement(site.evenement_echec, cibles, regles)
	for ligne in evenement["logs"]:
		logs.append(ligne)
	# Un événement ne porte pas de ressources (`ressources` est le vocabulaire des GAINS, voir
	# Voyage.appliquer_un_gain) : il donne de l'or, des objets, un état, un combat. On ne recopie que ce qu'il
	# a vraiment, et par `.get`, pour qu'une clé absente ne fasse jamais échouer une épreuve.
	retour["or"] = int(retour["or"]) + int(evenement.get("or", 0))
	for objet in evenement.get("objets", []):
		retour["objets"].append(objet)
	retour["rencontre"] = evenement.get("rencontre", null)
	retour["surprise_possible"] = bool(evenement.get("surprise_possible", true))
	retour["fuite_possible"] = bool(evenement.get("fuite_possible", true))
	retour["statut_du_combat"] = str(evenement.get("statut_du_combat", ""))
	var statuts_echec: Array[String] = retour["statuts_du_combat"]
	for statut in evenement.get("statuts_du_combat", []):
		statuts_echec.append(str(statut))
	return retour
