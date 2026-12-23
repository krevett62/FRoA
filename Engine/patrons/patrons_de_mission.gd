class_name PatronsDeMission
extends RefCounted

## ⭐⭐⭐ LES ÉVÉNEMENTS DE MISSION ÉCRITS EN DUR : LE CARREFOUR (21 déc. 2026, demande de l'auteur : « créé le patron de
## mission (même s'il reste vide pour le moment au moins il existe) »).
##
## ⚠️⚠️ IL EST VIDE, ET C'EST EXACTEMENT CE QU'IL DOIT ÊTRE AUJOURD'HUI : aucune mission du projet ne porte d'événement
## (`FicheMission.script_de_mission`), donc rien ne l'appelle, et le déroulé d'un combat est mot pour mot celui d'hier.
## Ce fichier est une PORTE, pas un comportement.
##
## ⭐⭐ SON CONTRAT EST CELUI DE `PatronsDeCapacite`, transposé au déroulé d'une mission — l'auteur a formulé la règle pour
## les capacités, et c'est la même question ici :
##     • VRAI = le patron A JOUÉ : l'écran peut RETIRER cette entrée de ses événements vivants ;
##     • FAUX = il n'a rien fait — ou il n'est pas connu : l'entrée RESTE ARMÉE, et l'occasion se représentera.
##
## ⚠️⚠️ UN ÉVÉNEMENT SE JOUE UNE FOIS, ET C'EST L'APPELANT QUI LE RETIENT : ce carrefour ne tient AUCUN état, et il ne
## sait même pas quelle mission l'appelle. C'est voulu — un patron qui se souviendrait d'un tour, d'une case ou d'un mort
## finirait par se souvenir d'une AUTRE partie, et c'est le genre de défaut qui ne se voit qu'une fois livré.
##
## ⭐ POUR AJOUTER UN PATRON, exactement comme pour les capacités :
##   1. une constante ci-dessous (`PATRON_...`), dont la valeur est le NOM que les DONNÉES écriront ;
##   2. une branche dans `jouer`, qui lit `contexte` et fait le travail ;
##   3. rien d'autre : une mission écrit ce nom dans son tableau d'événements, et l'écran n'a pas une ligne à changer.
##
## ⚠️ LE CONTEXTE EST UN DICTIONNAIRE, ET C'EST CE QUI LE REND SOUPLE : chaque déclencheur y met ce qu'il sait — la
## créature qui vient de mourir, la case atteinte, le numéro du tour, le camp qui joue, le plateau. Un patron ne lit que
## ce qui le concerne, et l'écran qui l'appelle n'a pas à écrire une signature différente par déclencheur.

## ⚠️ AUCUN PATRON N'EST ENCORE ÉCRIT, ET C'EST LA VÉRITÉ D'AUJOURD'HUI : la première mission scriptée apportera le
## premier d'entre eux. Les noms s'ajoutent ICI, en fin de liste — jamais au milieu, la règle des catalogues de ce projet.
const PATRONS_CONNUS: Array[String] = []


## ⭐⭐⭐ LE CARREFOUR : jouer le patron que cette entrée d'événement nomme, au moment de son déclencheur.
##
## ⚠️⚠️ IL REND FAUX POUR UN NOM QU'IL NE CONNAÎT PAS — sans rien dire et sans tomber : un nom mal orthographié dans une
## mission est une DONNÉE, pas une panne, et un combat ne doit jamais s'arrêter pour un plan mal recopié.
##
## ⚠️ MAIS L'ÉCRAN, LUI, DOIT LE DIRE (voir `est_connu`) : un événement qu'on croit armé et qui ne se joue pas est
## exactement le silence que ce projet refuse depuis le 13 déc. 2026 — le refus doit être franc, jamais muet.
static func jouer(declencheur: int, script: String, contexte: Dictionary) -> bool:
	if script.is_empty():
		return false
	# ⚠️ AUCUN PATRON N'EST ENCORE ÉCRIT : c'est ici que les branches s'ajouteront, patron par patron, comme le `match`
	# de `PatronsDeCapacite.executer`. On n'écrit pas un `match` vide, qui ne dirait pas mieux ce qu'il refuse.
	return false


## Ce patron est-il écrit par le moteur ? L'écran s'en sert pour refuser franchement un événement inconnu, jamais en
## silence — et il répond faux tant que la liste ci-dessus est vide, ce qui est le cas aujourd'hui.
static func est_connu(script: String) -> bool:
	return PATRONS_CONNUS.has(script)


## LE DÉCLENCHEUR, POUR LE JOURNAL ET POUR L'ÉCRAN : le libellé vit dans `GameConstants` (une seule porte pour les mots
## affichés, comme `nom_du_mode`), et ce raccourci évite au reste du moteur de savoir où il est rangé.
static func nom_du_declencheur(declencheur: int) -> String:
	return GameConstants.nom_du_declencheur(declencheur)
