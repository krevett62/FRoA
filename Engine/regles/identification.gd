class_name Identification
extends RefCounted

## IDENTIFIER UNE CRÉATURE : LE JET, LE RANG, ET CE QU'ON EN DIT.
##
## Un seul jet, par le meilleur membre de l'équipe, une fois par combat. Quatre seuils, dans l'ordre des
## sections de `DescriptionAdversaire` : nom et stats, points de vie maximaux, PV actuels/pouvoirs/capacités,
## résistances et réductions.
##
##   • EN d20 : les DD vivent dans `GameConstants.IDENTIFICATION_SEUILS`, en FORMULES (« 10 + niveau ») que
##     le moteur de formules résout avec le niveau du monstre. On réussit avec `1d20 + Connaissance ≥ DD`.
##   • EN d100 : les seuils de BASE vivent dans `GameConstants.IDENTIFICATION_SEUILS_D100` et la difficulté
##     du monstre dans `GameConstants.IDENTIFICATION_DIFFICULTE_D100`, rang par rang (même lecture par
##     `Formules.valeur`). On réussit avec
##     `1d100 ≤ clamp(seuil de base + Connaissance totale − difficulté, 5, 95)`.
##   • EN SRPG : la connaissance est acquise d'office (ce système n'a pas de compétences, c'est un combat
##     stratégique) : toutes les stats de l'adversaire sont affichées par défaut, sans jet ni phrase.
##
## Le savoir vit dans `GameState.bestiaire`, qui part dans la sauvegarde (voir `SaveData.bestiaire`).

## LA COMPÉTENCE QUI SAIT : son identifiant est celui du catalogue `GameConstants.COMPETENCES`. Tout
## passe par `FicheEntite.get_total_competence`, donc les dons, les états et l'équipement comptent.
const COMPETENCE := "connaissances"


## ==============================================================================
## LES SEUILS
## ==============================================================================

## Le DD d'un seuil : 1 = le premier. `niveau` est celui de la CRÉATURE observée, jamais celui de
## l'observateur. Rend 0 s'il n'y a pas de seuil à ce numéro.
##
## EN d20 : le DD de `IDENTIFICATION_SEUILS` (`1d20 + Connaissance ≥ DD`).
## EN d100 : le SEUIL DE BASE du rang — `IDENTIFICATION_SEUILS_D100` moins la difficulté
## `IDENTIFICATION_DIFFICULTE_D100`, toutes deux lues avec le niveau du monstre. La compétence s'y ajoute
## ensuite et le tout est borné 5..95 (voir `seuil_d_identification`).
## EN SRPG : les seuils ne décident de rien (connaissance acquise d'office, voir `est_automatique`).
static func get_dd(numero_du_seuil: int, niveau: int) -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
		var seuils_d100 := GameConstants.IDENTIFICATION_SEUILS_D100
		var difficultes := GameConstants.IDENTIFICATION_DIFFICULTE_D100
		if numero_du_seuil < 1 or numero_du_seuil > seuils_d100.size() \
				or numero_du_seuil > difficultes.size():
			return 0
		var cible := Formules.valeur(str(seuils_d100[numero_du_seuil - 1]), niveau, false)
		var difficulte := Formules.valeur(str(difficultes[numero_du_seuil - 1]), niveau, false)
		return cible - difficulte
	var seuils := GameConstants.IDENTIFICATION_SEUILS
	if numero_du_seuil < 1 or numero_du_seuil > seuils.size():
		return 0
	return Formules.valeur(seuils[numero_du_seuil - 1], niveau, false)


## Les DD (d20) ou les seuils de base (d100) d'une créature, dans l'ordre des seuils.
static func get_dds(niveau: int) -> Array[int]:
	var liste: Array[int] = []
	for numero in range(1, get_nombre_de_seuils() + 1):
		liste.append(get_dd(numero, niveau))
	return liste


## Combien de seuils existe-t-il ? (le rang maximal qu'on peut atteindre)
## En d100, les deux tables (seuils et difficulté) vont de pair : le nombre est celui qu'elles ont en commun.
static func get_nombre_de_seuils() -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
		return mini(
			GameConstants.IDENTIFICATION_SEUILS_D100.size(),
			GameConstants.IDENTIFICATION_DIFFICULTE_D100.size()
		)
	return GameConstants.IDENTIFICATION_SEUILS.size()


## ==============================================================================
## LE MEILLEUR MEMBRE
## ==============================================================================

## Celui qui tente le jet : le membre dont le total de Connaissance est le plus HAUT. Rend `null` si la
## liste ne contient aucun personnage — l'appelant ne lance alors rien du tout.
static func get_meilleur_membre(membres: Array) -> FicheEntite:
	var meilleur: FicheEntite = null
	var meilleur_total := -1
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null:
			continue
		var total := perso.get_total_competence(COMPETENCE)
		if total > meilleur_total:
			meilleur_total = total
			meilleur = perso
	return meilleur


## ==============================================================================
## LE JET
## ==============================================================================

## Un seul jet pour les quatre seuils : on lit d'un coup jusqu'où la connaissance a porté, et le RANG est
## le plus haut seuil franchi.
##
## Rend un dictionnaire : `observateur`, `adversaire`, `de`, `total`, `dd` (les quatre), `rang`, `reussi`.
static func rouler(observateur: FicheEntite, adversaire: FicheEntite) -> Dictionary:
	if observateur == null or adversaire == null:
		return {}
	var total := observateur.get_total_competence(COMPETENCE)
	# Le niveau s'appelle `level` sur une FicheEntite, PAS `niveau` : les champs de la fiche sont en
	# anglais (`level`, `drlevel`, `pv_max`…), alors que le reste du projet dit « niveau ». C'est la seule
	# ligne qui lit le niveau d'une créature.
	var dds := get_dds(adversaire.level)
	var jet := _jeter_le_de()
	return {
		"observateur": observateur,
		"adversaire": adversaire,
		"de": jet,
		"total": total,
		"dd": dds,
		"rang": get_rang_depuis_jet(jet, total, dds),
		"reussi": get_rang_depuis_jet(jet, total, dds) > 0,
	}


## Le dé suit le système de la partie, et la comparaison aussi — c'est le seul endroit qui en décide.
##
## En d20 : `1d20 + Compétence ≥ DD`.
## En d100 : `1d100 ≤ clamp(seuil de base + Compétence totale, 5, 95)` — la difficulté du monstre est déjà
## retirée du seuil de base par `get_dd` (voir `seuil_d_identification`).
## En SRPG : la connaissance est acquise d'office (voir `est_automatique`).
static func est_reussi(jet: int, total_competence: int, dd: int) -> bool:
	if est_automatique():
		return true
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
		return jet <= seuil_d_identification(total_competence, dd)
	return jet + total_competence >= dd


## EN d100, le seuil effectif d'un rang : le seuil de base (`get_dd`, difficulté du monstre déjà retirée) plus
## le total de Connaissance de l'observateur, borné 5..95 comme tout test de compétence d100. L'observateur
## réussit quand le d100 est INFÉRIEUR OU ÉGAL à ce seuil.
static func seuil_d_identification(total_competence: int, seuil_de_base: int) -> int:
	return clampi(
		seuil_de_base + total_competence,
		ReglesD100.SEUIL_COMPETENCE_MIN,
		ReglesD100.SEUIL_COMPETENCE_MAX
	)


## L'identification est-elle acquise d'office dans le système de la partie ? SEUL LE SRPG répond oui : c'est un
## système à part, purement combat stratégique, SANS compétences — on y affiche donc toujours les stats des
## adversaires par défaut. En d20 et en d100, la troupe tente vraiment sa chance.
##
## C'EST LA SEULE PORTE QUI EN DÉCIDE, et elle a deux lecteurs : le verdict du jet (`est_reussi`) et la
## PHRASE DU JOURNAL (voir `identifier_pour_le_combat`). Quand le savoir est acquis d'office, il n'y a
## aucune tentative à raconter : annoncer « Sylvia identifie Gnoll de la fosse ! » conterait un jet qui
## n'a pas eu lieu.
static func est_automatique() -> bool:
	return GameState.systeme_de_regles == GameConstants.SystemeRegles.SRPG


## Le nombre de seuils franchis : c'est le RANG, et il vaut 0 quand même le premier est manqué.
static func get_rang_depuis_jet(jet: int, total_competence: int, dds: Array) -> int:
	var rang := 0
	for index in dds.size():
		if est_reussi(jet, total_competence, int(dds[index])):
			rang = index + 1
	return rang


## Le dé est celui du système : 1d20 en d20, 1d100 PARTOUT AILLEURS — le d100 et le SRPG comptent en
## pourcentages, c'est donc le d20 qui est l'exception.
## En SRPG seul, ce dé ne décide de rien (voir `est_reussi`) : il ne sert qu'à remplir le rapport du jet.
static func _jeter_le_de() -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		return DiceUtils.get_value("1d20")
	return DiceUtils.get_value("1d100")


## ==============================================================================
## CE QU'ON EN DIT — LA LIGNE DU JOURNAL
## ==============================================================================

## La phrase du combat : elle change de mot selon ce que le jet a découvert — la seule chose qui dit au
## joueur que le jet a servi à quelque chose, et à quoi.
static func get_texte_de_log(observateur: FicheEntite, adversaire: FicheEntite, rang: int) -> String:
	if observateur == null or adversaire == null:
		return ""
	var qui := observateur.nom
	# TANT QUE L'IDENTITÉ N'EST PAS OUVERTE, ON NE LIT PAS SON VRAI NOM — pas même dans la phrase qui dit
	# qu'on ne le reconnaît pas. La règle vit dans DescriptionAdversaire, et c'est ELLE qu'on interroge : le
	# nom d'attente de la créature (`nom_inconnu`), ou « ??? » à défaut.
	var quoi := DescriptionAdversaire.get_titre(adversaire, rang)
	match rang:
		0:
			return Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_RECONNAIT") % [qui, quoi]
		1:
			return Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_IDENTIFIE") % [qui, quoi]
		2:
			return Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_RECONNAIT_ESTIME") % [qui, quoi]
		3:
			return Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_JAUGE_ETAT") % [qui, quoi]
		_:
			return Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_DEFAUT") % [qui, quoi]


## ==============================================================================
## LA MÉMOIRE DE LA PARTIE
## ==============================================================================

## Ce que la partie sait déjà de cette créature : le rang le plus haut jamais atteint, 0 si on ne sait rien
## d'elle. La mémoire est celle de la PARTIE, pas d'un personnage : le savoir reste acquis à l'équipe qui
## l'a gagné, même si le meneur change.
## EN SRPG, toutes les stats sont affichées par défaut (`est_automatique`) : le rang est toujours maximal,
## même pour une créature qui n'a jamais été combattue.
static func get_rang_connu(adversaire: FicheEntite) -> int:
	if adversaire == null:
		return 0
	if est_automatique():
		return get_nombre_de_seuils()
	return int(GameState.bestiaire.get(get_cle(adversaire), 0))


## On ne redescend jamais : la connaissance ne se perd pas, on garde le plus haut des deux. Un monstre
## rencontré à nouveau ne redevient pas une inconnue.
static func noter_la_connaissance(adversaire: FicheEntite, rang: int) -> int:
	if adversaire == null:
		return 0
	var connu := get_rang_connu(adversaire)
	var nouveau := maxi(connu, rang)
	GameState.bestiaire[get_cle(adversaire)] = nouveau
	return nouveau


## LA CLÉ DE LA MÉMOIRE : L'ESPÈCE, PAS L'INDIVIDU. C'est le chemin du MODÈLE de la créature
## (`FicheEntite.modele_source`, que `GroupeEnnemis` recopie du catalogue à l'entrée en scène), et à défaut
## le chemin du fichier : deux gobelins tirés du même `.tres` partagent ce qu'on sait de leur espèce. Une
## créature montée en CODE (un test, une invocation) n'a ni l'un ni l'autre : c'est son NOM qui la
## distingue.
##
## `Resource.duplicate()` ne copie pas `resource_path` : d'où le fichier du MODÈLE gardé à part (voir
## FicheEntite.modele_source), sans quoi chaque exemplaire d'un groupe serait une créature à part entière.
## `FicheEntite` n'a pas de champ `id`, contrairement à `FicheItem`.
static func get_cle(adversaire: FicheEntite) -> String:
	var chemin := adversaire.modele_source
	if chemin.is_empty():
		chemin = adversaire.resource_path
	return chemin if not chemin.is_empty() else adversaire.nom


## ==============================================================================
## L'ENTRÉE DU COMBAT
## ==============================================================================

## Ce que le COMBAT CLASSIQUE appelle, en une seule fois, à son début : pour chaque adversaire, le meilleur
## membre de l'équipe tente UN jet (voir `rouler`), et le résultat est MÉMORISÉ pour la partie. Un adversaire
## déjà connu ne redescend jamais (voir `noter_la_connaissance`).
##
## ⚠️ SEUL LE COMBAT CLASSIQUE (`Scenes/Battle/combat.gd`) L'APPELLE : les plateaux TACTIQUE et STRATÉGIQUE
## (`combat_tactical.gd`) ne roulent aucune identification (demande de l'auteur). Le bestiaire n'y gagne rien —
## mais, en échange, la fiche d'une créature y est TOUJOURS entière (le plateau passe le rang maximal à
## `PopupFicheAdversaire`) et le journal n'y voile aucun nom. Le SRPG, lui, ouvre toujours les fiches d'office
## (voir `est_automatique`).
##
## Rend un dictionnaire `identifiant → { observateur, adversaire, de, total, dd, rang, texte }` : c'est
## l'appelant qui décide quoi en écrire dans son journal — cet objet-ci ne connaît pas les journaux.
static func identifier_pour_le_combat(adversaires: Array, membres: Array) -> Dictionary:
	var resultats := {}
	var observateur := get_meilleur_membre(membres)
	if observateur == null:
		return resultats
	# UNE SEULE TENTATIVE PAR ESPÈCE : deux squelettes, c'est UNE créature à connaître. Sans cette garde,
	# chaque exemplaire jetait son dé et parlait — deux lignes pour la même espèce dans le journal. C'est
	# la clé de l'espèce qui décide (voir get_cle), donc deux groupes du même monstre ne rejouent pas non
	# plus.
	var especes_vues: Array[String] = []
	for entree in adversaires:
		var adversaire: FicheEntite = entree
		if adversaire == null:
			continue
		var cle := get_cle(adversaire)
		if especes_vues.has(cle):
			continue
		especes_vues.append(cle)
		var jet := rouler(observateur, adversaire)
		if jet.is_empty():
			continue
		jet["rang"] = noter_la_connaissance(adversaire, int(jet["rang"]))
		# QUAND LE SYSTÈME IDENTIFIE D'OFFICE (le SRPG seul), IL N'Y A AUCUNE TENTATIVE À RACONTER : la phrase
		# reste VIDE, et l'appelant n'écrit donc rien au journal. Elle est posée quand même — vide, jamais
		# absente : les appelants lisent cette clé. Le SAVOIR, lui, est acquis dans tous les systèmes : c'est
		# le rang qui monte, pas la phrase.
		jet["texte"] = "" if est_automatique() else get_texte_de_log(observateur, adversaire, int(jet["rang"]))
		resultats[cle] = jet
	return resultats


## ==============================================================================
## IDENTIFIER UN OBJET
## ==============================================================================
## On lance le jet en cliquant sur l'objet, et on ne peut tenter qu'une identification par objet toutes les
## 24 h.
##
## LA RÈGLE NE RETIENT RIEN (même contrat que `Usage` et `Piege`) : ce qu'on a déjà tenté vit dans
## `GameState.tentatives_identification`, sur le repère d'horloge de `TempsJeu.get_minutes_totales()`. Un
## module qui se souviendrait tout seul oublierait au chargement d'une partie.
##
## L'IDENTIFICATION D'UN OBJET reste jugée à la manière du d20 : `jet + Connaissance ≥ DD` (voir
## `_reussi_un_objet`). Le d100 n'a pas d'histoire de parchemins ni d'objets mystérieux pour le moment : on
## n'y implémente rien de ce côté, et le SRPG est un combat stratégique sans compétences. Le DD vient de
## l'OBJET (`FicheItem.dd_identification`) — un objet sans DD n'a donc pas de jet à tenter.


## Peut-on tenter maintenant ? Faux tant que le délai n'est pas écoulé — et faux pour un objet qui ne
## demande rien (DD 0) ou qui est déjà reconnu.
static func peut_tenter(objet: FicheItem) -> bool:
	if objet == null or not objet.doit_etre_identifie():
		return false
	return get_delai_restant(objet) <= 0.0


## Combien d'heures reste-t-il à attendre avant de pouvoir retenter ? 0 quand c'est déjà permis.
static func get_delai_restant(objet: FicheItem) -> float:
	if objet == null:
		return 0.0
	var derniere := float(GameState.tentatives_identification.get(_cle_d_un_objet(objet), 0.0))
	if derniere <= 0.0:
		return 0.0
	var ecoulees := (_maintenant() - derniere) / 60.0
	return maxf(0.0, GameConstants.DELAI_IDENTIFICATION_HEURES - ecoulees)


## La tentative : le joueur clique, on jette UNE fois, et le résultat est retenu — temps comme verdict.
## Rend un dictionnaire : `possible`, `reussi`, `message`, `restant`, et les `de`/`total`/`dd` du jet.
##
## LA TENTATIVE EST CONSOMMÉE MÊME EN CAS D'ÉCHEC : c'est tout l'intérêt du délai de 24 h — on ne relance
## pas jusqu'à réussir.
static func tenter_d_identifier(observateur: FicheEntite, objet: FicheItem) -> Dictionary:
	if observateur == null or objet == null:
		return {}
	if not objet.doit_etre_identifie():
		return {"possible": false, "message": ""}
	var restant := get_delai_restant(objet)
	if restant > 0.0:
		return {
			"possible": false,
			"reussi": false,
			"restant": restant,
			"message": Traduction.texte("IDENTIFICATION_TENTER_D_IDENTIFIER_TEXT_DEJA_TENTE") % [
				observateur.nom, objet.get_nom_affiche(), FicheEntite.get_texte_heures(restant)
			],
		}

	var total := observateur.get_total_competence(COMPETENCE)
	var dd := objet.dd_identification
	var jet := _jeter_le_de()
	var reussi := _reussi_un_objet(jet, total, dd)
	# ON NOTE L'ESSAI AVANT DE RENDRE LE VERDICT : la tentative est consommée dans tous les cas.
	GameState.tentatives_identification[_cle_d_un_objet(objet)] = _maintenant()
	if reussi:
		objet.est_identifie = true
	var message := ""
	if reussi:
		message = Traduction.texte("IDENTIFICATION_TEXTE_DE_LOG_TEXT_IDENTIFIE") % [observateur.nom, objet.get_nom_affiche()]
	else:
		message = Traduction.texte("IDENTIFICATION_TENTER_D_IDENTIFIER_TEXT_SINON") % [
			observateur.nom, objet.get_nom_affiche(),
			FicheEntite.get_texte_heures(GameConstants.DELAI_IDENTIFICATION_HEURES)
		]
	return {"possible": true, "reussi": reussi, "de": jet, "total": total, "dd": dd, "message": message}


## Le verdict de l'identification d'un OBJET : le d20 la juge (`jet + Connaissance ≥ DD`). Dans les autres
## systèmes, on n'implémente rien de ce côté (le d100 n'a pas de parchemins, le SRPG n'a pas de compétences) :
## l'objet est reconnu, comme avant.
static func _reussi_un_objet(jet: int, total_competence: int, dd: int) -> bool:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return true
	return jet + total_competence >= dd


## La même idée que pour les créatures : le FICHIER de l'objet est l'identifiant de son modèle. Un objet
## monté en code (un test) n'en a pas : c'est alors son nom.
static func _cle_d_un_objet(objet: FicheItem) -> String:
	var chemin := objet.resource_path
	return chemin if not chemin.is_empty() else objet.nom


## Ce qu'on porte sans le reconnaître : ce que le temple identifie (100 po l'objet, voir
## `ServicesDuTemple`) et ce que la fiche souligne d'une couleur. On balaie l'INVENTAIRE — le sac — et non
## l'équipement : ce qu'on tient en main ne passe pas sur le comptoir du prêtre, dans cette version.
static func get_objets_a_identifier(perso: FicheEntite) -> Array:
	var trouves := []
	if perso == null:
		return trouves
	for objet in perso.inventaire:
		if objet != null and objet.doit_etre_identifie():
			trouves.append(objet)
	return trouves


## L'instant présent, en minutes de jeu : l'horloge de la partie, ou 0 si aucune n'est posée (un test qui
## n'a pas besoin du temps, par exemple).
static func _maintenant() -> float:
	if GameState.temps == null:
		return 0.0
	return GameState.temps.get_minutes_totales()
