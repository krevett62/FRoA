class_name JournalDeCombat
extends RefCounted

## ==============================================================================
## LE JOURNAL DE COMBAT, ÉCRIT UNE SEULE FOIS POUR LES DEUX ÉCRANS
## ==============================================================================
##
## Mise en scène commune au combat classique (`Scenes/Battle/combat.gd`) et au combat tactique : une attaque,
## un jet de touche d'une capacité, un nom cité. Les écrans ne décident que de ce qui leur appartient — QUI est
## un héros et QUI est un monstre — et passent le reste à ces fonctions pures.
##
## TOUT EST `static` : aucun état, aucune dépendance à une scène. Le journal ne connaît ni les équipes ni les
## groupes ; il reçoit des noms DÉJÀ COLORÉS (voir `nom_de`).
##
## Les couleurs viennent de `GameConstants` (`COULEUR_DEGATS`, `COULEUR_SOIN`, `COULEUR_MISS`,
## `colorer_un_nom`).

## Le mot du dé, commun aux deux systèmes : c'est le seul que le d20 et le d100 partagent.
const MOT_DU_JET: String = "COMBAT_LOG_MOT_DU_JET"


## ==============================================================================
## LES NOMS CITÉS
## ==============================================================================

## Un nom coloré, en BBCode (voir `GameConstants.colorer_un_nom`).
##
## `est_heros` appartient à l'écran, seul à savoir qui il a mis d'un côté ou de l'autre. Qui n'est ni héros
## ni monstre garde le blanc.
static func nom_de(nom: String, est_heros: bool, connu: bool = true) -> String:
	if nom.is_empty():
		return Traduction.texte("COMMON_QUELQU_UN_TEXT")
	if not connu:
		return GameConstants.colorer_une_ligne(nom, Color.WHITE)
	return GameConstants.colorer_un_nom(nom, est_heros)


## Le nom d'une capacité citée dans le journal (« Rune lance [Foi] »). Sans nom : « une capacité inconnue »,
## écrit SANS couleur.
static func nom_de_capacite(nom: String) -> String:
	if nom.is_empty():
		return Traduction.texte("COMBAT_LOG_NOM_DE_CAPACITE_TEXT")
	return GameConstants.colorer_une_ligne(nom, GameConstants.COULEUR_NOM_CAPACITE)


## Un mot mis en avant, avec la couleur qu'on lui donne (utile pour les phrases qui ne sont pas des attaques).
static func colore(texte: String, couleur: Color) -> String:
	return GameConstants.colorer_une_ligne(texte, couleur)


## ==============================================================================
## L'ATTAQUE
## ==============================================================================
##
## Les chiffres d'un coup, SANS verdict : « Jet 43 | Att 42 | Déf 30 ».
##
## `main_secondaire` dit que le coup part de la MAIN GAUCHE (voir
## `FicheEntite.get_attaques_de_la_main_secondaire`) : le nom du porteur porte alors l'emplacement
## (`GameConstants.get_nom_slot`). `texte_attaque` est la valeur écrite par les RÈGLES de l'écran appelant
## (`regles.texte_attaque`) : bonus total du d20, ou valeur d'attaque du d100 ; vide, la valeur brute est écrite.
##
## Les étiquettes suivent le système (`get_nom_attaque` / `get_nom_defense`) et, quand le résultat porte les deux
## clés lues par la règle (`ResultatAttaque.stat_attaque` / `stat_defense`), le NOM de la statistique jouée —
## « Jet 43 | Dextérité 42 | Agilité 30 ». Sinon les mots de `GameConstants` restent le DÉFAUT.
static func chiffres_du_coup(resultat: ResultatAttaque, texte_attaque: String = "") -> String:
	if resultat == null:
		return ""
	# Un système peut donner ses deux pourcentages plutôt que son dé (mode stratégique) : les règles les posent
	# sur le résultat (voir ResultatAttaque.pourcentage_toucher). À -1, la ligne écrit le dé.
	if resultat.pourcentage_toucher >= 0:
		return Traduction.texte_formate("COMBAT_LOG_CHIFFRES_DU_COUP_TEXT", [resultat.pourcentage_toucher,
			maxi(0, resultat.pourcentage_critique)])
	var jet: int = resultat.jet        # Dé brut, quelle que soit sa taille (1d20 ou 1d100)
	var total: int = resultat.attaque  # Ce qui attaque : total d20, ou la valeur d'attaque en d100
	var defense: int = resultat.defense # Ce qui défend : la CA en d20, la Défense en d100

	var ce_qui_attaque := texte_attaque
	if ce_qui_attaque.is_empty():
		ce_qui_attaque = str(total) # système sans vocabulaire : la valeur brute, telle quelle
	# Les deux mots suivent la statistique qui a jugé le coup : la règle sait quelle colonne elle a lue et le dit
	# dans le résultat (`stat_attaque` / `stat_defense`). Une attaque de personnage touche donc sur la Dextérité
	# contre l'Agilité, un pouvoir du classeur sur « Att »/« Déf » ; un système qui ne se prononce pas (le d20)
	# garde les mots de `GameConstants`.
	var mot_attaque := GameConstants.get_nom_de_la_stat_de_touche(resultat.stat_attaque)
	var mot_defense := GameConstants.get_nom_de_la_stat_de_touche(resultat.stat_defense)
	var nom_du_jet := mot_attaque if not mot_attaque.is_empty() else GameConstants.get_nom_attaque()
	var nom_de_la_defense := mot_defense if not mot_defense.is_empty() else GameConstants.get_nom_defense()
	return Traduction.texte_formate("%s %d | %s %s | %s %d", [
		Traduction.texte(MOT_DU_JET), jet, nom_du_jet, ce_qui_attaque, nom_de_la_defense, defense
	])


## Le verdict coloré, et la marque des morts quand l'écran sait que sa cible est tombée.
##
## L'ÉTAT DE LA CIBLE EST UN PARAMÈTRE, pas une lecture du résultat : c'est l'écran qui sait si sa cible est
## encore debout (voir `defenseur.est_vivant()`).
static func verdict_du_coup(resultat: ResultatAttaque, cible_vivante: bool = true) -> String:
	if resultat == null:
		return ""
	var degats: int = resultat.degats  # Dégâts réellement encaissés après défenses

	var bilan := ""
	var couleur_bilan: Color = GameConstants.COULEUR_MISS
	var mot_degats := Traduction.texte("COMMON_DEGAT_TEXT") if degats <= 1 else Traduction.texte("COMMON_DEGATS_TEXT_2")
	# Le bilan suit l'issue décidée par les règles, pas une formule relue ici.
	match resultat.issue:
		ResultatAttaque.Issue.ECHEC_CRITIQUE:
			bilan = Traduction.texte("COMBAT_LOG_VERDICT_DU_COUP_TEXT_ECHEC_CRITIQUE")
		ResultatAttaque.Issue.CRITIQUE:
			bilan = Traduction.texte_formate("COMBAT_LOG_VERDICT_DU_COUP_TEXT_CRITIQUE", [degats, mot_degats])
			couleur_bilan = Color.GOLD
		ResultatAttaque.Issue.TOUCHE:
			# Touché, mais les résistances / réductions de dégâts peuvent tout annuler.
			if degats > 0:
				bilan = Traduction.texte_formate("%d %s", [degats, mot_degats])
				couleur_bilan = GameConstants.COULEUR_DEGATS
			else:
				bilan = Traduction.texte("COMBAT_LOG_VERDICT_DU_COUP_TEXT_SINON")
		ResultatAttaque.Issue.EFFLEURE:
			bilan = Traduction.texte("COMBAT_LOG_VERDICT_DU_COUP_TEXT_EFFLEURE")
		_:
			# Un raté DISSIMULÉ : le dé n'a jamais été lancé, la cible s'est dérobée (voir FicheEntite.dissimulation).
			bilan = Traduction.texte("COMBAT_LOG_VERDICT_DU_COUP_TEXT_RATE_DISSIMULE") if resultat.dissimule else Traduction.texte("COMMON_RATE_TEXT")

	# L'absorption raconte le coup mieux que les dégâts : on la dit toujours.
	if resultat.soins > 0:
		var mention := Traduction.texte_formate("COMBAT_LOG_VERDICT_DU_COUP_TEXT_ABSORBE", [resultat.soins])
		bilan = mention if degats <= 0 else "%s · %s" % [bilan, mention]
		couleur_bilan = GameConstants.COULEUR_SOIN

	# Un coup qui ACHÈVE sa cible le dit, tout de suite après les dégâts : « 12 dégâts (mort) ».
	var marque := ""
	if not cible_vivante:
		marque = colore(Traduction.texte("COMBAT_LOG_VERDICT_DU_COUP_TEXT_MORT"), GameConstants.COULEUR_DEGATS)
	return "%s%s" % [colore(bilan, couleur_bilan), marque]


## Le contenu de la parenthèse d'une attaque d'arme : ses chiffres, puis son verdict — suivi, pour le d100, du
## MÊME détail de dégâts qu'une capacité (voir `_formule_des_degats`).
##
## La formule vient du résultat (`formule_degats`) et s'écrit juste APRÈS le verdict : « CRITIQUE : 91 dégâts
## [attaque 228 | defense 62 | ×0,36] ». Sans `params_d100` (le d20), pas de crochet.
static func detail_du_coup(
	resultat: ResultatAttaque, texte_attaque: String = "", cible_vivante: bool = true,
	params_d100: ParametresD100 = null
) -> String:
	if resultat == null:
		return ""
	var verdict := verdict_du_coup(resultat, cible_vivante)
	if params_d100 != null and resultat.degats > 0:
		var formule := _formule_des_degats(resultat.formule_degats)
		if not formule.is_empty():
			verdict = "%s [%s]" % [verdict, formule]
	return "%s | %s" % [chiffres_du_coup(resultat, texte_attaque), verdict]


## L'attaque d'arme, en une seule ligne : « Ragnar attaque Kobold (Jet 14 | Att 67 | Déf 62 | 12 dégâts) ».
## `params_d100` : en combat du classeur, la ligne porte AUSSI le détail des dégâts (voir `detail_du_coup`).
static func ligne_attaque(
	nom_attaquant: String, nom_defenseur: String, resultat: ResultatAttaque,
	texte_attaque: String, cible_vivante: bool = true,
	main_secondaire: bool = false, nom_slot: String = "",
	params_d100: ParametresD100 = null
) -> String:
	if resultat == null:
		return ""
	var attaquant := nom_attaquant
	if main_secondaire and not nom_slot.is_empty():
		attaquant += " (%s)" % nom_slot
	if not resultat.valide:
		return Traduction.texte_formate("COMBAT_LOG_LIGNE_ATTAQUE_TEXT_CIBLE_VALIDE", [attaquant])

	return Traduction.texte_formate("COMBAT_LOG_LIGNE_ATTAQUE_TEXT_ATTAQUE", [
		attaquant, nom_defenseur, detail_du_coup(resultat, texte_attaque, cible_vivante, params_d100)
	])


## ==============================================================================
## L'ATTAQUE DE GROUPE (COMBAT D'ARMÉE, MODE TACTIQUE)
## ==============================================================================
##
## Un journal DIFFÉRENT de `ligne_attaque` : le combat d'armée ne raconte pas les jets un par un, il
## donne le TOTAL des dégâts infligés et le NOMBRE DE PERTES dans l'unité d'en face. Les deux lignes
## restent pures comme les autres : elles reçoivent des noms déjà colorés et ne touchent à rien.

## Le bilan partagé par l'attaque et la riposte : « 23 dégâts au total, 2 pertes ». Les mots
## s'accordent ici, une seule fois : un écran n'a jamais à composer ce texte.
static func bilan_du_groupe(degats: int, pertes: int) -> String:
	var degats_propres := maxi(0, degats)
	var pertes_propres := maxi(0, pertes)
	var mot_degats := Traduction.texte("COMMON_DEGAT_TEXT") if degats_propres <= 1 else Traduction.texte("COMMON_DEGATS_TEXT_2")
	var total := Traduction.texte_formate("COMBAT_LOG_BILAN_DU_GROUPE_TEXT_TOTAL", [degats_propres, mot_degats])
	var pertes_texte := Traduction.texte("COMBAT_LOG_BILAN_DU_GROUPE_TEXT_AUCUNE_PERTE")
	var couleur_des_pertes: Color = GameConstants.COULEUR_MISS
	if pertes_propres > 0:
		var mot_pertes := Traduction.texte("COMBAT_LOG_BILAN_DU_GROUPE_TEXT_PERTE") if pertes_propres <= 1 else Traduction.texte("COMBAT_LOG_BILAN_DU_GROUPE_TEXT_PERTES")
		pertes_texte = Traduction.texte_formate("%d %s", [pertes_propres, mot_pertes])
		couleur_des_pertes = GameConstants.COULEUR_DEGATS
	return "%s, %s" % [
		colore(total, GameConstants.COULEUR_DEGATS),
		colore(pertes_texte, couleur_des_pertes),
	]


## L'attaque d'une unité groupée : « Chevalier (4) attaque Abjurer (5) : 23 dégâts au total,
## 2 pertes (16 attaques) ». `cible_vivante` ajoute la mention quand l'unité visée est anéantie.
## `nombre_d_attaques` (0 = muet) dit combien de coups ont été jetés par le groupe, pour qu'un
## total qui paraît faible se vérifie d'un coup d'œil au journal (attaques multiples comprises).
static func ligne_attaque_en_groupe(
	nom_attaquant: String, nom_defenseur: String, degats: int, pertes: int,
	cible_vivante: bool = true, nombre_d_attaques: int = 0
) -> String:
	var ligne := Traduction.texte_formate("COMBAT_LOG_LIGNE_ATTAQUE_EN_GROUPE_TEXT_ATTAQUE", [
		nom_attaquant, nom_defenseur, bilan_du_groupe(degats, pertes)
	])
	ligne += _mention_des_attaques(nombre_d_attaques)
	if not cible_vivante:
		ligne += " " + colore(Traduction.texte("COMBAT_LOG_LIGNE_ATTAQUE_EN_GROUPE_TEXT_UNITE_ANEANTIE"), GameConstants.COULEUR_DEGATS)
	return ligne


## La riposte d'une unité groupée : même bilan, un autre verbe. `ripostes_restantes` est
## facultatif : à partir de zéro il ajoute « (1 riposte restante) » ; à -1 il ne dit rien.
## `nombre_d_attaques` a la même règle que pour l'attaque (0 = muet).
static func ligne_riposte_en_groupe(
	nom_riposteur: String, nom_attaquant: String, degats: int, pertes: int,
	cible_vivante: bool = true, ripostes_restantes: int = -1, nombre_d_attaques: int = 0
) -> String:
	var ligne := Traduction.texte_formate("COMBAT_LOG_LIGNE_RIPOSTE_EN_GROUPE_TEXT_RIPOSTE", [
		nom_riposteur, nom_attaquant, bilan_du_groupe(degats, pertes)
	])
	ligne += _mention_des_attaques(nombre_d_attaques)
	if not cible_vivante:
		ligne += " " + colore(Traduction.texte("COMBAT_LOG_LIGNE_ATTAQUE_EN_GROUPE_TEXT_UNITE_ANEANTIE"), GameConstants.COULEUR_DEGATS)
	if ripostes_restantes >= 0:
		var mot := Traduction.texte("COMBAT_LOG_LIGNE_RIPOSTE_EN_GROUPE_TEXT_RIPOSTES_RESTANTES") if ripostes_restantes <= 1 \
			else Traduction.texte("COMBAT_LOG_LIGNE_RIPOSTE_EN_GROUPE_TEXT_RIPOSTES_RESTANTES_2")
		ligne += " " + Traduction.texte_formate("(%d %s)", [ripostes_restantes, mot])
	return ligne


## La mention « (16 attaques) » commune aux deux lignes de groupe. Vide quand le nombre n'est
## pas transmis (0), pour que les appels d'avant gardent exactement leur texte.
static func _mention_des_attaques(nombre_d_attaques: int) -> String:
	if nombre_d_attaques <= 0:
		return ""
	var mot := Traduction.texte("COMBAT_LOG_MENTION_DES_ATTAQUES_TEXT_ATTAQUE") if nombre_d_attaques <= 1 else Traduction.texte("COMBAT_LOG_MENTION_DES_ATTAQUES_TEXT_ATTAQUES")
	return " " + Traduction.texte_formate("(%d %s)", [nombre_d_attaques, mot])


## La mention « (25 lancers) » d'une capacité de paquet : X créatures du groupe ont lancé le
## même pouvoir. Vide quand le nombre n'est pas transmis (0).
static func _mention_des_lancers(nombre_de_lancers: int) -> String:
	if nombre_de_lancers <= 0:
		return ""
	var mot := Traduction.texte("COMBAT_LOG_MENTION_DES_LANCERS_TEXT_LANCER") if nombre_de_lancers <= 1 else Traduction.texte("COMBAT_LOG_MENTION_DES_LANCERS_TEXT_LANCERS")
	return " " + Traduction.texte_formate("(%d %s)", [nombre_de_lancers, mot])


## La mention du bilan d'une zone ou d'un effet de paquet : le taux de sauvegardes RÉUSSIES et le
## nombre de créatures affectées. Exemple : « (20 % de sauvegardes réussies, 12 créatures affectées) ».
## Le pourcentage n'est écrit que si des sauvegardes ont été jetées (`jets_de_sauvegarde > 0`) ; un
## effet sans sauvegarde garde seulement le compte des créatures affectées.
static func mention_des_sauvegardes_et_des_affectees(
		sauvegardes_reussies: int, jets_de_sauvegarde: int, creatures_affectees: int
) -> String:
	var morceaux: Array[String] = []
	if jets_de_sauvegarde > 0:
		var pourcentage := int(round(float(sauvegardes_reussies) * 100.0 / float(jets_de_sauvegarde)))
		morceaux.append(Traduction.texte_formate("COMBAT_LOG_MENTION_DES_SAUVEGARDES_ET_DES_AFFECTEES_TEXT_JETS_DE_SAUVEGARDE", [pourcentage]))
	if creatures_affectees >= 0:
		var mot := Traduction.texte("COMBAT_LOG_MENTION_DES_SAUVEGARDES_ET_DES_AFFECTEES_TEXT_CREATURES_AFFECTEES") if creatures_affectees <= 1 \
			else Traduction.texte("COMBAT_LOG_MENTION_DES_SAUVEGARDES_ET_DES_AFFECTEES_TEXT_CREATURES_AFFECTEES_2")
		morceaux.append("%d %s" % [creatures_affectees, mot])
	if morceaux.is_empty():
		return ""
	return " (" + ", ".join(morceaux) + ")"


## La ligne d'une CAPACITÉ lancée par un paquet (mode armée) : « Alpha utilise Boule de feu sur
## Griffu : 23 dégâts au total, 2 pertes (3 lancers) ». `detail` porte le bilan (dégâts ou état) ;
## `cible_vivante` ajoute la mention quand toute l'unité visée a été anéantie.
static func ligne_capacite_de_paquet(
	nom_lanceur: String, nom_du_sort: String, nom_cible: String, verbe: String,
	detail: String, nombre_de_lancers: int = 0, cible_vivante: bool = true
) -> String:
	var ligne := Traduction.texte_formate("COMBAT_LOG_LIGNE_CAPACITE_DE_PAQUET_TEXT_2", [
		nom_lanceur, verbe, nom_de_capacite(nom_du_sort), nom_cible
	])
	if not detail.strip_edges().is_empty():
		ligne += " : " + detail
	ligne += _mention_des_lancers(nombre_de_lancers)
	if not cible_vivante:
		ligne += " " + colore(Traduction.texte("COMBAT_LOG_LIGNE_ATTAQUE_EN_GROUPE_TEXT_UNITE_ANEANTIE"), GameConstants.COULEUR_DEGATS)
	return ligne


## ==============================================================================
## LA CAPACITÉ
## ==============================================================================
##
## Même partage que l'attaque : le journal met en scène, et les écrans ne lui passent que ce qu'il est seul à
## savoir. Ici, ce qu'il ignore, c'est QUI est un héros — c'est pourquoi on lui DONNE la fonction qui colore un nom
## (`nom_colore`, voir `nom_de`) au lieu de le laisser deviner.

## Le verbe selon qui agit : un héros UTILISE un pouvoir, une créature le LANCE.
const VERBE_DU_HEROS: String = "COMBAT_LOG_VERBE_DU_HEROS"
const VERBE_DU_MONSTRE: String = "COMBAT_LOG_VERBE_DU_MONSTRE"

## Le mot d'un pouvoir qui ne tire aucun dé : « toucher auto », à la place des chiffres d'un jet. Un pouvoir qui
## ne produit RIEN garde sa seule ligne, sans parenthèse.
const MOT_DU_TOUCHER_AUTO: String = "COMBAT_LOG_MOT_DU_TOUCHER_AUTO"


## Le verbe d'une capacité, selon qui agit (voir les deux constantes ci-dessus).
static func verbe_de_capacite(est_heros: bool) -> String:
	return Traduction.texte(VERBE_DU_HEROS) if est_heros else Traduction.texte(VERBE_DU_MONSTRE)


## Sur qui le pouvoir est tombé : une seule cible est NOMMÉE, plusieurs disent « sur le groupe », et sur soi
## « sur lui-même ».
##
## `nom_colore` est la fonction de l'écran qui colorera un nom (voir `nom_de`). La déduplication se fait sur les
## CRÉATURES, jamais sur les textes : deux créatures du même nom restent deux prises.
static func sur_qui(acteur: FicheEntite, cibles: Array[FicheEntite], nom_colore: Callable) -> String:
	var prises: Array[FicheEntite] = []
	for cible in cibles:
		if cible != null and not prises.has(cible):
			prises.append(cible)
	if prises.is_empty():
		return ""
	if prises.size() > 1:
		return Traduction.texte("COMBAT_LOG_SUR_QUI_TEXT_GROUPE")
	if prises[0] == acteur:
		return Traduction.texte("COMBAT_LOG_SUR_QUI_TEXT_LUI_MEME")
	return Traduction.texte_formate("COMBAT_LOG_SUR_QUI_TEXT_3", [nom_colore.call(prises[0])])


## La ligne du journal d'une capacité : « Alys utilise Foi sur Guerrier1 (35 dégâts de feu) ». `cibles` NOMME LA
## VICTIME (voir `sur_qui`) ; une capacité qui n'a rien produit garde sa seule ligne.
##
## Le détail se rend DANS LA PARENTHÈSE : « Chaz utilise Nathu sur Lashiec (Jet 40 | Att 129 (seuil 0) | Déf 0
## | 203 dégâts de lumière) ». Les bilans sont joints par « · » ; le jet arrive DÉJÀ fusionné avec la phrase de
## son coup (voir `detail_du_coup_de_pouvoir`).
##
## `verbe` est fourni par l'écran, qui seul sait qui agit : voir `verbe_de_capacite`.
static func ligne_de_capacite(acteur: FicheEntite, cap: FicheCapacite, bilans: Array[String], verbe: String,
		cibles: Array[FicheEntite], nom_colore: Callable) -> String:
	var nom_du_sort := "" if cap == null else cap.nom
	var ligne := Traduction.texte_formate("%s %s %s%s !", [
		nom_colore.call(acteur), verbe, nom_de_capacite(nom_du_sort), sur_qui(acteur, cibles, nom_colore)
	])
	if bilans.is_empty():
		return ligne
	return "%s (%s)" % [ligne, " · ".join(bilans)]


## Les phrases d'un bilan de capacité, prêtes pour le journal. DEUX NOMS DIFFÉRENTS, ET LES DEUX SONT VOULUS :
## le MODULE nomme la cible DANS sa phrase (« Le yéti subit 12 dégâts de feu ») en nom de COULEUR ; l'écran
## ajoute l'IDENTITÉ seulement s'il y a PLUSIEURS cibles : « Yéti A : 12 dégâts de feu · Yéti B : 8 dégâts de
## feu ». Chaque bilan est un dictionnaire `{ "cible": FicheEntite, "texte": String }`.
##
## La parenthèse d'un pouvoir (voir aussi `detail_du_coup_de_pouvoir`) :
##     Chaz utilise Nathu sur Lashiec (toucher auto, 187 dégâts de lumière [magie | 160 | mdf])
##     Raja lance Foudre sur Yéti (Jet 43 | Att 128 | Déf 0 [seuil 40], 187 dégâts de foudre [magie | 160 | mdf])
##   • `touche_toujours` du classeur remplace tout le bloc du jet par `toucher auto` ;
##   • sinon le jet, la valeur qui attaque, celle qui défend, puis le seuil du classeur en TEXTE entre crochets
##     (« 40 » ou le nom de sa stat) — son « DD » du d100 ; quand le classeur NOMME ses stats (« magie »,
##     « mdf »), c'est ce nom qui s'affiche à la place de « Att »/« Déf » ;
##   • puis les dégâts, leur ÉLÉMENT et la formule du classeur entre crochets.
## Sans `params_d100` (le d20), le texte reste celui du d20.
static func detail_du_coup_de_pouvoir(
	resultat: ResultatAttaque, seuil: String = "", texte_attaque: String = "",
	element: GameConstants.TypeDegats = GameConstants.TypeDegats.MAGIQUE,
	params_d100: ParametresD100 = null,
	montrer_les_degats: bool = true
) -> String:
	if resultat == null:
		return ""
	if params_d100 != null:
		var bloc := _bloc_du_jet_d100(resultat, params_d100, texte_attaque, seuil)
		var phrase := phrase_du_coup(resultat, element)
		# La formule du classeur ne se colle qu'aux dégâts RÉELS : « raté [magie 96 | ...] » ne dirait rien.
		var formule := _formule_des_degats(resultat.formule_degats)
		if resultat.degats > 0 and not formule.is_empty():
			phrase = "%s [%s]" % [phrase, formule]
		if phrase.is_empty():
			return bloc
		# La virgule sépare les deux temps du coup (le jet, puis les dégâts) ; « | » sépare les morceaux d'un
		# même temps.
		return "%s, %s" % [bloc, phrase]
	# La valeur vient de l'écran quand il en a un mot (`regles.texte_attaque`), de la brute sinon — la règle de
	# `chiffres_du_coup`.
	var attaque := texte_attaque
	if attaque.is_empty():
		attaque = str(resultat.attaque)
	if not seuil.strip_edges().is_empty():
		attaque = Traduction.texte_formate("COMBAT_LOG_DETAIL_DU_COUP_DE_POUVOIR_TEXT", [attaque, seuil.strip_edges()])
	# LES DÉGÂTS NE SE DISENT QU'UNE FOIS : la couche seule connaît les défenses, la résistance et la formule.
	# `montrer_les_degats` (voir `la_couche_dit_les_degats`) : quand la couche a parlé, on ne garde ici que le
	# jet, le VERDICT et le critique.
	var phrase := phrase_du_coup(resultat, element) if montrer_les_degats else phrase_du_coup_sans_degats(resultat)
	if phrase.is_empty():
		return chiffres_du_coup(resultat, attaque)
	return "%s | %s" % [chiffres_du_coup(resultat, attaque), phrase]


## La phrase du coup SANS le chiffre des dégâts : le critique, l'issue (« raté », « effleuré », « échec
## critique ») et l'absorption — ce que la phrase de la couche ne dit PAS. Pendant de `phrase_du_coup`, servi
## quand la couche a déjà annoncé les dégâts (voir `la_couche_dit_les_degats`).
static func phrase_du_coup_sans_degats(resultat: ResultatAttaque) -> String:
	if resultat == null:
		return ""
	var morceaux := PackedStringArray()
	if resultat.est_critique():
		morceaux.append(Traduction.texte("COMBAT_LOG_PHRASE_DU_COUP_SANS_DEGATS_TEXT_CRITIQUE"))
	if resultat.degats <= 0:
		var mot := phrase_de_l_issue(resultat)
		if not mot.is_empty():
			morceaux.append(mot)
	if resultat.soins > 0:
		morceaux.append(Traduction.texte_formate("COMBAT_LOG_VERDICT_DU_COUP_TEXT_ABSORBE", [resultat.soins]))
	return " · ".join(morceaux)


## La couche a-t-elle déjà annoncé les dégâts de cette cible ? Ses phrases vivent dans `lignes` (« X subit
## 23 dégâts (1d24+4) ») ; quand l'une d'elles est là, le journal ne redit pas les dégâts (voir
## `detail_du_coup_de_pouvoir`). Seule la FORME compte, celle que `ApplicationEffets` écrit (« subit N dégâts »).
static func la_couche_dit_les_degats(detail: Dictionary, cible: FicheEntite) -> bool:
	# Les mots cherchés passent par la traduction comme ceux de la couche : dans une autre langue, c'est la
	# phrase traduite qu'il faut reconnaître, pas le français.
	var verbe := Traduction.texte("COMBAT_LOG_COUCHE_DIT_LES_DEGATS_TEXT_SUBIT").to_lower()
	var mot_degats := Traduction.texte("COMMON_DEGAT_TEXT").to_lower()
	for ligne in (detail.get("lignes", []) as Array):
		var concernee: FicheEntite = ligne.get("cible", null)
		if concernee != null and concernee != cible:
			continue
		for phrase in (ligne.get("phrases", []) as Array):
			var mot := str(phrase).to_lower()
			if mot.contains(verbe) and mot.contains(mot_degats):
				return true
	return false


## Le bloc du jet, version d100 (voir `detail_du_coup_de_pouvoir`) : « toucher auto » si le classeur dit que le
## pouvoir touche toujours, sinon le dé, ce qui attaque, ce qui défend, et le seuil entre crochets.
static func _bloc_du_jet_d100(
	resultat: ResultatAttaque, params: ParametresD100, texte_attaque: String, seuil: String
) -> String:
	if params.touche_toujours:
		return Traduction.texte(MOT_DU_TOUCHER_AUTO)
	# LES VALEURS SONT CELLES QUE LA RÈGLE A COMPARÉES (`resultat.attaque`) dès que le pouvoir nomme SA stat : c'est
	# la stat TOTALE du lanceur (base, équipement et bonus), pas celle de la fiche.
	# Quand le pouvoir ne nomme AUCUNE stat (attaque d'arme, valeurs par défaut), le mot du système et la valeur
	# d'attaque reçue restent : « Att 130 ».
	var declare_attaque := not params.stat_attaque.strip_edges().is_empty()
	var nom_attaque := _nom_de_stat(params.stat_attaque, GameConstants.get_nom_attaque())
	var valeur_attaque := str(resultat.attaque) if declare_attaque else texte_attaque
	if valeur_attaque.is_empty():
		valeur_attaque = str(resultat.attaque)
	var nom_defense := _nom_de_stat(params.stat_defense, GameConstants.get_nom_defense())
	var bloc := Traduction.texte_formate("%s %d | %s %s | %s %d", [
		Traduction.texte(MOT_DU_JET), resultat.jet, nom_attaque, valeur_attaque, nom_defense, resultat.defense,
	])
	if not seuil.strip_edges().is_empty():
		bloc += Traduction.texte_formate("COMBAT_LOG_BLOC_DU_JET_D100_TEXT", [seuil.strip_edges()])
	return bloc


## Le nom d'une stat du classeur, tel qu'il l'écrit (« magie », « mdf »). VIDE ou « aucun » (voir
## `ParametresD100.NOMS_DES_STATISTIQUES`) : c'est le mot générique du système qui parle (« Att », « Déf »).
static func _nom_de_stat(nom_du_classeur: String, mot_du_systeme: String) -> String:
	var dit := nom_du_classeur.strip_edges()
	if dit.is_empty() or dit == "aucun":
		return mot_du_systeme
	return dit


## Le détail d'un jet de sauvegarde du d20, tel que la RÈGLE l'a mesuré : « Jet 14 | Vigueur 5 | DD 12 ». Frère
## de `detail_de_l_effet_secondaire`.
##
## LE DÉ VIENT DE LA RÈGLE (voir `ReglesD20.details_jet_de_sauvegarde`), JAMAIS D'ICI : un second tirage
## décalerait la suite du combat. Rend "" quand l'effet ne demandait aucune sauvegarde, ou pour un système qui ne
## les détaille pas (le d100) : l'appelant n'a alors rien à ajouter.
static func detail_de_la_sauvegarde(details: Dictionary) -> String:
	if details.is_empty() or not bool(details.get("a_sauvegarde", false)) \
			or not bool(details.get("tire", false)):
		return ""
	var bloc := Traduction.texte_formate("COMBAT_LOG_DETAIL_DE_LA_SAUVEGARDE_TEXT_DD", [
		Traduction.texte(MOT_DU_JET), int(details.get("jet", 0)),
		# LE SIGNE : une sauvegarde du d20 est un BONUS (« Vigueur +3 »), pas un total — vocabulaire de la fiche
		# (voir FicheEntite.get_modificateur_de_sauvegarde). Négatif : « Vigueur −1 ».
		str(details.get("stat", "")).capitalize(), GameConstants.formater_modificateur(int(details.get("valeur", 0))),
		# Le bonus conditionnel se dit : « (dont +2 contre feu) » — le total seul ne dirait pas qu'un anneau a aidé.
		_mention_du_bonus(details),
		int(details.get("dd", 0)),
	])
	var reussi := bool(details.get("reussi", false))
	var verdict := colore(
		Traduction.texte("COMMON_REUSSI_TEXT") if reussi else Traduction.texte("COMBAT_LOG_DETAIL_DE_LA_SAUVEGARDE_TEXT_RATE"),
		GameConstants.COULEUR_SOIN if reussi else GameConstants.COULEUR_MISS
	)
	return "%s : %s" % [bloc, verdict]


## La mention d'un bonus conditionnel : « (dont +2 contre feu) ». Elle ne paraît QUE quand un bonus a joué, donc un
## jet ordinaire s'écrit comme avant.
##
## LE BONUS EST DÉJÀ DANS LE TOTAL (`valeur`) : c'est la RÈGLE qui l'y a mis.
static func _mention_du_bonus(details: Dictionary) -> String:
	var bonus := int(details.get("bonus", 0))
	if bonus == 0:
		return ""
	var mots := PackedStringArray()
	for mot in (details.get("bonus_types", []) as Array):
		mots.append(str(mot))
	var contre := Traduction.texte_formate("COMBAT_LOG_MENTION_DU_BONUS_TEXT_CONTRE", ["/".join(mots)]) if not mots.is_empty() else ""
	return Traduction.texte_formate("COMBAT_LOG_MENTION_DU_BONUS_TEXT_DONT",
		[GameConstants.formater_modificateur(bonus), contre])


## La formule des dégâts, telle que le classeur l'écrit : la stat qui donne les dégâts ET SA VALEUR, ce que le
## POUVOIR y ajoute, la stat qui les défend ET LA SIENNE — puis le facteur, quand il a changé quelque chose :
##
##     [magie 96 | 136 | mdf 0]        [attaque 228 | defense 62 | ×0,36]
##
## Les valeurs viennent TOUTES du coup résolu (`ResultatAttaque.formule_degats`, voir ReglesD100.valeurs_degats) :
## rien n'est recalculé ici, sinon les dés seraient relancés.
##
## LE FACTEUR N'APPARAÎT QUE S'IL A CHANGÉ QUELQUE CHOSE (résistances, posture de défense) ; à 1 il se tait. Sans
## formule (le d20 passe un dictionnaire vide), aucun crochet n'est écrit.
static func _formule_des_degats(formule: Dictionary) -> String:
	if formule.is_empty():
		return ""
	var morceaux := PackedStringArray()
	var stat_degats := str(formule.get("stat_degats", "")).strip_edges()
	if not stat_degats.is_empty() and stat_degats != "aucun":
		morceaux.append("%s %d" % [stat_degats, int(formule.get("valeur_stat", 0))])
	var bonus := int(formule.get("modificateur", 0))
	if bonus != 0:
		morceaux.append(str(bonus))
	var nom_defense := str(formule.get("nom_defense", "")).strip_edges()
	if not nom_defense.is_empty() and nom_defense != "aucun":
		morceaux.append("%s %d" % [nom_defense, int(formule.get("defense", 0))])
	var facteur := float(formule.get("facteur", 1.0))
	if not is_equal_approx(facteur, 1.0):
		morceaux.append("×%s" % ("%.2f" % facteur).replace(".", ",").trim_suffix("0").trim_suffix("0"))
	return " | ".join(morceaux)


## Le jet de l'effet secondaire, dit comme celui de la touche :
##
##     effet secondaire : Jet 45 | mental 8 | mdf 12 [seuil 30] : raté
##
## LE DÉ VIENT DE LA RÈGLE, JAMAIS D'ICI : `ReglesD100.details_effet_secondaire` l'a lancé une fois, pour la
## résolution, et rend tout ce qu'il a mesuré (voir `ActionsDeCombat`). Le journal RECOPIE — un second tirage
## donnerait à la cible une seconde chance de résister.
##
## « TOUJOURS RÉUSSI » SE DIT, sans dé : quand `touche_toujours` du classeur est allumée, la règle ne tire RIEN —
## même mot que sur la touche, plutôt qu'un « Jet 0 ».
##
## Le VERDICT GARDE SA COULEUR (vert réussi, rouge raté).
static func detail_de_l_effet_secondaire(details: Dictionary) -> String:
	if details.is_empty():
		return ""
	# UN SEUIL DE 0 (« Eff TV » du classeur, qui « réussit toujours ») REÇOIT LE MÊME TRAITEMENT QUE « TOUCHE
	# TOUJOURS ». La règle TIRE quand même son dé (le retirer décalerait la suite du combat), mais il ne décide rien
	# quand ça réussit : le montrer ferait douter d'un résultat acquis.
	#
	# SAUF QUAND ÇA RATE : un seuil de 0 ne peut être manqué que par un ÉCHEC CRITIQUE (voir
	# ReglesD100.details_effet_secondaire, la borne `CRITICAL_FAILURE`) — là le dé COMPTE, on le montre.
	if bool(details.get("touche_toujours", false)) or (
		int(details.get("seuil", 0)) <= 0 and bool(details.get("reussi", false))
	):
		return Traduction.texte_formate("COMBAT_LOG_DETAIL_DE_L_EFFET_SECONDAIRE_TEXT_3", [Traduction.texte(MOT_DU_TOUCHER_AUTO)])
	var attaque := _nom_de_stat(str(details.get("stat_attaque", "")), GameConstants.get_nom_attaque())
	var defense := _nom_de_stat(str(details.get("stat_defense", "")), GameConstants.get_nom_defense())
	var bloc := Traduction.texte_formate("COMBAT_LOG_DETAIL_DE_L_EFFET_SECONDAIRE_TEXT_SEUIL", [
		Traduction.texte(MOT_DU_JET), int(details.get("jet", 0)),
		attaque, int(details.get("valeur_attaque", 0)),
		defense, int(details.get("valeur_defense", 0)),
		int(details.get("seuil", 0)),
	])
	var reussi := bool(details.get("reussi", false))
	var verdict := colore(
		Traduction.texte("COMMON_REUSSI_TEXT") if reussi else Traduction.texte("COMBAT_LOG_DETAIL_DE_LA_SAUVEGARDE_TEXT_RATE"),
		GameConstants.COULEUR_SOIN if reussi else GameConstants.COULEUR_MISS
	)
	# Le mot « effet secondaire » en tête : la parenthèse porte DÉJÀ le jet de la touche.
	return Traduction.texte_formate("COMBAT_LOG_DETAIL_DE_L_EFFET_SECONDAIRE_TEXT_5", [bloc, verdict])


## Les mots d'un coup, et ce qu'une capacité a fait, écrits une seule fois pour les deux écrans : mêmes faits, mêmes
## mots, puisque c'est la MÊME résolution (le même rapport de la couche).
static func phrase_du_coup(resultat: ResultatAttaque, element: GameConstants.TypeDegats) -> String:
	var morceaux := PackedStringArray()
	if resultat.est_critique():
		morceaux.append(Traduction.texte("COMBAT_LOG_PHRASE_DU_COUP_SANS_DEGATS_TEXT_CRITIQUE"))
	if resultat.degats > 0:
		# LA COULEUR DES DÉGÂTS SE POSE ICI : `phrase_de_degats` reste PURE (elle rend le texte exact), la couleur
		# est une mise en scène, comme celles d'une attaque d'arme dans `verdict_du_coup`.
		morceaux.append(colore(phrase_de_degats(resultat.degats, element), GameConstants.COULEUR_DEGATS))
	elif resultat.soins <= 0:
		var mot := phrase_de_l_issue(resultat)
		if not mot.is_empty():
			morceaux.append(mot)
	if resultat.soins > 0:
		morceaux.append(Traduction.texte_formate("COMBAT_LOG_VERDICT_DU_COUP_TEXT_ABSORBE", [resultat.soins]))
	return " · ".join(morceaux)


## LE MOT DE L'ISSUE quand le coup n'a rien donné : « raté », « effleuré », « échec critique ».
## Vide pour une touche normale — là, ce sont les dégâts qui parlent.
static func phrase_de_l_issue(resultat: ResultatAttaque) -> String:
	match resultat.issue:
		ResultatAttaque.Issue.RATE:
			# Le coup perdu AVANT le dé (dissimulation) se dit, sinon le joueur croit à un mauvais jet de sa part
			# (voir FicheEntite.dissimulation).
			return Traduction.texte("COMBAT_LOG_PHRASE_DE_L_ISSUE_TEXT_RATE_DISSIMULE") if resultat.dissimule else Traduction.texte("COMBAT_LOG_DETAIL_DE_LA_SAUVEGARDE_TEXT_RATE")
		ResultatAttaque.Issue.EFFLEURE:
			return Traduction.texte("COMBAT_LOG_PHRASE_DE_L_ISSUE_TEXT_EFFLEURE")
		ResultatAttaque.Issue.ECHEC_CRITIQUE:
			return Traduction.texte("COMBAT_LOG_PHRASE_DE_L_ISSUE_TEXT_ECHEC_CRITIQUE")
	return ""


## Le bilan des dégâts : « 12 dégâts de feu ». C'est ce que la cible a RÉELLEMENT encaissé (résistances et réductions
## déjà passées), donc le même chiffre que le mot flottant.
static func phrase_de_degats(degats: int, type_degats: GameConstants.TypeDegats) -> String:
	var mot := Traduction.texte("COMMON_DEGAT_TEXT") if degats <= 1 else Traduction.texte("COMMON_DEGATS_TEXT_2")
	var element := ""
	if type_degats != GameConstants.TypeDegats.AUCUN:
		element = avec_de(GameConstants.get_nom_type_degats(type_degats).to_lower())
	return Traduction.texte_formate("%d %s%s", [degats, mot, element])


## « de feu », « d'acide » : ce qui se colle APRÈS un mot — l'espace compris, avec l'élision devant une voyelle.
## Les noms de types du jeu sont écrits pour une LISTE (« Feu »), pas pour une phrase.
static func avec_de(mot: String) -> String:
	if mot.is_empty():
		return ""
	var premiere := mot.substr(0, 1)
	if premiere in ["a", "e", "i", "o", "u", "é", "è", "ê", "à"]:
		return " " + Traduction.texte("JOURNAL_DE_COMBAT_ELISION_VOYELLE_TEXT") + mot
	return " " + Traduction.texte("JOURNAL_DE_COMBAT_LIAISON_CONSONNE_TEXT") + " " + mot


## Tout ce qu'une capacité a fait, cible par cible, dans l'ORDRE où elle l'a fait (voir
## combat.gd::executer_capacite) : la résistance d'abord, puis LE COUP (le jet, le critique, le raté, les dégâts de
## l'élément), puis les effets un par un, puis l'état — posé, ou refusé par sa sauvegarde.
##
## `nom_colore` vient de l'écran : c'est LUI qui sait qui est un héros (voir `nom_de`). `cap` sert à nommer la
## capacité dans les deux refus (« résiste à Foi », « résiste à l'état de »).
static func bilans_du_rapport(
	rapport: Dictionary, cap: FicheCapacite, nom_colore: Callable,
	seuil: String = "", texte_attaque: String = "", params_d100: ParametresD100 = null
) -> Array[Dictionary]:
	var bilans: Array[Dictionary] = []
	for entree in (rapport.get("par_cible", []) as Array):
		var detail: Dictionary = entree
		var cible: FicheEntite = detail["cible"]
		if cible == null:
			continue
		# Où commence ce que CETTE cible a reçu : c'est ce qui permet de dire « toucher auto » à la fin, et
		# seulement si le pouvoir lui a réellement fait quelque chose.
		var a_partir_d_ici := bilans.size()
		# LA RÉSISTANCE, AVANT TOUT LE RESTE : une cible qui résiste n'est jamais atteinte, et les autres cibles de
		# la capacité ne sont pas concernées.
		if bool(detail.get("resiste", false)):
			bilans.append({
				"cible": cible,
				"texte": Traduction.texte_formate("COMBAT_LOG_BILANS_DU_RAPPORT_TEXT_RESISTE", [
					nom_colore.call(cible), nom_de_capacite(cap.nom if cap != null else "")
				]),
			})
			continue

		# LE COUP, quand il y en a un : LE JET ET LES DÉGÂTS SONT UN SEUL BILAN — « Jet 14 | Att 67 (seuil 40) | Déf
		# 62 | 12 dégâts de feu » (voir `detail_du_coup_de_pouvoir`).
		var resultat: ResultatAttaque = detail.get("resultat", null)
		if resultat != null:
			# LES DÉGÂTS NE SE DISENT QU'UNE FOIS : quand la couche les a déjà annoncés (voir
			# `la_couche_dit_les_degats`), la parenthèse garde le jet, le verdict et le critique.
			_noter(bilans, cible, detail_du_coup_de_pouvoir(
				resultat, seuil, texte_attaque, detail.get("element", GameConstants.TypeDegats.MAGIQUE),
				params_d100, not la_couche_dit_les_degats(detail, cible)
			))

		# L'EFFET SECONDAIRE, JUSTE APRÈS LE COUP : son propre jet, dit comme celui de la touche (voir
		# `detail_de_l_effet_secondaire`). La couche l'a résolu une fois dans le rapport (voir ActionsDeCombat,
		# `detail["effet_secondaire"]`).
		var secondaire: Dictionary = detail.get("effet_secondaire", {})
		if not secondaire.is_empty():
			_noter(bilans, cible, detail_de_l_effet_secondaire(secondaire))

		# LES EFFETS, un par un, avec les phrases que la couche a mesurées pour chacun.
		# `etat_montre` DIT QU'UN EFFET A POSÉ UN ÉTAT : il empêche la ligne « résiste » ci-dessous de le contredire.
		var etat_montre := false
		for ligne in (detail.get("lignes", []) as Array):
			var concernee: FicheEntite = ligne["cible"]
			if concernee == null:
				concernee = cible
			for phrase in (ligne["phrases"] as Array):
				_noter(bilans, concernee, str(phrase).strip_edges())
			# LES ÉTATS SE LISENT SUR CE QUI A ÉTÉ POSÉ, JAMAIS SUR CE QUE L'EFFET DÉCLARE : `etats_poses` est la
			# mesure du module (voir ResultatEffets.ajouter), sinon une cible INSENSIBLE passerait sous silence.
			# La clé se lit avec son défaut : une ligne montée à la main n'en a pas, ce qui vaut « aucun état posé ».
			if not (ligne.get("etats_poses", PackedStringArray()) as PackedStringArray).is_empty():
				etat_montre = true

		# L'ÉTAT ENFIN : posé, sa phrase est la DERNIÈRE que la couche a écrite ; refusé, on le DIT.
		if bool(detail.get("etat_pose", false)) and not etat_montre:
			var phrases: Array = detail.get("phrases", [])
			if not phrases.is_empty():
				_noter(bilans, cible, str(phrases[phrases.size() - 1]).strip_edges())
		elif cible.est_vivant() and not etat_montre and cap != null and not cap.get_etat_pose().is_empty():
			_noter(bilans, cible, Traduction.texte_formate("COMBAT_LOG_BILANS_DU_RAPPORT_TEXT_RESISTE_ETAT", [
				nom_colore.call(cible), nom_de_capacite(cap.nom)
			]))

		# « TOUCHER AUTO » : le pouvoir a fait quelque chose à cette cible SANS tirer un seul dé (un soin, un renfort,
		# un sommeil), et il le dit à la place du jet. SEULEMENT s'il lui a réellement fait quelque chose : sinon la
		# cible garde sa seule ligne, sans parenthèse vide.
		if resultat == null and bilans.size() > a_partir_d_ici:
			bilans.insert(a_partir_d_ici, { "cible": cible, "texte": Traduction.texte(MOT_DU_TOUCHER_AUTO) })
	return bilans


## Une phrase de plus, et jamais une phrase vide : les fonctions du dessus en rendent souvent (un coup normal n'a
## pas de mot d'issue, un effet sans phrase n'en a pas non plus).
static func _noter(bilans: Array[Dictionary], cible: FicheEntite, texte: String) -> void:
	if texte.is_empty():
		return
	bilans.append({ "cible": cible, "texte": texte })


static func bilans_de_capacite(bilans: Array[Dictionary]) -> Array[String]:
	var cibles: Array[FicheEntite] = []
	for bilan in bilans:
		var cible: FicheEntite = bilan["cible"]
		if not cibles.has(cible):
			cibles.append(cible)
	var plusieurs := cibles.size() > 1

	var phrases: Array[String] = []
	for bilan in bilans:
		var cible: FicheEntite = bilan["cible"]
		var texte: String = bilan["texte"]
		# Le même mot que sur une attaque d'arme : ce bilan a ACHÉVÉ sa cible. Seulement sur un bilan de DÉGÂTS —
		# « Ragnar : +8 PV (mort) » n'aurait aucun sens.
		if cible != null and not cible.est_vivant() and texte.contains(Traduction.texte("COMMON_DEGAT_TEXT")):
			texte += Traduction.texte("COMBAT_LOG_BILANS_DE_CAPACITE_TEXT_NOTE")
		phrases.append("%s : %s" % [cible.nom, texte] if plusieurs else texte)
	return phrases
