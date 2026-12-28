class_name IconesDesActionsDeCombat
extends RefCounted

## Les icônes des actions de combat, et leur seul vrai chemin.
##
## Les deux écrans de combat — le crawler (`Scenes/Battle/combat.gd`) et le plateau tactique
## (`Scenes/Battle/combat_tactical.gd`) — posent les mêmes quatre icônes sur les mêmes quatre actions. Une
## valeur n'a qu'un seul endroit dans ce projet : la table ci-dessous, dans `Engine/combat/`, comme son voisin
## `FondsDeCombat` (`Engine/combat/fonds_de_combat.gd`).

## Le dossier qui porte les icônes d'action, séparé du nom des fichiers (voir FICHIERS) : changer de dossier ne
## demande qu'une seule ligne.
const DOSSIER: String = "res://Assets/Icons/UI/Battle/"

## La table des actions et de leur image. La CLÉ est le NOM DE L'ACTION, tel que les deux écrans l'appellent
## (`poser_sur(btn_magie, "pouvoirs")`) ; la VALEUR est le nom du FICHIER, dans le dossier ci-dessus.
##
## Aucune icône n'est inventée : un bouton sans image fournie n'en reçoit aucune, et la table ne s'allonge que
## d'une action à la fois. Inscrire une action ici ne casse rien : `charger` vérifie l'existence du fichier avant
## de charger, donc un fichier absent laisse le bouton sans image et `_habiller_une_action` lui rend son texte ;
## le jour où l'image est déposée, elle prend la place du mot d'elle-même.
const FICHIERS: Dictionary = {
	"attaquer": "icon-attack.png",
	"defense": "icon-defense.png",
	## L'icône de la catégorie « COMPÉTENCES & APTITUDES » : c'est l'image de l'ancienne cachette, renommée — la
	## catégorie est ce que la cachette est devenue dans le menu, et « Se cacher » lui-même s'affiche désormais
	## dans le sous-menu comme les sorts et les capacités, sans image. Le nom de l'action suit le nom du fichier
	## (`icon-skills.png`), comme pour les autres.
	"skills": "icon-skills.png",
	"pouvoirs": "icon-powers.png",
	"objet": "icon-item.png",
	"equiper": "icon-equip.png",
	## Chaque action va là où elle se trouve : le déplacement n'existe que sur le plateau tactique, la fuite que sur
	## l'écran classique — les deux se servent du même mécanisme, sans une ligne de plus dans les écrans.
	"deplacement": "icon-move.png",
	"fuite": "icon-flee.png",
}


## L'icône d'une action, chargée du disque — ou `null` si l'action est inconnue ou si le fichier manque.
##
## Un fichier renommé ou effacé ne doit pas faire tomber l'écran de combat. On vérifie l'existence avant de
## charger, parce que `load()` sur un chemin absent rend bien `null` mais écrit en plus une erreur dans le journal
## du jeu — `ResourceLoader.exists` garde un fichier manquant silencieux.
static func charger(action: String) -> Texture2D:
	var fichier: String = str(FICHIERS.get(action, ""))
	if fichier.is_empty():
		return null
	var chemin: String = DOSSIER + fichier
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as Texture2D


## Pose l'icône d'une action sur un bouton : le geste que font les deux écrans, écrit une seule fois.
##
## Rien n'y est obligatoire : un bouton `null` (l'écran classique en teste plusieurs, voir
## `_connecter_boutons_ui`) et une icône absente sont sans effet — jamais d'erreur, donc aucun appelant n'a
## besoin de garde.
##
## `expand_icon` est indispensable : les fichiers font 79×79, et sans lui un bouton réclame cette taille EN PLUS
## de son texte (le minimum du bouton « Attaquer » passe de (145, 49) à (228, 103), et la colonne des huit
## boutons du combat classique déborderait par le bas de l'écran). Avec `expand_icon`, l'image se réduit à la
## hauteur du bouton en gardant ses proportions.
static func poser_sur(bouton: Button, action: String) -> void:
	if bouton == null:
		return
	var icone: Texture2D = charger(action)
	if icone == null:
		return
	bouton.icon = icone
	bouton.expand_icon = true
