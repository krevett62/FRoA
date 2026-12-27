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
## ⭐⭐⭐⭐⭐ ET DEPUIS LE 5 JANV. 2027 ELLES SUIVENT AUSSI LA STATISTIQUE JOUÉE : quand le résultat porte les deux
## clés que la règle a lues (`ResultatAttaque.stat_attaque` / `stat_defense`), c'est LEUR NOM qui s'écrit — « Jet 43
## | Dextérité 42 | Agilité 30 | 8 dégâts » pour une attaque de personnage, dont la touche ne se joue pas sur les
## dérivées du classeur. Les mots de `GameConstants` restent le DÉFAUT, celui des systèmes qui ne se prononcent pas
## (le d20) et des clés muettes (`get_nom_de_la_stat_de_touche` rend alors une chaîne vide).
##
## ⚠️ `texte_attaque` est la valeur écrite par les RÈGLES de l'écran appelant (`regles.texte_attaque`) : le
## bonus total du d20 — la seule caractéristique ne dirait pas ce que la maîtrise et l'arme magique y
## ajoutent —, ou la valeur d'attaque du d100, qui est déjà un tout. Vide, on écrit la valeur brute.
## ⭐⭐⭐ LES CHIFFRES D'UN COUP, ET SON VERDICT — SÉPARÉS, PARCE QU'UN POUVOIR NE DIT PAS LES SIENS DE LA MÊME
## FAÇON (16 déc. 2026, demande de l'auteur : « ce n'est pas possible d'avoir les détails de l'attaque entre
## parenthèses après celle-ci sans une ligne XXXX attaque en plus ? et le détail des dégâts également »).
##
## ⚠️⚠️ LA FORME EST MAINTENANT CELLE QU'IL A ÉCRITE : les détails entre parenthèses, SUR LA MÊME LIGNE —
## « Chaz attaque Lashiec (Jet 40 | Att 129 | Déf 0 | 203 dégâts) ». Les deux morceaux qui la composent :
##   • `chiffres_du_coup` — le dé, ce qui attaque, ce qui défend, SANS verdict ;
##   • `verdict_du_coup` — ce qui est arrivé, coloré (« 12 dégâts », « Raté », « CRITIQUE », « absorbe 4 »).
## Un POUVOIR, lui, remplace le verdict par SA phrase (`phrase_du_coup`), qui seule dit l'ÉLÉMENT des dégâts
## (« 203 dégâts de lumière » et non « 203 dégâts ») — voir `detail_du_coup_de_pouvoir`.
static func chiffres_du_coup(resultat: ResultatAttaque, texte_attaque: String = "") -> String:
	if resultat == null:
		return ""
	# ⭐⭐⭐ UN SYSTÈME PEUT DONNER SES DEUX POURCENTAGES PLUTÔT QUE SON DÉ (21 déc. 2026, mode stratégique —
	# demande de l'auteur : « affiche juste les Hit et Crit % ; vu que la Chance entre aussi dans le calcul, tout
	# afficher ferait beaucoup d'infos »). Les règles les ont mesurés et posés sur le résultat (voir
	# ResultatAttaque.pourcentage_toucher) ; le journal, lui, n'en sait pas plus — il les montre.
	# ⚠️ SANS EUX (-1), la ligne d'hier s'écrit mot pour mot : le d20 et le d100 ne changent pas d'un caractère.
	if resultat.pourcentage_toucher >= 0:
		return "Toucher %d %% · Critique %d %%" % [resultat.pourcentage_toucher,
			maxi(0, resultat.pourcentage_critique)]
	var jet: int = resultat.jet        # Dé brut, quelle que soit sa taille (1d20 ou 1d100)
	var total: int = resultat.attaque  # Ce qui attaque : total d20, ou la valeur d'attaque en d100
	var defense: int = resultat.defense # Ce qui défend : la CA en d20, la Défense en d100

	var ce_qui_attaque := texte_attaque
	if ce_qui_attaque.is_empty():
		ce_qui_attaque = str(total) # système sans vocabulaire : la valeur brute, telle quelle
	# ⭐⭐⭐⭐⭐ LES DEUX MOTS SUIVENT LA STATISTIQUE QUI A JUGÉ LE COUP (5 janv. 2027, retour de l'auteur : « il
	# indique att def pour la touche alors que c'est dextérité agilité mais les valeurs semblent bonnes juste les
	# labels des stats ») : la RÈGLE sait quelle colonne elle a lue et le dit dans le résultat (`stat_attaque` /
	# `stat_defense`) ; la présentation, elle, ne peut que la nommer. Une attaque de personnage touche donc sur la
	# Dextérité contre l'Agilité, un pouvoir du classeur sur les dérivées de ses colonnes (« Att »/« Déf » — sa
	# ligne ne bouge pas d'un caractère), et un système qui ne se prononce pas (le d20) garde les mots d'hier.
	var mot_attaque := GameConstants.get_nom_de_la_stat_de_touche(resultat.stat_attaque)
	var mot_defense := GameConstants.get_nom_de_la_stat_de_touche(resultat.stat_defense)
	var nom_du_jet := mot_attaque if not mot_attaque.is_empty() else GameConstants.get_nom_attaque()
	var nom_de_la_defense := mot_defense if not mot_defense.is_empty() else GameConstants.get_nom_defense()
	return "%s %d | %s %s | %s %d" % [
		MOT_DU_JET, jet, nom_du_jet, ce_qui_attaque, nom_de_la_defense, defense
	]


## LE VERDICT, COLORÉ — et la marque des morts, quand l'écran sait que sa cible est tombée.
##
## ⚠️ L'ÉTAT DE LA CIBLE EST UN PARAMÈTRE, pas une lecture du résultat : le journal ne devine pas l'état du monde,
## c'est l'écran qui sait si sa cible est encore debout (voir `defenseur.est_vivant()`).
static func verdict_du_coup(resultat: ResultatAttaque, cible_vivante: bool = true) -> String:
	if resultat == null:
		return ""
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

	# ⭐ LE MOT QUI SAUTE AUX YEUX : un coup qui ACHÈVE sa cible le dit, tout de suite après les dégâts —
	# « 12 dégâts (mort) ». Un groupe de cinq monstres identiques montre bien son sprite, sa pile et son
	# compteur, mais rien n'y crie qu'il en est tombé un.
	var marque := ""
	if not cible_vivante:
		marque = colore("(mort)", GameConstants.COULEUR_DEGATS)
	return "%s%s" % [colore(bilan, couleur_bilan), marque]


## LE CONTENU DE LA PARENTHÈSE d'une attaque d'arme : ses chiffres, puis son verdict — suivi, pour le d100, du
## MÊME détail de dégâts qu'une capacité (voir `_formule_des_degats`).
##
## ⭐⭐⭐ « SUR UNE ATTAQUE JE N'AI PAS LE DÉTAIL DES DÉGÂTS (JUSTE 91) » (auteur, 16 déc. 2026) : une attaque d'arme est
## résolue par la MÊME règle que le classeur, et ses morceaux voyagent déjà dans le résultat (`formule_degats`) — elle
## a donc droit au même crochet, sans que la règle recalcule rien. ⚠️ La formule arrive juste APRÈS le verdict, donc
## « CRITIQUE : 91 dégâts [attaque 228 | defense 62 | ×0,36] » se lit de gauche à droite : le résultat, puis de quoi
## il vient. ⚠️ Sans `params_d100` (le d20), la ligne reste exactement celle d'avant.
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


## ⭐⭐⭐ L'ATTAQUE D'ARME, EN UNE SEULE LIGNE : « Ragnar attaque Kobold (Jet 14 | Att 67 | Déf 62 | 12 dégâts) ».
## ⚠️ ELLE EN FAISAIT DEUX (l'annonce, puis les chiffres à la ligne suivante) : c'est la forme que l'auteur a
## demandé de replier, pour que le journal ne prenne pas quatre lignes là où deux suffisent.
## ⚠️ `params_d100` suit : quand le combat est celui du classeur, la ligne porte AUSSI le détail des dégâts (voir
## `detail_du_coup`). Le d20 n'en passe pas, et sa ligne ne bouge pas d'un mot.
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
		return "%s n'a plus de cible valide !" % attaquant

	return "%s attaque %s (%s)" % [
		attaquant, nom_defenseur, detail_du_coup(resultat, texte_attaque, cible_vivante, params_d100)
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

## ⭐⭐⭐ LE MOT D'UN POUVOIR QUI NE TIRE AUCUN DÉ : « toucher auto ». Demande de l'auteur (16 déc. 2026, sa forme
## exacte : « (toucher auto ou jet|att [seuil]|défense| 203 dégâts de lumière) »). ⭐ Il occupe la même place que les
## chiffres d'un jet : un pouvoir qui frappe, soigne ou endort sans rien tirer le DIT, au lieu de laisser un vide que
## le joueur prend pour un oubli. ⚠️ Un pouvoir qui ne produit RIEN garde sa seule ligne : on n'écrit pas de
## parenthèse pour ne rien dire.
const MOT_DU_TOUCHER_AUTO: String = "toucher auto"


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


## LA LIGNE DU JOURNAL d'une capacité : « Alys utilise Foi sur Guerrier1 (35 dégâts de feu) ». ⭐ `cibles`
## NOMME LA VICTIME (voir `sur_qui`) : « le kobold lance Coup de gourdin ! » ne disait pas sur QUI, et le joueur ne
## pouvait pas relire qui avait pris le coup. ⭐⭐ Et une capacité qui n'a rien produit garde sa seule ligne — on ne
## fait pas cliquer le joueur pour lire un vide.
##
## ⚠️⚠️ LE DÉTAIL SE REND DANS LA PARENTHÈSE, PLUS APRÈS UNE FLÈCHE (16 déc. 2026, demande de l'auteur : « les
## détails de l'attaque entre parenthèses après celle-ci ») : « Chaz utilise Nathu sur Lashiec (Jet 40 | Att 129
## (seuil 0) | Déf 0 | 203 dégâts de lumière) ». Les bilans sont donc le CONTENU de la parenthèse, joints par « · »
## comme ils l'étaient après la flèche — et le jet, lui, arrive DÉJÀ fusionné avec la phrase de son coup (voir
## `detail_du_coup_de_pouvoir`), parce que les deux parlent du même coup.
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
	return "%s (%s)" % [ligne, " · ".join(bilans)]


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
## ⭐⭐⭐ LE JET DE TOUCHE D'UN POUVOIR (16 déc. 2026, retour de l'auteur : « toujours aucune info dans le journal sur
## les capacités spéciales, pas de jets de dés ou de sauvegarde affichés ni de seuil/DD »).
##
## ⚠️⚠️ C'EST LA LIGNE D'UNE ATTAQUE, À UNE CHOSE PRÈS : LE SEUIL DU CLASSEUR, écrit à côté de la valeur d'attaque —
## « Jet 14 | Att 67 (seuil 40) | Déf 62 | Raté ». C'est le « DD » du d100 : sans lui, le joueur lit un raté sans
## savoir contre quoi il luttait. Le seuil est passé en TEXTE, tel que le classeur l'écrit (« 40 », ou le nom d'une
## stat quand sa colonne en porte un).
##
## ⭐⭐⭐ LE CONTENU DE LA PARENTHÈSE D'UN POUVOIR : ses chiffres (le seuil du classeur compris), puis SA phrase —
## celle qui seule nomme l'ÉLÉMENT des dégâts (« 203 dégâts de lumière » et non « 203 dégâts »).
##
## ⚠️⚠️ C'EST ICI, ET NULLE PART AILLEURS, QUE LES DEUX SE REJOIGNENT : les deux écrans l'appellent, donc ils ne
## peuvent pas raconter le même coup de deux façons. Avant, chacun écrivait la ligne du JET puis la ligne du
## POUVOIR, et le joueur lisait deux fois les mêmes dégâts (« 203 dégâts » puis « 203 dégâts de lumière ») — la
## demande de l'auteur est de n'en garder qu'une seule, repliée entre parenthèses.
##
## ⚠️ Le seuil est passé en TEXTE, tel que le classeur l'écrit (« 40 », ou le nom d'une stat quand sa colonne en
## porte un) : c'est le « DD » du d100, et sans lui le joueur lit un raté sans savoir contre quoi il luttait.
## ⭐⭐⭐ LA FORME d100 DE LA PARENTHÈSE — ÉCRITE PAR L'AUTEUR (16 déc. 2026, ses mots : « la ligne doit se lire
## NomA lance Capacité sur NomB (si option touche toujours -> toucher auto sinon Jet|stat attaque|stat defense
## [seuil], XXX dégâts de "Element" [stats dégats|effet pouvoir|stat defense degats] et si effet secondaire : jet
## vs seuil comme pour l'attaque avec les détails…) ») :
##
##     Chaz utilise Nathu sur Lashiec (toucher auto, 187 dégâts de lumière [magie | 160 | mdf])
##     Raja lance Foudre sur Yéti (Jet 43 | Att 128 | Déf 0 [seuil 40], 187 dégâts de foudre [magie | 160 | mdf])
##
## ① L'OPTION « TOUCHE TOUJOURS » REMPLACE TOUT LE BLOC DU JET — « si option touche toujours -> toucher auto ».
##    ⚠️⚠️ LE DÉFAUT QU'ON FERME ICI : `nathu.tres` porte `touche_toujours = true` (l'auteur l'a montré par sa
##    capture), et le journal affichait quand même « Jet 89 | Att 128 (seuil 0) | Déf 0 » — le joueur lisait un dé
##    qui ne décidait rien, alors que le pouvoir touche de toute façon.
## ② SINON le jet, la VALEUR qui attaque, celle qui défend, puis le SEUIL du classeur entre crochets. ⚠️ Quand le
##    classeur NOMME ses stats (« magie », « mdf »), c'est CE NOM qui s'affiche à la place du mot générique
##    (« Att », « Déf ») : la ligne dit donc AVEC QUOI le pouvoir attaque et défend, comme le classeur l'écrit.
## ③ LES DÉGÂTS, leur ÉLÉMENT, puis la formule du classeur entre crochets : la stat de dégâts, ce que le POUVOIR y
##    ajoute (sa colonne de bonus), la stat de défense de dégâts — « [magie | 160 | mdf] ».
##
## ⚠️⚠️ TOUT CECI SEULEMENT QUAND `params_d100` EST FOURNI : sans lui (le d20, qui passe `null`), le texte est
## EXACTEMENT celui d'avant, au mot près. L'auteur l'a dit : « pour le d20 … pour l'instant tu n'y touches pas ».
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
		# ⚠️ La formule du classeur ne se colle qu'aux dégâts RÉELS : « raté [magie 96 | ...] » ne voudrait rien
		# dire, et un coup qui n'a rien produit garde son seul mot.
		var formule := _formule_des_degats(resultat.formule_degats)
		if resultat.degats > 0 and not formule.is_empty():
			phrase = "%s [%s]" % [phrase, formule]
		if phrase.is_empty():
			return bloc
		# ⭐ LA VIRGULE DE L'AUTEUR entre les deux moitiés (le jet, puis les dégâts) : c'est SA forme, et elle
		# distingue les deux temps du coup — alors que « | » sépare les morceaux d'un même temps.
		return "%s, %s" % [bloc, phrase]
	# ⚠️ La valeur vient de l'écran quand il en a un mot (`regles.texte_attaque` : le bonus du d20, la valeur
	# d'attaque du d100), et de la brute sinon — exactement la règle de `chiffres_du_coup`.
	var attaque := texte_attaque
	if attaque.is_empty():
		attaque = str(resultat.attaque)
	if not seuil.strip_edges().is_empty():
		attaque = "%s (seuil %s)" % [attaque, seuil.strip_edges()]
	# ⭐⭐⭐ LES DÉGÂTS NE SE DISENT QU'UNE FOIS (17 déc. 2026 — retour de l'auteur : « quand le dark lord attaque
	# j'ai toujours X dégâts de magique affiché avant Guerrier 1 subit YY dégâts : d'où vient cet affichage de
	# dégâts magiques ? »). ⚠️⚠️ LES DEUX PHRASES NE DONNAIENT PAS LE MÊME CHIFFRE : celle d'ici comptait
	# `resultat.degats` (le jet d'essai de la couche — 22), celle de la COUCHE comptait ce qui tombe vraiment
	# (23, « subit 23 dégâts (1d24+4) »). C'est la couche qui a raison : elle seule connaît les défenses, la
	# résistance et la formule. ⇒ `montrer_les_degats` le dit (voir `la_couche_dit_les_degats`) : quand la
	# couche a parlé, on ne garde ici que le jet, le VERDICT et le critique.
	var phrase := phrase_du_coup(resultat, element) if montrer_les_degats else phrase_du_coup_sans_degats(resultat)
	if phrase.is_empty():
		return chiffres_du_coup(resultat, attaque)
	return "%s | %s" % [chiffres_du_coup(resultat, attaque), phrase]


## LA PHRASE DU COUP SANS LE CHIFFRE DES DÉGÂTS : le critique, l'issue (« raté », « effleuré », « échec
## critique ») et l'absorption — tout ce que la phrase de la couche ne dit PAS. C'est le pendant de
## `phrase_du_coup` : elle sert quand la couche a déjà annoncé les dégâts (voir `la_couche_dit_les_degats`).
static func phrase_du_coup_sans_degats(resultat: ResultatAttaque) -> String:
	if resultat == null:
		return ""
	var morceaux := PackedStringArray()
	if resultat.est_critique():
		morceaux.append("CRITIQUE")
	if resultat.degats <= 0:
		var mot := phrase_de_l_issue(resultat)
		if not mot.is_empty():
			morceaux.append(mot)
	if resultat.soins > 0:
		morceaux.append("absorbe %d" % resultat.soins)
	return " · ".join(morceaux)


## ⭐⭐⭐ LA COUCHE A-T-ELLE DÉJÀ ANNONCÉ LES DÉGÂTS DE CETTE CIBLE ? Ses phrases vivent dans `lignes` (« X subit
## 23 dégâts (1d24+4) »), et c'est CE chiffre qui tombe : quand il est là, le journal ne redit pas les dégâts
## avec les siens (voir `detail_du_coup_de_pouvoir`). ⚠️ Cette fonction ne juge que la FORME de la phrase, la
## même que `ApplicationEffets` écrit depuis toujours (« subit N dégâts ») — pas la moindre donnée du jeu.
static func la_couche_dit_les_degats(detail: Dictionary, cible: FicheEntite) -> bool:
	for ligne in (detail.get("lignes", []) as Array):
		var concernee: FicheEntite = ligne.get("cible", null)
		if concernee != null and concernee != cible:
			continue
		for phrase in (ligne.get("phrases", []) as Array):
			var mot := str(phrase).to_lower()
			if mot.contains("subit") and mot.contains("dégât"):
				return true
	return false


## LE BLOC DU JET, VERSION d100 (voir `detail_du_coup_de_pouvoir`) : « toucher auto » quand l'option du classeur
## dit que le pouvoir touche toujours, sinon le dé, ce qui attaque, ce qui défend, et le seuil entre crochets.
static func _bloc_du_jet_d100(
	resultat: ResultatAttaque, params: ParametresD100, texte_attaque: String, seuil: String
) -> String:
	if params.touche_toujours:
		return MOT_DU_TOUCHER_AUTO
	# ⭐⭐⭐ LES VALEURS SONT CELLES QUE LA RÈGLE A COMPARÉES (`resultat.attaque`), jamais un mot de l'écran dès que le
	# pouvoir nomme SA stat.
	# ⚠️⚠️ LE DÉFAUT QUE L'AUTEUR A TROUVÉ (16 déc. 2026 : « je ne vois pas d'où vient le 228 ? ») : la ligne
	# affichait la valeur d'attaque du SYSTÈME — la stat « attaque » du personnage — À CÔTÉ DU NOM DE LA STAT DU
	# POUVOIR (« intelligence »). Deux nombres différents, et rien pour le dire : le lecteur cherchait 228 dans sa
	# fiche, où `intelligence` vaut 91. ⭐ Le 228 est bien l'intelligence TOTALE du lanceur (base, équipement et bonus
	# compris, ce que la règle compare) ; la fiche, elle, montre la caractéristique de base.
	# ⚠️ Quand le pouvoir ne nomme AUCUNE stat (l'attaque d'arme, ou un pouvoir résolu avec les valeurs par défaut),
	# le mot du système et la valeur d'attaque qu'il reçoit restent ce qu'ils étaient : « Att 130 ».
	var declare_attaque := not params.stat_attaque.strip_edges().is_empty()
	var nom_attaque := _nom_de_stat(params.stat_attaque, GameConstants.get_nom_attaque())
	var valeur_attaque := str(resultat.attaque) if declare_attaque else texte_attaque
	if valeur_attaque.is_empty():
		valeur_attaque = str(resultat.attaque)
	var nom_defense := _nom_de_stat(params.stat_defense, GameConstants.get_nom_defense())
	var bloc := "%s %d | %s %s | %s %d" % [
		MOT_DU_JET, resultat.jet, nom_attaque, valeur_attaque, nom_defense, resultat.defense,
	]
	if not seuil.strip_edges().is_empty():
		bloc += " [seuil %s]" % seuil.strip_edges()
	return bloc


## LE NOM D'UNE STAT DU CLASSEUR, tel qu'il l'écrit (« magie », « mdf »). ⚠️ VIDE, ou « aucun », veut dire « je ne
## dis rien » (voir `ParametresD100.NOMS_DES_STATISTIQUES`) : c'est alors le mot générique du système qui parle
## (« Att », « Déf »), exactement comme avant.
static func _nom_de_stat(nom_du_classeur: String, mot_du_systeme: String) -> String:
	var dit := nom_du_classeur.strip_edges()
	if dit.is_empty() or dit == "aucun":
		return mot_du_systeme
	return dit


## ⭐⭐⭐ LE DÉTAIL D'UN JET DE SAUVEGARDE DU d20, tel que la RÈGLE l'a mesuré (16 déc. 2026, demande de
## l'auteur : « j'aimerais avoir le détail des jets de sauvegarde également en d20 (un peu comme les effets
## secondaires du d100) »). C'est le frère de `detail_de_l_effet_secondaire` : même tête, le vocabulaire du
## système — le d20 dit « Jet 14 | Vigueur 5 | DD 12 », le d100 dit « Jet 45 | mental 8 | mdf 12 [seuil 30] ».
##
## ⚠️⚠️ LE DÉ VIENT DE LA RÈGLE (voir `ReglesD20.details_jet_de_sauvegarde`), JAMAIS D'ICI : un second
## tirage décalerait toute la suite du combat, et donnerait à la cible une seconde chance de résister.
## ⚠️ Rend "" quand l'effet ne demandait aucune sauvegarde, ou quand un système ne les détaille pas (le
## d100, dont les effets se jugent par leur « effet secondaire ») : l'appelant n'a alors rien à ajouter.
static func detail_de_la_sauvegarde(details: Dictionary) -> String:
	if details.is_empty() or not bool(details.get("a_sauvegarde", false)) \
			or not bool(details.get("tire", false)):
		return ""
	var bloc := "%s %d | %s %s%s | DD %d" % [
		MOT_DU_JET, int(details.get("jet", 0)),
		# ⭐ LE SIGNE : une sauvegarde du d20 est un BONUS (« Vigueur +3 »), pas un total — c'est le
		# vocabulaire de la fiche (voir FicheEntite.get_modificateur_de_sauvegarde), et le signe le dit
		# d'un coup d'œil. Un modificateur négatif s'écrit donc « Vigueur −1 », comme partout ailleurs.
		str(details.get("stat", "")).capitalize(), GameConstants.formater_modificateur(int(details.get("valeur", 0))),
		# ⭐⭐⭐ ET LE BONUS CONDITIONNEL SE DIT (18 déc. 2026 — décision de l'auteur : « montrer le bonus et
		# son type ») : le total seul ne dirait jamais qu'un anneau a aidé. « (dont +2 contre feu) ».
		_mention_du_bonus(details),
		int(details.get("dd", 0)),
	]
	var reussi := bool(details.get("reussi", false))
	var verdict := colore(
		"réussi" if reussi else "raté",
		GameConstants.COULEUR_SOIN if reussi else GameConstants.COULEUR_MISS
	)
	return "%s : %s" % [bloc, verdict]


## ⭐⭐⭐ LA MENTION D'UN BONUS CONDITIONNEL (18 déc. 2026) : « (dont +2 contre feu) ». Elle ne paraît QUE
## quand un bonus a joué — un jet ordinaire s'écrit donc exactement comme avant, et le d100, qui ne détaille
## pas ses sauvegardes, n'est pas concerné.
##
## ⚠️ LE BONUS EST DÉJÀ DANS LE TOTAL (`valeur`) : c'est la RÈGLE qui l'y a mis, et le journal ne fait que
## dire d'où il vient. S'il n'était pas compté, un anneau protecteur n'aurait l'air de rien.
static func _mention_du_bonus(details: Dictionary) -> String:
	var bonus := int(details.get("bonus", 0))
	if bonus == 0:
		return ""
	var mots := PackedStringArray()
	for mot in (details.get("bonus_types", []) as Array):
		mots.append(str(mot))
	var contre := " contre %s" % "/".join(mots) if not mots.is_empty() else ""
	return " (dont %s%s)" % [GameConstants.formater_modificateur(bonus), contre]


## LA FORMULE DES DÉGÂTS, telle que le classeur l'écrit : la stat qui donne les dégâts ET SA VALEUR, ce que le
## POUVOIR y ajoute (sa colonne de bonus), la stat qui les défend ET LA SIENNE — puis le facteur, quand il a changé
## quelque chose :
##
##     [magie 96 | 136 | mdf 0]        [attaque 228 | defense 62 | ×0,36]
##
## ⭐⭐⭐ « LA VALEUR DE CHAQUE STAT À CÔTÉ DE SON NOM » (demande de l'auteur du 16 déc. 2026 : « Sur les dégâts de la
## capacité magie et mdf n'affichent pas leur valeurs à côté ») : sans ces nombres, le lecteur voit un nom de stat et
## un bonus, et ne peut pas savoir ce que la stat pesait. ⚠️ Les valeurs viennent TOUTES du coup résolu
## (`ResultatAttaque.formule_degats`, voir ReglesD100.valeurs_degats) : rien n'est recalculé ici, sinon les dés
## seraient relancés et la ligne dirait autre chose que la règle.
##
## ⚠️ LE FACTEUR N'APPARAÎT QUE S'IL A CHANGÉ QUELQUE CHOSE (résistances, posture de défense) : c'est lui qui
## explique « attaque 228, defense 62 » et pourtant « 91 » — sans lui, le chiffre affiché semble sortir de nulle part.
## À 1, il ne dit rien et se tait. ⚠️ Un système sans formule (le d20 passe un dictionnaire vide) n'écrit AUCUN
## crochet : sa ligne reste au mot près.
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


## ⚠️⚠️ ICI VIVAIT « la sauvegarde d'un effet secondaire », sur SA PROPRE LIGNE (« Sauvegarde de Chaz : Mental 12
## contre 40 : raté »). Elle est RETIRÉE le 16 déc. 2026 : l'auteur a demandé que cet effet rejoigne la parenthèse du
## pouvoir, avec SON JET — « et si effet secondaire : jet vs seuil comme pour l'attaque avec les détails » —, et c'est
## `detail_de_l_effet_secondaire` qui l'écrit désormais (le dé lui vient de la règle, jamais d'ici : voir
## ReglesD100.details_effet_secondaire). Les valeurs qu'elle affichait étaient déjà celles du jet ; c'est le DÉ qui
## manquait, et il ne pouvait venir que de la règle.


## ⭐⭐⭐ LE JET DE L'EFFET SECONDAIRE, DIT COMME CELUI DE LA TOUCHE (16 déc. 2026, dernière clause de la phrase de
## l'auteur : « et si effet secondaire : jet vs seuil comme pour l'attaque avec les détails ») :
##
##     effet secondaire : Jet 45 | mental 8 | mdf 12 [seuil 30] : raté
##
## ⚠️⚠️ LE DÉ VIENT DE LA RÈGLE, JAMAIS D'ICI : `ReglesD100.details_effet_secondaire` l'a lancé une fois, pour la
## résolution, et rend tout ce qu'il a mesuré (voir `ActionsDeCombat`). Le journal RECOPIE — il ne relance rien :
## un second tirage donnerait à la cible une seconde chance de résister, et décalerait toute la suite du combat.
##
## ⚠️ « TOUJOURS RÉUSSI » SE DIT, et ne montre aucun dé : quand l'option `touche_toujours` du classeur est allumée,
## le VBA l'écrit en toutes lettres (« if action always success, secondary too ») et la règle ne tire RIEN — le même
## mot que sur la touche, donc, plutôt qu'un « Jet 0 » qui n'a jamais existé.
##
## ⚠️ Le VERDICT GARDE SA COULEUR (vert réussi, rouge raté) : c'est la seule chose que l'ancienne ligne séparée
## apportait, et elle ne doit pas se perdre en rejoignant la parenthèse.
static func detail_de_l_effet_secondaire(details: Dictionary) -> String:
	if details.is_empty():
		return ""
	# ⭐⭐⭐ UN SEUIL DE 0 (« Eff TV » du classeur, que le VBA commente « réussit toujours ») REÇOIT LE MÊME
	# TRAITEMENT QUE L'OPTION « TOUCHE TOUJOURS » — accord de l'auteur (16 déc. 2026 : « même traitement en effet
	# bien vu »). ⚠️ La règle TIRE quand même son dé (elle ne peut pas s'en passer : le retirer décalerait toute la
	# suite du combat), mais il ne décide rien quand ça réussit : le montrer ferait douter d'un résultat acquis.
	#
	# ⚠️⚠️ SAUF QUAND ÇA RATE, ET C'EST LE SEUL CAS : un seuil de 0 ne peut être manqué que par un ÉCHEC CRITIQUE
	# (voir ReglesD100.details_effet_secondaire, la borne `CRITICAL_FAILURE`) — et là le dé COMPTE, donc on le montre.
	# Annoncer « toucher auto » sur un effet refusé serait un mensonge, et c'est la faute qu'on vient de corriger sur
	# la touche.
	if bool(details.get("touche_toujours", false)) or (
		int(details.get("seuil", 0)) <= 0 and bool(details.get("reussi", false))
	):
		return "effet secondaire : %s" % MOT_DU_TOUCHER_AUTO
	var attaque := _nom_de_stat(str(details.get("stat_attaque", "")), GameConstants.get_nom_attaque())
	var defense := _nom_de_stat(str(details.get("stat_defense", "")), GameConstants.get_nom_defense())
	var bloc := "%s %d | %s %d | %s %d [seuil %d]" % [
		MOT_DU_JET, int(details.get("jet", 0)),
		attaque, int(details.get("valeur_attaque", 0)),
		defense, int(details.get("valeur_defense", 0)),
		int(details.get("seuil", 0)),
	]
	var reussi := bool(details.get("reussi", false))
	var verdict := colore(
		"réussi" if reussi else "raté",
		GameConstants.COULEUR_SOIN if reussi else GameConstants.COULEUR_MISS
	)
	# ⭐ Le mot « effet secondaire » en tête : la parenthèse porte DÉJÀ un jet (celui de la touche), et deux jets nus
	# côte à côte ne diraient pas lequel juge quoi.
	return "effet secondaire : %s : %s" % [bloc, verdict]


## ⭐⭐⭐ LES MOTS D'UN COUP, ET CE QU'UNE CAPACITÉ A FAIT (16 déc. 2026 — demande de l'auteur : « pareil sur les
## capacités j'aimerais avoir des détails dans le journal (on n'a aucun jet, sauvegarde, etc...) »).
##
## ⚠️⚠️ CES PHRASES VIVAIENT DANS L'ÉCRAN CLASSIQUE SEUL (`combat.gd::_phrase_du_coup` et ses sœurs), et le plateau
## se contentait des phrases brutes de la couche : il annonçait « X subit 12 dégâts » là où l'autre écran écrit
## « 12 dégâts de feu », et il ne disait RIEN du jet de touche, du critique, du raté ni d'une résistance. ⭐ C'est
## pourtant la MÊME résolution (le même rapport de la couche) : les mêmes faits se disent donc avec les mêmes mots,
## écrits une seule fois — ici, comme le reste de la mise en scène.
static func phrase_du_coup(resultat: ResultatAttaque, element: GameConstants.TypeDegats) -> String:
	var morceaux := PackedStringArray()
	if resultat.est_critique():
		morceaux.append("CRITIQUE")
	if resultat.degats > 0:
		# ⭐⭐⭐ LA COULEUR DES DÉGÂTS SE POSE ICI (21 déc. 2026 — l'auteur a vu qu'« en classique, en d20, les dégâts
		# du journal n'ont pas les couleurs »). ⚠️⚠️ C'ÉTAIT UN PARTAGE INÉGAL : les dégâts d'une ATTAQUE D'ARME
		# passent par `verdict_du_coup`, qui colore la sienne depuis toujours ; ceux d'une CAPACITÉ s'assemblent ici,
		# et rien ne les colorait — un combat d'épées paraissait donc coloré et un pouvoir non, dans les DEUX
		# systèmes (le d100 n'était pas mieux loti : l'auteur le soupçonnait seulement).
		# ⚠️ ET C'EST L'ASSEMBLAGE QUI COLORE, PAS LES MOTS : `phrase_de_degats` reste PURE (elle rend le texte exact
		# que les essais comparent, voir Tests/test_regles_combat.gd) — la couleur est une mise en scène, et la mise
		# en scène vit ici, avec le reste.
		morceaux.append(colore(phrase_de_degats(resultat.degats, element), GameConstants.COULEUR_DEGATS))
	elif resultat.soins <= 0:
		var mot := phrase_de_l_issue(resultat)
		if not mot.is_empty():
			morceaux.append(mot)
	if resultat.soins > 0:
		morceaux.append("absorbe %d" % resultat.soins)
	return " · ".join(morceaux)


## LE MOT DE L'ISSUE quand le coup n'a rien donné : « raté », « effleuré », « échec critique ».
## Vide pour une touche normale — là, ce sont les dégâts qui parlent.
static func phrase_de_l_issue(resultat: ResultatAttaque) -> String:
	match resultat.issue:
		ResultatAttaque.Issue.RATE:
			# Le coup perdu AVANT le dé (dissimulation) se dit, sinon le joueur croit à un mauvais jet de sa part
			# (voir FicheEntite.dissimulation).
			return "raté (dissimulé)" if resultat.dissimule else "raté"
		ResultatAttaque.Issue.EFFLEURE:
			return "effleuré"
		ResultatAttaque.Issue.ECHEC_CRITIQUE:
			return "échec critique"
	return ""


## LE BILAN DES DÉGÂTS : « 12 dégâts de feu ». C'est ce que la cible a RÉELLEMENT encaissé — les résistances et les
## réductions sont déjà passées — donc le même chiffre que le mot flottant.
static func phrase_de_degats(degats: int, type_degats: GameConstants.TypeDegats) -> String:
	var mot := "dégât" if degats <= 1 else "dégâts"
	var element := ""
	if type_degats != GameConstants.TypeDegats.AUCUN:
		element = avec_de(GameConstants.get_nom_type_degats(type_degats).to_lower())
	return "%d %s%s" % [degats, mot, element]


## « de feu », « d'acide » : ce qui se colle APRÈS un mot — l'espace compris, et l'élision française devant une
## voyelle, sans quoi on lirait « dégâtsde feu ». Les noms de types du jeu sont écrits pour une LISTE (« Feu »), pas
## pour une phrase.
static func avec_de(mot: String) -> String:
	if mot.is_empty():
		return ""
	var premiere := mot.substr(0, 1)
	if premiere in ["a", "e", "i", "o", "u", "é", "è", "ê", "à"]:
		return " d'" + mot
	return " de " + mot


## ⭐⭐⭐ TOUT CE QU'UNE CAPACITÉ A FAIT, CIBLE PAR CIBLE, DANS L'ORDRE OÙ ELLE L'A FAIT : les mêmes faits que
## l'écran classique raconte ligne à ligne, assemblés ici pour l'écran qui n'en écrit qu'UNE (le plateau, après sa
## flèche).
##
## ⚠️⚠️ L'ORDRE EST CELUI DE L'ÉCRAN CLASSIQUE (voir combat.gd::executer_capacite), ET C'EST LUI QUI COMPTE : la
## résistance d'abord, puis LE COUP (le jet, le critique, le raté, les dégâts de l'élément), puis les effets un par
## un, puis l'état — posé, ou refusé par sa sauvegarde. Un écran qui lirait `detail["phrases"]` en bloc (ce que le
## plateau faisait) n'aurait ni le jet ni le mot de l'élément, et il annoncerait « subit 12 dégâts » deux fois.
##
## ⚠️ `nom_colore` vient de l'écran : c'est LUI qui sait qui est un héros (voir `nom_de`), et le module ne le
## devine pas. `cap` sert à nommer la capacité dans les deux refus (« résiste à Foi », « résiste à l'état de »).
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
				"texte": "%s résiste à %s." % [
					nom_colore.call(cible), nom_de_capacite(cap.nom if cap != null else "")
				],
			})
			continue

		# LE COUP, quand il y en a un : ⭐⭐⭐ LE JET ET LES DÉGÂTS SONT UN SEUL BILAN — « Jet 14 | Att 67 (seuil 40)
		# | Déf 62 | 12 dégâts de feu » —, parce que les deux parlent du même coup et que la demande de l'auteur
		# est justement de ne plus les lire sur deux lignes (voir `detail_du_coup_de_pouvoir`).
		var resultat: ResultatAttaque = detail.get("resultat", null)
		if resultat != null:
			# ⚠️ LES DÉGÂTS NE SE DISENT QU'UNE FOIS : quand la couche les a déjà annoncés (voir
			# `la_couche_dit_les_degats`), la parenthèse garde le jet, le verdict et le critique, et laisse le
			# chiffre des dégâts — le vrai — à la phrase de la couche.
			_noter(bilans, cible, detail_du_coup_de_pouvoir(
				resultat, seuil, texte_attaque, detail.get("element", GameConstants.TypeDegats.MAGIQUE),
				params_d100, not la_couche_dit_les_degats(detail, cible)
			))

		# ⭐⭐⭐ L'EFFET SECONDAIRE, JUSTE APRÈS LE COUP : son propre jet, dit comme celui de la touche (voir
		# `detail_de_l_effet_secondaire`). ⚠️ La couche l'a résolu UNE fois et l'a mis dans le rapport — le journal ne
		# relance rien, et l'écran non plus (voir ActionsDeCombat, `detail["effet_secondaire"]`).
		var secondaire: Dictionary = detail.get("effet_secondaire", {})
		if not secondaire.is_empty():
			_noter(bilans, cible, detail_de_l_effet_secondaire(secondaire))

		# LES EFFETS, un par un, avec les phrases que la couche a mesurées pour chacun.
		# ⭐⭐⭐ `etat_montre` DIT QU'UN EFFET A POSÉ UN ÉTAT (5 janv. 2027) : il empêche la ligne « résiste »
		# ci-dessous de contredire un effet qui, lui, n'a pas résisté. Le plateau et l'écran de combat doivent dire
		# les mêmes choses, et l'écran se garde exactement de la même façon.
		var etat_montre := false
		for ligne in (detail.get("lignes", []) as Array):
			var concernee: FicheEntite = ligne["cible"]
			if concernee == null:
				concernee = cible
			for phrase in (ligne["phrases"] as Array):
				_noter(bilans, concernee, str(phrase).strip_edges())
			# ⚠️⚠️ LES ÉTATS SE LISENT SUR CE QUI A ÉTÉ POSÉ, JAMAIS SUR CE QUE L'EFFET DÉCLARE (5 janv. 2027) :
			# `etats_poses` est la mesure du module (voir ResultatEffets.ajouter). Avant, une ligne qui déclarait
			# un état et n'avait pas résisté faisait croire que l'état avait été montré — une cible INSENSIBLE
			# passait alors sous silence, et la phrase « résiste » ci-dessous était tue pour rien. Le défaut est le
			# même qu'à l'écran de combat, qui montrait un sigle pour un état que personne ne portait.
			# ⚠️ La clé se lit avec son défaut : une ligne montée à la main — un essai, un rapport ancien — n'en a
			# pas, et « je ne dis rien » vaut « aucun état posé ».
			if not (ligne.get("etats_poses", PackedStringArray()) as PackedStringArray).is_empty():
				etat_montre = true

		# L'ÉTAT ENFIN : posé, sa phrase est la DERNIÈRE que la couche a écrite ; refusé, on le DIT — c'est ce qui
		# manquait le plus au plateau, où un sommeil raté ne laissait aucune trace.
		if bool(detail.get("etat_pose", false)) and not etat_montre:
			var phrases: Array = detail.get("phrases", [])
			if not phrases.is_empty():
				_noter(bilans, cible, str(phrases[phrases.size() - 1]).strip_edges())
		elif cible.est_vivant() and not etat_montre and cap != null and not cap.get_etat_pose().is_empty():
			_noter(bilans, cible, "%s résiste à l'état de %s." % [
				nom_colore.call(cible), nom_de_capacite(cap.nom)
			])

		# ⭐⭐⭐ « TOUCHER AUTO » : le pouvoir a fait quelque chose à cette cible SANS tirer un seul dé (un soin
		# écrit à la main, un renfort, un sommeil), et il le dit à la place qu'occuperait le jet — c'est la forme
		# demandée par l'auteur. ⚠️ SEULEMENT s'il lui a réellement fait quelque chose : un pouvoir qui ne produit
		# rien garde sa seule ligne, sans parenthèse vide.
		if resultat == null and bilans.size() > a_partir_d_ici:
			bilans.insert(a_partir_d_ici, { "cible": cible, "texte": MOT_DU_TOUCHER_AUTO })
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
		# ⭐ Le même mot que sur une attaque d'arme : ce bilan a ACHÉVÉ sa cible. On ne le met que sur un bilan de
		# DÉGÂTS — « Ragnar : +8 PV (mort) » n'aurait aucun sens.
		if cible != null and not cible.est_vivant() and texte.contains("dégât"):
			texte += " (mort)"
		phrases.append("%s : %s" % [cible.nom, texte] if plusieurs else texte)
	return phrases
