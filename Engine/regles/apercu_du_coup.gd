class_name ApercuDuCoup
extends RefCounted

## ⭐⭐⭐ CE QU'UN COUP VA DONNER — LA PORTE UNIQUE D'UNE FENÊTRE DE COMBAT (21 déc. 2026).
##
## Demande de l'auteur : « attaquant à gauche, défenseur à droite, on affiche les noms de chacun, un background, puis
## la barre de vie (et mp si existante) de chacun et les valeurs importantes pour toucher (je te laisse regarder) ->
## attention pas les valeurs de la fiche, mais les valeurs modifiées en % avec l'esquive adverse et les équipements
## utilisés ».
##
## ⭐⭐⭐ LES DEUX POURCENTAGES SONT DÉJÀ CE QU'IL DEMANDE, et c'est pour ça qu'il n'y a rien à inventer ici :
## `ReglesStrategiques.chances_de_toucher` soustrait l'ESQUIVE de l'adversaire (2·Speed + Luck) et
## `bonus_de_toucher` y ajoute l'ÉQUIPEMENT TENU. L'écran n'a donc qu'à écrire ce que le mode a jugé.
##
## ⚠️⚠️ IL NE JUGE RIEN LUI-MÊME : il appelle les MÊMES fonctions que le combat, dans le même ordre, et rend des
## nombres prêts à écrire (voir `ReglesD100.resoudre_capacite`, dont le calcul des dégâts est rejoué ici — quatre
## lignes, et un seul endroit à suivre si la règle bouge). Un écran qui recomposerait ces nombres de son côté
## finirait par annoncer autre chose que ce que le dé enregistre.
##
## ⚠️⚠️ IL NE LANCE AUCUN DÉ, ET C'EST UNE RÈGLE, PAS UNE PRÉCAUTION : un affichage qui tire des dés décale TOUS les
## jets qui suivent, et le joueur rejouerait la même partie sans les mêmes coups. Le dé d'une formule de dégâts se
## lit donc à sa MOYENNE (`DiceUtils.get_mean_value`, qui ne lance rien) — et pour une attaque d'ARME, celle du mode
## stratégique, il n'y a aucun dé : la moyenne EST la valeur exacte, et la fourchette rendue est bien celle des règles.
##
## ⭐ CE QU'IL SERT, ET CE QU'IL NE SERT PAS : la FAMILLE DU d100 — donc le mode stratégique, qui en descend —, dont
## il lit les dégâts, les résistances et la variance. ⚠️ Un système écrit sur d'autres règles (le d20, avec sa classe
## d'armure et son dé) aurait SES chiffres à montrer : il n'est pas servi ici, et rien ne lui est inventé.
##
## ⭐ CE QU'IL NE DIT PAS : la chance de toucher d'un système qui n'en donne pas. Le d100 nu, par exemple, se raconte
## avec un dé et un total (la règle du projet, voir `ResultatAttaque.pourcentage_toucher`) : ses deux pourcentages
## valent donc -1, et la fenêtre n'écrit que ce qu'elle sait dire.


## LES DEUX PANNEAUX D'UN COUP, prêts à écrire : celui de l'attaquant, et celui d'en face.
##
## ⚠️ LA CAPACITÉ N'APPARTIENT QU'À L'ATTAQUANT : celui d'en face est jugé sur SON attaque de base (aucune capacité),
## ce qu'il ferait s'il portait un coup à son tour. ⚠️⚠️ Le jeu n'a PAS d'échange automatique — la « riposte »
## n'existe ici que comme EFFET d'une passive (voir `GameConstants.Effect.RIPOSTE`) : le panneau d'en face est donc
## un PROFIL, pas la promesse qu'il frappera. C'est l'écran qui le dit, jamais ce calcul.
static func des_deux_cotes(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	return {
		"attaquant": d_un_attaquant(regles, attaquant, defenseur, capacite),
		"defenseur": d_un_attaquant(regles, defenseur, attaquant, null),
	}


## CE QU'UN COMBATTANT A CONTRE UN AUTRE, en un dictionnaire.
##
## ⭐ FORME — les clés que la fenêtre lit, et elles suffisent à la remplir :
##   • `nom` — le nom de la fiche, tel quel. ⚠️ La COULEUR DU CAMP ne vient pas d'ici : l'écran seul sait qui il a
##     mis d'un côté ou de l'autre (voir `CombatTactique._est_du_cote_des_heros`), et c'est sa règle, pas la mienne ;
##   • `pv`, `pv_max`, `pv_temporaires`, `mp`, `mp_max` — la réserve du moment et son plafond, exactement ce que lit
##     la vignette de combat (`Scenes/Hub/hero_battle_card.gd::actualiser`) : les barres des deux écrans montrent
##     donc la même chose, par construction ;
##   • `toucher`, `critique` — les DEUX POURCENTAGES EN %, ou -1 quand le système n'en donne pas ;
##   • `degats_min`, `degats_max` — la fourchette que les règles annoncent pour ce coup (une fourchette, parce que
##     le système a une variance : annoncer un seul chiffre serait mentir d'un côté ou de l'autre) ;
##   • `arme` — le nom de l'arme tenue en main principale, vide s'il n'y en a pas.
static func d_un_attaquant(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	var pourcentages := _pourcentages(regles, qui, contre, capacite)
	var degats := _degats(regles, qui, contre, capacite)
	return {
		"nom": qui.nom,
		"pv": qui.pv_actuels,
		"pv_max": qui.get_pv_max_totale(),
		"pv_temporaires": qui.get_pv_temporaires(),
		"mp": qui.mp_actuels,
		"mp_max": qui.get_mp_max_totale(),
		"toucher": int(pourcentages.get("toucher", -1)),
		"critique": int(pourcentages.get("critique", -1)),
		"degats_min": degats.x,
		"degats_max": degats.y,
		"arme": _nom_de_l_arme(qui),
	}


## LES DEUX POURCENTAGES DU MODE STRATÉGIQUE — ceux que le combat jugera, l'esquive adverse et l'équipement compris
## (`pourcentages_du_coup` appelle `bonus_de_toucher` et `bonus_de_critique`, donc l'ARME TENUE, et bascule d'un
## profil à l'autre selon que le coup est une arme ou un pouvoir — voir `profil_physique`).
##
## ⚠️ UN SYSTÈME QUI N'EN DONNE PAS rend un dictionnaire VIDE, et les deux clés manquantes laissent -1 : c'est la
## convention du projet (voir `ResultatAttaque.pourcentage_toucher`), et c'est ce qui permet au d20 de traverser
## cette fenêtre sans qu'on lui invente un pourcentage.
static func _pourcentages(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite) -> Dictionary:
	var strategiques := regles as ReglesStrategiques
	if strategiques == null:
		return {}
	return strategiques.pourcentages_du_coup(qui, contre, capacite)


## LA FOURCHETTE DE DÉGÂTS — le MÊME chemin que le combat, sans un dé de lancé :
##   1. ce que la stat de dégâts donne, plus la MOYENNE de la formule (`get_mean_value`, qui ne lance rien) ;
##   2. ce que la stat de défense en retire ;
##   3. le facteur des dégâts : les résistances de la cible, et sa POSTURE de défense ;
##   4. les bornes, avec la variance du système.
##
## ⭐⭐⭐⭐⭐ PLUS AUCUNE DUPLICATION DEPUIS LE 24 DÉC. 2026 : la règle a sa porte (`ReglesD100.valeurs_degats`, que
## `resoudre_capacite` appelle AUSSI) et ce fichier la lui demande, `du_peuple` compris — la règle le construit
## elle-même quand il est vide, donc l'aperçu reçoit exactement le paquet du dé.
##
## ⚠️⚠️ C'EST CE QUI MANQUAIT POUR QUE LES BONUS CONDITIONNELS DU TRIANGLE COMPTENT ICI (retour de l'auteur : « les
## effets bonus/malus qu'on a introduits avec les variables du triangle fonctionnent bien pour la précision, mais pas
## pour l'estimation des dégâts ») : recopier la seule statistique les laissait tous de côté, et un « +2 contre les
## lances » s'affichait dans la fenêtre sans y compter.
static func _degats(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite) -> Vector2i:
	if regles == null:
		return Vector2i.ZERO
	var params: ParametresD100 = regles.parametres_de(capacite)
	# ⭐⭐⭐⭐⭐ LE PAQUET DES DÉGÂTS SE DEMANDE À LA RÈGLE, IL NE SE RECOMPOSE PAS (24 déc. 2026, retour de l'auteur :
	# « les effets bonus/malus qu'on a introduits avec les variables du triangle fonctionnent bien pour la précision,
	# mais pas pour l'estimation des dégâts »).
	#
	# ⚠️⚠️ CE FICHIER RECOPIAIT `get_stat_totale(stat_degats)` SANS LES BONUS CONDITIONNELS, alors que
	# `ReglesD100.valeurs_degats` les ajoute DES DEUX CÔTÉS (la statistique qui frappe ET celle qui encaisse) : l'aperçu
	# annonçait donc une fourchette sans le triangle, et le dé en tenait compte. La porte de la règle rend le même
	# paquet, `du_peuple` compris puisqu'elle le construit elle-même quand il est vide (voir sa doc).
	# ⚠️⚠️ ET SANS LANCER LE DÉ (`false`, et un paquet vide que la règle construit elle-même) : c'est la règle de ce
	# fichier, et `test_apercu_du_coup` la garde — un aperçu qui tire décale tous les jets qui suivent.
	var valeurs := regles.valeurs_degats(qui, contre, capacite, {}, false)
	# ⚠️ LA POSTURE DÉFENSIVE SE LIT SUR LA CIBLE, ET SEULEMENT POUR DES DÉGÂTS DE PV — la règle du classeur, mot
	# pour mot (voir ReglesD100.resoudre_capacite).
	var se_defend := params.type_effet == GameConstants.Effect.DAMAGE \
		and params.cible_effet == GameConstants.EffectTarget.HP \
		and contre.a_le_statut("defense")
	# ⭐⭐⭐⭐⭐ ET LA CATÉGORIE DE LA SOURCE AVEC (7 janv. 2027) : l'aperçu annonce la fourchette que la résolution
	# donnera, donc il lit les protections comme elle — une source qui perce une résistance ne s'y heurte pas
	# (voir GameConstants.rarete_perce et ReglesD100.resoudre_capacite, la même paire de lectures).
	var facteur: float = regles.facteur_des_degats(contre, regles.element_effectif(qui, capacite, true),
		capacite, se_defend, qui.categorie_de_l_attaque(capacite))
	return regles.bornes_degats(
		valeurs.valeur, valeurs.defense, facteur, params.variance_degats, qui.level, contre.level
	)


## L'ARME QUI FRAPPE — celle de la MAIN PRINCIPALE, la même main que lit le mode stratégique (voir
## `ReglesStrategiques.arme_de`, et c'est là que se tiennent aussi le bonus de toucher et celui de puissance).
## Vide quand il n'y en a pas : la fenêtre n'écrit alors aucune ligne d'arme, plutôt qu'une ligne vide.
static func _nom_de_l_arme(qui: FicheEntite) -> String:
	var arme := ReglesStrategiques.arme_de(qui)
	return "" if arme == null else arme.get_nom_affiche()
