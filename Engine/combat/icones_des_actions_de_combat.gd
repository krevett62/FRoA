class_name IconesDesActionsDeCombat
extends RefCounted

## ⭐⭐⭐ LES ICÔNES DES ACTIONS DE COMBAT, ET LEUR SEUL VRAI CHEMIN.
##
## ⚠️⚠️ POURQUOI CE FICHIER EXISTE : les DEUX écrans de combat — le crawler (`Scenes/Battle/combat.gd`) et le
## plateau tactique (`Scenes/Battle/Tactical/combat_tactical.gd`) — posent les MÊMES quatre icônes sur les
## MÊMES quatre actions. ⭐ Une valeur n'a qu'un seul endroit dans ce projet : écrire « icon-attack.png » dans
## les deux écrans ferait deux vérités qui divergeraient au premier renommage de fichier, et l'écran qu'on
## aurait oublié de corriger porterait une icône morte sans que rien ne le dise.
##
## ⚠️ POURQUOI DANS `Engine/combat/` ET NON DANS `Engine/utils/constants.gd` : ce dernier est le chantier en
## cours de l'auteur, on n'y touche pas. Et de toute façon une table d'icônes de combat appartient au COMBAT,
## pas aux constantes générales — c'est exactement le raisonnement qui a fait déménager `FondsDeCombat` ici
## (`Engine/combat/fonds_de_combat.gd`), son voisin, le jour où le plateau tactique a eu besoin des mêmes
## décors que le crawler. Deux écrans, une règle : elle se lit dans `Engine`, pas dans un écran.

## Le dossier qui porte les icônes d'action. Il est écrit à part du nom des fichiers (voir FICHIERS) : changer
## de dossier ne demande donc qu'une seule ligne, alors qu'un chemin complet par action en demanderait quatre.
const DOSSIER: String = "res://Assets/Icons/UI/Battle/"

## ⭐⭐⭐ LA TABLE DES ACTIONS ET DE LEUR IMAGE. La CLÉ est le NOM DE L'ACTION, tel que les deux écrans
## l'appellent (`poser_sur(btn_magie, "pouvoirs")`) ; la VALEUR est le nom du FICHIER, DANS le dossier ci-dessus.
##
## ⚠️⚠️ ON N'INVENTE AUCUNE ICÔNE : un bouton dont l'auteur n'a pas fourni d'image — l'Équipement, le Retour, la
## Fuite du combat classique — n'en reçoit aucune, et on ne va pas en chercher ailleurs. ⭐ La table ne s'allonge
## QUE sur sa décision, une action à la fois.
##
## ⭐⭐⭐ « OBJET », « ÉQUIPER » ET « FUITE » SONT INSCRITS D'AVANCE (16 déc. 2026, « objet, equiper, fuir à ajouter
## côté tactique », puis « un bouton Objet à part ») : ⚠️ ce commentaire annonçait alors que leurs images n'étaient
## pas encore posées — elles le sont (mesuré le 24 déc. 2026 : `icon-item.png`, `icon-equip.png` et `icon-flee.png`
## sont dans `DOSSIER`, importées, donc les boutons portent leur icône et non leur mot).
## ⚠️ LES INSCRIRE D'AVANCE NE CASSAIT RIEN, et c'était tout l'intérêt : `charger` VÉRIFIE l'existence du fichier
## avant de charger, donc un fichier absent laisse simplement le bouton sans image — et `_habiller_une_action` lui
## rend alors son TEXTE, si bien que « Objet » et « Équiper » restaient lisibles en attendant. Le jour où l'auteur
## dépose une image de plus, il n'y a donc RIEN à changer : l'icône prend la place du mot d'elle-même.
const FICHIERS: Dictionary = {
	"attaquer": "icon-attack.png",
	"defense": "icon-defense.png",
	## ⭐⭐⭐ L'ICÔNE DE LA CATÉGORIE « COMPÉTENCES & APTITUDES » (décision de l'auteur, 18 déc. 2026 : « utilise
	## l'icône pour la catégorie du coup, en renommant l'icône de façon appropriée ») : c'est l'ancienne image de la
	## cachette, renommée — la catégorie EST ce que la cachette est devenue dans le menu. ⚠️ « Se cacher » lui-même
	## n'a donc plus d'icône à lui : dans le sous-menu il s'affiche comme les sorts et les capacités, sans image.
	##
	## ⭐⭐⭐ ELLE S'APPELLE `skills` DEPUIS LE 21 DÉC. 2026 (demande de l'auteur : « peux tu renommer le bouton qui
	## demande icon-aptitudes en icon-skills (pour aller avec le reste) ») : le NOM DE L'ACTION suit donc le NOM DU
	## FICHIER, comme il le fait déjà pour les autres. ⚠️ C'est `icon-skills.png` que l'auteur a déposé ; l'ancien
	## `icon-aptitudes.png` n'est plus lu par personne.
	"skills": "icon-skills.png",
	"pouvoirs": "icon-powers.png",
	"objet": "icon-item.png",
	"equiper": "icon-equip.png",
	## ⭐⭐⭐ LES DEUX DERNIÈRES IMAGES ARRIVÉES (21 déc. 2026, demande de l'auteur : « ajouter icon-move au déplacement
	## et icon-flee à la fuite »). ⚠️ CHAQUE ACTION VA LÀ OÙ ELLE SE TROUVE, et c'est tout l'intérêt de la table : le
	## déplacement n'existe que sur le plateau tactique, la fuite que sur l'écran classique — et les deux se servent du
	## MÊME mécanisme, sans une ligne de plus dans aucun des deux écrans.
	"deplacement": "icon-move.png",
	"fuite": "icon-flee.png",
}


## L'icône d'une action, chargée du disque — ou `null` si l'action est inconnue ou si le fichier manque.
##
## ⭐⭐⭐ ROBUSTESSE (voir `poser_sur`) : un fichier d'image renommé ou effacé ne doit PAS faire tomber l'écran
## de combat ; il doit seulement laisser le bouton sans image. ⚠️ On VÉRIFIE l'existence AVANT de charger, parce
## que `load()` sur un chemin absent rend bien `null` (acceptable) mais écrit en plus une ERREUR dans le journal
## du jeu — `ResourceLoader.exists` laisse un fichier manquant silencieux au lieu de bruyant.
static func charger(action: String) -> Texture2D:
	var fichier: String = str(FICHIERS.get(action, ""))
	if fichier.is_empty():
		return null
	var chemin: String = DOSSIER + fichier
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as Texture2D


## Pose l'icône d'une action sur un bouton : le geste que font les DEUX écrans, écrit une seule fois.
##
## ⚠️ RIEN N'Y EST OBLIGATOIRE, et c'est tout son intérêt : un bouton `null` (l'écran classique en teste
## plusieurs, voir `_connecter_boutons_ui`) et une icône absente sont TOUS DEUX sans effet — jamais d'erreur.
## C'est ce qui rend l'appel sûr dans un `_ready`, sans qu'aucun écran ait à écrire de garde.
##
## ⭐⭐ `expand_icon` EST INDISPENSABLE, ET CE N'EST PAS UN DÉTAIL DE GOÛT : les quatre fichiers font 79×79, et
## sans lui un bouton RÉCLAME cette taille EN PLUS de son texte — mesuré, pas supposé : l'icône seule fait
## passer le minimum du bouton « Attaquer » de (145, 49) à (228, 103). La colonne des commandes du combat
## classique, huit boutons empilés, enflerait de 49 à 103 px chacun et déborderait par le bas de l'écran.
## Avec `expand_icon`, l'image se réduit à la hauteur du bouton en gardant ses proportions — le bouton garde
## donc sa taille, et gagne son icône. C'est déjà le choix de deux autres écrans du projet (le bouton de
## portrait de `popup_fiche_perso` et les marqueurs de `worldmap`).
static func poser_sur(bouton: Button, action: String) -> void:
	if bouton == null:
		return
	var icone: Texture2D = charger(action)
	if icone == null:
		return
	bouton.icon = icone
	bouton.expand_icon = true
