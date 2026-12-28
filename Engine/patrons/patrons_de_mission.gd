class_name PatronsDeMission
extends RefCounted

## Les événements de mission écrits en dur : le carrefour. Aucun patron n'est encore écrit, aucune mission ne
## porte d'événement (`FicheMission.script_de_mission`) : ce fichier est une PORTE, pas un comportement.
##
## Son contrat est celui de `PatronsDeCapacite`, transposé au déroulé d'une mission :
##     • VRAI = le patron A JOUÉ : l'écran peut RETIRER cette entrée de ses événements vivants ;
##     • FAUX = il n'a rien fait — ou il n'est pas connu : l'entrée RESTE ARMÉE, et l'occasion se représentera.
##
## Un événement se joue une fois, et c'est l'appelant qui le retient : ce carrefour ne tient AUCUN état et ne
## sait pas quelle mission l'appelle — un patron qui se souviendrait d'un tour ou d'un mort finirait par se
## souvenir d'une AUTRE partie. Le `contexte` est un dictionnaire : chaque déclencheur y met ce qu'il sait (la
## créature morte, la case atteinte, le tour, le camp qui joue, le plateau) et un patron ne lit que ce qui le
## concerne.
##
## Pour ajouter un patron, comme pour les capacités : une constante ci-dessous (`PATRON_...`) dont la valeur est
## le NOM que les DONNÉES écriront, une branche dans `jouer` qui lit `contexte`, et rien d'autre.

## Les noms des patrons écrits par le moteur : ils s'ajoutent ICI, en fin de liste — jamais au milieu, la règle
## des catalogues de ce projet. Vide tant que la première mission scriptée n'apporte pas le premier d'entre eux.
const PATRONS_CONNUS: Array[String] = []


## Le carrefour : jouer le patron que cette entrée d'événement nomme, au moment de son déclencheur.
##
## Il rend faux pour un nom qu'il ne connaît pas, sans rien dire et sans tomber : un nom mal orthographié est une
## DONNÉE, pas une panne, et un combat ne s'arrête pas pour un plan mal recopié. Mais l'écran doit le dire (voir
## `est_connu`) : le refus doit être franc, jamais muet.
static func jouer(declencheur: int, script: String, contexte: Dictionary) -> bool:
	if script.is_empty():
		return false
	# Aucun patron n'est encore écrit : c'est ici que les branches s'ajouteront, patron par patron, comme le
	# `match` de `PatronsDeCapacite.executer`.
	return false


## Ce patron est-il écrit par le moteur ? L'écran s'en sert pour refuser franchement un événement inconnu ;
## il répond faux tant que la liste ci-dessus est vide.
static func est_connu(script: String) -> bool:
	return PATRONS_CONNUS.has(script)


## Le déclencheur, pour le journal et pour l'écran : le libellé vit dans `GameConstants` (une seule porte pour
## les mots affichés, comme `nom_du_mode`).
static func nom_du_declencheur(declencheur: int) -> String:
	return GameConstants.nom_du_declencheur(declencheur)
