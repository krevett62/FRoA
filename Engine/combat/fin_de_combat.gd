class_name FinDeCombat
extends RefCounted

## LA FIN D'UN COMBAT : ce qu'elle DONNE, et ce qu'elle en DIT.
##
## ⭐⭐⭐ POURQUOI CETTE PIÈCE EXISTE (14 déc. 2026). L'écran de combat standard savait déjà terminer un
## combat — expérience, montées de niveau, butin du lieu, dépouilles de chaque créature, or, et le drapeau
## qui ouvre le butin d'un point d'intérêt — mais ce savoir vivait DANS l'écran (Scenes/Battle/combat.gd,
## « _afficher_la_fin »). L'écran tactique, lui, s'arrêtait sur un mot : « Victoire ». Le recopier dans le
## second aurait créé DEUX règles de butin, qui auraient divergé au premier réglage.
##
## La règle vit donc ici, une seule fois, et les écrans lisent : FinDeCombat.terminer(...) APPLIQUE les gains
## et REND un RapportDeFin (chiffres + phrases) que chaque écran présente à sa façon.
##
## ⚠️ TOUT EST STATIQUE : comme ApplicationEffets, cette pièce ne se garde pas, elle sert.
##
## ⚠️⚠️ CE QUI N'EST **PAS** ICI, ET C'EST VOULU : le changement de scène, la sauvegarde, la fenêtre, les
## couleurs, le rappel à l'auberge. Tout cela est de la PRÉSENTATION et de la navigation d'écran. La seule
## exception est `scene_de_retour_apres_defaite`, qui n'est pas une décision d'écran mais une RÈGLE DU JEU
## (où une équipe vaincue reprend la partie) — et qui vivait déjà dans l'écran standard.


## TERMINE LE COMBAT : applique les gains de la victoire et rend de quoi les raconter.
##
## `ennemis` : TOUS les adversaires du combat, les morts compris — c'est leur expérience et leurs dépouilles
## qu'on ramasse, pas celle des survivants d'en face.
## `survivants` : les héros encore debout, ceux qui se partagent l'expérience.
## `victoire` : faux pour une défaite ou une fuite. ⚠️ Dans ce cas la méthode ne touche À RIEN : c'est la
## décision de l'auteur du 7 déc. 2026 — « je trouve plus logique d'avoir le combat avant le butin » — le
## butin d'un point d'intérêt ne s'ouvre qu'à la victoire, et le lieu reste intact pour qu'on puisse revenir.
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
	# ⚠️ Le partage ne se fait que s'il y a quelqu'un pour le recevoir : une victoire sans survivant est
	# impossible à atteindre, mais une division par zéro reste une division par zéro.
	if not survivants.is_empty():
		rapport.xp_par_survivant = maxi(1, floori(float(xp_totale) / survivants.size()))
		rapport.lignes.append("Expérience gagnée : +%d XP chacun" % rapport.xp_par_survivant)
		for survivant in survivants:
			if survivant != null and survivant.gagner_xp(rapport.xp_par_survivant):
				rapport.montees.append(survivant)
				rapport.lignes.append("★ %s passe au niveau %d !" % [survivant.nom, survivant.level])

	# 2. LE BUTIN DU LIEU : la table du donjon, quand il y en a une. C'est le coffre d'une salle, le butin
	# attendu d'un point d'intérêt.
	if GameState.table_donjon_active != null:
		var butin: Dictionary = GameState.table_donjon_active.tirer_butin()
		# ⚠️ « or » est un MOT RÉSERVÉ de GDScript (comme « trait ») : jamais un nom de variable.
		var or_du_lieu: int = int(butin.get("gold", 0))
		if or_du_lieu > 0:
			GameState.gold += or_du_lieu
			rapport.or_du_lieu = or_du_lieu
			rapport.lignes.append("Butin : +%d pièces d'or" % or_du_lieu)
		for item in butin.get("items", [] as Array[FicheItem]):
			if item != null:
				GameState.ajouter_item_guilde(item)
				rapport.objets.append(item)
				rapport.lignes.append("+ Objet trouvé : %s" % item.get_nom_affiche())

	# 3. LES DÉPOUILLES : chaque créature VAINCUE tire son propre trésor (voir FicheEntite.tirer_butin : sa
	# chance de drop, puis son or et ses objets). C'est la seule chose que le classeur demandait et que
	# personne ne lisait.
	# ⚠️ La grande majorité des monstres du classeur ont une chance de 0 : ils ne laissent alors rien, et le
	# rapport n'en dit pas un mot — on n'annonce que ce qui tombe vraiment.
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
		rapport.lignes.append("Dépouilles : +%d pièces d'or" % rapport.or_des_depouilles)
	# ⚠️ Et les objets APRÈS le total d'or, comme l'écran standard les annonçait : on lit d'abord combien on a
	# ramassé, puis quoi.
	for item in objets_des_depouilles:
		rapport.lignes.append("+ Objet trouvé : %s" % item.get_nom_affiche())

	rapport.or_total = rapport.or_du_lieu + rapport.or_des_depouilles

	# ⭐⭐⭐ LE DRAPEAU : la victoire est le SEUL résultat qui ouvre le butin d'un point d'intérêt (décision de
	# l'auteur, 7 déc. 2026). Fuir et perdre le laissent baissé, donc le lieu intact — on peut revenir
	# (voir worldmap._livrer_le_butin_attendu).
	GameState.dernier_combat_gagne = true
	return rapport


## ⭐⭐⭐ CE QUI ARRIVE À L'HORLOGE ET AUX ÉTATS QUAND UNE RENCONTRE SE TERMINE. Règle de l'auteur (21 déc.
## 2026), mot pour mot : « quand le combat se termine on incrémente l'horloge — du coup on ne calcule pas la
## durée en combat, on considère l'effet comme PERMANENT sur ce genre de sort, on ajoute 15' à l'horloge à la
## fin de chaque combat ». UN SEUL PASSAGE, appelé par LES DEUX ÉCRANS : deux façons de clore une rencontre
## feraient deux vérités sur la durée des effets.
##
##   1. les durées écrites EN ROUNDS passent à l'horloge (MINUTES_PAR_ROUND par tour restant) — hors combat,
##      une durée de rounds se compte en minutes ; sinon un renfort de dix tours dont la rencontre n'a usé que
##      trois garderait sept tours GELÉS, `traiter_debut_tour` ne tournant qu'en combat ;
##   2. les états et les effets TEMPORAIRES s'en vont (le `RemoveTemporaryStatus` du classeur, plus l'option
##      `temporaire` des effets — voir FicheEntite.retirer_etats_temporaires) ; un poison, une paralysie, une
##      malédiction restent, eux, et demandent un soin ;
##   3. et la rencontre COÛTE SON TEMPS : MINUTES_COMBAT minutes d'horloge, ce qui fait s'égrener les durées
##      écrites en heures — une protection de huit heures en survit trente-deux.
##
## Rend le nom des états levés, pour un écran qui voudrait le dire. ⚠️ L'horloge s'avance dans tous les cas :
## le temps a passé, que les héros soient debout ou non.
static func clore_la_rencontre(equipe: Array[FicheEntite]) -> PackedStringArray:
	var leves := PackedStringArray()
	for membre in equipe:
		if membre == null:
			continue
		membre.convertir_les_rounds_restants_en_minutes()
		leves.append_array(membre.retirer_etats_temporaires())
	GameState.avancer_de_minutes(GameConstants.MINUTES_COMBAT)
	return leves


## OÙ RENVOIE UNE DÉFAITE : là d'où le combat a été lancé quand c'est un ESSAI DE L'ARÈNE (on y relance une
## manche tout de suite), et en ville autrement.
##
## `GameState.scene_retour_combat` est rempli par `GameState.lancer_combat` : le donjon y met sa propre scène,
## l'arène de mise au point y met GameConstants.DEBUG_COMBAT. Une scène lancée directement n'en a pas du tout
## (le champ part vide) : d'où le repli sur la ville, qui évite aussi de demander le chargement d'une scène au
## chemin vide.
static func scene_de_retour_apres_defaite() -> String:
	if GameState.scene_retour_combat == GameConstants.DEBUG_COMBAT:
		return GameConstants.DEBUG_COMBAT
	return GameConstants.TOWN_HUB


## ⭐⭐⭐ EST-CE QUE CE RETOUR DE COMBAT DOIT ENREGISTRER LA PARTIE ? (22 déc. 2026)
##
## POURQUOI ELLE EST ICI, dans la pièce qui range pourtant la sauvegarde hors de ses murs (voir l'en-tête) :
## parce que ce n'est PAS une décision d'écran, c'est une RÈGLE DU JEU — la même famille que
## `scene_de_retour_apres_defaite` juste au-dessus, et la seule exception que cet en-tête autorise.
##
## ⚠️⚠️ CE QU'ELLE RÉPARE, ET C'EST MESURÉ : les deux écrans de combat enregistraient la partie SUR LE CHEMIN
## DU RETOUR, sans regarder d'où le combat venait ni à qui il appartenait. Un ESSAI DE L'ARÈNE écrivait donc
## l'essai par-dessus la partie en cours — le `SLOT_AUCUN` que `combat_debug._mettre_de_cote` avait posé ne
## l'arrêtait pas d'un iota. Preuve relevée chez l'auteur le 22 déc. 2026 : son `slot_1` portait
## `nom_equipe = "Essai (mise au point)"`, un seul membre, une scène de combat, aucun site — sa partie avait
## été remplacée par un essai. Et comme l'écran neuf relit l'état de la PARTIE pour se rebâtir, l'arène
## revenait ensuite sur un autre système, donc sur une AUTRE LISTE DE MONSTRES : les fiches mémorisées n'y
## étaient plus, la reprise ne posait plus rien, et l'auteur retrouvait « tout vide sauf la configuration ».
##
## ⭐ LES DEUX CONDITIONS, ET POURQUOI LES DEUX : la scène de retour dit où l'on va (l'arène ne s'enregistre
## pas), et le slot dit à qui l'on appartient (`SLOT_AUCUN` = aucune partie à écrire, ce qui est exactement
## l'état d'un essai). La première suffit dans le flux d'aujourd'hui ; la seconde garde la promesse même si
## un jour un essai revient par un autre chemin.
##
## ⚠️ ET ELLE NE CHANGE RIEN AU JEU NORMAL : un donjon enregistre toujours (slot réel, scène du donjon),
## et une scène lancée à la main aussi.
static func faut_enregistrer(scene_de_retour: String) -> bool:
	return scene_de_retour != GameConstants.DEBUG_COMBAT \
		and GameState.slot_actuel != GameState.SLOT_AUCUN
