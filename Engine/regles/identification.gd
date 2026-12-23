class_name Identification
extends RefCounted

## ⭐⭐⭐ IDENTIFIER UNE CRÉATURE : LE JET, LE RANG, ET CE QU'ON EN DIT.
##
## Mécanique donnée par l'auteur (8 déc. 2026), mot pour mot :
##
##   « Quand on rencontre un adversaire en début de combat: jet de connaissance pour le meilleur membre de
##     l'équipe (1 seule fois par combat)
##     Seuil 1: DD = 10 + niveau du monstre (nom + stats affichés): texte du log XXX identifie gobelin
##     Seuil 2: DD = 14 + niveau du monstre (pv_max uniquement)
##     Seuil 3: DD = 18 + niveau (pv_actuels, pouvoirs/capacités)
##     Seuil 4: DD = 22 + niveau (résistances & réductions + RM/DIS) »
##
## …et « il faudra mémoriser au niveau de la partie » : le savoir vit dans `GameState.bestiaire`, qui part
## dans la sauvegarde (voir `SaveData.bestiaire`).
##
## ⚠️⚠️ LES QUATRE DD NE SONT PAS ÉCRITS ICI : ils vivent dans `GameConstants.IDENTIFICATION_SEUILS`, en
## FORMULES (« 10 + niveau »), et c'est le moteur de formules qui remplace `niveau` par celui du monstre.
## On les règle là-bas, entre deux essais — ici, on ne fait que s'en servir.
##
## ⭐ LE RANG EST CELUI DE `DescriptionAdversaire` : seuil 1 = la première section (l'identité), seuil 2 =
## les points de vie maximaux, seuil 3 = l'état actuel et les capacités, seuil 4 = les résistances et
## réductions. Un seul vocabulaire, un seul endroit.

## LA COMPÉTENCE QUI SAIT : son identifiant est celui du catalogue `GameConstants.COMPETENCES`. Tout
## passe par `FicheEntite.get_total_competence`, donc les dons, les états et l'équipement comptent —
## exactement comme pour l'artisanat.
const COMPETENCE := "connaissances"


## ==============================================================================
## LES SEUILS
## ==============================================================================

## Le DD d'un seuil : 1 = le premier. `niveau` est celui de la CRÉATURE observée, jamais celui de
## l'observateur. Rend 0 s'il n'y a pas de seuil à ce numéro (et un appelant qui prend 0 pour « rien »
## n'aura pas à s'en soucier).
static func get_dd(numero_du_seuil: int, niveau: int) -> int:
	var seuils := GameConstants.IDENTIFICATION_SEUILS
	if numero_du_seuil < 1 or numero_du_seuil > seuils.size():
		return 0
	return Formules.valeur(seuils[numero_du_seuil - 1], niveau, false)


## Les quatre DD d'une créature, dans l'ordre des seuils.
static func get_dds(niveau: int) -> Array[int]:
	var liste: Array[int] = []
	for numero in range(1, GameConstants.IDENTIFICATION_SEUILS.size() + 1):
		liste.append(get_dd(numero, niveau))
	return liste


## Combien de seuils existe-t-il ? (le rang maximal qu'on peut atteindre)
static func get_nombre_de_seuils() -> int:
	return GameConstants.IDENTIFICATION_SEUILS.size()


## ==============================================================================
## LE MEILLEUR MEMBRE
## ==============================================================================

## ⭐⭐ CELUI QUI TENTE LE JET : le membre dont le total de Connaissance est le plus HAUT (demande de
## l'auteur : « jet de connaissance pour le meilleur membre de l'équipe »). Rend `null` si la liste ne
## contient aucun personnage — l'appelant ne lance alors rien du tout.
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

## ⭐⭐⭐ UN SEUL JET POUR LES QUATRE SEUILS (demande de l'auteur : « 1 seule fois par combat ») : on lit
## d'un coup jusqu'où la connaissance a porté, et le RANG est le plus haut seuil franchi.
##
## Rend un dictionnaire : `observateur`, `adversaire`, `de`, `total`, `dd` (les quatre), `rang`, `reussi`.
static func rouler(observateur: FicheEntite, adversaire: FicheEntite) -> Dictionary:
	if observateur == null or adversaire == null:
		return {}
	var total := observateur.get_total_competence(COMPETENCE)
	# ⚠️⚠️ LE NIVEAU S'APPELLE `level` SUR UNE FicheEntite, PAS `niveau` : les champs de la fiche sont en
	# anglais (`level`, `drlevel`, `pv_max`…), alors que TOUT le reste du projet dit « niveau ». MESURÉ en
	# assignant `niveau` : « Invalid assignment of property or key 'niveau' on a base object of type
	# 'Resource (FicheEntite)' ». C'est la seule ligne qui lit le niveau d'une créature.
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


## ⚠️⚠️ LE DÉ SUIT LE SYSTÈME DE LA PARTIE, ET LA COMPARAISON AUSSI — c'est le seul endroit qui en décide.
##
## ⭐ EN d20, la règle est celle que l'auteur a donnée : 1d20 + Compétence contre le DD.
##
## ⭐⭐⭐⭐ EN d100 **ET EN SRPG**, LA CONNAISSANCE EST ACQUISE D'OFFICE. Deux demandes de l'auteur, à
## dix jours d'écart et dans les mêmes mots : d100, le 8 déc. 2026 — « pour le moment retourne vrai comme tu
## as fait » ; SRPG, le 24 déc. 2026 — « dans le système SRPG il faudrait que ce soit comme le d100 stp (pour
## le moment je n'ai que des ??? quand je regarde la fiche d'un ennemi) ». La mécanique qu'il a écrite est en
## d20 (« DD = 10 + niveau »), et un d100 se compte en pourcentages : tant qu'il n'a pas tranché, on ne fait
## donc échouer personne — le rang va jusqu'au bout de ce que la table compte, et la fiche entière se découvre
## au premier regard.
##
## ⚠️ CORRECTION À NOTER : mon code ne retournait PAS vrai — il jetait 1d100 et réussissait SOUS le total de
## compétence (une lecture de mon cru, qui n'était pas ce qu'il croyait avoir lu). C'est donc bien sa
## consigne qui est appliquée ici, et elle est ISOLÉE dans cette seule fonction : le jour où il tranche, la
## vraie règle du d100 tient en deux lignes, ici et nulle part ailleurs.
static func est_reussi(jet: int, total_competence: int, dd: int) -> bool:
	if est_automatique():
		return true
	return jet + total_competence >= dd


## ⭐⭐⭐⭐ L'IDENTIFICATION EST-ELLE ACQUISE D'OFFICE DANS LE SYSTÈME DE LA PARTIE ? Deux systèmes sur trois
## répondent oui : le d100 et le SRPG (voir `est_reussi`, qui leur rend toujours « réussi »).
##
## ⚠️⚠️ C'EST LA SEULE PORTE QUI EN DÉCIDE, ET ELLE A DEUX LECTEURS : le verdict du jet (`est_reussi`) et la
## PHRASE DU JOURNAL (voir `identifier_pour_le_combat`). Quand le savoir est acquis d'office, il n'y a aucune
## tentative à raconter : annoncer « Sylvia identifie Gnoll de la fosse ! » serait raconter un jet qui n'a pas
## eu lieu (demande de l'auteur, 24 déc. 2026 : « comme c'est automatique dans ces modes là tu peux retirer la
## phrase XXX identifie YYY (seulement quand l'identification est auto) du journal »).
static func est_automatique() -> bool:
	var systeme := GameState.systeme_de_regles
	return systeme == GameConstants.SystemeRegles.D100 \
		or systeme == GameConstants.SystemeRegles.SRPG


## Le nombre de seuils franchis : c'est le RANG, et il vaut 0 quand même le premier est manqué.
static func get_rang_depuis_jet(jet: int, total_competence: int, dds: Array) -> int:
	var rang := 0
	for index in dds.size():
		if est_reussi(jet, total_competence, int(dds[index])):
			rang = index + 1
	return rang


## ⭐ LE DÉ EST CELUI DU SYSTÈME : 1d20 en d20, 1d100 PARTOUT AILLEURS — le d100 et le SRPG comptent en
## pourcentages (le SRPG a les six caractéristiques du d100, voir `GameConstants.get_stats_du_systeme`) : c'est
## donc le d20 qui est l'exception, et non l'inverse.
## ⚠️ Dans les deux systèmes automatiques, ce dé ne décide de rien (voir `est_reussi`) : il ne sert qu'à remplir
## le rapport du jet, pour qui voudrait le montrer.
static func _jeter_le_de() -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		return DiceUtils.get_value("1d20")
	return DiceUtils.get_value("1d100")


## ==============================================================================
## CE QU'ON EN DIT — LA LIGNE DU JOURNAL
## ==============================================================================

## ⭐ LA PHRASE DU COMBAT, celle que l'auteur a écrite lui-même : « texte du log XXX identifie gobelin ».
## Elle change de mot selon ce que le jet a découvert — c'est la seule chose qui dit au joueur que le jet a
## servi à quelque chose, et à quoi.
static func get_texte_de_log(observateur: FicheEntite, adversaire: FicheEntite, rang: int) -> String:
	if observateur == null or adversaire == null:
		return ""
	var qui := observateur.nom
	# ⭐⭐⭐ TANT QUE L'IDENTITÉ N'EST PAS OUVERTE, ON NE LIT PAS SON VRAI NOM — pas même dans la phrase qui
	# dit qu'on ne le reconnaît pas (défaut signalé par l'auteur, 10 déc. 2026 : le journal annonçait
	# « Skeleton A » au moment même où il avouait l'ignorer). La règle vit dans DescriptionAdversaire, et
	# c'est ELLE qu'on interroge : le nom d'attente de la créature (`nom_inconnu`), ou « ??? » à défaut.
	var quoi := DescriptionAdversaire.get_titre(adversaire, rang)
	match rang:
		0:
			return "%s ne reconnaît pas %s." % [qui, quoi]
		1:
			return "%s identifie %s !" % [qui, quoi]
		2:
			return "%s reconnaît %s, et estime sa robustesse." % [qui, quoi]
		3:
			return "%s jauge %s : son état, et ce dont il est capable." % [qui, quoi]
		_:
			return "%s perce %s à jour : ses résistances et ses faiblesses !" % [qui, quoi]


## ==============================================================================
## LA MÉMOIRE DE LA PARTIE
## ==============================================================================

## ⭐⭐⭐ CE QUE LA PARTIE SAIT DÉJÀ de cette créature : le rang le plus haut jamais atteint, 0 si on ne sait
## rien d'elle. ⚠️ La mémoire est celle de la PARTIE (demande de l'auteur), pas d'un personnage : le savoir
## reste acquis à l'équipe qui l'a gagné — on n'oublie pas parce qu'on a changé de mage.
static func get_rang_connu(adversaire: FicheEntite) -> int:
	if adversaire == null:
		return 0
	return int(GameState.bestiaire.get(get_cle(adversaire), 0))


## ⚠️ ON NE REDESCEND JAMAIS : la connaissance ne se perd pas, donc on garde le plus haut des deux. Un
## monstre rencontré à nouveau ne redevient pas une inconnue.
static func noter_la_connaissance(adversaire: FicheEntite, rang: int) -> int:
	if adversaire == null:
		return 0
	var connu := get_rang_connu(adversaire)
	var nouveau := maxi(connu, rang)
	GameState.bestiaire[get_cle(adversaire)] = nouveau
	return nouveau


## LA CLÉ DE LA MÉMOIRE : L'ESPÈCE, PAS L'INDIVIDU. C'est le chemin du MODÈLE de la créature
## (`FicheEntite.modele_source`, que `GroupeEnnemis` recopie du catalogue à l'entrée en scène), et à défaut
## le chemin du fichier : deux gobelins tirés du même `.tres` partagent donc ce qu'on sait de leur espèce,
## exactement comme les boutiques et les lieux se désignent par leur définition. Une créature montée en CODE
## (un test, une invocation) n'a ni l'un ni l'autre : c'est alors son NOM qui la distingue.
##
## ⚠️⚠️ MESURÉ : `FicheEntite` n'a PAS de champ `id`, contrairement à `FicheItem` — l'assigner lève
## « Invalid assignment of property or key 'id' … on a base object of type 'Resource (FicheEntite)' ».
##
## ⚠️⚠️ ET `Resource.duplicate()` NE COPIE PAS `resource_path` (mesuré le 10 déc. 2026) : c'est pourquoi ce
## n'est pas le fichier de l'INSTANCE qui est lu ici, mais celui de son MODÈLE, gardé à part (voir
## FicheEntite.modele_source). Sans cela, chaque exemplaire d'un groupe était une créature à part entière.
static func get_cle(adversaire: FicheEntite) -> String:
	var chemin := adversaire.modele_source
	if chemin.is_empty():
		chemin = adversaire.resource_path
	return chemin if not chemin.is_empty() else adversaire.nom


## ==============================================================================
## L'ENTRÉE DU COMBAT
## ==============================================================================

## ⭐⭐⭐ CE QUE LE COMBAT APPELLE, EN UNE SEULE FOIS, À SON DÉBUT : pour chaque adversaire, le meilleur
## membre de l'équipe tente UN jet (voir `rouler`), et le résultat est MÉMORISÉ pour la partie. Un
## adversaire déjà connu ne redescend jamais (voir `noter_la_connaissance`).
##
## Rend un dictionnaire `identifiant → { observateur, adversaire, de, total, dd, rang, texte }` : c'est
## l'appelant qui décide quoi en écrire dans son journal — cet objet-ci ne connaît pas les journaux.
static func identifier_pour_le_combat(adversaires: Array, membres: Array) -> Dictionary:
	var resultats := {}
	var observateur := get_meilleur_membre(membres)
	if observateur == null:
		return resultats
	# ⭐⭐⭐ UNE SEULE TENTATIVE PAR ESPÈCE. Deux squelettes, c'est UNE créature à connaître : sans cette garde,
	# chaque exemplaire jetait son dé et parlait — deux lignes pour la même espèce dans le journal, et le
	# savoir du premier n'apprenait rien au second (défaut signalé par l'auteur, 10 déc. 2026 : « il semble
	# dans le log qu'il y a eu 2 tentatives d'identification du squelette »). C'est la clé de l'espèce qui
	# décide (voir get_cle), donc deux groupes du même monstre ne rejouent pas non plus.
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
		# ⭐⭐⭐⭐ QUAND LE SYSTÈME IDENTIFIE D'OFFICE, IL N'Y A AUCUNE TENTATIVE À RACONTER (demande de l'auteur,
		# 24 déc. 2026) : la phrase reste VIDE, et l'appelant n'écrit donc rien au journal. ⚠️ ELLE EST POSÉE
		# QUAND MÊME — vide, jamais absente : les appelants lisent cette clé, et une clé manquante les ferait
		# tomber. ⭐ Le SAVOIR, lui, est acquis dans tous les systèmes : c'est le rang qui monte, pas la phrase.
		jet["texte"] = "" if est_automatique() else get_texte_de_log(observateur, adversaire, int(jet["rang"]))
		resultats[cle] = jet
	return resultats


## ==============================================================================
## IDENTIFIER UN OBJET (demande de l'auteur, 8 déc. 2026)
## ==============================================================================
## « On lance le jet quand on clique sur l'item mais on ne peut tenter qu'une identification (sur un même
## objet) toutes les 24h. »
##
## ⚠️⚠️ LA RÈGLE NE RETIENT RIEN (même contrat que `Usage` et `Piege`) : ce qu'on a déjà tenté vit dans
## `GameState.tentatives_identification`, sur le repère d'horloge de `TempsJeu.get_minutes_totales()`. Un
## module qui se souviendrait tout seul oublierait au chargement d'une partie.
##
## ⭐ LE JET EST CELUI DE LA CONNAISSANCE, exactement comme pour une créature : `est_reussi` décide, et
## c'est LUI qui sait que le d100 ne fait échouer personne pour l'instant. Le DD, lui, vient de l'OBJET
## (`FicheItem.dd_identification`) — un objet sans DD ne demande rien et n'a donc pas de jet à tenter.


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


## ⭐⭐⭐ LA TENTATIVE, telle que l'auteur l'a décrite : le joueur clique, on jette UNE fois, et le résultat
## est retenu — temps comme verdict. Rend un dictionnaire : `possible`, `reussi`, `message`, et les
## `de`/`total`/`dd` du jet pour qui veut les montrer.
##
## ⚠️ LA TENTATIVE EST CONSOMMÉE MÊME EN CAS D'ÉCHEC : c'est tout l'intérêt du délai de 24 h — on ne
## relance pas jusqu'à réussir, et la connaissance se mérite au fil des jours.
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
			"message": "%s a déjà tenté de reconnaître %s — nouvel essai dans %s." % [
				observateur.nom, objet.get_nom_affiche(), FicheEntite.get_texte_heures(restant)
			],
		}

	var total := observateur.get_total_competence(COMPETENCE)
	var dd := objet.dd_identification
	var jet := _jeter_le_de()
	var reussi := est_reussi(jet, total, dd)
	# ⚠️ ON NOTE L'ESSAI AVANT DE RENDRE LE VERDICT : la tentative est consommée dans tous les cas.
	GameState.tentatives_identification[_cle_d_un_objet(objet)] = _maintenant()
	if reussi:
		objet.est_identifie = true
	var message := ""
	if reussi:
		message = "%s identifie %s !" % [observateur.nom, objet.get_nom_affiche()]
	else:
		message = "%s n'arrive pas à reconnaître %s — nouvel essai dans %s." % [
			observateur.nom, objet.get_nom_affiche(),
			FicheEntite.get_texte_heures(GameConstants.DELAI_IDENTIFICATION_HEURES)
		]
	return {"possible": true, "reussi": reussi, "de": jet, "total": total, "dd": dd, "message": message}


## ⚠️ LA MÊME IDÉE QUE POUR LES CRÉATURES : le FICHIER de l'objet est l'identifiant de son modèle. Un objet
## monté en code (un test) n'en a pas : c'est alors son nom.
static func _cle_d_un_objet(objet: FicheItem) -> String:
	var chemin := objet.resource_path
	return chemin if not chemin.is_empty() else objet.nom


## ⭐⭐ CE QU'ON PORTE SANS LE RECONNAÎTRE : ce que le temple identifie (100 po l'objet, voir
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


## L'INSTANT PRÉSENT, en minutes de jeu : l'horloge de la partie, ou 0 si aucune n'est posée (un test qui
## n'a pas besoin du temps, par exemple).
static func _maintenant() -> float:
	if GameState.temps == null:
		return 0.0
	return GameState.temps.get_minutes_totales()
