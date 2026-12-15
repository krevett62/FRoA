class_name JournalDeCombat
extends RefCounted

## ==============================================================================
## LE JOURNAL DE COMBAT, ÉCRIT UNE SEULE FOIS POUR LES DEUX ÉCRANS
## ==============================================================================
##
## ⭐⭐⭐ POURQUOI CE FICHIER EXISTE (demande de l'auteur, 15 déc. 2026 : « sors le et mets le dans un script
## commun à part pour créer un log qui sera harmonisé comme ça dès qu'on entreprend une modification, elle
## affectera les deux sans avoir à recopier »).
##
## Le combat CLASSIQUE (`Scenes/Battle/combat.gd`) écrivait ses lignes de journal — le dé, les étiquettes du
## système, les couleurs, l'issue — dans son propre fichier. Le combat TACTIQUE, lui, se contentait des
## phrases brutes du moteur : pas de jet, pas de couleur. Deux écrans, deux vérités, et une correction à
## faire deux fois.
##
## Ici vit donc LA mise en scène : une attaque, un jet de touche d'une capacité, un nom cité. Les écrans qui
## s'en servent ne décident plus que de ce qui leur appartient — QUI est un héros et QUI est un monstre —, et
## passent le reste à ces fonctions pures.
##
## ⚠️ TOUT EST `static` : aucun état, aucune dépendance à une scène. Le journal ne connaît ni les équipes ni
## les groupes d'un écran ; il reçoit des noms DÉJÀ COLORÉS (voir `nom_de`, qui prend la seule décision qui
## lui manque en paramètre).
##
## ⚠️ Les couleurs viennent de `GameConstants` (`COULEUR_DEGATS`, `COULEUR_SOIN`, `COULEUR_MISS`,
## `colorer_un_nom`), comme avant : ce fichier déplace la mise en scène, il ne change ni palette ni règle.

## Le mot du dé, commun aux deux systèmes : c'est le seul que le d20 et le d100 partagent.
const MOT_DU_JET: String = "Jet"


## ==============================================================================
## LES NOMS CITÉS
## ==============================================================================

## Un nom coloré, en BBCode : c'est ce qui fait qu'un sort, un piège et un coup d'épée nomment les gens de
## la même façon (voir `GameConstants.colorer_un_nom`).
##
## ⚠️ `est_heros` est LA seule chose que le journal ne peut pas deviner : elle appartient à l'écran, qui seul
## sait qui il a mis d'un côté ou de l'autre. Qui n'est ni héros ni monstre garde le blanc de toujours.
static func nom_de(nom: String, est_heros: bool, connu: bool = true) -> String:
	if nom.is_empty():
		return "quelqu'un"
	if not connu:
		return GameConstants.colorer_une_ligne(nom, Color.WHITE)
	return GameConstants.colorer_un_nom(nom, est_heros)


## Le nom d'une capacité citée dans le journal (« Rune lance [Foi] »). ⚠️ Sans nom, on garde le mot de toujours —
## « une capacité inconnue » —, écrit SANS couleur : c'est ce que l'écran classique disait déjà, et ce n'est pas une
## capacité qu'on nomme, c'est un aveu.
static func nom_de_capacite(nom: String) -> String:
	if nom.is_empty():
		return "une capacité inconnue"
	return GameConstants.colorer_une_ligne(nom, GameConstants.COULEUR_NOM_CAPACITE)


## Un mot mis en avant, avec la couleur qu'on lui donne (utile pour les phrases qui ne sont pas des attaques).
static func colore(texte: String, couleur: Color) -> String:
	return GameConstants.colorer_une_ligne(texte, couleur)


## ==============================================================================
## L'ATTAQUE
## ==============================================================================
##
## La ligne d'une attaque, telle que le CLASSIQUE l'écrit depuis toujours — la déplacer ne devait pas en
## changer un mot :
##
##     Rune attaque Gnoll de la fosse !
##     Jet 43 | Att 42 | Déf 30 | 8 dégâts
##
## ⭐ `main_secondaire` dit que le coup part de la MAIN GAUCHE (voir
## `FicheEntite.get_attaques_de_la_main_secondaire`) : deux coups qui ne diffèrent que par les dégâts seraient
## sinon indiscernables dans le journal, et le lecteur ne saurait pas pourquoi son personnage frappe deux fois.
## Le nom du porteur porte alors l'emplacement (`GameConstants.get_nom_slot`).
##
## ⭐⭐ LES ÉTIQUETTES SUIVENT LE SYSTÈME, jusqu'aux mots : « Jet 16 | Attaque +8 | CA 14 | 7 dégâts » en d20,
## « Jet 43 | Att 42 | Déf 30 | 8 dégâts » en d100. Les deux étiquettes viennent de `GameConstants`
## (`get_nom_attaque` et `get_nom_defense`) : le journal parle la langue de la fiche.
##
## ⚠️ `texte_attaque` est la valeur écrite par les RÈGLES de l'écran appelant (`regles.texte_attaque`) : le
## bonus total du d20 — la seule caractéristique ne dirait pas ce que la maîtrise et l'arme magique y
## ajoutent —, ou la valeur d'attaque du d100, qui est déjà un tout. Vide, on écrit la valeur brute.
static func ligne_attaque(
	nom_attaquant: String, nom_defenseur: String, resultat: ResultatAttaque,
	texte_attaque: String, cible_vivante: bool = true,
	main_secondaire: bool = false, nom_slot: String = ""
) -> String:
	if resultat == null:
		return ""
	var attaquant := nom_attaquant
	if main_secondaire and not nom_slot.is_empty():
		attaquant += " (%s)" % nom_slot
	if not resultat.valide:
		return "%s n'a plus de cible valide !" % attaquant

	var jet: int = resultat.jet        # Dé brut, quelle que soit sa taille (1d20 ou 1d100)
	var total: int = resultat.attaque  # Ce qui attaque : total d20, ou la valeur d'attaque en d100
	var defense: int = resultat.defense # Ce qui défend : la CA en d20, la Défense en d100
	var degats: int = resultat.degats  # Dégâts réellement encaissés après défenses

	var bilan := ""
	var couleur_bilan: Color = GameConstants.COULEUR_MISS
	var mot_degats := "dégât" if degats <= 1 else "dégâts"
	# Le bilan suit l'issue décidée par les règles, pas une formule relue ici.
	match resultat.issue:
		ResultatAttaque.Issue.ECHEC_CRITIQUE:
			bilan = "Échec critique"
		ResultatAttaque.Issue.CRITIQUE:
			bilan = "CRITIQUE : %d %s" % [degats, mot_degats]
			couleur_bilan = Color.GOLD
		ResultatAttaque.Issue.TOUCHE:
			# Touché, mais les résistances / réductions de dégâts peuvent tout annuler.
			if degats > 0:
				bilan = "%d %s" % [degats, mot_degats]
				couleur_bilan = GameConstants.COULEUR_DEGATS
			else:
				bilan = "Touché, mais aucun dégât"
		ResultatAttaque.Issue.EFFLEURE:
			bilan = "Effleuré"
		_:
			# ⭐ Un raté DISSIMULÉ n'est pas un raté ordinaire : le dé n'a jamais été lancé, la cible
			# s'est dérobée (voir FicheEntite.dissimulation). Le joueur doit le lire.
			bilan = "Raté (dissimulé)" if resultat.dissimule else "Raté"

	# L'absorption raconte le coup mieux que les dégâts : on la dit toujours.
	if resultat.soins > 0:
		var mention := "absorbe %d" % resultat.soins
		bilan = mention if degats <= 0 else "%s · %s" % [bilan, mention]
		couleur_bilan = GameConstants.COULEUR_SOIN

	var ce_qui_attaque := texte_attaque
	if ce_qui_attaque.is_empty():
		ce_qui_attaque = str(total) # système sans vocabulaire : la valeur brute, telle quelle
	var ligne_jet := "%s %d | %s %s" % [
		MOT_DU_JET, jet, GameConstants.get_nom_attaque(), ce_qui_attaque
	]

	# ⭐ LE MOT QUI SAUTE AUX YEUX : un coup qui ACHÈVE sa cible le dit, tout de suite après les dégâts —
	# « … | 12 dégâts (mort) ». Un groupe de cinq monstres identiques montre bien son sprite, sa pile et son
	# compteur, mais rien n'y crie qu'il en est tombé un.
	# ⚠️ L'ÉTAT DE LA CIBLE EST UN PARAMÈTRE, pas une lecture du résultat : le journal ne devine pas l'état
	# du monde, c'est l'écran qui sait si sa cible est encore debout (voir `defenseur.est_vivant()`).
	var marque := ""
	if not cible_vivante:
		marque = colore("(mort)", GameConstants.COULEUR_DEGATS)
	return "%s attaque %s !\n%s | %s %d | %s%s" % [
		attaquant, nom_defenseur, ligne_jet, GameConstants.get_nom_defense(), defense,
		colore(bilan, couleur_bilan), marque
	]


## ==============================================================================
## LA CAPACITÉ
## ==============================================================================
##
## Même partage que l'attaque : le journal met en scène, et les écrans ne lui passent que ce qu'il est seul à
## savoir. Ici, ce qu'il ignore, c'est QUI est un héros — c'est pourquoi on lui DONNE la fonction qui colore un nom
## (`nom_colore`, voir `nom_de`) au lieu de le laisser deviner.

## ⭐⭐⭐ LE VERBE EST LE SEUL MOT QUI CHANGE SELON QUI AGIT : un héros UTILISE un pouvoir, une créature le LANCE.
## C'est la règle du journal classique depuis toujours, et elle descend ici telle quelle — deux constantes, pour
## qu'un écran ne puisse pas s'en inventer un troisième.
const VERBE_DU_HEROS: String = "utilise"
const VERBE_DU_MONSTRE: String = "lance"


## Le verbe d'une capacité, selon qui agit (voir les deux constantes ci-dessus).
static func verbe_de_capacite(est_heros: bool) -> String:
	return VERBE_DU_HEROS if est_heros else VERBE_DU_MONSTRE


## SUR QUI LE POUVOIR EST TOMBÉ — demande de l'auteur : « quand un ennemi attaque avec une capacité peux-tu
## préciser la cible (si elle ne cible qu'un personnage) ou alors préciser « sur le groupe » pour un pouvoir
## global ? ». Un pouvoir qui ne prend QU'UN personnage le NOMME ; plusieurs disent « sur le groupe » — le bilan,
## lui, nomme chacun d'eux (voir `bilans_de_capacite`) —, et lancé sur soi, « sur lui-même » : « le kobold lance
## Rage sur le kobold » serait ridicule.
##
## ⚠️⚠️ `nom_colore` EST LA FONCTION DE L'ÉCRAN QUI COLORERA UN NOM (voir `nom_de`), et elle est DEMANDÉE, jamais
## devinée : le journal ne connaît aucun camp, c'est l'écran qui les connaît — c'est exactement le partage posé
## par l'auteur. ⚠️ Et la déduplication se fait sur les CRÉATURES, jamais sur les textes : deux créatures qui
## porteraient le même nom restent deux prises, et le « groupe » se dit quand il y en a vraiment deux.
static func sur_qui(acteur: FicheEntite, cibles: Array[FicheEntite], nom_colore: Callable) -> String:
	var prises: Array[FicheEntite] = []
	for cible in cibles:
		if cible != null and not prises.has(cible):
			prises.append(cible)
	if prises.is_empty():
		return ""
	if prises.size() > 1:
		return " sur le groupe"
	if prises[0] == acteur:
		return " sur lui-même"
	return " sur %s" % nom_colore.call(prises[0])


## LA LIGNE DU JOURNAL d'une capacité : « Alys utilise Foi sur Guerrier1 !  →  35 dégâts de feu ». ⭐ `cibles`
## NOMME LA VICTIME (voir `sur_qui`) : « le kobold lance Coup de gourdin ! » ne disait pas sur QUI, et le joueur ne
## pouvait pas relire qui avait pris le coup. ⭐⭐ Et une capacité qui n'a rien produit garde sa seule ligne — on ne
## fait pas cliquer le joueur pour lire un vide.
##
## ⚠️ `verbe` est fourni par l'écran, qui seul sait qui agit : voir `verbe_de_capacite`.
static func ligne_de_capacite(acteur: FicheEntite, cap: FicheCapacite, bilans: Array[String], verbe: String,
		cibles: Array[FicheEntite], nom_colore: Callable) -> String:
	var nom_du_sort := "" if cap == null else cap.nom
	var ligne := "%s %s %s%s !" % [
		nom_colore.call(acteur), verbe, nom_de_capacite(nom_du_sort), sur_qui(acteur, cibles, nom_colore)
	]
	if bilans.is_empty():
		return ligne
	return "%s  →  %s" % [ligne, " · ".join(bilans)]


## LES PHRASES D'UN BILAN DE CAPACITÉ, prêtes pour le journal. ⚠️ DEUX NOMS DIFFÉRENTS, ET LES DEUX SONT VOULUS :
## le MODULE nomme la cible DANS sa phrase (« La blessée récupère 6 PV », « Le yéti subit 12 dégâts de feu ») —
## c'est un nom de COULEUR, qui dit de quel camp elle est. Ici, l'écran ajoute l'IDENTITÉ quand elle est
## nécessaire : « Yéti A » et « Yéti B » sont deux créatures différentes, et la phrase du module ne les distingue
## pas. Les deux ensemble se lisent « Yéti A : Le yéti subit 12 dégâts de feu » — redondant à l'œil, sans ambiguïté
## à l'usage.
##
## Le nom ne s'ajoute donc que s'il y a PLUSIEURS cibles : « 12 dégâts de feu » se lit tout seul sur un sort à
## cible unique, tandis que « Yéti A : 12 dégâts de feu · Yéti B : 8 dégâts de feu » dit qui a pris quoi.
##
## Chaque bilan est un dictionnaire `{ "cible": FicheEntite, "texte": String }` — la cible et ce qui lui est arrivé.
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
		# ⭐ Le même mot que sur une attaque d'arme : ce bilan a ACHÉVÉ sa cible. On ne le met que sur un bilan de
		# DÉGÂTS — « Ragnar : +8 PV (mort) » n'aurait aucun sens.
		if cible != null and not cible.est_vivant() and texte.contains("dégât"):
			texte += " (mort)"
		phrases.append("%s : %s" % [cible.nom, texte] if plusieurs else texte)
	return phrases
