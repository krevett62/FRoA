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


## Le nom d'une capacités citée dans le journal (« Rune lance [Foi] »).
static func nom_de_capacite(nom: String) -> String:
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
