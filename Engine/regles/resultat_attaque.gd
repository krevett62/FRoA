class_name ResultatAttaque
extends RefCounted

## Résultat NEUTRE d'une attaque : le système de règles décide, la présentation
## (journal de combat, texte flottant) s'en sert sans connaître aucune formule.
##
## Un système différent (d20 aujourd'hui, d100 demain) remplit les mêmes champs :
## c'est ce qui permet de changer de règles sans réécrire l'écran de combat.

## Issue d'une attaque. Les valeurs EFFLEURE et ECHEC_CRITIQUE servent aux systèmes qui
## distinguent plusieurs degrés de réussite (le second système en connaît quatre).
enum Issue {
	RATE,            ## Attaque manquée
	EFFLEURE,        ## Touché de justesse : aucun dégât (ou demi-dégâts, selon la capacité)
	TOUCHE,          ## Attaque réussie
	CRITIQUE,        ## Réussite critique : les règles ont déjà majoré les dégâts
	ECHEC_CRITIQUE,  ## Échec critique (le dé le plus bas)
}

## Issue de l'attaque : le seul champ dont la présentation a vraiment besoin.
var issue: Issue = Issue.RATE
## Le dé brut lancé pour toucher (d20 aujourd'hui, d100 demain).
var jet: int = 0
## Score d'attaque total (dé + bonus), tel qu'affiché au joueur.
var attaque: int = 0
## Valeur de défense visée sur la cible (classe d'armure en d20).
var defense: int = 0
## Dégâts que la cible doit encaisser : absorption, résistances et réductions déjà
## appliquées (une absorption retire des dégâts et les rend en PV : voir `soins`).
var degats: int = 0
## PV rendus à la cible parce qu'elle ABSORBE l'élément de l'attaque (0 presque toujours).
var soins: int = 0
## Faux si l'attaque n'a pas pu avoir lieu (cible déjà morte) : rien n'a été résolu.
var valide: bool = true
## Vrai si le coup a été perdu AVANT le dé : la cible est DISSIMULÉE (voir FicheEntite.dissimulation
## et ReglesCombat.dissimule). L'issue vaut alors RATE et `jet` reste à 0 — aucun dé n'a été lancé.
## C'est ce drapeau que la présentation lit pour écrire « raté (dissimulé) » au lieu d'un raté
## ordinaire : la différence compte pour le joueur, qui doit savoir que sa cible s'est dérobée.
var dissimule: bool = false

## ⭐⭐⭐ LES DEUX POURCENTAGES DU COUP, QUAND LE SYSTÈME EN DONNE (21 déc. 2026, mode stratégique : « affiche juste
## les Hit et Crit % »). Le d20 et le d100 les laissent à -1 : leur coup se raconte avec son dé et ses totaux, comme
## avant (voir JournalDeCombat.chiffres_du_coup).
##
## ⚠️⚠️ C'EST LE RÉSULTAT QUI LES PORTE, ET C'EST VOULU : la présentation — journal, texte flottant — ne connaît
## AUCUNE formule, elle montre ce que les règles ont mesuré. Le mode stratégique les remplit, les autres systèmes les
## laissent vides, et l'affichage n'a donc qu'UN test à faire : « y a-t-il un pourcentage ? »
var pourcentage_toucher: int = -1
## …et le pourcentage de CRITIQUE du même coup. Voir pourcentage_toucher : -1 = le système n'en dit rien.
var pourcentage_critique: int = -1

## ⭐⭐⭐ CE QUE LE SYSTÈME A MESURÉ POUR LES DÉGÂTS, quand il le sait : la stat qui les donne, SA VALEUR, ce que la
## capacité y ajoute, la stat qui les défend et la sienne (voir ReglesD100.valeurs_degats). ⚠️ C'est le SEUL endroit
## où ces nombres existent sans être recalculés : les relire ailleurs relancerait des dés, et le journal dirait
## autre chose que la règle.
##
## ⚠️ VIDE pour un système qui n'en parle pas (le d20, qui écrit « 7 dégâts » et dont la ligne ne doit pas bouger) :
## la présentation s'en sert pour ses crochets quand il y a quelque chose à dire, et se tait sinon.
var formule_degats: Dictionary = {}

## ⭐⭐⭐⭐⭐ LES DEUX STATISTIQUES QUI ONT JUGÉ LA TOUCHE (les clés que `FicheEntite.get_stat_totale` attend) :
## « dexterite » contre « agilite » pour une attaque de base — donc pour TOUS LES PERSONNAGES, voir
## ReglesD100.parametres_de_l_attaque_de_base —, « attaque » contre « defense » pour un pouvoir du classeur qui
## déclare les dérivées (le cas de la plupart des monstres).
##
## ⚠️⚠️ POURQUOI ELLES VOYAGENT JUSQU'ICI (5 janv. 2027, retour de l'auteur : « j'ai encore des affichages buggés
## pour les personnages … il indique att def pour la touche alors que c'est dextérité agilité mais les valeurs en
## revanche semblent bonnes juste les labels des stats ») : le journal écrivait « Att » et « Déf » EN DUR, deux
## mots qui ne disent la vérité que des dérivées. Les VALEURS étaient justes — c'est la règle qui les avait lues —
## mais leur NOM ne peut venir que de la règle, qui seule sait quelle colonne elle a lue. C'est le contrat de
## `formule_degats` pour les dégâts, appliqué à la touche : la présentation ne devine rien.
##
## ⚠️ VIDES quand le système ne se prononce pas (le d20, dont la défense est une CLASSE D'ARMURE et non une
## caractéristique) : la présentation garde alors ses mots de toujours, et la ligne du journal ne bouge pas.
var stat_attaque: String = ""
var stat_defense: String = ""


## Vrai si l'attaque a porté (un effleurement n'inflige aucun dégât par lui-même).
func a_touche() -> bool:
	return issue == Issue.TOUCHE or issue == Issue.CRITIQUE


## Vrai si les règles ont accordé une réussite critique (dégâts déjà majorés).
func est_critique() -> bool:
	return issue == Issue.CRITIQUE
