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


## Vrai si l'attaque a porté (un effleurement n'inflige aucun dégât par lui-même).
func a_touche() -> bool:
	return issue == Issue.TOUCHE or issue == Issue.CRITIQUE


## Vrai si les règles ont accordé une réussite critique (dégâts déjà majorés).
func est_critique() -> bool:
	return issue == Issue.CRITIQUE
