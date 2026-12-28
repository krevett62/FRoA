class_name ResultatAttaque
extends RefCounted

## Résultat NEUTRE d'une attaque : le système de règles décide, la présentation (journal de combat,
## texte flottant) s'en sert sans connaître aucune formule. Un système différent (d20 ou d100) remplit
## les mêmes champs, ce qui permet de changer de règles sans réécrire l'écran de combat.

## Issue d'une attaque. EFFLEURE et ECHEC_CRITIQUE servent aux systèmes qui distinguent plusieurs
## degrés de réussite (le d100 en connaît quatre).
enum Issue {
	RATE,            ## Attaque manquée
	EFFLEURE,        ## Touché de justesse : aucun dégât (ou demi-dégâts, selon la capacité)
	TOUCHE,          ## Attaque réussie
	CRITIQUE,        ## Réussite critique : les règles ont déjà majoré les dégâts
	ECHEC_CRITIQUE,  ## Échec critique (le dé le plus bas)
}

## Issue de l'attaque : le seul champ dont la présentation a vraiment besoin.
var issue: Issue = Issue.RATE
## Le dé brut lancé pour toucher (d20 ou d100).
var jet: int = 0
## Score d'attaque total (dé + bonus), tel qu'affiché au joueur.
var attaque: int = 0
## Valeur de défense visée sur la cible (classe d'armure en d20).
var defense: int = 0
## Dégâts que la cible doit encaisser : absorption, résistances et réductions déjà appliquées (une
## absorption retire des dégâts et les rend en PV : voir `soins`).
var degats: int = 0
## PV rendus à la cible parce qu'elle ABSORBE l'élément de l'attaque (0 presque toujours).
var soins: int = 0
## Faux si l'attaque n'a pas pu avoir lieu (cible déjà morte) : rien n'a été résolu.
var valide: bool = true
## Vrai si le coup a été perdu AVANT le dé : la cible est DISSIMULÉE (voir FicheEntite.dissimulation
## et ReglesCombat.dissimule). L'issue vaut alors RATE et `jet` reste à 0. La présentation lit ce
## drapeau pour écrire « raté (dissimulé) » au lieu d'un raté ordinaire.
var dissimule: bool = false

## Les deux pourcentages du coup, quand le système en donne : le mode stratégique les remplit, le d20
## et le d100 les laissent à -1 (voir JournalDeCombat.chiffres_du_coup).
##
## C'est le résultat qui les porte : la présentation (journal, texte flottant) ne connaît aucune
## formule, elle montre ce que les règles ont mesuré et n'a qu'un test à faire — y a-t-il un
## pourcentage ?
var pourcentage_toucher: int = -1
## Le pourcentage de CRITIQUE du même coup. Voir pourcentage_toucher : -1 = le système n'en dit rien.
var pourcentage_critique: int = -1

## Ce que le système a mesuré pour les dégâts : la stat qui les donne, sa valeur, ce que la capacité y
## ajoute, la stat qui les défend et la sienne (voir ReglesD100.valeurs_degats). Seul endroit où ces
## nombres existent sans être recalculés : les relire ailleurs relancerait des dés.
##
## VIDE pour un système qui n'en parle pas (le d20) : la présentation s'en sert pour ses crochets quand
## il y a quelque chose à dire, et se tait sinon.
var formule_degats: Dictionary = {}

## Les deux statistiques qui ont jugé la touche, sous les clés que `FicheEntite.get_stat_totale` attend :
## « dexterite » contre « agilite » pour une attaque de base (donc pour tous les personnages, voir
## ReglesD100.parametres_de_l_attaque_de_base), « attaque » contre « defense » pour un pouvoir du
## classeur qui déclare les dérivées (le cas de la plupart des monstres).
##
## Leur NOM ne peut venir que de la règle, qui seule sait quelle colonne elle a lue : le journal
## n'écrit plus « Att » et « Déf » en dur. Même contrat que `formule_degats` pour les dégâts.
##
## VIDES quand le système ne se prononce pas (le d20, dont la défense est une CLASSE D'ARMURE) : la
## présentation garde alors ses mots de toujours.
var stat_attaque: String = ""
var stat_defense: String = ""


## Vrai si l'attaque a porté (un effleurement n'inflige aucun dégât par lui-même).
func a_touche() -> bool:
	return issue == Issue.TOUCHE or issue == Issue.CRITIQUE


## Vrai si les règles ont accordé une réussite critique (dégâts déjà majorés).
func est_critique() -> bool:
	return issue == Issue.CRITIQUE
