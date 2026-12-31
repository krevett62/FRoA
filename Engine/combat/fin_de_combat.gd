class_name FinDeCombat
extends RefCounted

## La fin d'un combat : ce qu'elle DONNE, et ce qu'elle en DIT.
##
## La règle vit ici une seule fois : FinDeCombat.terminer(...) APPLIQUE les gains et REND un RapportDeFin
## (chiffres + phrases) que chaque écran présente à sa façon.
##
## Tout est statique. La PRÉSENTATION (changement de scène, sauvegarde, fenêtre, couleurs, rappel à
## l'auberge) n'est pas ici ; seule exception, `scene_de_retour_apres_defaite`, qui est une RÈGLE DU JEU
## (où une équipe vaincue reprend la partie).


## Termine le combat : applique les gains de la victoire et rend de quoi les raconter.
##
## `ennemis` : TOUS les adversaires du combat, les morts compris — c'est leur expérience et leurs
## dépouilles qu'on ramasse. `survivants` : les héros encore debout, qui se partagent l'expérience.
## `victoire` : faux pour une défaite ou une fuite ; la méthode ne touche alors À RIEN — le trésor du lieu
## (voir `ButinDuCombat`) ne s'ouvre qu'à la victoire, et le lieu reste intact pour qu'on puisse revenir.
##
## ORDRE DES GAINS, dans l'ordre des lignes du rapport : l'expérience, puis le TRÉSOR DU LIEU (`ButinDuCombat` :
## fiche de rencontre, gardien, ou repli du niveau), puis les DÉPOUILLES de chaque monstre vaincu (son
## `FicheEntite.tirer_butin()` — elles tombent toujours, quel que soit le lieu).
## LA PHRASE QUI PRÉVIENT QU'UN PERSONNAGE PEUT MONTER (assez d'XP, montée pas encore accordée — mode repos ou
## entraînement). Une seule écriture pour le bilan de fin de combat et pour les contrats rentrés.
## `texte_formate` ne pose ses valeurs que si le texte du catalogue porte bien son `%s` : sans ligne (ou sans
## `.translation` importé), la clé revient telle quelle et `%` lèverait une erreur de formatage — le jeu reste
## jouable sans fichier de langue.
static func phrase_de_montee_possible(nom: String) -> String:
	var modele := Traduction.texte("FIN_COMBAT_MONTER_POSSIBLE_TEXT")
	return modele % nom if modele.contains("%s") else modele


static func terminer(ennemis: Array[FicheEntite], survivants: Array[FicheEntite], victoire: bool) -> RapportDeFin:
	var rapport := RapportDeFin.new()
	rapport.victoire = victoire
	if not victoire:
		return rapport

	# 1. L'EXPÉRIENCE : le total des adversaires, partagé entre ceux qui sont encore debout.
	var xp_totale := 0
	for ennemi in ennemis:
		if ennemi != null:
			xp_totale += ennemi.xp_donnee
	# Le partage n'a lieu que s'il y a quelqu'un pour le recevoir (pas de division par zéro).
	if not survivants.is_empty():
		rapport.xp_par_survivant = maxi(1, floori(float(xp_totale) / survivants.size()))
		rapport.lignes.append(Traduction.texte("FIN_COMBAT_TERMINER_TEXT_EMPTY") % rapport.xp_par_survivant)
		for survivant in survivants:
			if survivant == null:
				continue
			# Le seuil d'XP se MESURE avant le gain : la montée simplement POSSIBLE (mode repos ou entraînement)
			# ne s'annonce qu'au combat où le seuil est franchi, pas à chacun ensuite.
			var avait_de_l_xp_en_attente := survivant.a_de_l_xp_en_attente()
			if survivant.gagner_xp(rapport.xp_par_survivant):
				rapport.montees.append(survivant)
				rapport.lignes.append(Traduction.texte("CONTRATS_RECOMPENSE_TEXT") % [survivant.nom, survivant.level])
			elif not avait_de_l_xp_en_attente and survivant.a_de_l_xp_en_attente():
				# Assez d'XP pour monter, mais la montée attend un repos ou le centre d'entraînement : le bilan le
				# dit tout de suite, pour prévenir le joueur qu'il a la possibilité de la faire.
				rapport.montees_possibles.append(survivant)
				rapport.lignes.append(phrase_de_montee_possible(survivant.nom))

	# 2. LE TRÉSOR DU LIEU, en plus des dépouilles : la chaîne de priorité de `ButinDuCombat`, écrite là-bas
	# une fois pour toutes — le trésor de la fiche de rencontre tirée (rencontre aléatoire : l'or toujours, les
	# objets selon sa chance), le trésor du gardien (boss : il s'ajoute aux dépouilles), et le trésor du NIVEAU
	# en dernier REPLI (s'il n'y a rien avant). Au plus UN tirage, et rien du tout s'il n'y a rien à prendre.
	if GameState.butin_du_combat != null:
		var butin: Dictionary = GameState.butin_du_combat.tirer_du_lieu(ennemis)
		# « or » est un MOT RÉSERVÉ de GDScript (comme « trait ») : jamais un nom de variable.
		var or_du_lieu: int = int(butin.get("gold", 0))
		if or_du_lieu > 0:
			GameState.gold += or_du_lieu
			rapport.or_du_lieu = or_du_lieu
			rapport.lignes.append(Traduction.texte("FIN_COMBAT_TERMINER_TEXT_OR_DU_LIEU") % or_du_lieu)
		for item in butin.get("items", [] as Array[FicheItem]):
			if item != null:
				GameState.ajouter_item_guilde(item)
				rapport.objets.append(item)
				rapport.lignes.append(Traduction.texte("FIN_COMBAT_TERMINER_TEXT_2") % item.get_nom_affiche())

	# 3. LES DÉPOUILLES : chaque créature VAINCUE tire son propre trésor (voir FicheEntite.tirer_butin : sa
	# chance de drop, puis son or et ses objets). Elles tombent POUR TOUT LE MONDE et s'AJOUTENT au trésor du
	# lieu : c'est le maillon « FicheEntite » des rencontres aléatoires comme des combats de boss. Le rapport
	# n'annonce que ce qui tombe vraiment (un monstre sans or ni table ne laisse rien).
	var objets_des_depouilles: Array[FicheItem] = []
	for ennemi in ennemis:
		if ennemi == null:
			continue
		var butin: Dictionary = ennemi.tirer_butin()
		var or_de_la_depouille: int = int(butin.get("gold", 0))
		if or_de_la_depouille > 0:
			GameState.gold += or_de_la_depouille
			rapport.or_des_depouilles += or_de_la_depouille
		for item in butin.get("items", [] as Array[FicheItem]):
			if item != null:
				GameState.ajouter_item_guilde(item)
				rapport.objets.append(item)
				objets_des_depouilles.append(item)
	if rapport.or_des_depouilles > 0:
		rapport.lignes.append(Traduction.texte("FIN_COMBAT_TERMINER_TEXT_DEPOUILLES_PIECES") % rapport.or_des_depouilles)
	# Les objets APRÈS le total d'or : on lit d'abord combien on a ramassé, puis quoi.
	for item in objets_des_depouilles:
		rapport.lignes.append(Traduction.texte("FIN_COMBAT_TERMINER_TEXT_2") % item.get_nom_affiche())

	rapport.or_total = rapport.or_du_lieu + rapport.or_des_depouilles

	# LE DRAPEAU : la victoire est le SEUL résultat qui ouvre le butin d'un point d'intérêt. Fuir et perdre
	# le laissent baissé, donc le lieu intact (voir worldmap._livrer_le_butin_attendu).
	GameState.dernier_combat_gagne = true
	return rapport


## Ce qui arrive à l'horloge et aux états quand une rencontre se termine. UN SEUL PASSAGE, appelé par les
## deux écrans : deux façons de clore une rencontre feraient deux vérités sur la durée des effets.
##
##   1. les états et effets TEMPORAIRES s'en vont (le `RemoveTemporaryStatus` du classeur, plus l'option
##      `temporaire` — voir FicheEntite.retirer_etats_temporaires) ; un poison, une paralysie, une
##      malédiction restent et demandent un soin ;
##   2. la rencontre COÛTE SON TEMPS : MINUTES_COMBAT minutes d'horloge, ce qui fait s'égrener les durées
##      écrites en heures — et SEULEMENT elles : les tours restants ne sont pas encore passés à l'horloge ;
##   3. les durées écrites EN ROUNDS passent ensuite à l'horloge (MINUTES_PAR_ROUND par tour restant) — hors
##      combat, une durée de rounds se compte en minutes, sinon les tours restants resteraient GELÉS puisque
##      `traiter_debut_tour` ne tourne qu'en combat.
##
## ⚠️ L'ORDRE COMPTE : convertir AVANT d'avancer l'horloge de MINUTES_COMBAT faisait payer à un état continu
## qui gardait 5 tours ses 5 minutes restantes par les 15 minutes du combat, et il expirait à la clôture.
## Ces minutes restantes sont ce qu'il reste à jouer APRÈS la rencontre, pas le temps déjà écoulé pendant.
##
## Rend le nom des états levés. L'horloge s'avance dans tous les cas, que les héros soient debout ou non.
static func clore_la_rencontre(equipe: Array[FicheEntite]) -> PackedStringArray:
	var leves := PackedStringArray()
	for membre in equipe:
		if membre == null:
			continue
		leves.append_array(membre.retirer_etats_temporaires())
	GameState.avancer_de_minutes(GameConstants.MINUTES_COMBAT)
	for membre in equipe:
		if membre == null:
			continue
		membre.convertir_les_rounds_restants_en_minutes()
	return leves


## Où renvoie une défaite : là d'où le combat a été lancé quand c'est un ESSAI DE L'ARÈNE (on y relance une
## manche tout de suite), et en ville autrement.
##
## `GameState.scene_retour_combat` est rempli par `GameState.lancer_combat` (le donjon y met sa propre scène,
## l'arène de mise au point y met GameConstants.DEBUG_COMBAT) ; une scène lancée directement a le champ vide,
## d'où le repli sur la ville.
static func scene_de_retour_apres_defaite() -> String:
	if GameState.scene_retour_combat == GameConstants.DEBUG_COMBAT:
		return GameConstants.DEBUG_COMBAT
	return GameConstants.TOWN_HUB


## Ce retour de combat doit-il enregistrer la partie ? C'est une RÈGLE DU JEU, pas une décision d'écran,
## de la même famille que `scene_de_retour_apres_defaite` ci-dessus (seule exception que l'en-tête autorise).
##
## Un ESSAI DE L'ARÈNE ne doit rien écrire : sans ce filtre il écrasait la partie en cours.
##
## Deux conditions : la scène de retour dit où l'on va (l'arène ne s'enregistre pas), et le slot dit à qui
## l'on appartient (`SLOT_AUCUN` = aucune partie à écrire, l'état d'un essai). Un donjon enregistre
## toujours (slot réel, scène du donjon), et une scène lancée à la main aussi.
static func faut_enregistrer(scene_de_retour: String) -> bool:
	return scene_de_retour != GameConstants.DEBUG_COMBAT \
		and GameState.slot_actuel != GameState.SLOT_AUCUN
